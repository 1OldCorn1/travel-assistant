import { CommonHeader } from '../../common/CommonHeader';
import { AppStyle } from '../../common/AppStyle';

interface RouteItem {
  id: number;
  title: string;
  from: string;
  to: string;
  distance: string;
  duration: string;
  transport: string;
  icon: string;
  colors: string[];
}

@Component
export struct RoutePage {
  // 静态路线数据（后续可替换为数据库查询）
  private routes: RouteItem[] = [
    { id: 1, title: '三亚环岛游', from: '三亚市区', to: '亚龙湾', distance: '28 km', duration: '40 分钟', transport: '自驾', icon: '🚗', colors: ['#4FC3F7', '#0288D1'] },
    { id: 2, title: '丽江古城漫步', from: '丽江站', to: '古城北门', distance: '6 km', duration: '15 分钟', transport: '打车', icon: '🚕', colors: ['#81C784', '#388E3C'] },
    { id: 3, title: '成都美食探索', from: '春熙路', to: '宽窄巷子', distance: '3 km', duration: '20 分钟', transport: '步行', icon: '🚶', colors: ['#FFB74D', '#F57C00'] },
    { id: 4, title: '厦门海边骑行', from: '曾厝垵', to: '环岛路', distance: '12 km', duration: '50 分钟', transport: '骑行', icon: '🚲', colors: ['#4DD0E1', '#0097A7'] },
  ];

  build() {
    Column() {
      CommonHeader({ title: '路线查看' })

      Scroll() {
        Column() {
          // 概览卡片
          Column() {
            Row() {
              Column() {
                Text('我的出行路线')
                  .fontSize(AppStyle.TITLE_SIZE)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
                Text('共 ' + this.routes.length + ' 条路线 · 一站式规划你的行程')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor('#E8F0FF')
                  .margin({ top: 6 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Text('🗺️')
                .fontSize(44)
            }
            .width('100%')
            .padding(18)
          }
          .width('100%')
          .margin({ top: 16 })
          .borderRadius(12)
          .linearGradient({
            angle: 135,
            colors: [['#0A59F7', 0], ['#00B4D8', 1]]
          })

          // 列表标题
          Text('路线列表')
            .fontSize(AppStyle.TITLE_SIZE)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .width('100%')
            .margin({ top: 24, bottom: 12 })

          // 路线卡片列表
          ForEach(this.routes, (item: RouteItem) => {
            Column() {
              Row() {
                // 左侧图标
                Column() {
                  Text(item.icon)
                    .fontSize(26)
                }
                .width(48)
                .height(48)
                .borderRadius(24)
                .linearGradient({
                  angle: 135,
                  colors: [[item.colors[0], 0], [item.colors[1], 1]]
                })
                .justifyContent(FlexAlign.Center)

                // 中间信息
                Column() {
                  Text(item.title)
                    .fontSize(AppStyle.BODY_SIZE)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.text_primary'))
                  Text(item.from + ' → ' + item.to)
                    .fontSize(AppStyle.SUB_SIZE)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: 4 })
                  Text(item.distance + ' · ' + item.duration)
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: 4 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                .padding({ left: 12 })

                // 右侧交通方式标签
                Text(item.transport)
                  .fontSize(12)
                  .fontColor($r('app.color.theme_primary'))
                  .backgroundColor($r('app.color.theme_primary_light'))
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .borderRadius(10)
              }
              .width('100%')
              .padding(14)
            }
            .width('100%')
            .backgroundColor($r('app.color.bg_card'))
            .borderRadius(12)
            .margin({ bottom: 12 })
          }, (item: RouteItem) => item.id.toString())
        }
        .width('100%')
        .padding({
          left: AppStyle.PAGE_PADDING,
          right: AppStyle.PAGE_PADDING,
          bottom: 24
        })
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }
}
