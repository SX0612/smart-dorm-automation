import {
  ActionResult,
  AutomationRule,
  DeviceAction,
  DeviceState,
  EngineResult,
  EngineSummary,
  EnvironmentData,
  ExecutionLog
} from '../../common/models/Models';
import { DeviceService } from '../devices/DeviceService';
import { RuleService } from '../rules/RuleService';
import { ConditionEvaluator } from './ConditionEvaluator';
import { ConflictResolver } from './ConflictResolver';

export class RuleEngine {
  /**
   * 执行一轮自动化：
   * 1. 使用传入的环境快照，规则评估期间不再读取设备/环境的新值；
   * 2. 匹配规则按优先级降序、ruleId 字典序升序排序；
   * 3. 同一设备同一类动作由高优先级规则先占用，低优先级记为冲突跳过。
   */
  static runRules(rules: AutomationRule[], env: EnvironmentData, devices: DeviceState[]): EngineResult {
    const snapshot: EnvironmentData = {
      temperature: env.temperature,
      humidity: env.humidity,
      illumination: env.illumination,
      nightMode: env.nightMode
    };
    const ordered: AutomationRule[] = rules.slice();
    ordered.sort((a: AutomationRule, b: AutomationRule) => {
      if (b.priority !== a.priority) {
        return b.priority - a.priority;
      }
      return a.id < b.id ? -1 : a.id > b.id ? 1 : 0;
    });

    const logs: ExecutionLog[] = [];
    const summary: EngineSummary = { matched: 0, success: 0, conflict: 0, failed: 0 };
    const matchedRules: AutomationRule[] = [];
    const baseTime: number = Date.now();
    let seq: number = 0;

    for (let i = 0; i < ordered.length; i++) {
      const rule: AutomationRule = ordered[i];
      if (!rule.enabled) {
        logs.push({
          id: `L${baseTime}-${seq++}`,
          ruleId: rule.id,
          ruleName: rule.name,
          triggerReason: '规则已停用',
          actionDescription: RuleService.actionSummary(rule),
          result: 'disabled',
          detail: '本轮未参与条件判断',
          timestamp: baseTime + seq
        });
        continue;
      }
      const isMatched: boolean = ConditionEvaluator.evaluateAll(rule.conditions, rule.logic, snapshot);
      if (!isMatched) {
        logs.push({
          id: `L${baseTime}-${seq++}`,
          ruleId: rule.id,
          ruleName: rule.name,
          triggerReason: ConditionEvaluator.triggerReason(rule, snapshot, false),
          actionDescription: RuleService.actionSummary(rule),
          result: 'notMatched',
          detail: '条件未满足，未生成动作',
          timestamp: baseTime + seq
        });
        continue;
      }
      matchedRules.push(rule);
    }
    summary.matched = matchedRules.length;

    const resolver: ConflictResolver = new ConflictResolver();
    for (let i = 0; i < matchedRules.length; i++) {
      const rule: AutomationRule = matchedRules[i];
      const reason: string = ConditionEvaluator.triggerReason(rule, snapshot, true);
      for (let j = 0; j < rule.actions.length; j++) {
        const action: DeviceAction = rule.actions[j];
        const description: string = RuleService.actionText(action);
        if (resolver.isConflicted(action)) {
          summary.conflict++;
          logs.push({
            id: `L${baseTime}-${seq++}`,
            ruleId: rule.id,
            ruleName: rule.name,
            triggerReason: reason,
            actionDescription: description,
            result: 'conflictSkipped',
            detail: `${resolver.conflictWith(action)}，本动作已跳过`,
            timestamp: baseTime + seq
          });
          continue;
        }
        const result: ActionResult = DeviceService.applyAction(action);
        if (result.ok) {
          resolver.claim(action, rule);
          summary.success++;
          logs.push({
            id: `L${baseTime}-${seq++}`,
            ruleId: rule.id,
            ruleName: rule.name,
            triggerReason: reason,
            actionDescription: description,
            result: 'success',
            detail: result.message,
            timestamp: baseTime + seq
          });
        } else {
          summary.failed++;
          logs.push({
            id: `L${baseTime}-${seq++}`,
            ruleId: rule.id,
            ruleName: rule.name,
            triggerReason: reason,
            actionDescription: description,
            result: 'failed',
            detail: result.message,
            timestamp: baseTime + seq
          });
        }
      }
    }

    return { logs: logs, summary: summary };
  }
}
