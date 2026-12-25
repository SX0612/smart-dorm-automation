import { describe, beforeEach, it, expect } from '@ohos/hypium';
import { AppStore } from '../main/ets/common/state/AppStore';
import { AppStoreStateGuard } from '../main/ets/common/storage/StateGuard';
import { createDefaultState } from '../main/ets/common/models/Defaults';
import {
  AppState,
  AutomationRule,
  EngineResult,
  EnvironmentData
} from '../main/ets/common/models/Models';
import { RuleService } from '../main/ets/features/rules/RuleService';
import { RuleEngine } from '../main/ets/features/engine/RuleEngine';
import { buildRule } from './TestHelpers';

/** 成员C（03）规则管理、持久化与日志：正常、边界、异常各一条。 */
export default function storageLogTest() {
  describe('StorageLogTest', () => {
    beforeEach(() => {
      AppStore.getInstance().state = createDefaultState();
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
