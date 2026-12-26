// Compiles the ArkTS samples of the docs with the same checks as the sources, and follows the relative links.
import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const files = ['README.md', 'library/README.md', 'CONTRIBUTING.md', 'LLMS.txt', 'docs/API.md', 'docs/CUSTOM.md', 'docs/TESTING.md', 'docs/PUBLISHING.md',
  'skills/appdimens-harmonyos/SKILL.md'];
const samples = join(root, 'example/src/main/ets/docs-samples');
let broken = 0;
mkdirSync(samples, { recursive: true });
try {
  for (const file of files) {
    const text = readFileSync(join(root, file), 'utf8');
    for (const [, link] of text.matchAll(/\]\((?!https?:|#)([^)#]+)/g)) {
      if (!existsSync(join(root, dirname(file), link))) {
        console.error(`${file}: the link ${link} leads nowhere`);
        broken++;
      }
    }
    let count = 0;
    for (const [, code] of text.matchAll(/^```ts\n([\s\S]*?)^```/gm)) {
      // Fragments without imports are pieces of a sample shown in full elsewhere.
      if (!code.includes('import ')) continue;
      const lines = code.split('\n');
      const whole = /\b(struct|class) /.test(code);
      const imports = lines.filter((line) => line.startsWith('import ')).join('\n');
      const body = lines.filter((line) => !line.startsWith('import ')).join('\n');
      const ui = /^Column\(/m.test(body);
      const uses = body.includes('this.context');
      const wrapped = whole ? code
        : uses ? `import { UIAbility as Host } from '@kit.AbilityKit';\n${imports}\nexport class Sample extends Host {\n onCreate(): void {\n${body}\n}\n}\n`
          : ui ? `${imports}\n${body.slice(0, body.search(/^Column\(/m))}\n@Entry\n@ComponentV2\nstruct Sample {\n build() {\n${body.slice(body.search(/^Column\(/m))}\n}\n}\n`
            : `${imports}\nexport function sample(): void {\n${body}\n}\n`;
      writeFileSync(join(samples, `${file.replace(/\W/g, '_')}_${count++}.ets`), wrapped);
    }
  }
  execFileSync('node', [join(root, 'tools/arkts-check.mjs')], { stdio: 'inherit' });
} catch (error) {
  if (error.status === undefined) throw error;
  broken++;
} finally {
  rmSync(samples, { recursive: true, force: true });
}
process.exitCode = broken > 0 ? 1 : 0;
