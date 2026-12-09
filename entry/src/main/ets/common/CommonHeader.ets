import { AppStyle } from './AppStyle';

@Component
export struct CommonHeader {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop showBack: boolean = false;
  onBack: () => void = () => {};

  build() {
    Row() {
      if (this.showBack) {
        Text('‹')
          .fontSize(30)
          .fontColor($r('app.color.text_primary'))
          .width(36)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            this.onBack();
          })
      }

      Column() {
        Text(this.title)
          .fontSize(AppStyle.TITLE_SIZE)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))

        if (this.subtitle !== '') {
          Text(this.subtitle)
            .fontSize(AppStyle.SUB_SIZE)
            .fontColor($r('app.color.text_secondary'))
            .margin({ top: AppStyle.SPACE_XS })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .height(this.subtitle !== ''
      ? AppStyle.HEADER_HEIGHT_WITH_SUB
      : AppStyle.HEADER_HEIGHT)
    .padding({ left: AppStyle.PAGE_PADDING, right: AppStyle.PAGE_PADDING })
    .backgroundColor($r('app.color.bg_card'))
    .border({ width: { bottom: 1 }, color: $r('app.color.divider') })
  }
}
