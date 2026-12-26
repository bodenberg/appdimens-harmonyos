import { assp, csp, currentScreen, hsp, logssp, sdp, sem, ssp, sspPx, wsp } from 'appdimens';
import { Card, Page } from '../components/Card';
import { InfoRow, shown } from '../components/Rows';

/** The sample text in one size, with the name of the call. */
@ComponentV2
struct Sample {
  @Require @Param name: string;
  /** In fp. */
  @Require @Param extent: number;

  build() {
    Column({ space: sdp(2) }) {
      InfoRow({ name: this.name, value: `${shown(this.extent)} fp` })
      Text($r('app.string.text_sample'))
        .fontSize(this.extent)
        .fontColor($r('app.color.text'))
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }
}

@ComponentV2
export struct TextView {
  build() {
    Page() {
      Card({ title: $r('app.string.text_title'), help: $r('app.string.text_help') }) {
        Column({ space: sdp(12) }) {
          InfoRow({ name: $r('app.string.window_font'), value: shown(currentScreen().fontScale) })
          Sample({ name: 'ssp(16)', extent: ssp(16) })
          Sample({ name: 'sem(16)', extent: sem(16) })
          Sample({ name: 'hsp(16)', extent: hsp(16) })
          Sample({ name: 'wsp(16)', extent: wsp(16) })
          Sample({ name: 'assp(16)', extent: assp(16) })
          Sample({ name: 'logssp(16)', extent: logssp(16) })
          Sample({ name: "csp(16, 'readableText')", extent: csp(16, 'readableText') })
          InfoRow({ name: 'sspPx(16)', value: `${shown(sspPx(16))} px` })
        }
        .width('100%')
      }
    }
  }
}
