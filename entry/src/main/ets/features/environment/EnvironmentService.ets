import { EnvironmentData, ScenePreset, TEMP_MAX, TEMP_MIN, HUMIDITY_MAX, HUMIDITY_MIN, ILLUMINATION_MAX, ILLUMINATION_MIN } from '../../common/models/Models';
import { SCENES } from '../../common/models/Defaults';
import { AppStore } from '../../common/state/AppStore';

export class EnvironmentService {
  /** 返回空字符串表示校验通过，否则返回可直接展示的错误文案。 */
  static validate(env: EnvironmentData): string {
    if (!Number.isFinite(env.temperature)) {
      return '温度必须为数字';
    }
    if (env.temperature < TEMP_MIN || env.temperature > TEMP_MAX) {
      return `温度需在 ${TEMP_MIN}–${TEMP_MAX}℃ 之间`;
    }
    if (!Number.isFinite(env.humidity)) {
      return '湿度必须为数字';
    }
    if (env.humidity < HUMIDITY_MIN || env.humidity > HUMIDITY_MAX) {
      return `湿度需在 ${HUMIDITY_MIN}–${HUMIDITY_MAX}% 之间`;
    }
    if (!Number.isFinite(env.illumination)) {
      return '光照必须为数字';
    }
    if (env.illumination < ILLUMINATION_MIN || env.illumination > ILLUMINATION_MAX) {
      return `光照需在 ${ILLUMINATION_MIN}–${ILLUMINATION_MAX} lux 之间`;
    }
    return '';
  }

  static getScenes(): ScenePreset[] {
    return SCENES;
  }

  static findScene(sceneId: string): ScenePreset | undefined {
    return SCENES.find((scene: ScenePreset) => scene.id === sceneId);
  }

  /** 校验并写入内存状态；非法数据不会污染现有环境。 */
  static update(next: EnvironmentData): string {
    const error: string = EnvironmentService.validate(next);
    if (error.length > 0) {
      return error;
    }
    const store: AppStore = AppStore.getInstance();
    store.setEnvironment(next);
    store.persist();
    return '';
  }

  static applyScene(sceneId: string): boolean {
    const scene: ScenePreset | undefined = EnvironmentService.findScene(sceneId);
    if (scene === undefined) {
      return false;
    }
    const store: AppStore = AppStore.getInstance();
    store.setEnvironment({
      temperature: scene.environment.temperature,
      humidity: scene.environment.humidity,
      illumination: scene.environment.illumination,
      nightMode: scene.environment.nightMode
    });
    store.setScene(scene.id);
    store.persist();
    return true;
  }
}
