import { DEFAULT_SENSITIVITY } from '../core/Constants';
import { ScreenInfo } from '../core/ScreenInfo';
import { DeviceClass } from '../core/Types';
import { Expression, SLOT_BASE, SLOT_FACTOR, SLOT_SCALED, VARIABLE_COUNT } from './Expression';
import { Curve, CurveType, Range, ScalingAxis, ScalingConfig } from './Model';

function axisLength(axis: ScalingAxis, width: number, height: number, smallestWidth: number): number {
  switch (axis) {
    case ScalingAxis.WIDTH:
      return width;
    case ScalingAxis.HEIGHT:
      return height;
    case ScalingAxis.MIN:
      return Math.min(width, height);
    case ScalingAxis.MAX:
      return Math.max(width, height);
    case ScalingAxis.DIAGONAL:
      return Math.sqrt(width * width + height * height);
    case ScalingAxis.PERIMETER:
      return width + height;
    default:
      return smallestWidth;
  }
}

/** The values of the names of a formula, in the order of the slots. */
function screenValues(screen: ScreenInfo, config: ScalingConfig, axis: number, reference: number): Float64Array {
  const values = new Float64Array(VARIABLE_COUNT);
  const list: number[] = [
    screen.smallestWidth, screen.width, screen.height, screen.shortSide, screen.longSide, screen.diagonal,
    screen.perimeter, screen.aspectRatio, screen.density, screen.fontScale,
    screen.landscape ? 1 : 0, screen.landscape ? 0 : 1, screen.multiWindow ? 1 : 0,
    screen.device === DeviceClass.PHONE ? 1 : 0, screen.device === DeviceClass.TABLET ? 1 : 0,
    screen.device === DeviceClass.DESKTOP ? 1 : 0, screen.device === DeviceClass.TV ? 1 : 0,
    screen.device === DeviceClass.WATCH ? 1 : 0, screen.device === DeviceClass.CAR ? 1 : 0,
    screen.device === DeviceClass.VR ? 1 : 0,
    Math.PI, Math.E,
    axis / reference, axis, reference, config.referenceWidth, config.referenceHeight
  ];
  values.set(list);
  return values;
}

function breakpoints(curve: Curve, axis: number): number {
  const points = curve.points;
  if (axis <= points[0].at) {
    return points[0].factor;
  }
  for (let i = 1; i < points.length; i++) {
    const before = points[i - 1];
    const after = points[i];
    if (axis <= after.at) {
      const span = after.at - before.at;
      return span <= 0 ? after.factor : before.factor + (after.factor - before.factor) * (axis - before.at) / span;
    }
  }
  return points[points.length - 1].factor;
}

function curveValue(curve: Curve, ratio: number, axis: number, screen: ScreenInfo, values: Float64Array): number {
  switch (curve.type) {
    case CurveType.POWER:
      return Math.pow(ratio, curve.parameter);
    case CurveType.LOGARITHMIC:
      return 1 + curve.parameter * Math.log(ratio);
    case CurveType.INTERPOLATED:
      return 1 + (ratio - 1) * curve.parameter;
    case CurveType.CONSTANT:
      return curve.parameter;
    case CurveType.BREAKPOINTS:
      return breakpoints(curve, axis);
    case CurveType.EXPRESSION:
      return curve.expression ? curve.expression.evaluate(values) : ratio;
    case CurveType.CODE:
      return curve.code ? curve.code(screen) : ratio;
    default:
      return ratio;
  }
}

/** A custom strategy computed for one window. Each value then costs one multiplication, unless a formula needs more. */
export class ResolvedScaling {
  readonly screen: ScreenInfo;
  /** What multiplies the value, before the limits of the result and the formula. */
  readonly factor: number;
  /** Names of the rules that applied, in order. A rule without a name is `#` and its position. */
  readonly appliedRules: ReadonlyArray<string>;
  /** Font scale after the policy of the strategy. */
  readonly fontScale: number;
  /** The fields in use after the rules. */
  readonly config: ScalingConfig;
  private readonly ignored: boolean;
  private readonly limits: Range;
  private readonly limited: boolean;
  private readonly values: Float64Array;
  /** Formula to run for each value. Undefined when there is none or when {@link multiplier} is enough. */
  private readonly formula?: Expression;
  private readonly multiplier: number;

  constructor(source: ScalingConfig, screen: ScreenInfo) {
    let config = source;
    const applied: string[] = [];
    source.rules.forEach((rule, index) => {
      if (rule.condition.matches(screen)) {
        config = config.with(rule.patch);
        applied.push(rule.name ?? `#${index}`);
      }
    });
    this.config = config;
    this.screen = screen;
    this.appliedRules = applied;
    this.ignored = config.ignoreMultiWindow && screen.multiWindow;
    this.fontScale = config.ignoreFontScale ? 1 : Math.min(screen.fontScale, config.maxFontScale);
    this.limits = new Range(config.minValue, config.maxValue);

    const axis = axisLength(config.axis, screen.width, screen.height, screen.smallestWidth);
    const reference = axisLength(config.axis, config.referenceWidth, config.referenceHeight,
      Math.min(config.referenceWidth, config.referenceHeight));
    this.values = screenValues(screen, config, axis, reference);

    let factor = 1;
    if (!this.ignored) {
      factor = curveValue(config.curve, axis / reference, axis, screen, this.values) * config.multiplier;
      if (config.aspectRatio) {
        factor *= 1 + (config.sensitivity ?? DEFAULT_SENSITIVITY) * screen.logAspectRatio;
      }
      factor = new Range(config.minFactor, config.maxFactor).clamp(factor);
      if (!Number.isFinite(factor)) {
        throw new RangeError(`the strategy gives a factor that is not finite (${factor}) for a window of ` +
          `${screen.width} × ${screen.height} vp`);
      }
    }
    this.factor = factor;
    this.values[SLOT_FACTOR] = factor;

    const screenFactor = this.ignored ? undefined : config.formula?.screenFactor();
    this.formula = this.ignored || screenFactor !== undefined ? undefined : config.formula;
    this.multiplier = screenFactor !== undefined ? screenFactor.evaluate(this.values) : factor;
    // A formula replaces the result, so the limits only matter as its `scaled`.
    this.limited = screenFactor === undefined && (config.minValue !== undefined || config.maxValue !== undefined);
  }

  /** `base` in vp for this window. */
  scale(base: number): number {
    let result = base * this.multiplier;
    if (this.limited && result !== 0) {
      // The limits apply to the size: a negative value keeps its sign, and 0 stays 0.
      const size = this.limits.clamp(Math.abs(result));
      result = result < 0 ? -size : size;
    }
    if (this.formula !== undefined) {
      this.values[SLOT_BASE] = base;
      this.values[SLOT_SCALED] = result;
      return this.formula.evaluate(this.values);
    }
    const code = this.config.code;
    return code !== undefined && !this.ignored ? code(base, this.screen, result) : result;
  }

  /** Text size as drawn, in vp: the font scale is already in it. */
  scaleText(base: number): number {
    return this.scale(base) * this.fontScale;
  }

  /** Text size in fp, for `fontSize`: ArkUI multiplies it by the user's font size. */
  scaleFp(base: number): number {
    return this.scale(base) * (this.fontScale / this.screen.fontScale);
  }
}
