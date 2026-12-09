/**
 * 全局样式令牌：间距 / 圆角 / 动画时长
 * 颜色仍统一走 color.json，这里只放数值
 */
export class AppStyle {
  // 标题栏与字号
  static readonly HEADER_HEIGHT: number = 56;
  static readonly HEADER_HEIGHT_WITH_SUB: number = 68;
  static readonly TITLE_SIZE: number = 20;
  static readonly BODY_SIZE: number = 16;
  static readonly SUB_SIZE: number = 14;
  static readonly PLACEHOLDER_ICON_SIZE: number = 56;

  // 间距刻度（所有页面统一用这一套）
  static readonly SPACE_XS: number = 4;
  static readonly SPACE_SM: number = 8;
  static readonly SPACE_MD: number = 12;
  static readonly SPACE_LG: number = 16;
  static readonly SPACE_XL: number = 20;
  static readonly SPACE_XXL: number = 24;

  // 常用组合间距
  static readonly PAGE_PADDING: number = 20;   // SPACE_XL
  static readonly CARD_PADDING: number = 16;   // SPACE_LG
  static readonly HERO_PADDING: number = 20;   // 顶部渐变卡
  static readonly DIALOG_PADDING: number = 20; // 弹窗

  // 圆角刻度
  static readonly RADIUS_XS: number = 4;
  static readonly RADIUS_SM: number = 8;
  static readonly RADIUS_MD: number = 12;   // 普通卡片
  static readonly RADIUS_LG: number = 16;   // 渐变卡 / 弹窗
  static readonly RADIUS_PILL: number = 100; // 圆形图标 / 胶囊 chip

  // Tab
  static readonly TAB_HEIGHT: number = 60;
  static readonly TAB_ICON_SIZE: number = 22;
  static readonly TAB_TEXT_SIZE: number = 12;

  // 动画时长（毫秒）
  static readonly DURATION_FAST: number = 180;     // 颜色/按压反馈
  static readonly DURATION_NORMAL: number = 260;   // 卡片、弹窗、Tab
  static readonly DURATION_PAGE: number = 320;     // 页面转场
  static readonly DURATION_PROGRESS: number = 420; // 进度条
}
