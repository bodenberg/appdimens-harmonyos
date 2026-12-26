# API

Everything comes from `'appdimens'`. Sizes are numbers in vp and text sizes are numbers in fp, ready for ArkUI, unless
the name ends in `Px`.

## Window

| Name | What it does |
|---|---|
| `attachWindow(window, scope?)` | Makes sizes follow a window. Returns a `WindowBinding` with `refresh()` and `detach()` |
| `readScreen(window)` | The `ScreenInfo` of a window, or undefined while it has no size |
| `currentScreen()` | The `ScreenInfo` in use: `width`, `height`, `smallestWidth`, `density`, `fontScale`, `landscape`, `multiWindow`, `device`, `aspectRatio`… |
| `new ScreenInfo({ width, height, … })` | A window that you describe, for tests and previews |
| `mainScope` | The `DimenScope` behind the short names |

How each field is read:

| Field | Source |
|---|---|
| `width`, `height` | `windowRect` of the window |
| `smallestWidth` | Shorter side of the display that shows the window. In split screen it can be larger than the window |
| `density` | `vp2px(1)` of the window |
| `fontScale` | `fp2px(1) / vp2px(1)`, which is what the window really applies: 1 when the app does not follow the system |
| `multiWindow` | The window is floating or in split screen |
| `device` | `deviceInfo.deviceType`. `2in1` is `desktop`, `wearable` is `watch`, and a phone unfolded to 600 vp or more is `tablet` |

On computers most windows are floating, so there the names with `i` keep the value as written.

## Sizes

- **Short names**: 3,168 functions such as `sdp`, `asdpa` and `pwhspLwPx`. See [the parts of a name](../README.md#names).
- **`mainScope.dp(value, options)`**, `px`, `sp`, `spPx` and `em` do the same with options, for a strategy chosen while
  the app runs:

  ```ts
  mainScope.dp(16, { strategy: Strategy.POWER, qualifier: DpQualifier.HEIGHT, aspectRatio: true, sensitivity: 0.01 });
  ```

- **`computeFactor(strategy, screen, …)`** gives the bare factor for any window.
- **`spaceW`**, `spaceH`, `spaceSw` and their `Px` give a percentage of the window or of the shorter side of the device.

## Values by window

`dimen(value, options?)` starts a value and `.on(value, rule)` adds an alternative. A rule has an `orientation`, a
`device` and a `minSize` for the side in `qualifier` (the smallest width when you give none). `follow` and `inverter`
change the side that the alternative follows. When several rules match, the order is device with size, device, size (the
largest first) and orientation. Read the result with `sdp`, `hdp`, `wdp`, `ssp`, `hsp`, `wsp`, `sem`, `hem`, `wem`,
`dp()`, `px()`, `sp()`, `spPx()` or `em()`.

`byOrientation(value, other)`, `byDevice(value, other, device)` and `byMinSize(value, other, size)` do not scale: they
choose one of two values of any type.

## Fit

| Name | What it does |
|---|---|
| `new ResizeRange(min, max, step)` | The sizes from `min` to `max`, up to 4,096 of them |
| `range.largestFitting(fits)` | The largest size for which `fits(size)` is true, or 0 |
| `fitBox(width, height, range)` | The largest square that fits an area, or 0 |
| `fitText(uiContext, { text, width, height, maxLines, range })` | The largest font size that fits. It is the smallest of the range when none does |

`fitText` measures the text several times, so keep the result when the text and the width do not change. Give it the
same `fontWeight`, `fontFamily`, `letterSpacing` and `lineHeightRatio` as the `Text`.

## Physical units

`mm`, `cm` and `inch` give vp. `toVp`, `toPx` and `toFp` take a `UnitType`. `radiusFromDiameter` and
`radiusFromCircumference` give the radius of a circle. The pixels per inch come from `xDPI` of the display. If a device
reports a wrong number, correct it with `setPhysicalPpi(ppi)`.

## A second window or a container

```ts
import { cdp, dimen, DimenScope, ScreenInfo } from 'appdimens';

const panel = new DimenScope(new ScreenInfo({ width: 320, height: 640 }));
panel.dp(16);
dimen(16).inScope(panel).sdp;
cdp(16, 'brand', panel);
panel.updateFrom({ width: 400, height: 640 });   // rebuilds the components that read `panel`
```

For a second window, create its scope with `readScreen` and pass it to `attachWindow`. The short names always use the main
window.

## Good to know

- Sizes read in `build()` update by themselves in `@ComponentV2` and in `@Component`. A value stored in a variable does
  not: call the function where you use it.
- Do not register strategies or call `setPhysicalPpi` inside `build()`, because they change the state that `build()` reads.
- Outside components, use `mainScope.subscribe(listener)` to know when the window changes.
- The library belongs to the UI thread. In a `TaskPool` or `Worker`, pass the numbers instead of importing it there.
