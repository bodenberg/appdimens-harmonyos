import { DeviceClass, Orientation } from '../core/Types';
import { ScreenInfo } from '../core/ScreenInfo';
import { Expression } from './Expression';

/** Measure of the window that a custom strategy follows. */
export enum ScalingAxis {
  SMALLEST_WIDTH = 'smallestWidth',
  WIDTH = 'width',
  HEIGHT = 'height',
  /** Shorter side of the window. */
  MIN = 'min',
  /** Longer side of the window. */
  MAX = 'max',
  DIAGONAL = 'diagonal',
  PERIMETER = 'perimeter'
}

/** Code that returns the factor for a window. It runs once per window. */
export type FactorFunction = (screen: ScreenInfo) => number;
/**
 * Code that returns the final value. `base` is the value being scaled and `scaled` what the strategy would give without the
 * formula. It runs for every value, so it must be fast and always give the same answer.
 */
export type FormulaFunction = (base: number, screen: ScreenInfo, scaled: number) => number;

// ---- What the app writes, in ArkTS or JSON. The fields and defaults are the same in every AppDimens library. ----

export interface ReferenceSpec {
  width?: number;
  height?: number;
}

export interface RangeSpec {
  min?: number;
  max?: number;
}

export interface BreakpointSpec {
  /** Position on the axis, in vp. */
  at: number;
  factor: number;
}

export interface CurveSpec {
  /** `linear`, `power`, `logarithmic`, `interpolated`, `constant`, `breakpoints` or `expression`. */
  type: string;
  /** For `power`. Default: 0.75. */
  exponent?: number;
  /** For `logarithmic`. Default: 0.4. */
  k?: number;
  /** For `interpolated`. Default: 0.5. */
  t?: number;
  /** For `constant`. Default: 1. */
  factor?: number;
  /** For `breakpoints`. */
  points?: BreakpointSpec[];
  /** For `expression`. */
  expression?: string;
}

export interface AspectRatioSpec {
  enabled?: boolean;
  sensitivity?: number;
}

export interface FontScaleSpec {
  /** Largest font scale applied. */
  max: number;
}

/** The fields that a strategy and a rule can set. */
export interface ScalingFields {
  /** Default: 300 × 533. */
  reference?: ReferenceSpec;
  /** Default: `smallestWidth`. */
  axis?: ScalingAxis | string;
  /** A curve, or its name when the defaults are enough. Default: `linear`. */
  curve?: CurveSpec | string;
  /** Default: 1. */
  multiplier?: number;
  /** Strength of the aspect-ratio correction. {@link aspectRatio} can give it too. */
  sensitivity?: number;
  /** Limits of the factor. In a strategy, `null` drops the inherited ones. */
  clamp?: RangeSpec | null;
  /** Limits of the result, in vp. In a strategy, `null` drops the inherited ones. */
  valueClamp?: RangeSpec | null;
  aspectRatio?: AspectRatioSpec | boolean;
  /** `follow`, `ignore` or a maximum. Default: `follow`. */
  fontScale?: FontScaleSpec | string;
  ignoreMultiWindow?: boolean;
  /** Text formula that replaces the result. In a strategy, `null` drops the inherited one. */
  formula?: string | null;
}

export interface ConditionSpec {
  device?: DeviceClass | string | Array<DeviceClass | string>;
  orientation?: Orientation | string;
  smallestWidth?: RangeSpec;
  width?: RangeSpec;
  height?: RangeSpec;
  aspectRatio?: RangeSpec;
  multiWindow?: boolean;
}

export interface RuleSpec {
  name?: string;
  /** Without conditions the rule always applies. A maximum is excluded from its range. */
  when?: ConditionSpec;
  set: ScalingFields;
}

export interface StrategySpec extends ScalingFields {
  id: string;
  /** Strategy to start from: one of yours, a built-in or a preset. */
  extends?: string;
  rules?: RuleSpec[];
}

// ---- The same, checked and ready to compute. ----

export enum CurveType {
  LINEAR = 'linear',
  POWER = 'power',
  LOGARITHMIC = 'logarithmic',
  INTERPOLATED = 'interpolated',
  CONSTANT = 'constant',
  BREAKPOINTS = 'breakpoints',
  EXPRESSION = 'expression',
  CODE = 'code'
}

export class Breakpoint {
  readonly at: number;
  readonly factor: number;

  constructor(at: number, factor: number) {
    this.at = at;
    this.factor = factor;
  }
}

export class Curve {
  readonly type: CurveType;
  /** Exponent, k, t or factor. */
  readonly parameter: number;
  readonly points: ReadonlyArray<Breakpoint>;
  readonly expression?: Expression;
  readonly code?: FactorFunction;

  constructor(type: CurveType, parameter: number = 0, points: ReadonlyArray<Breakpoint> = [], expression?: Expression,
    code?: FactorFunction) {
    this.type = type;
    this.parameter = parameter;
    this.points = points;
    this.expression = expression;
    this.code = code;
  }
}

/** Range with optional ends. */
export class Range {
  readonly min?: number;
  readonly max?: number;

  constructor(min?: number, max?: number) {
    this.min = min;
    this.max = max;
  }

  /** The minimum is part of the range and the maximum is not. */
  contains(value: number): boolean {
    return (this.min === undefined || value >= this.min) && (this.max === undefined || value < this.max);
  }

  clamp(value: number): number {
    if (this.min !== undefined && value < this.min) {
      return this.min;
    }
    return this.max !== undefined && value > this.max ? this.max : value;
  }
}

/** The fields given by a strategy or a rule. A field that is not given stays undefined. */
export class ScalingPatch {
  referenceWidth?: number;
  referenceHeight?: number;
  axis?: ScalingAxis;
  curve?: Curve;
  multiplier?: number;
  minFactor?: number;
  maxFactor?: number;
  minValue?: number;
  maxValue?: number;
  aspectRatio?: boolean;
  sensitivity?: number;
  /** Largest font scale applied. Infinity when there is no limit. */
  maxFontScale?: number;
  ignoreFontScale?: boolean;
  ignoreMultiWindow?: boolean;
  formula?: Expression;
  code?: FormulaFunction;
}

/** Every field with a value: the state of a strategy after its defaults, its parent and its rules. */
export class ScalingConfig {
  referenceWidth: number = 300;
  referenceHeight: number = 533;
  axis: ScalingAxis = ScalingAxis.SMALLEST_WIDTH;
  curve: Curve = new Curve(CurveType.LINEAR);
  multiplier: number = 1;
  minFactor?: number;
  maxFactor?: number;
  minValue?: number;
  maxValue?: number;
  aspectRatio: boolean = false;
  sensitivity?: number;
  maxFontScale: number = Number.POSITIVE_INFINITY;
  ignoreFontScale: boolean = false;
  ignoreMultiWindow: boolean = false;
  formula?: Expression;
  code?: FormulaFunction;
  rules: ReadonlyArray<ScalingRule> = [];

  /** A copy with the fields that `patch` gives. */
  with(patch: ScalingPatch): ScalingConfig {
    const out = new ScalingConfig();
    out.referenceWidth = patch.referenceWidth ?? this.referenceWidth;
    out.referenceHeight = patch.referenceHeight ?? this.referenceHeight;
    out.axis = patch.axis ?? this.axis;
    out.curve = patch.curve ?? this.curve;
    out.multiplier = patch.multiplier ?? this.multiplier;
    out.minFactor = patch.minFactor ?? this.minFactor;
    out.maxFactor = patch.maxFactor ?? this.maxFactor;
    out.minValue = patch.minValue ?? this.minValue;
    out.maxValue = patch.maxValue ?? this.maxValue;
    out.aspectRatio = patch.aspectRatio ?? this.aspectRatio;
    out.sensitivity = patch.sensitivity ?? this.sensitivity;
    out.maxFontScale = patch.maxFontScale ?? this.maxFontScale;
    out.ignoreFontScale = patch.ignoreFontScale ?? this.ignoreFontScale;
    out.ignoreMultiWindow = patch.ignoreMultiWindow ?? this.ignoreMultiWindow;
    // A text formula and a code formula are alternatives: the last one given stays.
    out.formula = patch.formula ?? (patch.code === undefined ? this.formula : undefined);
    out.code = patch.code ?? (patch.formula === undefined ? this.code : undefined);
    out.rules = this.rules;
    return out;
  }
}

export class ScalingCondition {
  devices?: ReadonlyArray<DeviceClass>;
  orientation?: Orientation;
  smallestWidth: Range = new Range();
  width: Range = new Range();
  height: Range = new Range();
  aspectRatio: Range = new Range();
  multiWindow?: boolean;

  matches(screen: ScreenInfo): boolean {
    return (this.devices === undefined || this.devices.includes(screen.device)) &&
      (this.orientation === undefined || (this.orientation === Orientation.LANDSCAPE) === screen.landscape) &&
      (this.multiWindow === undefined || this.multiWindow === screen.multiWindow) &&
      this.smallestWidth.contains(screen.smallestWidth) && this.width.contains(screen.width) &&
      this.height.contains(screen.height) && this.aspectRatio.contains(screen.aspectRatio);
  }
}

export class ScalingRule {
  readonly name?: string;
  readonly condition: ScalingCondition;
  readonly patch: ScalingPatch;

  constructor(condition: ScalingCondition, patch: ScalingPatch, name?: string) {
    this.condition = condition;
    this.patch = patch;
    this.name = name;
  }
}
