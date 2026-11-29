@Component
export struct BudgetPage {
  build() {
    Column() {
      Row() {
        Text('旅行预算')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .height(56)
      .padding({ left: 20 })
      .backgroundColor('#FFFFFF')

      Column() {
        Text('💰')
          .fontSize(56)
        Text('在这里统计你的旅行开支')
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
