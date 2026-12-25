import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { StorageService, LastRunInfo } from '../common/storage/StorageService';
import { PreferencesPersister } from '../common/storage/PreferencesPersister';
import { AppStore } from '../common/state/AppStore';
import { AppState, MAX_LOG_COUNT } from '../common/models/Models';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    hilog.info(DOMAIN, 'smartDorm', '%{public}s', 'Ability onCreate');
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'smartDorm', '%{public}s', 'Ability onDestroy');
  }

  /** 先恢复本地数据再加载首页，避免首帧使用默认数据覆盖已保存状态。 */
  private async bootstrap(windowStage: window.WindowStage): Promise<void> {
    try {
      await StorageService.init(this.context);
      const saved: AppState | undefined = await StorageService.loadAppState();
      if (saved !== undefined) {
        if (saved.logs.length > MAX_LOG_COUNT) {
          saved.logs.splice(MAX_LOG_COUNT, saved.logs.length - MAX_LOG_COUNT);
        }
        AppStore.getInstance().state = saved;
      }
      const lastRun: LastRunInfo | undefined = await StorageService.loadLastRun();
      if (lastRun !== undefined) {
        AppStore.getInstance().lastRunSummary = lastRun.summary;
        AppStore.getInstance().lastRunTime = lastRun.time;
      }
      AppStore.getInstance().setPersister(new PreferencesPersister());
    } catch (error) {
      hilog.error(DOMAIN, 'smartDorm', 'restore state failed: %{public}s', JSON.stringify(error));
    }
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'smartDorm', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'smartDorm', 'Succeeded in loading the content.');
    });
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, 'smartDorm', '%{public}s', 'Ability onWindowStageCreate');
    this.bootstrap(windowStage);
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'smartDorm', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, 'smartDorm', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, 'smartDorm', '%{public}s', 'Ability onBackground');
  }
}
