import { CommonHeader } from '../../common/CommonHeader';
import { AppStyle } from '../../common/AppStyle';
import { promptAction } from '@kit.ArkUI';

// 行李分类
interface PackingCategory {
  key: string;
  name: string;
  icon: string;
  color: string;
}

const CATEGORIES: PackingCategory[] = [
  { key: 'doc',    name: '证件', icon: '🪪', color: '#E3F2FD' },
  { key: 'clothes',name: '衣物', icon: '👕', color: '#E8F5E9' },
  { key: 'wash',   name: '洗漱', icon: '🪥', color: '#FFF3E0' },
  { key: 'digital',name: '电子', icon: '🔌', color: '#F3E5F5' },
  { key: 'other',  name: '其他', icon: '📦', color: '#F5F5F5' }
];

// 一条行李项目
interface PackingItem {
  id: number;
  name: string;
  category: string;   // 对应 CATEGORIES 的 key
  count: number;      // 数量
  checked: boolean;   // 是否已打包
  note: string;       // 备注
}

@Component
export struct PackingPage {
  @State items: PackingItem[] = [];          // 所有行李项
  @State filter: string = 'all';             // 当前筛选：all 或分类 key
  @State showAdd: boolean = false;           // 添加弹窗开关
  @State inputName: string = '';
  @State inputCategory: string = 'doc';
  @State inputCount: string = '1';
  @State inputNote: string = '';

  private nextId: number = 1;   // 自增 id

  // 按筛选条件返回要显示的列表
  private visibleItems(): PackingItem[] {
    if (this.filter === 'all') {
      return this.items;
    }
    const list: PackingItem[] = [];
    for (let i = 0; i < this.items.length; i++) {
      if (this.items[i].category === this.filter) {
        list.push(this.items[i]);
      }
    }
    return list;
  }

  private totalCount(): number {
    return this.items.length;
  }

  private checkedCount(): number {
    let n: number = 0;
    for (let i = 0; i < this.items.length; i++) {
      if (this.items[i].checked) {
        n++;
      }
    }
    return n;
  }

  private progressPercent(): number {
    const total: number = this.totalCount();
    if (total <= 0) {
      return 0;
    }
    return (this.checkedCount() / total) * 100;
  }

  // 根据 key 查分类信息
  private categoryOf(key: string): PackingCategory {
    for (let i = 0; i < CATEGORIES.length; i++) {
      if (CATEGORIES[i].key === key) {
        return CATEGORIES[i];
      }
    }
    return CATEGORIES[CATEGORIES.length - 1];   // 兜底返回"其他"
  }

  // 打开添加弹窗（每次都重置表单）
  private openAdd(): void {
    this.inputName = '';
    this.inputCategory = this.filter === 'all' ? 'doc' : this.filter;
    this.inputCount = '1';
    this.inputNote = '';
    this.showAdd = true;
  }

  // 添加行李项
  private addItem(): void {
    if (this.inputName.trim() === '') {
      promptAction.showToast({ message: '请填写物品名称' });
      return;
    }
    let count: number = Number(this.inputCount);
    if (!(count > 0)) {
      count = 1;
    }
    const item: PackingItem = {
      id: this.nextId,
      name: this.inputName.trim(),
      category: this.inputCategory,
      count: count,
      checked: false,
      note: this.inputNote.trim()
    };
    this.nextId++;
    const next: PackingItem[] = this.items.slice();
    next.push(item);
    this.items = next;
    this.showAdd = false;
    promptAction.showToast({ message: '已添加到清单' });
  }

  // 勾选 / 取消勾选
  private toggleCheck(id: number): void {
    const next: PackingItem[] = [];
    for (let i = 0; i < this.items.length; i++) {
      const it: PackingItem = this.items[i];
      if (it.id === id) {
        // 重建对象，确保 @State 察觉变化
        const changed: PackingItem = {
          id: it.id,
          name: it.name,
          category: it.category,
          count: it.count,
          checked: !it.checked,
          note: it.note
        };
        next.push(changed);
      } else {
        next.push(it);
      }
    }
    this.items = next;
  }

  // 删除
  private removeItem(id: number): void {
    const next: PackingItem[] = [];
    for (let i = 0; i < this.items.length; i++) {
      if (this.items[i].id !== id) {
        next.push(this.items[i]);
      }
    }
    this.items = next;
    promptAction.showToast({ message: '已删除' });
  }

  build() {
    Stack() {
      // ===== 主页面 =====
      Column() {
        CommonHeader({ title: '行李清单' })

        Scroll() {
          Column() {
            // ===== 概览卡片 =====
            Column() {
              Row() {
                Column() {
                  Text(this.totalCount().toString())
                    .fontSize(26)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Color.White)
                  Text('物品总数')
                    .fontSize(12)
                    .fontColor('#E8F0FF')
                    .margin({ top: 4 })
                }
                .layoutWeight(1)

                Column() {
                  Text(this.checkedCount().toString())
                    .fontSize(26)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Color.White)
                  Text('已打包')
                    .fontSize(12)
                    .fontColor('#E8F0FF')
                    .margin({ top: 4 })
                }
                .layoutWeight(1)

                Column() {
                  Text(this.progressPercent().toFixed(0) + '%')
                    .fontSize(26)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Color.White)
                  Text('打包进度')
                    .fontSize(12)
                    .fontColor('#E8F0FF')
                    .margin({ top: 4 })
                }
                .layoutWeight(1)
              }
              .width('100%')

              Column() {
                Row()
                  .width(this.progressPercent().toString() + '%')
                  .height('100%')
                  .backgroundColor(Color.White)
                  .borderRadius(4)
              }
              .width('100%')
              .height(8)
              .backgroundColor('#ffffff44')
              .borderRadius(4)
              .margin({ top: 18 })
            }
            .width('100%')
            .padding(20)
            .borderRadius(16)
            .linearGradient({
              angle: 135,
              colors: [['#26A69A', 0], ['#00897B', 1]]
            })
            .margin({ bottom: 20 })

            // ===== 添加按钮 =====
            Row() {
              Button('＋ 添加行李')
                .fontSize(15)
                .backgroundColor($r('app.color.theme_primary'))
                .padding({ left: 16, right: 16, top: 8, bottom: 8 })
                .onClick(() => { this.openAdd(); })
            }
            .width('100%')
            .justifyContent(FlexAlign.End)
            .margin({ bottom: 14 })

            // ===== 分类筛选 =====
            Scroll() {
              Row({ space: 8 }) {
                // 全部
                Text('全部')
                  .fontSize(13)
                  .fontColor(this.filter === 'all'
                    ? Color.White
                    : $r('app.color.text_secondary'))
                  .backgroundColor(this.filter === 'all'
                    ? $r('app.color.theme_primary')
                    : $r('app.color.bg_card'))
                  .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                  .borderRadius(14)
                  .onClick(() => { this.filter = 'all'; })

                ForEach(CATEGORIES, (cat: PackingCategory) => {
                  Text(cat.icon + ' ' + cat.name)
                    .fontSize(13)
                    .fontColor(this.filter === cat.key
                      ? Color.White
                      : $r('app.color.text_secondary'))
                    .backgroundColor(this.filter === cat.key
                      ? $r('app.color.theme_primary')
                      : $r('app.color.bg_card'))
                    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                    .borderRadius(14)
                    .onClick(() => { this.filter = cat.key; })
                }, (cat: PackingCategory) => cat.key)
              }
            }
            .width('100%')
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
            .margin({ bottom: 16 })

            // ===== 清单列表 =====
            if (this.visibleItems().length === 0) {
              Column() {
                Text('🧳')
                  .fontSize(48)
                Text(this.filter === 'all'
                  ? '清单是空的，点击「添加行李」开始整理'
                  : '该分类下暂无物品')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: 12 })
              }
              .width('100%')
              .padding({ top: 80 })
              .justifyContent(FlexAlign.Center)
            } else {
              ForEach(this.visibleItems(), (item: PackingItem) => {
                Row() {
                  // 勾选圆圈
                  Column() {
                    if (item.checked) {
                      Text('✓')
                        .fontSize(14)
                        .fontColor(Color.White)
                    }
                  }
                  .width(24)
                  .height(24)
                  .borderRadius(12)
                  .backgroundColor(item.checked
                    ? $r('app.color.theme_primary')
                    : Color.Transparent)
                  .border({ width: 1, color: item.checked
                    ? $r('app.color.theme_primary')
                    : $r('app.color.text_secondary') })
                  .justifyContent(FlexAlign.Center)
                  .onClick(() => { this.toggleCheck(item.id); })

                  // 内容
                  Column() {
                    Row() {
                      Text(item.name)
                        .fontSize(AppStyle.BODY_SIZE)
                        .fontWeight(FontWeight.Bold)
                        .fontColor($r('app.color.text_primary'))
                        .decoration({
                          type: item.checked
                            ? TextDecorationType.LineThrough
                            : TextDecorationType.None
                        })
                      Text(' ×' + item.count.toString())
                        .fontSize(AppStyle.SUB_SIZE)
                        .fontColor($r('app.color.text_secondary'))
                    }

                    Row() {
                      Text(this.categoryOf(item.category).icon + ' '
                        + this.categoryOf(item.category).name)
                        .fontSize(12)
                        .fontColor($r('app.color.text_secondary'))
                      if (item.note !== '') {
                        Text('  · ' + item.note)
                          .fontSize(12)
                          .fontColor($r('app.color.text_secondary'))
                      }
                    }
                    .margin({ top: 4 })
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)
                  .padding({ left: 12 })

                  // 删除
                  Text('✕')
                    .fontSize(16)
                    .fontColor($r('app.color.text_secondary'))
                    .padding(6)
                    .onClick(() => { this.removeItem(item.id); })
                }
                .width('100%')
                .padding(14)
                .backgroundColor($r('app.color.bg_card'))
                .borderRadius(12)
                .margin({ bottom: 10 })
              }, (item: PackingItem) => item.id.toString())
            }
          }
          .width('100%')
          .padding({
            left: AppStyle.PAGE_PADDING,
            right: AppStyle.PAGE_PADDING,
            top: 16,
            bottom: 24
          })
        }
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.bg_page'))

      // ===== 添加弹窗 =====
      if (this.showAdd) {
        Column() {
          Column() {
            Scroll() {
              Column() {
                Text('添加行李')
                  .fontSize(AppStyle.TITLE_SIZE)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.text_primary'))
                  .margin({ bottom: 16 })

                TextInput({ placeholder: '物品名称（如：身份证）', text: this.inputName })
                  .onChange((v: string) => { this.inputName = v; })

                Text('分类')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: 14, bottom: 8 })

                Flex({ wrap: FlexWrap.Wrap }) {
                  ForEach(CATEGORIES, (cat: PackingCategory) => {
                    Text(cat.icon + ' ' + cat.name)
                      .fontSize(13)
                      .fontColor(this.inputCategory === cat.key
                        ? Color.White
                        : $r('app.color.text_secondary'))
                      .backgroundColor(this.inputCategory === cat.key
                        ? $r('app.color.theme_primary')
                        : $r('app.color.bg_page'))
                      .padding({ left: 10, right: 10, top: 6, bottom: 6 })
                      .borderRadius(12)
                      .margin({ right: 8, bottom: 8 })
                      .onClick(() => { this.inputCategory = cat.key; })
                  }, (cat: PackingCategory) => cat.key)
                }
                .width('100%')

                Row() {
                  Text('数量')
                    .fontSize(AppStyle.SUB_SIZE)
                    .fontColor($r('app.color.text_secondary'))
                    .width(60)
                  TextInput({ placeholder: '1', text: this.inputCount })
                    .type(InputType.Number)
                    .layoutWeight(1)
                    .onChange((v: string) => { this.inputCount = v; })
                }
                .width('100%')
                .margin({ top: 10 })

                TextInput({ placeholder: '备注（可选）', text: this.inputNote })
                  .margin({ top: 12 })
                  .onChange((v: string) => { this.inputNote = v; })

                Row({ space: 12 }) {
                  Button('取消')
                    .layoutWeight(1)
                    .backgroundColor($r('app.color.text_secondary'))
                    .onClick(() => { this.showAdd = false; })
                  Button('添加')
                    .layoutWeight(2)
                    .backgroundColor($r('app.color.theme_primary'))
                    .onClick(() => { this.addItem(); })
                }
                .width('100%')
                .margin({ top: 20 })
              }
              .width('100%')
            }
            .width('100%')
          }
          .width('90%')
          .constraintSize({ maxHeight: '85%' })
          .padding(20)
          .backgroundColor($r('app.color.bg_card'))
          .borderRadius(16)
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#99000000')
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
  }
}
