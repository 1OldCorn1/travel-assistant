import { AppStyle } from '../../common/AppStyle';

interface FeatureItem {
  icon: string;
  title: string;
  desc: string;
  target: number;
}

interface DestinationItem {
  name: string;
  province: string;
  desc: string;
  icon: string;
  rating: string;
  colors: string[];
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

  // 推荐目的地静态数据
  private destinations: DestinationItem[] = [
    { name: '三亚', province: '海南 · 海岛度假', desc: '阳光沙滩，热带风情', icon: '🏖️', rating: '4.9', colors: ['#4FC3F7', '#0288D1'] },
    { name: '丽江', province: '云南 · 古城雪山', desc: '漫步古城，感受浪漫', icon: '🏔️', rating: '4.8', colors: ['#81C784', '#388E3C'] },
    { name: '成都', province: '四川 · 美食之都', desc: '品尝美食，邂逅熊猫', icon: '🐼', rating: '4.8', colors: ['#FFB74D', '#F57C00'] },
    { name: '厦门', province: '福建 · 海上花园', desc: '文艺街巷，面朝大海', icon: '🌊', rating: '4.7', colors: ['#4DD0E1', '#0097A7'] },
    { name: '西安', province: '陕西 · 千年古都', desc: '触摸历史，梦回长安', icon: '🏯', rating: '4.8', colors: ['#BA68C8', '#7B1FA2'] },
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
            .margin({ top: AppStyle.SPACE_SM })
        }
        .width('100%')
        .padding({ top: AppStyle.SPACE_XXL, bottom: AppStyle.SPACE_XXL, left: AppStyle.PAGE_PADDING })
        .alignItems(HorizontalAlign.Start)
        .linearGradient({
          angle: 135,
          colors: [['#0A59F7', 0], ['#4C9DFF', 1]]
        })

        // 项目简介卡片
        Column() {
          Text('项目简介')
            .fontSize(AppStyle.TITLE_SIZE)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .margin({ bottom: AppStyle.SPACE_MD })

          Text('本应用基于 HarmonyOS 开发，面向出行人群，提供旅行计划管理、路线查看、旅行预算统计、行李清单管理四大功能，帮你一站式规划出行安排。')
            .fontSize(AppStyle.BODY_SIZE)
            .fontColor($r('app.color.text_secondary'))
            .lineHeight(24)
        }
        .width('100%')
        .padding(AppStyle.CARD_PADDING)
        .margin({ top: AppStyle.SPACE_LG })
        .backgroundColor($r('app.color.bg_card'))
        .borderRadius(AppStyle.RADIUS_MD)
        .transition(
          TransitionEffect.OPACITY
            .combine(TransitionEffect.translate({ y: 10 }))
            .animation({ duration: AppStyle.DURATION_NORMAL, curve: Curve.EaseOut })
        )

        // 功能入口标题
        Text('功能入口')
          .fontSize(AppStyle.TITLE_SIZE)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
          .margin({ top: AppStyle.SPACE_XXL, bottom: AppStyle.SPACE_MD })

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
                  .margin({ top: AppStyle.SPACE_SM })
                Text(item.desc)
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: AppStyle.SPACE_XS })
              }
              .width('100%')
              .height('100%')
              .padding(AppStyle.CARD_PADDING)
              .backgroundColor($r('app.color.bg_card'))
              .borderRadius(AppStyle.RADIUS_MD)
              .transition(
                TransitionEffect.OPACITY
                  .combine(TransitionEffect.translate({ y: 10 }))
                  .animation({ duration: AppStyle.DURATION_NORMAL, curve: Curve.EaseOut })
              )
              .onClick(() => {
                this.onNavigate(item.target);
              })
            }
          }, (item: FeatureItem) => item.title)
        }
        .columnsTemplate('1fr 1fr')
        .rowsTemplate('1fr 1fr')
        .columnsGap(AppStyle.SPACE_MD)
        .rowsGap(AppStyle.SPACE_MD)
        .width('100%')
        .height(280)

        // ===== 修复：推荐目的地（卡片高度统一 + 内层滚动明确高度） =====
        Text('推荐目的地')
          .fontSize(AppStyle.TITLE_SIZE)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .width('100%')
          .margin({ top: AppStyle.SPACE_XXL, bottom: AppStyle.SPACE_MD })

        Scroll() {
          Row({ space: AppStyle.SPACE_MD }) {
            ForEach(this.destinations, (item: DestinationItem) => {
              Column() {
                // 图片区（渐变 + emoji 占位）
                Column() {
                  Text(item.icon)
                    .fontSize(40)
                }
                .width('100%')
                .height(88)
                .borderRadius({
                  topLeft: AppStyle.RADIUS_MD, topRight: AppStyle.RADIUS_MD,
                  bottomLeft: 0, bottomRight: 0
                })
                .linearGradient({
                  angle: 135,
                  colors: [[item.colors[0], 0], [item.colors[1], 1]]
                })
                .justifyContent(FlexAlign.Center)

                // 文字区
                Column() {
                  Text(item.name)
                    .fontSize(AppStyle.BODY_SIZE)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.text_primary'))
                  Text(item.province)
                    .fontSize(AppStyle.SUB_SIZE)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: AppStyle.SPACE_XS })
                  Text(item.desc)
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: AppStyle.SPACE_SM })
                    .maxLines(2)
                  Text('⭐ ' + item.rating)
                    .fontSize(12)
                    .fontColor('#FF8F00')
                    .margin({ top: AppStyle.SPACE_SM })
                }
                .width('100%')
                .layoutWeight(1)   // 占满剩余高度，各卡片文字区对齐
                .padding(AppStyle.SPACE_SM)
                .alignItems(HorizontalAlign.Start)
              }
              .width(140)
              .height(210)         // 卡片固定高度，统一不齐
              .backgroundColor($r('app.color.bg_card'))
              .borderRadius(AppStyle.RADIUS_MD)
              .transition(
                TransitionEffect.OPACITY
                  .combine(TransitionEffect.translate({ y: 10 }))
                  .animation({ duration: AppStyle.DURATION_NORMAL, curve: Curve.EaseOut })
              )
              .clip(true)
            }, (item: DestinationItem) => item.name)
          }
          .padding({ right: AppStyle.PAGE_PADDING })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .height(210)               // 关键：内层 Scroll 明确高度
        // ============================
      }
      .width('100%')
      .padding({
        left: AppStyle.PAGE_PADDING,
        right: AppStyle.PAGE_PADDING,
        bottom: AppStyle.SPACE_XXL
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }
}
