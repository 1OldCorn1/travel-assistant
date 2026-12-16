import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

export interface BudgetItem {
  id: number;
  totalBudget: string;
  transport: string;
  hotel: string;
  food: string;
  ticket: string;
  shopping: string;
  other: string;
}

const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'TravelAssistant.db',
  securityLevel: relationalStore.SecurityLevel.S1
};

const TABLE_NAME: string = 'budgets';

// 【改】建表加 plan_id；老库用 ALTER 补列（见 init）
const CREATE_TABLE_SQL: string = `CREATE TABLE IF NOT EXISTS budgets (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  total_budget TEXT,
  transport TEXT,
  hotel TEXT,
  food TEXT,
  ticket TEXT,
  shopping TEXT,
  other TEXT,
  plan_id INTEGER
)`;

const COLUMNS: string[] = [
  'id', 'total_budget', 'transport', 'hotel', 'food', 'ticket', 'shopping', 'other', 'plan_id'
];

export class BudgetDatabase {
  private static instance: BudgetDatabase = new BudgetDatabase();
  private store: relationalStore.RdbStore | null = null;

  static getInstance(): BudgetDatabase {
    return BudgetDatabase.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.store !== null) {
      return;
    }
    try {
      this.store = await relationalStore.getRdbStore(context, STORE_CONFIG);
      await this.store.executeSql(CREATE_TABLE_SQL);
      // 兼容旧库：老表没有 plan_id，补一列（已存在会报错，捕获后忽略）
      try {
        await this.store.executeSql(`ALTER TABLE ${TABLE_NAME} ADD COLUMN plan_id INTEGER`);
      } catch (err) {
        console.info('[BudgetDB] plan_id column already exists');
      }
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[BudgetDB] init failed, code=${e.code}, msg=${e.message}`);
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

  // 【改】按 planId 查该行程的预算（planId=-1 表示"全部行程"汇总视角）
  async queryBudget(planId: number): Promise<BudgetItem | null> {
    if (this.store === null) {
      return null;
    }
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    if (planId >= 0) {
      predicates.equalTo('plan_id', planId);
    }
    predicates.orderByAsc('id');
    const resultSet = await this.store.query(predicates, COLUMNS);
    let item: BudgetItem | null = null;
    try {
      if (resultSet.goToNextRow()) {
        item = {
          id: resultSet.getLong(resultSet.getColumnIndex('id')),
          totalBudget: this.safeString(resultSet, 'total_budget'),
          transport: this.safeString(resultSet, 'transport'),
          hotel: this.safeString(resultSet, 'hotel'),
          food: this.safeString(resultSet, 'food'),
          ticket: this.safeString(resultSet, 'ticket'),
          shopping: this.safeString(resultSet, 'shopping'),
          other: this.safeString(resultSet, 'other')
        };
      }
    } finally {
      resultSet.close();
    }
    return item;
  }

  // 【改】保存该行程的预算，每个 planId 一条记录
  async saveBudget(planId: number, totalBudget: string, amounts: string[]): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const bucket: relationalStore.ValuesBucket = {
      'total_budget': totalBudget,
      'transport': amounts.length > 0 ? amounts[0] : '',
      'hotel': amounts.length > 1 ? amounts[1] : '',
      'food': amounts.length > 2 ? amounts[2] : '',
      'ticket': amounts.length > 3 ? amounts[3] : '',
      'shopping': amounts.length > 4 ? amounts[4] : '',
      'other': amounts.length > 5 ? amounts[5] : '',
      'plan_id': planId
    };
    try {
      const existing: BudgetItem | null = await this.queryBudget(planId);
      if (existing !== null) {
        const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
        predicates.equalTo('id', existing.id);
        return await this.store.update(bucket, predicates);
      } else {
        return await this.store.insert(TABLE_NAME, bucket);
      }
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[BudgetDB] save failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }

  // 【改】只清空该行程的预算
  async clearBudget(planId: number): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    if (planId >= 0) {
      predicates.equalTo('plan_id', planId);
    }
    try {
      return await this.store.delete(predicates);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[BudgetDB] clear failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }

  // 【新增】删除行程时连带删掉它的预算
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
      console.error(`[BudgetDB] deleteByPlan failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }
}
