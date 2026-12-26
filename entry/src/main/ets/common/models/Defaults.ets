import {
  AppState,
  AutomationRule,
  DeviceState,
  EnvironmentData,
  ScenePreset
} from './Models';

export const DEFAULT_ENVIRONMENT: EnvironmentData = {
  temperature: 26,
  humidity: 55,
  illumination: 300,
  nightMode: false
};

export const SCENES: ScenePreset[] = [
  {
    id: 'study',
    name: '学习模式',
    description: '26℃ / 55% / 300 lux / 夜间关闭',
    environment: { temperature: 26, humidity: 55, illumination: 300, nightMode: false }
  },
  {
    id: 'night',
    name: '夜间休息模式',
    description: '29℃ / 75% / 10 lux / 夜间开启',
    environment: { temperature: 29, humidity: 75, illumination: 10, nightMode: true }
  }
];

export function createDefaultDevices(): DeviceState[] {
  return [
    { deviceId: 'lamp-01', deviceName: '智能灯', deviceType: 'lamp', isOn: false, value: 60 },
    { deviceId: 'fan-01', deviceName: '风扇', deviceType: 'fan', isOn: false, value: 1 },
    {
      deviceId: 'ac-01',
      deviceName: '空调',
      deviceType: 'airConditioner',
      isOn: false,
      value: 26,
      mode: 'cool'
    },
    { deviceId: 'curtain-01', deviceName: '窗帘', deviceType: 'curtain', isOn: false, value: 0 }
  ];
}

export function createDefaultRules(): AutomationRule[] {
  const now: number = Date.now();
  return [
    {
      id: 'R01',
      name: '高温自动通风',
      enabled: true,
      priority: 80,
      logic: 'AND',
      conditions: [{ field: 'temperature', operator: '>=', value: 28 }],
      actions: [{ deviceId: 'fan-01', actionType: 'setPower', value: true }],
      createdAt: now,
      updatedAt: now
    },
    {
      id: 'R02',
      name: '光线不足开灯',
      enabled: true,
      priority: 70,
      logic: 'AND',
      conditions: [{ field: 'illumination', operator: '<=', value: 30 }],
      actions: [{ deviceId: 'lamp-01', actionType: 'setPower', value: true }],
      createdAt: now,
      updatedAt: now
    },
    {
      id: 'R03',
      name: '闷热自动制冷',
      enabled: true,
      priority: 90,
      logic: 'AND',
      conditions: [
        { field: 'temperature', operator: '>=', value: 28 },
        { field: 'humidity', operator: '>=', value: 70 }
      ],
      actions: [
        { deviceId: 'ac-01', actionType: 'setPower', value: true },
        { deviceId: 'ac-01', actionType: 'setMode', value: 'cool' }
      ],
      createdAt: now,
      updatedAt: now
    },
    {
      id: 'R04',
      name: '夜间关闭照明',
      enabled: true,
      priority: 60,
      logic: 'AND',
      conditions: [
        { field: 'nightMode', operator: '==', value: true },
        { field: 'illumination', operator: '>=', value: 100 }
      ],
      actions: [{ deviceId: 'lamp-01', actionType: 'setPower', value: false }],
      createdAt: now,
      updatedAt: now
    },
    {
      id: 'R05',
      name: '夜间静音关风扇',
      enabled: true,
      priority: 50,
      logic: 'AND',
      conditions: [{ field: 'nightMode', operator: '==', value: true }],
      actions: [{ deviceId: 'fan-01', actionType: 'setPower', value: false }],
      createdAt: now,
      updatedAt: now
    }
  ];
}

export function createDefaultState(): AppState {
  return {
    environment: { temperature: 26, humidity: 55, illumination: 300, nightMode: false },
    devices: createDefaultDevices(),
    rules: createDefaultRules(),
    logs: [],
    currentSceneId: 'study'
  };
}
