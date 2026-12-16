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
  @State editingId: number = -1;   // -1 表示新增，否则表示正在编辑的 id
  @State pendingDeleteId: number = -1;  // 待删除的计划 id，-1 表示没有
  @State listVersion: number = 0;       // 列表刷新版本号，强制 ForEach 重建

  @State inputTitle: string = '';
  @State inputDestination: string = '';
  @State inputStartDate: string = '';
  @State inputEndDate: string = '';
  @State inputDays: DayPlan[] = [];
  @State inputNote: string = '';
  @State dayKeys: string[] = [];   // 与 inputDays 对应的稳定 key，避免 ForEach 用 index 错行
  private nextKeyId: number = 1;   // key 自增序号

  private db: PlanDatabase = PlanDatabase.getInstance();

  async aboutToAppear(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await this.db.init(context);
    await this.refresh();
    this.isLoading = false;
  }

  async refresh(): Promise<void> {
    this.plans = await this.db.queryAll();
    this.listVersion += 1;   // key 变化 -> 列表重建，文本一定重绘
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
        const m: number = rawMonth + 1;   // DatePickerResult.month 是 0~11，需 +1
        const d: number = dateResult.day;
        const mm: string = m < 10 ? '0' + m : m.toString();
        const dd: string = d < 10 ? '0' + d : d.toString();
        const dateStr: string = `${y}-${mm}-${dd}`;
        if (isStart) {
          this.inputStartDate = dateStr;
        } else {
          this.inputEndDate = dateStr;
        }
      }
    });
  }

  // 添加一天：日期自动按「出发日期 + 已有天数」推算
  private addDay(): void {
    const base: string = this.inputStartDate !== '' ? this.inputStartDate : this.formatToday();
    const parts: string[] = base.split('-');
    const y: number = Number(parts[0]);
    const m: number = Number(parts[1]);
    const d: number = Number(parts[2]);
    const dt: Date = new Date(y, m - 1, d + this.inputDays.length);
    const day: DayPlan = {
      date: this.formatDate(dt),
      content: ''
    };
    const newDays: DayPlan[] = this.inputDays.slice();
    newDays.push(day);
    this.inputDays = newDays;
    const newKeys: string[] = this.dayKeys.slice();
    newKeys.push('day_' + this.nextKeyId.toString());
    this.nextKeyId += 1;
    this.dayKeys = newKeys;
  }

  private removeDay(index: number): void {
    const newDays: DayPlan[] = this.inputDays.slice();
    newDays.splice(index, 1);
    this.inputDays = newDays;
    const newKeys: string[] = this.dayKeys.slice();
    newKeys.splice(index, 1);
    this.dayKeys = newKeys;
  }

  private updateDayDate(index: number, value: string): void {
    const newDays: DayPlan[] = this.inputDays.slice();
    newDays[index] = { date: value, content: newDays[index].content };
    this.inputDays = newDays;
  }

  private updateDayContent(index: number, value: string): void {
    const newDays: DayPlan[] = this.inputDays.slice();
    newDays[index] = { date: newDays[index].date, content: value };
    this.inputDays = newDays;
  }

  // 打开新增表单
  private openAdd(): void {
    this.editingId = -1;
    this.inputTitle = '';
    this.inputDestination = '';
    this.inputStartDate = this.formatToday();
    this.inputEndDate = this.formatToday();
    this.inputDays = [];
    this.dayKeys = [];
    this.inputNote = '';
    this.showForm = true;
  }

  // 打开编辑表单：把已有计划填回去
  private openEdit(item: PlanItem): void {
    this.editingId = item.id;
    this.inputTitle = item.title;
    this.inputDestination = item.destination;
    this.inputStartDate = item.startDate;
    this.inputEndDate = item.endDate;
    // 深拷贝 days，避免编辑时污染列表里的原对象；同时生成稳定 key
    const daysCopy: DayPlan[] = [];
    const keysCopy: string[] = [];
    for (let i = 0; i < item.days.length; i++) {
      const d: DayPlan = item.days[i];
      daysCopy.push({ date: d.date, content: d.content });
      keysCopy.push('day_' + this.nextKeyId.toString());
      this.nextKeyId += 1;
    }
    this.inputDays = daysCopy;
    this.dayKeys = keysCopy;
    this.inputNote = item.note;
    this.showForm = true;
  }

  async save(): Promise<void> {
    if (this.inputTitle.trim() === '' || this.inputDestination.trim() === '') {
      promptAction.showToast({ message: '请填写计划名称和目的地' });
      return;
    }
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
    // 必须 > 0 才算真写进去，原来 >= 0 把返回 0 当成功，导致假保存
    if (ok > 0) {
      promptAction.showToast({
        message: this.editingId === -1 ? '计划创建成功' : '计划修改成功'
      });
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
    this.pendingDeleteId = -1;   // 关掉确认框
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

                Text('每日安排')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: AppStyle.SPACE_LG, bottom: AppStyle.SPACE_SM })

                ForEach(this.inputDays, (day: DayPlan, index: number) => {
                  Row() {
                    TextInput({ placeholder: '日期', text: day.date })
                      .width(110)
                      .fontSize(13)
                      .onChange((v: string) => { this.updateDayDate(index, v); })
                    TextInput({ placeholder: '当天安排', text: day.content })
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
