import {
  AspectRatioSpec,
  BreakpointSpec,
  ConditionSpec,
  Curve,
  CurveSpec,
  CurveType,
  Range,
  RangeSpec,
  RuleSpec,
  ScalingAxis,
  ScalingCondition,
  ScalingConfig,
  ScalingPatch,
  StrategySpec
} from './Model';

function rangeSpec(min?: number, max?: number): RangeSpec | undefined {
  if (min === undefined && max === undefined) {
    return undefined;
  }
  const spec: RangeSpec = { min: min, max: max };
  return spec;
}

function curveSpec(curve: Curve): CurveSpec {
  if (curve.type === CurveType.CODE) {
    throw new TypeError('a strategy made with ArkTS code cannot be written as JSON: use a text formula');
  }
  const spec: CurveSpec = { type: curve.type };
  switch (curve.type) {
    case CurveType.POWER:
      spec.exponent = curve.parameter;
      break;
    case CurveType.LOGARITHMIC:
      spec.k = curve.parameter;
      break;
    case CurveType.INTERPOLATED:
      spec.t = curve.parameter;
      break;
    case CurveType.CONSTANT:
      spec.factor = curve.parameter;
      break;
    case CurveType.BREAKPOINTS:
      spec.points = curve.points.map((point): BreakpointSpec => {
        const out: BreakpointSpec = { at: point.at, factor: point.factor };
        return out;
      });
      break;
    case CurveType.EXPRESSION:
      spec.expression = curve.expression?.source;
      break;
    default:
      break;
  }
  return spec;
}

function writeFields(patch: ScalingPatch | ScalingConfig, spec: StrategySpec): void {
  if (patch.code !== undefined) {
    throw new TypeError('a strategy made with ArkTS code cannot be written as JSON: use a text formula');
  }
  if (patch.referenceWidth !== undefined && patch.referenceHeight !== undefined) {
    spec.reference = { width: patch.referenceWidth, height: patch.referenceHeight };
  }
  spec.axis = patch.axis;
  spec.curve = patch.curve === undefined ? undefined : curveSpec(patch.curve);
  spec.multiplier = patch.multiplier;
  spec.clamp = rangeSpec(patch.minFactor, patch.maxFactor);
  spec.valueClamp = rangeSpec(patch.minValue, patch.maxValue);
  if (patch.aspectRatio === undefined) {
    spec.sensitivity = patch.sensitivity;
  } else {
    const aspectRatio: AspectRatioSpec = { enabled: patch.aspectRatio, sensitivity: patch.sensitivity };
    spec.aspectRatio = aspectRatio;
  }
  if (patch.ignoreFontScale) {
    spec.fontScale = 'ignore';
  } else if (patch.maxFontScale !== undefined && patch.maxFontScale !== Number.POSITIVE_INFINITY) {
    spec.fontScale = { max: patch.maxFontScale };
  } else if (patch.maxFontScale !== undefined) {
    spec.fontScale = 'follow';
  }
  spec.ignoreMultiWindow = patch.ignoreMultiWindow;
  spec.formula = patch.formula?.source;
}

function conditionSpec(condition: ScalingCondition): ConditionSpec {
  const range = (value: Range): RangeSpec | undefined => rangeSpec(value.min, value.max);
  const spec: ConditionSpec = {
    device: condition.devices === undefined ? undefined : Array.from(condition.devices),
    orientation: condition.orientation,
    smallestWidth: range(condition.smallestWidth),
    width: range(condition.width),
    height: range(condition.height),
    aspectRatio: range(condition.aspectRatio),
    multiWindow: condition.multiWindow
  };
  return spec;
}

/** Everything that defines the strategy, with nothing inherited. Fields without a value are undefined. */
export function toSpec(id: string, config: ScalingConfig): StrategySpec {
  const spec: StrategySpec = { id: id };
  writeFields(config, spec);
  if (config.axis === ScalingAxis.SMALLEST_WIDTH) {
    spec.axis = undefined;
  }
  if (config.rules.length > 0) {
    spec.rules = config.rules.map((rule): RuleSpec => {
      const set: StrategySpec = { id: '' };
      writeFields(rule.patch, set);
      const out: RuleSpec = {
        name: rule.name,
        when: conditionSpec(rule.condition),
        set: {
          reference: set.reference,
          axis: set.axis,
          curve: set.curve,
          multiplier: set.multiplier,
          sensitivity: set.sensitivity,
          clamp: set.clamp,
          valueClamp: set.valueClamp,
          aspectRatio: set.aspectRatio,
          fontScale: set.fontScale,
          ignoreMultiWindow: set.ignoreMultiWindow,
          formula: set.formula
        }
      };
      return out;
    });
  }
  return spec;
}
