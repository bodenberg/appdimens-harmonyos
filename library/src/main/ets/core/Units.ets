import { DimenScope, mainScope } from './DimenScope';

export enum UnitType {
  MM = 'mm',
  CM = 'cm',
  INCH = 'inch',
  VP = 'vp',
  PX = 'px'
}

const MM_PER_INCH: number = 25.4;
/** One vp is 1/160 of an inch by definition: used until the real panel is known. */
const NOMINAL_VP_PER_INCH: number = 160;

let measuredPpi: number = 0;
let calibratedPpi: number = 0;

function checked(ppi: number): number {
  if (!Number.isFinite(ppi) || ppi < 0) {
    throw new RangeError(`the pixels per inch must be a finite number, 0 or more, got ${ppi}`);
  }
  return ppi;
}

/** @internal Called with the value that the display reports. */
export function setMeasuredPpi(ppi: number): void {
  const next = Number.isFinite(ppi) && ppi > 0 ? ppi : 0;
  if (next !== measuredPpi) {
    measuredPpi = next;
    mainScope.invalidate();
  }
}

/**
 * Sets the physical pixels per inch of the panel, for a device that reports a wrong one. 0 goes back to the value that
 * the display reports.
 */
export function setPhysicalPpi(ppi: number): void {
  calibratedPpi = checked(ppi);
  mainScope.invalidate();
}

/** Physical pixels per inch in use. */
export function physicalPpi(scope: DimenScope = mainScope): number {
  const density = scope.screen.density;
  if (calibratedPpi > 0) {
    return calibratedPpi;
  }
  return measuredPpi > 0 ? measuredPpi : NOMINAL_VP_PER_INCH * density;
}

function unitInVp(unit: UnitType, scope: DimenScope): number {
  switch (unit) {
    case UnitType.VP:
      return 1;
    case UnitType.PX:
      return 1 / scope.screen.density;
    case UnitType.CM:
      return physicalPpi(scope) / scope.screen.density * 10 / MM_PER_INCH;
    case UnitType.MM:
      return physicalPpi(scope) / scope.screen.density / MM_PER_INCH;
    default:
      return physicalPpi(scope) / scope.screen.density;
  }
}

/** `value` of `unit`, in vp. */
export function toVp(value: number, unit: UnitType, scope: DimenScope = mainScope): number {
  return value * unitInVp(unit, scope);
}

/** `value` of `unit`, in physical pixels. */
export function toPx(value: number, unit: UnitType, scope: DimenScope = mainScope): number {
  return toVp(value, unit, scope) * scope.screen.density;
}

/** Text size in fp that keeps the physical size `value` whatever font size the user chose. */
export function toFp(value: number, unit: UnitType, scope: DimenScope = mainScope): number {
  return toVp(value, unit, scope) / scope.screen.fontScale;
}

/** Millimetres on the screen, in vp. */
export function mm(value: number): number {
  return toVp(value, UnitType.MM);
}

/** Centimetres on the screen, in vp. */
export function cm(value: number): number {
  return toVp(value, UnitType.CM);
}

/** Inches on the screen, in vp. */
export function inch(value: number): number {
  return toVp(value, UnitType.INCH);
}

/** Radius, in vp, of a circle with this diameter. */
export function radiusFromDiameter(diameter: number, unit: UnitType = UnitType.VP,
  scope: DimenScope = mainScope): number {
  return toVp(diameter, unit, scope) / 2;
}

/** Radius, in vp, of a circle with this circumference. */
export function radiusFromCircumference(circumference: number, unit: UnitType = UnitType.VP,
  scope: DimenScope = mainScope): number {
  return toVp(circumference, unit, scope) / (2 * Math.PI);
}
