import { DimenOptions, DimenScope, mainScope } from './DimenScope';
import { ScreenInfo } from './ScreenInfo';
import { DeviceClass, DpQualifier, Inverter, Orientation, Strategy } from './Types';

/** A value for some windows only. All the conditions given must hold. */
export interface DimenRule {
  orientation?: Orientation;
  device?: DeviceClass;
  /** Side that {@link minSize} is compared with. Default: {@link DpQualifier.SMALL_WIDTH}. */
  qualifier?: DpQualifier;
  /** The side must have this many vp or more. */
  minSize?: number;
  /** Side that the alternative value follows. Default: the one being resolved. */
  follow?: DpQualifier;
  /** Inverter for the alternative value. Default: none. */
  inverter?: Inverter;
}

class RuleEntry {
  readonly value: number;
  readonly rule: DimenRule;
  readonly priority: number;

  constructor(value: number, rule: DimenRule) {
    this.value = value;
    this.rule = rule;
    // Same order as the other libraries: device and size, device, size, orientation.
    if (rule.device !== undefined) {
      this.priority = rule.minSize !== undefined ? 1 : 2;
    } else {
      this.priority = rule.minSize !== undefined ? 3 : 4;
    }
  }

  matches(screen: ScreenInfo): boolean {
    const rule = this.rule;
    if (rule.orientation !== undefined && (rule.orientation === Orientation.LANDSCAPE) !== screen.landscape) {
      return false;
    }
    if (rule.device !== undefined && rule.device !== screen.device) {
      return false;
    }
    return rule.minSize === undefined || screen.side(rule.qualifier ?? DpQualifier.SMALL_WIDTH) >= rule.minSize;
  }
}

/**
 * A value with alternatives for some windows:
 *
 * ```
 * const gap = dimen(16)
 *   .on(24, { minSize: 600 })
 *   .on(40, { device: DeviceClass.TV });
 * Column().padding(gap.sdp)
 * ```
 *
 * It is immutable: each call returns a new one. When several rules match, the most specific wins: device and size,
 * then device, then size (the largest first), then orientation.
 */
export class Dimen {
  readonly value: number;
  private readonly options: DimenOptions;
  private readonly rules: ReadonlyArray<RuleEntry>;
  private readonly scope: DimenScope;

  constructor(value: number, options: DimenOptions, rules: ReadonlyArray<RuleEntry>, scope: DimenScope) {
    if (!Number.isFinite(value)) {
      throw new RangeError(`the value must be a finite number, got ${value}`);
    }
    this.value = value;
    this.options = options;
    this.rules = rules;
    this.scope = scope;
  }

  /** Uses `value` in the windows that `rule` describes. */
  on(value: number, rule: DimenRule): Dimen {
    if (!Number.isFinite(value)) {
      throw new RangeError(`the value must be a finite number, got ${value}`);
    }
    if (rule.orientation === undefined && rule.device === undefined && rule.minSize === undefined) {
      throw new RangeError('a rule needs an orientation, a device or a minSize');
    }
    const rules: RuleEntry[] = Array.from(this.rules);
    rules.push(new RuleEntry(value, rule));
    rules.sort((a: RuleEntry, b: RuleEntry) =>
      a.priority !== b.priority ? a.priority - b.priority : (b.rule.minSize ?? 0) - (a.rule.minSize ?? 0));
    return new Dimen(this.value, this.options, rules, this.scope);
  }

  strategy(strategy: Strategy): Dimen {
    return this.with(strategy, this.options.inverter, this.options.aspectRatio, this.options.ignoreMultiWindow,
      this.options.sensitivity);
  }

  inverter(inverter: Inverter): Dimen {
    return this.with(this.options.strategy, inverter, this.options.aspectRatio, this.options.ignoreMultiWindow,
      this.options.sensitivity);
  }

  aspectRatio(apply: boolean = true, sensitivity?: number): Dimen {
    return this.with(this.options.strategy, this.options.inverter, apply, this.options.ignoreMultiWindow, sensitivity);
  }

  ignoreMultiWindow(ignore: boolean = true): Dimen {
    return this.with(this.options.strategy, this.options.inverter, this.options.aspectRatio, ignore,
      this.options.sensitivity);
  }

  /** The same value for another window. */
  inScope(scope: DimenScope): Dimen {
    return new Dimen(this.value, this.options, this.rules, scope);
  }

  /** Size in vp along `qualifier`. */
  dp(qualifier: DpQualifier = this.options.qualifier ?? DpQualifier.SMALL_WIDTH): number {
    const screen = this.scope.screen;
    for (let i = 0; i < this.rules.length; i++) {
      const entry = this.rules[i];
      if (entry.matches(screen)) {
        return this.scope.dp(entry.value, this.resolved(entry.rule.follow ?? qualifier,
          entry.rule.inverter ?? Inverter.DEFAULT));
      }
    }
    return this.scope.dp(this.value, this.resolved(qualifier, this.options.inverter));
  }

  /** Size in physical pixels. */
  px(qualifier?: DpQualifier): number {
    return this.dp(qualifier) * this.scope.screen.density;
  }

  /** Text size in fp. */
  sp(qualifier?: DpQualifier): number {
    return this.dp(qualifier);
  }

  /** Text size in physical pixels, with the user's font size. */
  spPx(qualifier?: DpQualifier): number {
    return this.dp(qualifier) * this.scope.screen.fontScale * this.scope.screen.density;
  }

  /** Text size in fp that ignores the user's font size. */
  em(qualifier?: DpQualifier): number {
    return this.dp(qualifier) / this.scope.screen.fontScale;
  }

  get sdp(): number {
    return this.dp(DpQualifier.SMALL_WIDTH);
  }

  get hdp(): number {
    return this.dp(DpQualifier.HEIGHT);
  }

  get wdp(): number {
    return this.dp(DpQualifier.WIDTH);
  }

  get ssp(): number {
    return this.sp(DpQualifier.SMALL_WIDTH);
  }

  get hsp(): number {
    return this.sp(DpQualifier.HEIGHT);
  }

  get wsp(): number {
    return this.sp(DpQualifier.WIDTH);
  }

  get sem(): number {
    return this.em(DpQualifier.SMALL_WIDTH);
  }

  get hem(): number {
    return this.em(DpQualifier.HEIGHT);
  }

  get wem(): number {
    return this.em(DpQualifier.WIDTH);
  }

  private with(strategy?: Strategy, inverter?: Inverter, aspectRatio?: boolean, ignoreMultiWindow?: boolean,
    sensitivity?: number): Dimen {
    const options: DimenOptions = {
      strategy: strategy,
      qualifier: this.options.qualifier,
      inverter: inverter,
      aspectRatio: aspectRatio,
      ignoreMultiWindow: ignoreMultiWindow,
      sensitivity: sensitivity
    };
    return new Dimen(this.value, options, this.rules, this.scope);
  }

  private resolved(qualifier: DpQualifier, inverter?: Inverter): DimenOptions {
    const options: DimenOptions = {
      strategy: this.options.strategy,
      qualifier: qualifier,
      inverter: inverter,
      aspectRatio: this.options.aspectRatio,
      ignoreMultiWindow: this.options.ignoreMultiWindow,
      sensitivity: this.options.sensitivity
    };
    return options;
  }
}

const NO_OPTIONS: DimenOptions = {};
const NO_RULES: ReadonlyArray<RuleEntry> = [];

/** Starts a value that can change by window: `dimen(16).on(24, { minSize: 600 }).sdp`. */
export function dimen(value: number, options: DimenOptions = NO_OPTIONS, scope: DimenScope = mainScope): Dimen {
  return new Dimen(value, options, NO_RULES, scope);
}

// Choose between two finished values, with no scaling.

/** `alternative` in `orientation`, otherwise `value`. */
export function byOrientation<T>(value: T, alternative: T, orientation: Orientation = Orientation.LANDSCAPE,
  scope: DimenScope = mainScope): T {
  return scope.screen.landscape === (orientation === Orientation.LANDSCAPE) ? alternative : value;
}

/** `alternative` on `device`, otherwise `value`. */
export function byDevice<T>(value: T, alternative: T, device: DeviceClass, scope: DimenScope = mainScope): T {
  return scope.screen.device === device ? alternative : value;
}

/** `alternative` when the side has `minSize` vp or more, otherwise `value`. */
export function byMinSize<T>(value: T, alternative: T, minSize: number,
  qualifier: DpQualifier = DpQualifier.SMALL_WIDTH, scope: DimenScope = mainScope): T {
  return scope.screen.side(qualifier) >= minSize ? alternative : value;
}
