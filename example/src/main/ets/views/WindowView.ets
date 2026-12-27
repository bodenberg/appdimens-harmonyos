import { common } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import {
  asdp,
  currentScreen,
  DeviceClass,
  dimen,
  DimenScope,
  Orientation,
  ScreenInfo,
  sdp,
  spaceH,
  spaceSw,
  spaceW,
  ssp,
  Strategy
} from 'appdimens';
import { Card, Page } from '../components/Card';
import { InfoRow, shown, SizeBar } from '../components/Rows';

class Sample {
  readonly name: string;
  readonly scope: DimenScope;

  constructor(name: string, screen: ScreenInfo) {
    this.name = name;
    this.scope = new DimenScope(screen);
  }
}

const SAMPLES: Sample[] = [
  new Sample('Phone 360 × 780', new ScreenInfo({ width: 360, height: 780 })),
  new Sample('Foldable 673 × 841', new ScreenInfo({ width: 673, height: 841 })),
  new Sample('Tablet 800 × 1280', new ScreenInfo({ width: 800, height: 1280 })),
  new Sample('TV 960 × 540', new ScreenInfo({ width: 960, height: 540, device: DeviceClass.TV })),
  new Sample('Watch 233 × 233', new ScreenInfo({ width: 233, height: 233, device: DeviceClass.WATCH }))
];

const GAP = dimen(16)
  .on(12, { orientation: Orientation.LANDSCAPE })
  .on(20, { minSize: 600 })
  .on(32, { device: DeviceClass.TV });

@ComponentV2
export struct WindowView {
  build() {
    Page() {
      this.current()
      this.rules()
      this.share()
      this.comparison()
    }
  }

  @Builder
  current() {
    Card({ title: $r('app.string.window_title'), help: $r('app.string.window_help') }) {
      Column({ space: sdp(6) }) {
        InfoRow({
          name: $r('app.string.window_size'),
          value: `${shown(currentScreen().width)} × ${shown(currentScreen().height)} vp`
        })
        InfoRow({ name: $r('app.string.window_smallest'), value: `${shown(currentScreen().smallestWidth)} vp` })
        InfoRow({ name: $r('app.string.window_device'), value: currentScreen().device })
        InfoRow({ name: $r('app.string.window_density'), value: shown(currentScreen().density) })
        InfoRow({ name: $r('app.string.window_font'), value: shown(currentScreen().fontScale) })
        InfoRow({
          name: $r('app.string.window_shared'),
          value: currentScreen().multiWindow ? $r('app.string.yes') : $r('app.string.no')
        })
        Button($r('app.string.rotate'))
          .fontSize(ssp(14))
          .height(Math.max(48, sdp(40)))
          .margin({ top: sdp(6) })
          .onClick(() => this.turn())
      }
      .width('100%')
    }
  }

  @Builder
  rules() {
    Card({ title: $r('app.string.rules_title'), help: $r('app.string.rules_help') }) {
      Column({ space: sdp(6) }) {
        InfoRow({ name: 'dimen(16)', value: `${shown(GAP.value)} → ${shown(GAP.sdp)} vp` })
        Row({ space: GAP.sdp }) {
          ForEach([0, 1, 2, 3], () => {
            Row()
              .width(sdp(28))
              .height(sdp(28))
              .borderRadius(sdp(6))
              .backgroundColor($r('app.color.accent'))
          }, (item: number) => item.toString())
        }
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
    }
  }

  @Builder
  share() {
    Card({ title: $r('app.string.space_title') }) {
      Column({ space: sdp(8) }) {
        SizeBar({ name: 'spaceW(50)', extent: spaceW(50) })
        SizeBar({ name: 'spaceH(10)', extent: spaceH(10) })
        SizeBar({ name: 'spaceSw(25)', extent: spaceSw(25) })
      }
      .width('100%')
    }
  }

  @Builder
  comparison() {
    Card({ title: $r('app.string.compare_title'), help: $r('app.string.compare_help') }) {
      Column({ space: sdp(6) }) {
        InfoRow({ name: '', value: 'sdp · asdp' })
        ForEach(SAMPLES, (sample: Sample) => {
          InfoRow({
            name: sample.name,
            value: `${shown(sample.scope.dp(16))} · ${shown(sample.scope.dp(16, { strategy: Strategy.AUTO }))} vp`
          })
        }, (sample: Sample) => sample.name)
        InfoRow({ name: $r('app.string.window_title'), value: `${shown(sdp(16))} · ${shown(asdp(16))} vp` })
      }
      .width('100%')
    }
  }

  private turn(): void {
    const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
    const orientation = currentScreen().landscape ? window.Orientation.PORTRAIT : window.Orientation.LANDSCAPE;
    try {
      context.windowStage.getMainWindowSync().setPreferredOrientation(orientation, () => {});
    } catch (error) {
      // Computers do not turn the window.
    }
  }
}
