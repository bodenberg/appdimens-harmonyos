import {
  ADJUSTMENT_SCALE,
  AUTO_TRANSITION,
  DEFAULT_SENSITIVITY,
  FLUID_MAX_FACTOR,
  FLUID_MAX_WIDTH,
  FLUID_MIN_FACTOR,
  FLUID_MIN_WIDTH,
  LOG_SENSITIVITY,
  POWER_EXPONENT,
  REFERENCE_DIAGONAL,
  REFERENCE_HEIGHT,
  REFERENCE_PERIMETER,
  REFERENCE_WIDTH
} from './Constants';
import { ScreenInfo } from './ScreenInfo';
import { DpQualifier, Inverter, Strategy } from './Types';

/** The side that is really read, after the inverter. */
export function effectiveQualifier(qualifier: DpQualifier, inverter: Inverter, landscape: boolean): DpQualifier {
  switch (inverter) {
    case Inverter.PH_TO_LW:
      return landscape && qualifier === DpQualifier.HEIGHT ? DpQualifier.WIDTH : qualifier;
    case Inverter.PW_TO_LH:
      return landscape && qualifier === DpQualifier.WIDTH ? DpQualifier.HEIGHT : qualifier;
    case Inverter.LH_TO_PW:
      return !landscape && qualifier === DpQualifier.HEIGHT ? DpQualifier.WIDTH : qualifier;
    case Inverter.LW_TO_PH:
      return !landscape && qualifier === DpQualifier.WIDTH ? DpQualifier.HEIGHT : qualifier;
    case Inverter.SW_TO_LH:
      return landscape && qualifier === DpQualifier.SMALL_WIDTH ? DpQualifier.HEIGHT : qualifier;
    case Inverter.SW_TO_LW:
      return landscape && qualifier === DpQualifier.SMALL_WIDTH ? DpQualifier.WIDTH : qualifier;
    case Inverter.SW_TO_PH:
      return !landscape && qualifier === DpQualifier.SMALL_WIDTH ? DpQualifier.HEIGHT : qualifier;
    case Inverter.SW_TO_PW:
      return !landscape && qualifier === DpQualifier.SMALL_WIDTH ? DpQualifier.WIDTH : qualifier;
    default:
      return qualifier;
  }
}

function fluid(side: number): number {
  if (side <= FLUID_MIN_WIDTH) {
    return FLUID_MIN_FACTOR;
  }
  if (side >= FLUID_MAX_WIDTH) {
    return FLUID_MAX_FACTOR;
  }
  return FLUID_MIN_FACTOR +
    (FLUID_MAX_FACTOR - FLUID_MIN_FACTOR) * (side - FLUID_MIN_WIDTH) / (FLUID_MAX_WIDTH - FLUID_MIN_WIDTH);
}

/** Factor without the aspect ratio. `side` is the length read, in vp. */
function plainFactor(strategy: Strategy, screen: ScreenInfo, side: number): number {
  switch (strategy) {
    case Strategy.POWER:
      return Math.pow(side / REFERENCE_WIDTH, POWER_EXPONENT);
    case Strategy.FLUID:
      return fluid(side);
    case Strategy.AUTO:
      return side <= AUTO_TRANSITION ? side / REFERENCE_WIDTH :
        AUTO_TRANSITION / REFERENCE_WIDTH + LOG_SENSITIVITY * Math.log(1 + (side - AUTO_TRANSITION) / REFERENCE_WIDTH);
    case Strategy.DIAGONAL:
      return screen.diagonal / REFERENCE_DIAGONAL;
    case Strategy.FILL:
      return Math.max(screen.shortSide / REFERENCE_WIDTH, screen.longSide / REFERENCE_HEIGHT);
    case Strategy.FIT:
      return Math.min(screen.shortSide / REFERENCE_WIDTH, screen.longSide / REFERENCE_HEIGHT);
    case Strategy.INTERPOLATED:
      return 1 + (side / REFERENCE_WIDTH - 1) * 0.5;
    case Strategy.LOGARITHMIC:
      return 1 + LOG_SENSITIVITY * Math.log(side / REFERENCE_WIDTH);
    case Strategy.PERIMETER:
      return screen.perimeter / REFERENCE_PERIMETER;
    case Strategy.DENSITY:
      return screen.density;
    default:
      return side / REFERENCE_WIDTH;
  }
}

/** The number that multiplies every value. It never depends on the value. */
export function computeFactor(strategy: Strategy, screen: ScreenInfo, qualifier: DpQualifier = DpQualifier.SMALL_WIDTH,
  inverter: Inverter = Inverter.DEFAULT, aspectRatio: boolean = false, ignoreMultiWindow: boolean = false,
  sensitivity: number = DEFAULT_SENSITIVITY): number {
  if (!Number.isFinite(sensitivity)) {
    throw new RangeError(`sensitivity must be a finite number, got ${sensitivity}`);
  }
  if (ignoreMultiWindow && screen.multiWindow) {
    return 1;
  }
  const side = screen.side(effectiveQualifier(qualifier, inverter, screen.landscape));
  const correction = sensitivity * screen.logAspectRatio;
  if (aspectRatio && (strategy === Strategy.SCALED || strategy === Strategy.PERCENT)) {
    return 1 + (side - REFERENCE_WIDTH) * (ADJUSTMENT_SCALE + correction);
  }
  const factor = plainFactor(strategy, screen, side);
  return aspectRatio ? factor * (1 + correction) : factor;
}

/** One side with one inverter, in the order of the factor table. */
export class AxisVariant {
  readonly qualifier: DpQualifier;
  readonly inverter: Inverter;

  constructor(qualifier: DpQualifier, inverter: Inverter) {
    this.qualifier = qualifier;
    this.inverter = inverter;
  }
}

/** Order of the strategies in the factor table. The generated short names depend on it. */
export const STRATEGIES: ReadonlyArray<Strategy> = [
  Strategy.SCALED, Strategy.PERCENT, Strategy.POWER, Strategy.FLUID, Strategy.AUTO, Strategy.DIAGONAL,
  Strategy.FILL, Strategy.FIT, Strategy.INTERPOLATED, Strategy.LOGARITHMIC, Strategy.PERIMETER, Strategy.DENSITY
];

/** Order of the sides in the factor table. The generated short names depend on it. */
export const VARIANTS: ReadonlyArray<AxisVariant> = [
  new AxisVariant(DpQualifier.SMALL_WIDTH, Inverter.DEFAULT),
  new AxisVariant(DpQualifier.HEIGHT, Inverter.DEFAULT),
  new AxisVariant(DpQualifier.WIDTH, Inverter.DEFAULT),
  new AxisVariant(DpQualifier.SMALL_WIDTH, Inverter.SW_TO_PH),
  new AxisVariant(DpQualifier.SMALL_WIDTH, Inverter.SW_TO_LH),
  new AxisVariant(DpQualifier.SMALL_WIDTH, Inverter.SW_TO_PW),
  new AxisVariant(DpQualifier.SMALL_WIDTH, Inverter.SW_TO_LW),
  new AxisVariant(DpQualifier.HEIGHT, Inverter.PH_TO_LW),
  new AxisVariant(DpQualifier.HEIGHT, Inverter.LH_TO_PW),
  new AxisVariant(DpQualifier.WIDTH, Inverter.PW_TO_LH),
  new AxisVariant(DpQualifier.WIDTH, Inverter.LW_TO_PH)
];

/** 11 sides × 4 combinations of flags. */
export const SLOTS_PER_STRATEGY: number = VARIANTS.length * 4;
export const TABLE_SIZE: number = STRATEGIES.length * SLOTS_PER_STRATEGY;

/** Writes every factor of `screen`. Slot = strategy × 44 + side × 4 + (aspect ratio ? 1 : 0) + (ignore multi-window ? 2 : 0). */
export function fillFactorTable(screen: ScreenInfo, table: Float64Array): void {
  let slot = 0;
  for (let s = 0; s < STRATEGIES.length; s++) {
    for (let v = 0; v < VARIANTS.length; v++) {
      const variant = VARIANTS[v];
      const plain = computeFactor(STRATEGIES[s], screen, variant.qualifier, variant.inverter, false);
      const corrected = computeFactor(STRATEGIES[s], screen, variant.qualifier, variant.inverter, true);
      table[slot++] = plain;
      table[slot++] = corrected;
      table[slot++] = screen.multiWindow ? 1 : plain;
      table[slot++] = screen.multiWindow ? 1 : corrected;
    }
  }
}
