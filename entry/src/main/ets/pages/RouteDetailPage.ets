import { router } from '@kit.ArkUI';
import { CommonHeader } from '../common/CommonHeader';
import { AppStyle } from '../common/AppStyle';
import { RouteItem } from '../common/RouteDatabase';

@Entry
@Component
struct RouteDetailPage {
  @State route: RouteItem | null = null;

  aboutToAppear(): void {
    const params = router.getParams() as Record<string, RouteItem>;
    if (params !== null && params['route'] !== undefined) {
      this.route = params['route'];
    }
  }

  // 途径地点字符串拆成数组
  private waypoints(): string[] {
    if (this.route === null || this.route!.waypoints.trim() === '') {
      return [];
    }
    const result: string[] = [];
    const arr: string[] = this.route!.waypoints.split(',');
    for (const w of arr) {
      const t: string = w.trim();
      if (t.length > 0) {
        result.push(t);
      }
    }
    return result;
  }

  build() {
    Column() {
      CommonHeader({
        title: '路线详情',
        showBack: true,
        onBack: () => {
          router.back();
        }
      })

      if (this.route !== null) {
        Scroll() {
          Column() {
            // 顶部路线卡片
            Column() {
              Row() {
                Column() {
                  Text(this.route!.title)
                    .fontSize(22)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#FFFFFF')
                  Text(this.route!.from + ' → ' + this.route!.to)
                    .fontSize(14)
                    .fontColor('#E8F0FF')
                    .margin({ top: 6 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Text('🗺️')
                  .fontSize(40)
              }
              .width('100%')
            }
            .width('100%')
            .padding(18)
            .borderRadius(12)
            .linearGradient({
              angle: 135,
              colors: [['#0A59F7', 0], ['#00B4D8', 1]]
            })

            // 行程时间
            Text('行程时间')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
              .margin({ top: 24, bottom: 12 })

            Column() {
              Row() {
                Column() {
                  Text(this.route!.startTime !== '' ? this.route!.startTime : '未设置')
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.theme_primary'))
                  Text('出发时间')
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: 4 })
                }
                .layoutWeight(1)

                Column() {
                  Text(this.route!.duration)
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.theme_primary'))
                  Text('预计用时')
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: 4 })
                }
                .layoutWeight(1)

                Column() {
                  Text(this.route!.distance)
                    .fontSize(18)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.theme_primary'))
                  Text('全程距离')
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: 4 })
                }
                .layoutWeight(1)
              }
              .width('100%')

              Row() {
                Text('交通方式：' + this.route!.transport)
                  .fontSize(AppStyle.BODY_SIZE)
                  .fontColor($r('app.color.text_primary'))
              }
              .width('100%')
              .margin({ top: 16 })
            }
            .width('100%')
            .padding(16)
            .backgroundColor($r('app.color.bg_card'))
            .borderRadius(12)

            // 途径地点时间轴
            Text('途径地点')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
              .margin({ top: 24, bottom: 12 })

            Column() {
              // 起点
              Row() {
                Column() {
                  Column()
                    .width(14)
                    .height(14)
                    .borderRadius(7)
                    .backgroundColor($r('app.color.theme_primary'))
                  Divider()
                    .vertical(true)
                    .height(36)
                    .width(2)
                    .color($r('app.color.divider'))
                }
                .width(18)
                .alignItems(HorizontalAlign.Center)

                Column() {
                  Text('起点 · ' + this.route!.from)
                    .fontSize(AppStyle.BODY_SIZE)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.text_primary'))
                  Text('出发 ' + (this.route!.startTime !== '' ? this.route!.startTime : '未设置'))
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                .padding({ left: 12 })
              }
              .width('100%')

              // 途径点
              ForEach(this.waypoints(), (place: string, idx: number) => {
                Row() {
                  Column() {
                    Column()
                      .width(10)
                      .height(10)
                      .borderRadius(5)
                      .backgroundColor('#FF8F00')
                    Divider()
                      .vertical(true)
                      .height(36)
                      .width(2)
                      .color($r('app.color.divider'))
                  }
                  .width(18)
                  .alignItems(HorizontalAlign.Center)

                  Column() {
                    Text('途径 · ' + place)
                      .fontSize(AppStyle.BODY_SIZE)
                      .fontColor($r('app.color.text_primary'))
                    Text('第 ' + (idx + 1) + ' 站')
                      .fontSize(12)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: 2 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  .padding({ left: 12 })
                }
                .width('100%')
              }, (place: string) => place)

              // 终点
              Row() {
                Column() {
                  Column()
                    .width(14)
                    .height(14)
                    .borderRadius(7)
                    .backgroundColor('#00B4D8')
                }
                .width(18)
                .alignItems(HorizontalAlign.Center)

                Column() {
                  Text('终点 · ' + this.route!.to)
                    .fontSize(AppStyle.BODY_SIZE)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.text_primary'))
                  Text('预计用时 ' + this.route!.duration)
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: 2 })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                .padding({ left: 12 })
              }
              .width('100%')
            }
            .width('100%')
            .padding(16)
            .backgroundColor($r('app.color.bg_card'))
            .borderRadius(12)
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
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }
}
