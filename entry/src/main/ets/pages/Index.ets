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
      .tabBar(this.TabItemBuilder('首页', 0, '🏠'));

      TabContent() {
        PlanPage();
      }
      .tabBar(this.TabItemBuilder('计划', 1, '🗓️'));

      TabContent() {
        RoutePage();
      }
      .tabBar(this.TabItemBuilder('路线', 2, '🗺️'));

      TabContent() {
        BudgetPage();
      }
      .tabBar(this.TabItemBuilder('预算', 3, '💰'));

      TabContent() {
        PackingPage();
      }
      .tabBar(this.TabItemBuilder('行李', 4, '🧳'));
    }
    .barPosition(BarPosition.End)
    .onChange((index: number) => {
      this.currentTabIndex = index;
    })
    .width('100%')
    .height('100%')
    // 【改】原来是 animationDuration(0)，现在打开切换动画
    .animationDuration(AppStyle.DURATION_NORMAL)
    .animationMode(AnimationMode.CONTENT_FIRST)
  }

  @Builder
  TabItemBuilder(title: string, index: number, icon: string) {
    Column() {
      Text(icon)
        .fontSize(AppStyle.TAB_ICON_SIZE)
        .height(28)
      Text(title)
        .fontSize(AppStyle.TAB_TEXT_SIZE)
        // 关键：直接读 @State，状态变化会触发 Builder 重建
        .fontColor(this.currentTabIndex === index
          ? $r('app.color.theme_primary')
          : $r('app.color.text_secondary'))
        // 【新增】选中变蓝有 180ms 渐变，不再硬跳
        .animation({ duration: AppStyle.DURATION_FAST, curve: Curve.EaseOut })
        .margin({ top: AppStyle.SPACE_XS })
    }
    .width('100%')
    .height(AppStyle.TAB_HEIGHT)
    .justifyContent(FlexAlign.Center)
    .backgroundColor($r('app.color.bg_card'))
    .border({ width: { top: 1 }, color: $r('app.color.divider') })
  }
}
