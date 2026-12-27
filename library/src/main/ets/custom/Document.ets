import { DeviceClass, Orientation } from '../core/Types';
import { Expression } from './Expression';
import {
  Breakpoint,
  Curve,
  CurveType,
  Range,
  ScalingAxis,
  ScalingCondition,
  ScalingConfig,
  ScalingPatch,
  ScalingRule
} from './Model';

// Reads strategies. The same code reads the objects written in ArkTS and the ones that come from JSON, so nothing about
// their types is taken for granted.

const FORMAT_VERSION: number = 1;
const MAX_JSON_LEVELS: number = 64;
const AXES: ReadonlyArray<ScalingAxis> = [
  ScalingAxis.SMALLEST_WIDTH, ScalingAxis.WIDTH, ScalingAxis.HEIGHT, ScalingAxis.MIN, ScalingAxis.MAX,
  ScalingAxis.DIAGONAL, ScalingAxis.PERIMETER
];
const DEVICES: ReadonlyArray<DeviceClass> = [
  DeviceClass.PHONE, DeviceClass.TABLET, DeviceClass.DESKTOP, DeviceClass.TV, DeviceClass.WATCH, DeviceClass.CAR,
  DeviceClass.VR
];

/** Finds the strategy that an `extends` or a `default` names outside the document. */
export type ParentLookup = (id: string) => ScalingConfig | undefined;

/** An object of the document together with its place in it, for the messages. */
class Reader {
  readonly path: string;
  private readonly fields: Record<string, Object | null | undefined>;

  constructor(source: Object, path: string) {
    this.path = path;
    this.fields = source as Record<string, Object | null | undefined>;
  }

  /** The field, or undefined when it is absent or null. */
  get(key: string): Object | undefined {
    return this.fields[key] ?? undefined;
  }

  isNull(key: string): boolean {
    return this.fields[key] === null;
  }

  at(key: string): string {
    return `${this.path}.${key}`;
  }

  number(key: string): number | undefined {
    const value = this.get(key);
    if (value === undefined) {
      return undefined;
    }
    if (typeof value !== 'number' || !Number.isFinite(value)) {
      throw new TypeError(`${this.at(key)} must be a finite number`);
    }
    return value;
  }

  boolean(key: string): boolean | undefined {
    const value = this.get(key);
    if (value !== undefined && typeof value !== 'boolean') {
      throw new TypeError(`${this.at(key)} must be true or false`);
    }
    return value as boolean | undefined;
  }

  text(key: string): string | undefined {
    const value = this.get(key);
    if (value !== undefined && typeof value !== 'string') {
      throw new TypeError(`${this.at(key)} must be text`);
    }
    return value as string | undefined;
  }

  object(key: string): Reader | undefined {
    const value = this.get(key);
    return value === undefined ? undefined : readerOf(value, this.at(key));
  }

  list(key: string): Object[] | undefined {
    const value = this.get(key);
    if (value === undefined) {
      return undefined;
    }
    if (!Array.isArray(value)) {
      throw new TypeError(`${this.at(key)} must be a list`);
    }
    return value as Object[];
  }

  range(key: string): Range {
    const range = this.object(key);
    return range === undefined ? new Range() : new Range(range.number('min'), range.number('max'));
  }
}

function readerOf(value: Object | null | undefined, path: string): Reader {
  if (value === null || value === undefined || typeof value !== 'object' || Array.isArray(value)) {
    throw new TypeError(`${path} must be an object`);
  }
  return new Reader(value, path);
}

function oneOf(value: string, accepted: ReadonlyArray<string>, path: string): string {
  const found = accepted.find((name: string) => name.toLowerCase() === value.toLowerCase());
  if (found === undefined) {
    throw new TypeError(`${path}: '${value}' is not one of ${accepted.join(', ')}`);
  }
  return found;
}

function withPath(path: string, read: () => Expression): Expression {
  try {
    return read();
  } catch (error) {
    throw new SyntaxError(`${path}: ${(error as Error).message}`);
  }
}

function readPoints(curve: Reader): Breakpoint[] {
  const list = curve.list('points');
  if (list === undefined || list.length === 0) {
    throw new TypeError(`${curve.at('points')} must have at least one point`);
  }
  const points = list.map((item: Object, index: number): Breakpoint => {
    const point = readerOf(item, `${curve.at('points')}[${index}]`);
    const at = point.number('at');
    const factor = point.number('factor');
    if (at === undefined || factor === undefined) {
      throw new TypeError(`${point.path} needs 'at' and 'factor'`);
    }
    if (at < 0) {
      throw new RangeError(`${point.at('at')} must be 0 or more`);
    }
    return new Breakpoint(at, factor);
  });
  return points.sort((a: Breakpoint, b: Breakpoint) => a.at - b.at);
}

function readCurve(source: Reader): Curve | undefined {
  const value = source.get('curve');
  if (value === undefined) {
    return undefined;
  }
  const named: Record<string, Object> = { 'type': value };
  const curve = typeof value === 'string' ? new Reader(named, source.at('curve')) :
    readerOf(value, source.at('curve'));
  const type = curve.text('type');
  switch (type) {
    case CurveType.LINEAR:
      return new Curve(CurveType.LINEAR);
    case CurveType.POWER:
      return new Curve(CurveType.POWER, curve.number('exponent') ?? 0.75);
    case CurveType.LOGARITHMIC:
      return new Curve(CurveType.LOGARITHMIC, curve.number('k') ?? 0.4);
    case CurveType.INTERPOLATED:
      return new Curve(CurveType.INTERPOLATED, curve.number('t') ?? 0.5);
    case CurveType.CONSTANT:
      return new Curve(CurveType.CONSTANT, curve.number('factor') ?? 1);
    case CurveType.BREAKPOINTS:
      return new Curve(CurveType.BREAKPOINTS, 0, readPoints(curve));
    case CurveType.EXPRESSION: {
      const text = curve.text('expression');
      if (text === undefined) {
        throw new TypeError(`${curve.at('expression')} is required`);
      }
      return new Curve(CurveType.EXPRESSION, 0, [],
        withPath(curve.at('expression'), () => Expression.curve(text)));
    }
    default:
      throw new TypeError(`${curve.at('type')}: '${type}' is not one of linear, power, logarithmic, interpolated, ` +
        'constant, breakpoints, expression');
  }
}

function readFontScale(source: Reader, patch: ScalingPatch): void {
  const value = source.get('fontScale');
  if (value === undefined) {
    return;
  }
  if (typeof value === 'string') {
    if (value !== 'follow' && value !== 'ignore') {
      throw new TypeError(`${source.at('fontScale')} must be "follow", "ignore" or {"max": number}`);
    }
    patch.ignoreFontScale = value === 'ignore';
    patch.maxFontScale = Number.POSITIVE_INFINITY;
    return;
  }
  const policy = readerOf(value, source.at('fontScale'));
  const max = policy.number('max');
  if (max === undefined || max <= 0) {
    throw new RangeError(`${policy.at('max')} must be a number above 0`);
  }
  patch.ignoreFontScale = false;
  patch.maxFontScale = max;
}

function readAspectRatio(source: Reader, patch: ScalingPatch): void {
  const value = source.get('aspectRatio');
  if (value === undefined) {
    return;
  }
  if (typeof value === 'boolean') {
    patch.aspectRatio = value;
    return;
  }
  const aspectRatio = readerOf(value, source.at('aspectRatio'));
  patch.aspectRatio = aspectRatio.boolean('enabled') ?? true;
  patch.sensitivity = aspectRatio.number('sensitivity') ?? patch.sensitivity;
}

function readFields(source: Reader): ScalingPatch {
  const patch = new ScalingPatch();
  const reference = source.object('reference');
  if (reference !== undefined) {
    patch.referenceWidth = reference.number('width') ?? 300;
    patch.referenceHeight = reference.number('height') ?? 533;
    if (patch.referenceWidth <= 0 || patch.referenceHeight <= 0) {
      throw new RangeError(`${reference.path} must be larger than 0`);
    }
  }
  const axis = source.text('axis');
  if (axis !== undefined) {
    patch.axis = oneOf(axis, AXES, source.at('axis')) as ScalingAxis;
  }
  patch.curve = readCurve(source);
  patch.multiplier = source.number('multiplier');
  const factors = source.range('clamp');
  patch.minFactor = factors.min;
  patch.maxFactor = factors.max;
  const values = source.range('valueClamp');
  patch.minValue = values.min;
  patch.maxValue = values.max;
  patch.sensitivity = source.number('sensitivity');
  readAspectRatio(source, patch);
  readFontScale(source, patch);
  patch.ignoreMultiWindow = source.boolean('ignoreMultiWindow');
  const formula = source.text('formula');
  if (formula !== undefined) {
    patch.formula = withPath(source.at('formula'), () => Expression.formula(formula));
  }
  return patch;
}

function readCondition(source: Reader | undefined): ScalingCondition {
  const condition = new ScalingCondition();
  if (source === undefined) {
    return condition;
  }
  const device = source.get('device');
  if (device !== undefined) {
    const names: Object[] = Array.isArray(device) ? device as Object[] : [device];
    condition.devices = names.map((name: Object): DeviceClass => {
      if (typeof name !== 'string') {
        throw new TypeError(`${source.at('device')} must be a name or a list of names`);
      }
      return oneOf(name, DEVICES, source.at('device')) as DeviceClass;
    });
  }
  const orientation = source.text('orientation');
  if (orientation !== undefined) {
    condition.orientation =
      oneOf(orientation, [Orientation.PORTRAIT, Orientation.LANDSCAPE], source.at('orientation')) as Orientation;
  }
  condition.smallestWidth = source.range('smallestWidth');
  condition.width = source.range('width');
  condition.height = source.range('height');
  condition.aspectRatio = source.range('aspectRatio');
  condition.multiWindow = source.boolean('multiWindow');
  return condition;
}

function checkLimits(config: ScalingConfig, path: string): void {
  if (config.minFactor !== undefined && config.maxFactor !== undefined && config.minFactor > config.maxFactor) {
    throw new RangeError(`${path}.clamp: the minimum is above the maximum`);
  }
  if ((config.minValue ?? 0) < 0 || (config.maxValue ?? 0) < 0) {
    throw new RangeError(`${path}.valueClamp must be 0 or more`);
  }
  if (config.minValue !== undefined && config.maxValue !== undefined && config.minValue > config.maxValue) {
    throw new RangeError(`${path}.valueClamp: the minimum is above the maximum`);
  }
}

/** Reads the fields and rules of one strategy on top of `parent`. */
export function readStrategy(source: Object, parent: ScalingConfig, path: string): ScalingConfig {
  const reader = readerOf(source, path);
  const config = parent.with(readFields(reader));
  if (reader.isNull('clamp')) {
    config.minFactor = undefined;
    config.maxFactor = undefined;
  }
  if (reader.isNull('valueClamp')) {
    config.minValue = undefined;
    config.maxValue = undefined;
  }
  if (reader.isNull('formula')) {
    config.formula = undefined;
  }
  const rules: ScalingRule[] = Array.from(parent.rules);
  (reader.list('rules') ?? []).forEach((item: Object, index: number) => {
    const rule = readerOf(item, `${path}.rules[${index}]`);
    const fields = rule.object('set');
    if (fields === undefined) {
      throw new TypeError(`${rule.at('set')} is required`);
    }
    rules.push(new ScalingRule(readCondition(rule.object('when')), readFields(fields), rule.text('name')));
  });
  config.rules = rules;
  checkLimits(config, path);
  rules.forEach((rule: ScalingRule, index: number) => checkLimits(config.with(rule.patch), `${path}.rules[${index}]`));
  return config;
}

/** The strategies of a document, in order, and its default. */
export class StrategiesDocument {
  readonly strategies: Map<string, ScalingConfig> = new Map<string, ScalingConfig>();
  defaultId?: string;
}

class DocumentBuilder {
  private readonly sources: Map<string, Reader> = new Map<string, Reader>();
  private readonly objects: Map<string, Object> = new Map<string, Object>();
  private readonly built: Map<string, ScalingConfig> = new Map<string, ScalingConfig>();
  private readonly lookup: ParentLookup;

  constructor(lookup: ParentLookup) {
    this.lookup = lookup;
  }

  read(root: Object | null): StrategiesDocument {
    const document = new StrategiesDocument();
    let items: Object[];
    if (Array.isArray(root)) {
      items = root as Object[];
    } else {
      const reader = readerOf(root, 'document');
      if (reader.get('strategies') === undefined && !reader.isNull('strategies')) {
        items = [root as Object];
      } else {
        const version = reader.number('version') ?? FORMAT_VERSION;
        if (version > FORMAT_VERSION) {
          throw new RangeError(`version ${version} is newer than this library understands (${FORMAT_VERSION})`);
        }
        items = reader.list('strategies') ?? [];
        if (reader.isNull('strategies')) {
          throw new TypeError('document.strategies must be a list');
        }
        document.defaultId = reader.text('default');
      }
    }
    items.forEach((item: Object, index: number) => this.add(item, index));
    this.sources.forEach((_: Reader, id: string) => document.strategies.set(id, this.build(id)));
    const defaultId = document.defaultId;
    if (defaultId !== undefined && !this.sources.has(defaultId) && this.lookup(defaultId) === undefined) {
      throw new RangeError(`default: there is no strategy '${defaultId}'`);
    }
    return document;
  }

  private add(item: Object, index: number): void {
    const reader = readerOf(item, `strategies[${index}]`);
    const id = reader.text('id');
    if (id === undefined || id.trim() === '') {
      throw new TypeError(`${reader.at('id')} is required`);
    }
    if (this.sources.has(id)) {
      throw new RangeError(`there are two strategies with the id '${id}'`);
    }
    this.sources.set(id, reader);
    this.objects.set(id, item);
  }

  /** Builds the parents first. A loop keeps the chain of `extends` from using the stack. */
  private build(id: string): ScalingConfig {
    const chain: string[] = [];
    let next: string | undefined = id;
    let config = new ScalingConfig();
    while (next !== undefined) {
      const done = this.built.get(next);
      if (done !== undefined) {
        config = done;
        break;
      }
      if (chain.includes(next)) {
        throw new RangeError(`'extends' goes in a circle: ${chain.join(' → ')} → ${next}`);
      }
      chain.push(next);
      const parent: string | undefined = this.sources.get(next)?.text('extends');
      if (parent !== undefined && !this.sources.has(parent)) {
        const outside = this.lookup(parent);
        if (outside === undefined) {
          throw new RangeError(`'${next}' extends '${parent}', which does not exist`);
        }
        config = outside;
        break;
      }
      next = parent;
    }
    for (let i = chain.length - 1; i >= 0; i--) {
      config = readStrategy(this.objects.get(chain[i]) as Object, config, chain[i]);
      this.built.set(chain[i], config);
    }
    return config;
  }
}

/** Refuses JSON nested without end, which can come from a remote file, before the parser reads it. */
function checkLevels(text: string): void {
  let levels = 0;
  let quoted = false;
  for (let i = 0; i < text.length; i++) {
    const char = text.charAt(i);
    if (quoted) {
      if (char === '\\') {
        i++;
      } else if (char === '"') {
        quoted = false;
      }
    } else if (char === '"') {
      quoted = true;
    } else if (char === '[' || char === '{') {
      levels++;
      if (levels > MAX_JSON_LEVELS) {
        throw new SyntaxError(`the text is not valid JSON: nested more than ${MAX_JSON_LEVELS} levels`);
      }
    } else if (char === ']' || char === '}') {
      levels--;
    }
  }
}

/** Reads a whole document. Nothing is kept from a document with an error. */
export function readDocument(text: string, lookup: ParentLookup): StrategiesDocument {
  let root: Object | null;
  checkLevels(text);
  try {
    root = JSON.parse(text) as Object | null;
  } catch (error) {
    throw new SyntaxError(`the text is not valid JSON: ${(error as Error).message}`);
  }
  return new DocumentBuilder(lookup).read(root);
}
