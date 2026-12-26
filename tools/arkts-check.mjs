// Type-checks the ArkTS sources and applies the ArkTS rules, with the TypeScript fork that the HarmonyOS compiler uses.
// It finds most errors without the HarmonyOS tools, but it does not replace a real build with hvigor.
//
//   node tools/arkts-check.mjs
import { createRequire } from 'node:module';
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const require = createRequire(import.meta.url);
const ts = require('ohos-typescript');
const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const sdk = join(root, 'node_modules/@arkts/declarations/dist');

const walk = (dir) => (existsSync(dir) ? readdirSync(dir) : []).flatMap((name) => {
  const path = join(dir, name);
  return statSync(path).isDirectory() ? walk(path) : [path];
});
const sources = [join(root, 'library/Index.ets'), ...walk(join(root, 'library/src/main/ets')), ...walk(join(root, 'example/src/main/ets'))]
  .filter((file) => file.endsWith('.ets'));

// ArkUI components are the `declare const Name: NameInterface` of the SDK.
const extended = [];
const components = walk(join(sdk, 'component')).flatMap((file) =>
  [...readFileSync(file, 'utf8').matchAll(/declare const (\w+): (\w+Interface)\b/g)].map((match) => {
    extended.push({ name: match[1], type: `${match[1]}Attribute`, instance: `${match[1]}Instance` });
    return match[1];
  }));

const property = (name, needInitialization = false) => ({ name, needInitialization });
const decorator = (name, emitParameters = false) => ({ name, emitParameters });
const options = {
  target: ts.ScriptTarget.ES2021,
  module: ts.ModuleKind.ESNext,
  moduleResolution: ts.ModuleResolutionKind.NodeJs,
  lib: ['lib.es2021.d.ts'],
  strict: true,
  noImplicitReturns: true,
  noUnusedLocals: true,
  noFallthroughCasesInSwitch: true,
  experimentalDecorators: true,
  noEmit: true,
  skipLibCheck: true,
  incremental: true,
  tsBuildInfoFile: '/dev/null/arkts-check',
  types: [],
  packageManagerType: 'ohpm',
  etsAnnotationsEnable: true,
  etsLoaderPath: sdk,
  needDoArkTsLinter: true,
  compatibleSdkVersion: 12,
  ets: {
    render: { method: ['build', 'pageTransition'], decorator: ['Builder', 'LocalBuilder'] },
    components,
    libs: [],
    extend: { decorator: ['Extend', 'AnimatableExtend'], components: extended },
    styles: {
      decorator: 'Styles',
      component: { name: 'Common', type: 'T', instance: 'CommonInstance' },
      property: 'stateStyles',
    },
    concurrent: { decorator: 'Concurrent' },
    customComponent: 'CustomComponent',
    propertyDecorators: [property('State', true), property('Prop'), property('Link'), property('Provide', true), property('Consume'),
      property('ObjectLink'), property('StorageProp', true), property('StorageLink', true), property('BuilderParam'),
      property('Local', true), property('Param', true), property('Event', true), property('Once'), property('Require')],
    emitDecorators: [decorator('Entry', true), decorator('Component'), decorator('ComponentV2'), decorator('Reusable'),
      decorator('Preview', true), decorator('CustomDialog')],
    syntaxComponents: {
      paramsUICallback: ['ForEach', 'LazyForEach'],
      attrUICallback: [{ name: 'Repeat', attributes: ['each', 'template'] }],
    },
  },
};

const host = ts.createIncrementalCompilerHost(options);
host.resolveModuleNames = (names, containing) => names.map((name) => {
  const candidates = name === 'appdimens' ? [join(root, 'library/Index.ets')]
    : name.startsWith('.') ? [`${resolve(dirname(containing), name)}.ets`, `${resolve(dirname(containing), name)}.d.ts`, `${resolve(dirname(containing), name)}.d.ets`]
      : ['kits', 'api', 'arkts'].flatMap((dir) => [join(sdk, dir, `${name}.d.ets`), join(sdk, dir, `${name}.d.ts`)]);
  const file = candidates.find(existsSync);
  return file && { resolvedFileName: file, extension: file.endsWith('.d.ets') ? '.d.ets' : file.endsWith('.d.ts') ? '.d.ts' : '.ets' };
});

const builder = ts.createIncrementalProgramForArkTs({ rootNames: [...walk(join(sdk, 'component')), join(sdk, 'global.d.ts'), ...sources], options, host });
const program = builder.getProgram();
const own = new Set(sources);
const found = new Map();
const add = (diagnostic, kind) => {
  const file = diagnostic.file;
  if (!file || !own.has(file.fileName)) return;
  const { line, character } = file.getLineAndCharacterOfPosition(diagnostic.start);
  // A page is used by its name in main_pages.json, not by an import.
  if (diagnostic.code === 6133 && /^struct\b/m.test(file.text.slice(0, diagnostic.start).split('\n').pop())) return;
  // The compiler checks at the call that these are given.
  if (diagnostic.code === 2564 && /@(Require|BuilderParam)\b.*$/.test(file.text.slice(0, diagnostic.start).split('\n').pop())) return;
  const message = `${relative(root, file.fileName)}:${line + 1}:${character + 1} ${ts.flattenDiagnosticMessageText(diagnostic.messageText, ' ')}`;
  found.set(message, diagnostic.category === ts.DiagnosticCategory.Warning ? 'warning' : `error ${kind}`);
};
for (const file of program.getSourceFiles().filter((f) => own.has(f.fileName))) {
  [...program.getSyntacticDiagnostics(file), ...program.getSemanticDiagnostics(file)].forEach((d) => add(d, `TS${d.code}`));
}
ts.ArkTSLinter_1_1.runArkTSLinter(builder, undefined, undefined, 'ArkTS_1_1').forEach((d) => add(d, 'ArkTS'));

let errors = 0;
for (const [message, kind] of [...found].sort()) {
  if (kind !== 'warning') errors++;
  console.log(`${kind}: ${message}`);
}
console.log(`${sources.length} files, ${errors} errors, ${found.size - errors} warnings`);
process.exitCode = errors > 0 ? 1 : 0;
