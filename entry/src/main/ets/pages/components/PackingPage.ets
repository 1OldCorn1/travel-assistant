import { CommonHeader } from '../../common/CommonHeader';
import { AppStyle } from '../../common/AppStyle';
import { PackingDatabase, PackingItem } from '../../common/PackingDatabase';
import { common } from '@kit.AbilityKit';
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

@Component
export struct PackingPage {
  @State items: PackingItem[] = [];
  @State filter: string = 'all';
  @State statusFilter: string = 'all';
  @State showAdd: boolean = false;
  @State isLoading: boolean = true;   // 【新增】避免首帧闪空
  @State inputName: string = '';
  @State inputCategory: string = 'doc';
  @State inputCount: string = '1';
  @State inputNote: string = '';

  private db: PackingDatabase = PackingDatabase.getInstance();
  private nextId: number = 1;   // 兜底 id（正常用数据库返回的自增 id）

  async aboutToAppear(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await this.db.init(context);
    await this.refresh();
    this.isLoading = false;
  }

  async refresh(): Promise<void> {
    this.items = await this.db.queryAll();
  }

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

  private pendingList(): PackingItem[] {
    const list: PackingItem[] = [];
    const visible: PackingItem[] = this.visibleItems();
    for (let i = 0; i < visible.length; i++) {
      if (!visible[i].checked) {
        list.push(visible[i]);
      }
    }
    return list;
  }

  private packedList(): PackingItem[] {
    const list: PackingItem[] = [];
    const visible: PackingItem[] = this.visibleItems();
    for (let i = 0; i < visible.length; i++) {
      if (visible[i].checked) {
        list.push(visible[i]);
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

  private categoryOf(key: string): PackingCategory {
    for (let i = 0; i < CATEGORIES.length; i++) {
      if (CATEGORIES[i].key === key) {
        return CATEGORIES[i];
      }
    }
    return CATEGORIES[CATEGORIES.length - 1];
  }

  private openAdd(): void {
    this.inputName = '';
    this.inputCategory = this.filter === 'all' ? 'doc' : this.filter;
    this.inputCount = '1';
    this.inputNote = '';
    this.showAdd = true;
  }

  // 【改】新增：先写数据库，成功后再更新内存列表
  async addItem(): Promise<void> {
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
    const rowId: number = await this.db.addItem(item);
    if (rowId < 0) {
      promptAction.showToast({ message: '保存失败，请重试' });
      return;
    }
    item.id = rowId;   // 用数据库生成的 id，保证和库里一致
    const next: PackingItem[] = this.items.slice();
    next.push(item);
    this.items = next;
    this.showAdd = false;
    promptAction.showToast({ message: '已添加到清单' });
  }

  // 【改】勾选：同步写数据库
  async toggleCheck(id: number): Promise<void> {
    let newChecked: boolean = false;
    const next: PackingItem[] = [];
    for (let i = 0; i < this.items.length; i++) {
      const it: PackingItem = this.items[i];
      if (it.id === id) {
        newChecked = !it.checked;
        const changed: PackingItem = {
          id: it.id,
          name: it.name,
          category: it.category,
          count: it.count,
          checked: newChecked,
          note: it.note
        };
        next.push(changed);
      } else {
        next.push(it);
      }
    }
    this.items = next;
    await this.db.updateChecked(id, newChecked);
  }

  // 【改】删除：同步删数据库
  async removeItem(id: number): Promise<void> {
    await this.db.deleteItem(id);
    const next: PackingItem[] = [];
    for (let i = 0; i < this.items.length; i++) {
      if (this.items[i].id !== id) {
        next.push(this.items[i]);
      }
    }
    this.items = next;
    promptAction.showToast({ message: '已删除' });
  }

  @Builder
  ItemBuilder(item: PackingItem) {
    Row() {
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
      .backgroundColor(item.checked ? '#43A047' : Color.Transparent)
      .border({ width: 1, color: item.checked ? '#43A047' : $r('app.color.text_secondary') })
      .justifyContent(FlexAlign.Center)
      .onClick(() => { this.toggleCheck(item.id); })

      Column() {
        Row() {
          Text(item.name)
            .fontSize(AppStyle.BODY_SIZE)
            .fontWeight(FontWeight.Bold)
            .fontColor(item.checked
              ? $r('app.color.text_secondary')
              : $r('app.color.text_primary'))
            .decoration({
              type: item.checked
                ? TextDecorationType.LineThrough
                : TextDecorationType.None
            })
          Text(' ×' + item.count.toString())
            .fontSize(AppStyle.SUB_SIZE)
            .fontColor($r('app.color.text_secondary'))

          Blank()

          if (item.checked) {
            Text('已打包')
              .fontSize(10)
              .fontColor('#2E7D32')
              .backgroundColor('#C8E6C9')
              .borderRadius(8)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          } else {
            Text('待打包')
              .fontSize(10)
              .fontColor('#E65100')
              .backgroundColor('#FFE0B2')
              .borderRadius(8)
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          }
        }
        .width('100%')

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

      Text('✕')
        .fontSize(16)
        .fontColor($r('app.color.text_secondary'))
        .padding(6)
        .onClick(() => { this.removeItem(item.id); })
    }
    .width('100%')
    .padding(14)
    .backgroundColor(item.checked ? '#F1F8E9' : $r('app.color.bg_card'))
    .borderRadius(12)
    .border({
      width: 1,
      color: item.checked ? '#C8E6C9' : $r('app.color.divider')
    })
    .margin({ bottom: 10 })
  }

  build() {
    Stack() {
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
            .margin({ bottom: 10 })

            // ===== 状态筛选 =====
            Row({ space: 10 }) {
              Text('全部 ' + this.visibleItems().length)
                .fontSize(12)
                .fontColor(this.statusFilter === 'all'
                  ? Color.White
                  : $r('app.color.text_secondary'))
                .backgroundColor(this.statusFilter === 'all'
                  ? '#546E7A'
                  : $r('app.color.bg_card'))
                .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                .borderRadius(12)
                .onClick(() => { this.statusFilter = 'all'; })

              Text('⏳ 待打包 ' + this.pendingList().length)
                .fontSize(12)
                .fontColor(this.statusFilter === 'pending'
                  ? Color.White
                  : '#E65100')
                .backgroundColor(this.statusFilter === 'pending'
                  ? '#EF6C00'
                  : '#FFF3E0')
                .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                .borderRadius(12)
                .onClick(() => { this.statusFilter = 'pending'; })

              Text('✅ 已打包 ' + this.packedList().length)
                .fontSize(12)
                .fontColor(this.statusFilter === 'packed'
                  ? Color.White
                  : '#2E7D32')
                .backgroundColor(this.statusFilter === 'packed'
                  ? '#2E7D32'
                  : '#E8F5E9')
                .padding({ left: 10, right: 10, top: 5, bottom: 5 })
                .borderRadius(12)
                .onClick(() => { this.statusFilter = 'packed'; })
            }
            .width('100%')
            .margin({ bottom: 16 })

            // ===== 清单列表 =====
            if (this.isLoading) {
              Column() {
                Text('加载中...')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
              }
              .width('100%')
              .padding({ top: 100 })
              .justifyContent(FlexAlign.Center)
            } else if (this.visibleItems().length === 0) {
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
              if (this.statusFilter === 'all' || this.statusFilter === 'pending') {
                if (this.pendingList().length > 0) {
                  Row() {
                    Text('⏳ 待打包')
                      .fontSize(15)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#E65100')
                    Text(this.pendingList().length.toString() + ' 件')
                      .fontSize(12)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ left: 8 })
                  }
                  .width('100%')
                  .margin({ top: 4, bottom: 8 })

                  ForEach(this.pendingList(), (item: PackingItem) => {
                    this.ItemBuilder(item)
                  }, (item: PackingItem) => item.id.toString())
                }
              }

              if (this.statusFilter === 'all' || this.statusFilter === 'packed') {
                if (this.packedList().length > 0) {
                  Row() {
                    Text('✅ 已打包')
                      .fontSize(15)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#2E7D32')
                    Text(this.packedList().length.toString() + ' 件')
                      .fontSize(12)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ left: 8 })
                  }
                  .width('100%')
                  .margin({ top: 16, bottom: 8 })

                  ForEach(this.packedList(), (item: PackingItem) => {
                    this.ItemBuilder(item)
                  }, (item: PackingItem) => item.id.toString())
                }
              }

              if ((this.statusFilter === 'pending' && this.pendingList().length === 0)
                || (this.statusFilter === 'packed' && this.packedList().length === 0)) {
                Column() {
                  Text('这里还没有物品')
                    .fontSize(AppStyle.SUB_SIZE)
                    .fontColor($r('app.color.text_secondary'))
                }
                .width('100%')
                .padding({ top: 40 })
                .justifyContent(FlexAlign.Center)
              }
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
