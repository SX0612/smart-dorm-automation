import { ActionType, AutomationRule, DeviceAction } from '../../common/models/Models';

export interface ActionClaim {
  deviceId: string;
  actionType: ActionType;
  ruleId: string;
  ruleName: string;
  priority: number;
}

/**
 * 同一轮执行中，同一设备的同一类动作视为互斥；
 * 由已排序的高优先级规则先占用，低优先级规则只能跳过。
 */
export class ConflictResolver {
  private claims: ActionClaim[] = [];

  private findClaim(action: DeviceAction): ActionClaim | undefined {
    return this.claims.find((claim: ActionClaim) =>
      claim.deviceId === action.deviceId && claim.actionType === action.actionType);
  }

  isConflicted(action: DeviceAction): boolean {
    return this.findClaim(action) !== undefined;
  }

  conflictWith(action: DeviceAction): string {
    const claim: ActionClaim | undefined = this.findClaim(action);
    return claim === undefined ? '' : `已被更高优先级规则「${claim.ruleName}」占用`;
  }

  claim(action: DeviceAction, rule: AutomationRule): void {
    this.claims.push({
      deviceId: action.deviceId,
      actionType: action.actionType,
      ruleId: rule.id,
      ruleName: rule.name,
      priority: rule.priority
    });
  }

  reset(): void {
    this.claims = [];
  }
}
