const MAX_STEPS: number = 4096;

/** Answers whether something of this size fits. */
export type FitCheck = (size: number) => boolean;

/** The sizes from `min` to `max`, one `step` apart. `max` is always one of them, up to 4096 sizes. */
export class ResizeRange {
  readonly min: number;
  readonly max: number;
  readonly step: number;
  /** How many sizes there are. */
  readonly count: number;
  /** Steps of full size before `max`. */
  private readonly whole: number;

  constructor(min: number, max: number, step: number = 1) {
    if (!Number.isFinite(min) || !Number.isFinite(max) || !Number.isFinite(step)) {
      throw new RangeError('min, max and step must be finite numbers');
    }
    this.min = Math.min(min, max);
    this.max = Math.max(min, max);
    this.step = step;
    if (step <= 0) {
      this.whole = 0;
      this.count = 1;
      return;
    }
    // A last step that lands almost on max is max itself.
    const tolerance = 0.0001;
    this.whole = Math.max(0, Math.ceil((this.max - this.min) / step - tolerance));
    this.count = Math.min(this.whole + 1, MAX_STEPS);
  }

  /** Size number `index`, from 0 to `count - 1`. */
  at(index: number): number {
    if (index < 0 || index >= this.count) {
      throw new RangeError(`index ${index} is outside 0 to ${this.count - 1}`);
    }
    if (this.step <= 0) {
      return this.min;
    }
    return index === this.whole ? this.max : this.min + index * this.step;
  }

  /** The largest size that fits, or 0 when none does. `fits` must be true up to some size and false after it. */
  largestFitting(fits: FitCheck): number {
    let low = 0;
    let high = this.count - 1;
    let best = 0;
    while (low <= high) {
      const middle = Math.floor((low + high) / 2);
      const size = this.at(middle);
      if (fits(size)) {
        best = size;
        low = middle + 1;
      } else {
        high = middle - 1;
      }
    }
    return best;
  }
}

/** The largest size of a square that fits a box, or 0 when not even `min` fits. */
export function fitBox(width: number, height: number, range: ResizeRange): number {
  const available = Math.min(width, height);
  return range.largestFitting((size: number) => size <= available);
}
