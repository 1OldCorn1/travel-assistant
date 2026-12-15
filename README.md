# 旅游小助手 App（鸿蒙HarmonyOS）

## 项目简介
本项目是基于 HarmonyOS 开发的旅游辅助应用，面向出行人群，提供旅行计划管理、路线查看、旅行预算统计、行李清单管理功能，方便用户一站式规划出行安排。所有数据保存在本机数据库中，无需联网和后端服务。

## 功能模块
1. 旅行计划：新增、查看、修改、删除行程安排；录入出行日期、返回日期与每日安排，删除前有二次确认。
2. 旅行路线：展示规划的出行路线；支持新增、删除路线，点击查看详情（行程时间、全程距离、预计用时、交通方式、途径地点时间轴），支持日期时间选择与单位选择。
3. 旅行预算：记录开销，自动统计预算；6 类支出录入，实时计算总支出、剩余预算与超支提醒，按整数分计算并统一显示两位小数，支持保存、清空和分类占比统计。
4. 行李清单：行李物品勾选、新增、删除；按分类和「全部 / 待打包 / 已打包」筛选，分组展示，勾选与删除实时写入数据库。

此外，首页提供项目简介、功能入口卡片和推荐目的地展示；底部共 5 个 Tab：首页、计划、路线、预算、行李。

## 开发环境
- 开发工具：DevEco Studio
- 开发语言：ArkTS
- 系统：HarmonyOS
- 兼容 SDK：HarmonyOS 6.0.1(21)
- 目标 SDK：HarmonyOS 6.0.2(22)
- 设备类型：手机（phone）
- 应用包名：com.example.travelassistant
- 第三方依赖：无（oh-package.json5 中 dependencies 为空）

> 具体版本以项目根目录 `build-profile.json5` 为准。

## 使用方法
1. 使用 DevEco Studio 打开项目根目录，等待依赖同步完成，确认无 SDK 版本相关报错。
2. 连接真机或启动 HarmonyOS 模拟器：
   - 模拟器：在 Device Manager 中创建并启动；
   - 真机：开启开发者模式与 USB 调试，并在 `File > Project Structure > Signing Configs` 中配置签名（自动签名需登录华为开发者账号）。
3. 选择 `entry` 模块，点击 Run 安装并启动应用。
4. 首次进入是首页，点击功能入口卡片，或通过底部 Tab 进入各模块；数据保存在应用本地数据库，卸载应用会一并清除。

## 技术实现
- 声明式 UI：@Entry、@Component、@State、@Prop、@Builder
- 页面导航：Tabs + TabContent 底部导航；router.pushUrl / router.getParams 带参跳转到路线详情页
- 本地存储：@kit.ArkData 的 relationalStore，共用 TravelAssistant.db，包含 routes、plans、budgets、packing_items 四张表
- 交互组件：DatePickerDialog、TimePickerDialog、promptAction.showToast、Select
- 布局与动画：Scroll、Stack、Grid、Flex、linearGradient；TransitionEffect、pageTransition、animation
- 主题样式：color.json 与 AppStyle.ets 统一管理蓝白配色、间距、圆角和动画时长

## 目录结构
```text
TravelAssistant/
├── AppScope/                       # 应用级配置（包名、版本、图标、名称）
│   ├── app.json5
│   └── resources/base/element/string.json
├── entry/
│   └── src/main/
│       ├── ets/
│       │   ├── entryability/EntryAbility.ets
│       │   ├── pages/
│       │   │   ├── Index.ets         # 主页面 + 底部导航
│       │   │   ├── RouteDetailPage.ets # 路线详情页（带参跳转）
│       │   │   └── components/       # 首页/计划/路线/预算/行李页面
│       │   └── common/
│       │       ├── AppStyle.ets      # 全局间距、圆角、动画常量
│       │       ├── CommonHeader.ets  # 公共标题组件
│       │       ├── RouteDatabase.ets
│       │       ├── PlanDatabase.ets
│       │       ├── BudgetDatabase.ets
│       │       └── PackingDatabase.ets
│       └── resources/
│           ├── base/element/color.json # 蓝白主题配色
│           ├── base/profile/main_pages.json
│           └── base/media/           # 应用图标
└── build-profile.json5             # SDK 版本与构建模式配置
```

## 数据说明
- 数据通过 relationalStore 保存在应用沙箱内，应用卸载后数据会被清除。
- 四个模块共用同一个数据库文件 TravelAssistant.db，各自维护一张表，互不干扰。
- 预算金额以「整数分」存储和计算，显示时再转成元并保留两位小数。
- 路线页的 dumpTable() 会把 routes 表内容打印到 DevEco 的 Log 窗口，方便调试。

## 常见问题
**Q：真机运行提示签名失败？**
A：在 `File > Project Structure > Signing Configs` 中勾选自动签名，并登录华为开发者账号。

**Q：数据保存后重启就没了？**
A：请确认使用的是真机或持久化模拟器；卸载应用会清空沙箱数据库。

**Q：预算金额输入不了小数点？**
A：输入框使用全键盘配合 `normalizeMoney()` 过滤，小数点后最多保留两位，直接输入即可。

**Q：编译出现 WARN 但不影响运行？**
A：部分 ArkUI 接口标记为 deprecated 或提示可能抛异常，属于警告，不影响构建和运行。

## 版本控制
使用 Git 进行版本管理，所有开发步骤通过 commit 保存开发记录。
