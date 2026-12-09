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
}

const CATEGORIES: BudgetCategory[] = [
  { key: 'transport', icon: '🚗', name: '交通', color: '#E3F2FD' },
  { key: 'hotel',    icon: '🏨', name: '住宿', color: '#E8F5E9' },
  { key: 'food',     icon: '🍜', name: '餐饮', color: '#FFF3E0' },
  { key: 'ticket',   icon: '🎫', name: '门票', color: '#F3E5F5' },
  { key: 'shopping', icon: '🛍️', name: '购物', color: '#E1F5FE' },
  { key: 'other',    icon: '📦', name: '其他', color: '#F5F5F5' }
];

@Component
export struct BudgetPage {
  @State totalBudget: string = '';
  @State amounts: string[] = ['', '', '', '', '', ''];
  @State isLoading: boolean = true;

  private db: BudgetDatabase = BudgetDatabase.getInstance();

  async aboutToAppear(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await this.db.init(context);
    // 读库回填：上次录入的数据重新显示出来
    const saved: BudgetItem | null = await this.db.queryBudget();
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
  }

  private updateAmount(index: number, value: string): void {
    const next: string[] = this.amounts.slice();
    next[index] = value;
    this.amounts = next;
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
    const rows: number = await this.db.saveBudget(this.totalBudget.trim(), this.amounts);
    if (rows >= 0) {
      promptAction.showToast({ message: '预算已保存' });
    } else {
      promptAction.showToast({ message: '保存失败，请重试' });
    }
  }

  // 清空
  async clear(): Promise<void> {
    await this.db.clearBudget();
    this.totalBudget = '';
    this.amounts = ['', '', '', '', '', ''];
    promptAction.showToast({ message: '预算已清空' });
  }

  build() {
    Column() {
      CommonHeader({ title: '旅行预算' })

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
                .backgroundColor('#ffffff22')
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
                  .fontColor(this.remaining() < 0 ? '#FFD54F' : Color.White)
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
                .backgroundColor(this.remaining() < 0 ? '#FFD54F' : Color.White)
                .borderRadius(4)
            }
            .width('100%')
            .height(8)
            .backgroundColor('#ffffff44')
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

          // ===== 【新增】保存 / 清空 =====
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
