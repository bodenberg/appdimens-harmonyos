import { sdp, ssp } from 'appdimens';

/** A titled block. The content goes in braces after it. */
@ComponentV2
export struct Card {
  @Require @Param title: ResourceStr;
  @Param help: ResourceStr = '';
  @BuilderParam content: () => void;

  build() {
    Column({ space: sdp(10) }) {
      Text(this.title)
        .fontSize(ssp(16))
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text'))
        .accessibilityLevel('yes')
      if (this.help !== '') {
        Text(this.help)
          .fontSize(ssp(12))
          .fontColor($r('app.color.text_secondary'))
      }
      this.content()
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(sdp(14))
    .borderRadius(sdp(14))
    .backgroundColor($r('app.color.card'))
  }
}

/** The page of a tab: scrolls, and does not get too wide on large windows. */
@ComponentV2
export struct Page {
  @BuilderParam content: () => void;

  build() {
    Scroll() {
      Column({ space: sdp(12) }) {
        this.content()
      }
      .constraintSize({ maxWidth: 840 })
      .padding(sdp(12))
    }
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .scrollBar(BarState.Auto)
  }
}
