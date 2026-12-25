import {
  AutomationRule,
  CompareOperator,
  ConditionField,
  DeviceAction,
  DeviceState,
  PRIORITY_MAX,
  PRIORITY_MIN,
  RuleCondition
} from '../../common/models/Models';
import { AppStore } from '../../common/state/AppStore';
import { DeviceService } from '../devices/DeviceService';

export class RuleService {
  static getAll(): AutomationRule[] {
    return AppStore.getInstance().state.rules;
  }

  static findById(ruleId: string): AutomationRule | undefined {
    return AppStore.getInstance().state.rules.find((rule: AutomationRule) => rule.id === ruleId);
  }

  static fieldLabel(field: ConditionField): string {
    if (field === 'temperature') {
      return '温度';
    }
    if (field === 'humidity') {
      return '湿度';
    }
    if (field === 'illumination') {
      return '光照';
    }
    return '夜间模式';
  }

  static fieldUnit(field: ConditionField): string {
    if (field === 'temperature') {
      return '℃';
    }
    if (field === 'humidity') {
      return '%';
    }
    if (field === 'illumination') {
      return ' lux';
    }
    return '';
  }

  static operatorLabel(operator: CompareOperator): string {
    if (operator === '>=') {
      return '≥';
    }
    if (operator === '<=') {
      return '≤';
    }
    if (operator === '==') {
      return '=';
    }
    return operator;
  }

  static conditionText(condition: RuleCondition): string {
    if (condition.field === 'nightMode') {
      return `夜间模式 = ${condition.value === true ? '开' : '关'}`;
    }
    return `${RuleService.fieldLabel(condition.field)} ${RuleService.operatorLabel(condition.operator)} ${condition.value}${RuleService.fieldUnit(condition.field)}`;
  }

  static conditionSummary(rule: AutomationRule): string {
    if (rule.conditions.length === 0) {
      return '无条件';
    }
    const parts: string[] = rule.conditions.map((condition: RuleCondition) => RuleService.conditionText(condition));
    return parts.join(rule.logic === 'AND' ? ' 且 ' : ' 或 ');
  }

  static actionText(action: DeviceAction): string {
    const device: DeviceState | undefined = DeviceService.findDevice(action.deviceId);
    const name: string = device === undefined ? action.deviceId : device.deviceName;
    if (action.actionType === 'setPower') {
      return `${name}${action.value === true ? '开启' : '关闭'}`;
    }
    if (action.actionType === 'setValue') {
      return `${name}设为 ${action.value}`;
    }
    const mode: string = action.value === 'cool' ? '制冷' : action.value === 'heat' ? '制热' : '自动';
    return `${name}切换${mode}模式`;
  }

  static actionSummary(rule: AutomationRule): string {
    if (rule.actions.length === 0) {
      return '无动作';
    }
    const parts: string[] = rule.actions.map((action: DeviceAction) => RuleService.actionText(action));
    return parts.join('，');
  }

  /** 返回空字符串表示校验通过。 */
  static validate(rule: AutomationRule): string {
    if (rule.name.trim().length === 0) {
      return '规则名称不能为空';
    }
    if (!Number.isInteger(rule.priority) || rule.priority < PRIORITY_MIN || rule.priority > PRIORITY_MAX) {
      return `优先级必须为 ${PRIORITY_MIN}–${PRIORITY_MAX} 的整数`;
    }
    if (rule.conditions.length === 0) {
      return '至少需要一条条件';
    }
    for (let i = 0; i < rule.conditions.length; i++) {
      const condition: RuleCondition = rule.conditions[i];
      if (condition.field === 'nightMode') {
        if (typeof condition.value !== 'boolean') {
          return '夜间模式条件必须为布尔值';
        }
      } else {
        if (typeof condition.value !== 'number' || !Number.isFinite(condition.value)) {
          return '条件数值必须为数字';
        }
      }
    }
    if (rule.actions.length === 0) {
      return '至少需要一条动作';
    }
    for (let i = 0; i < rule.actions.length; i++) {
      const action: DeviceAction = rule.actions[i];
      const device: DeviceState | undefined = DeviceService.findDevice(action.deviceId);
      if (device === undefined) {
        return `动作引用的设备 ${action.deviceId} 不存在`;
      }
      if (action.actionType === 'setPower' && typeof action.value !== 'boolean') {
        return `${device.deviceName}的开关动作参数类型错误`;
      }
      if (action.actionType === 'setValue') {
        if (typeof action.value !== 'number' || !DeviceService.validateValue(device.deviceType, action.value as number)) {
          return `${device.deviceName}的数值动作超出范围`;
        }
      }
      if (action.actionType === 'setMode' && typeof action.value !== 'string') {
        return `${device.deviceName}的模式动作参数类型错误`;
      }
    }
    return '';
  }

  static saveRule(rule: AutomationRule): string {
    const error: string = RuleService.validate(rule);
    if (error.length > 0) {
      return error;
    }
    const rules: AutomationRule[] = AppStore.getInstance().state.rules;
    const index: number = rules.findIndex((item: AutomationRule) => item.id === rule.id);
    if (index >= 0) {
      rule.updatedAt = Date.now();
      rules[index] = rule;
    } else {
      if (rules.some((item: AutomationRule) => item.id === rule.id)) {
        return '规则 ID 已存在';
      }
      rules.push(rule);
    }
    AppStore.getInstance().persist();
    return '';
  }

  static deleteRule(ruleId: string): boolean {
    const rules: AutomationRule[] = AppStore.getInstance().state.rules;
    const index: number = rules.findIndex((item: AutomationRule) => item.id === ruleId);
    if (index < 0) {
      return false;
    }
    rules.splice(index, 1);
    AppStore.getInstance().persist();
    return true;
  }

  static setEnabled(ruleId: string, enabled: boolean): boolean {
    const rule: AutomationRule | undefined = RuleService.findById(ruleId);
    if (rule === undefined) {
      return false;
    }
    rule.enabled = enabled;
    rule.updatedAt = Date.now();
    AppStore.getInstance().persist();
    return true;
  }

  static sortedRules(): AutomationRule[] {
    const copy: AutomationRule[] = AppStore.getInstance().state.rules.slice();
    copy.sort((a: AutomationRule, b: AutomationRule) => {
      if (b.priority !== a.priority) {
        return b.priority - a.priority;
      }
      return a.id < b.id ? -1 : a.id > b.id ? 1 : 0;
    });
    return copy;
  }

  static createNewRule(): AutomationRule {
    const now: number = Date.now();
    return {
      id: `U${now}`,
      name: '',
      enabled: true,
      priority: 50,
      logic: 'AND',
      conditions: [{ field: 'temperature', operator: '>=', value: 26 }],
      actions: [{ deviceId: 'lamp-01', actionType: 'setPower', value: true }],
      createdAt: now,
      updatedAt: now
    };
  }
}
