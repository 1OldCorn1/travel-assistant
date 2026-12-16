import { router } from '@kit.ArkUI';
import { CommonHeader } from '../common/CommonHeader';
import { AppStyle } from '../common/AppStyle';
import { PlanItem, DayPlan } from '../common/PlanDatabase';

@Entry
@Component
struct PlanDetailPage {
  @State plan: PlanItem | null = null;

  aboutToAppear(): void {
    // getParams() 无参数时会返回 undefined，params && 可同时挡住 null 和 undefined
    const params = router.getParams() as Record<string, PlanItem>;
    if (params && params['plan'] !== undefined) {
      this.plan = params['plan'];
    }
  }

  build() {
    Column() {
      CommonHeader({
        title: '计划详情',
        showBack: true,
        onBack: () => {
          router.back();
        }
      })

      if (this.plan !== null) {
        Scroll() {
          Column() {
            // 顶部渐变卡片
            Column() {
              Row() {
                Column() {
                  Text(this.plan!.title)
                    .fontSize(22)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#FFFFFF')
                  Text('📍 ' + this.plan!.destination)
                    .fontSize(14)
                    .fontColor('#E8F0FF')
                    .margin({ top: AppStyle.SPACE_SM })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Text('🗓️')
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

            // 行程日期
            Text('行程日期')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
              .margin({ top: AppStyle.SPACE_XXL, bottom: AppStyle.SPACE_MD })

            Column() {
              Row() {
                Column() {
                  Text(this.plan!.startDate !== '' ? this.plan!.startDate : '未设置')
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.theme_primary'))
                  Text('出发日期')
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: AppStyle.SPACE_XS })
                }
                .layoutWeight(1)

                Column() {
                  Text(this.plan!.endDate !== '' ? this.plan!.endDate : '未设置')
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.theme_primary'))
                  Text('返回日期')
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: AppStyle.SPACE_XS })
                }
                .layoutWeight(1)

                Column() {
                  Text(this.plan!.days.length.toString())
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.theme_primary'))
                  Text('天安排')
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: AppStyle.SPACE_XS })
                }
                .layoutWeight(1)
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

            // 每日安排时间轴
            Text('每日安排')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
              .margin({ top: AppStyle.SPACE_XXL, bottom: AppStyle.SPACE_MD })

            Column() {
              ForEach(this.plan!.days, (day: DayPlan, idx: number) => {
                Row() {
                  Column() {
                    Column()
                      .width(12)
                      .height(12)
                      .borderRadius(AppStyle.RADIUS_PILL)
                      .backgroundColor($r('app.color.theme_primary'))
                    Divider()
                      .vertical(true)
                      .height(40)
                      .width(2)
                      .color($r('app.color.divider'))
                  }
                  .width(18)
                  .alignItems(HorizontalAlign.Center)

                  Column() {
                    Text('第 ' + (idx + 1) + ' 天 · ' + day.date)
                      .fontSize(AppStyle.BODY_SIZE)
                      .fontWeight(FontWeight.Bold)
                      .fontColor($r('app.color.text_primary'))
                    Text(day.content !== '' ? day.content : '暂无安排')
                      .fontSize(12)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: AppStyle.SPACE_XS })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  .padding({ left: AppStyle.SPACE_MD })
                }
                .width('100%')
              }, (day: DayPlan, idx: number) => idx.toString())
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

            // 备注
            if (this.plan!.note !== '') {
              Text('备注')
                .fontSize(AppStyle.TITLE_SIZE)
                .fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary'))
                .width('100%')
                .margin({ top: AppStyle.SPACE_XXL, bottom: AppStyle.SPACE_MD })

              Column() {
                Text(this.plan!.note)
                  .fontSize(AppStyle.BODY_SIZE)
                  .fontColor($r('app.color.text_primary'))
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
