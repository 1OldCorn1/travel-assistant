import { HomePage } from './components/HomePage'
import { PlanPage } from './components/PlanPage'
import { RoutePage } from './components/RoutePage'

interface BottomTabItem {
  title: string
  icon: string
}

@Entry
@Component
struct Index {
  @State currentTabIndex: number = 0

  private tabs: BottomTabItem[] = [
    { title: '首页', icon: '🏠' },
    { title: '计划', icon: '🗓️' },
    { title: '路线', icon: '🗺️' }
  ]

  @Builder
  TabBuilder(item: BottomTabItem, index: number) {
    Column() {
      Text(item.icon)
        .fontSize(this.currentTabIndex === index ? 23 : 21)
        .opacity(this.currentTabIndex === index ? 1 : 0.55)

      Text(item.title)
        .fontSize(12)
        .fontWeight(this.currentTabIndex === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.currentTabIndex === index ? '#0A59F7' : '#8A94A6')
        .margin({ top: 3 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }

  build() {
    Column() {
      Tabs({ index: this.currentTabIndex }) {
        TabContent() {
          HomePage({
            onNavigate: (target: number) => {
              if (target >= 0 && target <= 2) {
                this.currentTabIndex = target
              }
            }
          })
        }
        .tabBar(this.TabBuilder(this.tabs[0], 0))

        TabContent() {
          PlanPage()
        }
        .tabBar(this.TabBuilder(this.tabs[1], 1))

        TabContent() {
          RoutePage()
        }
        .tabBar(this.TabBuilder(this.tabs[2], 2))
      }
      .width('100%')
      .layoutWeight(1)
      .barHeight(62)
      .onChange((index: number) => {
        this.currentTabIndex = index
      })
      .animation({ duration: 220, curve: Curve.EaseOut })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F9FF')
  }
}
