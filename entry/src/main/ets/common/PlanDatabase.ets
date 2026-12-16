import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 每日安排：一天一条
export interface DayPlan {
  date: string;     // 日期 yyyy-MM-dd
  content: string;  // 当天安排
}

// 计划条目
export interface PlanItem {
  id: number;
  title: string;
  destination: string;
  startDate: string;
  endDate: string;
  days: DayPlan[];   // 每日安排（由 days_json 解析）
  note: string;
}

// 新增/编辑表单数据
export interface PlanInput {
  title: string;
  destination: string;
  startDate: string;
  endDate: string;
  daysJson: string;  // 每日安排序列化成 JSON 字符串存库
  note: string;
}

const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'TravelAssistant.db',   // 与路线共用同一个数据库文件，不同表
  securityLevel: relationalStore.SecurityLevel.S1
};

const TABLE_NAME: string = 'plans';

const CREATE_TABLE_SQL: string = `CREATE TABLE IF NOT EXISTS plans (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  destination TEXT NOT NULL,
  start_date TEXT,
  end_date TEXT,
  days_json TEXT,
  note TEXT
)`;

const COLUMNS: string[] = [
  'id', 'title', 'destination', 'start_date', 'end_date', 'days_json', 'note'
];

export class PlanDatabase {
  private static instance: PlanDatabase = new PlanDatabase();
  private store: relationalStore.RdbStore | null = null;

  static getInstance(): PlanDatabase {
    return PlanDatabase.instance;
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
      console.error(`[PlanDB] init failed, code=${e.code}, msg=${e.message}`);
      this.store = null;
    }
  }

  // 安全读取字符串列：NULL 时返回空串，避免 getString(NULL) 抛错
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

  // JSON 字符串 -> DayPlan[]，解析失败返回空数组
  private parseDays(json: string): DayPlan[] {
    if (json.trim() === '') {
      return [];
    }
    try {
      const arr: DayPlan[] = JSON.parse(json) as DayPlan[];
      return arr;
    } catch (err) {
      return [];
    }
  }

  private rowToItem(resultSet: relationalStore.ResultSet): PlanItem {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      title: this.safeString(resultSet, 'title'),
      destination: this.safeString(resultSet, 'destination'),
      startDate: this.safeString(resultSet, 'start_date'),
      endDate: this.safeString(resultSet, 'end_date'),
      days: this.parseDays(this.safeString(resultSet, 'days_json')),
      note: this.safeString(resultSet, 'note')
    };
  }

  // 新增
  async addPlan(input: PlanInput): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const bucket: relationalStore.ValuesBucket = {
      'title': input.title,
      'destination': input.destination,
      'start_date': input.startDate,
      'end_date': input.endDate,
      'days_json': input.daysJson,
      'note': input.note
    };
    try {
      const rowId: number = await this.store.insert(TABLE_NAME, bucket);
      return rowId;
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PlanDB] insert failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }

  // 修改（按 id 更新）
  async updatePlan(id: number, input: PlanInput): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const bucket: relationalStore.ValuesBucket = {
      'title': input.title,
      'destination': input.destination,
      'start_date': input.startDate,
      'end_date': input.endDate,
      'days_json': input.daysJson,
      'note': input.note
    };
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', id);
    try {
      return await this.store.update(bucket, predicates);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PlanDB] update failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }

  async queryAll(): Promise<PlanItem[]> {
    const list: PlanItem[] = [];
    if (this.store === null) {
      return list;
    }
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      predicates.orderByDesc('id');
      const resultSet = await this.store.query(predicates, COLUMNS);
      try {
        while (resultSet.goToNextRow()) {
          list.push(this.rowToItem(resultSet));
        }
      } finally {
        resultSet.close();
      }
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PlanDB] query failed, code=${e.code}, msg=${e.message}`);
    }
    return list;
  }

  async queryById(id: number): Promise<PlanItem | null> {
    if (this.store === null) {
      return null;
    }
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', id);
    const resultSet = await this.store.query(predicates, COLUMNS);
    let item: PlanItem | null = null;
    try {
      if (resultSet.goToNextRow()) {
        item = this.rowToItem(resultSet);
      }
    } finally {
      resultSet.close();
    }
    return item;
  }

  async deletePlan(id: number): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', id);
    try {
      return await this.store.delete(predicates);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[PlanDB] delete failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }
}
