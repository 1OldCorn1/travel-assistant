import { CommonHeader } from '../../common/CommonHeader';
import { AppStyle } from '../../common/AppStyle';
import { BudgetDatabase, BudgetItem } from '../../common/BudgetDatabase';
import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';

interface BudgetCategory {
  key: string;
  icon: string;
  name: string;
  color: string;
  barColor: string;
}

const CATEGORIES: BudgetCategory[] = [
  { key: 'transport', icon: '🚗', name: '交通', color: '#E3F2FD', barColor: '#2196F3' },
  { key: 'hotel',    icon: '🏨', name: '住宿', color: '#E8F5E9', barColor: '#4CAF50' },
  { key: 'food',     icon: '🍜', name: '餐饮', color: '#FFF3E0', barColor: '#FF9800' },
  { key: 'ticket',   icon: '🎫', name: '门票', color: '#F3E5F5', barColor: '#9C27B0' },
  { key: 'shopping', icon: '🛍️', name: '购物', color: '#E1F5FE', barColor: '#00BCD4' },
  { key: 'other',    icon: '📦', name: '其他', color: '#F5F5F5', barColor: '#9E9E9E' }
];

@Component
export struct BudgetPage {
  @State totalBudget: string = '';
  @State amounts: string[] = ['', '', '', '', '', ''];
  @State isLoading: boolean = true;
  @State showClearConfirm: boolean = false;  // 清空二次确认弹窗

  private db: BudgetDatabase = BudgetDatabase.getInstance();

  async aboutToAppear(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await this.db.init(context);
    const saved: BudgetItem | null = await this.db.queryBudget();
    if (saved !== null) {
      // 回填时也规范化，兼容旧数据可能的多位小数
      this.totalBudget = this.normalizeMoney(saved.totalBudget);
      const next: string[] = this.amounts.slice();
      next[0] = this.normalizeMoney(saved.transport);
      next[1] = this.normalizeMoney(saved.hotel);
      next[2] = this.normalizeMoney(saved.food);
      next[3] = this.normalizeMoney(saved.ticket);
      next[4] = this.normalizeMoney(saved.shopping);
      next[5] = this.normalizeMoney(saved.other);
      this.amounts = next;
    }
    this.isLoading = false;
  }

  // ===== 【新增】输入规范化：只留数字和一个小数点，小数最多两位 =====
  private normalizeMoney(value: string): string {
    let out: string = '';
    let dotCount: number = 0;
    let decimalDigits: number = 0;
    for (let i = 0; i < value.length; i++) {
      const ch: string = value.charAt(i);
      if (ch >= '0' && ch <= '9') {
        if (dotCount > 0 && decimalDigits >= 2) {
          continue;   // 小数点后最多两位
        }
        out = out + ch;
        if (dotCount > 0) {
          decimalDigits++;
        }
      } else if (ch === '.' && dotCount === 0) {
        out = out + '.';   // 只保留第一个小数点，结尾的点先留着方便继续输入
        dotCount = 1;
      }
    }
    return out;
  }

  // ===== 【新增】元字符串 → 整数分（避开浮点误差的核心）=====
  private toCents(value: string): number {
    if (value === '' || value === '.') {
      return 0;
    }
    const n: number = Number(value);
    if (n > 0 && n < 1e12) {
      return Math.round(n * 100);
    }
    return 0;   // NaN、负数、非法值都当 0
  }

  // ===== 全部基于「整数分」计算 =====
  private totalCents(): number {
    let sum: number = 0;
    for (let i = 0; i < this.amounts.length; i++) {
      sum += this.toCents(this.amounts[i]);
    }
    return sum;
  }

  private budgetCents(): number {
    return this.toCents(this.totalBudget);
  }

  private remainingCents(): number {
    return this.budgetCents() - this.totalCents();   // 负数 = 超支
  }

  private categoryCents(index: number): number {
    return this.toCents(this.amounts[index]);
  }

  private progressPercent(): number {
    const budget: number = this.budgetCents();
    if (budget <= 0) {
      return 0;
    }
    const pct: number = (this.totalCents() / budget) * 100;
    return pct > 100 ? 100 : pct;
  }

  private categoryPercent(index: number): number {
    const total: number = this.totalCents();
    if (total <= 0) {
      return 0;
    }
    return (this.categoryCents(index) / total) * 100;
  }

  private percentText(index: number): string {
    return this.categoryPercent(index).toFixed(1) + '%';
  }

  private maxCategoryIndex(): number {
    let max: number = 0;
    let idx: number = -1;
    for (let i = 0; i < this.amounts.length; i++) {
      const cents: number = this.toCents(this.amounts[i]);
      if (cents > max) {
        max = cents;
        idx = i;
      }
    }
    return idx;
  }

  // 分 → 元，统一显示两位小数
  private moneyText(cents: number): string {
    return (cents / 100).toFixed(2);
  }

  private updateAmount(index: number, value: string): void {
    const next: string[] = this.amounts.slice();
    next[index] = this.normalizeMoney(value);
    this.amounts = next;
  }

  async save(): Promise<void> {
    if (this.totalBudget.trim() === '') {
      promptAction.showToast({ message: '请先输入总预算' });
      return;
    }
    const rows: number = await this.db.saveBudget(this.totalBudget.trim(), this.amounts);
    if (rows > 0) {
      promptAction.showToast({ message: '预算已保存' });
    } else {
      promptAction.showToast({ message: '保存失败，请重试' });
    }
  }

  async clear(): Promise<void> {
    await this.db.clearBudget();
    this.totalBudget = '';
    this.amounts = ['', '', '', '', '', ''];
    this.showClearConfirm = false;   // 关掉确认框
    promptAction.showToast({ message: '预算已清空' });
  }

  build() {
    Stack() {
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
                .type(InputType.Normal)   // 全键盘 + normalizeMoney 过滤，支持小数
                .fontColor(Color.White)
                .placeholderColor('#BBDDFF')
                .backgroundColor('#22FFFFFF')
                .borderRadius(AppStyle.RADIUS_SM)
                .layoutWeight(1)
                .margin({ left: AppStyle.SPACE_SM })
                .onChange((v: string) => { this.totalBudget = this.normalizeMoney(v); })
            }
            .width('100%')
            .margin({ top: AppStyle.SPACE_LG })

            Row() {
              Column() {
                Text('¥ ' + this.moneyText(this.totalCents()))
                  .fontSize(22)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(Color.White)
                Text('已支出')
                  .fontSize(12)
                  .fontColor('#E8F0FF')
                  .margin({ top: AppStyle.SPACE_XS })
              }
              .layoutWeight(1)

              Column() {
                Text('¥ ' + this.moneyText(this.remainingCents()))
                  .fontSize(22)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(this.remainingCents() < 0 ? '#FFB4A2' : Color.White)
                Text(this.remainingCents() < 0 ? '已超支' : '剩余')
                  .fontSize(12)
                  .fontColor('#E8F0FF')
                  .margin({ top: AppStyle.SPACE_XS })
              }
              .layoutWeight(1)
            }
            .width('100%')
            .margin({ top: AppStyle.SPACE_LG })

            Column() {
              Row()
                .width(this.progressPercent().toString() + '%')
                .height('100%')
                .backgroundColor(this.remainingCents() < 0 ? '#FFB4A2' : Color.White)
                .borderRadius(AppStyle.RADIUS_XS)
                .animation({ duration: AppStyle.DURATION_PROGRESS, curve: Curve.EaseOut })
            }
            .width('100%')
            .height(8)
            .backgroundColor('#44FFFFFF')
            .borderRadius(AppStyle.RADIUS_XS)
            .margin({ top: AppStyle.SPACE_LG })
          }
          .width('100%')
          .padding(AppStyle.HERO_PADDING)
          .borderRadius(AppStyle.RADIUS_LG)
          .linearGradient({
            angle: 135,
            colors: [['#4C9DFF', 0], ['#0A59F7', 1]]
          })
          .margin({ bottom: AppStyle.SPACE_XXL })

          // ===== 分类统计展示（横向条形，保留不变）=====
          Column() {
            Text('分类统计')
              .fontSize(AppStyle.BODY_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))

            if (this.totalCents() <= 0) {
              Column() {
                Text('📊')
                  .fontSize(36)
                Text('还没有支出数据，在下方输入金额后自动生成统计')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: AppStyle.SPACE_SM })
              }
              .width('100%')
              .padding({ top: AppStyle.SPACE_XXL, bottom: AppStyle.SPACE_LG })
              .justifyContent(FlexAlign.Center)
            } else {
              ForEach(CATEGORIES, (cat: BudgetCategory, index: number) => {
                Column() {
                  Row() {
                    Column() {
                      Text(cat.icon)
                        .fontSize(18)
                    }
                    .width(32)
                    .height(32)
                    .borderRadius(AppStyle.RADIUS_PILL)
                    .backgroundColor(cat.color)
                    .justifyContent(FlexAlign.Center)

                    Text(cat.name)
                      .fontSize(AppStyle.SUB_SIZE)
                      .fontColor($r('app.color.text_primary'))
                      .margin({ left: AppStyle.SPACE_SM })

                    if (this.maxCategoryIndex() === index) {
                      Text('最高')
                        .fontSize(10)
                        .fontColor(Color.White)
                        .backgroundColor('#FF7043')
                        .borderRadius(AppStyle.RADIUS_SM)
                        .padding({ left: AppStyle.SPACE_SM, right: AppStyle.SPACE_SM, top: AppStyle.SPACE_XS, bottom: AppStyle.SPACE_XS })
                        .margin({ left: AppStyle.SPACE_SM })
                    }

                    Blank()

                    Text('¥ ' + this.moneyText(this.categoryCents(index)))
                      .fontSize(AppStyle.SUB_SIZE)
                      .fontColor($r('app.color.text_primary'))

                    Text(this.percentText(index))
                      .fontSize(12)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(cat.barColor)
                      .width(52)
                      .textAlign(TextAlign.End)
                      .margin({ left: AppStyle.SPACE_SM })
                  }
                  .width('100%')

                  Column() {
                    Row()
                      .width(this.categoryPercent(index).toString() + '%')
                      .height('100%')
                      .backgroundColor(cat.barColor)
                      .borderRadius(AppStyle.RADIUS_XS)
                      .animation({ duration: AppStyle.DURATION_PROGRESS, curve: Curve.EaseOut })
                  }
                  .width('100%')
                  .height(6)
                  .backgroundColor($r('app.color.bg_page'))
                  .borderRadius(AppStyle.RADIUS_XS)
                  .margin({ top: AppStyle.SPACE_SM })
                }
                .width('100%')
                .padding({ top: AppStyle.SPACE_MD, bottom: AppStyle.SPACE_MD })
              }, (cat: BudgetCategory) => cat.key)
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
          .margin({ bottom: AppStyle.SPACE_XXL })

          // ===== 分类输入区 =====
          Text('分类支出')
            .fontSize(AppStyle.BODY_SIZE)
            .fontWeight(FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .margin({ bottom: AppStyle.SPACE_MD })

          ForEach(CATEGORIES, (cat: BudgetCategory, index: number) => {
            Row() {
              Column() {
                Text(cat.icon)
                  .fontSize(22)
              }
              .width(44)
              .height(44)
              .borderRadius(AppStyle.RADIUS_PILL)
              .backgroundColor(cat.color)
              .justifyContent(FlexAlign.Center)

              Text(cat.name)
                .fontSize(AppStyle.BODY_SIZE)
                .fontColor($r('app.color.text_primary'))
                .width(64)
                .margin({ left: AppStyle.SPACE_MD })

              Text('¥')
                .fontSize(AppStyle.SUB_SIZE)
                .fontColor($r('app.color.text_secondary'))

              TextInput({ placeholder: '0.00', text: this.amounts[index] })
                .type(InputType.Normal)   // 全键盘 + normalizeMoney 过滤，支持小数
                .fontSize(AppStyle.BODY_SIZE)
                .backgroundColor($r('app.color.bg_page'))
                .borderRadius(AppStyle.RADIUS_SM)
                .layoutWeight(1)
                .margin({ left: AppStyle.SPACE_SM })
                .onChange((v: string) => { this.updateAmount(index, v); })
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
            .margin({ bottom: AppStyle.SPACE_SM })
          }, (cat: BudgetCategory) => cat.key)

          // ===== 合计卡片 =====
          Row() {
            Text('支出合计')
              .fontSize(AppStyle.BODY_SIZE)
              .fontColor($r('app.color.text_primary'))
            Blank()
            Text('¥ ' + this.moneyText(this.totalCents()))
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.theme_primary'))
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
          .margin({ top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_LG })

          // ===== 保存 / 清空 =====
          Row({ space: AppStyle.SPACE_MD }) {
            Button('清空')
              .layoutWeight(1)
              .backgroundColor($r('app.color.text_secondary'))
              .onClick(() => { this.showClearConfirm = true; })
            Button('保存预算')
              .layoutWeight(2)
              .backgroundColor($r('app.color.theme_primary'))
              .onClick(() => { this.save(); })
          }
          .width('100%')
          .margin({ bottom: AppStyle.SPACE_XXL })
        }
        .width('100%')
        .padding({
          left: AppStyle.PAGE_PADDING,
          right: AppStyle.PAGE_PADDING,
          top: AppStyle.SPACE_LG,
          bottom: AppStyle.SPACE_XXL
        })
      }
      .width('100%')
      .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.bg_page'))

      // ===== 清空确认弹窗 =====
      if (this.showClearConfirm) {
        Column() {
          Column() {
            Text('清空预算')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('确定要清空所有预算数据吗？删除后无法恢复。')
              .fontSize(AppStyle.BODY_SIZE)
              .fontColor($r('app.color.text_secondary'))
              .margin({ top: AppStyle.SPACE_MD })
            Row({ space: AppStyle.SPACE_MD }) {
              Button('取消')
                .layoutWeight(1)
                .backgroundColor($r('app.color.text_secondary'))
                .onClick(() => { this.showClearConfirm = false; })
              Button('清空')
                .layoutWeight(1)
                .backgroundColor('#E8684A')
                .onClick(() => { this.clear(); })
            }
            .width('100%')
            .margin({ top: AppStyle.SPACE_XL })
          }
          .width('80%')
          .padding(AppStyle.DIALOG_PADDING)
          .backgroundColor($r('app.color.bg_card'))
          .borderRadius(AppStyle.RADIUS_LG)
        }
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.mask'))
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
  }
}
