import { AppState, DeviceState, EnvironmentData } from '../models/Models';
import { createDefaultState } from '../models/Defaults';
import { StatePersister } from './StatePersister';

/**
 * 内存态全局仓库。页面与服务均通过该单例读写同一份 AppState，
 * 保证首页、设备页、规则页看到的数据一致。
 */
export class AppStore {
  private static instance: AppStore | undefined = undefined;
  state: AppState;
  lastRunSummary: string = '尚未运行自动化';
  lastRunTime: number = 0;
  lastSaveFailed: boolean = false;
  private persister: StatePersister | undefined = undefined;

  private constructor() {
    this.state = createDefaultState();
  }

  static getInstance(): AppStore {
    if (AppStore.instance === undefined) {
      AppStore.instance = new AppStore();
    }
    return AppStore.instance;
  }

  /** 应用启动时由 EntryAbility 注入 Preferences 实现；单元测试可不注入。 */
  setPersister(persister: StatePersister): void {
    this.persister = persister;
  }

  getEnvironment(): EnvironmentData {
    return this.state.environment;
  }

  setEnvironment(env: EnvironmentData): void {
    this.state.environment = env;
  }

  getDevices(): DeviceState[] {
    return this.state.devices;
  }

  findDevice(deviceId: string): DeviceState | undefined {
    return this.state.devices.find((item: DeviceState) => item.deviceId === deviceId);
  }

  setScene(sceneId: string): void {
    this.state.currentSceneId = sceneId;
  }

  reset(): void {
    this.state = createDefaultState();
  }

  /** 状态变更后异步落盘；写入失败只置标志位，不影响当前运行态。 */
  persist(): void {
    if (this.persister === undefined) {
      return;
    }
    this.persister.saveState(this.state);
  }

  setLastRun(summary: string, time: number): void {
    this.lastRunSummary = summary;
    this.lastRunTime = time;
    if (this.persister !== undefined) {
      this.persister.saveLastRun(summary, time);
    }
  }
}
