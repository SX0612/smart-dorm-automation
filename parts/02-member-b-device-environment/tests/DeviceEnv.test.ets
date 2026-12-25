import { describe, beforeEach, it, expect } from '@ohos/hypium';
import { AppStore } from '../main/ets/common/state/AppStore';
import { createDefaultState } from '../main/ets/common/models/Defaults';
import { EnvironmentService } from '../main/ets/features/environment/EnvironmentService';

/** 成员B（02）设备管理与环境模拟：正常、边界、异常各一条。 */
export default function deviceEnvTest() {
  describe('DeviceEnvTest', () => {
    beforeEach(() => {
      AppStore.getInstance().state = createDefaultState();
    });

    // B01 正常：温度从 26 调整到 30，内存状态同步更新
    it('B01_environment_update', 0, () => {
      const error: string = EnvironmentService.update({
        temperature: 30, humidity: 55, illumination: 300, nightMode: false
      });
      expect(error).assertEqual('');
      expect(AppStore.getInstance().getEnvironment().temperature).assertEqual(30);
    });

    // B02 边界：温度 10℃ 和 40℃ 均被接受
    it('B02_environment_bounds', 0, () => {
      expect(EnvironmentService.update({
        temperature: 10, humidity: 20, illumination: 0, nightMode: false
      })).assertEqual('');
      expect(AppStore.getInstance().getEnvironment().temperature).assertEqual(10);
      expect(EnvironmentService.update({
        temperature: 40, humidity: 90, illumination: 1000, nightMode: true
      })).assertEqual('');
      expect(AppStore.getInstance().getEnvironment().temperature).assertEqual(40);
    });

    // B03 异常：温度 45℃ 被拒绝，原状态不被污染
    it('B03_environment_reject', 0, () => {
      const error: string = EnvironmentService.update({
        temperature: 45, humidity: 55, illumination: 300, nightMode: false
      });
      expect(error.length > 0).assertTrue();
      expect(AppStore.getInstance().getEnvironment().temperature).assertEqual(26);
    });
  });
}
