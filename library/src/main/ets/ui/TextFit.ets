import { UIContext } from '@kit.ArkUI';
import { MeasureOptions } from '@ohos.measure';
import { ResizeRange } from '../core/Resize';

/** The space and the text that {@link fitText} works with. Sizes are in vp. */
export interface TextFitOptions {
  text: string;
  width: number;
  /** Without it, only the width and {@link maxLines} limit the text. */
  height?: number;
  /** Default: no limit. */
  maxLines?: number;
  /** Smallest, largest and step of the font size, in fp. */
  range: ResizeRange;
  fontWeight?: number;
  fontFamily?: string;
  letterSpacing?: number;
  /** Line height divided by font size. Default: the one of the font. */
  lineHeightRatio?: number;
}

/**
 * The largest font size, in fp, with which the text fits. When not even the smallest fits, it is the smallest, so the
 * text never disappears.
 *
 * ```
 * Text(title).fontSize(fitText(this.getUIContext(), { text: title, width: 200, maxLines: 1, range: new ResizeRange(12, 40) }))
 * ```
 */
export function fitText(context: UIContext, options: TextFitOptions): number {
  const measure = context.getMeasureUtils();
  const heightWith = (size: number, maxLines?: number): number => {
    const request: MeasureOptions = {
      textContent: options.text,
      fontSize: `${size}fp`,
      constraintWidth: `${options.width}vp`,
      fontWeight: options.fontWeight,
      fontFamily: options.fontFamily,
      letterSpacing: options.letterSpacing,
      lineHeight: options.lineHeightRatio === undefined ? undefined : `${size * options.lineHeightRatio}fp`,
      maxLines: maxLines
    };
    return context.px2vp(measure.measureTextSize(request).height as number);
  };
  const fits = (size: number): boolean => {
    const height = heightWith(size);
    if (options.height !== undefined && height > options.height) {
      return false;
    }
    // Text that needs more lines than allowed is taller without the limit than with it.
    return options.maxLines === undefined || height <= heightWith(size, options.maxLines) + 0.01;
  };
  const best = options.range.largestFitting(fits);
  return best > 0 ? best : options.range.min;
}
