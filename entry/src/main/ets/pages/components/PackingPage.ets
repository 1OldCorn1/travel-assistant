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
  @State isLoading: boolean = true;   // 避免首帧闪空
  @State editingId: number = -1;      // -1 表示新增，否则表示正在编辑的 id
  @State inputName: string = '';
  @State inputCategory: string = 'doc';
  @State inputCount: string = '1';
  @State inputNote: string = '';
  @State pendingDeleteId: number = -1;  // 待删除物品 id，-1 表示没有

  private db: PackingDatabase = PackingDatabase.getInstance();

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

  // 打开新增弹窗：先清 editingId 和表单
  private openAdd(): void {
    this.editingId = -1;
    this.inputName = '';
    this.inputCategory = this.filter === 'all' ? 'doc' : this.filter;
    this.inputCount = '1';
    this.inputNote = '';
    this.showAdd = true;
  }

  // 打开编辑弹窗：把已有物品回填到表单
  private openEdit(item: PackingItem): void {
    this.editingId = item.id;
    this.inputName = item.name;
    this.inputCategory = item.category;
    this.inputCount = item.count.toString();
    this.inputNote = item.note;
    this.showAdd = true;
  }

  // 新增/修改共用：按 editingId 判断走 addItem 还是 updateItem
  async saveItem(): Promise<void> {
    if (this.inputName.trim() === '') {
      promptAction.showToast({ message: '请填写物品名称' });
      return;
    }
    let count: number = Number(this.inputCount);
    if (!(count > 0)) {
      count = 1;
    }
    if (this.editingId === -1) {
      // 新增
      const item: PackingItem = {
        id: 0,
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
      item.id = rowId;   // 用数据库生成的 id
      const next: PackingItem[] = this.items.slice();
      next.push(item);
      this.items = next;
      promptAction.showToast({ message: '已添加到清单' });
    } else {
      // 修改：保留原来的勾选状态
      let checked: boolean = false;
      for (let i = 0; i < this.items.length; i++) {
        if (this.items[i].id === this.editingId) {
          checked = this.items[i].checked;
          break;
        }
      }
      const changed: PackingItem = {
        id: this.editingId,
        name: this.inputName.trim(),
        category: this.inputCategory,
        count: count,
        checked: checked,
        note: this.inputNote.trim()
      };
      const rows: number = await this.db.updateItem(changed);
      if (rows < 0) {
        promptAction.showToast({ message: '保存失败，请重试' });
        return;
      }
      const next: PackingItem[] = [];
      for (let i = 0; i < this.items.length; i++) {
        if (this.items[i].id === this.editingId) {
          next.push(changed);
        } else {
          next.push(this.items[i]);
        }
      }
      this.items = next;
      promptAction.showToast({ message: '已修改' });
    }
    this.showAdd = false;
  }

  // 勾选：同步写数据库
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

  // 真正执行删除（由确认弹窗调用）
  async doDelete(id: number): Promise<void> {
    await this.db.deleteItem(id);
    const next: PackingItem[] = [];
    for (let i = 0; i < this.items.length; i++) {
      if (this.items[i].id !== id) {
        next.push(this.items[i]);
      }
    }
    this.items = next;
    this.pendingDeleteId = -1;   // 关掉确认框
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
      .borderRadius(AppStyle.RADIUS_PILL)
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
              .borderRadius(AppStyle.RADIUS_SM)
              .padding({ left: AppStyle.SPACE_SM, right: AppStyle.SPACE_SM, top: AppStyle.SPACE_XS, bottom: AppStyle.SPACE_XS })
          } else {
            Text('待打包')
              .fontSize(10)
              .fontColor('#E65100')
              .backgroundColor('#FFE0B2')
              .borderRadius(AppStyle.RADIUS_SM)
              .padding({ left: AppStyle.SPACE_SM, right: AppStyle.SPACE_SM, top: AppStyle.SPACE_XS, bottom: AppStyle.SPACE_XS })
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
        .margin({ top: AppStyle.SPACE_XS })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .padding({ left: AppStyle.SPACE_MD })
      .onClick(() => { this.openEdit(item); })   // 点内容区进入编辑

      // 编辑 + 删除按钮列
      Column() {
        Text('✎')
          .fontSize(16)
          .fontColor($r('app.color.theme_primary'))
          .padding(AppStyle.SPACE_SM)
          .onClick(() => { this.openEdit(item); })
        Text('✕')
          .fontSize(16)
          .fontColor($r('app.color.text_secondary'))
          .padding(AppStyle.SPACE_SM)
          .onClick(() => { this.pendingDeleteId = item.id; })
      }
    }
    .width('100%')
    .padding(AppStyle.CARD_PADDING)
    .backgroundColor(item.checked ? $r('app.color.theme_primary_light') : $r('app.color.bg_card'))
    .borderRadius(AppStyle.RADIUS_MD)
    .transition(
      TransitionEffect.OPACITY
        .combine(TransitionEffect.translate({ y: 10 }))
        .animation({ duration: AppStyle.DURATION_NORMAL, curve: Curve.EaseOut })
    )
    .border({
      width: 1,
      color: $r('app.color.divider')
    })
    .margin({ bottom: AppStyle.SPACE_MD })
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
                    .margin({ top: AppStyle.SPACE_XS })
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
                    .margin({ top: AppStyle.SPACE_XS })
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
                    .margin({ top: AppStyle.SPACE_XS })
                }
                .layoutWeight(1)
              }
              .width('100%')

              Column() {
                Row()
                  .width(this.progressPercent().toString() + '%')
                  .height('100%')
                  .backgroundColor(Color.White)
                  .borderRadius(AppStyle.RADIUS_XS)
                  .animation({ duration: AppStyle.DURATION_PROGRESS, curve: Curve.EaseOut })
              }
              .width('100%')
              .height(8)
              .backgroundColor('#44FFFFFF')
              .borderRadius(AppStyle.RADIUS_XS)
              .margin({ top: AppStyle.SPACE_LG })
            }
            .width('100%')
            .padding(AppStyle.HERO_PADDING)
            .borderRadius(AppStyle.RADIUS_LG)
            .transition(
              TransitionEffect.OPACITY
                .combine(TransitionEffect.scale({ x: 0.94, y: 0.94 }))
                .animation({ duration: AppStyle.DURATION_NORMAL, curve: Curve.EaseOut })
            )
            .linearGradient({
              angle: 135,
              colors: [['#4C9DFF', 0], ['#0A59F7', 1]]
            })
            .margin({ bottom: AppStyle.SPACE_XL })

            // ===== 添加按钮 =====
            Row() {
              Button('＋ 添加行李')
                .fontSize(15)
                .backgroundColor($r('app.color.theme_primary'))
                .padding({ left: AppStyle.SPACE_LG, right: AppStyle.SPACE_LG, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
                .onClick(() => { this.openAdd(); })
            }
            .width('100%')
            .justifyContent(FlexAlign.End)
            .margin({ bottom: AppStyle.SPACE_LG })

            // ===== 分类筛选 =====
            Scroll() {
              Row({ space: AppStyle.SPACE_SM }) {
                Text('全部')
                  .fontSize(13)
                  .fontColor(this.filter === 'all'
                    ? Color.White
                    : $r('app.color.text_secondary'))
                  .backgroundColor(this.filter === 'all'
                    ? $r('app.color.theme_primary')
                    : $r('app.color.bg_card'))
                  .padding({ left: AppStyle.SPACE_MD, right: AppStyle.SPACE_MD, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
                  .borderRadius(AppStyle.RADIUS_PILL)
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
                    .padding({ left: AppStyle.SPACE_MD, right: AppStyle.SPACE_MD, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
                    .borderRadius(AppStyle.RADIUS_PILL)
                    .onClick(() => { this.filter = cat.key; })
                }, (cat: PackingCategory) => cat.key)
              }
            }
            .width('100%')
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
            .margin({ bottom: AppStyle.SPACE_MD })

            // ===== 状态筛选 =====
            Row({ space: AppStyle.SPACE_MD }) {
              Text('全部 ' + this.visibleItems().length)
                .fontSize(12)
                .fontColor(this.statusFilter === 'all'
                  ? Color.White
                  : $r('app.color.text_secondary'))
                .backgroundColor(this.statusFilter === 'all'
                  ? '#546E7A'
                  : $r('app.color.bg_card'))
                .padding({ left: AppStyle.SPACE_MD, right: AppStyle.SPACE_MD, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
                .borderRadius(AppStyle.RADIUS_PILL)
                .onClick(() => { this.statusFilter = 'all'; })

              Text('⏳ 待打包 ' + this.pendingList().length)
                .fontSize(12)
                .fontColor(this.statusFilter === 'pending'
                  ? Color.White
                  : '#E65100')
                .backgroundColor(this.statusFilter === 'pending'
                  ? '#EF6C00'
                  : '#FFF3E0')
                .padding({ left: AppStyle.SPACE_MD, right: AppStyle.SPACE_MD, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
                .borderRadius(AppStyle.RADIUS_PILL)
                .onClick(() => { this.statusFilter = 'pending'; })

              Text('✅ 已打包 ' + this.packedList().length)
                .fontSize(12)
                .fontColor(this.statusFilter === 'packed'
                  ? Color.White
                  : '#2E7D32')
                .backgroundColor(this.statusFilter === 'packed'
                  ? '#2E7D32'
                  : '#E8F5E9')
                .padding({ left: AppStyle.SPACE_MD, right: AppStyle.SPACE_MD, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
                .borderRadius(AppStyle.RADIUS_PILL)
                .onClick(() => { this.statusFilter = 'packed'; })
            }
            .width('100%')
            .margin({ bottom: AppStyle.SPACE_LG })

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
                  .margin({ top: AppStyle.SPACE_MD })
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
                      .margin({ left: AppStyle.SPACE_SM })
                  }
                  .width('100%')
                  .margin({ top: AppStyle.SPACE_XS, bottom: AppStyle.SPACE_SM })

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
                      .margin({ left: AppStyle.SPACE_SM })
                  }
                  .width('100%')
                  .margin({ top: AppStyle.SPACE_LG, bottom: AppStyle.SPACE_SM })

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
            top: AppStyle.SPACE_LG,
            bottom: AppStyle.SPACE_XXL
          })
        }
        .width('100%')
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.bg_page'))

      // ===== 新增/编辑弹窗 =====
      if (this.showAdd) {
        Column() {
          Column() {
            Scroll() {
              Column() {
                Text(this.editingId === -1 ? '添加行李' : '编辑行李')
                  .fontSize(AppStyle.TITLE_SIZE)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.text_primary'))
                  .margin({ bottom: AppStyle.SPACE_LG })

                TextInput({ placeholder: '物品名称（如：身份证）', text: this.inputName })
                  .onChange((v: string) => { this.inputName = v; })

                Text('分类')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: AppStyle.SPACE_LG, bottom: AppStyle.SPACE_SM })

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
                      .padding({ left: AppStyle.SPACE_MD, right: AppStyle.SPACE_MD, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
                      .borderRadius(AppStyle.RADIUS_PILL)
                      .margin({ right: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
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
                .margin({ top: AppStyle.SPACE_MD })

                TextInput({ placeholder: '备注（可选）', text: this.inputNote })
                  .margin({ top: AppStyle.SPACE_MD })
                  .onChange((v: string) => { this.inputNote = v; })

                Row({ space: AppStyle.SPACE_MD }) {
                  Button('取消')
                    .layoutWeight(1)
                    .backgroundColor($r('app.color.text_secondary'))
                    .onClick(() => { this.showAdd = false; })
                  Button(this.editingId === -1 ? '添加' : '保存')
                    .layoutWeight(2)
                    .backgroundColor($r('app.color.theme_primary'))
                    .onClick(() => { this.saveItem(); })
                }
                .width('100%')
                .margin({ top: AppStyle.SPACE_XL })
              }
              .width('100%')
            }
            .width('100%')
          }
          .width('90%')
          .constraintSize({ maxHeight: '85%' })
          .padding(AppStyle.DIALOG_PADDING)
          .backgroundColor($r('app.color.bg_card'))
          .borderRadius(AppStyle.RADIUS_LG)
          .transition(
            TransitionEffect.OPACITY
              .combine(TransitionEffect.scale({ x: 0.94, y: 0.94 }))
              .animation({ duration: AppStyle.DURATION_NORMAL, curve: Curve.EaseOut })
          )
        }
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.mask'))
        .transition(TransitionEffect.OPACITY.animation({ duration: AppStyle.DURATION_FAST }))
        .justifyContent(FlexAlign.Center)
      }

      // ===== 删除确认弹窗 =====
      if (this.pendingDeleteId >= 0) {
        Column() {
          Column() {
            Text('删除行李')
              .fontSize(AppStyle.TITLE_SIZE)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
            Text('确定要删除这件行李吗？删除后无法恢复。')
              .fontSize(AppStyle.BODY_SIZE)
              .fontColor($r('app.color.text_secondary'))
              .margin({ top: AppStyle.SPACE_MD })
            Row({ space: AppStyle.SPACE_MD }) {
              Button('取消')
                .layoutWeight(1)
                .backgroundColor($r('app.color.text_secondary'))
                .onClick(() => { this.pendingDeleteId = -1; })
              Button('删除')
                .layoutWeight(1)
                .backgroundColor('#E8684A')
                .onClick(() => { this.doDelete(this.pendingDeleteId); })
            }
            .width('100%')
            .margin({ top: AppStyle.SPACE_XL })
          }
          .width('80%')
          .padding(AppStyle.DIALOG_PADDING)
          .backgroundColor($r('app.color.bg_card'))
          .borderRadius(AppStyle.RADIUS_LG)
        }
        .width('100%')
        .height('100%')
        .backgroundColor($r('app.color.mask'))
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
  }
}
