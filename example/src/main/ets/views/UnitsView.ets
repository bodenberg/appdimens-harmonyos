import {
  cm,
  inch,
  mm,
  physicalPpi,
  radiusFromCircumference,
  radiusFromDiameter,
  sdp,
  setPhysicalPpi,
  ssp,
  toFp,
  UnitType
} from 'appdimens';
import { Card, Page } from '../components/Card';
import { shown, SizeBar, SliderRow } from '../components/Rows';

@ComponentV2
export struct UnitsView {
  build() {
    Page() {
      Card({ title: $r('app.string.units_title'), help: $r('app.string.units_help') }) {
        Column({ space: sdp(12) }) {
          SizeBar({ name: 'cm(5)', extent: cm(5) })
          SizeBar({ name: 'mm(20)', extent: mm(20) })
          SizeBar({ name: 'inch(1)', extent: inch(1) })
          Text($r('app.string.units_circle'))
            .fontSize(ssp(13))
            .fontColor($r('app.color.text_secondary'))
          Column()
            .width(radiusFromCircumference(6, UnitType.CM) * 2)
            .height(radiusFromCircumference(6, UnitType.CM) * 2)
            .borderRadius(radiusFromCircumference(6, UnitType.CM))
            .backgroundColor($r('app.color.accent'))
          SizeBar({ name: 'radiusFromDiameter(20 mm)', extent: radiusFromDiameter(20, UnitType.MM) })
          Text($r('app.string.units_text'))
            .fontSize(toFp(4, UnitType.MM))
            .fontColor($r('app.color.text'))
          SliderRow({
            name: $r('app.string.units_ppi'),
            value: Math.round(physicalPpi()),
            min: 80,
            max: 700,
            onValue: (value: number) => setPhysicalPpi(value)
          })
          Text(`${shown(physicalPpi())} ppi`)
            .fontSize(ssp(13))
            .fontColor($r('app.color.text_secondary'))
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
      }
    }
  }
}
