import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 一条行李项目（与 PackingPage 共用）
export interface PackingItem {
  id: number;
  name: string;
  category: string;
  count: number;
  checked: boolean;
  note: string;
}

const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'TravelAssistant.db',   // 与路线、计划、预算共用同一个数据库文件
  securityLevel: relationalStore.SecurityLevel.S1
};

const TABLE_NAME: string = 'packing_items';

const CREATE_TABLE_SQL: string = `CREATE TABLE IF NOT EXISTS packing_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  category TEXT,
  count INTEGER,
  checked INTEGER,
  note TEXT
)`;

const COLUMNS: string[] = ['id', 'name', 'category', 'count', 'checked', 'note'];

export class PackingDatabase {
  private static instance: PackingDatabase = new PackingDatabase();
  private store: relationalStore.RdbStore | null = null;

  static getInstance(): PackingDatabase {
    return PackingDatabase.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.store !== null) {
      return;
    }
    try {
      const opened: relationalStore.RdbStore =
        await relationalStore.getRdbStore(context, STORE_CONFIG);
      await opened.executeSql(CREATE_TABLE_SQL);
      this.store = opened;
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PackingDB] init failed, code=${e.code}, msg=${e.message}`);
      this.store = null;
    }
  }

  // 安全读取字符串列：NULL 或异常时返回空串
  private safeString(resultSet: relationalStore.ResultSet, column: string): string {
    const idx: number = resultSet.getColumnIndex(column);
    if (idx < 0) {
      return '';
    }
    try {
      return resultSet.getString(idx);
    } catch (err) {
      return '';
    }
  }

  // 查询全部
  async queryAll(): Promise<PackingItem[]> {
    const list: PackingItem[] = [];
    if (this.store === null) {
      return list;
    }
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      predicates.orderByDesc('id');
      const resultSet = await this.store.query(predicates, COLUMNS);
      try {
        while (resultSet.goToNextRow()) {
          const checkedValue: number =
            resultSet.getLong(resultSet.getColumnIndex('checked'));
          const countValue: number =
            resultSet.getLong(resultSet.getColumnIndex('count'));
          const item: PackingItem = {
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            name: this.safeString(resultSet, 'name'),
            category: this.safeString(resultSet, 'category'),
            count: countValue > 0 ? countValue : 1,
            checked: checkedValue === 1,
            note: this.safeString(resultSet, 'note')
          };
          list.push(item);
        }
      } finally {
        resultSet.close();
      }
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PackingDB] query failed, code=${e.code}, msg=${e.message}`);
    }
    return list;
  }

  // 新增，返回新行 id（-1 表示失败）
  async addItem(item: PackingItem): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const bucket: relationalStore.ValuesBucket = {
      'name': item.name,
      'category': item.category,
      'count': item.count,
      'checked': item.checked ? 1 : 0,
      'note': item.note
    };
    try {
      return await this.store.insert(TABLE_NAME, bucket);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PackingDB] insert failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }

  // 【新增】修改整条物品（名称/分类/数量/备注），返回受影响行数
  async updateItem(item: PackingItem): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const bucket: relationalStore.ValuesBucket = {
      'name': item.name,
      'category': item.category,
      'count': item.count,
      'checked': item.checked ? 1 : 0,
      'note': item.note
    };
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', item.id);
    try {
      return await this.store.update(bucket, predicates);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PackingDB] update failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }

  // 更新勾选状态
  async updateChecked(id: number, checked: boolean): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const bucket: relationalStore.ValuesBucket = {
      'checked': checked ? 1 : 0
    };
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', id);
    try {
      return await this.store.update(bucket, predicates);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PackingDB] update failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }

  // 删除一条
  async deleteItem(id: number): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', id);
    try {
      return await this.store.delete(predicates);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PackingDB] delete failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }
}
