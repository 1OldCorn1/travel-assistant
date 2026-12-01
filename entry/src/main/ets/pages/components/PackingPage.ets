import { CommonHeader } from '../../common/CommonHeader';
import { AppStyle } from '../../common/AppStyle';

@Component
export struct PackingPage {
  build() {
    Column() {
      CommonHeader({ title: '行李清单' })

      Column() {
        Text('🧳')
          .fontSize(AppStyle.PLACEHOLDER_ICON_SIZE)
        Text('在这里整理你的行李物品')
          .fontSize(AppStyle.BODY_SIZE)
          .fontColor($r('app.color.text_secondary'))
          .margin({ top: 16 })
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }
}
