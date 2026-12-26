import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { AutomationRule, DeviceState, EngineResult, EnvironmentData, ExecutionLog, ScenePreset } from '../common/models/Models';
import { SCENES } from '../common/models/Defaults';
import { AppStore } from '../common/state/AppStore';
import { DeviceService } from '../features/devices/DeviceService';
import { EnvironmentService } from '../features/environment/EnvironmentService';
import { RuleEngine } from '../features/engine/RuleEngine';
import { LogService } from '../features/logs/LogService';
import { Theme } from '../common/theme/Theme';

@Entry
@Component
struct Index {
  @State environment: EnvironmentData = AppStore.getInstance().getEnvironment();
  @State devices: DeviceState[] = AppStore.getInstance().getDevices();
  @State currentSceneId: string = AppStore.getInstance().state.currentSceneId;
  @State rules: AutomationRule[] = AppStore.getInstance().state.rules.slice();
  @State logs: ExecutionLog[] = AppStore.getInstance().state.logs.slice();
  @State lastSummary: string = AppStore.getInstance().lastRunSummary;
  @State saveFailed: boolean = AppStore.getInstance().lastSaveFailed;

  aboutToAppear(): void {
    this.refresh();
  }

  onPageShow(): void {
    this.refresh();
  }

  refresh(): void {
    const store: AppStore = AppStore.getInstance();
    const env: EnvironmentData = store.getEnvironment();
    this.environment = {
      temperature: env.temperature,
      humidity: env.humidity,
      illumination: env.illumination,
      nightMode: env.nightMode
    };
    this.devices = store.getDevices().slice();
    this.rules = store.state.rules.slice();
    this.logs = store.state.logs.slice();
    this.lastSummary = store.lastRunSummary;
    this.saveFailed = store.lastSaveFailed;
    this.currentSceneId = store.state.currentSceneId;
  }

  sceneName(): string {
    const scene: ScenePreset | undefined = EnvironmentService.findScene(this.currentSceneId);
    return scene === undefined ? '自定义环境' : scene.name;
  }

  toggleDevice(device: DeviceState): void {
    const result = DeviceService.togglePower(device.deviceId);
    promptAction.showToast({ message: result.message, duration: 1500 });
    this.refresh();
  }

  switchScene(sceneId: string): void {
    if (sceneId === this.currentSceneId) {
      return;
    }
    EnvironmentService.applyScene(sceneId);
    promptAction.showToast({ message: `已切换到${this.sceneNameOf(sceneId)}`, duration: 1500 });
    this.refresh();
  }

  sceneNameOf(sceneId: string): string {
    const scene: ScenePreset | undefined = EnvironmentService.findScene(sceneId);
    return scene === undefined ? '自定义环境' : scene.name;
  }

  runAutomation(): void {
    const store: AppStore = AppStore.getInstance();
    const result: EngineResult = RuleEngine.runRules(store.state.rules, store.getEnvironment(), store.getDevices());
    LogService.append(result.logs);
    const summary: string =
      `匹配 ${result.summary.matched} 条规则 · 成功 ${result.summary.success} · ` +
      `冲突跳过 ${result.summary.conflict} · 失败 ${result.summary.failed}`;
    store.setLastRun(summary, Date.now());
    promptAction.showToast({ message: summary, duration: 2600 });
    this.refresh();
  }

  @Builder
  DeviceCard(device: DeviceState) {
    Column({ space: 10 }) {
      Row() {
        Text(device.deviceName.substring(0, 1))
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(device.isOn ? Theme.PRIMARY : Theme.SUB)
          .width(40)
          .height(40)
          .textAlign(TextAlign.Center)
          .borderRadius(12)
          .backgroundColor(device.isOn ? Theme.SOFT_BLUE : '#F0F2F7')
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: device.isOn })
          .selectedColor(Theme.PRIMARY)
          .onChange(() => {
            this.toggleDevice(device);
          })
      }
      Column({ space: 4 }) {
        Text(device.deviceName)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT)
        Text(DeviceService.describeDevice(device))
          .fontSize(12)
          .fontColor(Theme.SUB)
        Text(device.isOn ? '运行中' : '已关闭')
          .fontSize(12)
          .fontColor(device.isOn ? Theme.ACCENT : Theme.SUB)
      }
      .alignItems(HorizontalAlign.Start)
    }
    .padding(16)
    .borderRadius(18)
    .backgroundColor(Theme.CARD)
    .shadow({ radius: 14, color: '#142E5B14', offsetY: 6 })
  }

  build() {
    Column() {
      Column({ space: 4 }) {
        Row() {
          Column({ space: 2 }) {
            Text('智宿联动')
              .fontSize(26)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
            Text('智能宿舍实验室 · 自动化规则编排')
              .fontSize(12)
              .fontColor('#D6E1FF')
          }
          .alignItems(HorizontalAlign.Start)

          Blank()
          Text(this.sceneName())
            .fontSize(12)
            .fontColor('#FFFFFF')
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .borderRadius(20)
            .backgroundColor('#33FFFFFF')
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 24, bottom: 28 })
      .linearGradient({ angle: 135, colors: [['#1B3FA8', 0], ['#3B6BFF', 1]] })

      Scroll() {
        Column({ space: 16 }) {
          if (this.saveFailed) {
            Text('本地存储写入失败，当前运行状态仍可正常使用，重启后可能无法恢复。')
              .fontSize(11)
              .fontColor(Theme.DANGER)
              .width('100%')
              .padding(12)
              .borderRadius(12)
              .backgroundColor(Theme.SOFT_RED)
          }
          Column({ space: 14 }) {
            Row() {
              Text('当前环境')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT)
              Blank()
              Text(this.environment.nightMode ? '夜间模式' : '日间模式')
                .fontSize(12)
                .fontColor(this.environment.nightMode ? '#5B4B8A' : Theme.WARN)
                .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                .borderRadius(12)
                .backgroundColor(this.environment.nightMode ? '#EFE9FF' : Theme.SOFT_ORANGE)
            }
            .width('100%')

            Row() {
              Column({ space: 4 }) {
                Row({ space: 2 }) {
                  Text(`${this.environment.temperature}`)
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Theme.PRIMARY)
                  Text('℃')
                    .fontSize(12)
                    .fontColor(Theme.SUB)
                    .margin({ top: 8 })
                }
                Text('温度')
                  .fontSize(12)
                  .fontColor(Theme.SUB)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Center)

              Column({ space: 4 }) {
                Row({ space: 2 }) {
                  Text(`${this.environment.humidity}`)
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Theme.ACCENT)
                  Text('%')
                    .fontSize(12)
                    .fontColor(Theme.SUB)
                    .margin({ top: 8 })
                }
                Text('湿度')
                  .fontSize(12)
                  .fontColor(Theme.SUB)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Center)

              Column({ space: 4 }) {
                Row({ space: 2 }) {
                  Text(`${this.environment.illumination}`)
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(Theme.WARN)
                  Text('lux')
                    .fontSize(12)
                    .fontColor(Theme.SUB)
                    .margin({ top: 8 })
                }
                Text('光照')
                  .fontSize(12)
                  .fontColor(Theme.SUB)
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Center)
            }
            .width('100%')
          }
          .padding(18)
          .borderRadius(20)
          .backgroundColor(Theme.CARD)
          .shadow({ radius: 14, color: '#142E5B14', offsetY: 6 })

          Row({ space: 10 }) {
            Button('设备管理')
              .fontSize(14)
              .layoutWeight(1)
              .height(44)
              .backgroundColor(Theme.PRIMARY)
              .onClick(() => {
                router.pushUrl({ url: 'pages/DevicePage' });
              })
            Button('环境模拟')
              .fontSize(14)
              .layoutWeight(1)
              .height(44)
              .fontColor(Theme.PRIMARY)
              .backgroundColor(Theme.SOFT_BLUE)
              .onClick(() => {
                router.pushUrl({ url: 'pages/EnvironmentPage' });
              })
          }
          .width('100%')

          Column({ space: 8 }) {
            Button('运行自动化')
              .width('100%')
              .height(50)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .backgroundColor(Theme.ACCENT)
              .onClick(() => {
                this.runAutomation();
              })
            Row({ space: 6 }) {
              Text('最近执行')
                .fontSize(11)
                .fontColor(Theme.SUB)
              Text(this.lastSummary)
                .fontSize(11)
                .fontColor(Theme.TEXT)
                .layoutWeight(1)
                .maxLines(2)
            }
            .width('100%')
          }
          .padding(14)
          .borderRadius(18)
          .backgroundColor(Theme.CARD)
          .shadow({ radius: 12, color: '#142E5B12', offsetY: 5 })

          Row({ space: 10 }) {
            Button(`自动化规则（${this.rules.length}）`)
              .fontSize(13)
              .layoutWeight(1)
              .height(44)
              .fontColor(Theme.ACCENT)
              .backgroundColor(Theme.SOFT_GREEN)
              .onClick(() => {
                router.pushUrl({ url: 'pages/RuleListPage' });
              })
            Button(`执行日志（${this.logs.length}）`)
              .fontSize(13)
              .layoutWeight(1)
              .height(44)
              .fontColor(Theme.PRIMARY)
              .backgroundColor(Theme.SOFT_BLUE)
              .onClick(() => {
                router.pushUrl({ url: 'pages/LogPage' });
              })
          }
          .width('100%')

          Column({ space: 10 }) {
            Text('场景切换')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.TEXT)
              .width('100%')
            Row({ space: 10 }) {
              ForEach(SCENES, (scene: ScenePreset) => {
                Column({ space: 4 }) {
                  Text(scene.name)
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.currentSceneId === scene.id ? '#FFFFFF' : Theme.TEXT)
                  Text(scene.description)
                    .fontSize(10)
                    .fontColor(this.currentSceneId === scene.id ? '#DCE6FF' : Theme.SUB)
                }
                .layoutWeight(1)
                .padding(12)
                .borderRadius(14)
                .alignItems(HorizontalAlign.Start)
                .backgroundColor(this.currentSceneId === scene.id ? Theme.PRIMARY : '#F4F6FB')
                .onClick(() => {
                  this.switchScene(scene.id);
                })
              }, (scene: ScenePreset) => scene.id)
            }
            .width('100%')
          }
          .padding(18)
          .borderRadius(20)
          .backgroundColor(Theme.CARD)
          .shadow({ radius: 14, color: '#142E5B14', offsetY: 6 })

          Column({ space: 12 }) {
            Row() {
              Text('设备状态')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT)
              Blank()
              Text(`共 ${this.devices.length} 台`)
                .fontSize(12)
                .fontColor(Theme.SUB)
            }
            .width('100%')

            Grid() {
              ForEach(this.devices, (device: DeviceState) => {
                GridItem() {
                  this.DeviceCard(device)
                }
              }, (device: DeviceState) => `${device.deviceId}-${device.isOn}-${device.value}`)
            }
            .columnsTemplate('1fr 1fr')
            .columnsGap(12)
            .rowsGap(12)
            .width('100%')
            .height(430)
          }
          .width('100%')
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 18, bottom: 24 })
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
