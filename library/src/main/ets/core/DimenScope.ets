import { DEFAULT_SENSITIVITY } from './Constants';
import { computeFactor, fillFactorTable, TABLE_SIZE } from './Factor';
import { ScreenInfo, ScreenInit } from './ScreenInfo';
import { DpQualifier, Inverter, Strategy } from './Types';

/** How a value is computed. Everything is optional: `{}` is the same as `sdp`. */
export interface DimenOptions {
  /** Default: {@link Strategy.SCALED}. */
  strategy?: Strategy;
  /** Side of the window that the value follows. Default: {@link DpQualifier.SMALL_WIDTH}. */
  qualifier?: DpQualifier;
  /** Swaps the side in one orientation. Default: {@link Inverter.DEFAULT}. */
  inverter?: Inverter;
  /** Corrects the factor for windows longer or shorter than 1.78:1 (the `a` of the short names). */
  aspectRatio?: boolean;
  /** Keeps the value as written in split screen and floating windows (the `i` of the short names). */
  ignoreMultiWindow?: boolean;
  /** Strength of the aspect-ratio correction. Default: 0.08 / 30. */
  sensitivity?: number;
}

/** Called after the window changed. */
export type ScreenListener = (screen: ScreenInfo) => void;

const DEFAULT_OPTIONS: DimenOptions = {};

/**
 * Sizes for one window. The short functions (`sdp(16)`, `ssp(14)`) use the scope of the main window; create another
 * scope for a second window or to compute sizes for a container.
 *
 * Reading a size inside `build()` links the component to the scope, so ArkUI builds that component again when the
 * window changes.
 */
@ObservedV2
export class DimenScope {
  /** Changes with the window. Reading it is what links a component to the scope. */
  @Trace private revision: number = 0;
  private current: ScreenInfo;
  private readonly table: Float64Array = new Float64Array(TABLE_SIZE);
  private readonly listeners: Set<ScreenListener> = new Set<ScreenListener>();

  constructor(screen: ScreenInfo) {
    this.current = screen;
    fillFactorTable(screen, this.table);
  }

  /** The window that the sizes are computed for. */
  get screen(): ScreenInfo {
    this.track();
    return this.current;
  }

  /** Grows by one when the window changes. Useful as a cache key. */
  get version(): number {
    return this.revision;
  }

  /** Changes the window. Returns false, and does nothing else, when it is equal to the current one. */
  update(screen: ScreenInfo): boolean {
    if (screen.equals(this.current)) {
      return false;
    }
    this.current = screen;
    fillFactorTable(screen, this.table);
    this.revision++;
    Array.from(this.listeners).forEach((listener: ScreenListener) => listener(screen));
    return true;
  }

  /** Builds the linked components again, for a change that is not part of the window. */
  invalidate(): void {
    this.revision++;
  }

  /** Same as {@link update}, from loose values. */
  updateFrom(init: ScreenInit): boolean {
    return this.update(new ScreenInfo(init));
  }

  /** Runs `listener` after each change. Call the returned function to stop. */
  subscribe(listener: ScreenListener): () => void {
    this.listeners.add(listener);
    return () => {
      this.listeners.delete(listener);
    };
  }

  /** The number that multiplies every value for `options`. */
  factor(options: DimenOptions = DEFAULT_OPTIONS): number {
    this.track();
    return computeFactor(options.strategy ?? Strategy.SCALED, this.current,
      options.qualifier ?? DpQualifier.SMALL_WIDTH, options.inverter ?? Inverter.DEFAULT, options.aspectRatio ?? false,
      options.ignoreMultiWindow ?? false, options.sensitivity ?? DEFAULT_SENSITIVITY);
  }

  /** Size in vp. */
  dp(value: number, options?: DimenOptions): number {
    return value * this.factor(options);
  }

  /** Size in physical pixels. */
  px(value: number, options?: DimenOptions): number {
    return this.dp(value, options) * this.current.density;
  }

  /** Text size in fp: ArkUI multiplies it by the user's font size when it draws. */
  sp(value: number, options?: DimenOptions): number {
    return this.dp(value, options);
  }

  /** Text size in physical pixels, with the user's font size. */
  spPx(value: number, options?: DimenOptions): number {
    return this.dp(value, options) * this.current.fontScale * this.current.density;
  }

  /** Text size in fp that stays the same when the user changes the font size. */
  em(value: number, options?: DimenOptions): number {
    return this.dp(value, options) / this.current.fontScale;
  }

  /** @internal Used by the generated short names. */
  slotDp(value: number, slot: number): number {
    this.track();
    return value * this.table[slot];
  }

  /** @internal */
  slotPx(value: number, slot: number): number {
    this.track();
    return value * this.table[slot] * this.current.density;
  }

  /** @internal */
  slotSpPx(value: number, slot: number): number {
    this.track();
    return value * this.table[slot] * this.current.fontScale * this.current.density;
  }

  /** @internal */
  slotEm(value: number, slot: number): number {
    this.track();
    return value * this.table[slot] / this.current.fontScale;
  }

  private track(): number {
    return this.revision;
  }
}

/** Until the app is attached to its window, sizes are computed for a common phone. */
export const mainScope: DimenScope = new DimenScope(new ScreenInfo({ width: 360, height: 780, density: 3 }));

/** The current window. */
export function currentScreen(): ScreenInfo {
  return mainScope.screen;
}
