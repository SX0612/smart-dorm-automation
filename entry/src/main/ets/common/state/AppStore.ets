import { AppState, DeviceState, EnvironmentData } from '../models/Models';
import { createDefaultState } from '../models/Defaults';

/**
 * 内存态全局仓库。页面与服务均通过该单例读写同一份 AppState，
 * 保证首页、设备页、规则页看到的数据一致。
 */
export class AppStore {
  private static instance: AppStore | undefined = undefined;
  state: AppState;
  lastRunSummary: string = '尚未运行自动化';
  lastRunTime: number = 0;

  private constructor() {
    this.state = createDefaultState();
  }

  static getInstance(): AppStore {
    if (AppStore.instance === undefined) {
      AppStore.instance = new AppStore();
    }
    return AppStore.instance;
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
}
