import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import {
  ActionType,
  AutomationRule,
  CompareOperator,
  ConditionField,
  DeviceAction,
  DeviceState,
  RuleCondition
} from '../common/models/Models';
import { AppStore } from '../common/state/AppStore';
import { RuleService } from '../features/rules/RuleService';
import { DeviceService } from '../features/devices/DeviceService';
import { Theme } from '../common/theme/Theme';

interface RuleEditParams {
  ruleId: string;
}

class ConditionDraft {
  field: ConditionField = 'temperature';
  operator: CompareOperator = '>=';
  numberText: string = '26';
  boolValue: boolean = true;
}

class ActionDraft {
  deviceId: string = 'lamp-01';
  actionType: ActionType = 'setPower';
  numberText: string = '1';
  boolValue: boolean = true;
  modeValue: string = 'cool';
}

const FIELDS: ConditionField[] = ['temperature', 'humidity', 'illumination', 'nightMode'];
const FIELD_LABELS: string[] = ['温度', '湿度', '光照', '夜间'];
const OPS: CompareOperator[] = ['>', '>=', '<', '<=', '=='];
const OP_LABELS: string[] = ['>', '≥', '<', '≤', '='];
const ACTION_TYPES: ActionType[] = ['setPower', 'setValue', 'setMode'];
const ACTION_TYPE_LABELS: string[] = ['开关', '数值', '模式'];
const AC_MODE_OPTIONS: string[] = ['cool', 'heat', 'auto'];

@Entry
@Component
struct RuleEditPage {
  @State ruleId: string = '';
  @State ruleName: string = '';
  @State ruleEnabled: boolean = true;
  @State priority: number = 50;
  @State logic: string = 'AND';
  @State conditions: ConditionDraft[] = [new ConditionDraft()];
  @State actions: ActionDraft[] = [new ActionDraft()];
  @State createdAt: number = 0;

  aboutToAppear(): void {
    const raw: Object | undefined = router.getParams();
    if (raw !== undefined) {
      const params: RuleEditParams = raw as RuleEditParams;
      this.ruleId = params.ruleId;
    }
    if (this.ruleId.length > 0) {
      const rule: AutomationRule | undefined = RuleService.findById(this.ruleId);
      if (rule === undefined) {
        promptAction.showToast({ message: '规则不存在', duration: 1500 });
        return;
      }
      this.ruleName = rule.name;
      this.ruleEnabled = rule.enabled;
      this.priority = rule.priority;
      this.logic = rule.logic;
      this.createdAt = rule.createdAt;
      this.conditions = rule.conditions.map((condition: RuleCondition) => {
        const draft: ConditionDraft = new ConditionDraft();
        draft.field = condition.field;
        draft.operator = condition.operator;
        if (typeof condition.value === 'number') {
          draft.numberText = `${condition.value}`;
        } else {
          draft.boolValue = condition.value as boolean;
        }
        return draft;
      });
      this.actions = rule.actions.map((action: DeviceAction) => {
        const draft: ActionDraft = new ActionDraft();
        draft.deviceId = action.deviceId;
        draft.actionType = action.actionType;
        if (typeof action.value === 'number') {
          draft.numberText = `${action.value}`;
        } else if (typeof action.value === 'boolean') {
          draft.boolValue = action.value;
        } else {
          draft.modeValue = action.value as string;
        }
        return draft;
      });
    }
  }

  deviceName(deviceId: string): string {
    const device: DeviceState | undefined = DeviceService.findDevice(deviceId);
    return device === undefined ? deviceId : device.deviceName;
  }

  deviceRange(deviceId: string): string {
    const device: DeviceState | undefined = DeviceService.findDevice(deviceId);
    return device === undefined ? '' : DeviceService.valueRange(device.deviceType);
  }

  addCondition(): void {
    this.conditions = this.conditions.concat([new ConditionDraft()]);
  }

  removeCondition(index: number): void {
    if (this.conditions.length <= 1) {
      promptAction.showToast({ message: '至少保留一条条件', duration: 1500 });
      return;
    }
    const next: ConditionDraft[] = [];
    for (let i = 0; i < this.conditions.length; i++) {
      if (i !== index) {
        next.push(this.conditions[i]);
      }
    }
    this.conditions = next;
  }

  addAction(): void {
    this.actions = this.actions.concat([new ActionDraft()]);
  }

  removeAction(index: number): void {
    if (this.actions.length <= 1) {
      promptAction.showToast({ message: '至少保留一条动作', duration: 1500 });
      return;
    }
    const next: ActionDraft[] = [];
    for (let i = 0; i < this.actions.length; i++) {
      if (i !== index) {
        next.push(this.actions[i]);
      }
    }
    this.actions = next;
  }

  updateConditionField(index: number, field: ConditionField): void {
    const draft: ConditionDraft = this.conditions[index];
    draft.field = field;
    if (field === 'nightMode') {
      draft.operator = '==';
    } else if (draft.operator === '==') {
      draft.operator = '>=';
    }
    this.conditions = this.conditions.slice();
  }

  updateConditionOperator(index: number, operator: CompareOperator): void {
    this.conditions[index].operator = operator;
    this.conditions = this.conditions.slice();
  }

  updateConditionNumber(index: number, text: string): void {
    this.conditions[index].numberText = text;
    this.conditions = this.conditions.slice();
  }

  updateConditionBool(index: number, value: boolean): void {
    this.conditions[index].boolValue = value;
    this.conditions = this.conditions.slice();
  }

  updateActionDevice(index: number, deviceId: string): void {
    const draft: ActionDraft = this.actions[index];
    draft.deviceId = deviceId;
    const device: DeviceState | undefined = DeviceService.findDevice(deviceId);
    if (device !== undefined && draft.actionType === 'setValue') {
      draft.numberText = `${device.value}`;
    }
    this.actions = this.actions.slice();
  }

  updateActionType(index: number, actionType: ActionType): void {
    this.actions[index].actionType = actionType;
    this.actions = this.actions.slice();
  }

  save(): void {
    const name: string = this.ruleName.trim();
    if (name.length === 0) {
      promptAction.showToast({ message: '请填写规则名称', duration: 1800 });
      return;
    }
    if (!Number.isInteger(this.priority) || this.priority < 1 || this.priority > 100) {
      promptAction.showToast({ message: '优先级需为 1–100 的整数', duration: 1800 });
      return;
    }

    const conditions: RuleCondition[] = [];
    for (let i = 0; i < this.conditions.length; i++) {
      const draft: ConditionDraft = this.conditions[i];
      if (draft.field === 'nightMode') {
        conditions.push({ field: draft.field, operator: '==', value: draft.boolValue });
      } else {
        const text: string = draft.numberText.trim();
        const value: number = Number(text);
        if (text.length === 0 || !Number.isFinite(value)) {
          promptAction.showToast({ message: `第 ${i + 1} 条条件的数值无效`, duration: 1800 });
          return;
        }
        conditions.push({ field: draft.field, operator: draft.operator, value: value });
      }
    }

    const actions: DeviceAction[] = [];
    for (let i = 0; i < this.actions.length; i++) {
      const draft: ActionDraft = this.actions[i];
      if (draft.actionType === 'setPower') {
        actions.push({ deviceId: draft.deviceId, actionType: 'setPower', value: draft.boolValue });
      } else if (draft.actionType === 'setMode') {
        actions.push({ deviceId: draft.deviceId, actionType: 'setMode', value: draft.modeValue });
      } else {
        const text: string = draft.numberText.trim();
        const value: number = Number(text);
        const device: DeviceState | undefined = DeviceService.findDevice(draft.deviceId);
        if (text.length === 0 || !Number.isFinite(value) ||
          (device !== undefined && !DeviceService.validateValue(device.deviceType, value))) {
          promptAction.showToast({ message: `第 ${i + 1} 条动作的数值超出设备范围`, duration: 1800 });
          return;
        }
        actions.push({ deviceId: draft.deviceId, actionType: 'setValue', value: value });
      }
    }

    const now: number = Date.now();
    const rule: AutomationRule = {
      id: this.ruleId.length > 0 ? this.ruleId : `U${now}`,
      name: name,
      enabled: this.ruleEnabled,
      priority: this.priority,
      logic: this.logic === 'OR' ? 'OR' : 'AND',
      conditions: conditions,
      actions: actions,
      createdAt: this.createdAt > 0 ? this.createdAt : now,
      updatedAt: now
    };
    const error: string = RuleService.saveRule(rule);
    if (error.length > 0) {
      promptAction.showToast({ message: error, duration: 2200 });
      return;
    }
    promptAction.showToast({ message: '规则已保存', duration: 1500 });
    router.back();
  }

  @Builder
  PageHeader() {
    Row({ space: 8 }) {
      Text('‹')
        .fontSize(30)
        .fontColor('#FFFFFF')
        .width(32)
        .onClick(() => {
          router.back();
        })
      Column({ space: 2 }) {
        Text(this.ruleId.length > 0 ? '编辑规则' : '新建规则')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
        Text('条件、逻辑关系与设备动作')
          .fontSize(11)
          .fontColor('#D6E1FF')
      }
      .alignItems(HorizontalAlign.Start)
      Blank()
    }
    .width('100%')
    .padding({ left: 12, right: 20, top: 18, bottom: 20 })
    .linearGradient({ angle: 135, colors: [['#1B3FA8', 0], ['#3B6BFF', 1]] })
  }

  @Builder
  SectionTitle(title: string, hint: string) {
    Column({ space: 2 }) {
      Text(title)
        .fontSize(15)
        .fontWeight(FontWeight.Bold)
        .fontColor(Theme.TEXT)
      Text(hint)
        .fontSize(11)
        .fontColor(Theme.SUB)
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
  }

  build() {
    Column() {
      this.PageHeader()

      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 12 }) {
            this.SectionTitle('基本信息', '名称、启停状态与优先级')
            TextInput({ text: this.ruleName, placeholder: '例如：高温自动通风' })
              .height(44)
              .fontSize(14)
              .backgroundColor('#F4F6FB')
              .onChange((value: string) => {
                this.ruleName = value;
              })
            Row() {
              Text('启用规则')
                .fontSize(14)
                .fontColor(Theme.TEXT)
              Blank()
              Toggle({ type: ToggleType.Switch, isOn: this.ruleEnabled })
                .selectedColor(Theme.PRIMARY)
                .onChange((isOn: boolean) => {
                  this.ruleEnabled = isOn;
                })
            }
            .width('100%')
            Row() {
              Text('优先级')
                .fontSize(14)
                .fontColor(Theme.TEXT)
              Blank()
              Text(`${this.priority}`)
                .fontSize(15)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.PRIMARY)
              Text(' / 100')
                .fontSize(10)
                .fontColor(Theme.SUB)
            }
            .width('100%')
            Slider({ value: this.priority, min: 1, max: 100, step: 1 })
              .selectedColor(Theme.PRIMARY)
              .trackColor('#E7ECF5')
              .onChange((value: number) => {
                this.priority = Math.round(value);
              })
          }
          .padding(18)
          .borderRadius(20)
          .backgroundColor(Theme.CARD)
          .shadow({ radius: 14, color: '#142E5B14', offsetY: 6 })

          Column({ space: 12 }) {
            Row() {
              this.SectionTitle('条件', 'AND 需全部成立，OR 满足其一')
              Blank()
            }
            .width('100%')

            Row({ space: 8 }) {
              Text('逻辑关系')
                .fontSize(12)
                .fontColor(Theme.SUB)
              Blank()
              Text('AND')
                .fontSize(12)
                .fontColor(this.logic === 'AND' ? '#FFFFFF' : Theme.TEXT)
                .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                .borderRadius(10)
                .backgroundColor(this.logic === 'AND' ? Theme.PRIMARY : '#F1F4F9')
                .onClick(() => {
                  this.logic = 'AND';
                })
              Text('OR')
                .fontSize(12)
                .fontColor(this.logic === 'OR' ? '#FFFFFF' : Theme.TEXT)
                .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                .borderRadius(10)
                .backgroundColor(this.logic === 'OR' ? Theme.PRIMARY : '#F1F4F9')
                .onClick(() => {
                  this.logic = 'OR';
                })
            }
            .width('100%')

            ForEach(this.conditions, (draft: ConditionDraft, index: number) => {
              Column({ space: 10 }) {
                Row() {
                  Text(`条件 ${index + 1}`)
                    .fontSize(12)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.TEXT)
                  Blank()
                  Text('删除')
                    .fontSize(11)
                    .fontColor(Theme.DANGER)
                    .onClick(() => {
                      this.removeCondition(index);
                    })
                }
                .width('100%')

                Row({ space: 6 }) {
                  ForEach(FIELDS, (field: ConditionField, fieldIndex: number) => {
                    Text(FIELD_LABELS[fieldIndex])
                      .fontSize(12)
                      .fontColor(draft.field === field ? '#FFFFFF' : Theme.TEXT)
                      .layoutWeight(1)
                      .textAlign(TextAlign.Center)
                      .padding({ top: 6, bottom: 6 })
                      .borderRadius(8)
                      .backgroundColor(draft.field === field ? Theme.PRIMARY : '#F1F4F9')
                      .onClick(() => {
                        this.updateConditionField(index, field);
                      })
                  })
                }
                .width('100%')

                if (draft.field === 'nightMode') {
                  Row() {
                    Text('夜间模式取值')
                      .fontSize(12)
                      .fontColor(Theme.SUB)
                    Blank()
                    Text('关闭')
                      .fontSize(12)
                      .fontColor(!draft.boolValue ? '#FFFFFF' : Theme.TEXT)
                      .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                      .borderRadius(8)
                      .backgroundColor(!draft.boolValue ? Theme.PRIMARY : '#F1F4F9')
                      .onClick(() => {
                        this.updateConditionBool(index, false);
                      })
                    Text('开启')
                      .fontSize(12)
                      .fontColor(draft.boolValue ? '#FFFFFF' : Theme.TEXT)
                      .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                      .borderRadius(8)
                      .margin({ left: 6 })
                      .backgroundColor(draft.boolValue ? Theme.PRIMARY : '#F1F4F9')
                      .onClick(() => {
                        this.updateConditionBool(index, true);
                      })
                  }
                  .width('100%')
                } else {
                  Row({ space: 6 }) {
                    ForEach(OPS, (operator: CompareOperator, opIndex: number) => {
                      Text(OP_LABELS[opIndex])
                        .fontSize(12)
                        .fontColor(draft.operator === operator ? '#FFFFFF' : Theme.TEXT)
                        .width(40)
                        .textAlign(TextAlign.Center)
                        .padding({ top: 6, bottom: 6 })
                        .borderRadius(8)
                        .backgroundColor(draft.operator === operator ? Theme.PRIMARY : '#F1F4F9')
                        .onClick(() => {
                          this.updateConditionOperator(index, operator);
                        })
                    })
                    TextInput({ text: draft.numberText, placeholder: '阈值' })
                      .type(InputType.Number)
                      .layoutWeight(1)
                      .height(36)
                      .fontSize(12)
                      .backgroundColor('#F4F6FB')
                      .onChange((value: string) => {
                        this.updateConditionNumber(index, value);
                      })
                    Text(RuleService.fieldUnit(draft.field))
                      .fontSize(11)
                      .fontColor(Theme.SUB)
                  }
                  .width('100%')
                }
              }
              .padding(12)
              .borderRadius(12)
              .backgroundColor('#F9FAFD')
              .width('100%')
            }, (draft: ConditionDraft, index: number) =>
            `c${index}-${draft.field}-${draft.operator}-${draft.boolValue}`)

            Button('+ 添加条件')
              .fontSize(12)
              .height(34)
              .width('100%')
              .fontColor(Theme.PRIMARY)
              .backgroundColor(Theme.SOFT_BLUE)
              .onClick(() => {
                this.addCondition();
              })
          }
          .padding(18)
          .borderRadius(20)
          .backgroundColor(Theme.CARD)
          .shadow({ radius: 14, color: '#142E5B14', offsetY: 6 })

          Column({ space: 12 }) {
            this.SectionTitle('动作', '条件成立后要执行的设备操作')

            ForEach(this.actions, (draft: ActionDraft, index: number) => {
              Column({ space: 10 }) {
                Row() {
                  Text(`动作 ${index + 1}`)
                    .fontSize(12)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Theme.TEXT)
                  Blank()
                  Text('删除')
                    .fontSize(11)
                    .fontColor(Theme.DANGER)
                    .onClick(() => {
                      this.removeAction(index);
                    })
                }
                .width('100%')

                Row({ space: 6 }) {
                  ForEach(AppStore.getInstance().getDevices(), (device: DeviceState) => {
                    Text(device.deviceName)
                      .fontSize(12)
                      .fontColor(draft.deviceId === device.deviceId ? '#FFFFFF' : Theme.TEXT)
                      .layoutWeight(1)
                      .textAlign(TextAlign.Center)
                      .padding({ top: 6, bottom: 6 })
                      .borderRadius(8)
                      .backgroundColor(draft.deviceId === device.deviceId ? Theme.PRIMARY : '#F1F4F9')
                      .onClick(() => {
                        this.updateActionDevice(index, device.deviceId);
                      })
                  }, (device: DeviceState) => device.deviceId)
                }
                .width('100%')

                Row({ space: 6 }) {
                  ForEach(ACTION_TYPES, (actionType: ActionType, typeIndex: number) => {
                    Text(ACTION_TYPE_LABELS[typeIndex])
                      .fontSize(12)
                      .fontColor(draft.actionType === actionType ? '#FFFFFF' : Theme.TEXT)
                      .layoutWeight(1)
                      .textAlign(TextAlign.Center)
                      .padding({ top: 6, bottom: 6 })
                      .borderRadius(8)
                      .backgroundColor(draft.actionType === actionType ? Theme.ACCENT : '#F1F4F9')
                      .onClick(() => {
                        this.updateActionType(index, actionType);
                      })
                  })
                }
                .width('100%')

                if (draft.actionType === 'setPower') {
                  Row() {
                    Text('目标状态')
                      .fontSize(12)
                      .fontColor(Theme.SUB)
                    Blank()
                    Text('关闭')
                      .fontSize(12)
                      .fontColor(!draft.boolValue ? '#FFFFFF' : Theme.TEXT)
                      .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                      .borderRadius(8)
                      .backgroundColor(!draft.boolValue ? Theme.DANGER : '#F1F4F9')
                      .onClick(() => {
                        draft.boolValue = false;
                        this.actions = this.actions.slice();
                      })
                    Text('开启')
                      .fontSize(12)
                      .fontColor(draft.boolValue ? '#FFFFFF' : Theme.TEXT)
                      .padding({ left: 14, right: 14, top: 6, bottom: 6 })
                      .borderRadius(8)
                      .margin({ left: 6 })
                      .backgroundColor(draft.boolValue ? Theme.ACCENT : '#F1F4F9')
                      .onClick(() => {
                        draft.boolValue = true;
                        this.actions = this.actions.slice();
                      })
                  }
                  .width('100%')
                } else if (draft.actionType === 'setValue') {
                  Row({ space: 8 }) {
                    Text('目标数值')
                      .fontSize(12)
                      .fontColor(Theme.SUB)
                    TextInput({ text: draft.numberText, placeholder: '数值' })
                      .type(InputType.Number)
                      .layoutWeight(1)
                      .height(36)
                      .fontSize(12)
                      .backgroundColor('#F4F6FB')
                      .onChange((value: string) => {
                        draft.numberText = value;
                        this.actions = this.actions.slice();
                      })
                    Text(this.deviceRange(draft.deviceId))
                      .fontSize(10)
                      .fontColor(Theme.SUB)
                  }
                  .width('100%')
                } else {
                  Row({ space: 6 }) {
                    ForEach(AC_MODE_OPTIONS, (mode: string) => {
                      Text(mode === 'cool' ? '制冷' : mode === 'heat' ? '制热' : '自动')
                        .fontSize(12)
                        .fontColor(draft.modeValue === mode ? '#FFFFFF' : Theme.TEXT)
                        .layoutWeight(1)
                        .textAlign(TextAlign.Center)
                        .padding({ top: 6, bottom: 6 })
                        .borderRadius(8)
                        .backgroundColor(draft.modeValue === mode ? Theme.ACCENT : '#F1F4F9')
                        .onClick(() => {
                          draft.modeValue = mode;
                          this.actions = this.actions.slice();
                        })
                    })
                  }
                  .width('100%')
                }
              }
              .padding(12)
              .borderRadius(12)
              .backgroundColor('#F9FAFD')
              .width('100%')
            }, (draft: ActionDraft, index: number) =>
            `a${index}-${draft.deviceId}-${draft.actionType}-${draft.boolValue}-${draft.modeValue}`)

            Button('+ 添加动作')
              .fontSize(12)
              .height(34)
              .width('100%')
              .fontColor(Theme.ACCENT)
              .backgroundColor(Theme.SOFT_GREEN)
              .onClick(() => {
                this.addAction();
              })
          }
          .padding(18)
          .borderRadius(20)
          .backgroundColor(Theme.CARD)
          .shadow({ radius: 14, color: '#142E5B14', offsetY: 6 })

          Button('保存规则')
            .width('100%')
            .height(46)
            .fontSize(15)
            .backgroundColor(Theme.PRIMARY)
            .onClick(() => {
              this.save();
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 16, bottom: 30 })
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.BG)
  }
}
