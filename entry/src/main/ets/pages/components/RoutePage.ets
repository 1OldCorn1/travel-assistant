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

  @State inputTitle: string = '';
  @State inputFrom: string = '';
  @State inputTo: string = '';
  @State inputDistance: string = '';
  @State inputDuration: string = '';
  @State inputTransport: string = '自驾';
  @State inputStartTime: string = '';
  @State inputWaypoints: string = '';

  private db: RouteDatabase = RouteDatabase.getInstance();

  async aboutToAppear(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await this.db.init(context);
    await this.refresh();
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
    const rowId: number = await this.db.addRoute({
      title: this.inputTitle.trim(),
      from: this.inputFrom.trim(),
      to: this.inputTo.trim(),
      distance: this.inputDistance.trim(),
      duration: this.inputDuration.trim(),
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
      this.inputDuration = '';
      this.inputTransport = '自驾';
      this.inputStartTime = this.formatNow();
      this.inputWaypoints = '';
      this.showAdd = false;
      await this.refresh();
    } else {
      promptAction.showToast({ message: '保存失败，请重试' });
    }
  }

  // 格式化当前时间：yyyy-MM-dd HH:mm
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

  // 弹出日期+时间选择器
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
            this.inputStartTime =
              `${dateResult.year}-${dateResult.month}-${dateResult.day} ${hh}:${mm}`;
          }
        });
      }
    });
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
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            .onClick(() => {
              this.showAdd = true;
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .padding({
          right: AppStyle.PAGE_PADDING,
          top: 12,
          bottom: 8
        })

        Scroll() {
          Column() {
            if (this.routes.length === 0) {
              Column() {
                Text('🗺️')
                  .fontSize(48)
                Text('暂无路线，点击上方「新增路线」开始规划')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: 12 })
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
                  .borderRadius(23)
                  .linearGradient({
                    angle: 135,
                    colors: [
                      [transportColors(item.transport)[0], 0],
                      [transportColors(item.transport)[1], 1]
                    ]
                  })
                  .justifyContent(FlexAlign.Center)

                  Column() {
                    Text(item.title)
                      .fontSize(AppStyle.BODY_SIZE)
                      .fontWeight(FontWeight.Bold)
                      .fontColor($r('app.color.text_primary'))
                    Text(item.from + ' → ' + item.to)
                      .fontSize(AppStyle.SUB_SIZE)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: 4 })
                    Text(item.distance + ' · ' + item.duration + ' · ' + item.transport)
                      .fontSize(12)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ top: 4 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  .padding({ left: 12 })

                  Text('›')
                    .fontSize(26)
                    .fontColor($r('app.color.text_secondary'))
                }
                .width('100%')
                .padding(14)
                .backgroundColor($r('app.color.bg_card'))
                .borderRadius(12)
                .margin({ bottom: 12 })
                .onClick(() => {
                  router.pushUrl({
                    url: 'pages/RouteDetailPage',
                    params: { route: item }
                  });
                })
              }, (item: RouteItem) => item.id.toString())
            }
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

      // ===== 新增路线弹窗 =====
      if (this.showAdd) {
        Column() {
          Column() {
            Text('新增路线')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .margin({ bottom: 16 })

            TextInput({ placeholder: '路线名称', text: this.inputTitle })
              .onChange((v: string) => { this.inputTitle = v; })
            TextInput({ placeholder: '起点', text: this.inputFrom })
              .onChange((v: string) => { this.inputFrom = v; })
              .margin({ top: 10 })
            TextInput({ placeholder: '终点', text: this.inputTo })
              .onChange((v: string) => { this.inputTo = v; })
              .margin({ top: 10 })

            // 出发时间：可点击的时间选择器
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
                .margin({ left: 6 })
            }
            .width('100%')
            .padding({ left: 12, right: 12, top: 12, bottom: 12 })
            .margin({ top: 10 })
            .backgroundColor($r('app.color.bg_page'))
            .borderRadius(8)
            .onClick(() => {
              this.pickStartTime();
            })

            TextInput({ placeholder: '途径地点（用逗号分隔，如 三亚湾,大东海）', text: this.inputWaypoints })
              .onChange((v: string) => { this.inputWaypoints = v; })
              .margin({ top: 10 })
            TextInput({ placeholder: '距离（如 28 km）', text: this.inputDistance })
              .onChange((v: string) => { this.inputDistance = v; })
              .margin({ top: 10 })
            TextInput({ placeholder: '时长（如 40 分钟）', text: this.inputDuration })
              .onChange((v: string) => { this.inputDuration = v; })
              .margin({ top: 10 })

            Text('交通方式')
              .fontSize(AppStyle.SUB_SIZE)
              .fontColor($r('app.color.text_secondary'))
              .margin({ top: 14, bottom: 6 })

            Row({ space: 10 }) {
              ForEach(['自驾', '打车', '步行', '骑行'], (t: string) => {
                Text(t)
                  .fontSize(13)
                  .fontColor(this.inputTransport === t
                    ? $r('app.color.theme_primary')
                    : $r('app.color.text_secondary'))
                  .backgroundColor(this.inputTransport === t
                    ? $r('app.color.theme_primary_light')
                    : $r('app.color.bg_page'))
                  .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                  .borderRadius(12)
                  .onClick(() => { this.inputTransport = t; })
              })
            }

            Row({ space: 12 }) {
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
            .margin({ top: 20 })
          }
          .width('88%')
          .padding(20)
          .backgroundColor($r('app.color.bg_card'))
          .borderRadius(16)
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#99000000')
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
  }
}
