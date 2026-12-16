import { router } from '@kit.ArkUI';
import { CommonHeader } from '../common/CommonHeader';
import { AppStyle } from '../common/AppStyle';
import { RouteItem } from '../common/RouteDatabase';

@Entry
@Component
struct RouteDetailPage {
  @State route: RouteItem | null = null;

  aboutToAppear(): void {
    // getParams() 无参数时会返回 undefined，params && 可同时挡住 null 和 undefined
    const params = router.getParams() as Record<string, RouteItem>;
    if (params && params['route'] !== undefined) {
      this.route = params['route'];
    }
  }

  // 出发时间拆成日期部分（如 2026-12-16）
  private startDate(): string {
    if (this.route === null || this.route!.startTime.trim() === '') {
      return '未设置';
    }
    const parts: string[] = this.route!.startTime.trim().split(' ');
    return parts.length > 0 ? parts[0] : '未设置';
  }

  // 出发时间拆成时间部分（如 17:17）
  private startTimeText(): string {
    if (this.route === null || this.route!.startTime.trim() === '') {
      return '';
    }
    const parts: string[] = this.route!.startTime.trim().split(' ');
    return parts.length > 1 ? parts[1] : '';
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
                    .margin({ top: AppStyle.SPACE_SM })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Text('🗺️')
                  .fontSize(40)
              }
              .width('100%')
            }
            .width('100%')
            .padding(AppStyle.HERO_PADDING)
            .borderRadius(AppStyle.RADIUS_MD)
            .transition(
              TransitionEffect.OPACITY
                .combine(TransitionEffect.translate({ y: 10 }))
                .animation({ duration: AppStyle.DURATION_NORMAL, curve: Curve.EaseOut })
            )
            .linearGradient({
              angle: 135,
              colors: [['#0A59F7', 0], ['#4C9DFF', 1]]
            })

            // 行程时间
            Text('行程时间')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
              .margin({ top: AppStyle.SPACE_XXL, bottom: AppStyle.SPACE_MD })

            Column() {
              Row() {
                Column() {
                  Text(this.startDate())
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.theme_primary'))
                  Text(this.startTimeText())
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.theme_primary'))
                    .margin({ top: 2 })
                  Text('出发时间')
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: AppStyle.SPACE_XS })
                }
                .layoutWeight(1)

                Column() {
                  Text(this.route!.duration)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.theme_primary'))
                  Text('预计用时')
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: AppStyle.SPACE_XS })
                }
                .layoutWeight(1)

                Column() {
                  Text(this.route!.distance)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.theme_primary'))
                  Text('全程距离')
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: AppStyle.SPACE_XS })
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
              .margin({ top: AppStyle.SPACE_LG })
            }
            .width('100%')
            .padding(AppStyle.CARD_PADDING)
            .backgroundColor($r('app.color.bg_card'))
            .borderRadius(AppStyle.RADIUS_MD)
            .transition(
              TransitionEffect.OPACITY
                .combine(TransitionEffect.translate({ y: 10 }))
                .animation({ duration: AppStyle.DURATION_NORMAL, curve: Curve.EaseOut })
            )

            // 途径地点时间轴
            Text('途径地点')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
              .margin({ top: AppStyle.SPACE_XXL, bottom: AppStyle.SPACE_MD })

            Column() {
              // 起点
              Row() {
                Column() {
                  Column()
                    .width(14)
                    .height(14)
                    .borderRadius(AppStyle.RADIUS_PILL)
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
                    .margin({ top: AppStyle.SPACE_XS })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                .padding({ left: AppStyle.SPACE_MD })
              }
              .width('100%')

              // 途径点
              ForEach(this.waypoints(), (place: string, idx: number) => {
                Row() {
                  Column() {
                    Column()
                      .width(10)
                      .height(10)
                      .borderRadius(AppStyle.RADIUS_PILL)
                      .backgroundColor('#4C9DFF')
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
                      .fontWeight(FontWeight.Bold)
                      .fontColor($r('app.color.text_primary'))
                    Text('第 ' + (idx + 1) + ' 站')
                      .fontSize(12)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: AppStyle.SPACE_XS })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  .padding({ left: AppStyle.SPACE_MD })
                }
                .width('100%')
              }, (place: string) => place)

              // 终点
              Row() {
                Column() {
                  Column()
                    .width(14)
                    .height(14)
                    .borderRadius(AppStyle.RADIUS_PILL)
                    .backgroundColor('#4C9DFF')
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
                    .margin({ top: AppStyle.SPACE_XS })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                .padding({ left: AppStyle.SPACE_MD })
              }
              .width('100%')
            }
            .width('100%')
            .padding(AppStyle.CARD_PADDING)
            .backgroundColor($r('app.color.bg_card'))
            .borderRadius(AppStyle.RADIUS_MD)
            .transition(
              TransitionEffect.OPACITY
                .combine(TransitionEffect.translate({ y: 10 }))
                .animation({ duration: AppStyle.DURATION_NORMAL, curve: Curve.EaseOut })
            )
          }
          .width('100%')
          .padding({
            left: AppStyle.PAGE_PADDING,
            right: AppStyle.PAGE_PADDING,
            bottom: AppStyle.SPACE_XXL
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

  pageTransition() {
    PageTransitionEnter({ type: RouteType.Push, duration: AppStyle.DURATION_PAGE, curve: Curve.EaseOut })
      .slide(SlideEffect.Right)
      .opacity(0)
    PageTransitionExit({ type: RouteType.Push, duration: AppStyle.DURATION_PAGE, curve: Curve.EaseOut })
      .slide(SlideEffect.Left)
      .opacity(0)
    PageTransitionEnter({ type: RouteType.Pop, duration: AppStyle.DURATION_PAGE, curve: Curve.EaseOut })
      .slide(SlideEffect.Left)
      .opacity(0)
    PageTransitionExit({ type: RouteType.Pop, duration: AppStyle.DURATION_PAGE, curve: Curve.EaseOut })
      .slide(SlideEffect.Right)
      .opacity(0)
  }
}
