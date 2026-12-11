/**
 * 智宿联动 - 统一数据模型
 * 所有模块共享，字段变更需与 SRS 第 6 章保持一致。
 */

export type DeviceType = 'lamp' | 'fan' | 'airConditioner' | 'curtain';

export type ConditionField = 'temperature' | 'humidity' | 'illumination' | 'nightMode';

export type CompareOperator = '>' | '>=' | '<' | '<=' | '==';

export type LogicOperator = 'AND' | 'OR';

export type ActionType = 'setPower' | 'setValue' | 'setMode';

export type LogResult = 'success' | 'notMatched' | 'disabled' | 'conflictSkipped' | 'failed';

export interface EnvironmentData {
  temperature: number;
  humidity: number;
  illumination: number;
  nightMode: boolean;
}

export interface DeviceState {
  deviceId: string;
  deviceName: string;
  deviceType: DeviceType;
  isOn: boolean;
  value: number;
  mode?: string;
}

export interface RuleCondition {
  field: ConditionField;
  operator: CompareOperator;
  value: number | boolean;
}

export interface DeviceAction {
  deviceId: string;
  actionType: ActionType;
  value: number | boolean | string;
}

export interface AutomationRule {
  id: string;
  name: string;
  enabled: boolean;
  priority: number;
  logic: LogicOperator;
  conditions: RuleCondition[];
  actions: DeviceAction[];
  createdAt: number;
  updatedAt: number;
}

export interface ExecutionLog {
  id: string;
  ruleId: string;
  ruleName: string;
  triggerReason: string;
  actionDescription: string;
  result: LogResult;
  detail: string;
  timestamp: number;
}

export interface ScenePreset {
  id: string;
  name: string;
  description: string;
  environment: EnvironmentData;
}

export interface AppState {
  environment: EnvironmentData;
  devices: DeviceState[];
  rules: AutomationRule[];
  logs: ExecutionLog[];
  currentSceneId: string;
}

export interface EngineSummary {
  matched: number;
  success: number;
  conflict: number;
  failed: number;
}

export interface EngineResult {
  logs: ExecutionLog[];
  summary: EngineSummary;
}

export interface ActionResult {
  ok: boolean;
  message: string;
}

export const TEMP_MIN: number = 10;
export const TEMP_MAX: number = 40;
export const HUMIDITY_MIN: number = 20;
export const HUMIDITY_MAX: number = 90;
export const ILLUMINATION_MIN: number = 0;
export const ILLUMINATION_MAX: number = 1000;
export const PRIORITY_MIN: number = 1;
export const PRIORITY_MAX: number = 100;
export const MAX_LOG_COUNT: number = 200;
