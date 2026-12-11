import { AppState, AutomationRule, DeviceAction, DeviceState, EnvironmentData, ExecutionLog, RuleCondition } from '../models/Models';

/** 解析本地数据后的结构校验；任意关键字段异常都回退默认数据。 */
export class AppStoreStateGuard {
  private static isFiniteNumber(value: number): boolean {
    return typeof value === 'number' && Number.isFinite(value);
  }

  private static isValidEnvironment(env: EnvironmentData): boolean {
    if (env === null || env === undefined) {
      return false;
    }
    return AppStoreStateGuard.isFiniteNumber(env.temperature) &&
      AppStoreStateGuard.isFiniteNumber(env.humidity) &&
      AppStoreStateGuard.isFiniteNumber(env.illumination) &&
      typeof env.nightMode === 'boolean';
  }

  private static isValidDevice(device: DeviceState): boolean {
    if (device === null || device === undefined) {
      return false;
    }
    return typeof device.deviceId === 'string' && device.deviceId.length > 0 &&
      typeof device.deviceName === 'string' &&
      typeof device.isOn === 'boolean' &&
      AppStoreStateGuard.isFiniteNumber(device.value);
  }

  private static isValidCondition(condition: RuleCondition): boolean {
    if (condition === null || condition === undefined) {
      return false;
    }
    if (condition.field === 'nightMode') {
      return typeof condition.value === 'boolean';
    }
    return AppStoreStateGuard.isFiniteNumber(condition.value as number);
  }

  private static isValidAction(action: DeviceAction): boolean {
    if (action === null || action === undefined) {
      return false;
    }
    return typeof action.deviceId === 'string' && action.deviceId.length > 0;
  }

  private static isValidRule(rule: AutomationRule): boolean {
    if (rule === null || rule === undefined) {
      return false;
    }
    if (typeof rule.id !== 'string' || rule.id.length === 0 || typeof rule.name !== 'string') {
      return false;
    }
    if (!AppStoreStateGuard.isFiniteNumber(rule.priority)) {
      return false;
    }
    if (!Array.isArray(rule.conditions) || !Array.isArray(rule.actions)) {
      return false;
    }
    for (let i = 0; i < rule.conditions.length; i++) {
      if (!AppStoreStateGuard.isValidCondition(rule.conditions[i])) {
        return false;
      }
    }
    for (let i = 0; i < rule.actions.length; i++) {
      if (!AppStoreStateGuard.isValidAction(rule.actions[i])) {
        return false;
      }
    }
    return true;
  }

  private static isValidLog(log: ExecutionLog): boolean {
    if (log === null || log === undefined) {
      return false;
    }
    return typeof log.id === 'string' && typeof log.ruleId === 'string' &&
      typeof log.result === 'string' && AppStoreStateGuard.isFiniteNumber(log.timestamp);
  }

  static isValidState(state: AppState): boolean {
    if (state === null || state === undefined) {
      return false;
    }
    if (!AppStoreStateGuard.isValidEnvironment(state.environment)) {
      return false;
    }
    if (!Array.isArray(state.devices) || state.devices.length === 0) {
      return false;
    }
    for (let i = 0; i < state.devices.length; i++) {
      if (!AppStoreStateGuard.isValidDevice(state.devices[i])) {
        return false;
      }
    }
    if (!Array.isArray(state.rules)) {
      return false;
    }
    for (let i = 0; i < state.rules.length; i++) {
      if (!AppStoreStateGuard.isValidRule(state.rules[i])) {
        return false;
      }
    }
    if (!Array.isArray(state.logs)) {
      return false;
    }
    for (let i = 0; i < state.logs.length; i++) {
      if (!AppStoreStateGuard.isValidLog(state.logs[i])) {
        return false;
      }
    }
    return typeof state.currentSceneId === 'string';
  }
}
