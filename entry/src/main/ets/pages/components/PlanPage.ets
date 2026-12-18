import { CommonHeader } from '../../common/CommonHeader';
import { AppStyle } from '../../common/AppStyle';
import { PlanDatabase, PlanItem, DayPlan, PlanInput } from '../../common/PlanDatabase';
import { common } from '@kit.AbilityKit';
import { promptAction, router } from '@kit.ArkUI';

// ===== 内置攻略模板 =====
interface TravelTemplate {
  name: string;          // 模板名
  destination: string;   // 目的地
  days: string[];        // 每天的安排（地点用逗号分隔）
}

const TEMPLATES: TravelTemplate[] = [
  {
    name: '北海道 6 日游',
    destination: '北海道',
    days: [
      '新千岁机场,札幌,大通公园,狸小路商店街',
      '小樽运河,堺町通,北一硝子,天狗山夜景',
      '旭山动物园,美瑛青池,富良野花田',
      '登别地狱谷,温泉街,伊达时代村',
      '函馆山夜景,金森红砖仓库,函馆朝市',
      '札幌,北海道神宫,白色恋人公园'
    ]
  },
  {
    name: '三亚 5 日游',
    destination: '三亚',
    days: [
      '三亚湾,椰梦长廊,第一市场',
      '亚龙湾,热带天堂森林公园',
      '蜈支洲岛,情人桥,潜水',
      '大东海,鹿回头风景区',
      '南山文化旅游区,天涯海角'
    ]
  },
  {
    name: '北京 4 日游',
    destination: '北京',
    days: [
      '天安门,故宫,景山公园,王府井',
      '长城,十三陵,奥林匹克公园',
      '颐和园,圆明园,北京大学',
      '天坛,前门大街,什刹海'
    ]
  },
  {
    name: '厦门 3 日游',
    destination: '厦门',
    days: [
      '鼓浪屿,日光岩,菽庄花园',
      '南普陀寺,厦门大学,沙坡尾',
      '环岛路,曾厝垵,集美学村'
    ]
  },
  {
    name: '成都 4 日游',
    destination: '成都',
    days: [
      '宽窄巷子,人民公园,锦里',
      '大熊猫繁育研究基地,文殊院',
      '都江堰,青城山',
      '武侯祠,杜甫草堂,春熙路'
    ]
  }
];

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
  @State dayKeys: string[] = [];   // 与 inputDays 一一对应的稳定 key
  private nextKeyId: number = 1;   // key 自增序号
  // 首页"推荐目的地一键导入"会递增此版本号，变化时自动刷新列表
  @StorageLink('planListVersion') @Watch('onPlanVersionChanged') planListVersion: number = 0;

  // ===== 攻略模板导入相关 =====
  @State showTemplatePicker: boolean = false;
  @State selectedTemplateIndex: number = -1;
  @State templateStartDate: string = '';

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

  // 首页导入计划后版本号变化，自动重新查询列表
  onPlanVersionChanged(): void {
    this.refresh();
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
    return this.formatDate(d);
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

  // 按出发/返回日期自动生成连续的所有天
  private syncDaysToDateRange(): void {
    let start: string = this.inputStartDate;
    let end: string = this.inputEndDate;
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
    const oldContent: Map<string, string> = new Map<string, string>();
    for (let i = 0; i < this.inputDays.length; i++) {
      const old: DayPlan = this.inputDays[i];
      if (old.date !== '' && old.content !== '') {
        oldContent.set(old.date, old.content);
      }
    }
    const next: DayPlan[] = [];
    for (let i = 0; i < count; i++) {
      const dateStr: string = this.addDays(start, i);
      const content: string = oldContent.has(dateStr) ? oldContent.get(dateStr) as string : '';
      next.push({ date: dateStr, content: content });
    }
    this.inputDays = next;
    // 重建 days 时同步重建稳定 key，保证与 inputDays 一一对应
    const newKeys: string[] = [];
    for (let i = 0; i < next.length; i++) {
      newKeys.push('day_' + this.nextKeyId.toString());
      this.nextKeyId += 1;
    }
    this.dayKeys = newKeys;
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
        const m: number = rawMonth + 1;
        const d: number = dateResult.day;
        const mm: string = m < 10 ? '0' + m : m.toString();
        const dd: string = d < 10 ? '0' + d : d.toString();
        const dateStr: string = `${y}-${mm}-${dd}`;
        if (isStart) {
          this.inputStartDate = dateStr;
          if (this.inputEndDate === '' || this.inputEndDate < dateStr) {
            this.inputEndDate = dateStr;
          }
        } else {
          this.inputEndDate = dateStr;
        }
        this.syncDaysToDateRange();
      }
    });
  }

  // 模板导入的出发日期选择器
  private pickTemplateDate(): void {
    const now: Date = new Date();
    DatePickerDialog.show({
      start: new Date(now.getFullYear(), 0, 1),
      end: new Date(now.getFullYear() + 2, 11, 31),
      selected: now,
      onAccept: (dateResult: DatePickerResult) => {
        const y: number = dateResult.year;
        const rawMonth: number = dateResult.month === undefined ? 0 : dateResult.month;
        const m: number = rawMonth + 1;
        const d: number = dateResult.day;
        const mm: string = m < 10 ? '0' + m : m.toString();
        const dd: string = d < 10 ? '0' + d : d.toString();
        this.templateStartDate = `${y}-${mm}-${dd}`;
      }
    });
  }

  // ===== 打开模板选择弹窗 =====
  private openTemplatePicker(): void {
    this.selectedTemplateIndex = -1;
    this.templateStartDate = this.formatToday();
    this.showTemplatePicker = true;
  }

  // ===== 一键导入模板 -> 生成计划写库 =====
  async importTemplate(): Promise<void> {
    if (this.selectedTemplateIndex < 0 || this.selectedTemplateIndex >= TEMPLATES.length) {
      promptAction.showToast({ message: '请先选择一个攻略模板' });
      return;
    }
    const tpl: TravelTemplate = TEMPLATES[this.selectedTemplateIndex];
    const start: string = this.templateStartDate !== '' ? this.templateStartDate : this.formatToday();
    const end: string = this.addDays(start, tpl.days.length - 1);

    const days: DayPlan[] = [];
    for (let i = 0; i < tpl.days.length; i++) {
      days.push({ date: this.addDays(start, i), content: tpl.days[i] });
    }

    const input: PlanInput = {
      title: tpl.name,
      destination: tpl.destination,
      startDate: start,
      endDate: end,
      daysJson: JSON.stringify(days),
      note: '由攻略模板一键导入，可自由修改'
    };

    const rowId: number = await this.db.addPlan(input);
    console.info(`[PlanPage] importTemplate addPlan rowId=${rowId}`);
    if (rowId > 0) {
      promptAction.showToast({ message: '已导入「' + tpl.name + '」' });
      this.showTemplatePicker = false;
      await this.refresh();
    } else {
      promptAction.showToast({ message: '导入失败，请重试' });
    }
  }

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

  private addDay(): void {
    if (this.inputEndDate === '') {
      this.inputEndDate = this.formatToday();
    }
    this.inputEndDate = this.addDays(this.inputEndDate, 1);
    this.syncDaysToDateRange();
  }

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
    this.inputStartDate = newDays[0].date;
    this.inputEndDate = newDays[newDays.length - 1].date;
  }

  private updateDayContent(index: number, value: string): void {
    const newDays: DayPlan[] = this.inputDays.slice();
    newDays[index] = { date: newDays[index].date, content: value };
    this.inputDays = newDays;
  }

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

  private openEdit(item: PlanItem): void {
    this.editingId = item.id;
    this.inputTitle = item.title;
    this.inputDestination = item.destination;
    this.inputStartDate = item.startDate;
    this.inputEndDate = item.endDate;
    const daysCopy: DayPlan[] = [];
    for (const d of item.days) {
      daysCopy.push({ date: d.date, content: d.content });
    }
    this.inputDays = daysCopy;
    this.syncDaysToDateRange();
    this.inputNote = item.note;
    this.showForm = true;
  }

  async save(): Promise<void> {
    if (this.inputTitle.trim() === '' || this.inputDestination.trim() === '') {
      promptAction.showToast({ message: '请填写计划名称和目的地' });
      return;
    }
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

  private askDelete(id: number): void {
    this.pendingDeleteId = id;
  }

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

        Row({ space: AppStyle.SPACE_SM }) {
          Button('📋 一键抄作业')
            .fontSize(13)
            .backgroundColor($r('app.color.theme_primary_light'))
            .fontColor($r('app.color.theme_primary'))
            .padding({ left: AppStyle.SPACE_MD, right: AppStyle.SPACE_MD, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
            .onClick(() => { this.openTemplatePicker(); })
          Button('＋ 新增计划')
            .fontSize(15)
            .backgroundColor($r('app.color.theme_primary'))
            .padding({ left: AppStyle.SPACE_LG, right: AppStyle.SPACE_LG, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
            .onClick(() => { this.openAdd(); })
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
                Text('暂无计划，点击上方「新增计划」或「一键抄作业」开始')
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

                  Column() {
                    Text('✎')
                      .fontSize(18)
                      .fontColor($r('app.color.theme_primary'))
                      .padding(AppStyle.SPACE_SM)
                      .onClick(() => { this.openEdit(item); })
                    Text('✕')
                      .fontSize(18)
                      .fontColor($r('app.color.text_secondary'))
                      .padding(AppStyle.SPACE_SM)
                      .onClick(() => { this.askDelete(item.id); })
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
                }, (day: DayPlan, index: number) => this.dayKeys[index])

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

      // ===== 攻略模板选择弹窗 =====
      if (this.showTemplatePicker) {
        Column() {
          Column() {
            Text('📋 一键抄作业')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('选一套攻略，自动生成完整行程')
              .fontSize(AppStyle.SUB_SIZE)
              .fontColor($r('app.color.text_secondary'))
              .margin({ top: 4, bottom: AppStyle.SPACE_MD })

            Scroll() {
              Column() {
                ForEach(TEMPLATES, (tpl: TravelTemplate, idx: number) => {
                  Column() {
                    Row() {
                      Text(tpl.name)
                        .fontSize(15)
                        .fontWeight(FontWeight.Bold)
                        .fontColor($r('app.color.text_primary'))
                        .layoutWeight(1)
                      Text(tpl.days.length.toString() + ' 天')
                        .fontSize(12)
                        .fontColor($r('app.color.theme_primary'))
                    }
                    .width('100%')
                    Text('📍 ' + tpl.destination)
                      .fontSize(12)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: 4 })
                    Text('第1天：' + tpl.days[0])
                      .fontSize(11)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: 6 })
                      .maxLines(1)
                      .textOverflow({ overflow: TextOverflow.Ellipsis })
                  }
                  .width('100%')
                  .padding(AppStyle.SPACE_MD)
                  .margin({ bottom: AppStyle.SPACE_SM })
                  .backgroundColor(this.selectedTemplateIndex === idx
                    ? $r('app.color.theme_primary_light') : $r('app.color.bg_page'))
                  .borderRadius(AppStyle.RADIUS_SM)
                  .borderWidth(this.selectedTemplateIndex === idx ? 2 : 1)
                  .borderColor(this.selectedTemplateIndex === idx
                    ? $r('app.color.theme_primary') : $r('app.color.divider'))
                  .onClick(() => { this.selectedTemplateIndex = idx; })
                }, (tpl: TravelTemplate, idx: number) => idx.toString())
              }
              .width('100%')
            }
            .width('100%')
            .constraintSize({ maxHeight: '46%' })

            Row() {
              Text('出发日期')
                .fontSize(AppStyle.SUB_SIZE)
                .fontColor($r('app.color.text_secondary'))
              Blank()
              Text(this.templateStartDate !== '' ? this.templateStartDate : '点击选择')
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
            .onClick(() => { this.pickTemplateDate(); })

            Row({ space: AppStyle.SPACE_MD }) {
              Button('取消')
                .layoutWeight(1)
                .backgroundColor($r('app.color.text_secondary'))
                .onClick(() => { this.showTemplatePicker = false; })
              Button('导入生成计划')
                .layoutWeight(1)
                .backgroundColor($r('app.color.theme_primary'))
                .onClick(() => { this.importTemplate(); })
            }
            .width('100%')
            .margin({ top: AppStyle.SPACE_LG })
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
