import { router } from '@kit.ArkUI';

@Entry
@Component
struct SplashPage {
  @State isLogoVisible: boolean = false;
  @State isTitleVisible: boolean = false;
  @State isSloganVisible: boolean = false;
  @State progressWidth: number = 0;
  @State isLeaving: boolean = false;

  private timers: number[] = [];

  // 延时执行并登记，便于销毁时统一清理
  private later(fn: () => void, delay: number): void {
    const id: number = setTimeout(fn, delay);
    this.timers.push(id);
  }

  aboutToAppear(): void {
    // 分时序进场
    this.later(() => { this.progressWidth = 200; }, 300);      // 进度条开始走
    this.later(() => { this.isLogoVisible = true; }, 150);     // Logo 缩放淡入
    this.later(() => { this.isTitleVisible = true; }, 550);    // 应用名上移淡入
    this.later(() => { this.isSloganVisible = true; }, 950);   // 标语淡入
    // 整体淡出后替换到主页（replace 不会在返回栈留下启动页）
    this.later(() => { this.isLeaving = true; }, 2100);
    this.later(() => {
      router.replaceUrl({ url: 'pages/Index' });
    }, 2400);
  }

  aboutToDisappear(): void {
    for (let i = 0; i < this.timers.length; i++) {
      clearTimeout(this.timers[i]);
    }
    this.timers = [];
  }

  build() {
    Stack() {
      // ===== 蓝白渐变背景 =====
      Column()
        .width('100%')
        .height('100%')
        .linearGradient({
          angle: 135,
          colors: [['#4C9DFF', 0], ['#0A59F7', 1]]
        })

      // ===== 内容 =====
      Column() {
        // Logo：白色圆形卡片，缩放 + 旋转 + 淡入
        Column() {
          Text('🧳')
            .fontSize(56)
        }
        .width(120)
        .height(120)
        .borderRadius(60)
        .backgroundColor('#FFFFFF')
        .shadow({ radius: 24, color: '#22000000', offsetY: 8 })
        .justifyContent(FlexAlign.Center)
        .scale({
          x: this.isLogoVisible ? 1.0 : 0.4,
          y: this.isLogoVisible ? 1.0 : 0.4
        })
        .rotate({ angle: this.isLogoVisible ? 0 : -35 })
        .opacity(this.isLogoVisible ? 1 : 0)
        .animation({ duration: 650, curve: Curve.EaseOut })

        // 应用名：上移淡入
        Text('旅游小助手')
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .margin({ top: 28 })
          .opacity(this.isTitleVisible ? 1 : 0)
          .translate({ y: this.isTitleVisible ? 0 : 24 })
          .animation({ duration: 600, curve: Curve.EaseOut })

        // 标语：淡入
        Text('让每一段旅程，都值得期待')
          .fontSize(14)
          .fontColor('#E8F0FF')
          .margin({ top: 10 })
          .opacity(this.isSloganVisible ? 1 : 0)
          .translate({ y: this.isSloganVisible ? 0 : 16 })
          .animation({ duration: 600, curve: Curve.EaseOut, delay: 100 })

        // 底部进度条：宽度动画
        Column() {
          Column()
            .width(this.progressWidth)
            .height(4)
            .borderRadius(2)
            .backgroundColor('#FFFFFF')
            .animation({ duration: 1800, curve: Curve.EaseInOut })
        }
        .width(200)
        .height(4)
        .borderRadius(2)
        .backgroundColor('#33FFFFFF')
        .margin({ top: 90 })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .opacity(this.isLeaving ? 0 : 1)
    .animation({ duration: 300, curve: Curve.EaseIn })
  }
}
