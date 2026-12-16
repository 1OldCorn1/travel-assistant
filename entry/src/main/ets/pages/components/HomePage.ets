interface FeatureItem {
  icon: string
  title: string
  desc: string
  target: number
}

interface DestinationItem {
  name: string
  desc: string
  tag: string
  emoji: string
  color: string
}

@Component
export struct HomePage {
  onNavigate: (target: number) => void = () => {}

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
      color: '#DFF3FF'
    },
    {
      name: '云南大理',
      desc: '苍山洱海与古城街巷，适合慢节奏旅行。',
      tag: '慢旅行',
      emoji: '⛰️',
      color: '#E8F5E9'
    },
    {
      name: '福建厦门',
      desc: '海边城市与文艺街区，适合周末短途游。',
      tag: '城市漫游',
      emoji: '🌊',
      color: '#EDE7F6'
    },
    {
      name: '四川成都',
      desc: '美食、熊猫和悠闲生活，适合深度体验。',
      tag: '美食之旅',
      emoji: '🐼',
      color: '#FFF3E0'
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
    .shadow({
      radius: 12,
      color: '#140A59F7',
      offsetX: 0,
      offsetY: 4
    })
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
    .shadow({
      radius: 12,
      color: '#120A59F7',
      offsetX: 0,
      offsetY: 4
    })
  }

  private goFeature(item: FeatureItem): void {
    this.onNavigate(item.target)
  }

  build() {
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

          this.SectionTitle('推荐目的地', '灵感推荐')

          ForEach(
            this.destinations,
            (item: DestinationItem) => {
              this.DestinationCard(item)
            },
            (item: DestinationItem) => item.name
          )
        }
        .width('100%')
        .padding({
          left: 16,
          right: 16,
          top: 0,
          bottom: 28
        })
      }
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .backgroundColor('#F5F9FF')
  }
}
