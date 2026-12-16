import { CommonHeader } from '../../common/CommonHeader';
import { AppStyle } from '../../common/AppStyle';
import { PlanDatabase, PlanItem, DayPlan, PlanInput } from '../../common/PlanDatabase';
import { common } from '@kit.AbilityKit';
import { promptAction, router } from '@kit.ArkUI';

@Component
export struct PlanPage {
  @State plans: PlanItem[] = [];
  @State isLoading: boolean = true;
  @State showForm: boolean = false;
  @State editingId: number = -1;        // -1 表示新增，否则表示正在编辑的 id
  @State pendingDeleteId: number = -1;  // 待删除的计划 id，-1 表示没有
  @State listVersion: number = 0;       // 列表刷新版本号，强制 ForEach 重建

  @State inputTitle: string = '';
  @State inputDestination: string = '';
  @State inputStartDate: string = '';
  @State inputEndDate: string = '';
  @State inputDays: DayPlan[] = [];
  @State inputNote: string = '';

  private db: PlanDatabase = PlanDatabase.getInstance();

  async aboutToAppear(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await this.db.init(context);
    await this.refresh();
    this.isLoading = false;
  }

  async refresh(): Promise<void> {
    this.plans = await this.db.queryAll();
    this.listVersion += 1;
  }

  private formatDate(d: Date): string {
    const y: number = d.getFullYear();
    const m: number = d.getMonth() + 1;
    const day: number = d.getDate();
    const mm: string = m < 10 ? '0' + m : m.toString();
    const dd: string = day < 10 ? '0' + day : day.toString();
    return `${y}-${mm}-${dd}`;
  }

  private formatToday(): string {
    return this.formatDate(new Date());
  }

  // 日期字符串 -> Date（本地时区，避免 toISOString 的 UTC 偏差）
  private parseDate(dateStr: string): Date {
    const parts: string[] = dateStr.split('-');
    if (parts.length !== 3) {
      return new Date();
    }
    return new Date(Number(parts[0]), Number(parts[1]) - 1, Number(parts[2]));
  }

  // 给日期字符串加 N 天，返回 yyyy-MM-dd
  private addDays(base: string, n: number): string {
    if (base === '') {
      return base;
    }
    const d: Date = this.parseDate(base);
    d.setDate(d.getDate() + n);
    return this.formatDate(d);
  }

  // start ~ end 相差天数（含首尾）：12-09 到 12-15 = 7
  private dayCount(start: string, end: string): number {
    if (start === '' || end === '') {
      return 0;
    }
    const s: Date = this.parseDate(start);
    const e: Date = this.parseDate(end);
    const diff: number = Math.round((e.getTime() - s.getTime()) / 86400000);
    if (diff < 0) {
      return 0;   // 返回日期早于出发日期，视为 0 天，后面会兜底成 1 天
    }
    return diff + 1;
  }

  // 【核心】按出发/返回日期自动生成连续的所有天
  // 同一天已有内容会保留，缺失的填空字符串（详情页显示"添加"）
  private syncDaysToDateRange(): void {
    let start: string = this.inputStartDate;
    let end: string = this.inputEndDate;

    // 没选日期时兜底为今天
    if (start === '') {
      start = this.formatToday();
      this.inputStartDate = start;
    }
    if (end === '' || end < start) {
      end = start;
      this.inputEndDate = end;
    }

    const total: number = this.dayCount(start, end);
    const count: number = total > 0 ? total : 1;

    // 先按日期把旧内容存起来（key = yyyy-MM-dd）
    const oldContent: Map<string, string> = new Map<string, string>();
    for (let i = 0; i < this.inputDays.length; i++) {
      const old: DayPlan = this.inputDays[i];
      if (old.date !== '' && old.content !== '') {
        oldContent.set(old.date, old.content);
      }
    }

    // 重新生成连续天数
    const next: DayPlan[] = [];
    for (let i = 0; i < count; i++) {
      const dateStr: string = this.addDays(start, i);
      const content: string = oldContent.has(dateStr) ? oldContent.get(dateStr) as string : '';
      next.push({ date: dateStr, content: content });
    }
    this.inputDays = next;
  }

  // 出行日期选择器
  private pickDate(isStart: boolean): void {
    const now: Date = new Date();
    DatePickerDialog.show({
      start: new Date(now.getFullYear(), 0, 1),
      end: new Date(now.getFullYear() + 2, 11, 31),
      selected: now,
      onAccept: (dateResult: DatePickerResult) => {
        const y: number = dateResult.year;
        const rawMonth: number = dateResult.month === undefined ? 0 : dateResult.month;
        const m: number = rawMonth + 1;   // month 是 0~11，需 +1
        const d: number = dateResult.day;
        const mm: string = m < 10 ? '0' + m : m.toString();
        const dd: string = d < 10 ? '0' + d : d.toString();
        const dateStr: string = `${y}-${mm}-${dd}`;
        if (isStart) {
          this.inputStartDate = dateStr;
          // 出发日期晚于返回日期时，返回日期跟着顺延到同一天
          if (this.inputEndDate === '' || this.inputEndDate < dateStr) {
            this.inputEndDate = dateStr;
          }
        } else {
          this.inputEndDate = dateStr;
        }
        // 选完日期就按日期范围铺满所有天
        this.syncDaysToDateRange();
      }
    });
  }

  // 统计当天安排里的地点数：按常见分隔符切分，去掉空项
  private spotCount(content: string): number {
    const trimmed: string = content.trim();
    if (trimmed === '') {
      return 0;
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
    let count: number = 0;
    for (let i = 0; i < parts.length; i++) {
      if (parts[i].trim() !== '') {
        count++;
      }
    }
    return count;
  }

  // 加一天 = 返回日期 +1 天，然后重新铺满
  private addDay(): void {
    if (this.inputEndDate === '') {
      this.inputEndDate = this.formatToday();
    }
    this.inputEndDate = this.addDays(this.inputEndDate, 1);
    this.syncDaysToDateRange();
  }

  // 删一天 = 返回日期 -1 天，然后重新铺满（至少留 1 天）
  private removeDay(index: number): void {
    const total: number = this.dayCount(this.inputStartDate, this.inputEndDate);
    if (total <= 1) {
      promptAction.showToast({ message: '至少保留一天安排' });
      return;
    }
    this.inputEndDate = this.addDays(this.inputEndDate, -1);
    this.syncDaysToDateRange();
    promptAction.showToast({ message: '已删除一天，安排已重新生成' });
  }

  // 改某天日期：把该天当作新的起点，后续按新日期顺延
  private updateDayDate(index: number, value: string): void {
    if (value === '' || value.length !== 10) {
      return;
    }
    const newDays: DayPlan[] = this.inputDays.slice();
    newDays[index] = { date: value, content: newDays[index].content };
    for (let i = index + 1; i < newDays.length; i++) {
      newDays[i] = {
        date: this.addDays(value, i - index),
        content: newDays[i].content
      };
    }
    this.inputDays = newDays;
    // 同步出发/返回日期，与天数保持一致
    this.inputStartDate = newDays[0].date;
    this.inputEndDate = newDays[newDays.length - 1].date;
  }

  private updateDayContent(index: number, value: string): void {
    const newDays: DayPlan[] = this.inputDays.slice();
    newDays[index] = { date: newDays[index].date, content: value };
    this.inputDays = newDays;
  }

  // 打开新增表单：默认今天~今天（1 天）
  private openAdd(): void {
    this.editingId = -1;
    this.inputTitle = '';
    this.inputDestination = '';
    this.inputStartDate = this.formatToday();
    this.inputEndDate = this.formatToday();
    this.inputDays = [];
    this.inputNote = '';
    this.syncDaysToDateRange();
    this.showForm = true;
  }

  // 打开编辑表单：把已有计划填回去，并按日期范围补齐天数
  private openEdit(item: PlanItem): void {
    this.editingId = item.id;
    this.inputTitle = item.title;
    this.inputDestination = item.destination;
    this.inputStartDate = item.startDate;
    this.inputEndDate = item.endDate;
    // 深拷贝 days，避免编辑时污染列表里的原对象
    const daysCopy: DayPlan[] = [];
    for (const d of item.days) {
      daysCopy.push({ date: d.date, content: d.content });
    }
    this.inputDays = daysCopy;
    // 旧数据按日期范围补齐：12-09~12-15 会自动变成 7 天
    this.syncDaysToDateRange();
    this.inputNote = item.note;
    this.showForm = true;
  }

  async save(): Promise<void> {
    if (this.inputTitle.trim() === '' || this.inputDestination.trim() === '') {
      promptAction.showToast({ message: '请填写计划名称和目的地' });
      return;
    }

    // 保存前兜底重排：保证 days 天数 = 出发~返回日期跨度，修复旧数据
    this.syncDaysToDateRange();

    const input: PlanInput = {
      title: this.inputTitle.trim(),
      destination: this.inputDestination.trim(),
      startDate: this.inputStartDate,
      endDate: this.inputEndDate,
      daysJson: JSON.stringify(this.inputDays),
      note: this.inputNote.trim()
    };

    let ok: number = -1;
    if (this.editingId === -1) {
      ok = await this.db.addPlan(input);
      console.info(`[PlanPage] addPlan rowId=${ok}`);
    } else {
      ok = await this.db.updatePlan(this.editingId, input);
      console.info(`[PlanPage] updatePlan id=${this.editingId} rows=${ok}`);
    }

    if (ok > 0) {
      let crowded: number = 0;
      for (let i = 0; i < this.inputDays.length; i++) {
        if (this.spotCount(this.inputDays[i].content) > 4) {
          crowded++;
        }
      }
      const baseMsg: string = this.editingId === -1 ? '计划创建成功' : '计划修改成功';
      const msg: string = crowded > 0
        ? baseMsg + '（' + crowded + ' 天安排偏多）'
        : baseMsg;
      promptAction.showToast({ message: msg });
      this.showForm = false;
      await this.refresh();
    } else {
      promptAction.showToast({ message: '保存失败，请重试' });
    }
  }

  // 点 ✕ 先弹出确认框，不直接删
  private askDelete(id: number): void {
    this.pendingDeleteId = id;
  }

  // 真正执行删除
  async doDelete(id: number): Promise<void> {
    const result: number = await this.db.deletePlan(id);
    if (result > 0) {
      promptAction.showToast({ message: '计划已删除' });
      await this.refresh();
    }
    this.pendingDeleteId = -1;
  }

  build() {
    Stack() {
      // ===== 主页面 =====
      Column() {
        CommonHeader({ title: '旅行计划' })

        Row() {
          Button('＋ 新增计划')
            .fontSize(15)
            .backgroundColor($r('app.color.theme_primary'))
            .padding({ left: AppStyle.SPACE_LG, right: AppStyle.SPACE_LG, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
            .onClick(() => {
              this.openAdd();
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .padding({
          right: AppStyle.PAGE_PADDING,
          top: AppStyle.SPACE_MD,
          bottom: AppStyle.SPACE_SM
        })

        Scroll() {
          Column() {
            if (this.isLoading) {
              Column() {
                Text('加载中...')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
              }
              .width('100%')
              .padding({ top: 100 })
              .justifyContent(FlexAlign.Center)
            } else if (this.plans.length === 0) {
              Column() {
                Text('🗓️')
                  .fontSize(48)
                Text('暂无计划，点击上方「新增计划」开始安排')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: AppStyle.SPACE_MD })
              }
              .width('100%')
              .padding({ top: 100 })
              .justifyContent(FlexAlign.Center)
            } else {
              ForEach(this.plans, (item: PlanItem) => {
                Row() {
                  Column() {
                    Text('🗓️')
                      .fontSize(24)
                  }
                  .width(46)
                  .height(46)
                  .borderRadius(AppStyle.RADIUS_PILL)
                  .backgroundColor($r('app.color.theme_primary_light'))
                  .justifyContent(FlexAlign.Center)

                  // 内容区：点这里跳详情
                  Column() {
                    Text(item.title)
                      .fontSize(AppStyle.BODY_SIZE)
                      .fontWeight(FontWeight.Bold)
                      .fontColor($r('app.color.text_primary'))
                    Text('📍 ' + item.destination)
                      .fontSize(AppStyle.SUB_SIZE)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: AppStyle.SPACE_XS })
                    Text(item.startDate + ' ~ ' + item.endDate)
                      .fontSize(12)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: AppStyle.SPACE_XS })
                    Text('共 ' + item.days.length + ' 天安排')
                      .fontSize(12)
                      .fontColor($r('app.color.theme_primary'))
                      .margin({ top: AppStyle.SPACE_XS })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  .padding({ left: AppStyle.SPACE_MD })
                  .onClick(() => {
                    router.pushUrl({
                      url: 'pages/PlanDetailPage',
                      params: { plan: item }
                    });
                  })

                  // 右侧操作列：编辑 + 删除
                  Column() {
                    Text('✎')
                      .fontSize(18)
                      .fontColor($r('app.color.theme_primary'))
                      .padding(AppStyle.SPACE_SM)
                      .onClick(() => {
                        this.openEdit(item);
                      })
                    Text('✕')
                      .fontSize(18)
                      .fontColor($r('app.color.text_secondary'))
                      .padding(AppStyle.SPACE_SM)
                      .onClick(() => {
                        this.askDelete(item.id);
                      })
                  }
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
                .margin({ bottom: AppStyle.SPACE_MD })
              }, (item: PlanItem) => item.id.toString() + '_' + this.listVersion.toString())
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
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.bg_page'))

      // ===== 新增/编辑共用弹窗 =====
      if (this.showForm) {
        Column() {
          Column() {
            Scroll() {
              Column() {
                Text(this.editingId === -1 ? '新增计划' : '修改计划')
                  .fontSize(AppStyle.TITLE_SIZE)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.text_primary'))
                  .margin({ bottom: AppStyle.SPACE_LG })

                TextInput({ placeholder: '计划名称', text: this.inputTitle })
                  .onChange((v: string) => { this.inputTitle = v; })
                TextInput({ placeholder: '目的地', text: this.inputDestination })
                  .onChange((v: string) => { this.inputDestination = v; })
                  .margin({ top: AppStyle.SPACE_MD })

                Row() {
                  Text('出发日期')
                    .fontSize(AppStyle.SUB_SIZE)
                    .fontColor($r('app.color.text_secondary'))
                  Blank()
                  Text(this.inputStartDate !== '' ? this.inputStartDate : '点击选择')
                    .fontSize(AppStyle.BODY_SIZE)
                    .fontColor($r('app.color.theme_primary'))
                  Text('▾')
                    .fontSize(14)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ left: AppStyle.SPACE_SM })
                }
                .width('100%')
                .padding(AppStyle.SPACE_MD)
                .margin({ top: AppStyle.SPACE_MD })
                .backgroundColor($r('app.color.bg_page'))
                .borderRadius(AppStyle.RADIUS_SM)
                .onClick(() => { this.pickDate(true); })

                Row() {
                  Text('返回日期')
                    .fontSize(AppStyle.SUB_SIZE)
                    .fontColor($r('app.color.text_secondary'))
                  Blank()
                  Text(this.inputEndDate !== '' ? this.inputEndDate : '点击选择')
                    .fontSize(AppStyle.BODY_SIZE)
                    .fontColor($r('app.color.theme_primary'))
                  Text('▾')
                    .fontSize(14)
                    .fontColor($r('app.color.text_secondary'))
                    .margin({ left: AppStyle.SPACE_SM })
                }
                .width('100%')
                .padding(AppStyle.SPACE_MD)
                .margin({ top: AppStyle.SPACE_SM })
                .backgroundColor($r('app.color.bg_page'))
                .borderRadius(AppStyle.RADIUS_SM)
                .onClick(() => { this.pickDate(false); })

                // 天数提示：选完日期自动铺满
                Text('已按出行日期生成 ' + this.inputDays.length + ' 天安排，未填写的显示为"添加"')
                  .fontSize(11)
                  .fontColor($r('app.color.theme_primary'))
                  .margin({ top: AppStyle.SPACE_SM })

                Text('每日安排')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: AppStyle.SPACE_MD, bottom: AppStyle.SPACE_SM })

                ForEach(this.inputDays, (day: DayPlan, index: number) => {
                  Column() {
                    Row() {
                      TextInput({ placeholder: '日期', text: day.date })
                        .width(110)
                        .fontSize(13)
                        .onChange((v: string) => { this.updateDayDate(index, v); })
                      TextInput({ placeholder: '当天安排（如：景点A、景点B）', text: day.content })
                        .layoutWeight(1)
                        .fontSize(13)
                        .margin({ left: AppStyle.SPACE_SM })
                        .onChange((v: string) => { this.updateDayContent(index, v); })
                      Text('✕')
                        .fontSize(16)
                        .fontColor($r('app.color.text_secondary'))
                        .padding(AppStyle.SPACE_SM)
                        .onClick(() => { this.removeDay(index); })
                    }
                    .width('100%')

                    if (this.spotCount(day.content) > 4) {
                      Text('⚠ 当天 ' + this.spotCount(day.content) + ' 个地点，安排偏多，建议拆分')
                        .fontSize(11)
                        .fontColor('#E65100')
                        .width('100%')
                        .margin({ top: AppStyle.SPACE_XS })
                    }
                  }
                  .width('100%')
                  .margin({ bottom: AppStyle.SPACE_SM })
                }, (day: DayPlan, index: number) => index.toString())

                Button('＋ 添加一天')
                  .fontSize(13)
                  .backgroundColor($r('app.color.theme_primary_light'))
                  .fontColor($r('app.color.theme_primary'))
                  .width('100%')
                  .margin({ top: AppStyle.SPACE_XS })
                  .onClick(() => { this.addDay(); })

                TextInput({ placeholder: '备注（可选）', text: this.inputNote })
                  .margin({ top: AppStyle.SPACE_LG })

                Row({ space: AppStyle.SPACE_MD }) {
                  Button('取消')
                    .layoutWeight(1)
                    .backgroundColor($r('app.color.text_secondary'))
                    .onClick(() => { this.showForm = false; })
                  Button('保存')
                    .layoutWeight(1)
                    .backgroundColor($r('app.color.theme_primary'))
                    .onClick(() => { this.save(); })
                }
                .width('100%')
                .margin({ top: AppStyle.SPACE_XL })
              }
              .width('100%')
            }
            .width('100%')
          }
          .width('90%')
          .constraintSize({ maxHeight: '85%' })
          .padding(AppStyle.DIALOG_PADDING)
          .backgroundColor($r('app.color.bg_card'))
          .borderRadius(AppStyle.RADIUS_LG)
          .transition(
            TransitionEffect.OPACITY
              .combine(TransitionEffect.scale({ x: 0.94, y: 0.94 }))
              .animation({ duration: AppStyle.DURATION_NORMAL, curve: Curve.EaseOut })
          )
        }
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.mask'))
        .transition(TransitionEffect.OPACITY.animation({ duration: AppStyle.DURATION_FAST }))
        .justifyContent(FlexAlign.Center)
      }

      // ===== 删除确认弹窗 =====
      if (this.pendingDeleteId >= 0) {
        Column() {
          Column() {
            Text('删除计划')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('确定要删除这条计划吗？删除后无法恢复。')
              .fontSize(AppStyle.BODY_SIZE)
              .fontColor($r('app.color.text_secondary'))
              .margin({ top: AppStyle.SPACE_MD })
            Row({ space: AppStyle.SPACE_MD }) {
              Button('取消')
                .layoutWeight(1)
                .backgroundColor($r('app.color.text_secondary'))
                .onClick(() => { this.pendingDeleteId = -1; })
              Button('删除')
                .layoutWeight(1)
                .backgroundColor('#E8684A')
                .onClick(() => { this.doDelete(this.pendingDeleteId); })
            }
            .width('100%')
            .margin({ top: AppStyle.SPACE_XL })
          }
          .width('80%')
          .padding(AppStyle.DIALOG_PADDING)
          .backgroundColor($r('app.color.bg_card'))
          .borderRadius(AppStyle.RADIUS_LG)
          .transition(
            TransitionEffect.OPACITY
              .combine(TransitionEffect.scale({ x: 0.94, y: 0.94 }))
              .animation({ duration: AppStyle.DURATION_NORMAL, curve: Curve.EaseOut })
          )
        }
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.mask'))
        .transition(TransitionEffect.OPACITY.animation({ duration: AppStyle.DURATION_FAST }))
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
  }
}
