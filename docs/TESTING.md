# Testing

| What | How | Where it runs |
|---|---|---|
| The numbers of all strategies, custom ones, units and resize | 15,347 cases of the conformance kit | Node, on the ArkTS sources |
| Window, font size, detach, rules, errors, text that fits | [`tests/`](../tests) | Node, with substitutes for the system |
| Types and ArkTS rules, against the declarations of the HarmonyOS API | [`tools/arkts-check.mjs`](../tools/arkts-check.mjs) | Node, with the TypeScript fork of the ArkTS compiler |

A real build with the HarmonyOS tools (`hvigorw`) has not run yet: the checks above do not replace it.

## Not tested yet

These need a device or the emulator of DevEco Studio, which asks for a Huawei account:

- That the components on screen update after a rotation, a fold, a split screen and a new font size. The library relies on
  documented behavior of `@Trace`, and the tests confirm only that every function reads it.
- The order in which the system announces a new font size and applies it to the window.
- `xDPI` on real panels. Compare `cm(5)` in the example app with a ruler.
- Watches, TVs and cars.

To check a device, run the example app and go through: turn the screen, split it, change the font size in the system
settings, and measure the bar of 5 cm.

## Run the checks

```bash
npm ci
npm run check
npm test
python3 ../appdimens/conformance/run.py -- node conformance/adapter.cjs   # with a clone of the hub
```
