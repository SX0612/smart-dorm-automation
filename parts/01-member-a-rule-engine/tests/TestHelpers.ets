import { AutomationRule, DeviceAction, RuleCondition } from '../main/ets/common/models/Models';

export function buildRule(id: string, priority: number, conditions: RuleCondition[],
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
