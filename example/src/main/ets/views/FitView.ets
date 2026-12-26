import { currentScreen, fitBox, fitText, ResizeRange, sdp, ssp } from 'appdimens';
import { Card, Page } from '../components/Card';
import { InfoRow, shown, SliderRow } from '../components/Rows';

const TITLE: string = 'AppDimens · HarmonyOS';
const FONT_SIZES: ResizeRange = new ResizeRange(10, 60, 0.5);
const BOX_SIZES: ResizeRange = new ResizeRange(24, 240, 8);
const AREA_HEIGHT: number = 160;

@ComponentV2
export struct FitView {
  @Local textWidth: number = 220;
  @Local boxWidth: number = 140;

  build() {
    Page() {
      this.text()
      this.box()
    }
  }

  @Builder
  text() {
    Card({ title: $r('app.string.fit_text_title'), help: $r('app.string.fit_text_help') }) {
      Column({ space: sdp(10) }) {
        SliderRow({
          name: $r('app.string.width'),
          value: this.textWidth,
          min: 80,
          max: 300,
          onValue: (value: number) => {
            this.textWidth = value;
          }
        })
        Text(TITLE)
          .fontSize(this.fontSize())
          .fontColor($r('app.color.text'))
          .maxLines(1)
          .width(this.textWidth)
          .backgroundColor($r('app.color.accent_soft'))
        InfoRow({ name: 'fitText', value: `${shown(this.fontSize())} fp` })
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
    }
  }

  @Builder
  box() {
    Card({ title: $r('app.string.fit_box_title'), help: $r('app.string.fit_box_help') }) {
      Column({ space: sdp(10) }) {
        SliderRow({
          name: $r('app.string.width'),
          value: this.boxWidth,
          min: 40,
          max: 300,
          onValue: (value: number) => {
            this.boxWidth = value;
          }
        })
        Stack() {
          Text(shown(fitBox(this.boxWidth, AREA_HEIGHT, BOX_SIZES)))
            .fontSize(ssp(12))
            .fontColor($r('app.color.card'))
            .textAlign(TextAlign.Center)
            .width(fitBox(this.boxWidth, AREA_HEIGHT, BOX_SIZES))
            .height(fitBox(this.boxWidth, AREA_HEIGHT, BOX_SIZES))
            .backgroundColor($r('app.color.accent'))
        }
        .width(this.boxWidth)
        .height(AREA_HEIGHT)
        .backgroundColor($r('app.color.accent_soft'))
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
    }
  }

  private fontSize(): number {
    // Reading the window makes the text be measured again when the user changes the font size.
    currentScreen();
    return fitText(this.getUIContext(), { text: TITLE, width: this.textWidth, maxLines: 1, range: FONT_SIZES });
  }
}
