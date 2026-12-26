import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { AppState } from '../models/Models';
import { AppStoreStateGuard } from './StateGuard';

const STORE_NAME: string = 'smart_dorm_store';
const KEY_STATE: string = 'app_state';
const KEY_LAST_RUN: string = 'last_run';

export interface LastRunInfo {
  summary: string;
  time: number;
}

/**
 * 所有本地读写都集中在这里，页面与业务服务不直接调用 Preferences。
 * 解析失败、字段缺失或写入异常均被捕获，调用方可回退默认数据。
 */
export class StorageService {
  private static store: preferences.Preferences | undefined = undefined;

  static async init(context: common.Context): Promise<boolean> {
    try {
      StorageService.store = await preferences.getPreferences(context, { name: STORE_NAME });
      return true;
    } catch (error) {
      StorageService.store = undefined;
      return false;
    }
  }

  static async loadAppState(): Promise<AppState | undefined> {
    const store: preferences.Preferences | undefined = StorageService.store;
    if (store === undefined) {
      return undefined;
    }
    try {
      const raw: preferences.ValueType = await store.get(KEY_STATE, '');
      if (typeof raw !== 'string' || raw.length === 0) {
        return undefined;
      }
      const parsed: AppState = JSON.parse(raw) as AppState;
      if (!AppStoreStateGuard.isValidState(parsed)) {
        return undefined;
      }
      return parsed;
    } catch (error) {
      return undefined;
    }
  }

  static async saveAppState(state: AppState): Promise<boolean> {
    const store: preferences.Preferences | undefined = StorageService.store;
    if (store === undefined) {
      return false;
    }
    try {
      await store.put(KEY_STATE, JSON.stringify(state));
      await store.flush();
      return true;
    } catch (error) {
      return false;
    }
  }

  static async loadLastRun(): Promise<LastRunInfo | undefined> {
    const store: preferences.Preferences | undefined = StorageService.store;
    if (store === undefined) {
      return undefined;
    }
    try {
      const raw: preferences.ValueType = await store.get(KEY_LAST_RUN, '');
      if (typeof raw !== 'string' || raw.length === 0) {
        return undefined;
      }
      const parsed: LastRunInfo = JSON.parse(raw) as LastRunInfo;
      if (typeof parsed.summary !== 'string' || !Number.isFinite(parsed.time)) {
        return undefined;
      }
      return parsed;
    } catch (error) {
      return undefined;
    }
  }

  static async saveLastRun(info: LastRunInfo): Promise<boolean> {
    const store: preferences.Preferences | undefined = StorageService.store;
    if (store === undefined) {
      return false;
    }
    try {
      await store.put(KEY_LAST_RUN, JSON.stringify(info));
      await store.flush();
      return true;
    } catch (error) {
      return false;
    }
  }

  static async clear(): Promise<void> {
    const store: preferences.Preferences | undefined = StorageService.store;
    if (store === undefined) {
      return;
    }
    try {
      await store.delete(KEY_STATE);
      await store.delete(KEY_LAST_RUN);
      await store.flush();
    } catch (error) {
      // 清理失败不影响运行态
    }
  }
}
