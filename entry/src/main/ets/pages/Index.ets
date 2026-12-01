import { HomePage } from './components/HomePage';
import { PlanPage } from './components/PlanPage';
import { RoutePage } from './components/RoutePage';
import { BudgetPage } from './components/BudgetPage';
import { PackingPage } from './components/PackingPage';
import { AppStyle } from '../common/AppStyle';

@Entry
@Component
struct Index {
  @State currentTabIndex: number = 0;

  build() {
    Tabs({ index: this.currentTabIndex }) {
      TabContent() {
        HomePage({
          onNavigate: (index: number) => {
            this.currentTabIndex = index;
          }
        });
      }
      .tabBar(this.TabItemBuilder('首页', 0, '🏠', this.currentTabIndex));

      TabContent() {
        PlanPage();
      }
      .tabBar(this.TabItemBuilder('计划', 1, '🗓️', this.currentTabIndex));

      TabContent() {
        RoutePage();
      }
      .tabBar(this.TabItemBuilder('路线', 2, '🗺️', this.currentTabIndex));

      TabContent() {
        BudgetPage();
      }
      .tabBar(this.TabItemBuilder('预算', 3, '💰', this.currentTabIndex));

      TabContent() {
        PackingPage();
      }
      .tabBar(this.TabItemBuilder('行李', 4, '🧳', this.currentTabIndex));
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
        .fontSize(AppStyle.TAB_ICON_SIZE)
        .height(28)
      Text(title)
        .fontSize(AppStyle.TAB_TEXT_SIZE)
        .fontColor(current === index
          ? $r('app.color.theme_primary')
          : $r('app.color.text_secondary'))
        .margin({ top: 2 })
    }
    .width('100%')
    .height(AppStyle.TAB_HEIGHT)
    .justifyContent(FlexAlign.Center)
    .backgroundColor($r('app.color.bg_card'))
    .border({ width: { top: 1 }, color: $r('app.color.divider') })
  }
}
