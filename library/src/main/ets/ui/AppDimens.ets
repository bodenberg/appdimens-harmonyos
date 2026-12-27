import { common, Configuration, EnvironmentCallback } from '@kit.AbilityKit';
import { deviceInfo } from '@kit.BasicServicesKit';
import { display, UIContext, window } from '@kit.ArkUI';
import { TABLET_MIN_SMALLEST_WIDTH } from '../core/Constants';
import { DimenScope, mainScope } from '../core/DimenScope';
import { ScreenInfo } from '../core/ScreenInfo';
import { DeviceClass } from '../core/Types';
import { setMeasuredPpi } from '../core/Units';

/** The kind of device that the system reports. A phone unfolded to 600 vp or more counts as a tablet. */
function deviceClass(smallestWidth: number): DeviceClass {
  switch (deviceInfo.deviceType) {
    case '2in1':
      return DeviceClass.DESKTOP;
    case 'tv':
      return DeviceClass.TV;
    case 'wearable':
    case 'liteWearable':
      return DeviceClass.WATCH;
    case 'car':
      return DeviceClass.CAR;
    case 'tablet':
      return DeviceClass.TABLET;
    default:
      return smallestWidth >= TABLET_MIN_SMALLEST_WIDTH ? DeviceClass.TABLET : DeviceClass.PHONE;
  }
}

/** The display that shows the window, or the main one when the system does not say. */
function displayOf(properties: window.WindowProperties): display.Display {
  if (properties.displayId !== undefined) {
    try {
      return display.getDisplayByIdSync(properties.displayId);
    } catch (error) {
      // The display was just disconnected: the main one is the closest answer.
    }
  }
  return display.getDefaultDisplaySync();
}

/** The UI context of the window. There is none before the content is loaded. */
function uiContextOf(target: window.Window): UIContext | undefined {
  try {
    return target.getUIContext();
  } catch (error) {
    return undefined;
  }
}

/** If the window shares the screen. Devices without split screen and floating windows do not have the function to ask. */
function sharesScreen(target: window.Window): boolean {
  try {
    const status = target.getWindowStatus();
    return status === window.WindowStatusType.SPLIT_SCREEN || status === window.WindowStatusType.FLOATING;
  } catch (error) {
    return false;
  }
}

/** Reads the current size and settings of `target`. Undefined while the window has no size. */
export function readScreen(target: window.Window): ScreenInfo | undefined {
  const properties = target.getWindowProperties();
  const panel = displayOf(properties);
  const context = uiContextOf(target);
  const density = context !== undefined ? context.vp2px(1) : panel.densityPixels;
  const size = properties.windowRect;
  if (size.width <= 0 || size.height <= 0 || density <= 0) {
    return undefined;
  }
  const smallestWidth = Math.min(panel.width, panel.height) / density;
  return new ScreenInfo({
    width: size.width / density,
    height: size.height / density,
    smallestWidth: smallestWidth,
    density: density,
    // What this window really applies to `fp`, which is 1 when the app does not follow the system font size.
    fontScale: context !== undefined ? context.fp2px(1) / density : 1,
    multiWindow: sharesScreen(target),
    device: deviceClass(smallestWidth)
  });
}

/** Keeps a {@link DimenScope} equal to a window until {@link detach} is called. */
export class WindowBinding {
  private readonly target: window.Window;
  private readonly scope: DimenScope;
  private application?: common.ApplicationContext;
  private environment: number = -1;
  private attached: boolean = true;
  private readonly onWindow = (): void => this.refresh();

  constructor(target: window.Window, scope: DimenScope) {
    this.target = target;
    this.scope = scope;
    target.on('windowSizeChange', this.onWindow);
    try {
      target.on('windowStatusChange', this.onWindow);
    } catch (error) {
      // Some devices have no split screen or floating windows, so there is nothing to follow.
    }
    display.on('change', this.onWindow);
    this.refresh();
  }

  /** Reads the window again. Call it after the content is loaded: only then is the user's font size known. */
  refresh(): void {
    if (!this.attached) {
      return;
    }
    this.watchEnvironment();
    let screen: ScreenInfo | undefined;
    try {
      screen = readScreen(this.target);
      if (screen !== undefined && this.scope === mainScope) {
        setMeasuredPpi(displayOf(this.target.getWindowProperties()).xDPI);
      }
    } catch (error) {
      // The system refuses to describe a window that is closing. The last size is good until detach().
      return;
    }
    if (screen !== undefined) {
      this.scope.update(screen);
    }
  }

  /** Stops following the window. Call it when the window is destroyed. */
  detach(): void {
    if (!this.attached) {
      return;
    }
    this.attached = false;
    display.off('change', this.onWindow);
    this.application?.off('environment', this.environment);
    try {
      this.target.off('windowSizeChange', this.onWindow);
      this.target.off('windowStatusChange', this.onWindow);
    } catch (error) {
      // The window is already gone, and its listeners with it.
    }
  }

  /** Follows the font and display size of the system settings, which do not change the window. */
  private watchEnvironment(): void {
    if (this.application !== undefined) {
      return;
    }
    const application = uiContextOf(this.target)?.getHostContext()?.getApplicationContext();
    if (application === undefined) {
      return;
    }
    const callback: EnvironmentCallback = {
      // The window applies the new settings right after this call.
      onConfigurationUpdated: (_: Configuration): void => {
        setTimeout(() => this.refresh(), 0);
      },
      onMemoryLevel: (): void => {
      }
    };
    this.environment = application.on('environment', callback);
    this.application = application;
  }
}

/**
 * Makes sizes follow a window. For the main window, in the `UIAbility`:
 *
 * ```
 * onWindowStageCreate(stage: window.WindowStage): void {
 *   this.dimens = attachWindow(stage.getMainWindowSync());
 *   stage.loadContent('pages/Index', () => this.dimens?.refresh());
 * }
 *
 * onWindowStageDestroy(): void {
 *   this.dimens?.detach();
 * }
 * ```
 *
 * A second window needs a scope of its own: `attachWindow(second, new DimenScope(readScreen(second)))`.
 */
export function attachWindow(target: window.Window, scope: DimenScope = mainScope): WindowBinding {
  return new WindowBinding(target, scope);
}
