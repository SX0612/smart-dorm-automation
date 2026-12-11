import {
  AutomationRule,
  CompareOperator,
  EnvironmentData,
  LogicOperator,
  RuleCondition
} from '../../common/models/Models';
import { RuleService } from '../rules/RuleService';

export class ConditionEvaluator {
  static compareNumber(left: number, operator: CompareOperator, right: number): boolean {
    switch (operator) {
      case '>':
        return left > right;
      case '>=':
        return left >= right;
      case '<':
        return left < right;
      case '<=':
        return left <= right;
      default:
        return left === right;
    }
  }

  static evaluate(condition: RuleCondition, env: EnvironmentData): boolean {
    if (condition.field === 'nightMode') {
      if (typeof condition.value !== 'boolean') {
        return false;
      }
      const target: boolean = condition.value as boolean;
      if (condition.operator === '==') {
        return env.nightMode === target;
      }
      return false;
    }
    if (typeof condition.value !== 'number' || !Number.isFinite(condition.value as number)) {
      return false;
    }
    const threshold: number = condition.value as number;
    if (condition.field === 'temperature') {
      return ConditionEvaluator.compareNumber(env.temperature, condition.operator, threshold);
    }
    if (condition.field === 'humidity') {
      return ConditionEvaluator.compareNumber(env.humidity, condition.operator, threshold);
    }
    if (condition.field === 'illumination') {
      return ConditionEvaluator.compareNumber(env.illumination, condition.operator, threshold);
    }
    return false;
  }

  static evaluateAll(conditions: RuleCondition[], logic: LogicOperator, env: EnvironmentData): boolean {
    if (conditions.length === 0) {
      return false;
    }
    let matched: number = 0;
    for (let i = 0; i < conditions.length; i++) {
      if (ConditionEvaluator.evaluate(conditions[i], env)) {
        matched++;
      } else if (logic === 'AND') {
        return false;
      }
    }
    if (logic === 'AND') {
      return matched === conditions.length;
    }
    return matched > 0;
  }

  static envValueText(condition: RuleCondition, env: EnvironmentData): string {
    if (condition.field === 'temperature') {
      return `${env.temperature}℃`;
    }
    if (condition.field === 'humidity') {
      return `${env.humidity}%`;
    }
    if (condition.field === 'illumination') {
      return `${env.illumination} lux`;
    }
    return env.nightMode ? '开' : '关';
  }

  static triggerReason(rule: AutomationRule, env: EnvironmentData, matched: boolean): string {
    const parts: string[] = rule.conditions.map((condition: RuleCondition) => {
      if (condition.field === 'nightMode') {
        return `夜间模式${env.nightMode ? '开' : '关'} = ${condition.value === true ? '开' : '关'}`;
      }
      return `${RuleService.fieldLabel(condition.field)}${ConditionEvaluator.envValueText(condition, env)}` +
        `${RuleService.operatorLabel(condition.operator)}${condition.value}${RuleService.fieldUnit(condition.field)}`;
    });
    return `环境 [${parts.join('，')}] ${rule.logic === 'AND' ? '全部' : '任一'}${matched ? '成立' : '不成立'}`;
  }
}
