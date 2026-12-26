// Adapter for the conformance kit of the AppDimens family:
//
//   python3 <hub>/conformance/run.py -- node conformance/adapter.cjs
//
// It runs the ArkTS sources of this repository in Node. Every number comes from a public function of the library.
const fs = require('node:fs');
const path = require('node:path');
const load = require('../tools/load.cjs');

const lib = load();
const [requestsFile, answersFile] = process.argv.slice(2);
const PREFIX = {
  scaled: '', auto: 'a', percent: 'p', power: 'pw', fluid: 'f', interpolated: 'i', logarithmic: 'log', diagonal: 'dg',
  perimeter: 'pr', fit: 'ft', fill: 'fl', density: 'd',
};

const screenOf = (s) => new lib.ScreenInfo(s);
const use = (s) => lib.mainScope.update(screenOf(s));
const value = (v) => (Number.isFinite(v) ? { value: v } : { nonFinite: true });
/** Only an error raised inside the library is a refusal: a mistake in this file must stop the run. */
const refusal = (error) => {
  const origin = error.stack.split('\n').find((line) => line.trim().startsWith('at '));
  if (!origin.includes(path.join('library', 'src', 'main', 'ets'))) throw error;
};
const documents = new Map();

function physical(c) {
  lib.mainScope.updateFrom({ width: 300, height: 533, density: c.density, fontScale: c.fontScale });
  lib.setPhysicalPpi(c.ppi);
}

function answer(op, c) {
  switch (op) {
    case 'factor':
      return value(lib.computeFactor(c.strategy, screenOf(c.screen), c.qualifier, c.inverter, c.aspectRatio, c.ignoreMultiWindow,
        c.sensitivity ?? undefined));
    case 'name':
      use(c.screen);
      return value(lib[c.name](c.base));
    case 'size': {
      use(c.screen);
      const size = lib[`${PREFIX[c.strategy]}s${c.kind}${c.px ? 'Px' : ''}`](c.base);
      // `ssp` and `sem` are in fp: ArkUI multiplies them by the font scale when it draws.
      return value(c.px || c.kind === 'dp' ? size : size * c.screen.fontScale);
    }
    case 'space':
      use(c.screen);
      return value({ SMALL_WIDTH: lib.spaceSw, WIDTH: lib.spaceW, HEIGHT: lib.spaceH }[c.axis](c.percent));
    case 'unit':
      physical(c);
      return value({ dp: lib.toVp, px: lib.toPx, sp: lib.toFp }[c.to](c.value, c.unit));
    case 'radius':
      physical(c);
      return value((c.from === 'diameter' ? lib.radiusFromDiameter : lib.radiusFromCircumference)(c.value, c.unit === 'dp' ? 'vp' : c.unit));
    case 'resize':
      return value(new lib.ResizeRange(c.min, c.max, c.step).largestFitting((size) => size <= c.limit));
    case 'resizeSteps': {
      const range = new lib.ResizeRange(c.min, c.max, c.step);
      return { count: range.count, first: range.at(0), last: range.at(range.count - 1) };
    }
    case 'expression': {
      let strategy;
      try {
        strategy = lib.scalingFormula(c.formula);
      } catch (error) {
        refusal(error);
        return { error: true };
      }
      return value(strategy.resolve(screenOf(c.screen)).scale(c.base));
    }
    case 'document':
      lib.clearStrategies();
      try {
        lib.loadStrategies(c.document);
        return { accepted: true };
      } catch (error) {
        refusal(error);
        return { accepted: false };
      }
    case 'custom': {
      if (!documents.has(c.document)) {
        lib.clearStrategies();
        documents.set(c.document, lib.loadStrategies(c.document));
      }
      const result = documents.get(c.document).get(c.strategy).resolve(screenOf(c.screen));
      return { factor: result.factor, dp: result.scale(c.base), spDp: result.scaleText(c.base), rules: [...result.appliedRules] };
    }
    default:
      return { unsupported: op };
  }
}

const lines = fs.readFileSync(requestsFile, 'utf8').trim().split('\n').map((line) => {
  const { id, op, in: given } = JSON.parse(line);
  return JSON.stringify({ ...answer(op, given), id });
});
fs.writeFileSync(answersFile, `${lines.join('\n')}\n`);
