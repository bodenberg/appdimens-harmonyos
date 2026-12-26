// The reference values of the AppDimens family. Every formula depends on them: do not change them here alone.

export const REFERENCE_WIDTH: number = 300;
export const REFERENCE_HEIGHT: number = 533;
/** √(300² + 533²), rounded as in the reference implementation. */
export const REFERENCE_DIAGONAL: number = 611.6305;
export const REFERENCE_PERIMETER: number = 833;
export const REFERENCE_ASPECT_RATIO: number = 1.78;

/** Growth per vp of the additive aspect-ratio law (scaled and percent). */
export const ADJUSTMENT_SCALE: number = 0.1 / 30;
/** Default sensitivity to the aspect ratio. */
export const DEFAULT_SENSITIVITY: number = 0.08 / 30;

export const FLUID_MIN_WIDTH: number = 320;
export const FLUID_MAX_WIDTH: number = 768;
export const FLUID_MIN_FACTOR: number = 0.8;
export const FLUID_MAX_FACTOR: number = 1.2;
export const AUTO_TRANSITION: number = 480;
export const LOG_SENSITIVITY: number = 0.4;
export const POWER_EXPONENT: number = 0.75;

/** Smallest width, in vp, from which a device without a better description counts as a tablet. */
export const TABLET_MIN_SMALLEST_WIDTH: number = 600;
