import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 一条预算记录（6 个分类金额用字符串存，读出来直接填输入框）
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
  name: 'TravelAssistant.db',   // 与路线、计划共用同一个数据库文件
  securityLevel: relationalStore.SecurityLevel.S1
};

const TABLE_NAME: string = 'budgets';

const CREATE_TABLE_SQL: string = `CREATE TABLE IF NOT EXISTS budgets (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  total_budget TEXT,
  transport TEXT,
  hotel TEXT,
  food TEXT,
  ticket TEXT,
  shopping TEXT,
  other TEXT
)`;

const COLUMNS: string[] = [
  'id', 'total_budget', 'transport', 'hotel', 'food', 'ticket', 'shopping', 'other'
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
      const opened: relationalStore.RdbStore =
        await relationalStore.getRdbStore(context, STORE_CONFIG);
      await opened.executeSql(CREATE_TABLE_SQL);
      this.store = opened;
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[BudgetDB] init failed, code=${e.code}, msg=${e.message}`);
      this.store = null;
    }
  }

  // 安全读取字符串列
  private safeString(resultSet: relationalStore.ResultSet, column: string): string {
    const idx: number = resultSet.getColumnIndex(column);
    if (idx < 0) {
      return '';
    }
    try {
      const value: string = resultSet.getString(idx);
      return value;
    } catch (err) {
      return '';
    }
  }

  // 查询当前预算（只保留一条，取 id 最小的那条）
  async queryBudget(): Promise<BudgetItem | null> {
    if (this.store === null) {
      return null;
    }
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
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

  // 保存预算：库里已有记录就更新，没有就插入（始终保持一条）
  async saveBudget(totalBudget: string, amounts: string[]): Promise<number> {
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
      'other': amounts.length > 5 ? amounts[5] : ''
    };
    try {
      const existing: BudgetItem | null = await this.queryBudget();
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

  // 清空预算（删除所有记录）
  async clearBudget(): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    try {
      return await this.store.delete(predicates);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[BudgetDB] clear failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }
}
