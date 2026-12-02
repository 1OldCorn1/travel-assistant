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
}

export interface RouteInput {
  title: string;
  from: string;
  to: string;
  distance: string;
  duration: string;
  transport: string;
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
  transport TEXT
)`;

const COLUMNS: string[] = [
  'id', 'title', 'from_place', 'to_place', 'distance', 'duration', 'transport'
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
      this.store = await relationalStore.getRdbStore(context, STORE_CONFIG);
      await this.store.executeSql(CREATE_TABLE_SQL);
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[RouteDB] init failed, code=${e.code}, msg=${e.message}`);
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
      'transport': input.transport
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

  async queryAll(): Promise<RouteItem[]> {
    const list: RouteItem[] = [];
    if (this.store === null) {
      return list;
    }
    try {
      const predicates = new relationalStore.RdbPredicates(TABLE_NAME);
      predicates.orderByDesc('id');
      const resultSet = await this.store.query(predicates, COLUMNS);
      while (resultSet.goToNextRow()) {
        const item: RouteItem = {
          id: resultSet.getLong(resultSet.getColumnIndex('id')),
          title: resultSet.getString(resultSet.getColumnIndex('title')),
          from: resultSet.getString(resultSet.getColumnIndex('from_place')),
          to: resultSet.getString(resultSet.getColumnIndex('to_place')),
          distance: resultSet.getString(resultSet.getColumnIndex('distance')),
          duration: resultSet.getString(resultSet.getColumnIndex('duration')),
          transport: resultSet.getString(resultSet.getColumnIndex('transport'))
        };
        list.push(item);
      }
      resultSet.close();
    } catch (err) {
      const e = err as BusinessError;
      console.error(`[RouteDB] query failed, code=${e.code}, msg=${e.message}`);
    }
    return list;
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
}
