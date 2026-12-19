import { promptAction, router } from '@kit.ArkUI';
import { AppStyle } from '../common/AppStyle';
import { PlanItem, DayPlan } from '../common/PlanDatabase';
import { BudgetPage } from './components/BudgetPage';
import { PackingPage } from './components/PackingPage';

@Entry
@Component
struct PlanDetailPage {
  @State plan: PlanItem | null = null;
  @State selectedDay: number = -1;      // -1 = 总览
  @State collapsedDays: boolean[] = [];
  @State subTab: number = 0;            // 0=行程 1=账单 2=行李

  private swiperController: SwiperController = new SwiperController();

  aboutToAppear(): void {
    const params = router.getParams() as Record<string, PlanItem>;
    if (params !== null && params['plan'] !== undefined) {
      this.plan = this.rebuildPlan(params['plan']);
    }
    const flags: boolean[] = [];
    if (this.plan !== null) {
      for (let i = 0; i < this.plan!.days.length; i++) {
        flags.push(false);
      }
    }
    this.collapsedDays = flags;
  }

  // ---------- 日期工具 ----------
  private parseDate(dateStr: string): Date {
    const parts: string[] = dateStr.split('-');
    if (parts.length !== 3) {
      return new Date();
    }
    return new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
  }

  private addDays(base: string, n: number): string {
    if (base === '') {
      return base;
    }
    const d: Date = this.parseDate(base);
    d.setDate(d.getDate() + n);
    const y: number = d.getFullYear();
    const m: number = d.getMonth() + 1;
    const day: number = d.getDate();
    const mm: string = m < 10 ? '0' + m : m.toString();
    const dd: string = day < 10 ? '0' + day : day.toString();
    return `${y}-${mm}-${dd}`;
  }

  private dayCount(start: string, end: string): number {
    if (start === '' || end === '') {
      return 0;
    }
    const s: Date = this.parseDate(start);
    const e: Date = this.parseDate(end);
    const diff: number = Math.round((e.getTime() - s.getTime()) / 86400000);
    return diff < 0 ? 0 : diff + 1;
  }

  private rebuildPlan(src: PlanItem): PlanItem {
    let start: string = src.startDate;
    let end: string = src.endDate;
    if (start === '') {
      const now: Date = new Date();
      const mm: string = now.getMonth() + 1 < 10 ? '0' + (now.getMonth() + 1) : (now.getMonth() + 1).toString();
      const dd: string = now.getDate() < 10 ? '0' + now.getDate() : now.getDate().toString();
      start = `${now.getFullYear()}-${mm}-${dd}`;
    }
    if (end === '' || end < start) {
      end = start;
    }
    const total: number = this.dayCount(start, end);
    const count: number = total > 0 ? total : 1;
    const oldContent: Map<string, string> = new Map<string, string>();
    for (let i = 0; i < src.days.length; i++) {
      const d: DayPlan = src.days[i];
      if (d.date !== '' && d.content !== '') {
        oldContent.set(d.date, d.content);
      }
    }
    const nextDays: DayPlan[] = [];
    for (let i = 0; i < count; i++) {
      const dateStr: string = this.addDays(start, i);
      const content: string = oldContent.has(dateStr) ? oldContent.get(dateStr) as string : '';
      nextDays.push({ date: dateStr, content: content });
    }
    const rebuilt: PlanItem = {
      id: src.id,
      title: src.title,
      destination: src.destination,
      startDate: start,
      endDate: end,
      days: nextDays,
      note: src.note
    };
    return rebuilt;
  }

  private shortDate(dateStr: string): string {
    const parts: string[] = dateStr.split('-');
    if (parts.length !== 3) {
      return dateStr;
    }
    return parts[1] + '.' + parts[2];
  }

  private weekdayFromDate(dateStr: string): string {
    const parts: string[] = dateStr.split('-');
    if (parts.length !== 3) {
      return '';
    }
    const dt: Date = new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
    const names: string[] = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];
    return names[dt.getDay()];
  }

  private rangeText(): string {
    if (this.plan === null) {
      return '';
    }
    const days: number = this.plan!.days.length;
    const nights: number = days > 0 ? days - 1 : 0;
    return this.shortDate(this.plan!.startDate) + '至' +
    this.shortDate(this.plan!.endDate) + ' · ' +
    days.toString() + '天' + nights.toString() + '晚';
  }

  private splitSpots(content: string): string[] {
    const trimmed: string = content.trim();
    if (trimmed === '') {
      return [];
    }
    const separators: string[] = [',', '，', '、', ';', '；', '/'];
    let parts: string[] = [trimmed];
    for (let s = 0; s < separators.length; s++) {
      const next: string[] = [];
      for (let i = 0; i < parts.length; i++) {
        const sub: string[] = parts[i].split(separators[s]);
        for (let j = 0; j < sub.length; j++) {
          next.push(sub[j]);
        }
      }
      parts = next;
    }
    const result: string[] = [];
    for (let i = 0; i < parts.length; i++) {
      if (parts[i].trim() !== '') {
        result.push(parts[i].trim());
      }
    }
    return result;
  }

  private toggleDay(idx: number): void {
    const next: boolean[] = this.collapsedDays.slice();
    next[idx] = !next[idx];
    this.collapsedDays = next;
  }

  private goEdit(): void {
    promptAction.showToast({ message: '请在计划列表点 ✎ 修改安排' });
    router.back();
  }

  // ---------- 每日安排卡片 ----------
  @Builder
  DayCard(day: DayPlan, idx: number) {
    Column() {
      Row() {
        Column() {
          Text(this.shortDate(day.date) + ' ' + this.weekdayFromDate(day.date))
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
          Text('添加备注')
            .fontSize(11)
            .fontColor($r('app.color.text_secondary'))
            .margin({ top: 2 })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(this.collapsedDays[idx] ? '⌄' : '⌃')
          .fontSize(18)
          .fontColor($r('app.color.text_secondary'))
          .padding(4)
      }
      .width('100%')
      .onClick(() => { this.toggleDay(idx); })

      if (!this.collapsedDays[idx]) {
        Column() {
          if (day.content.trim() === '') {
            Row() {
              Text('＋').fontSize(18).fontColor($r('app.color.text_secondary'))
              Text('添加').fontSize(13).fontColor($r('app.color.text_secondary'))
                .margin({ left: AppStyle.SPACE_SM })
            }
            .width('100%')
            .padding({ top: 14, bottom: 10 })
            .onClick(() => { this.goEdit(); })
          } else {
            ForEach(this.splitSpots(day.content), (spot: string, sIdx: number) => {
              Row() {
                Text((sIdx + 1).toString())
                  .width(22).height(22).borderRadius(11)
                  .backgroundColor($r('app.color.theme_primary_light'))
                  .fontColor($r('app.color.theme_primary'))
                  .fontSize(11).textAlign(TextAlign.Center)
                Text(spot)
                  .fontSize(14).fontColor($r('app.color.text_primary'))
                  .margin({ left: AppStyle.SPACE_MD }).layoutWeight(1)
              }
              .width('100%')
              .padding({ top: 7, bottom: 7 })
            }, (spot: string, sIdx: number) => sIdx.toString())
            Row() {
              Text('＋').fontSize(16).fontColor($r('app.color.text_secondary'))
              Text('添加').fontSize(12).fontColor($r('app.color.text_secondary'))
                .margin({ left: AppStyle.SPACE_SM })
            }
            .width('100%')
            .padding({ top: 10, bottom: 2 })
            .onClick(() => { this.goEdit(); })
          }
        }
        .width('100%')
        .margin({ top: AppStyle.SPACE_MD })
      }
    }
    .width('100%')
    .padding(AppStyle.CARD_PADDING)
    .backgroundColor($r('app.color.bg_card'))
    .borderRadius(AppStyle.RADIUS_MD)
    .shadow({ radius: 12, color: '#12000000', offsetY: 3 })
    .margin({ bottom: AppStyle.SPACE_MD })
    .transition(
      TransitionEffect.OPACITY
        .combine(TransitionEffect.translate({ y: 12 }))
        .animation({ duration: 300, curve: Curve.EaseOut })
    )
  }

  // ---------- 顶部子 Tab ----------
  @Builder
  SubTabBar() {
    Row({ space: 32 }) {
      Column() {
        Text('行程')
          .fontSize(14)
          .fontWeight(this.subTab === 0 ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.subTab === 0 ? $r('app.color.theme_primary') : $r('app.color.text_secondary'))
          .animation({ duration: 200 })
        if (this.subTab === 0) {
          Column().width(20).height(3).borderRadius(2)
            .backgroundColor($r('app.color.theme_primary'))
            .margin({ top: 5 })
            .transition(TransitionEffect.OPACITY.animation({ duration: 200 }))
        }
      }
      .onClick(() => { this.subTab = 0; this.swiperController.changeIndex(0); })

      Column() {
        Text('旅行账单')
          .fontSize(14)
          .fontWeight(this.subTab === 1 ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.subTab === 1 ? $r('app.color.theme_primary') : $r('app.color.text_secondary'))
          .animation({ duration: 200 })
        if (this.subTab === 1) {
          Column().width(20).height(3).borderRadius(2)
            .backgroundColor($r('app.color.theme_primary'))
            .margin({ top: 5 })
            .transition(TransitionEffect.OPACITY.animation({ duration: 200 }))
        }
      }
      .onClick(() => { this.subTab = 1; this.swiperController.changeIndex(1); })

      Column() {
        Text('行李清单')
          .fontSize(14)
          .fontWeight(this.subTab === 2 ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.subTab === 2 ? $r('app.color.theme_primary') : $r('app.color.text_secondary'))
          .animation({ duration: 200 })
        if (this.subTab === 2) {
          Column().width(20).height(3).borderRadius(2)
            .backgroundColor($r('app.color.theme_primary'))
            .margin({ top: 5 })
            .transition(TransitionEffect.OPACITY.animation({ duration: 200 }))
        }
      }
      .onClick(() => { this.subTab = 2; this.swiperController.changeIndex(2); })
    }
    .width('100%')
    .padding({ left: 22, top: 14, bottom: 14 })
    .backgroundColor($r('app.color.bg_card'))
    .shadow({ radius: 8, color: '#08000000', offsetY: 2 })
  }

  // ---------- 行程内容 ----------
  @Builder
  TripContent() {
    Column() {
      Scroll() {
        Row({ space: 20 }) {
          Column() {
            Text('总览').fontSize(13)
              .fontColor(this.selectedDay === -1
                ? $r('app.color.theme_primary') : $r('app.color.text_secondary'))
            if (this.selectedDay === -1) {
              Column().width(18).height(2).borderRadius(1)
                .backgroundColor($r('app.color.theme_primary')).margin({ top: 4 })
            }
          }
          .onClick(() => { this.selectedDay = -1; })
          ForEach(this.plan!.days, (day: DayPlan, idx: number) => {
            Column() {
              Text(this.shortDate(day.date) + ' ' + this.weekdayFromDate(day.date))
                .fontSize(13)
                .fontColor(this.selectedDay === idx
                  ? $r('app.color.theme_primary') : $r('app.color.text_secondary'))
              if (this.selectedDay === idx) {
                Column().width(18).height(2).borderRadius(1)
                  .backgroundColor($r('app.color.theme_primary')).margin({ top: 4 })
              }
            }
            .onClick(() => { this.selectedDay = idx; })
          }, (day: DayPlan, idx: number) => idx.toString())
        }
        .padding({ left: 18, right: 18, top: 4, bottom: 4 })
      }
      .scrollBar(BarState.Off)
      .width('100%')

      Scroll() {
        Column() {
          if (this.selectedDay === -1) {
            ForEach(this.plan!.days, (day: DayPlan, idx: number) => {
              this.DayCard(day, idx)
            }, (day: DayPlan, idx: number) => idx.toString())
          } else if (this.selectedDay < this.plan!.days.length) {
            ForEach([this.selectedDay], (idx: number) => {
              this.DayCard(this.plan!.days[idx], idx)
            }, (idx: number) => 'single_' + idx.toString())
          }
          if (this.plan!.note !== '') {
            Column() {
              Text('备注').fontSize(AppStyle.SUB_SIZE).fontWeight(FontWeight.Bold)
                .fontColor($r('app.color.text_primary')).margin({ bottom: AppStyle.SPACE_SM })
              Text(this.plan!.note).fontSize(AppStyle.BODY_SIZE)
                .fontColor($r('app.color.text_secondary')).width('100%')
            }
            .width('100%')
            .padding(AppStyle.CARD_PADDING)
            .backgroundColor($r('app.color.bg_card'))
            .borderRadius(AppStyle.RADIUS_MD)
            .margin({ bottom: AppStyle.SPACE_MD })
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 24 })
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
  }

  build() {
    Column() {
      if (this.plan !== null) {
        // ===== 固定头图 =====
        Stack({ alignContent: Alignment.Top }) {
          Column()
            .width('100%')
            .height(210)
            .linearGradient({
              angle: 135,
              colors: [['#5AA9FF', 0], ['#2E7CF6', 0.5], ['#0A59F7', 1]]
            })

          Circle()
            .width(150).height(150)
            .fill('#22FFFFFF')
            .offset({ x: 250, y: -50 })

          Column() {
            Row() {
              Row() {
                Text('←').fontSize(22).fontColor('#FFFFFF')
              }
              .width(36).height(36).borderRadius(18)
              .backgroundColor('#33FFFFFF')
              .justifyContent(FlexAlign.Center)
              .onClick(() => { router.back(); })
              Blank()
              Row() {
                Text('↗').fontSize(18).fontColor('#FFFFFF')
              }
              .width(36).height(36).borderRadius(18)
              .backgroundColor('#33FFFFFF')
              .justifyContent(FlexAlign.Center)
              .onClick(() => { promptAction.showToast({ message: '分享功能即将上线' }); })
              Row() {
                Text('⚙').fontSize(18).fontColor('#FFFFFF')
              }
              .width(36).height(36).borderRadius(18)
              .backgroundColor('#33FFFFFF')
              .justifyContent(FlexAlign.Center)
              .margin({ left: 10 })
              .onClick(() => { promptAction.showToast({ message: '更多设置即将上线' }); })
            }
            .width('100%')
            .padding({ left: 18, right: 18, top: 14 })

            Column() {
              Row() {
                Column() {
                  Text(this.plan!.title)
                    .fontSize(21)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.text_primary'))
                  Text(this.rangeText())
                    .fontSize(12)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ top: 7 })
                  if (this.plan!.destination !== '') {
                    Text('📍 ' + this.plan!.destination)
                      .fontSize(12)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: 5 })
                  }
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)

                Column() {
                  Text('🙂').fontSize(26)
                }
                .width(46).height(46).borderRadius(23)
                .linearGradient({ angle: 135, colors: [['#FFCC80', 0], ['#FF9800', 1]] })
                .justifyContent(FlexAlign.Center)
              }
              .width('100%')
            }
            .width('100%')
            .padding(18)
            .backgroundColor($r('app.color.bg_card'))
            .borderRadius(20)
            .shadow({ radius: 20, color: '#1A102A40', offsetY: 8 })
            .margin({ top: 26, left: 16, right: 16 })
            .transition(
              TransitionEffect.OPACITY
                .combine(TransitionEffect.translate({ y: 16 }))
                .animation({ duration: 400, curve: Curve.EaseOut })
            )
          }
          .width('100%')
        }
        .width('100%')
        .height(210)

        this.SubTabBar()

        // ===== 三个 Tab：行程 / 原预算页 / 原行李页 =====
        Swiper(this.swiperController) {
          // Tab 1：行程
          Column() {
            this.TripContent()
          }
          .width('100%')
          .height('100%')

          // Tab 2：直接内嵌你原来那个完整的预算页
          Column() {
            BudgetPage({ planId: this.plan!.id, showHeader: false })
          }
          .width('100%')
          .height('100%')
          .padding({ top: 2 })

          // Tab 3：直接内嵌你原来那个完整的行李页
          Column() {
            PackingPage({ planId: this.plan!.id, showHeader: false })
          }
          .width('100%')
          .height('100%')
          .padding({ top: 2 })
        }
        .index(this.subTab)
        .onChange((idx: number) => { this.subTab = idx; })
        .loop(false)
        .indicator(false)
        .duration(280)
        .curve(Curve.EaseOut)
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }

  pageTransition() {
    PageTransitionEnter({ type: RouteType.Push, duration: 320, curve: Curve.EaseOut })
      .slide(SlideEffect.Right).opacity(0)
    PageTransitionExit({ type: RouteType.Push, duration: 320, curve: Curve.EaseOut })
      .slide(SlideEffect.Left).opacity(0)
    PageTransitionEnter({ type: RouteType.Pop, duration: 320, curve: Curve.EaseOut })
      .slide(SlideEffect.Left).opacity(0)
    PageTransitionExit({ type: RouteType.Pop, duration: 320, curve: Curve.EaseOut })
      .slide(SlideEffect.Right).opacity(0)
  }
}
