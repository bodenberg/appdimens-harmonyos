import {
  DpQualifier,
  hdp,
  hdpLw,
  hdpPw,
  mainScope,
  sdp,
  sdpa,
  sdpi,
  sdpLh,
  sdpLw,
  sdpPh,
  ssp,
  Strategy,
  wdp,
  wdpLh
} from 'appdimens';
import { Card, Page } from '../components/Card';
import { SizeBar, SliderRow } from '../components/Rows';

class NamedStrategy {
  readonly name: string;
  readonly strategy: Strategy;

  constructor(name: string, strategy: Strategy) {
    this.name = name;
    this.strategy = strategy;
  }
}

const ALL: NamedStrategy[] = [
  new NamedStrategy('sdp · scaled', Strategy.SCALED),
  new NamedStrategy('psdp · percent', Strategy.PERCENT),
  new NamedStrategy('pwsdp · power', Strategy.POWER),
  new NamedStrategy('fsdp · fluid', Strategy.FLUID),
  new NamedStrategy('asdp · auto', Strategy.AUTO),
  new NamedStrategy('dgsdp · diagonal', Strategy.DIAGONAL),
  new NamedStrategy('flsdp · fill', Strategy.FILL),
  new NamedStrategy('ftsdp · fit', Strategy.FIT),
  new NamedStrategy('isdp · interpolated', Strategy.INTERPOLATED),
  new NamedStrategy('logsdp · logarithmic', Strategy.LOGARITHMIC),
  new NamedStrategy('prsdp · perimeter', Strategy.PERIMETER),
  new NamedStrategy('dsdp · density', Strategy.DENSITY)
];

@ComponentV2
export struct StrategiesView {
  @Local value: number = 48;
  @Local corrected: boolean = false;

  build() {
    Page() {
      this.strategies()
      this.sides()
    }
  }

  @Builder
  strategies() {
    Card({ title: $r('app.string.strategies_title'), help: $r('app.string.strategies_help') }) {
      Column({ space: sdp(10) }) {
        SliderRow({
          name: $r('app.string.value'),
          value: this.value,
          min: 4,
          max: 120,
          onValue: (value: number) => {
            this.value = value;
          }
        })
        Row({ space: sdp(8) }) {
          Text($r('app.string.aspect_ratio'))
            .fontSize(ssp(13))
            .fontColor($r('app.color.text'))
            .layoutWeight(1)
          Toggle({ type: ToggleType.Switch, isOn: this.corrected })
            .onChange((on: boolean) => {
              this.corrected = on;
            })
            .accessibilityText($r('app.string.aspect_ratio'))
        }
        .width('100%')
        ForEach(ALL, (item: NamedStrategy) => {
          SizeBar({
            name: item.name,
            extent: mainScope.dp(this.value, { strategy: item.strategy, aspectRatio: this.corrected })
          })
        }, (item: NamedStrategy) => item.name)
      }
      .width('100%')
    }
  }

  @Builder
  sides() {
    Card({ title: $r('app.string.axis_title'), help: $r('app.string.axis_help') }) {
      Column({ space: sdp(10) }) {
        SizeBar({ name: 'sdp', extent: sdp(this.value) })
        SizeBar({ name: 'hdp', extent: hdp(this.value) })
        SizeBar({ name: 'wdp', extent: wdp(this.value) })
        SizeBar({ name: 'sdpLw', extent: sdpLw(this.value) })
        SizeBar({ name: 'sdpLh', extent: sdpLh(this.value) })
        SizeBar({ name: 'sdpPh', extent: sdpPh(this.value) })
        SizeBar({ name: 'hdpLw', extent: hdpLw(this.value) })
        SizeBar({ name: 'hdpPw', extent: hdpPw(this.value) })
        SizeBar({ name: 'wdpLh', extent: wdpLh(this.value) })
        SizeBar({ name: 'sdpa', extent: sdpa(this.value) })
        SizeBar({ name: 'sdpi', extent: sdpi(this.value) })
        SizeBar({
          name: 'sensitivity: 0.01',
          extent: mainScope.dp(this.value, { qualifier: DpQualifier.SMALL_WIDTH, aspectRatio: true, sensitivity: 0.01 })
        })
      }
      .width('100%')
    }
  }
}
