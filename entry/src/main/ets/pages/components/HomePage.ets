import { promptAction, router } from '@kit.ArkUI';
import { common } from '@kit.AbilityKit';
import { PlanDatabase, PlanItem, DayPlan, PlanInput } from '../../common/PlanDatabase';

interface FeatureItem {
  icon: string
  title: string
  desc: string
  target: number
}

interface DestinationPlan {
  day: string
  title: string
  spots: string
}

interface DestinationItem {
  name: string
  desc: string
  tag: string
  emoji: string
  color: string
  days: number
  season: string
  plans: DestinationPlan[]
}

@Component
export struct HomePage {
  onNavigate: (target: number) => void = () => {}

  @State showDestDialog: boolean = false
  @State selectedDest: DestinationItem | undefined = undefined

  private planDb: PlanDatabase = PlanDatabase.getInstance();

  private features: FeatureItem[] = [
    {
      icon: '🗓️',
      title: '旅行计划',
      desc: '创建行程安排',
      target: 1
    },
    {
      icon: '🗺️',
      title: '路线查看',
      desc: '规划出行路径',
      target: 2
    }
  ]

  private destinations: DestinationItem[] = [
    {
      name: '海南三亚',
      desc: '阳光、沙滩和海岛假期，适合放松身心。',
      tag: '海岛度假',
      emoji: '🏖️',
      color: '#DFF3FF',
      days: 4,
      season: '10月 - 次年4月',
      plans: [
        { day: '第1天', title: '抵达 · 亚龙湾', spots: '抵达凤凰机场 → 入住亚龙湾 → 亚龙湾沙滩漫步看海' },
        { day: '第2天', title: '蜈支洲岛一日游', spots: '乘船上岛 → 浮潜体验 → 情人桥 → 海边日落' },
        { day: '第3天', title: '南山 · 天涯海角', spots: '南山文化旅游区 → 海上观音 → 天涯海角' },
        { day: '第4天', title: '免税购物 · 返程', spots: '国际免税城 → 第一市场吃海鲜 → 返程' }
      ]
    },
    {
      name: '云南大理',
      desc: '苍山洱海与古城街巷，适合慢节奏旅行。',
      tag: '慢旅行',
      emoji: '⛰️',
      color: '#E8F5E9',
      days: 4,
      season: '3-5月 / 9-11月',
      plans: [
        { day: '第1天', title: '抵达 · 大理古城', spots: '抵达大理站 → 入住古城 → 洋人街夜游' },
        { day: '第2天', title: '洱海环湖', spots: '生态廊道骑行 → 双廊古镇 → 喜洲粑粑' },
        { day: '第3天', title: '苍山 · 三塔', spots: '苍山索道 → 崇圣寺三塔 → 古城闲逛' },
        { day: '第4天', title: '艺术区 · 返程', spots: '床单厂艺术区 → 买伴手礼 → 返程' }
      ]
    },
    {
      name: '福建厦门',
      desc: '海边城市与文艺街区，适合周末短途游。',
      tag: '城市漫游',
      emoji: '🌊',
      color: '#EDE7F6',
      days: 3,
      season: '3-5月 / 10-12月',
      plans: [
        { day: '第1天', title: '抵达 · 中山路', spots: '抵达厦门北站 → 入住中山路 → 八市夜市' },
        { day: '第2天', title: '鼓浪屿一日游', spots: '轮渡上岛 → 日光岩 → 菽庄花园 → 返程' },
        { day: '第3天', title: '环岛路 · 返程', spots: '环岛路骑行 → 曾厝垵 → 沙茶面 → 返程' }
      ]
    },
    {
      name: '四川成都',
      desc: '美食、熊猫和悠闲生活，适合深度体验。',
      tag: '美食之旅',
      emoji: '🐼',
      color: '#FFF3E0',
      days: 4,
      season: '3-6月 / 9-11月',
      plans: [
        { day: '第1天', title: '抵达 · 春熙路', spots: '抵达双流机场 → 入住春熙路 → 太古里' },
        { day: '第2天', title: '熊猫 · 锦里', spots: '大熊猫繁育基地 → 宽窄巷子 → 锦里夜景' },
        { day: '第3天', title: '都江堰 · 青城山', spots: '都江堰景区 → 青城山 → 晚上吃火锅' },
        { day: '第4天', title: '武侯祠 · 返程', spots: '武侯祠 → 人民公园喝茶 → 返程' }
      ]
    }
  ]

  @Builder
  Header() {
    Stack({ alignContent: Alignment.TopStart }) {
      Circle()
        .width(180)
        .height(180)
        .fill('#22FFFFFF')
        .offset({ x: 235, y: -70 })

      Circle()
        .width(110)
        .height(110)
        .fill('#22FFFFFF')
        .offset({ x: 145, y: 78 })

      Column() {
        Text('旅游小助手')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')

        Text('把每一次出行，安排得明明白白')
          .fontSize(13)
          .fontColor('#E8F1FF')
          .margin({ top: 6 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height(150)
    .padding({ left: 20, right: 20, top: 24 })
    .backgroundColor('#0A59F7')
    .borderRadius(24)
    .clip(true)
  }

  @Builder
  SectionTitle(title: string, sub: string) {
    Row() {
      Text(title)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor('#182B49')

      Blank()

      Text(sub)
        .fontSize(12)
        .fontColor('#8A94A6')
    }
    .width('100%')
    .margin({ top: 22, bottom: 12 })
  }

  @Builder
  FeatureCard(item: FeatureItem) {
    Column() {
      Row() {
        Text(item.icon)
          .fontSize(28)

        Blank()

        Text('›')
          .fontSize(22)
          .fontColor('#A8B6CC')
      }
      .width('100%')

      Text(item.title)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor('#182B49')
        .margin({ top: 12 })

      Text(item.desc)
        .fontSize(12)
        .fontColor('#6B7A90')
        .margin({ top: 6 })
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('47%')
    .height(118)
    .padding(16)
    .margin({ bottom: 12 })
    .backgroundColor('#FFFFFF')
    .borderRadius(18)
    .shadow({ radius: 12, color: '#140A59F7', offsetX: 0, offsetY: 4 })
    .onClick(() => {
      this.goFeature(item)
    })
  }

  @Builder
  DestinationCard(item: DestinationItem) {
    Row({ space: 14 }) {
      Stack() {
        Text(item.emoji)
          .fontSize(34)
      }
      .width(68)
      .height(68)
      .borderRadius(16)
      .backgroundColor(item.color)

      Column() {
        Row() {
          Text(item.name)
            .fontSize(15)
            .fontWeight(FontWeight.Bold)
            .fontColor('#182B49')

          Blank()

          Text(item.tag)
            .fontSize(11)
            .fontColor('#0A59F7')
            .backgroundColor('#EAF2FF')
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .borderRadius(10)
        }
        .width('100%')

        Text(item.desc)
          .fontSize(12)
          .fontColor('#6B7A90')
          .margin({ top: 8 })
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding(14)
    .margin({ bottom: 12 })
    .backgroundColor('#FFFFFF')
    .borderRadius(18)
    .shadow({ radius: 12, color: '#120A59F7', offsetX: 0, offsetY: 4 })
    .onClick(() => {
      this.selectedDest = item
      this.showDestDialog = true
    })
  }

  @Builder
  DestDialogContent(item: DestinationItem) {
    Column() {
      Column() {
        Row() {
          Stack() {
            Text(item.emoji)
              .fontSize(32)
          }
          .width(56)
          .height(56)
          .borderRadius(14)
          .backgroundColor(item.color)

          Column() {
            Text(item.name)
              .fontSize(19)
              .fontWeight(FontWeight.Bold)
              .fontColor('#182B49')
            Text(item.tag)
              .fontSize(12)
              .fontColor('#0A59F7')
              .margin({ top: 4 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Start)
          .margin({ left: 12 })

          Text('✕')
            .fontSize(18)
            .fontColor('#8A94A6')
            .onClick(() => {
              this.showDestDialog = false
            })
        }
        .width('100%')

        Text(item.desc)
          .fontSize(13)
          .fontColor('#6B7A90')
          .width('100%')
          .margin({ top: 12 })

        Row({ space: 10 }) {
          Text('🗓 建议 ' + item.days + ' 天')
            .fontSize(12)
            .fontColor('#0A59F7')
            .backgroundColor('#EAF2FF')
            .borderRadius(12)
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })

          Text('🌤 最佳 ' + item.season)
            .fontSize(12)
            .fontColor('#0A59F7')
            .backgroundColor('#EAF2FF')
            .borderRadius(12)
            .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        }
        .width('100%')
        .margin({ top: 10 })

        Text('推荐行程')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor('#182B49')
          .width('100%')
          .margin({ top: 18, bottom: 8 })

        Scroll() {
          Column() {
            ForEach(
              item.plans,
              (p: DestinationPlan) => {
                Row({ space: 12 }) {
                  Text(p.day)
                    .fontSize(12)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#FFFFFF')
                    .backgroundColor('#0A59F7')
                    .borderRadius(16)
                    .padding({ left: 10, right: 10, top: 4, bottom: 4 })

                  Column() {
                    Text(p.title)
                      .fontSize(14)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#182B49')
                    Text(p.spots)
                      .fontSize(12)
                      .fontColor('#6B7A90')
                      .margin({ top: 4 })
                      .lineHeight(18)
                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                }
                .width('100%')
                .padding(12)
                .backgroundColor('#F5F9FF')
                .borderRadius(14)
                .margin({ bottom: 10 })
              },
              (p: DestinationPlan) => p.day
            )
          }
          .width('100%')
        }
        .width('100%')
        .height(240)
        .scrollBar(BarState.Off)

        Row({ space: 12 }) {
          Button('关闭')
            .layoutWeight(1)
            .height(42)
            .fontSize(15)
            .backgroundColor('#EAF2FF')
            .fontColor('#0A59F7')
            .onClick(() => {
              this.showDestDialog = false
            })

          Button('去制定计划')
            .layoutWeight(1)
            .height(42)
            .fontSize(15)
            .backgroundColor('#0A59F7')
            .fontColor('#FFFFFF')
            .onClick(() => {
              this.importAsPlan(item)
            })
        }
        .width('100%')
        .margin({ top: 16 })
      }
      .width('86%')
      .padding(20)
      .backgroundColor('#FFFFFF')
      .borderRadius(20)
      .shadow({ radius: 24, color: '#330A59F7', offsetX: 0, offsetY: 10 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#99000000')
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      this.showDestDialog = false
    })
  }

  private goFeature(item: FeatureItem): void {
    this.onNavigate(item.target)
  }

  private formatDate(d: Date): string {
    const y: number = d.getFullYear();
    const m: number = d.getMonth() + 1;
    const day: number = d.getDate();
    const mm: string = m < 10 ? '0' + m : m.toString();
    const dd: string = day < 10 ? '0' + day : day.toString();
    return `${y}-${mm}-${dd}`;
  }

  private addDays(dateStr: string, n: number): string {
    const parts: string[] = dateStr.split('-');
    const y: number = Number(parts[0]);
    const m: number = Number(parts[1]);
    const d: number = Number(parts[2]);
    const dt: Date = new Date(y, m - 1, d + n);
    return this.formatDate(dt);
  }

  // 把推荐目的地写成一个新行程，并跳到详情页
  async importAsPlan(item: DestinationItem): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await this.planDb.init(context);

    const start: string = this.formatDate(new Date());      // 今天出发
    const end: string = this.addDays(start, item.days - 1); // 按建议天数算返回日

    const days: DayPlan[] = [];
    for (let i = 0; i < item.plans.length; i++) {
      const p: DestinationPlan = item.plans[i];
      days.push({
        date: this.addDays(start, i),
        content: p.title + '：' + p.spots
      });
    }
    while (days.length < item.days) {
      days.push({ date: this.addDays(start, days.length), content: '' });
    }

    const input: PlanInput = {
      title: item.name + item.days + '天推荐行程',
      destination: item.name,
      startDate: start,
      endDate: end,
      daysJson: JSON.stringify(days),
      note: item.desc + '（由推荐目的地一键导入，可自由修改）'
    };

    const rowId: number = await this.planDb.addPlan(input);
    if (rowId < 0) {
      promptAction.showToast({ message: '导入失败，请重试' });
      return;
    }

    // 通知计划页刷新：数据已写入，切到"计划"Tab 时列表就是最新的
    AppStorage.setOrCreate<number>('planListVersion',
      (AppStorage.get<number>('planListVersion') ?? 0) + 1);

    // 关键修复：不手写 PlanItem（字段对不上会编译报错）
    // 用 queryAll 回读刚写入的那条，拿到数据库里的真实对象
    const allPlans: PlanItem[] = await this.planDb.queryAll();
    let newPlan: PlanItem | null = null;
    for (let i = 0; i < allPlans.length; i++) {
      if (allPlans[i].id === rowId) {
        newPlan = allPlans[i];
        break;
      }
    }

    this.showDestDialog = false;
    if (newPlan === null) {
      promptAction.showToast({ message: '已导入行程，请到计划页查看' });
      return;
    }

    promptAction.showToast({ message: '已导入行程：' + item.name });
    router.pushUrl({
      url: 'pages/PlanDetailPage',
      params: { plan: newPlan }
    });
  }

  build() {
    Stack() {
      Scroll() {
        Column() {
          this.Header()

          Column() {
            Row() {
              Column() {
                Text('探索你的下一段旅程')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#182B49')

                Text('从计划到路线，把出行安排得更轻松')
                  .fontSize(12)
                  .fontColor('#8A94A6')
                  .margin({ top: 5 })
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Text('TRAVEL')
                .fontSize(12)
                .fontWeight(FontWeight.Bold)
                .fontColor('#0A59F7')
            }
            .width('100%')
            .margin({ top: 20 })

            this.SectionTitle('功能入口', '常用功能')

            Flex({
              wrap: FlexWrap.Wrap,
              justifyContent: FlexAlign.SpaceBetween
            }) {
              ForEach(
                this.features,
                (item: FeatureItem) => {
                  this.FeatureCard(item)
                },
                (item: FeatureItem) => item.title
              )
            }
            .width('100%')

            this.SectionTitle('推荐目的地', '点击查看详情')

            ForEach(
              this.destinations,
              (item: DestinationItem) => {
                this.DestinationCard(item)
              },
              (item: DestinationItem) => item.name
            )
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 0, bottom: 28 })
        }
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .scrollBar(BarState.Off)
      .backgroundColor('#F5F9FF')

      if (this.showDestDialog && this.selectedDest !== undefined) {
        this.DestDialogContent(this.selectedDest)
      }
    }
    .width('100%')
    .height('100%')
  }
}
