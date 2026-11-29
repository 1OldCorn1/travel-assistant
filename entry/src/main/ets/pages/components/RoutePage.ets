@Component
export struct RoutePage {
  build() {
    Column() {
      Row() {
        Text('路线查看')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .height(56)
      .padding({ left: 20 })
      .backgroundColor('#FFFFFF')

      Column() {
        Text('🗺️')
          .fontSize(56)
        Text('在这里查看你的出行路线')
          .fontSize(16)
          .fontColor('#909090')
          .margin({ top: 16 })
      }
      .width('100%')
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F8FA')
  }
}
