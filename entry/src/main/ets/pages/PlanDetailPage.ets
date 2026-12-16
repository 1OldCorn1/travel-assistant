import { promptAction, router } from '@kit.ArkUI';
import { AppStyle } from '../common/AppStyle';
import { PlanItem, DayPlan } from '../common/PlanDatabase';

@Entry
@Component
struct PlanDetailPage {
  @State plan: PlanItem | null = null;
  @State selectedDay: number = -1;        // -1 = 总览（显示全部天）；>=0 = 只看第 N 天
  @State collapsedDays: boolean[] = [];   // 每天卡片是否折叠，false=展开

  aboutToAppear(): void {
    // getParams() 无参数时会返回 undefined，params && 可同时挡住 null 和 undefined
    const params = router.getParams() as Record<string, PlanItem>;
    if (params && params['plan'] !== undefined) {
      // 按出发~返回日期补齐成完整天数（旧数据只有3天也会变7天）
      this.plan = this.rebuildPlan(params['plan']);
    }
    const flags: boolean[] = [];
    if (this.plan !== null) {
      for (let i = 0; i < this.plan!.days.length; i++) {
        flags.push(false);   // 默认全部展开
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

  // start~end 天数（含首尾）
  private dayCount(start: string, end: string): number {
    if (start === '' || end === '') {
      return 0;
    }
    const s: Date = this.parseDate(start);
    const e: Date = this.parseDate(end);
    const diff: number = Math.round((e.getTime() - s.getTime()) / 86400000);
    return diff < 0 ? 0 : diff + 1;
  }

  // 按日期范围重建 days：保留已有安排，缺失的填空（界面显示"添加"）
  private rebuildPlan(src: PlanItem): PlanItem {
    let start: string = src.startDate;
    let end: string = src.endDate;
    if (start === '') {
      const now: Date = new Date();
      start = this.addDays('', 0) === ''
        ? `${now.getFullYear()}-${(now.getMonth() + 1 < 10 ? '0' : '') + (now.getMonth() + 1)}-${now.getDate() < 10 ? '0' + now.getDate() : now.getDate()}`
        : start;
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

  // 2026-01-18 -> 01.18
  private shortDate(dateStr: string): string {
    const parts: string[] = dateStr.split('-');
    if (parts.length !== 3) {
      return dateStr;
    }
    return parts[1] + '.' + parts[2];
  }

  // 根据日期算周几
  private weekdayFromDate(dateStr: string): string {
    const parts: string[] = dateStr.split('-');
    if (parts.length !== 3) {
      return '';
    }
    const y: number = Number(parts[0]);
    const m: number = Number(parts[1]);
    const d: number = Number(parts[2]);
    const dt: Date = new Date(y, m - 1, d);
    const names: string[] = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];
    return names[dt.getDay()];
  }

  // 副标题：01.18至01.23 · 6天5晚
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

  // 把当天安排按分隔符拆成地点列表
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

  // 折叠/展开某天（替换数组元素，确保 UI 刷新）
  private toggleDay(idx: number): void {
    const next: boolean[] = this.collapsedDays.slice();
    next[idx] = !next[idx];
    this.collapsedDays = next;
  }

  // 回计划页编辑：编辑表单在计划页里，这里只负责返回
  private goEdit(): void {
    promptAction.showToast({ message: '请在计划列表点 ✎ 修改安排' });
    router.back();
  }

  // 单天安排卡片
  @Builder
  DayCard(day: DayPlan, idx: number) {
    Column() {
      // 卡头：日期 + 周几 + 添加备注 + 折叠箭头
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

      // 卡内容：空显示"添加"占位；有内容显示地点条目
      if (!this.collapsedDays[idx]) {
        Column() {
          if (day.content.trim() === '') {
            Row() {
              Text('＋')
                .fontSize(18)
                .fontColor($r('app.color.text_secondary'))
              Text('添加')
                .fontSize(13)
                .fontColor($r('app.color.text_secondary'))
                .margin({ left: AppStyle.SPACE_SM })
            }
            .width('100%')
            .padding({ top: 14, bottom: 10 })
            .onClick(() => { this.goEdit(); })
          } else {
            ForEach(this.splitSpots(day.content), (spot: string, sIdx: number) => {
              Row() {
                Text((sIdx + 1).toString())
                  .width(22)
                  .height(22)
                  .borderRadius(11)
                  .backgroundColor($r('app.color.theme_primary_light'))
                  .fontColor($r('app.color.theme_primary'))
                  .fontSize(11)
                  .textAlign(TextAlign.Center)
                Text(spot)
                  .fontSize(14)
                  .fontColor($r('app.color.text_primary'))
                  .margin({ left: AppStyle.SPACE_MD })
                  .layoutWeight(1)
              }
              .width('100%')
              .padding({ top: 7, bottom: 7 })
            }, (spot: string, sIdx: number) => sIdx.toString())

            Row() {
              Text('＋')
                .fontSize(16)
                .fontColor($r('app.color.text_secondary'))
              Text('添加')
                .fontSize(12)
                .fontColor($r('app.color.text_secondary'))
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
    .margin({ bottom: AppStyle.SPACE_MD })
    .transition(
      TransitionEffect.OPACITY
        .combine(TransitionEffect.translate({ y: 8 }))
        .animation({ duration: AppStyle.DURATION_NORMAL, curve: Curve.EaseOut })
    )
  }

  build() {
    Column() {
      // ===== 可滚动主体 =====
      Scroll() {
        Column() {
          if (this.plan !== null) {
            // ---------- 蓝白渐变头图 + 白色信息卡 ----------
            Column() {
              Row() {
                Text('←')
                  .fontSize(24)
                  .fontColor('#FFFFFF')
                  .padding(AppStyle.SPACE_SM)
                  .onClick(() => { router.back(); })
                Blank()
                Text('↗')
                  .fontSize(20)
                  .fontColor('#FFFFFF')
                  .padding(AppStyle.SPACE_SM)
                  .onClick(() => {
                    promptAction.showToast({ message: '分享功能即将上线' });
                  })
                Text('⚙')
                  .fontSize(20)
                  .fontColor('#FFFFFF')
                  .padding(AppStyle.SPACE_SM)
                  .onClick(() => {
                    promptAction.showToast({ message: '更多设置即将上线' });
                  })
              }
              .width('100%')
              .padding({ left: AppStyle.SPACE_MD, right: AppStyle.SPACE_MD, top: AppStyle.SPACE_MD })

              // 白色信息卡，盖住渐变底部
              Column() {
                Row() {
                  Column() {
                    Text(this.plan!.title)
                      .fontSize(20)
                      .fontWeight(FontWeight.Bold)
                      .fontColor($r('app.color.text_primary'))
                    Text(this.rangeText())
                      .fontSize(12)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: 6 })
                    if (this.plan!.destination !== '') {
                      Text('📍 ' + this.plan!.destination)
                        .fontSize(12)
                        .fontColor($r('app.color.text_secondary'))
                        .margin({ top: 4 })
                    }
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Column() {
                    Text('🙂')
                      .fontSize(26)
                  }
                  .width(44)
                  .height(44)
                  .borderRadius(22)
                  .backgroundColor('#FFE0B2')
                  .justifyContent(FlexAlign.Center)
                }
                .width('100%')
              }
              .width('100%')
              .padding(AppStyle.CARD_PADDING)
              .backgroundColor($r('app.color.bg_card'))
              .borderRadius(AppStyle.RADIUS_LG)
              .margin({ top: 44, left: AppStyle.PAGE_PADDING, right: AppStyle.PAGE_PADDING })
            }
            .width('100%')
            .padding({ bottom: AppStyle.PAGE_PADDING })
            .linearGradient({
              angle: 135,
              colors: [['#4C9DFF', 0], ['#0A59F7', 1]]
            })

            // ---------- 横向日期 Tab ----------
            Scroll() {
              Row({ space: AppStyle.SPACE_LG }) {
                Column() {
                  Text('总览')
                    .fontSize(13)
                    .fontColor(this.selectedDay === -1
                      ? $r('app.color.theme_primary') : $r('app.color.text_secondary'))
                  if (this.selectedDay === -1) {
                    Column()
                      .width(18)
                      .height(2)
                      .borderRadius(1)
                      .backgroundColor($r('app.color.theme_primary'))
                      .margin({ top: 4 })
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
                      Column()
                        .width(18)
                        .height(2)
                        .borderRadius(1)
                        .backgroundColor($r('app.color.theme_primary'))
                        .margin({ top: 4 })
                    }
                  }
                  .onClick(() => { this.selectedDay = idx; })
                }, (day: DayPlan, idx: number) => idx.toString())
              }
              .width('100%')
              .padding({
                left: AppStyle.PAGE_PADDING,
                right: AppStyle.PAGE_PADDING,
                top: AppStyle.SPACE_MD,
                bottom: AppStyle.SPACE_MD
              })
            }
            .scrollBar(BarState.Off)
            .width('100%')
            .backgroundColor($r('app.color.bg_card'))

            // ---------- 每日安排列表 ----------
            Column() {
              if (this.selectedDay === -1) {
                ForEach(this.plan!.days, (day: DayPlan, idx: number) => {
                  this.DayCard(day, idx)
                }, (day: DayPlan, idx: number) => idx.toString())
              } else if (this.selectedDay < this.plan!.days.length) {
                this.DayCard(this.plan!.days[this.selectedDay], this.selectedDay)
              }

              // 备注
              if (this.plan!.note !== '') {
                Column() {
                  Text('备注')
                    .fontSize(AppStyle.SUB_SIZE)
                    .fontWeight(FontWeight.Bold)
                    .fontColor($r('app.color.text_primary'))
                    .margin({ bottom: AppStyle.SPACE_SM })
                  Text(this.plan!.note)
                    .fontSize(AppStyle.BODY_SIZE)
                    .fontColor($r('app.color.text_secondary'))
                    .width('100%')
                }
                .width('100%')
                .padding(AppStyle.CARD_PADDING)
                .backgroundColor($r('app.color.bg_card'))
                .borderRadius(AppStyle.RADIUS_MD)
                .margin({ bottom: AppStyle.SPACE_MD })
              }
            }
            .width('100%')
            .padding({
              left: AppStyle.PAGE_PADDING,
              right: AppStyle.PAGE_PADDING,
              top: AppStyle.SPACE_MD
            })
          }
        }
        .width('100%')
      }
      .width('100%')
      .layoutWeight(1)

      // ===== 底部悬浮胶囊栏 =====
      Row({ space: AppStyle.SPACE_MD }) {
        Row({ space: 6 }) {
          Text('＋')
            .fontSize(16)
            .fontColor($r('app.color.theme_primary'))
          Text('添加')
            .fontSize(13)
            .fontColor($r('app.color.theme_primary'))
        }
        .padding({ left: 16, right: 16, top: 9, bottom: 9 })
        .backgroundColor($r('app.color.theme_primary_light'))
        .borderRadius(AppStyle.RADIUS_PILL)
        .onClick(() => { this.goEdit(); })

        Row({ space: 6 }) {
          Text('✎')
            .fontSize(15)
            .fontColor($r('app.color.theme_primary'))
          Text('编辑')
            .fontSize(13)
            .fontColor($r('app.color.theme_primary'))
        }
        .padding({ left: 16, right: 16, top: 9, bottom: 9 })
        .backgroundColor($r('app.color.theme_primary_light'))
        .borderRadius(AppStyle.RADIUS_PILL)
        .onClick(() => { this.goEdit(); })

        Blank()

        Row({ space: 6 }) {
          Text('✦')
            .fontSize(14)
            .fontColor('#FFFFFF')
          Text('问AI')
            .fontSize(13)
            .fontColor('#FFFFFF')
        }
        .padding({ left: 18, right: 18, top: 9, bottom: 9 })
        .backgroundColor('#1A1A1A')
        .borderRadius(AppStyle.RADIUS_PILL)
        .onClick(() => {
          promptAction.showToast({ message: 'AI 智能规划 · 即将上线' });
        })
      }
      .width('100%')
      .padding({
        left: AppStyle.PAGE_PADDING,
        right: AppStyle.PAGE_PADDING,
        top: AppStyle.SPACE_MD,
        bottom: AppStyle.SPACE_MD
      })
      .backgroundColor($r('app.color.bg_card'))
      .shadow({ radius: 8, color: '#22000000', offsetY: -2 })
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
