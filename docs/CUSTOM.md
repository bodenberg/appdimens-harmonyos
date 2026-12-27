# Custom strategies

Use one when none of the 12 strategies grows the way your design does. The numbers and the JSON are the same in every
AppDimens library, and the [guide of the hub](https://github.com/bodenberg/appdimens/blob/main/DOCS/CUSTOM.md) explains
the ideas in detail.

## Four ways to make one

| You want | Write |
|---|---|
| To compute the **factor** in code | `customScaleStrategy((screen: ScreenInfo) => clamp(screen.width / 360, 0.85, 1.8))` |
| To compute the **final value** in code | `scalingFormula((base: number, screen: ScreenInfo) => Math.max(48, base * screen.smallestWidth / 360))` |
| A **formula as text** | `scalingFormula('base * pow(sw / 360, 0.8)')`, or the text itself: `cdp(16, 'base * …')` |
| **Rules, limits and a font policy** | `defineStrategy({ id: 'brand', … })`, or JSON with `loadStrategies(json)` |

The factor in code runs once per window. A formula in code runs for every value, so it must be fast and give the same
answer for the same input. A strategy gets registered when it has an id, and then its id works anywhere: `cdp(16, 'brand')`.

## Use it

| Function | Result |
|---|---|
| `cdp(value, strategy?)` | Size in vp |
| `csp(value, strategy?)` | Text in fp for `fontSize`, with the font policy of the strategy |
| `cdpPx`, `cspPx` | The same in physical pixels |

`strategy` is the object, an id or a text formula. Without it, the default strategy is used: `scaled` until you call
`setDefaultStrategy`.

## Fields

```ts
import { defineStrategy } from 'appdimens';

defineStrategy({
  id: 'brand',
  reference: { width: 360, height: 640 },
  curve: { type: 'power', exponent: 0.8 },
  clamp: { min: 0.85, max: 1.6 },
  fontScale: { max: 1.3 },
  rules: [{ when: { device: ['tablet', 'desktop'] }, set: { curve: { type: 'logarithmic', k: 0.4 } } }]
});
```

| Field | Values | Default |
|---|---|---|
| `extends` | Id of yours, built-in or preset | none |
| `reference` | `{ width, height }` of the design | 300 × 533 |
| `axis` | `smallestWidth` `width` `height` `min` `max` `diagonal` `perimeter` | `smallestWidth` |
| `curve` | `linear` `power` `logarithmic` `interpolated` `constant` `breakpoints` `expression` | `linear` |
| `multiplier` | Number | 1 |
| `clamp`, `valueClamp` | `{ min, max }` of the factor and of the result | none |
| `aspectRatio` | `true`, or `{ enabled, sensitivity }` | false |
| `fontScale` | `'follow'`, `'ignore'` or `{ max }` | `'follow'` |
| `ignoreMultiWindow` | Boolean | false |
| `formula` | Text that replaces the result | none |
| `rules` | List of `{ name, when, set }` | none |

`when` accepts `device`, `orientation`, `multiWindow` and the ranges `smallestWidth`, `width`, `height` and `aspectRatio`,
whose maximum is excluded. Every rule that matches applies in order. `null` in `clamp`, `valueClamp` or `formula` drops the
inherited one.

## JSON file

Put it in `resources/rawfile` and load it in `onCreate`, before the first page:

```ts
import { util } from '@kit.ArkTS';
import { loadStrategies } from 'appdimens';

const file = this.context.resourceManager.getRawFileContentSync('strategies.json');
loadStrategies(util.TextDecoder.create('utf-8').decodeToString(file));
```

A document with an error changes nothing. The error says where it is, for example
`brand.rules[0].set.formula: unexpected end (position 7 of "base *")`. `exportStrategies()` writes the registered ones back
as JSON, except those made with code. The [example app](../example/src/main/resources/rawfile/strategies.json) has a file
with four strategies.

JSON nested more than 64 levels is refused with a `SyntaxError` before it is read. When the file comes from the network,
catch the errors of `loadStrategies`: the strategies that were there stay.

## Formulas

Operators: `+ - * / % ^`, comparisons, `&& || !` and `condition ? a : b`. Functions: `min` `max` `clamp` `pow` `sqrt` `ln`
`log` `log10` `log2` `exp` `abs` `sign` `floor` `ceil` `round` `lerp` `step` `smoothstep`. Names: `base` `scaled` `factor`
`sw` `width` `height` `shortSide` `longSide` `diagonal` `perimeter` `aspectRatio` `density` `fontScale` `ratio` `axis` `ref`
`refWidth` `refHeight` `landscape` `portrait` `multiWindow` `phone` `tablet` `desktop` `tv` `watch` `car` `vr` `pi` `e`.

A formula is data: it is checked when it is loaded and cannot run code, so it may come from the network. It can still
divide by zero, and then the result is not finite: check values that come from people, as the example app does. A strategy
whose **factor** is not finite throws an error when it is used.

## Presets

`CustomPresets`: `TABLET_FRIENDLY`, `COMPACT_FIRST`, `TV_SAFE`, `WEARABLE`, `GAME_HUD` and `READABLE_TEXT`. In JSON their ids are
`tabletFriendly`, `compactFirst`, `tvSafe`, `wearable`, `gameHud` and `readableText`. `strategy.explain()` returns a line that shows
how the factor was reached.
