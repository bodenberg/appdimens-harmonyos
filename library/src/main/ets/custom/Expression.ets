// The text formulas of the custom strategies: `base * pow(sw / 360, 0.8)`. A formula is checked when it is loaded and
// turned into a flat list of steps, so using it allocates nothing and cannot run code of the host.

/** Names that a formula can read. A curve cannot read the last three. The order is the order of the value slots. */
const NAMES: ReadonlyArray<string> = [
  'sw', 'width', 'height', 'shortSide', 'longSide', 'diagonal', 'perimeter', 'aspectRatio', 'density', 'fontScale',
  'landscape', 'portrait', 'multiWindow', 'phone', 'tablet', 'desktop', 'tv', 'watch', 'car', 'vr', 'pi', 'e',
  'ratio', 'axis', 'ref', 'refWidth', 'refHeight',
  'base', 'scaled', 'factor'
];

/** How many value slots {@link Expression.evaluate} needs. */
export const VARIABLE_COUNT: number = 30;
export const CURVE_VARIABLE_COUNT: number = 27;
export const SLOT_BASE: number = 27;
export const SLOT_SCALED: number = 28;
export const SLOT_FACTOR: number = 29;

/** Names available in a `formula`. */
export const FORMULA_VARIABLES: ReadonlyArray<string> = NAMES;
/** Names available in the `expression` of a curve. */
export const CURVE_VARIABLES: ReadonlyArray<string> = NAMES.slice(0, CURVE_VARIABLE_COUNT);

/** Deepest nesting accepted, so that a hostile text cannot exhaust the stack. */
const MAX_DEPTH: number = 200;

enum Op {
  NUMBER,
  VARIABLE,
  NEGATE,
  NOT,
  SELECT,
  AND,
  OR,
  EQUAL,
  NOT_EQUAL,
  LESS,
  LESS_EQUAL,
  GREATER,
  GREATER_EQUAL,
  ADD,
  SUBTRACT,
  MULTIPLY,
  DIVIDE,
  REMAINDER,
  POWER,
  MIN,
  MAX,
  CLAMP,
  SQRT,
  LN,
  LOG10,
  LOG2,
  EXP,
  ABS,
  SIGN,
  FLOOR,
  CEIL,
  ROUND,
  LERP,
  STEP,
  SMOOTHSTEP
}

class FunctionInfo {
  readonly op: Op;
  readonly min: number;
  readonly max: number;

  constructor(op: Op, min: number, max: number = min) {
    this.op = op;
    this.min = min;
    this.max = max;
  }
}

const FUNCTIONS: Map<string, FunctionInfo> = new Map<string, FunctionInfo>([
  ['min', new FunctionInfo(Op.MIN, 1, Number.MAX_SAFE_INTEGER)],
  ['max', new FunctionInfo(Op.MAX, 1, Number.MAX_SAFE_INTEGER)],
  ['clamp', new FunctionInfo(Op.CLAMP, 3)],
  ['pow', new FunctionInfo(Op.POWER, 2)],
  ['sqrt', new FunctionInfo(Op.SQRT, 1)],
  ['ln', new FunctionInfo(Op.LN, 1)],
  ['log', new FunctionInfo(Op.LN, 1)],
  ['log10', new FunctionInfo(Op.LOG10, 1)],
  ['log2', new FunctionInfo(Op.LOG2, 1)],
  ['exp', new FunctionInfo(Op.EXP, 1)],
  ['abs', new FunctionInfo(Op.ABS, 1)],
  ['sign', new FunctionInfo(Op.SIGN, 1)],
  ['floor', new FunctionInfo(Op.FLOOR, 1)],
  ['ceil', new FunctionInfo(Op.CEIL, 1)],
  ['round', new FunctionInfo(Op.ROUND, 1)],
  ['lerp', new FunctionInfo(Op.LERP, 3)],
  ['step', new FunctionInfo(Op.STEP, 2)],
  ['smoothstep', new FunctionInfo(Op.SMOOTHSTEP, 3)]
]);

/** One step. `operand` is the number, the slot of the variable or the count of arguments. */
class Instruction {
  readonly op: Op;
  readonly operand: number;

  constructor(op: Op, operand: number = 0) {
    this.op = op;
    this.operand = operand;
  }

  /** How many values the step takes from the stack. Every step leaves one. */
  get inputs(): number {
    switch (this.op) {
      case Op.NUMBER:
      case Op.VARIABLE:
        return 0;
      case Op.MIN:
      case Op.MAX:
        return this.operand;
      case Op.SELECT:
      case Op.CLAMP:
      case Op.LERP:
      case Op.SMOOTHSTEP:
        return 3;
      case Op.NEGATE:
      case Op.NOT:
      case Op.SQRT:
      case Op.LN:
      case Op.LOG10:
      case Op.LOG2:
      case Op.EXP:
      case Op.ABS:
      case Op.SIGN:
      case Op.FLOOR:
      case Op.CEIL:
      case Op.ROUND:
        return 1;
      default:
        return 2;
    }
  }
}

function flag(value: boolean): number {
  return value ? 1 : 0;
}

export function smoothstep(edge0: number, edge1: number, x: number): number {
  const t = Math.max(0, Math.min(1, (x - edge0) / (edge1 - edge0)));
  return t * t * (3 - 2 * t);
}

function isDigit(c: string): boolean {
  return c >= '0' && c <= '9';
}

function isLetter(c: string): boolean {
  return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c === '_';
}

class Parser {
  private readonly text: string;
  private readonly variables: number;
  private readonly program: Instruction[] = [];
  private at: number = 0;
  private depth: number = 0;

  constructor(text: string, variables: number) {
    this.text = text;
    this.variables = variables;
  }

  parse(): Instruction[] {
    if (this.text.trim() === '') {
      throw this.error('the expression is empty');
    }
    this.ternary();
    this.skipSpaces();
    if (this.at < this.text.length) {
      throw this.error(`unexpected '${this.text.charAt(this.at)}'`);
    }
    return this.program;
  }

  private emit(op: Op, operand: number = 0): void {
    this.program.push(new Instruction(op, operand));
  }

  private enter(): void {
    this.depth++;
    if (this.depth > MAX_DEPTH) {
      throw this.error(`more than ${MAX_DEPTH} levels of nesting`);
    }
  }

  private ternary(): void {
    this.enter();
    this.or();
    if (this.eat('?')) {
      this.ternary();
      if (!this.eat(':')) {
        throw this.error("expected ':'");
      }
      this.ternary();
      this.emit(Op.SELECT);
    }
    this.depth--;
  }

  private or(): void {
    this.and();
    while (this.eat('||')) {
      this.and();
      this.emit(Op.OR);
    }
  }

  private and(): void {
    this.comparison();
    while (this.eat('&&')) {
      this.comparison();
      this.emit(Op.AND);
    }
  }

  private comparison(): void {
    this.sum();
    const op = this.comparisonOperator();
    if (op !== undefined) {
      this.sum();
      this.emit(op);
    }
  }

  private comparisonOperator(): Op | undefined {
    if (this.eat('==')) {
      return Op.EQUAL;
    }
    if (this.eat('!=')) {
      return Op.NOT_EQUAL;
    }
    if (this.eat('<=')) {
      return Op.LESS_EQUAL;
    }
    if (this.eat('>=')) {
      return Op.GREATER_EQUAL;
    }
    if (this.eat('<')) {
      return Op.LESS;
    }
    return this.eat('>') ? Op.GREATER : undefined;
  }

  private sum(): void {
    this.product();
    while (true) {
      if (this.eat('+')) {
        this.product();
        this.emit(Op.ADD);
      } else if (this.eat('-')) {
        this.product();
        this.emit(Op.SUBTRACT);
      } else {
        return;
      }
    }
  }

  private product(): void {
    this.unary();
    while (true) {
      if (this.eat('*')) {
        this.unary();
        this.emit(Op.MULTIPLY);
      } else if (this.eat('/')) {
        this.unary();
        this.emit(Op.DIVIDE);
      } else if (this.eat('%')) {
        this.unary();
        this.emit(Op.REMAINDER);
      } else {
        return;
      }
    }
  }

  private unary(): void {
    this.enter();
    if (this.eat('-')) {
      this.unary();
      this.emit(Op.NEGATE);
    } else if (this.eat('+')) {
      this.unary();
    } else if (!this.startsWith('!=') && this.eat('!')) {
      this.unary();
      this.emit(Op.NOT);
    } else {
      this.primary();
      // Right associative, and tighter than a minus on its left.
      if (this.eat('^')) {
        this.unary();
        this.emit(Op.POWER);
      }
    }
    this.depth--;
  }

  private primary(): void {
    this.skipSpaces();
    if (this.at >= this.text.length) {
      throw this.error('unexpected end');
    }
    const c = this.text.charAt(this.at);
    if (c === '(') {
      this.at++;
      this.ternary();
      if (!this.eat(')')) {
        throw this.error("expected ')'");
      }
    } else if (isDigit(c) || c === '.') {
      this.number();
    } else if (isLetter(c)) {
      this.name();
    } else {
      throw this.error(`unexpected '${c}'`);
    }
  }

  private name(): void {
    const start = this.at;
    while (this.at < this.text.length && (isLetter(this.text.charAt(this.at)) || isDigit(this.text.charAt(this.at)))) {
      this.at++;
    }
    const name = this.text.substring(start, this.at);
    if (this.eat('(')) {
      this.call(name, start);
      return;
    }
    if (name === 'true' || name === 'false') {
      this.emit(Op.NUMBER, flag(name === 'true'));
      return;
    }
    const slot = NAMES.indexOf(name);
    if (slot < 0 || slot >= this.variables) {
      this.at = start;
      throw this.error(`unknown name '${name}'. Available: ${NAMES.slice(0, this.variables).join(', ')}`);
    }
    this.emit(Op.VARIABLE, slot);
  }

  private call(name: string, start: number): void {
    let count = 0;
    if (!this.eat(')')) {
      do {
        this.ternary();
        count++;
      } while (this.eat(','));
      if (!this.eat(')')) {
        throw this.error("expected ')'");
      }
    }
    const info = FUNCTIONS.get(name);
    if (info === undefined) {
      this.at = start;
      throw this.error(`unknown function '${name}'`);
    }
    if (count < info.min || count > info.max) {
      this.at = start;
      throw this.error(`'${name}' takes ${info.min}${info.max > info.min ? ' or more' : ''} arguments, got ${count}`);
    }
    this.emit(info.op, count);
  }

  private digits(): number {
    const start = this.at;
    while (this.at < this.text.length && isDigit(this.text.charAt(this.at))) {
      this.at++;
    }
    return this.at - start;
  }

  private number(): void {
    const start = this.at;
    let count = this.digits();
    if (this.text.charAt(this.at) === '.') {
      this.at++;
      count += this.digits();
    }
    const mantissa = this.at;
    const mark = this.text.charAt(this.at);
    if (mark === 'e' || mark === 'E') {
      this.at++;
      const sign = this.text.charAt(this.at);
      if (sign === '+' || sign === '-') {
        this.at++;
      }
      if (this.digits() === 0) {
        this.at = mantissa;
      }
    }
    const text = this.text.substring(start, this.at);
    const value = Number.parseFloat(text);
    if (count === 0 || !Number.isFinite(value)) {
      this.at = start;
      throw this.error(`invalid number '${text}'`);
    }
    this.emit(Op.NUMBER, value);
  }

  private skipSpaces(): void {
    while (this.at < this.text.length && this.text.charAt(this.at).trim() === '') {
      this.at++;
    }
  }

  private startsWith(token: string): boolean {
    this.skipSpaces();
    return this.text.startsWith(token, this.at);
  }

  private eat(token: string): boolean {
    if (!this.startsWith(token)) {
      return false;
    }
    this.at += token.length;
    return true;
  }

  private error(message: string): Error {
    return new SyntaxError(`${message} (position ${this.at + 1} of "${this.text}")`);
  }
}

/** Largest number of values that `program` keeps on the stack. */
function stackSize(program: ReadonlyArray<Instruction>): number {
  let size = 0;
  let largest = 0;
  program.forEach((step: Instruction) => {
    size += 1 - step.inputs;
    largest = Math.max(largest, size);
  });
  return largest;
}

/** True when the steps `from` to `to` (excluded) are a whole formula that reads neither base, scaled nor factor. */
function isScreenOnly(program: ReadonlyArray<Instruction>, from: number, to: number): boolean {
  let size = 0;
  for (let i = from; i < to; i++) {
    const step = program[i];
    if (step.inputs > size || (step.op === Op.VARIABLE && step.operand >= CURVE_VARIABLE_COUNT)) {
      return false;
    }
    size += 1 - step.inputs;
  }
  return size === 1;
}

function isBase(step: Instruction): boolean {
  return step.op === Op.VARIABLE && step.operand === SLOT_BASE;
}

/** A checked formula. Immutable. */
export class Expression {
  readonly source: string;
  private readonly program: ReadonlyArray<Instruction>;
  private readonly stack: Float64Array;

  private constructor(source: string, program: ReadonlyArray<Instruction>) {
    this.source = source;
    this.program = program;
    this.stack = new Float64Array(stackSize(program));
  }

  /** Reads a `formula`. Throws a SyntaxError that says what is wrong and where. */
  static formula(source: string): Expression {
    return new Expression(source, new Parser(source, VARIABLE_COUNT).parse());
  }

  /** Reads the `expression` of a curve, which cannot use `base`, `scaled` or `factor`. */
  static curve(source: string): Expression {
    return new Expression(source, new Parser(source, CURVE_VARIABLE_COUNT).parse());
  }

  /**
   * `E` when the formula is `base * E` or `E * base` and `E` depends only on the window. Then `E` can be computed once
   * per window and each value costs one multiplication.
   */
  screenFactor(): Expression | undefined {
    const program = this.program;
    const last = program.length - 1;
    if (last === 0) {
      return isBase(program[0]) ? new Expression('1', [new Instruction(Op.NUMBER, 1)]) : undefined;
    }
    if (program[last].op !== Op.MULTIPLY) {
      return undefined;
    }
    if (isBase(program[0]) && isScreenOnly(program, 1, last)) {
      return new Expression(this.source, program.slice(1, last));
    }
    if (isBase(program[last - 1]) && isScreenOnly(program, 0, last - 1)) {
      return new Expression(this.source, program.slice(0, last - 1));
    }
    return undefined;
  }

  /** Result for the values of the names. It may not be finite, for example after a division by zero. */
  evaluate(values: Float64Array): number {
    const stack = this.stack;
    let top = -1;
    for (let i = 0; i < this.program.length; i++) {
      const step = this.program[i];
      top += 1 - step.inputs;
      // The arguments of the step start at `top`, where the result goes.
      switch (step.op) {
        case Op.NUMBER:
          stack[top] = step.operand;
          break;
        case Op.VARIABLE:
          stack[top] = values[step.operand];
          break;
        case Op.NEGATE:
          stack[top] = -stack[top];
          break;
        case Op.NOT:
          stack[top] = flag(stack[top] === 0);
          break;
        case Op.SELECT:
          stack[top] = stack[top] !== 0 ? stack[top + 1] : stack[top + 2];
          break;
        case Op.AND:
          stack[top] = flag(stack[top] !== 0 && stack[top + 1] !== 0);
          break;
        case Op.OR:
          stack[top] = flag(stack[top] !== 0 || stack[top + 1] !== 0);
          break;
        case Op.EQUAL:
          stack[top] = flag(stack[top] === stack[top + 1]);
          break;
        case Op.NOT_EQUAL:
          stack[top] = flag(stack[top] !== stack[top + 1]);
          break;
        case Op.LESS:
          stack[top] = flag(stack[top] < stack[top + 1]);
          break;
        case Op.LESS_EQUAL:
          stack[top] = flag(stack[top] <= stack[top + 1]);
          break;
        case Op.GREATER:
          stack[top] = flag(stack[top] > stack[top + 1]);
          break;
        case Op.GREATER_EQUAL:
          stack[top] = flag(stack[top] >= stack[top + 1]);
          break;
        case Op.ADD:
          stack[top] += stack[top + 1];
          break;
        case Op.SUBTRACT:
          stack[top] -= stack[top + 1];
          break;
        case Op.MULTIPLY:
          stack[top] *= stack[top + 1];
          break;
        case Op.DIVIDE:
          stack[top] /= stack[top + 1];
          break;
        case Op.REMAINDER:
          stack[top] %= stack[top + 1];
          break;
        case Op.POWER:
          stack[top] = Math.pow(stack[top], stack[top + 1]);
          break;
        case Op.MIN:
          for (let k = 1; k < step.operand; k++) {
            stack[top] = Math.min(stack[top], stack[top + k]);
          }
          break;
        case Op.MAX:
          for (let k = 1; k < step.operand; k++) {
            stack[top] = Math.max(stack[top], stack[top + k]);
          }
          break;
        case Op.CLAMP:
          stack[top] = Math.max(stack[top + 1], Math.min(stack[top + 2], stack[top]));
          break;
        case Op.SQRT:
          stack[top] = Math.sqrt(stack[top]);
          break;
        case Op.LN:
          stack[top] = Math.log(stack[top]);
          break;
        case Op.LOG10:
          stack[top] = Math.log10(stack[top]);
          break;
        case Op.LOG2:
          stack[top] = Math.log2(stack[top]);
          break;
        case Op.EXP:
          stack[top] = Math.exp(stack[top]);
          break;
        case Op.ABS:
          stack[top] = Math.abs(stack[top]);
          break;
        case Op.SIGN:
          stack[top] = Math.sign(stack[top]);
          break;
        case Op.FLOOR:
          stack[top] = Math.floor(stack[top]);
          break;
        case Op.CEIL:
          stack[top] = Math.ceil(stack[top]);
          break;
        case Op.ROUND:
          stack[top] = Math.floor(stack[top] + 0.5);
          break;
        case Op.LERP:
          stack[top] += (stack[top + 1] - stack[top]) * stack[top + 2];
          break;
        case Op.STEP:
          stack[top] = flag(!(stack[top + 1] < stack[top]));
          break;
        default:
          stack[top] = smoothstep(stack[top], stack[top + 1], stack[top + 2]);
          break;
      }
    }
    return stack[0];
  }
}
