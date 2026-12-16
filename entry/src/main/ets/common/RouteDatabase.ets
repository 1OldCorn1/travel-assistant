import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

export interface RouteItem {
  id: number;
  title: string;
  from: string;
  to: string;
  distance: string;
  duration: string;
  transport: string;
  startTime: string;   // 出发时间
  waypoints: string;   // 途径地点，逗号分隔
}

export interface RouteInput {
  title: string;
  from: string;
  to: string;
  distance: string;
  duration: string;
  transport: string;
  startTime: string;
  waypoints: string;
}

const STORE_CONFIG: relationalStore.StoreConfig = {
  name: 'TravelAssistant.db',
  securityLevel: relationalStore.SecurityLevel.S1
};

const TABLE_NAME: string = 'routes';

const CREATE_TABLE_SQL: string = `CREATE TABLE IF NOT EXISTS routes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  from_place TEXT NOT NULL,
  to_place TEXT NOT NULL,
  distance TEXT,
  duration TEXT,
  transport TEXT,
  start_time TEXT,
  waypoints TEXT
)`;

const COLUMNS: string[] = [
  'id', 'title', 'from_place', 'to_place',
  'distance', 'duration', 'transport', 'start_time', 'waypoints'
];

export class RouteDatabase {
  private static instance: RouteDatabase = new RouteDatabase();
  private store: relationalStore.RdbStore | null = null;

  static getInstance(): RouteDatabase {
    return RouteDatabase.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.store !== null) {
      return;
    }
    try {
      const opened: relationalStore.RdbStore =
        await relationalStore.getRdbStore(context, STORE_CONFIG);
      await opened.executeSql(CREATE_TABLE_SQL);
      // 兼容旧表：列已存在时 ALTER 会报错，忽略即可
      try {
        await opened.executeSql('ALTER TABLE routes ADD COLUMN start_time TEXT');
      } catch (err) {
        // 列已存在，忽略
      }
      try {
        await opened.executeSql('ALTER TABLE routes ADD COLUMN waypoints TEXT');
      } catch (err) {
        // 列已存在，忽略
      }
      this.store = opened;   // 全部成功才提交
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[RouteDB] init failed, code=${e.code}, msg=${e.message}`);
      this.store = null;     // 失败后仍允许重试
    }
  }

  async addRoute(input: RouteInput): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const bucket: relationalStore.ValuesBucket = {
      'title': input.title,
      'from_place': input.from,
      'to_place': input.to,
      'distance': input.distance,
      'duration': input.duration,
      'transport': input.transport,
      'start_time': input.startTime,
      'waypoints': input.waypoints
    };
    try {
      const rowId: number = await this.store.insert(TABLE_NAME, bucket);
      return rowId;
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[RouteDB] insert failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }

  // 【新增】修改路线（按 id 更新），返回受影响行数
  async updateRoute(id: number, input: RouteInput): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const bucket: relationalStore.ValuesBucket = {
      'title': input.title,
      'from_place': input.from,
      'to_place': input.to,
      'distance': input.distance,
      'duration': input.duration,
      'transport': input.transport,
      'start_time': input.startTime,
      'waypoints': input.waypoints
    };
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', id);
    try {
      return await this.store.update(bucket, predicates);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[RouteDB] update failed, code=${e.code}, msg=${e.message}`);
      return -1;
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

  async queryAll(): Promise<RouteItem[]> {
    const list: RouteItem[] = [];
    if (this.store === null) {
      return list;
    }
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      predicates.orderByDesc('id');
      const resultSet = await this.store.query(predicates, COLUMNS);
      try {
        while (resultSet.goToNextRow()) {
          const item: RouteItem = {
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            title: this.safeString(resultSet, 'title'),
            from: this.safeString(resultSet, 'from_place'),
            to: this.safeString(resultSet, 'to_place'),
            distance: this.safeString(resultSet, 'distance'),
            duration: this.safeString(resultSet, 'duration'),
            transport: this.safeString(resultSet, 'transport'),
            startTime: this.safeString(resultSet, 'start_time'),
            waypoints: this.safeString(resultSet, 'waypoints')
          };
          list.push(item);
        }
      } finally {
        resultSet.close();
      }
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[RouteDB] query failed, code=${e.code}, msg=${e.message}`);
    }
    return list;
  }

  async queryById(id: number): Promise<RouteItem | null> {
    if (this.store === null) {
      return null;
    }
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', id);
    const resultSet = await this.store.query(predicates, COLUMNS);
    let item: RouteItem | null = null;
    try {
      if (resultSet.goToNextRow()) {
        item = {
          id: resultSet.getLong(resultSet.getColumnIndex('id')),
          title: this.safeString(resultSet, 'title'),
          from: this.safeString(resultSet, 'from_place'),
          to: this.safeString(resultSet, 'to_place'),
          distance: this.safeString(resultSet, 'distance'),
          duration: this.safeString(resultSet, 'duration'),
          transport: this.safeString(resultSet, 'transport'),
          startTime: this.safeString(resultSet, 'start_time'),
          waypoints: this.safeString(resultSet, 'waypoints')
        };
      }
    } finally {
      resultSet.close();
    }
    return item;
  }

  async deleteRoute(id: number): Promise<number> {
    if (this.store === null) {
      return -1;
    }
    const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
    predicates.equalTo('id', id);
    try {
      return await this.store.delete(predicates);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[RouteDB] delete failed, code=${e.code}, msg=${e.message}`);
      return -1;
    }
  }

  // 打印整张表到 Log 窗口，方便调试
  async dumpTable(): Promise<void> {
    const list: RouteItem[] = await this.queryAll();
    console.info('===== routes 表数据 =====');
    if (list.length === 0) {
      console.info('（空表，暂无数据）');
    } else {
      for (let i = 0; i < list.length; i++) {
        const item: RouteItem = list[i];
        console.info(
          `第${i + 1}行 | id=${item.id} | 名称=${item.title} | ` +
            `起点=${item.from} | 终点=${item.to} | ` +
            `距离=${item.distance} | 时长=${item.duration} | 交通=${item.transport} | ` +
            `出发=${item.startTime} | 途径=${item.waypoints}`
        );
      }
    }
    console.info(`===== 共 ${list.length} 行 =====`);

    if (this.store !== null) {
      try {
        const sqlResult = await this.store.querySql(
          'SELECT sql FROM sqlite_master WHERE type="table" AND name="routes"'
        );
        try {
          while (sqlResult.goToNextRow()) {
            console.info('建表语句: ' + sqlResult.getString(0));
          }
        } finally {
          sqlResult.close();
        }
      } catch (err) {
        // 查询建表语句失败不影响主流程
      }
    }
  }
}
