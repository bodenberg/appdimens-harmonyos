import { DimenScope, mainScope } from '../core/DimenScope';
import { ScreenInfo } from '../core/ScreenInfo';
import { readDocument, readStrategy, StrategiesDocument } from './Document';
import { Expression } from './Expression';
import { toSpec } from './Export';
import { Curve, CurveType, FactorFunction, FormulaFunction, ScalingAxis, ScalingConfig, StrategySpec } from './Model';
import { ResolvedScaling } from './Resolver';

/**
 * A way of scaling defined by the app. Immutable. Make one with {@link defineStrategy}, {@link scalingFormula},
 * {@link customScaleStrategy} or {@link loadStrategies}, and use it with {@link cdp} and {@link csp}.
 */
export class ScalingStrategy {
  readonly id: string;
  readonly config: ScalingConfig;
  private readonly resolved: WeakMap<ScreenInfo, ResolvedScaling> = new WeakMap<ScreenInfo, ResolvedScaling>();
  private last?: ResolvedScaling;

  constructor(id: string, config: ScalingConfig) {
    if (id.trim() === '') {
      throw new RangeError('a strategy needs an id');
    }
    this.id = id;
    this.config = config;
  }

  /** The strategy computed for `screen`. The answer is kept, so asking again is free. */
  resolve(screen: ScreenInfo = mainScope.screen): ResolvedScaling {
    if (this.last !== undefined && this.last.screen === screen) {
      return this.last;
    }
    let result = this.resolved.get(screen);
    if (result === undefined) {
      result = new ResolvedScaling(this.config, screen);
      this.resolved.set(screen, result);
    }
    this.last = result;
    return result;
  }

  /** The same strategy following another measure of the window. It is not registered. */
  withAxis(axis: ScalingAxis): ScalingStrategy {
    const config = this.config.with({ axis: axis });
    return new ScalingStrategy(`${this.id}@${axis}`, config);
  }

  /** The strategy as an object ready for JSON. Fails when it was made with ArkTS code. */
  toSpec(): StrategySpec {
    return toSpec(this.id, this.config);
  }

  /** One line that shows how the factor was reached, for logs. */
  explain(screen: ScreenInfo = mainScope.screen): string {
    const result = this.resolve(screen);
    const rules = result.appliedRules.length > 0 ? `, rules: ${result.appliedRules.join(', ')}` : '';
    const formula = result.config.formula !== undefined ? `, formula: ${result.config.formula.source}` : '';
    return `${this.id}: ${result.config.curve.type} over ${result.config.axis} on ${screen.device} ` +
      `${screen.width.toFixed(0)} × ${screen.height.toFixed(0)} vp = ${result.factor.toFixed(4)}${rules}${formula}`;
  }
}

function fromSpec(spec: StrategySpec, parent: ScalingConfig = new ScalingConfig()): ScalingStrategy {
  return new ScalingStrategy(spec.id, readStrategy(spec, parent, spec.id));
}

/** The built-in strategies that can be a parent (`extends`) of yours. */
export class BuiltInStrategies {
  static readonly SCALED: ScalingStrategy = fromSpec({ id: 'scaled' });
  static readonly POWER: ScalingStrategy = fromSpec({ id: 'power', curve: 'power' });
  static readonly LOGARITHMIC: ScalingStrategy = fromSpec({ id: 'logarithmic', curve: 'logarithmic' });
  static readonly INTERPOLATED: ScalingStrategy = fromSpec({ id: 'interpolated', curve: 'interpolated' });
  static readonly DIAGONAL: ScalingStrategy = fromSpec({ id: 'diagonal', axis: ScalingAxis.DIAGONAL });
  static readonly PERIMETER: ScalingStrategy = fromSpec({ id: 'perimeter', axis: ScalingAxis.PERIMETER });
  /** Keeps every value as written. */
  static readonly FIXED: ScalingStrategy = fromSpec({ id: 'fixed', curve: 'constant' });
}

/** Ready-made strategies for common needs. */
export class CustomPresets {
  /** Grows less on tablets and desktops, up to 1.8 times. */
  static readonly TABLET_FRIENDLY: ScalingStrategy = fromSpec({
    id: 'tabletFriendly',
    clamp: { max: 1.8 },
    rules: [{ name: 'large', when: { device: ['tablet', 'desktop'] }, set: { curve: { type: 'power', exponent: 0.5 } } }]
  });
  /** For designs drawn on a 360 × 640 frame, from 0.9 to 1.4 times. */
  static readonly COMPACT_FIRST: ScalingStrategy = fromSpec({
    id: 'compactFirst',
    reference: { width: 360, height: 640 },
    curve: 'interpolated',
    clamp: { min: 0.9, max: 1.4 }
  });
  /** On a TV, follows the height of a 960 × 540 frame. */
  static readonly TV_SAFE: ScalingStrategy = fromSpec({
    id: 'tvSafe',
    rules: [{
      name: 'tv',
      when: { device: 'tv' },
      set: { axis: ScalingAxis.HEIGHT, reference: { width: 960, height: 540 }, clamp: { min: 1, max: 2 } }
    }]
  });
  /** On a watch, follows a 192 × 192 frame. */
  static readonly WEARABLE: ScalingStrategy = fromSpec({
    id: 'wearable',
    rules: [{
      name: 'watch',
      when: { device: 'watch' },
      set: { axis: ScalingAxis.MIN, reference: { width: 192, height: 192 }, clamp: { min: 0.85, max: 1.15 } }
    }]
  });
  /** For controls drawn over a game. */
  static readonly GAME_HUD: ScalingStrategy = fromSpec({
    id: 'gameHud',
    axis: ScalingAxis.MIN,
    curve: { type: 'power', exponent: 0.85 },
    aspectRatio: true,
    clamp: { min: 0.75, max: 2.5 },
    fontScale: 'ignore'
  });
  /** For long texts: grows slowly and limits the user's font size to 1.3 times. */
  static readonly READABLE_TEXT: ScalingStrategy = fromSpec({
    id: 'readableText',
    curve: 'logarithmic',
    fontScale: { max: 1.3 }
  });
}

const PROVIDED: ReadonlyArray<ScalingStrategy> = [
  BuiltInStrategies.SCALED, BuiltInStrategies.POWER, BuiltInStrategies.LOGARITHMIC, BuiltInStrategies.INTERPOLATED,
  BuiltInStrategies.DIAGONAL, BuiltInStrategies.PERIMETER, BuiltInStrategies.FIXED,
  CustomPresets.TABLET_FRIENDLY, CustomPresets.COMPACT_FIRST, CustomPresets.TV_SAFE, CustomPresets.WEARABLE,
  CustomPresets.GAME_HUD, CustomPresets.READABLE_TEXT
];

const registered: Map<string, ScalingStrategy> = new Map<string, ScalingStrategy>();
let defaultStrategy: ScalingStrategy = BuiltInStrategies.SCALED;

/** Makes `strategy` available by its id. An earlier one with the same id is replaced. */
export function registerStrategy(strategy: ScalingStrategy): ScalingStrategy {
  registered.set(strategy.id, strategy);
  mainScope.invalidate();
  return strategy;
}

export function unregisterStrategy(id: string): void {
  if (registered.delete(id)) {
    if (defaultStrategy.id === id) {
      defaultStrategy = BuiltInStrategies.SCALED;
    }
    mainScope.invalidate();
  }
}

/** Forgets every registered strategy, the default included. */
export function clearStrategies(): void {
  registered.clear();
  defaultStrategy = BuiltInStrategies.SCALED;
  mainScope.invalidate();
}

/** The strategy with this id: yours first, then the built-ins and the presets. */
export function findStrategy(id: string): ScalingStrategy | undefined {
  return registered.get(id) ??
    PROVIDED.find((strategy: ScalingStrategy) => strategy.id.toLowerCase() === id.toLowerCase());
}

/** Ids of the strategies that the app registered. */
export function strategyIds(): string[] {
  return Array.from(registered.keys());
}

/** Defines a strategy from its fields and registers it. */
export function defineStrategy(spec: StrategySpec): ScalingStrategy {
  let parent: ScalingStrategy | undefined = undefined;
  if (spec.extends !== undefined) {
    parent = findStrategy(spec.extends);
    if (parent === undefined) {
      throw new RangeError(`'${spec.id}' extends '${spec.extends}', which does not exist`);
    }
  }
  return registerStrategy(fromSpec(spec, parent?.config));
}

/**
 * Reads the JSON shared by every AppDimens library, registers its strategies and applies its default. When anything in
 * it is wrong, it throws an error that says where, and nothing changes.
 */
export function loadStrategies(json: string): Map<string, ScalingStrategy> {
  const document: StrategiesDocument = readDocument(json, (id: string) => findStrategy(id)?.config);
  const loaded = new Map<string, ScalingStrategy>();
  document.strategies.forEach((config: ScalingConfig, id: string) => {
    loaded.set(id, new ScalingStrategy(id, config));
  });
  loaded.forEach((strategy: ScalingStrategy, id: string) => registered.set(id, strategy));
  const defaultId = document.defaultId;
  if (defaultId !== undefined) {
    defaultStrategy = findStrategy(defaultId) ?? defaultStrategy;
  }
  mainScope.invalidate();
  return loaded;
}

class ExportedDocument {
  readonly version: number = 1;
  default?: string;
  strategies: StrategySpec[] = [];
}

/** The registered strategies as JSON that {@link loadStrategies} and the other AppDimens libraries read. */
export function exportStrategies(): string {
  const document = new ExportedDocument();
  document.default = defaultStrategy === BuiltInStrategies.SCALED ? undefined : defaultStrategy.id;
  document.strategies = Array.from(registered.values()).map((strategy: ScalingStrategy) => strategy.toSpec());
  return JSON.stringify(document, null, 2);
}

/** Strategy used by {@link cdp} and {@link csp} when none is given. */
export function getDefaultStrategy(): ScalingStrategy {
  return defaultStrategy;
}

/** Changes the default. The start is `scaled`, so `cdp(16)` equals `sdp(16)`. */
export function setDefaultStrategy(strategy: ScalingStrategy | string): void {
  defaultStrategy = pickStrategy(strategy);
  mainScope.invalidate();
}

/** How many text formulas are kept ready. The rest still work, but are read each time. */
const MAX_FORMULAS: number = 256;
const formulas: Map<string, ScalingStrategy> = new Map<string, ScalingStrategy>();
let unnamed: number = 0;

function configOf(formula?: Expression, code?: FormulaFunction, factor?: FactorFunction): ScalingConfig {
  const config = new ScalingConfig();
  config.formula = formula;
  config.code = code;
  if (factor !== undefined) {
    config.curve = new Curve(CurveType.CODE, 0, [], undefined, factor);
  }
  return config;
}

/**
 * A strategy whose formula is the final value. As text it can live in JSON; as code it can call anything:
 *
 * ```
 * const hud = scalingFormula('base * pow(sw / 360, 0.8)');
 * const card = scalingFormula((base, screen) => screen.device === DeviceClass.TABLET ? base * 1.2 : base);
 * ```
 *
 * It is registered only when it gets an `id`.
 */
export function scalingFormula(formula: string | FormulaFunction, id?: string): ScalingStrategy {
  if (typeof formula === 'string') {
    if (id !== undefined) {
      return registerStrategy(new ScalingStrategy(id, configOf(Expression.formula(formula))));
    }
    let shared = formulas.get(formula);
    if (shared === undefined) {
      shared = new ScalingStrategy(`formula:${formula}`, configOf(Expression.formula(formula)));
      if (formulas.size < MAX_FORMULAS) {
        formulas.set(formula, shared);
      }
    }
    return shared;
  }
  const strategy = new ScalingStrategy(id ?? `formula#${++unnamed}`, configOf(undefined, formula));
  return id === undefined ? strategy : registerStrategy(strategy);
}

/**
 * A strategy whose code returns the factor. It runs once per window:
 *
 * ```
 * const product = customScaleStrategy((screen) => clamp(screen.width / 360, 0.85, 1.8));
 * ```
 *
 * It is registered only when it gets an `id`.
 */
export function customScaleStrategy(factor: FactorFunction, id?: string): ScalingStrategy {
  const strategy = new ScalingStrategy(id ?? `scale#${++unnamed}`, configOf(undefined, undefined, factor));
  return id === undefined ? strategy : registerStrategy(strategy);
}

function looksLikeId(text: string): boolean {
  for (let i = 0; i < text.length; i++) {
    const c = text.charAt(i);
    const letter = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z');
    if (!letter && !(c >= '0' && c <= '9') && c !== '_' && c !== '-') {
      return false;
    }
  }
  return true;
}

function pickStrategy(strategy?: ScalingStrategy | string): ScalingStrategy {
  if (strategy === undefined) {
    return defaultStrategy;
  }
  if (typeof strategy !== 'string') {
    return strategy;
  }
  const found = findStrategy(strategy);
  if (found !== undefined) {
    return found;
  }
  if (strategy !== 'base' && looksLikeId(strategy)) {
    throw new RangeError(`there is no strategy '${strategy}'. Registered: ${strategyIds().join(', ') || 'none'}`);
  }
  return scalingFormula(strategy);
}

/** Size in vp with a strategy, the id of one, or a text formula. Without it, the default strategy. */
export function cdp(value: number, strategy?: ScalingStrategy | string, scope: DimenScope = mainScope): number {
  return pickStrategy(strategy).resolve(scope.screen).scale(value);
}

/** Like {@link cdp}, in physical pixels. */
export function cdpPx(value: number, strategy?: ScalingStrategy | string, scope: DimenScope = mainScope): number {
  return cdp(value, strategy, scope) * scope.screen.density;
}

/** Text size in fp, with the font policy of the strategy. Use it in `fontSize`. */
export function csp(value: number, strategy?: ScalingStrategy | string, scope: DimenScope = mainScope): number {
  return pickStrategy(strategy).resolve(scope.screen).scaleFp(value);
}

/** Like {@link csp}, in physical pixels and with the user's font size already applied. */
export function cspPx(value: number, strategy?: ScalingStrategy | string, scope: DimenScope = mainScope): number {
  return pickStrategy(strategy).resolve(scope.screen).scaleText(value) * scope.screen.density;
}

/** `value` kept between `min` and `max`. Handy in code strategies. */
export function clamp(value: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, value));
}

/** The point `t` of the way from `a` to `b`. */
export function lerp(a: number, b: number, t: number): number {
  return a + (b - a) * t;
}
