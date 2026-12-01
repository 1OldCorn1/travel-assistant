import { CommonHeader } from '../../common/CommonHeader';
import { AppStyle } from '../../common/AppStyle';

@Component
export struct PlanPage {
  build() {
    Column() {
      CommonHeader({ title: '旅行计划' })

      Column() {
        Text('🗓️')
          .fontSize(AppStyle.PLACEHOLDER_ICON_SIZE)
        Text('在这里创建和管理你的旅行计划')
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
