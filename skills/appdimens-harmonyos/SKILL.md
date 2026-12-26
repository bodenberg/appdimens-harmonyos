---
name: appdimens-harmonyos
description: Use for responsive sizing in HarmonyOS NEXT and ArkTS/ArkUI projects (.ets files, UIAbility, hvigor, ohpm), and whenever the user mentions appdimens for HarmonyOS, `sdp`/`ssp`/`asdp` in ArkTS, or layouts that must adapt to foldables, tablets, 2in1 computers, watches or split screen.
---

# appdimens (HarmonyOS)

**Library:** `appdimens` 3.3.0, API 12 or later, no dependencies. Not on ohpm yet: depend on the `library` folder with `file:`.

## Workflow

1. In the `UIAbility`, call `attachWindow(stage.getMainWindowSync())` in `onWindowStageCreate`, `refresh()` in the callback of
   `loadContent`, and `detach()` in `onWindowStageDestroy`. Without it, every size is for a phone of 360 × 780 vp.
2. If text must follow the user's font size, the app needs `"fontSizeScale": "followSystem"` in its configuration profile.
3. Replace fixed sizes: `sdp(16)` for spacing, corners and icons; `ssp(16)` for `fontSize`. For apps that also run on tablets
   or computers, prefer `asdp` and `assp`.
4. Keep touch targets at 48 vp or more: `Math.max(48, sdp(40))`.
5. Check a phone, an unfolded foldable, a tablet and split screen, in both orientations.

## Rules

- Call the function inside `build()`. A size kept in a field or constant does not change with the window. A `dimen(…)` can be a
  constant, because `.sdp` is what computes it.
- Pass numbers: `fontSize(ssp(16))`, never `fontSize(sspPx(16))` and never `ssp(16) * fontScale`. ArkUI applies the font scale.
- `Px` names are for canvas and native code only.
- Do not register strategies, change the default or call `setPhysicalPpi` inside `build()`.
- Use another layout, not only another size, when the window class changes: `byMinSize(1, 2, 600)` for columns.
- Never invent the id of a custom strategy. Use the ones in the project's JSON, loaded with `loadStrategies`.

## Reference

Names, options and scopes: [API](../../docs/API.md). JSON and formulas: [Custom strategies](../../docs/CUSTOM.md).
