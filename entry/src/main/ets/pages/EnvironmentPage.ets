import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { EnvironmentData, ScenePreset } from '../common/models/Models';
import { SCENES } from '../common/models/Defaults';
import { AppStore } from '../common/state/AppStore';
import { EnvironmentService } from '../features/environment/EnvironmentService';
import { Theme } from '../common/theme/Theme';

@Entry
@Component
struct EnvironmentPage {
  @State temperature: number = 26;
  @State humidity: number = 55;
  @State illumination: number = 300;
  @State nightMode: boolean = false;
  @State currentSceneId: string = 'study';
  @State tempText: string = '26';
  @State humidityText: string = '55';
  @State luxText: string = '300';

  aboutToAppear(): void {
    this.refresh();
  }

  onPageShow(): void {
    this.refresh();
  }

  refresh(): void {
    const env: EnvironmentData = AppStore.getInstance().getEnvironment();
    this.temperature = env.temperature;
    this.humidity = env.humidity;
    this.illumination = env.illumination;
    this.nightMode = env.nightMode;
    this.currentSceneId = AppStore.getInstance().state.currentSceneId;
    this.tempText = `${env.temperature}`;
    this.humidityText = `${env.humidity}`;
    this.luxText = `${env.illumination}`;
  }

  /** 手动调整后场景标记为“自定义”，避免误显示为某个预设场景。 */
  commit(next: EnvironmentData): boolean {
    const error: string = EnvironmentService.update(next);
    if (error.length > 0) {
      promptAction.showToast({ message: error, duration: 2200 });
      return false;
    }
    AppStore.getInstance().setScene('custom');
    this.refresh();
    return true;
  }

  applyFromSliders(): void {
    this.commit({
      temperature: this.temperature,
      humidity: this.humidity,
      illumination: this.illumination,
      nightMode: this.nightMode
    });
  }

  applyTextInput(): void {
    const tempText: string = this.tempText.trim();
    const humidityText: string = this.humidityText.trim();
    const luxText: string = this.luxText.trim();
    if (tempText.length === 0 || humidityText.length === 0 || luxText.length === 0) {
      promptAction.showToast({ message: '请填写完整的温度、湿度和光照数值', duration: 2200 });
      return;
    }
    const next: EnvironmentData = {
      temperature: Number(tempText),
      humidity: Number(humidityText),
      illumination: Number(luxText),
      nightMode: this.nightMode
    };
    if (this.commit(next)) {
      promptAction.showToast({ message: '环境参数已应用', duration: 1500 });
    }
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
        Text('环境模拟')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
        Text('调整规则引擎的输入数据')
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
  SliderRow(label: string, value: string, hint: string) {
    Row() {
      Text(label)
        .fontSize(14)
        .fontColor(Theme.TEXT)
      Blank()
      Text(value)
        .fontSize(14)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.PRIMARY)
      Text(hint)
        .fontSize(10)
        .fontColor(Theme.SUB)
        .margin({ left: 6 })
    }
    .width('100%')
  }

  build() {
    Column() {
      this.PageHeader()

      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 14 }) {
            Row() {
              Text('实时调节')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(Theme.TEXT)
              Blank()
              Text(this.nightMode ? '夜间模式：开' : '夜间模式：关')
                .fontSize(12)
                .fontColor(this.nightMode ? '#5B4B8A' : Theme.WARN)
                .padding({ left: 10, right: 10, top: 4, bottom: 4 })
                .borderRadius(12)
                .backgroundColor(this.nightMode ? '#EFE9FF' : Theme.SOFT_ORANGE)
            }
            .width('100%')

            Column({ space: 4 }) {
              this.SliderRow('温度', `${this.temperature} ℃`, '10–40')
              Slider({ value: this.temperature, min: 10, max: 40, step: 1 })
                .selectedColor(Theme.PRIMARY)
                .trackColor('#E7ECF5')
                .onChange((value: number) => {
                  this.temperature = Math.round(value);
                  this.applyFromSliders();
                })
            }
            .width('100%')

            Column({ space: 4 }) {
              this.SliderRow('湿度', `${this.humidity} %`, '20–90')
              Slider({ value: this.humidity, min: 20, max: 90, step: 1 })
                .selectedColor(Theme.ACCENT)
                .trackColor('#E7ECF5')
                .onChange((value: number) => {
                  this.humidity = Math.round(value);
                  this.applyFromSliders();
                })
            }
            .width('100%')

            Column({ space: 4 }) {
              this.SliderRow('光照', `${this.illumination} lux`, '0–1000')
              Slider({ value: this.illumination, min: 0, max: 1000, step: 10 })
                .selectedColor(Theme.WARN)
                .trackColor('#E7ECF5')
                .onChange((value: number) => {
                  this.illumination = Math.round(value);
                  this.applyFromSliders();
                })
            }
            .width('100%')

            Row() {
              Column({ space: 2 }) {
                Text('夜间模式')
                  .fontSize(14)
                  .fontColor(Theme.TEXT)
                Text('影响夜间相关规则的判断')
                  .fontSize(10)
                  .fontColor(Theme.SUB)
              }
              .alignItems(HorizontalAlign.Start)
              Blank()
              Toggle({ type: ToggleType.Switch, isOn: this.nightMode })
                .selectedColor(Theme.PRIMARY)
                .onChange((isOn: boolean) => {
                  this.nightMode = isOn;
                  this.applyFromSliders();
                })
            }
            .width('100%')
          }
          .padding(18)
          .borderRadius(20)
          .backgroundColor(Theme.CARD)
          .shadow({ radius: 14, color: '#142E5B14', offsetY: 6 })

          Column({ space: 12 }) {
            Text('精确输入与边界校验')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.TEXT)
              .width('100%')
            Text('越界或非数字输入会被拒绝，界面状态保持原值。')
              .fontSize(11)
              .fontColor(Theme.SUB)
              .width('100%')
            Row({ space: 8 }) {
              TextInput({ text: this.tempText, placeholder: '温度' })
                .type(InputType.Number)
                .layoutWeight(1)
                .height(40)
                .fontSize(13)
                .backgroundColor('#F4F6FB')
                .onChange((value: string) => {
                  this.tempText = value;
                })
              TextInput({ text: this.humidityText, placeholder: '湿度' })
                .type(InputType.Number)
                .layoutWeight(1)
                .height(40)
                .fontSize(13)
                .backgroundColor('#F4F6FB')
                .onChange((value: string) => {
                  this.humidityText = value;
                })
              TextInput({ text: this.luxText, placeholder: '光照' })
                .type(InputType.Number)
                .layoutWeight(1)
                .height(40)
                .fontSize(13)
                .backgroundColor('#F4F6FB')
                .onChange((value: string) => {
                  this.luxText = value;
                })
            }
            .width('100%')
            Button('应用参数')
              .width('100%')
              .height(42)
              .fontSize(14)
              .backgroundColor(Theme.PRIMARY)
              .onClick(() => {
                this.applyTextInput();
              })
          }
          .padding(18)
          .borderRadius(20)
          .backgroundColor(Theme.CARD)
          .shadow({ radius: 14, color: '#142E5B14', offsetY: 6 })

          Column({ space: 10 }) {
            Text('预设场景')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor(Theme.TEXT)
              .width('100%')
            ForEach(SCENES, (scene: ScenePreset) => {
              Row({ space: 12 }) {
                Column({ space: 3 }) {
                  Text(scene.name)
                    .fontSize(14)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(this.currentSceneId === scene.id ? Theme.PRIMARY : Theme.TEXT)
                  Text(scene.description)
                    .fontSize(11)
                    .fontColor(Theme.SUB)
                }
                .alignItems(HorizontalAlign.Start)
                Blank()
                Text(this.currentSceneId === scene.id ? '使用中' : '切换')
                  .fontSize(12)
                  .fontColor(this.currentSceneId === scene.id ? Theme.ACCENT : Theme.PRIMARY)
              }
              .width('100%')
              .padding(14)
              .borderRadius(14)
              .backgroundColor(this.currentSceneId === scene.id ? Theme.SOFT_BLUE : '#F7F9FD')
              .onClick(() => {
                EnvironmentService.applyScene(scene.id);
                promptAction.showToast({ message: `已切换到${scene.name}`, duration: 1500 });
                this.refresh();
              })
            }, (scene: ScenePreset) => scene.id)
          }
          .padding(18)
          .borderRadius(20)
          .backgroundColor(Theme.CARD)
          .shadow({ radius: 14, color: '#142E5B14', offsetY: 6 })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 16, bottom: 24 })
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
