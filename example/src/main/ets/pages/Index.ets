import { sdp, ssp } from 'appdimens';
import { CustomView } from '../views/CustomView';
import { FitView } from '../views/FitView';
import { StrategiesView } from '../views/StrategiesView';
import { TextView } from '../views/TextView';
import { UnitsView } from '../views/UnitsView';
import { WindowView } from '../views/WindowView';

@Entry
@ComponentV2
struct Index {
  @Local selected: number = 0;

  build() {
    Tabs({ index: this.selected }) {
      TabContent() {
        WindowView()
      }
      .tabBar(this.tab(0, $r('app.string.tab_window')))

      TabContent() {
        StrategiesView()
      }
      .tabBar(this.tab(1, $r('app.string.tab_strategies')))

      TabContent() {
        TextView()
      }
      .tabBar(this.tab(2, $r('app.string.tab_text')))

      TabContent() {
        CustomView()
      }
      .tabBar(this.tab(3, $r('app.string.tab_custom')))

      TabContent() {
        FitView()
      }
      .tabBar(this.tab(4, $r('app.string.tab_fit')))

      TabContent() {
        UnitsView()
      }
      .tabBar(this.tab(5, $r('app.string.tab_units')))
    }
    .barMode(BarMode.Scrollable)
    .barHeight(Math.max(48, sdp(44)))
    .onChange((index: number) => {
      this.selected = index;
    })
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page'))
  }

  @Builder
  tab(index: number, title: Resource) {
    Text(title)
      .fontSize(ssp(14))
      .fontWeight(this.selected === index ? FontWeight.Bold : FontWeight.Normal)
      .fontColor(this.selected === index ? $r('app.color.accent') : $r('app.color.text_secondary'))
      .padding({ left: sdp(14), right: sdp(14) })
      .height('100%')
  }
}
