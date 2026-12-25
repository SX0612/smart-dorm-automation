import { AppState } from '../models/Models';

/** 持久化抽象：领域层只依赖该接口，具体实现由应用启动时注入。 */
export interface StatePersister {
  saveState(state: AppState): void;

  saveLastRun(summary: string, time: number): void;
}
