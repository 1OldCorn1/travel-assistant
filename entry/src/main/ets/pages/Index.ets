import { PlanPage } from './components/PlanPage';
import { RoutePage } from './components/RoutePage';
import { BudgetPage } from './components/BudgetPage';
import { PackingPage } from './components/PackingPage';

@Entry
@Component
struct Index {
  @State currentTabIndex: number = 0;

  build() {
    Tabs({ index: this.currentTabIndex }) {
      TabContent() {
        PlanPage();
      }
      .tabBar(this.TabItemBuilder('计划', 0, '🗓️', this.currentTabIndex));

      TabContent() {
        RoutePage();
      }
      .tabBar(this.TabItemBuilder('路线', 1, '🗺️', this.currentTabIndex));

      TabContent() {
        BudgetPage();
      }
      .tabBar(this.TabItemBuilder('预算', 2, '💰', this.currentTabIndex));

      TabContent() {
        PackingPage();
      }
      .tabBar(this.TabItemBuilder('行李', 3, '🧳', this.currentTabIndex));
    }
    .barPosition(BarPosition.End)
    .onChange((index: number) => {
      this.currentTabIndex = index;
    })
    .width('100%')
    .height('100%')
    .animationDuration(0)
  }

  @Builder
  TabItemBuilder(title: string, index: number, icon: string, current: number) {
    Column() {
      Text(icon)
        .fontSize(22)
        .height(28)
      Text(title)
        .fontSize(12)
        .fontColor(current === index ? '#0A59F7' : '#909090')
        .margin({ top: 2 })
    }
    .width('100%')
    .height(60)
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#FFFFFF')
  }
}
