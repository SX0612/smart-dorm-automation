import { describe, beforeEach, it, expect } from '@ohos/hypium';
import { AppStore } from '../main/ets/common/state/AppStore';
import { AppStoreStateGuard } from '../main/ets/common/storage/StateGuard';
import {
  AppState,
  AutomationRule,
  DeviceAction,
  DeviceState,
  EngineResult,
  EnvironmentData,
  RuleCondition
} from '../main/ets/common/models/Models';
import { createDefaultState } from '../main/ets/common/models/Defaults';
import { ConditionEvaluator } from '../main/ets/features/engine/ConditionEvaluator';
import { RuleEngine } from '../main/ets/features/engine/RuleEngine';
import { EnvironmentService } from '../main/ets/features/environment/EnvironmentService';
import { RuleService } from '../main/ets/features/rules/RuleService';
import { DeviceService } from '../main/ets/features/devices/DeviceService';

function buildRule(id: string, priority: number, conditions: RuleCondition[],
  actions: DeviceAction[]): AutomationRule {
  const now: number = Date.now();
  return {
    id: id,
    name: `测试规则${id}`,
    enabled: true,
    priority: priority,
    logic: 'AND',
    conditions: conditions,
    actions: actions,
    createdAt: now,
    updatedAt: now
  };
}

export default function smartDormTest() {
  describe('SmartDormCoreTest', () => {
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

    // C01 正常：规则保存后经序列化（Mock 本地存储）重新加载，字段完整恢复
    it('C01_rule_persist_roundtrip', 0, () => {
      const rule: AutomationRule = buildRule('T09', 66,
        [{ field: 'illumination', operator: '<=', value: 30 }],
        [{ deviceId: 'lamp-01', actionType: 'setPower', value: true }]);
      expect(RuleService.saveRule(rule)).assertEqual('');
      const json: string = JSON.stringify(AppStore.getInstance().state);
      const loaded: AppState = JSON.parse(json) as AppState;
      expect(AppStoreStateGuard.isValidState(loaded)).assertTrue();
      const found: AutomationRule | undefined =
        loaded.rules.find((item: AutomationRule) => item.id === 'T09');
      expect(found !== undefined).assertTrue();
      if (found !== undefined) {
        expect(found.priority).assertEqual(66);
        expect(found.conditions.length).assertEqual(1);
        expect(found.actions.length).assertEqual(1);
        expect(found.actions[0].deviceId).assertEqual('lamp-01');
      }
    });

    // C02 边界：同优先级两条规则同时匹配，按 ruleId 字典序稳定执行
    it('C02_same_priority_stable', 0, () => {
      const env: EnvironmentData = { temperature: 30, humidity: 55, illumination: 300, nightMode: false };
      const ruleB: AutomationRule = buildRule('TB', 50,
        [{ field: 'temperature', operator: '>=', value: 28 }],
        [{ deviceId: 'fan-01', actionType: 'setValue', value: 2 }]);
      const ruleA: AutomationRule = buildRule('TA', 50,
        [{ field: 'temperature', operator: '>=', value: 28 }],
        [{ deviceId: 'curtain-01', actionType: 'setValue', value: 50 }]);
      const result: EngineResult = RuleEngine.runRules([ruleB, ruleA], env, AppStore.getInstance().getDevices());
      expect(result.summary.success).assertEqual(2);
      expect(result.logs[0].ruleId).assertEqual('TA');
      expect(result.logs[1].ruleId).assertEqual('TB');
    });

    // C03 异常：损坏或字段缺失的本地数据判定为无效，调用方回退默认状态
    it('C03_corrupt_data_fallback', 0, () => {
      let broken: AppState | undefined = undefined;
      try {
        broken = JSON.parse('{"environment":{"temperature":"bad"}}') as AppState;
      } catch (error) {
        broken = undefined;
      }
      expect(broken === undefined || !AppStoreStateGuard.isValidState(broken)).assertTrue();
      expect(AppStoreStateGuard.isValidState(createDefaultState())).assertTrue();
    });
  });
}
