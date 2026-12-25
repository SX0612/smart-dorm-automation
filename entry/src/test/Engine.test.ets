import { describe, beforeEach, it, expect } from '@ohos/hypium';
import { AppStore } from '../main/ets/common/state/AppStore';
import { createDefaultState } from '../main/ets/common/models/Defaults';
import {
  AutomationRule,
  DeviceState,
  EngineResult,
  EnvironmentData
} from '../main/ets/common/models/Models';
import { ConditionEvaluator } from '../main/ets/features/engine/ConditionEvaluator';
import { RuleEngine } from '../main/ets/features/engine/RuleEngine';
import { DeviceService } from '../main/ets/features/devices/DeviceService';
import { buildRule } from './TestHelpers';

/** 成员A（01）规则引擎与联动执行：正常、边界、异常各一条。 */
export default function engineTest() {
  describe('EngineTest', () => {
    beforeEach(() => {
      AppStore.getInstance().state = createDefaultState();
    });

    // A01 正常：AND 条件全部成立，规则匹配并执行空调动作
    it('A01_and_rule_matched', 0, () => {
      const env: EnvironmentData = { temperature: 30, humidity: 75, illumination: 300, nightMode: false };
      AppStore.getInstance().setEnvironment(env);
      const rule: AutomationRule = buildRule('T01', 90,
        [{ field: 'temperature', operator: '>=', value: 28 }, { field: 'humidity', operator: '>=', value: 70 }],
        [{ deviceId: 'ac-01', actionType: 'setPower', value: true },
          { deviceId: 'ac-01', actionType: 'setMode', value: 'cool' }]);
      const result: EngineResult = RuleEngine.runRules([rule], env, AppStore.getInstance().getDevices());
      expect(result.summary.matched).assertEqual(1);
      expect(result.summary.success).assertEqual(2);
      const ac: DeviceState | undefined = DeviceService.findDevice('ac-01');
      expect(ac !== undefined).assertTrue();
      if (ac !== undefined) {
        expect(ac.isOn).assertTrue();
        expect(ac.mode).assertEqual('cool');
      }
    });

    // A02 边界：温度恰好 28℃，>= 28 判定成立
    it('A02_temperature_boundary', 0, () => {
      const boundary: EnvironmentData = { temperature: 28, humidity: 55, illumination: 300, nightMode: false };
      const below: EnvironmentData = { temperature: 27.9, humidity: 55, illumination: 300, nightMode: false };
      expect(ConditionEvaluator.evaluate({
        field: 'temperature', operator: '>=', value: 28
      }, boundary)).assertTrue();
      expect(ConditionEvaluator.evaluate({
        field: 'temperature', operator: '>=', value: 28
      }, below)).assertFalse();
    });

    // A03 异常：动作引用不存在的设备，捕获失败并记录，不抛出异常
    it('A03_action_missing_device', 0, () => {
      const env: EnvironmentData = { temperature: 30, humidity: 55, illumination: 300, nightMode: false };
      const rule: AutomationRule = buildRule('T03', 50,
        [{ field: 'temperature', operator: '>=', value: 28 }],
        [{ deviceId: 'ghost-99', actionType: 'setPower', value: true }]);
      const result: EngineResult = RuleEngine.runRules([rule], env, AppStore.getInstance().getDevices());
      expect(result.summary.failed).assertEqual(1);
      expect(result.summary.success).assertEqual(0);
      expect(result.logs.length).assertEqual(1);
      expect(result.logs[0].result).assertEqual('failed');
    });
  });
}
