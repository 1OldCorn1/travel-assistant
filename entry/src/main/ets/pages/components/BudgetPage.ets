import { CommonHeader } from '../../common/CommonHeader';
import { AppStyle } from '../../common/AppStyle';

@Component
export struct BudgetPage {
  build() {
    Column() {
      CommonHeader({ title: '旅行预算' })

      Column() {
        Text('💰')
          .fontSize(AppStyle.PLACEHOLDER_ICON_SIZE)
        Text('在这里统计你的旅行开支')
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
