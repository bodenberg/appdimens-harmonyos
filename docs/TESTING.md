# Testing

| What | How | Where it runs |
|---|---|---|
| The numbers of all strategies, custom ones, units and resize | 15,976 cases of the conformance kit | Node, on the ArkTS sources |
| Window, font size, detach, rules, errors, text that fits | [`tests/`](../tests) | Node, with substitutes for the system |
| Types and ArkTS rules, against the declarations of the HarmonyOS API | [`tools/arkts-check.mjs`](../tools/arkts-check.mjs) | Node, with the TypeScript fork of the ArkTS compiler |
| The library and the example app compile, and the app also compiles from the packed `.har` | `hvigorw`, the build tool of HarmonyOS | [CI](../.github/workflows/ci.yml), on SDK 26, for HarmonyOS 5.0.0 (12) |

Huawei offers its command line tools only behind a login, so CI gets them from the third-party action
[`ErBWs/setup-ohos`](https://github.com/ErBWs/setup-ohos). That job has no secrets and publishes nothing.

The compiler warns that split screen and floating windows do not exist on all devices. The library expects that: there it
takes the window as not shared.

## Check on a device

Run the example app on a device or on the emulator of DevEco Studio, which asks for a Huawei account, and go through this
list:

- Turn the screen, fold it and split it: the sizes follow the window.
- Change the font size in the system settings: the text follows it.
- Compare the bar of `cm(5)` with a ruler. It uses the `xDPI` that the device reports.

## Run the checks

```bash
npm ci
npm run check
npm test
python3 ../appdimens/conformance/run.py -- node conformance/adapter.cjs   # with a clone of the hub
```
