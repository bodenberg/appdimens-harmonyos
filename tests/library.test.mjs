import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { afterEach, beforeEach, describe, test } from 'node:test';
import { readFileSync } from 'node:fs';

const require = createRequire(import.meta.url);
const load = require('../tools/load.cjs');
const lib = load();
const { DeviceClass, DpQualifier, Inverter, Orientation, ResizeRange, ScreenInfo, Strategy } = lib;

const PHONE = { width: 411, height: 891, density: 2.625 };
const near = (got, expected, tolerance = 1e-9) => assert.ok(Math.abs(got - expected) <= tolerance, `${got} is not ${expected}`);

beforeEach(() => {
  lib.clearStrategies();
  lib.setPhysicalPpi(0);
  lib.mainScope.updateFrom(PHONE);
});

describe('screen', () => {
  test('fills what was not given', () => {
    const screen = new ScreenInfo({ width: 1280, height: 800 });
    assert.equal(screen.smallestWidth, 800);
    assert.equal(screen.landscape, true);
    assert.equal(screen.device, DeviceClass.TABLET);
    assert.equal(new ScreenInfo({ width: 500, height: 500 }).landscape, false);
  });

  test('refuses a window without a size', () => {
    for (const bad of [{ width: 0, height: 10 }, { width: NaN, height: 10 }, { ...PHONE, density: 0 }, { ...PHONE, fontScale: -1 }]) {
      assert.throws(() => new ScreenInfo(bad), RangeError);
    }
  });
});

describe('short names', () => {
  test('every name of the family exists', () => {
    const names = Object.keys(lib).filter((name) => /^(|p|pw|f|a|dg|fl|ft|i|log|pr|d)[shw](dp|sp|em)(|Ph|Lh|Pw|Lw)(|a|i|ia)(|Px)$/.test(name));
    assert.equal(names.length, 12 * 11 * 4 * 6);
  });

  test('text is in fp, so the font scale is applied once', () => {
    lib.mainScope.updateFrom({ ...PHONE, fontScale: 1.3 });
    near(lib.ssp(14), lib.sdp(14));
    near(lib.sspPx(14), lib.sdp(14) * 1.3 * 2.625);
    near(lib.sem(14) * 1.3, lib.sdp(14));
    near(lib.semPx(14), lib.sdpPx(14));
  });

  test('agree with the call that has options', () => {
    lib.mainScope.updateFrom({ width: 900, height: 420, smallestWidth: 420, density: 3, fontScale: 1.15, multiWindow: true });
    near(lib.pwhdpLwa(16), lib.mainScope.dp(16, { strategy: Strategy.POWER, qualifier: DpQualifier.HEIGHT, inverter: Inverter.PH_TO_LW, aspectRatio: true }));
    assert.equal(lib.logwdpi(16), 16);
    near(lib.assp(16), lib.mainScope.sp(16, { strategy: Strategy.AUTO }));
    near(lib.asspPx(16), lib.mainScope.spPx(16, { strategy: Strategy.AUTO }));
    near(lib.asem(16), lib.mainScope.em(16, { strategy: Strategy.AUTO }));
    near(lib.asdpPx(16), lib.mainScope.px(16, { strategy: Strategy.AUTO }));
  });
});

describe('scope', () => {
  test('every way of reading a size links the component to the window', () => {
    const readers = {
      sdp: () => lib.sdp(16), sdpPx: () => lib.sdpPx(16), sspPx: () => lib.sspPx(16), sem: () => lib.sem(16),
      dp: () => lib.mainScope.dp(16), dimen: () => lib.dimen(16).sdp, cdp: () => lib.cdp(16), csp: () => lib.csp(16), spaceW: () => lib.spaceW(10),
      mm: () => lib.mm(10), byOrientation: () => lib.byOrientation(1, 2), currentScreen: () => lib.currentScreen(),
      formula: () => lib.cdp(16, 'base * 2'), version: () => lib.mainScope.version,
    };
    for (const [name, read] of Object.entries(readers)) {
      const before = load.reads.count;
      read();
      assert.ok(load.reads.count > before, `${name} does not read the state`);
    }
  });

  test('only a real change is announced', () => {
    const seen = [];
    const stop = lib.mainScope.subscribe((screen) => seen.push(screen.width));
    const version = lib.mainScope.version;
    assert.equal(lib.mainScope.updateFrom(PHONE), false);
    assert.equal(lib.mainScope.version, version);
    assert.equal(lib.mainScope.updateFrom({ ...PHONE, width: 412 }), true);
    stop();
    lib.mainScope.updateFrom(PHONE);
    assert.deepEqual(seen, [412]);
  });

  test('two scopes do not mix', () => {
    const second = new lib.DimenScope(new ScreenInfo({ width: 600, height: 960 }));
    near(second.dp(16), 32);
    near(lib.sdp(16), 21.92);
    near(lib.dimen(16).inScope(second).sdp, 32);
    near(lib.cdp(16, undefined, second), 32);
  });
});

describe('values by window', () => {
  const at = (init) => lib.mainScope.updateFrom(init);

  test('the most specific rule wins', () => {
    const value = lib.dimen(10, { strategy: Strategy.DENSITY })
      .on(20, { orientation: Orientation.LANDSCAPE })
      .on(30, { minSize: 600 })
      .on(40, { minSize: 800 })
      .on(50, { device: DeviceClass.TV })
      .on(60, { device: DeviceClass.TV, minSize: 500 });
    const cases = [[{ width: 400, height: 800 }, 10], [{ width: 800, height: 400 }, 20], [{ width: 1000, height: 700 }, 30], [{ width: 800, height: 900 }, 40],
      [{ width: 960, height: 490, device: 'tv' }, 50], [{ width: 960, height: 540, device: 'tv' }, 60]];
    for (const [screen, expected] of cases) {
      at(screen);
      assert.equal(value.sdp, expected);
    }
  });

  test('a rule can follow another side', () => {
    at({ width: 900, height: 450 });
    near(lib.dimen(16).on(20, { orientation: Orientation.LANDSCAPE, follow: DpQualifier.WIDTH }).sdp, 60);
  });

  test('is immutable and refuses bad rules', () => {
    const base = lib.dimen(16);
    base.on(99, { minSize: 1 });
    near(base.sdp, 21.92);
    assert.throws(() => base.on(1, {}), RangeError);
    assert.throws(() => base.on(NaN, { minSize: 1 }), RangeError);
    assert.throws(() => lib.dimen(Infinity), RangeError);
  });

  test('options are kept through the chain', () => {
    at({ ...PHONE, multiWindow: true, fontScale: 2 });
    near(lib.dimen(16).strategy(Strategy.POWER).aspectRatio().sdp, lib.pwsdpa(16));
    assert.equal(lib.dimen(16).ignoreMultiWindow().hdp, 16);
    near(lib.dimen(16).spPx(), lib.sspPx(16));
    near(lib.dimen(16).sem, lib.sem(16));
    near(lib.dimen(16).inverter(Inverter.SW_TO_PH).sdp, lib.sdpPh(16));
  });

  test('finished values', () => {
    at({ width: 900, height: 450, device: 'tv' });
    assert.equal(lib.byOrientation('row', 'column', Orientation.PORTRAIT), 'row');
    assert.equal(lib.byOrientation(1, 2), 2);
    assert.equal(lib.byDevice(1, 2, DeviceClass.TV), 2);
    assert.equal(lib.byMinSize(1, 2, 900, DpQualifier.WIDTH), 2);
    assert.equal(lib.byMinSize(1, 2, 900), 1);
  });
});

describe('physical units', () => {
  test('use the panel, then the calibration', () => {
    near(lib.inch(1), 160);
    lib.setPhysicalPpi(420);
    near(lib.inch(1), 160);
    near(lib.mm(25.4), lib.cm(2.54));
    assert.throws(() => lib.setPhysicalPpi(-1), RangeError);
  });
});

describe('resize', () => {
  test('steps', () => {
    const range = new ResizeRange(20, 10, 3);
    assert.deepEqual(Array.from({ length: range.count }, (_, i) => range.at(i)), [10, 13, 16, 19, 20]);
    assert.equal(new ResizeRange(12, 40, 0).count, 1);
    assert.throws(() => range.at(5), RangeError);
    assert.throws(() => new ResizeRange(NaN, 1), RangeError);
    assert.equal(lib.fitBox(17, 90, new ResizeRange(10, 40)), 17);
    assert.equal(lib.fitBox(5, 90, new ResizeRange(10, 40)), 0);
  });
});

describe('custom strategies', () => {
  const screens = [PHONE, { width: 800, height: 1280, fontScale: 1.5 }, { width: 1600, height: 900, device: 'desktop' }, { width: 960, height: 540, device: 'tv' },
    { width: 200, height: 200, device: 'watch' }, { ...PHONE, multiWindow: true }].map((init) => new ScreenInfo(init));

  test('the default gives the same as sdp', () => {
    near(lib.cdp(16), lib.sdp(16));
    near(lib.csp(16), lib.ssp(16));
    lib.setDefaultStrategy('fixed');
    assert.equal(lib.cdp(16), 16);
  });

  test('code, text and fields give the same', () => {
    const code = lib.scalingFormula((base, screen) => base * Math.pow(screen.smallestWidth / 360, 0.8));
    const factor = lib.customScaleStrategy((screen) => Math.pow(screen.smallestWidth / 360, 0.8));
    const fields = lib.defineStrategy({ id: 'brand', reference: { width: 360, height: 640 }, curve: { type: 'power', exponent: 0.8 } });
    for (const screen of screens) {
      const expected = 16 * Math.pow(screen.smallestWidth / 360, 0.8);
      for (const s of [code, factor, fields, lib.scalingFormula('base * pow(sw / 360, 0.8)')]) near(s.resolve(screen).scale(16), expected, 1e-9);
    }
    near(lib.cdp(16, 'brand'), lib.cdp(16, 'base * pow(sw / 360, 0.8)'));
  });

  test('the font policy survives fontSize', () => {
    lib.mainScope.updateFrom({ ...PHONE, fontScale: 2 });
    lib.loadStrategies('[{"id":"max","curve":"constant","fontScale":{"max":1.3}},{"id":"none","curve":"constant","fontScale":"ignore"}]');
    near(lib.csp(10, 'max') * 2, 13);
    near(lib.csp(10, 'none') * 2, 10);
    near(lib.cspPx(10, 'max'), 13 * 2.625);
  });

  test('the shared document survives being exported', () => {
    const fixture = JSON.parse(readFileSync(new URL('fixtures/custom-strategies.json', import.meta.url), 'utf8'));
    const first = lib.loadStrategies(JSON.stringify(fixture.document));
    const json = lib.exportStrategies();
    lib.clearStrategies();
    const second = lib.loadStrategies(json);
    assert.equal(second.size, first.size);
    for (const [id, strategy] of first) {
      for (const screen of screens) {
        const [a, b] = [strategy.resolve(screen), second.get(id).resolve(screen)];
        for (const base of [0, 1, 16, -48]) assert.equal(b.scale(base), a.scale(base), `${id} ${base}`);
        assert.equal(b.fontScale, a.fontScale);
        assert.deepEqual(b.appliedRules, a.appliedRules);
      }
    }
    assert.equal(lib.exportStrategies(), json);
  });

  test('a document with an error changes nothing', () => {
    lib.defineStrategy({ id: 'mine' });
    for (const bad of ['{', 'null', '3', '[{"id":"ok"},{"id":"x","multiplier":"2"}]', '{"strategies":[{"id":"ok"}],"default":"nope"}', '{"version":2,"strategies":[]}',
      '[{"id":"a","extends":"b"},{"id":"b","extends":"a"}]', '[{"id":"a","rules":[{"when":{"device":"fridge"},"set":{}}]}]']) {
      assert.throws(() => lib.loadStrategies(bad), Error, bad);
      assert.deepEqual(lib.strategyIds(), ['mine']);
    }
    assert.throws(() => lib.loadStrategies('[{"id":"a","rules":[{"set":{"formula":"base *"}}]}]'), /a\.rules\[0\]\.set\.formula: unexpected end/);
  });

  test('a document nested without end is refused before it is read', () => {
    const nested = (levels, inside = '') => `{"id":"s","notes":${'['.repeat(levels)}${inside}${']'.repeat(levels)},"formula":"scaled"}`;
    for (const levels of [65, 64, 1000, 200000]) {
      assert.throws(() => lib.loadStrategies(nested(levels)), { name: 'SyntaxError', message: /nested more than 64 levels/ });
      assert.deepEqual(lib.strategyIds(), []);
    }
    for (const json of [nested(40), nested(63), nested(1, `"${'[{'.repeat(500)}"`), nested(1, String.raw`"\"${'['.repeat(500)}\\"`)]) {
      lib.loadStrategies(json);
      assert.deepEqual(lib.strategyIds(), ['s']);
      lib.clearStrategies?.();
    }
  });

  test('names are found or explained', () => {
    assert.throws(() => lib.cdp(16, 'brnad'), /no strategy 'brnad'/);
    assert.throws(() => lib.cdp(16, 'base * sww'), /unknown name 'sww'/);
    assert.throws(() => lib.defineStrategy({ id: 'x', extends: 'nothing' }), /does not exist/);
    assert.throws(() => lib.defineStrategy({ id: ' ' }), RangeError);
    assert.equal(lib.cdp(16, 'base'), 16);
    assert.equal(lib.findStrategy('TabletFriendly'), lib.CustomPresets.TABLET_FRIENDLY);
    lib.setDefaultStrategy(lib.defineStrategy({ id: 'gone', curve: 'constant' }));
    lib.unregisterStrategy('gone');
    near(lib.cdp(16), lib.sdp(16));
  });

  test('hostile texts are refused and long ones work', () => {
    for (const bad of ['('.repeat(5000) + '1' + ')'.repeat(5000), '-'.repeat(5000) + '1', '2^'.repeat(5000) + '2', '1?'.repeat(5000), 'constructor', '__proto__(1)', 'toString()', '1 2', '1..2', '.', '1e999']) {
      assert.throws(() => lib.scalingFormula(bad), SyntaxError, bad.slice(0, 20));
    }
    assert.equal(lib.cdp(1, `base${' + 1'.repeat(20000)}`), 20001);
    const chain = Array.from({ length: 5000 }, (_, i) => ({ id: `s${i}`, ...(i < 4999 ? { extends: `s${i + 1}` } : { multiplier: 2 }) }));
    near(lib.loadStrategies(JSON.stringify(chain)).get('s0').resolve(screens[0]).scale(300), 822);
  });

  test('explains itself, and refuses to write code as JSON', () => {
    assert.match(lib.CustomPresets.TABLET_FRIENDLY.explain(screens[1]), /tabletFriendly: power .* rules: large/);
    assert.throws(() => lib.customScaleStrategy(() => 2, 'code').toSpec(), TypeError);
    assert.throws(() => lib.exportStrategies(), TypeError);
    assert.throws(() => lib.customScaleStrategy(() => NaN).resolve(), /not finite/);
  });

  test('withAxis', () => {
    near(lib.BuiltInStrategies.SCALED.withAxis('height').resolve(screens[0]).scale(16), 16 * 891 / 533);
  });
});

describe('window binding', () => {
  let state;
  let listeners;
  let target;
  const register = (type, callback) => { listeners[type] = callback; };
  const context = {
    vp2px: (v) => v * state.density, fp2px: (v) => v * state.density * state.fontScale,
    getHostContext: () => ({ getApplicationContext: () => ({ on: (_, c) => { listeners.environment = c; return 7; }, off: (_, id) => { assert.equal(id, 7); delete listeners.environment; } }) }),
  };

  beforeEach(() => {
    state = { width: 1080, height: 2400, density: 3, fontScale: 1.2, status: 1, loaded: true, panel: { width: 1080, height: 2400, densityPixels: 3, xDPI: 450 } };
    listeners = {};
    const kit = load.kits['@kit.ArkUI'];
    kit.display = {
      getDefaultDisplaySync: () => state.panel, getDisplayByIdSync: () => { if (state.lost) throw new Error('gone'); return state.panel; },
      on: (type, callback) => register(`display.${type}`, callback), off: (type) => delete listeners[`display.${type}`],
    };
    load.kits['@kit.BasicServicesKit'].deviceInfo.deviceType = 'phone';
    target = {
      getWindowProperties: () => ({ windowRect: { left: 0, top: 0, width: state.width, height: state.height }, displayId: 0 }),
      getWindowStatus: () => state.status,
      getUIContext: () => { if (!state.loaded) throw new Error('no content'); return context; },
      on: register, off: (type) => delete listeners[type],
    };
  });

  test('follows size, font, status and stops', async () => {
    state.loaded = false;
    const binding = lib.attachWindow(target);
    let screen = lib.currentScreen();
    assert.deepEqual([screen.width, screen.height, screen.fontScale, screen.device], [360, 800, 1, 'phone']);
    state.loaded = true;
    binding.refresh();
    near(lib.currentScreen().fontScale, 1.2);
    near(lib.inch(1), 150);

    Object.assign(state, { width: 1080, height: 1200, status: 5 });
    listeners.windowSizeChange();
    screen = lib.currentScreen();
    assert.deepEqual([screen.width, screen.height, screen.smallestWidth, screen.multiWindow], [360, 400, 360, true]);

    state.fontScale = 2;
    listeners.environment.onConfigurationUpdated({});
    await new Promise((resolve) => setTimeout(resolve, 5));
    near(lib.currentScreen().fontScale, 2);

    binding.detach();
    binding.detach();
    assert.deepEqual(listeners, {});
    state.width = 500;
    binding.refresh();
    assert.equal(lib.currentScreen().width, 360);
  });

  test('a device without split screen still gives its size', () => {
    target.getWindowStatus = () => { throw new Error('801'); };
    lib.attachWindow(target);
    assert.equal(lib.currentScreen().height, 800);
    assert.equal(lib.currentScreen().multiWindow, false);
  });

  test('a window that is closing does not break the app', () => {
    const on = target.on;
    target.on = (type, callback) => { if (type === 'windowStatusChange') throw new Error('801'); on(type, callback); };
    const binding = lib.attachWindow(target);
    const width = lib.currentScreen().width;
    target.getWindowProperties = () => { throw new Error('1300002'); };
    listeners['display.change'](0);
    assert.equal(lib.currentScreen().width, width);
    target.off = () => { throw new Error('1300002'); };
    binding.detach();
    assert.deepEqual(Object.keys(listeners), ['windowSizeChange']);
  });

  test('knows each kind of device', () => {
    for (const [type, expected] of [['2in1', 'desktop'], ['tv', 'tv'], ['wearable', 'watch'], ['car', 'car'], ['tablet', 'tablet'], ['default', 'phone']]) {
      load.kits['@kit.BasicServicesKit'].deviceInfo.deviceType = type;
      assert.equal(lib.readScreen(target).device, expected);
    }
    state.panel = { ...state.panel, width: 2100, height: 2200 };
    assert.equal(lib.readScreen(target).device, 'tablet', 'an unfolded phone');
  });

  test('waits for a size and survives a display that left', () => {
    state.lost = true;
    assert.equal(lib.readScreen(target).width, 360);
    state.width = 0;
    assert.equal(lib.readScreen(target), undefined);
  });
});

describe('text that fits', () => {
  // Letters half as wide as the size, broken into lines at the width, 1.2 of line height, one vp = 3 px.
  const context = {
    px2vp: (v) => v / 3,
    getMeasureUtils: () => ({
      measureTextSize: ({ textContent, fontSize, constraintWidth, maxLines }) => {
        const size = Number.parseFloat(fontSize);
        const lines = Math.ceil(textContent.length / Math.floor(Number.parseFloat(constraintWidth) / (size / 2)));
        return { width: 0, height: Math.min(lines, maxLines ?? Infinity) * size * 1.2 * 3 };
      },
    }),
  };

  test('uses the lines and the height', () => {
    const range = new ResizeRange(10, 40);
    assert.equal(lib.fitText(context, { text: 'x'.repeat(10), width: 100, maxLines: 1, range }), 20);
    assert.equal(lib.fitText(context, { text: 'x'.repeat(10), width: 100, height: 24, range }), 20);
    assert.equal(lib.fitText(context, { text: 'x'.repeat(100), width: 100, maxLines: 1, range }), 10);
  });
});
