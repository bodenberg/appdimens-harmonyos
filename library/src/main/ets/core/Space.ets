import { mainScope } from './DimenScope';
import { DpQualifier } from './Types';

function share(percent: number, qualifier: DpQualifier): number {
  return percent / 100 * mainScope.screen.side(qualifier);
}

function px(value: number): number {
  return value * mainScope.screen.density;
}

/** `percent` % of the window width, in vp. No reference window takes part. */
export function spaceW(percent: number): number {
  return share(percent, DpQualifier.WIDTH);
}

/** `percent` % of the window height, in vp. */
export function spaceH(percent: number): number {
  return share(percent, DpQualifier.HEIGHT);
}

/** `percent` % of the shorter side of the device, in vp. */
export function spaceSw(percent: number): number {
  return share(percent, DpQualifier.SMALL_WIDTH);
}

/** Like {@link spaceW}, in physical pixels. */
export function spaceWPx(percent: number): number {
  return px(spaceW(percent));
}

/** Like {@link spaceH}, in physical pixels. */
export function spaceHPx(percent: number): number {
  return px(spaceH(percent));
}

/** Like {@link spaceSw}, in physical pixels. */
export function spaceSwPx(percent: number): number {
  return px(spaceSw(percent));
}
