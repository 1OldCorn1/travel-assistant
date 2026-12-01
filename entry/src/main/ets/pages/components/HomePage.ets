import { AppStyle } from '../../common/AppStyle';

interface FeatureItem {
  icon: string;
  title: string;
  desc: string;
  target: number;
}

@Component
export struct HomePage {
  onNavigate: (index: number) => void = () => {};

  private features: FeatureItem[] = [
    { icon: '🗓️', title: '旅行计划', desc: '创建行程安排', target: 1 },
    { icon: '🗺️', title: '路线查看', desc: '规划出行路径', target: 2 },
    { icon: '💰', title: '旅行预算', desc: '统计旅行开支', target: 3 },
    { icon: '🧳', title: '行李清单', desc: '整理随身物品', target: 4 },
  ];

  build() {
    Scroll() {
      Column() {
        // 顶部渐变 Banner
        Column() {
          Text('旅游小助手')
            .fontSize(26)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
          Text('一站式规划你的出行安排')
            .fontSize(AppStyle.SUB_SIZE)
            .fontColor('#E8F0FF')
            .margin({ top: 8 })
        }
        .width('100%')
        .padding({ top: 24, bottom: 28, left: AppStyle.PAGE_PADDING })
        .alignItems(HorizontalAlign.Start)
        .linearGradient({
          angle: 135,
          colors: [['#0A59F7', 0], ['#00B4D8', 1]]
        })

        // 项目简介卡片
        Column() {
          Text('项目简介')
            .fontSize(AppStyle.TITLE_SIZE)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .margin({ bottom: 10 })

          Text('本应用基于 HarmonyOS 开发，面向出行人群，提供旅行计划管理、路线查看、旅行预算统计、行李清单管理四大功能，帮你一站式规划出行安排。')
            .fontSize(AppStyle.BODY_SIZE)
            .fontColor($r('app.color.text_secondary'))
            .lineHeight(24)
        }
        .width('100%')
        .padding(16)
        .margin({ top: 16 })
        .backgroundColor($r('app.color.bg_card'))
        .borderRadius(12)

        // 功能入口标题
        Text('功能入口')
          .fontSize(AppStyle.TITLE_SIZE)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
          .margin({ top: 24, bottom: 12 })

        // 2×2 功能入口卡片
        Grid() {
          ForEach(this.features, (item: FeatureItem) => {
            GridItem() {
              Column() {
                Text(item.icon)
                  .fontSize(32)
                Text(item.title)
                  .fontSize(AppStyle.BODY_SIZE)
                  .fontWeight(FontWeight.Medium)
                  .fontColor($r('app.color.text_primary'))
                  .margin({ top: 8 })
                Text(item.desc)
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: 4 })
              }
              .width('100%')
              .height('100%')
              .padding(16)
              .backgroundColor($r('app.color.bg_card'))
              .borderRadius(12)
              .onClick(() => {
                this.onNavigate(item.target);
              })
            }
          }, (item: FeatureItem) => item.title)
        }
        .columnsTemplate('1fr 1fr')
        .rowsTemplate('1fr 1fr')
        .columnsGap(12)
        .rowsGap(12)
        .width('100%')
        .height(280)
      }
      .width('100%')
      .padding({
        left: AppStyle.PAGE_PADDING,
        right: AppStyle.PAGE_PADDING,
        bottom: 24
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }
}
