import {
  BuiltInStrategies,
  cdp,
  clamp,
  csp,
  customScaleStrategy,
  CustomPresets,
  DeviceClass,
  findStrategy,
  scalingFormula,
  ScalingStrategy,
  ScreenInfo,
  sdp,
  ssp,
  strategyIds
} from 'appdimens';
import { Card, Page } from '../components/Card';
import { InfoRow, shown, SizeBar } from '../components/Rows';

// The factor runs once per window. A formula runs for each value.
const PRODUCT = customScaleStrategy((screen: ScreenInfo) => clamp(screen.width / 360, 0.85, 1.8));
const TOUCH = scalingFormula((base: number, screen: ScreenInfo) =>
  Math.max(48, screen.device === DeviceClass.TV ? base * 1.5 : base * screen.smallestWidth / 360));

const PROVIDED: ScalingStrategy[] = [
  BuiltInStrategies.SCALED, BuiltInStrategies.POWER, BuiltInStrategies.LOGARITHMIC, BuiltInStrategies.INTERPOLATED,
  BuiltInStrategies.DIAGONAL, BuiltInStrategies.PERIMETER, BuiltInStrategies.FIXED, CustomPresets.TABLET_FRIENDLY,
  CustomPresets.COMPACT_FIRST, CustomPresets.TV_SAFE, CustomPresets.WEARABLE, CustomPresets.GAME_HUD,
  CustomPresets.READABLE_TEXT
];

@ComponentV2
export struct CustomView {
  @Local formula: string = 'base * pow(sw / 360, 0.8)';
  /** The last formula without errors. */
  @Local accepted: string = 'base * pow(sw / 360, 0.8)';
  @Local problem: string = '';

  build() {
    Page() {
      this.code()
      this.text()
      this.json()
      this.provided()
    }
  }

  @Builder
  code() {
    Card({ title: $r('app.string.custom_code_title'), help: $r('app.string.custom_code_help') }) {
      Column({ space: sdp(10) }) {
        SizeBar({ name: 'cdp(48, PRODUCT)', extent: cdp(48, PRODUCT) })
        SizeBar({ name: 'cdp(40, TOUCH)', extent: cdp(40, TOUCH) })
      }
      .width('100%')
    }
  }

  @Builder
  text() {
    Card({ title: $r('app.string.custom_formula_title') }) {
      Column({ space: sdp(10) }) {
        TextInput({ text: this.formula })
          .fontSize(ssp(14))
          .fontColor($r('app.color.text'))
          .onChange((value: string) => this.tryFormula(value))
          .accessibilityText($r('app.string.custom_formula_title'))
        if (this.problem !== '') {
          Text(this.problem)
            .fontSize(ssp(12))
            .fontColor($r('app.color.error'))
        }
        SizeBar({ name: 'cdp(48, formula)', extent: cdp(48, this.accepted) })
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
    }
  }

  @Builder
  json() {
    Card({ title: $r('app.string.custom_json_title'), help: $r('app.string.custom_json_help') }) {
      Column({ space: sdp(10) }) {
        ForEach(strategyIds(), (id: string) => {
          SizeBar({ name: `cdp(48, '${id}')`, extent: cdp(48, id) })
          Text(findStrategy(id)?.explain())
            .fontSize(ssp(11))
            .fontColor($r('app.color.text_secondary'))
        }, (id: string) => id)
        Text($r('app.string.text_sample'))
          .fontSize(csp(16, 'reading'))
          .fontColor($r('app.color.text'))
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
    }
  }

  @Builder
  provided() {
    Card({ title: $r('app.string.custom_presets_title') }) {
      Column({ space: sdp(6) }) {
        ForEach(PROVIDED, (strategy: ScalingStrategy) => {
          InfoRow({ name: strategy.id, value: `16 → ${shown(cdp(16, strategy))} vp` })
        }, (strategy: ScalingStrategy) => strategy.id)
      }
      .width('100%')
    }
  }

  private tryFormula(text: string): void {
    this.formula = text;
    try {
      const result = scalingFormula(text).resolve().scale(48);
      if (Number.isFinite(result)) {
        this.accepted = text;
        this.problem = '';
      } else {
        this.problem = `48 → ${result}`;
      }
    } catch (error) {
      this.problem = (error as Error).message;
    }
  }
}
