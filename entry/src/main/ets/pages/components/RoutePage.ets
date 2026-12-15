import { CommonHeader } from '../../common/CommonHeader';
import { AppStyle } from '../../common/AppStyle';
import { RouteDatabase, RouteItem } from '../../common/RouteDatabase';
import { common } from '@kit.AbilityKit';
import { promptAction, router } from '@kit.ArkUI';

function transportIcon(transport: string): string {
  if (transport === '自驾') { return '🚗'; }
  if (transport === '打车') { return '🚕'; }
  if (transport === '步行') { return '🚶'; }
  if (transport === '骑行') { return '🚲'; }
  return '🗺️';
}

function transportColors(transport: string): string[] {
  if (transport === '自驾') { return ['#4FC3F7', '#0288D1']; }
  if (transport === '打车') { return ['#81C784', '#388E3C']; }
  if (transport === '步行') { return ['#FFB74D', '#F57C00']; }
  if (transport === '骑行') { return ['#4DD0E1', '#0097A7']; }
  return ['#90A4AE', '#546E7A'];
}

@Component
export struct RoutePage {
  @State routes: RouteItem[] = [];
  @State showAdd: boolean = false;
  @State isLoading: boolean = true;
  @State pendingDeleteId: number = -1;   // 【新增】待删除的路线 id

  @State inputTitle: string = '';
  @State inputFrom: string = '';
  @State inputTo: string = '';
  @State inputDistance: string = '';
  @State inputDistanceUnit: string = 'km';
  @State inputDuration: string = '';
  @State inputDurationUnit: string = '分钟';
  @State inputTransport: string = '自驾';
  @State inputStartTime: string = '';
  @State inputWaypoints: string = '';

  private db: RouteDatabase = RouteDatabase.getInstance();

  async aboutToAppear(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await this.db.init(context);
    await this.refresh();
    await this.db.dumpTable();
    this.isLoading = false;
    if (this.inputStartTime === '') {
      this.inputStartTime = this.formatNow();
    }
  }

  async refresh(): Promise<void> {
    this.routes = await this.db.queryAll();
  }

  async save(): Promise<void> {
    if (this.inputTitle.trim() === '' ||
      this.inputFrom.trim() === '' ||
      this.inputTo.trim() === '') {
      promptAction.showToast({ message: '请填写路线名称、起点和终点' });
      return;
    }
    const distanceText: string = this.inputDistance.trim() !== ''
      ? this.inputDistance.trim() + ' ' + this.inputDistanceUnit
      : '';
    const durationText: string = this.inputDuration.trim() !== ''
      ? this.inputDuration.trim() + ' ' + this.inputDurationUnit
      : '';
    const rowId: number = await this.db.addRoute({
      title: this.inputTitle.trim(),
      from: this.inputFrom.trim(),
      to: this.inputTo.trim(),
      distance: distanceText,
      duration: durationText,
      transport: this.inputTransport,
      startTime: this.inputStartTime.trim(),
      waypoints: this.inputWaypoints.trim()
    });
    if (rowId > 0) {
      promptAction.showToast({ message: '路线保存成功' });
      this.inputTitle = '';
      this.inputFrom = '';
      this.inputTo = '';
      this.inputDistance = '';
      this.inputDistanceUnit = 'km';
      this.inputDuration = '';
      this.inputDurationUnit = '分钟';
      this.inputTransport = '自驾';
      this.inputStartTime = this.formatNow();
      this.inputWaypoints = '';
      this.showAdd = false;
      await this.refresh();
      await this.db.dumpTable();
    } else {
      promptAction.showToast({ message: '保存失败，请重试' });
    }
  }

  // 【新增】点 ✕ 先弹确认
  private askDelete(id: number): void {
    this.pendingDeleteId = id;
  }

  // 【新增】真正执行删除
  async doDelete(id: number): Promise<void> {
    const result: number = await this.db.deleteRoute(id);
    if (result > 0) {
      promptAction.showToast({ message: '路线已删除' });
      await this.refresh();
      await this.db.dumpTable();   // 删除后打印最新表，方便核对
    }
    this.pendingDeleteId = -1;
  }

  private formatNow(): string {
    const d: Date = new Date();
    const y: number = d.getFullYear();
    const m: number = d.getMonth() + 1;
    const day: number = d.getDate();
    const h: number = d.getHours();
    const min: number = d.getMinutes();
    const hh: string = h < 10 ? '0' + h : h.toString();
    const mm: string = min < 10 ? '0' + min : min.toString();
    return `${y}-${m}-${day} ${hh}:${mm}`;
  }

  private pickStartTime(): void {
    const now: Date = new Date();
    DatePickerDialog.show({
      start: new Date(now.getFullYear(), 0, 1),
      end: new Date(now.getFullYear() + 2, 11, 31),
      selected: now,
      onAccept: (dateResult: DatePickerResult) => {
        TimePickerDialog.show({
          selected: now,
          useMilitaryTime: true,
          onAccept: (timeResult: TimePickerResult) => {
            const h: number = timeResult.hour;
            const min: number = timeResult.minute;
            const hh: string = h < 10 ? '0' + h : h.toString();
            const mm: string = min < 10 ? '0' + min : min.toString();
            const rawMonth: number = dateResult.month === undefined ? 0 : dateResult.month;
            const mon: number = rawMonth + 1;
            const monStr: string = mon < 10 ? '0' + mon : mon.toString();
            const rawDay: number = dateResult.day === undefined ? 1 : dateResult.day;
            const dayStr: string = rawDay < 10 ? '0' + rawDay : rawDay.toString();
            this.inputStartTime =
              `${dateResult.year}-${monStr}-${dayStr} ${hh}:${mm}`;
          }
        });
      }
    });
  }

  @Builder
  NumberWithUnit(label: string, value: string, unit: string,
    units: string[], onChangeValue: (v: string) => void,
    onChangeUnit: (u: string) => void) {
    Row() {
      Text(label)
        .fontSize(AppStyle.SUB_SIZE)
        .fontColor($r('app.color.text_secondary'))
        .width(60)
      TextInput({ placeholder: '输入数值', text: value })
        .type(InputType.Number)
        .layoutWeight(1)
        .onChange((v: string) => { onChangeValue(v); })
      Select(this.buildOptions(units))
        .selected(units.indexOf(unit))
        .onSelect((index: number) => { onChangeUnit(units[index]); })
        .width(90)
    }
    .width('100%')
    .margin({ top: AppStyle.SPACE_MD })
  }

  private buildOptions(units: string[]): SelectOption[] {
    return units.map((u: string): SelectOption => ({ value: u }));
  }

  build() {
    Stack() {
      // ===== 主页面 =====
      Column() {
        CommonHeader({ title: '路线查看' })

        Row() {
          Button('＋ 新增路线')
            .fontSize(15)
            .backgroundColor($r('app.color.theme_primary'))
            .padding({ left: AppStyle.SPACE_LG, right: AppStyle.SPACE_LG, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
            .onClick(() => { this.showAdd = true; })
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
            } else if (this.routes.length === 0) {
              Column() {
                Text('🗺️')
                  .fontSize(48)
                Text('暂无路线，点击上方「新增路线」开始规划')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: AppStyle.SPACE_MD })
              }
              .width('100%')
              .padding({ top: 100 })
              .justifyContent(FlexAlign.Center)
            } else {
              ForEach(this.routes, (item: RouteItem) => {
                Row() {
                  Column() {
                    Text(transportIcon(item.transport))
                      .fontSize(24)
                  }
                  .width(46)
                  .height(46)
                  .borderRadius(AppStyle.RADIUS_PILL)
                  .linearGradient({
                    angle: 135,
                    colors: [
                      [transportColors(item.transport)[0], 0],
                      [transportColors(item.transport)[1], 1]
                    ]
                  })
                  .justifyContent(FlexAlign.Center)

                  // 【关键】跳转挂在这个内容 Column 上，不再挂整个 Row
                  Column() {
                    Text(item.title)
                      .fontSize(AppStyle.BODY_SIZE)
                      .fontWeight(FontWeight.Bold)
                      .fontColor($r('app.color.text_primary'))
                    Text(item.from + ' → ' + item.to)
                      .fontSize(AppStyle.SUB_SIZE)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: AppStyle.SPACE_XS })
                    Text(item.distance + ' · ' + item.duration + ' · ' + item.transport)
                      .fontSize(12)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: AppStyle.SPACE_XS })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  .padding({ left: AppStyle.SPACE_MD })
                  .onClick(() => {
                    router.pushUrl({
                      url: 'pages/RouteDetailPage',
                      params: { route: item }
                    });
                  })

                  // 【新增】右侧操作列：删除
                  Column() {
                    Text('✕')
                      .fontSize(18)
                      .fontColor($r('app.color.text_secondary'))
                      .padding(AppStyle.SPACE_SM)
                      .onClick(() => {
                        this.askDelete(item.id);
                      })
                  }
                  .justifyContent(FlexAlign.Center)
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
              }, (item: RouteItem) => item.id.toString())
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

      // ===== 新增路线弹窗 =====
      if (this.showAdd) {
        Column() {
          Column() {
            Text('新增路线')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .margin({ bottom: AppStyle.SPACE_LG })

            TextInput({ placeholder: '路线名称', text: this.inputTitle })
              .onChange((v: string) => { this.inputTitle = v; })
            TextInput({ placeholder: '起点', text: this.inputFrom })
              .onChange((v: string) => { this.inputFrom = v; })
              .margin({ top: AppStyle.SPACE_MD })
            TextInput({ placeholder: '终点', text: this.inputTo })
              .onChange((v: string) => { this.inputTo = v; })
              .margin({ top: AppStyle.SPACE_MD })

            Row() {
              Text('出发时间')
                .fontSize(AppStyle.SUB_SIZE)
                .fontColor($r('app.color.text_secondary'))
              Blank()
              Text(this.inputStartTime !== '' ? this.inputStartTime : '点击选择时间')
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
            .onClick(() => { this.pickStartTime(); })

            this.NumberWithUnit(
              '距离', this.inputDistance, this.inputDistanceUnit,
              ['km', 'm', '英里'],
              (v: string) => { this.inputDistance = v; },
              (u: string) => { this.inputDistanceUnit = u; }
            )
            this.NumberWithUnit(
              '用时', this.inputDuration, this.inputDurationUnit,
              ['分钟', '小时'],
              (v: string) => { this.inputDuration = v; },
              (u: string) => { this.inputDurationUnit = u; }
            )

            TextInput({ placeholder: '途径地点（用逗号分隔，如 三亚湾,大东海）', text: this.inputWaypoints })
              .onChange((v: string) => { this.inputWaypoints = v; })
              .margin({ top: AppStyle.SPACE_MD })

            Text('交通方式')
              .fontSize(AppStyle.SUB_SIZE)
              .fontColor($r('app.color.text_secondary'))
              .margin({ top: AppStyle.SPACE_LG, bottom: AppStyle.SPACE_SM })

            Row({ space: AppStyle.SPACE_MD }) {
              ForEach(['自驾', '打车', '步行', '骑行'], (t: string) => {
                Text(t)
                  .fontSize(13)
                  .fontColor(this.inputTransport === t
                    ? $r('app.color.theme_primary')
                    : $r('app.color.text_secondary'))
                  .backgroundColor(this.inputTransport === t
                    ? $r('app.color.theme_primary_light')
                    : $r('app.color.bg_page'))
                  .padding({ left: AppStyle.SPACE_MD, right: AppStyle.SPACE_MD, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
                  .borderRadius(AppStyle.RADIUS_PILL)
                  .onClick(() => { this.inputTransport = t; })
              })
            }

            Row({ space: AppStyle.SPACE_MD }) {
              Button('取消')
                .layoutWeight(1)
                .backgroundColor($r('app.color.text_secondary'))
                .onClick(() => { this.showAdd = false; })
              Button('保存')
                .layoutWeight(1)
                .backgroundColor($r('app.color.theme_primary'))
                .onClick(() => { this.save(); })
            }
            .width('100%')
            .margin({ top: AppStyle.SPACE_XL })
          }
          .width('88%')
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

      // ===== 【新增】删除确认弹窗 =====
      if (this.pendingDeleteId >= 0) {
        Column() {
          Column() {
            Text('删除路线')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('确定要删除这条路线吗？删除后无法恢复。')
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
