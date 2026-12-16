import { CommonHeader } from '../../common/CommonHeader';
import { AppStyle } from '../../common/AppStyle';
import { BudgetDatabase, BudgetItem } from '../../common/BudgetDatabase';
import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';

// 预算分类
interface BudgetCategory {
  key: string;
  icon: string;
  name: string;
  color: string;
  pieColor: string;
}

const CATEGORIES: BudgetCategory[] = [
  { key: 'transport', icon: '🚗', name: '交通', color: '#E3F2FD', pieColor: '#2196F3' },
  { key: 'hotel',    icon: '🏨', name: '住宿', color: '#E8F5E9', pieColor: '#4CAF50' },
  { key: 'food',     icon: '🍜', name: '餐饮', color: '#FFF3E0', pieColor: '#FF9800' },
  { key: 'ticket',   icon: '🎫', name: '门票', color: '#F3E5F5', pieColor: '#9C27B0' },
  { key: 'shopping', icon: '🛍️', name: '购物', color: '#E1F5FE', pieColor: '#00BCD4' },
  { key: 'other',    icon: '📦', name: '其他', color: '#F5F5F5', pieColor: '#9E9E9E' }
];

@Component
export struct BudgetPage {
  @Prop planId: number = -1;        // -1=全部行程；>=0=某个行程
  @Prop showHeader: boolean = true; // 内嵌详情页时传 false 隐藏标题栏
  @State totalBudget: string = '';
  @State amounts: string[] = ['', '', '', '', '', ''];
  @State isLoading: boolean = true;

  // ===== Canvas 饼图相关 =====
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private pieContext: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private pieReady: boolean = false;

  private db: BudgetDatabase = BudgetDatabase.getInstance();

  async aboutToAppear(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await this.db.init(context);
    // 按 planId 读预算回填
    const saved: BudgetItem | null = await this.db.queryBudget(this.planId);
    if (saved !== null) {
      this.totalBudget = saved.totalBudget;
      const next: string[] = this.amounts.slice();
      next[0] = saved.transport;
      next[1] = saved.hotel;
      next[2] = saved.food;
      next[3] = saved.ticket;
      next[4] = saved.shopping;
      next[5] = saved.other;
      this.amounts = next;
    }
    this.isLoading = false;
    this.drawPie();
  }

  // ===== 画饼图（环形）=====
  private drawPie(): void {
    if (!this.pieReady) {
      return;
    }
    const ctx: CanvasRenderingContext2D = this.pieContext;
    const size: number = 200;
    const cx: number = size / 2;
    const cy: number = size / 2;
    const r: number = 88;
    ctx.clearRect(0, 0, size, size);

    const total: number = this.totalSpent();
    if (total <= 0) {
      ctx.beginPath();
      ctx.arc(cx, cy, r, 0, Math.PI * 2);
      ctx.fillStyle = '#E5E8ED';
      ctx.fill();
      return;
    }

    let start: number = -Math.PI / 2;
    for (let i = 0; i < CATEGORIES.length; i++) {
      const amt: number = this.categoryAmount(i);
      if (amt <= 0) {
        continue;
      }
      const sweep: number = (amt / total) * Math.PI * 2;
      ctx.beginPath();
      ctx.moveTo(cx, cy);
      ctx.arc(cx, cy, r, start, start + sweep);
      ctx.closePath();
      ctx.fillStyle = CATEGORIES[i].pieColor;
      ctx.fill();
      start += sweep;
    }
  }

  // ===== 统计辅助方法 =====
  private categoryAmount(index: number): number {
    const n: number = Number(this.amounts[index]);
    return n > 0 ? n : 0;
  }

  private categoryPercent(index: number): number {
    const total: number = this.totalSpent();
    if (total <= 0) {
      return 0;
    }
    return (this.categoryAmount(index) / total) * 100;
  }

  private percentText(index: number): string {
    return this.categoryPercent(index).toFixed(1) + '%';
  }

  private maxCategoryIndex(): number {
    let max: number = 0;
    let idx: number = -1;
    for (let i = 0; i < this.amounts.length; i++) {
      const n: number = Number(this.amounts[i]);
      if (n > max) {
        max = n;
        idx = i;
      }
    }
    return idx;
  }

  private updateAmount(index: number, value: string): void {
    const next: string[] = this.amounts.slice();
    next[index] = value;
    this.amounts = next;
    this.drawPie();
  }

  // 已支出合计
  private totalSpent(): number {
    let sum: number = 0;
    for (let i = 0; i < this.amounts.length; i++) {
      const n: number = Number(this.amounts[i]);
      if (n > 0) {
        sum += n;
      }
    }
    return sum;
  }

  // 剩余（负数 = 超支）
  private remaining(): number {
    return Number(this.totalBudget) - this.totalSpent();
  }

  private progressPercent(): number {
    const budget: number = Number(this.totalBudget);
    if (budget <= 0) {
      return 0;
    }
    const pct: number = (this.totalSpent() / budget) * 100;
    return pct > 100 ? 100 : pct;
  }

  private moneyText(value: number): string {
    return value.toFixed(2);
  }

  // 保存录入
  async save(): Promise<void> {
    if (this.totalBudget.trim() === '') {
      promptAction.showToast({ message: '请先输入总预算' });
      return;
    }
    const rows: number = await this.db.saveBudget(this.planId, this.totalBudget.trim(), this.amounts);
    if (rows >= 0) {
      promptAction.showToast({ message: '预算已保存' });
    } else {
      promptAction.showToast({ message: '保存失败，请重试' });
    }
  }

  // 清空
  async clear(): Promise<void> {
    await this.db.clearBudget(this.planId);
    this.totalBudget = '';
    this.amounts = ['', '', '', '', '', ''];
    this.drawPie();
    promptAction.showToast({ message: '预算已清空' });
  }

  build() {
    Column() {
      if (this.showHeader) {
        CommonHeader({ title: '旅行预算' })
      }

      Scroll() {
        Column() {
          // ===== 总览卡片 =====
          Column() {
            Text('预算总览')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Color.White)

            Row() {
              Text('总预算 ¥')
                .fontSize(AppStyle.SUB_SIZE)
                .fontColor('#E8F0FF')
              TextInput({ placeholder: '输入总预算', text: this.totalBudget })
                .type(InputType.Number)
                .fontColor(Color.White)
                .placeholderColor('#BBDDFF')
                .backgroundColor('#22FFFFFF')
                .borderRadius(8)
                .layoutWeight(1)
                .margin({ left: 8 })
                .onChange((v: string) => { this.totalBudget = v; })
            }
            .width('100%')
            .margin({ top: 16 })

            Row() {
              Column() {
                Text('¥ ' + this.moneyText(this.totalSpent()))
                  .fontSize(22)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.White)
                Text('已支出')
                  .fontSize(12)
                  .fontColor('#E8F0FF')
                  .margin({ top: 4 })
              }
              .layoutWeight(1)

              Column() {
                Text('¥ ' + this.moneyText(this.remaining()))
                  .fontSize(22)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.remaining() < 0 ? '#FFB4A2' : Color.White)
                Text(this.remaining() < 0 ? '已超支' : '剩余')
                  .fontSize(12)
                  .fontColor('#E8F0FF')
                  .margin({ top: 4 })
              }
              .layoutWeight(1)
            }
            .width('100%')
            .margin({ top: 18 })

            Column() {
              Row()
                .width(this.progressPercent().toString() + '%')
                .height('100%')
                .backgroundColor(this.remaining() < 0 ? '#FFB4A2' : Color.White)
                .borderRadius(4)
            }
            .width('100%')
            .height(8)
            .backgroundColor('#44FFFFFF')
            .borderRadius(4)
            .margin({ top: 18 })
          }
          .width('100%')
          .padding(20)
          .borderRadius(16)
          .linearGradient({
            angle: 135,
            colors: [['#40A0FF', 0], ['#0A59F7', 1]]
          })
          .margin({ bottom: 24 })

          // ===== 分类统计 · 饼图 =====
          Column() {
            Text('分类统计')
              .fontSize(AppStyle.BODY_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .alignSelf(ItemAlign.Start)

            Stack() {
              Canvas(this.pieContext)
                .width(200)
                .height(200)
                .onReady(() => {
                  this.pieReady = true;
                  this.drawPie();
                })

              Column() {
                Text('¥ ' + this.moneyText(this.totalSpent()))
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.text_primary'))
                Text('总支出')
                  .fontSize(11)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: 2 })
              }
              .width(96)
              .height(96)
              .borderRadius(48)
              .backgroundColor($r('app.color.bg_card'))
              .justifyContent(FlexAlign.Center)
              .alignItems(HorizontalAlign.Center)
            }
            .width(200)
            .height(200)
            .margin({ top: 12 })

            ForEach(CATEGORIES, (cat: BudgetCategory, index: number) => {
              Row() {
                Column()
                  .width(10)
                  .height(10)
                  .borderRadius(5)
                  .backgroundColor(cat.pieColor)

                Text(cat.name)
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_primary'))
                  .margin({ left: 8 })
                  .layoutWeight(1)

                if (this.maxCategoryIndex() === index) {
                  Text('最高')
                    .fontSize(10)
                    .fontColor(Color.White)
                    .backgroundColor('#FF7043')
                    .borderRadius(8)
                    .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                    .margin({ right: 8 })
                }

                Text('¥ ' + this.moneyText(this.categoryAmount(index)))
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_primary'))

                Text(this.percentText(index))
                  .fontSize(12)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(cat.pieColor)
                  .width(52)
                  .textAlign(TextAlign.End)
                  .margin({ left: 8 })
              }
              .width('100%')
              .padding({ top: 6, bottom: 6 })
            }, (cat: BudgetCategory) => cat.key)
          }
          .width('100%')
          .padding(16)
          .backgroundColor($r('app.color.bg_card'))
          .borderRadius(12)
          .margin({ bottom: 24 })

          // ===== 分类输入区 =====
          Text('分类支出')
            .fontSize(AppStyle.BODY_SIZE)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .margin({ bottom: 12 })

          ForEach(CATEGORIES, (cat: BudgetCategory, index: number) => {
            Row() {
              Column() {
                Text(cat.icon)
                  .fontSize(22)
              }
              .width(44)
              .height(44)
              .borderRadius(22)
              .backgroundColor(cat.color)
              .justifyContent(FlexAlign.Center)

              Text(cat.name)
                .fontSize(AppStyle.BODY_SIZE)
                .fontColor($r('app.color.text_primary'))
                .width(64)
                .margin({ left: 12 })

              Text('¥')
                .fontSize(AppStyle.SUB_SIZE)
                .fontColor($r('app.color.text_secondary'))

              TextInput({ placeholder: '0.00', text: this.amounts[index] })
                .type(InputType.Number)
                .fontSize(AppStyle.BODY_SIZE)
                .backgroundColor($r('app.color.bg_page'))
                .borderRadius(8)
                .layoutWeight(1)
                .margin({ left: 6 })
                .onChange((v: string) => { this.updateAmount(index, v); })
            }
            .width('100%')
            .padding(14)
            .backgroundColor($r('app.color.bg_card'))
            .borderRadius(12)
            .margin({ bottom: 10 })
          }, (cat: BudgetCategory) => cat.key)

          // ===== 合计卡片 =====
          Row() {
            Text('支出合计')
              .fontSize(AppStyle.BODY_SIZE)
              .fontColor($r('app.color.text_primary'))
            Blank()
            Text('¥ ' + this.moneyText(this.totalSpent()))
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.theme_primary'))
          }
          .width('100%')
          .padding(18)
          .backgroundColor($r('app.color.bg_card'))
          .borderRadius(12)
          .margin({ top: 6, bottom: 16 })

          // ===== 保存 / 清空 =====
          Row({ space: 12 }) {
            Button('清空')
              .layoutWeight(1)
              .backgroundColor($r('app.color.text_secondary'))
              .onClick(() => { this.clear(); })
            Button('保存预算')
              .layoutWeight(2)
              .backgroundColor($r('app.color.theme_primary'))
              .onClick(() => { this.save(); })
          }
          .width('100%')
          .margin({ bottom: 24 })
        }
        .width('100%')
        .padding({
          left: AppStyle.PAGE_PADDING,
          right: AppStyle.PAGE_PADDING,
          top: 16,
          bottom: 24
        })
      }
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg_page'))
  }
}
