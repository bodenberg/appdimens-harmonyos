/** The strategies that come with the library. Each one turns the window into one factor. */
export enum Strategy {
  SCALED = 'scaled',
  PERCENT = 'percent',
  POWER = 'power',
  FLUID = 'fluid',
  AUTO = 'auto',
  DIAGONAL = 'diagonal',
  FILL = 'fill',
  FIT = 'fit',
  INTERPOLATED = 'interpolated',
  LOGARITHMIC = 'logarithmic',
  PERIMETER = 'perimeter',
  DENSITY = 'density'
}

/** Which side of the window a value follows. */
export enum DpQualifier {
  /** Shorter side of the device: `sdp`. */
  SMALL_WIDTH = 'SMALL_WIDTH',
  /** Window height: `hdp`. */
  HEIGHT = 'HEIGHT',
  /** Window width: `wdp`. */
  WIDTH = 'WIDTH'
}

/** Swaps the side in one orientation only (the `Ph`, `Lh`, `Pw` and `Lw` of the short names). */
export enum Inverter {
  DEFAULT = 'DEFAULT',
  /** Height becomes width in landscape. */
  PH_TO_LW = 'PH_TO_LW',
  /** Width becomes height in landscape. */
  PW_TO_LH = 'PW_TO_LH',
  /** Height becomes width in portrait. */
  LH_TO_PW = 'LH_TO_PW',
  /** Width becomes height in portrait. */
  LW_TO_PH = 'LW_TO_PH',
  /** Smallest width becomes height in landscape. */
  SW_TO_LH = 'SW_TO_LH',
  /** Smallest width becomes width in landscape. */
  SW_TO_LW = 'SW_TO_LW',
  /** Smallest width becomes height in portrait. */
  SW_TO_PH = 'SW_TO_PH',
  /** Smallest width becomes width in portrait. */
  SW_TO_PW = 'SW_TO_PW'
}

export enum Orientation {
  PORTRAIT = 'portrait',
  LANDSCAPE = 'landscape'
}

/** Kind of device. The values are the names used in the JSON of the custom strategies. */
export enum DeviceClass {
  PHONE = 'phone',
  TABLET = 'tablet',
  DESKTOP = 'desktop',
  TV = 'tv',
  WATCH = 'watch',
  CAR = 'car',
  VR = 'vr'
}
