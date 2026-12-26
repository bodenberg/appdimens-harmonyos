import { sdp, ssp } from 'appdimens';

/** A number with one or two decimals, for the labels. */
export function shown(value: number): string {
  return Number.isInteger(value) ? value.toFixed(0) : value.toFixed(2);
}

/** A name on the left and a value on the right. */
@ComponentV2
export struct InfoRow {
  @Require @Param name: ResourceStr;
  @Require @Param value: ResourceStr;

  build() {
    Row({ space: sdp(8) }) {
      Text(this.name)
        .fontSize(ssp(13))
        .fontColor($r('app.color.text_secondary'))
        .layoutWeight(1)
      Text(this.value)
        .fontSize(ssp(13))
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text'))
        .textAlign(TextAlign.End)
        .constraintSize({ maxWidth: '60%' })
    }
    .width('100%')
    .accessibilityGroup(true)
  }
}

/** A bar whose length is a size, with its name and value. */
@ComponentV2
export struct SizeBar {
  @Require @Param name: string;
  /** Length in vp. A bar never leaves the card. */
  @Require @Param extent: number;

  build() {
    Column({ space: sdp(3) }) {
      InfoRow({ name: this.name, value: `${shown(this.extent)} vp` })
      Row()
        .width(Math.max(0, this.extent))
        .height(sdp(8))
        .borderRadius(sdp(4))
        .backgroundColor($r('app.color.accent'))
        .constraintSize({ maxWidth: '100%' })
        .accessibilityLevel('no')
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }
}

/** A slider with its name and value. */
@ComponentV2
export struct SliderRow {
  @Require @Param name: ResourceStr;
  @Require @Param value: number;
  @Param min: number = 0;
  @Param max: number = 100;
  @Param step: number = 1;
  @Event onValue: (value: number) => void = () => {
  };

  build() {
    Column() {
      InfoRow({ name: this.name, value: shown(this.value) })
      Slider({ value: this.value, min: this.min, max: this.max, step: this.step })
        .selectedColor($r('app.color.accent'))
        .onChange((value: number) => this.onValue(value))
        .accessibilityText(shown(this.value))
    }
    .width('100%')
  }
}
