import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

export interface PackingItem {
  id: number;
  planId: number;     // 【新增】归属行程 id
  name: string;
  category: string;
  count: number;
  checked: boolean;
  note: string;
}

const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'TravelAssistant.db',
  securityLevel: relationalStore.SecurityLevel.S1
};

const TABLE_NAME: string = 'packing_items';

const CREATE_TABLE_SQL: string = `CREATE TABLE IF NOT EXISTS packing_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  category TEXT,
  count INTEGER,
  checked INTEGER,
  note TEXT,
  plan_id INTEGER
)`;

const COLUMNS: string[] = ['id', 'name', 'category', 'count', 'checked', 'note', 'plan_id'];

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
      this.store = await relationalStore.getRdbStore(context, STORE_CONFIG);
      await this.store.executeSql(CREATE_TABLE_SQL);
      try {
        await this.store.executeSql(`ALTER TABLE ${TABLE_NAME} ADD COLUMN plan_id INTEGER`);
      } catch (err) {
        console.info('[PackingDB] plan_id column already exists');
      }
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PackingDB] init failed, code=${e.code}, msg=${e.message}`);
    }
  }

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

  // 【改】按 planId 查（planId=-1 查全部）
  async queryAll(planId: number): Promise<PackingItem[]> {
    const list: PackingItem[] = [];
    if (this.store === null) {
      return list;
    }
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      if (planId >= 0) {
        predicates.equalTo('plan_id', planId);
      }
      predicates.orderByDesc('id');
      const resultSet = await this.store.query(predicates, COLUMNS);
      try {
        while (resultSet.goToNextRow()) {
          const checkedValue: number = resultSet.getLong(resultSet.getColumnIndex('checked'));
          const countValue: number = resultSet.getLong(resultSet.getColumnIndex('count'));
          const planIdx: number = resultSet.getColumnIndex('plan_id');
          let itemPlan: number = -1;
          try {
            itemPlan = resultSet.getLong(planIdx);
          } catch (err) {
            itemPlan = -1;
          }
          const item: PackingItem = {
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            planId: itemPlan,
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

  // 【改】新增时写入 plan_id
  async addItem(item: PackingItem): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const bucket: relationalStore.ValuesBucket = {
      'name': item.name,
      'category': item.category,
      'count': item.count,
      'checked': item.checked ? 1 : 0,
      'note': item.note,
      'plan_id': item.planId
    };
    try {
      return await this.store.insert(TABLE_NAME, bucket);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PackingDB] insert failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }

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
      console.error(`[PackingDB] updateChecked failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }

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

  // 【新增】删除行程时连带删掉它的行李
  async deleteByPlan(planId: number): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('plan_id', planId);
    try {
      return await this.store.delete(predicates);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PackingDB] deleteByPlan failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }
}
