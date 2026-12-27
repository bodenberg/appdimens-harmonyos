<div align="center">

# AppDimens for HarmonyOS

**Write `16` once. AppDimens makes it the right size on phones, foldables, tablets, computers, watches and TVs, in ArkTS and ArkUI.**

[![CI](https://github.com/bodenberg/appdimens-harmonyos/actions/workflows/ci.yml/badge.svg)](https://github.com/bodenberg/appdimens-harmonyos/actions/workflows/ci.yml)
[![HarmonyOS](https://img.shields.io/badge/HarmonyOS-5.0.0(12)%2B-1d4ed8.svg)](build-profile.json5)
[![License](https://img.shields.io/badge/license-Apache%202.0-15803d.svg)](LICENSE)

</div>

---

```ts
import { sdp, ssp } from 'appdimens';

@Entry
@ComponentV2
struct Hello {
  build() {
    Column() {
      Text('Hello').fontSize(ssp(16))
    }
    .padding(sdp(16))
  }
}
```

`sdp(16)` is 19.2 vp on a phone 360 vp wide and 42.67 vp on a tablet 800 vp wide. When the window changes, because the
device turned, unfolded or went into split screen, ArkUI builds again the components that read a size. There is nothing
to pass around and nothing to observe.

## Install

The package is not on ohpm yet. Until then, clone this repository next to your project and add the folder to the
`oh-package.json5` of your module:

```json5
"dependencies": {
  "appdimens": "file:../../appdimens-harmonyos/library"
}
```

> **Status:** the numbers, types and ArkTS rules are checked in CI, and the library and the example app are built there
> with the HarmonyOS tools. Neither was run on a device yet. See [Testing](docs/TESTING.md).

Then run `ohpm install`. It needs API 12 (HarmonyOS 5.0.0) or later and has no dependencies.

## Set up

Attach the library to the window once, in your `UIAbility`:

```ts
import { UIAbility } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { attachWindow, WindowBinding } from 'appdimens';

export default class EntryAbility extends UIAbility {
  private dimens?: WindowBinding;

  onWindowStageCreate(stage: window.WindowStage): void {
    this.dimens = attachWindow(stage.getMainWindowSync());
    stage.loadContent('pages/Index', () => this.dimens?.refresh());
  }

  onWindowStageDestroy(): void {
    this.dimens?.detach();
  }
}
```

Without this step, sizes are computed for a phone of 360 × 780 vp. The text follows the font size that the user chose
only when your app allows it: set `fontSizeScale` to `followSystem` in the
[configuration of the app](AppScope/resources/base/profile/configuration.json).

## Names

Every name is `<strategy><side><unit><token><flags>`, like in the other AppDimens libraries:

| Part | Options |
|---|---|
| Side | `s` smallest width, `h` height, `w` width |
| Unit | `dp` size in vp, `sp` text in fp, `em` text in fp that ignores the user's font size |
| Token | `Ph` `Lh` `Pw` `Lw`: reads the height or width in portrait or landscape only |
| Flags | `a` corrects by aspect ratio, `i` keeps the value in split screen and floating windows, `Px` gives physical pixels |

| Prefix | Strategy | For |
|---|---|---|
| none | scaled | Phones: grows in proportion |
| `a` | auto | Phones and tablets: in proportion up to 480 vp, then slowly |
| `log` | logarithmic | Text on many sizes |
| `i` | interpolated | Half of the growth |
| `pw` | power | Growth that slows down |
| `f` | fluid | From 0.8 to 1.2 times |
| `dg` `pr` | diagonal, perimeter | Follow the whole window |
| `ft` `fl` | fit, fill | Games and canvases |
| `p` | percent | Same as scaled |
| `d` | density | Multiplies by the density |

`asdp(16)`, `hdpLw(16)`, `logssp(14)` and `sdpia(16)` are examples. Pass text to `fontSize` as a number: ArkUI reads it
as fp and applies the user's font size, once.

## One value for each kind of window

```ts
import { DeviceClass, dimen, Orientation } from 'appdimens';

const gap = dimen(16)
  .on(12, { orientation: Orientation.LANDSCAPE })
  .on(20, { minSize: 600 })
  .on(32, { device: DeviceClass.TV });

Column().padding(gap.sdp)
```

`byOrientation`, `byDevice` and `byMinSize` choose between two finished values, such as two layouts.

## Your own strategy

```ts
import { cdp, clamp, csp, customScaleStrategy, loadStrategies, ScreenInfo } from 'appdimens';

const product = customScaleStrategy((screen: ScreenInfo) => clamp(screen.width / 360, 0.85, 1.8));
cdp(16, product);                         // code
cdp(16, 'base * pow(sw / 360, 0.8)');     // text

loadStrategies('[{ "id": "brand", "curve": { "type": "power", "exponent": 0.8 }, "clamp": { "max": 1.6 } }]');
cdp(16, 'brand');                         // JSON, the same in every AppDimens library
csp(14, 'brand');                         // for fontSize
```

Rules by device, limits, font policy and presets: [Custom strategies](docs/CUSTOM.md).

## Also included

- `fitText` finds the largest font size with which a text fits, and `ResizeRange` does it for anything else.
- `mm(10)`, `cm(2)` and `inch(1)` give real sizes on the screen.
- `spaceW(50)`, `spaceH(10)` and `spaceSw(25)` give a percentage of the window.
- `DimenScope` computes sizes for another window or for a container.

All the functions: [API](docs/API.md).

## Example app

The module [`example`](example) shows everything above in six tabs, in English and Portuguese, with light and dark
colors. Open this repository in DevEco Studio and run it.

## Precision and tests

- The sources pass the 15,360 cases of the
  [shared conformance kit](https://github.com/bodenberg/appdimens/tree/main/conformance), so the numbers are the same
  as on Android, iOS, Flutter, the Web and the others.
- The factors are computed once per window. After that, `sdp(16)` is one multiplication.
- The kit runs the ArkTS sources in Node. What was and was not tested on HarmonyOS itself is in [Testing](docs/TESTING.md).

## Docs

[API](docs/API.md) · [Custom strategies](docs/CUSTOM.md) · [Testing](docs/TESTING.md) · [Publishing](docs/PUBLISHING.md) · [Theory (hub)](https://github.com/bodenberg/appdimens/blob/main/DOCS/THEORY.md) · [AI skill](skills/appdimens-harmonyos/SKILL.md) · [LLMS.txt](LLMS.txt) · [Changelog](library/CHANGELOG.md) · [Contributing](CONTRIBUTING.md)

---

<!-- appdimens-family:begin (maintained in bodenberg/appdimens tools/family_block.py) -->
## 🌍 AppDimens family

Same token names and the same math on every platform — [hub](https://github.com/bodenberg/appdimens) · [AI agent skills](https://github.com/bodenberg/appdimens-skills) · [custom strategies](https://github.com/bodenberg/appdimens/blob/main/DOCS/CUSTOM.md) (one JSON for every platform).

| Platform | Library | Scaled `16` |
|---|---|---|
| Android — Jetpack Compose, Views, Java | [appdimens-dynamic](https://github.com/bodenberg/appdimens-dynamic) | `16.sdp` · `16.sdp(context)` |
| Android — XML resources | [appdimens-sdps](https://github.com/bodenberg/appdimens-sdps) | `@dimen/_16sdp` |
| Android — XML text sizes | [appdimens-ssps](https://github.com/bodenberg/appdimens-ssps) | `@dimen/_16ssp` |
| Kotlin / Compose Multiplatform | [appdimens-kmp](https://github.com/bodenberg/appdimens-kmp) | `16.sdp` |
| iOS · macOS — SwiftUI, UIKit, AppKit, Metal | [appdimens-ios](https://github.com/bodenberg/appdimens-ios) | `16.sdp` |
| Flutter | [appdimens-flutter](https://github.com/bodenberg/appdimens-flutter) | `16.sdp` |
| React Native / Expo | [appdimens-react-native](https://github.com/bodenberg/appdimens-react-native) | `sdp(16)` |
| Web — HTML/CSS, React, Vue, Svelte, Angular | [appdimens-web](https://github.com/bodenberg/appdimens-web) | `sdp(16)` · `16sdp` |
| .NET — MAUI, WPF, WinForms, WinUI, Android | [appdimens-net-binding](https://github.com/bodenberg/appdimens-net-binding) | `16.Sdp()` · `{sdp:16}` |
| Qt 5/6 — QML, Widgets | [appdimens-qt](https://github.com/bodenberg/appdimens-qt) | `AppDimens.sdp(16)` · `16_sdp` |
| GTK 3/4 and portable C99 | [appdimens-gtk](https://github.com/bodenberg/appdimens-gtk) | `16sdp` (CSS) · `ad_sdp(&m, 16)` |
| LVGL 8/9 — MCUs, embedded Linux | [appdimens-lvgl](https://github.com/bodenberg/appdimens-lvgl) | `lv_ad_sdp(16)` |
| Roku — BrightScript / SceneGraph | [appdimens-roku](https://github.com/bodenberg/appdimens-roku) | `sdp(16)` · `ad.sdp(16)` |
| Python — Tkinter, Qt, Kivy, pygame, Blender | [appdimens-py](https://github.com/bodenberg/appdimens-py) | `ad.sdp(16)` |
| PHP — Laravel, Symfony, WordPress | [appdimens-php](https://github.com/bodenberg/appdimens-php) | `$d->sdp(16)` · `16sdp` |
| Rust — egui, iced, Slint, Bevy, embedded | [appdimens-rust](https://github.com/bodenberg/appdimens-rust) | `d.sdp(16.0)` |
| HarmonyOS — ArkTS, ArkUI | **appdimens-harmonyos** (this repository) | `sdp(16)` |
| Go — Fyne, Gio, Ebitengine | [appdimens-go](https://github.com/bodenberg/appdimens-go) | `d.Sdp(16)` |
| Games — Unity, Unreal, Godot, C/C++, .NET, Android | [appdimens-games](https://github.com/bodenberg/appdimens-games) | `64f.ASdp()` · `AppDimens.asdp(64)` · `appdimens::asdp(64)` |

<!-- appdimens-family:end -->

## 🇧🇷 Resumo em português

**AppDimens para HarmonyOS** ajusta tamanhos (espaços, fontes, ícones) à janela do aplicativo. Você escreve `sdp(16)` ou
`ssp(16)` e o valor acompanha celulares, dobráveis, tablets, computadores, relógios e TVs. Quando o aparelho gira ou a
tela é dividida, o ArkUI refaz sozinho os componentes que usam um tamanho.

1. Coloque a pasta `library` nas dependências do seu módulo e rode `ohpm install`. O pacote ainda não está no ohpm.
2. No `UIAbility`, chame `attachWindow(stage.getMainWindowSync())`, como no exemplo acima.
3. Use `sdp` para espaços e `ssp` para textos. Para aplicativos que também rodam em tablets, prefira `asdp` e `assp`.

Tem as 12 estratégias da família, estratégias próprias em código ou JSON, texto que se ajusta ao espaço, unidades
físicas e um [aplicativo de exemplo](example) completo, também em português.

## Author

**Jean Bodenberg** — [@bodenberg](https://github.com/bodenberg) · Apache 2.0
