// Loads the ArkTS sources of the library in Node: `const lib = require('../tools/load.cjs')()`.
// Only the parts that talk to the system (`ui/`) need the substitutes below; everything else runs as written.
const fs = require('node:fs');
const Module = require('node:module');
const path = require('node:path');
const ts = require('ohos-typescript');

const library = path.join(__dirname, '../library');

/** Substitutes for the system kits. Tests may replace the members of `kits`. */
const kits = {
  '@kit.ArkUI': { display: {}, window: { WindowStatusType: { UNDEFINED: 0, FULL_SCREEN: 1, MAXIMIZE: 2, MINIMIZE: 3, FLOATING: 4, SPLIT_SCREEN: 5 } } },
  '@kit.AbilityKit': {},
  '@kit.BasicServicesKit': { deviceInfo: { deviceType: 'phone' } },
  '@ohos.measure': {},
};

// ArkUI calls these decorators to follow the state. Here `Trace` records the reads, so a test can see the link.
const reads = { count: 0 };
globalThis.ObservedV2 = (target) => target;
globalThis.Trace = (target, key) => {
  const values = new WeakMap();
  Object.defineProperty(target, key, {
    get() { reads.count++; return values.get(this); },
    set(value) { values.set(this, value); },
  });
};

Module._extensions['.ets'] = (module, file) => {
  const { outputText } = ts.transpileModule(fs.readFileSync(file, 'utf8'), {
    fileName: file.replace(/\.ets$/, '.ts'),
    compilerOptions: { module: ts.ModuleKind.CommonJS, target: ts.ScriptTarget.ES2021, experimentalDecorators: true, useDefineForClassFields: false },
  });
  module._compile(outputText, file);
};
const resolve = Module._resolveFilename;
Module._resolveFilename = function (request, parent, ...rest) {
  if (request.startsWith('.') && parent?.filename?.startsWith(library)) {
    const file = `${path.resolve(path.dirname(parent.filename), request)}.ets`;
    if (fs.existsSync(file)) return file;
  }
  return resolve.call(this, request, parent, ...rest);
};
const load = Module._load;
Module._load = function (request, ...rest) {
  return kits[request] ?? load.call(this, request, ...rest);
};

module.exports = () => require(path.join(library, 'Index.ets'));
module.exports.kits = kits;
module.exports.reads = reads;
module.exports.internal = (file) => require(path.join(library, 'src/main/ets', `${file}.ets`));
