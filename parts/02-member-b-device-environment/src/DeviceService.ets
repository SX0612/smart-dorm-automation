import { ActionResult, DeviceAction, DeviceState, DeviceType } from '../../common/models/Models';
import { AppStore } from '../../common/state/AppStore';

const LAMP_MIN: number = 0;
const LAMP_MAX: number = 100;
const FAN_MIN: number = 1;
const FAN_MAX: number = 3;
const AC_MIN: number = 16;
const AC_MAX: number = 30;
const CURTAIN_MIN: number = 0;
const CURTAIN_MAX: number = 100;

export class DeviceService {
  static getDevices(): DeviceState[] {
    return AppStore.getInstance().getDevices();
  }

  static findDevice(deviceId: string): DeviceState | undefined {
    return AppStore.getInstance().findDevice(deviceId);
  }

  static togglePower(deviceId: string): ActionResult {
    const device: DeviceState | undefined = DeviceService.findDevice(deviceId);
    if (device === undefined) {
      return { ok: false, message: `设备 ${deviceId} 不存在` };
    }
    device.isOn = !device.isOn;
    AppStore.getInstance().persist();
    return { ok: true, message: `${device.deviceName}已${device.isOn ? '开启' : '关闭'}` };
  }

  static setPower(deviceId: string, on: boolean): ActionResult {
    const device: DeviceState | undefined = DeviceService.findDevice(deviceId);
    if (device === undefined) {
      return { ok: false, message: `设备 ${deviceId} 不存在` };
    }
    device.isOn = on;
    AppStore.getInstance().persist();
    return { ok: true, message: `${device.deviceName}已${on ? '开启' : '关闭'}` };
  }

  static valueRange(deviceType: DeviceType): string {
    switch (deviceType) {
      case 'lamp':
        return `亮度 ${LAMP_MIN}–${LAMP_MAX}%`;
      case 'fan':
        return `档位 ${FAN_MIN}–${FAN_MAX}`;
      case 'airConditioner':
        return `目标温度 ${AC_MIN}–${AC_MAX}℃`;
      default:
        return `开合 ${CURTAIN_MIN}–${CURTAIN_MAX}%`;
    }
  }

  static validateValue(deviceType: DeviceType, value: number): boolean {
    if (!Number.isFinite(value)) {
      return false;
    }
    switch (deviceType) {
      case 'lamp':
        return value >= LAMP_MIN && value <= LAMP_MAX;
      case 'fan':
        return value >= FAN_MIN && value <= FAN_MAX;
      case 'airConditioner':
        return value >= AC_MIN && value <= AC_MAX;
      default:
        return value >= CURTAIN_MIN && value <= CURTAIN_MAX;
    }
  }

  static setValue(deviceId: string, value: number): ActionResult {
    const device: DeviceState | undefined = DeviceService.findDevice(deviceId);
    if (device === undefined) {
      return { ok: false, message: `设备 ${deviceId} 不存在` };
    }
    if (!DeviceService.validateValue(device.deviceType, value)) {
      return { ok: false, message: `${device.deviceName}参数越界：${DeviceService.valueRange(device.deviceType)}` };
    }
    device.value = value;
    AppStore.getInstance().persist();
    return { ok: true, message: `${device.deviceName}参数已更新` };
  }

  static setMode(deviceId: string, mode: string): ActionResult {
    const device: DeviceState | undefined = DeviceService.findDevice(deviceId);
    if (device === undefined) {
      return { ok: false, message: `设备 ${deviceId} 不存在` };
    }
    if (device.deviceType !== 'airConditioner') {
      return { ok: false, message: `${device.deviceName}不支持模式设置` };
    }
    if (mode !== 'cool' && mode !== 'heat' && mode !== 'auto') {
      return { ok: false, message: `空调模式 ${mode} 非法` };
    }
    device.mode = mode;
    AppStore.getInstance().persist();
    return { ok: true, message: `空调已切换${mode === 'cool' ? '制冷' : mode === 'heat' ? '制热' : '自动'}模式` };
  }

  /** 供规则引擎调用：动作参数非法或设备缺失时返回失败而不抛出异常。 */
  static applyAction(action: DeviceAction): ActionResult {
    const device: DeviceState | undefined = DeviceService.findDevice(action.deviceId);
    if (device === undefined) {
      return { ok: false, message: `设备 ${action.deviceId} 不存在` };
    }
    if (action.actionType === 'setPower') {
      if (typeof action.value !== 'boolean') {
        return { ok: false, message: `${device.deviceName}开关参数类型错误` };
      }
      return DeviceService.setPower(action.deviceId, action.value as boolean);
    }
    if (action.actionType === 'setValue') {
      if (typeof action.value !== 'number') {
        return { ok: false, message: `${device.deviceName}数值参数类型错误` };
      }
      return DeviceService.setValue(action.deviceId, action.value as number);
    }
    if (typeof action.value !== 'string') {
      return { ok: false, message: `${device.deviceName}模式参数类型错误` };
    }
    return DeviceService.setMode(action.deviceId, action.value as string);
  }

  static describeDevice(device: DeviceState): string {
    if (device.deviceType === 'lamp') {
      return `亮度 ${device.value}%`;
    }
    if (device.deviceType === 'fan') {
      return `档位 ${device.value}`;
    }
    if (device.deviceType === 'airConditioner') {
      const modeText: string = device.mode === 'heat' ? '制热' : device.mode === 'auto' ? '自动' : '制冷';
      return `${modeText} ${device.value}℃`;
    }
    return `开合 ${device.value}%`;
  }
}
