import { AppState } from '../models/Models';
import { StatePersister } from '../state/StatePersister';
import { AppStore } from '../state/AppStore';
import { StorageService } from './StorageService';

/** Preferences 实现：仅供真实运行环境使用，领域层不直接依赖。 */
export class PreferencesPersister implements StatePersister {
  saveState(state: AppState): void {
    StorageService.saveAppState(state).then((ok: boolean) => {
      AppStore.getInstance().lastSaveFailed = !ok;
    });
  }

  saveLastRun(summary: string, time: number): void {
    StorageService.saveLastRun({ summary: summary, time: time }).then((ok: boolean) => {
      AppStore.getInstance().lastSaveFailed = !ok;
    });
  }
}
