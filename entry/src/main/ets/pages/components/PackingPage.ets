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

// ===== 行李模板 =====
interface PackingTemplateItem {
  name: string;
  category: string;
  count: number;
  note: string;
}

interface PackingTemplate {
  name: string;
  icon: string;
  desc: string;
  items: PackingTemplateItem[];
}

const TEMPLATES: PackingTemplate[] = [
  {
    name: '海岛度假',
    icon: '🏖️',
    desc: '防晒、泳装、防水装备',
    items: [
      { name: '身份证', category: 'doc', count: 1, note: '别忘了' },
      { name: '防晒霜', category: 'wash', count: 1, note: 'SPF50+' },
      { name: '泳衣', category: 'clothes', count: 2, note: '' },
      { name: '遮阳帽', category: 'clothes', count: 1, note: '' },
      { name: '墨镜', category: 'other', count: 1, note: '' },
      { name: '凉拖鞋', category: 'clothes', count: 1, note: '' },
      { name: '防水袋', category: 'other', count: 1, note: '装手机' },
      { name: '充电宝', category: 'digital', count: 1, note: '' }
    ]
  },
  {
    name: '城市短途',
    icon: '🏙️',
    desc: '轻便出行，够用就好',
    items: [
      { name: '身份证', category: 'doc', count: 1, note: '' },
      { name: '手机充电器', category: 'digital', count: 1, note: '' },
      { name: '充电宝', category: 'digital', count: 1, note: '' },
      { name: '换洗衣物', category: 'clothes', count: 3, note: '' },
      { name: '洗漱用品', category: 'wash', count: 1, note: '' },
      { name: '纸巾', category: 'other', count: 1, note: '' },
      { name: '雨伞', category: 'other', count: 1, note: '看天气' },
      { name: '耳机', category: 'digital', count: 1, note: '' }
    ]
  },
  {
    name: '山区徒步',
    icon: '⛰️',
    desc: '专业装备，安全第一',
    items: [
      { name: '身份证', category: 'doc', count: 1, note: '' },
      { name: '登山鞋', category: 'clothes', count: 1, note: '' },
      { name: '冲锋衣', category: 'clothes', count: 1, note: '' },
      { name: '速干衣', category: 'clothes', count: 2, note: '' },
      { name: '手电筒', category: 'digital', count: 1, note: '' },
      { name: '充电宝', category: 'digital', count: 1, note: '' },
      { name: '雨具', category: 'other', count: 1, note: '' },
      { name: '常用药', category: 'wash', count: 1, note: '创可贴等' },
      { name: '水壶', category: 'other', count: 1, note: '' }
    ]
  },
  {
    name: '亲子出行',
    icon: '🧸',
    desc: '照顾宝宝，面面俱到',
    items: [
      { name: '身份证/户口本', category: 'doc', count: 1, note: '' },
      { name: '儿童衣物', category: 'clothes', count: 3, note: '' },
      { name: '纸尿裤', category: 'wash', count: 1, note: '' },
      { name: '湿巾', category: 'wash', count: 1, note: '' },
      { name: '奶粉/辅食', category: 'other', count: 1, note: '' },
      { name: '常用药', category: 'wash', count: 1, note: '' },
      { name: '玩具', category: 'other', count: 1, note: '路上哄娃' },
      { name: '防晒帽', category: 'clothes', count: 1, note: '' }
    ]
  },
  {
    name: '商务出差',
    icon: '💼',
    desc: '正装、设备、证件齐全',
    items: [
      { name: '身份证', category: 'doc', count: 1, note: '' },
      { name: '笔记本电脑', category: 'digital', count: 1, note: '' },
      { name: '电源适配器', category: 'digital', count: 1, note: '' },
      { name: '名片', category: 'doc', count: 1, note: '' },
      { name: '正装', category: 'clothes', count: 2, note: '' },
      { name: '洗漱用品', category: 'wash', count: 1, note: '' },
      { name: '充电宝', category: 'digital', count: 1, note: '' },
      { name: 'U盘', category: 'digital', count: 1, note: '' }
    ]
  }
];

@Component
export struct PackingPage {
  @Prop planId: number = -1;
  @Prop showHeader: boolean = true;

  @State items: PackingItem[] = [];
  @State filter: string = 'all';
  @State statusFilter: string = 'all';
  @State showAdd: boolean = false;
  @State isLoading: boolean = true;
  @State editingId: number = -1;
  @State inputName: string = '';
  @State inputCategory: string = 'doc';
  @State inputCount: string = '1';
  @State inputNote: string = '';

  // 模板弹窗状态
  @State showTemplate: boolean = false;
  @State selectedTemplateIndex: number = -1;
  @State expandedTemplateIndex: number = -1;   // 当前展开预览的模板，-1 表示都收起

  private db: PackingDatabase = PackingDatabase.getInstance();

  async aboutToAppear(): Promise<void> {
    const context = getContext(this) as common.UIAbilityContext;
    await this.db.init(context);
    await this.refresh();
    this.isLoading = false;
  }

  async refresh(): Promise<void> {
    this.items = await this.db.queryAll(this.planId);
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
    this.editingId = -1;
    this.inputName = '';
    this.inputCategory = this.filter === 'all' ? 'doc' : this.filter;
    this.inputCount = '1';
    this.inputNote = '';
    this.showAdd = true;
  }

  private openEdit(item: PackingItem): void {
    this.editingId = item.id;
    this.inputName = item.name;
    this.inputCategory = item.category;
    this.inputCount = item.count.toString();
    this.inputNote = item.note;
    this.showAdd = true;
  }

  private openTemplate(): void {
    this.selectedTemplateIndex = -1;
    this.expandedTemplateIndex = -1;
    this.showTemplate = true;
  }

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
      const item: PackingItem = {
        id: 0,
        planId: this.planId,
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
      item.id = rowId;
      const next: PackingItem[] = this.items.slice();
      next.push(item);
      this.items = next;
      promptAction.showToast({ message: '已添加到清单' });
    } else {
      let checked: boolean = false;
      let oldPlanId: number = this.planId;
      for (let i = 0; i < this.items.length; i++) {
        if (this.items[i].id === this.editingId) {
          checked = this.items[i].checked;
          oldPlanId = this.items[i].planId;
          break;
        }
      }
      const changed: PackingItem = {
        id: this.editingId,
        planId: oldPlanId,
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

  // 一键导入模板
  async applyTemplate(): Promise<void> {
    if (this.selectedTemplateIndex < 0 || this.selectedTemplateIndex >= TEMPLATES.length) {
      promptAction.showToast({ message: '请先点选一个模板' });
      return;
    }
    const tpl: PackingTemplate = TEMPLATES[this.selectedTemplateIndex];
    let success: number = 0;
    for (let i = 0; i < tpl.items.length; i++) {
      const t: PackingTemplateItem = tpl.items[i];
      const item: PackingItem = {
        id: 0,
        planId: this.planId,
        name: t.name,
        category: t.category,
        count: t.count,
        checked: false,
        note: t.note
      };
      const rowId: number = await this.db.addItem(item);
      if (rowId >= 0) {
        success++;
      }
    }
    this.showTemplate = false;
    this.selectedTemplateIndex = -1;
    this.expandedTemplateIndex = -1;
    if (success > 0) {
      await this.refresh();
      promptAction.showToast({ message: '已导入 ' + success.toString() + ' 件行李' });
    } else {
      promptAction.showToast({ message: '导入失败，请重试' });
    }
  }

  async toggleCheck(id: number): Promise<void> {
    let newChecked: boolean = false;
    const next: PackingItem[] = [];
    for (let i = 0; i < this.items.length; i++) {
      const it: PackingItem = this.items[i];
      if (it.id === id) {
        newChecked = !it.checked;
        const changed: PackingItem = {
          id: it.id,
          planId: it.planId,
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
      .onClick(() => { this.openEdit(item); })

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
          .onClick(() => { this.removeItem(item.id); })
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
    .border({ width: 1, color: $r('app.color.divider') })
    .margin({ bottom: AppStyle.SPACE_MD })
  }

  build() {
    Stack() {
      Column() {
        if (this.showHeader) {
          CommonHeader({ title: '行李清单' })
        }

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
            .linearGradient({ angle: 135, colors: [['#4C9DFF', 0], ['#0A59F7', 1]] })
            .margin({ bottom: AppStyle.SPACE_XL })

            // ===== 操作按钮 =====
            Row({ space: AppStyle.SPACE_MD }) {
              Button('🧳 行李模板')
                .fontSize(15)
                .backgroundColor($r('app.color.theme_primary_light'))
                .fontColor($r('app.color.theme_primary'))
                .padding({ left: AppStyle.SPACE_LG, right: AppStyle.SPACE_LG, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
                .onClick(() => { this.openTemplate(); })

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
                  .fontColor(this.filter === 'all' ? Color.White : $r('app.color.text_secondary'))
                  .backgroundColor(this.filter === 'all' ? $r('app.color.theme_primary') : $r('app.color.bg_card'))
                  .padding({ left: AppStyle.SPACE_MD, right: AppStyle.SPACE_MD, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
                  .borderRadius(AppStyle.RADIUS_PILL)
                  .onClick(() => { this.filter = 'all'; })

                ForEach(CATEGORIES, (cat: PackingCategory) => {
                  Text(cat.icon + ' ' + cat.name)
                    .fontSize(13)
                    .fontColor(this.filter === cat.key ? Color.White : $r('app.color.text_secondary'))
                    .backgroundColor(this.filter === cat.key ? $r('app.color.theme_primary') : $r('app.color.bg_card'))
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
                .fontColor(this.statusFilter === 'all' ? Color.White : $r('app.color.text_secondary'))
                .backgroundColor(this.statusFilter === 'all' ? '#546E7A' : $r('app.color.bg_card'))
                .padding({ left: AppStyle.SPACE_MD, right: AppStyle.SPACE_MD, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
                .borderRadius(AppStyle.RADIUS_PILL)
                .onClick(() => { this.statusFilter = 'all'; })

              Text('⏳ 待打包 ' + this.pendingList().length)
                .fontSize(12)
                .fontColor(this.statusFilter === 'pending' ? Color.White : '#E65100')
                .backgroundColor(this.statusFilter === 'pending' ? '#EF6C00' : '#FFF3E0')
                .padding({ left: AppStyle.SPACE_MD, right: AppStyle.SPACE_MD, top: AppStyle.SPACE_SM, bottom: AppStyle.SPACE_SM })
                .borderRadius(AppStyle.RADIUS_PILL)
                .onClick(() => { this.statusFilter = 'pending'; })

              Text('✅ 已打包 ' + this.packedList().length)
                .fontSize(12)
                .fontColor(this.statusFilter === 'packed' ? Color.White : '#2E7D32')
                .backgroundColor(this.statusFilter === 'packed' ? '#2E7D32' : '#E8F5E9')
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
                Text('清单是空的，点「行李模板」一键导入，或「添加行李」自己整理')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ top: AppStyle.SPACE_MD })
                  .textAlign(TextAlign.Center)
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
                      .fontColor(this.inputCategory === cat.key ? Color.White : $r('app.color.text_secondary'))
                      .backgroundColor(this.inputCategory === cat.key ? $r('app.color.theme_primary') : $r('app.color.bg_page'))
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

      // ===== 行李模板选择弹窗（点击展开预览） =====
      if (this.showTemplate) {
        Column() {
          Column() {
            Scroll() {
              Column() {
                Text('🧳 行李模板')
                  .fontSize(AppStyle.TITLE_SIZE)
                  .fontWeight(FontWeight.Bold)
                  .fontColor($r('app.color.text_primary'))
                  .margin({ bottom: AppStyle.SPACE_SM })

                Text('点模板可展开查看物品，选好后一键导入')
                  .fontSize(AppStyle.SUB_SIZE)
                  .fontColor($r('app.color.text_secondary'))
                  .margin({ bottom: AppStyle.SPACE_LG })

                ForEach(TEMPLATES, (tpl: PackingTemplate, idx: number) => {
                  Column() {
                    Row({ space: AppStyle.SPACE_MD }) {
                      Text(tpl.icon)
                        .fontSize(28)

                      Column() {
                        Text(tpl.name)
                          .fontSize(AppStyle.BODY_SIZE)
                          .fontWeight(FontWeight.Bold)
                          .fontColor($r('app.color.text_primary'))
                        Text(tpl.desc)
                          .fontSize(AppStyle.SUB_SIZE)
                          .fontColor($r('app.color.text_secondary'))
                          .margin({ top: AppStyle.SPACE_XS })
                      }
                      .layoutWeight(1)
                      .alignItems(HorizontalAlign.Start)

                      Text(tpl.items.length.toString() + ' 件')
                        .fontSize(12)
                        .fontColor($r('app.color.theme_primary'))

                      Text(this.expandedTemplateIndex === idx ? '▴' : '▾')
                        .fontSize(14)
                        .fontColor($r('app.color.text_secondary'))
                        .margin({ left: AppStyle.SPACE_XS })
                    }
                    .width('100%')

                    // 展开的物品预览
                    if (this.expandedTemplateIndex === idx) {
                      Column() {
                        ForEach(tpl.items, (it: PackingTemplateItem) => {
                          Row({ space: AppStyle.SPACE_SM }) {
                            Text(this.categoryOf(it.category).icon)
                              .fontSize(14)
                            Text(it.name)
                              .fontSize(13)
                              .fontColor($r('app.color.text_primary'))
                            Text('×' + it.count.toString())
                              .fontSize(12)
                              .fontColor($r('app.color.theme_primary'))
                            Blank()
                            if (it.note !== '') {
                              Text(it.note)
                                .fontSize(11)
                                .fontColor($r('app.color.text_secondary'))
                            }
                          }
                          .width('100%')
                          .padding({ top: 5, bottom: 5 })
                        }, (it: PackingTemplateItem) => it.name)
                      }
                      .width('100%')
                      .padding({
                        left: AppStyle.SPACE_MD,
                        right: AppStyle.SPACE_MD,
                        top: AppStyle.SPACE_SM,
                        bottom: AppStyle.SPACE_SM
                      })
                      .margin({ top: AppStyle.SPACE_SM })
                      .backgroundColor($r('app.color.bg_page'))
                      .borderRadius(AppStyle.RADIUS_SM)
                    }
                  }
                  .width('100%')
                  .padding(AppStyle.CARD_PADDING)
                  .backgroundColor(this.selectedTemplateIndex === idx
                    ? $r('app.color.theme_primary_light')
                    : $r('app.color.bg_card'))
                  .borderRadius(AppStyle.RADIUS_MD)
                  .border({
                    width: this.selectedTemplateIndex === idx ? 2 : 1,
                    color: this.selectedTemplateIndex === idx
                      ? $r('app.color.theme_primary')
                      : $r('app.color.divider')
                  })
                  .margin({ bottom: AppStyle.SPACE_MD })
                  .onClick(() => {
                    this.selectedTemplateIndex = idx;
                    if (this.expandedTemplateIndex === idx) {
                      this.expandedTemplateIndex = -1;
                    } else {
                      this.expandedTemplateIndex = idx;
                    }
                  })
                }, (tpl: PackingTemplate) => tpl.name)

                Row({ space: AppStyle.SPACE_MD }) {
                  Button('取消')
                    .layoutWeight(1)
                    .backgroundColor($r('app.color.text_secondary'))
                    .onClick(() => { this.showTemplate = false; })
                  Button('一键导入')
                    .layoutWeight(2)
                    .backgroundColor($r('app.color.theme_primary'))
                    .onClick(() => { this.applyTemplate(); })
                }
                .width('100%')
                .margin({ top: AppStyle.SPACE_LG })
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
    }
    .width('100%')
    .height('100%')
  }
}
