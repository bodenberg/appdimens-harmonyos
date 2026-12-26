import { REFERENCE_ASPECT_RATIO, TABLET_MIN_SMALLEST_WIDTH } from './Constants';
import { DeviceClass, DpQualifier } from './Types';

/** What a {@link ScreenInfo} is made from. Only the size is required. */
export interface ScreenInit {
  /** Window width in vp. */
  width: number;
  /** Window height in vp. */
  height: number;
  /** Shorter side of the device in vp. Default: the shorter side of the window. */
  smallestWidth?: number;
  /** Physical pixels in one vp. Default: 1. */
  density?: number;
  /** Text size that the user chose in the system. Default: 1. */
  fontScale?: number;
  /** Default: the width is larger than the height. */
  landscape?: boolean;
  /** The app shares the screen with another one (split screen or floating window). Default: false. */
  multiWindow?: boolean;
  /** Default: tablet from a smallest width of 600 vp, otherwise phone. */
  device?: DeviceClass;
}

function positive(value: number, name: string): number {
  if (!Number.isFinite(value) || value <= 0) {
    throw new RangeError(`${name} must be a finite number above 0, got ${value}`);
  }
  return value;
}

/** The window for which sizes are computed. Immutable. */
export class ScreenInfo {
  readonly width: number;
  readonly height: number;
  readonly smallestWidth: number;
  readonly density: number;
  readonly fontScale: number;
  readonly landscape: boolean;
  readonly multiWindow: boolean;
  readonly device: DeviceClass;
  readonly shortSide: number;
  readonly longSide: number;
  /** Length of the diagonal in vp. */
  readonly diagonal: number;
  /** Width plus height, in vp. */
  readonly perimeter: number;
  /** Long side divided by short side. */
  readonly aspectRatio: number;
  /** ln(aspectRatio / 1.78): 0 on the reference window. */
  readonly logAspectRatio: number;

  constructor(init: ScreenInit) {
    this.width = positive(init.width, 'width');
    this.height = positive(init.height, 'height');
    this.shortSide = Math.min(this.width, this.height);
    this.longSide = Math.max(this.width, this.height);
    this.smallestWidth = positive(init.smallestWidth ?? this.shortSide, 'smallestWidth');
    this.density = positive(init.density ?? 1, 'density');
    this.fontScale = positive(init.fontScale ?? 1, 'fontScale');
    this.landscape = init.landscape ?? this.width > this.height;
    this.multiWindow = init.multiWindow ?? false;
    this.device = init.device ??
      (this.smallestWidth >= TABLET_MIN_SMALLEST_WIDTH ? DeviceClass.TABLET : DeviceClass.PHONE);
    this.diagonal = Math.sqrt(this.shortSide * this.shortSide + this.longSide * this.longSide);
    this.perimeter = this.shortSide + this.longSide;
    this.aspectRatio = this.longSide / this.shortSide;
    this.logAspectRatio = Math.log(this.aspectRatio / REFERENCE_ASPECT_RATIO);
  }

  /** Length of the side that `qualifier` names, in vp. */
  side(qualifier: DpQualifier): number {
    switch (qualifier) {
      case DpQualifier.HEIGHT:
        return this.height;
      case DpQualifier.WIDTH:
        return this.width;
      default:
        return this.smallestWidth;
    }
  }

  equals(other: ScreenInfo): boolean {
    return this.width === other.width && this.height === other.height &&
      this.smallestWidth === other.smallestWidth && this.density === other.density &&
      this.fontScale === other.fontScale && this.landscape === other.landscape &&
      this.multiWindow === other.multiWindow && this.device === other.device;
  }
}
