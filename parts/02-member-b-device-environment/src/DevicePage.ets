import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { ActionResult, DeviceState } from '../common/models/Models';
import { AppStore } from '../common/state/AppStore';
import { DeviceService } from '../features/devices/DeviceService';
import { Theme } from '../common/theme/Theme';

const FAN_GEARS: number[] = [1, 2, 3];
const AC_MODES: string[] = ['cool', 'heat', 'auto'];

@Entry
@Component
struct DevicePage {
  @State devices: DeviceState[] = AppStore.getInstance().getDevices().slice();

  onPageShow(): void {
    this.refresh();
  }

  refresh(): void {
    this.devices = AppStore.getInstance().getDevices().slice();
  }

  notify(result: ActionResult): void {
    if (!result.ok) {
      promptAction.showToast({ message: result.message, duration: 2000 });
    }
    this.refresh();
  }

  footerText(device: DeviceState): string {
    if (device.deviceType === 'lamp') {
      return '亮度';
    }
    if (device.deviceType === 'fan') {
      return '档位';
    }
    if (device.deviceType === 'airConditioner') {
      return '目标温度';
    }
    return '开合比例';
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
        Text('设备管理')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
        Text('四类模拟设备的手动控制')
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
  DeviceControl(device: DeviceState) {
    Column({ space: 12 }) {
      Row({ space: 12 }) {
        Text(device.deviceName.substring(0, 1))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(device.isOn ? Theme.PRIMARY : Theme.SUB)
          .width(46)
          .height(46)
          .textAlign(TextAlign.Center)
          .borderRadius(14)
          .backgroundColor(device.isOn ? Theme.SOFT_BLUE : '#F0F2F7')
        Column({ space: 3 }) {
          Text(device.deviceName)
            .fontSize(17)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.TEXT)
          Text(DeviceService.describeDevice(device))
            .fontSize(12)
            .fontColor(Theme.SUB)
        }
        .alignItems(HorizontalAlign.Start)
        Blank()
        Toggle({ type: ToggleType.Switch, isOn: device.isOn })
          .selectedColor(Theme.PRIMARY)
          .onChange(() => {
            this.notify(DeviceService.togglePower(device.deviceId));
          })
      }
      .width('100%')

      Divider().color(Theme.LINE)

      Column({ space: 8 }) {
        Row() {
          Text(this.footerText(device))
            .fontSize(12)
            .fontColor(Theme.SUB)
          Blank()
          Text(this.valueText(device))
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(Theme.PRIMARY)
        }
        .width('100%')

        if (device.deviceType === 'fan') {
          Row({ space: 8 }) {
            ForEach(FAN_GEARS, (gear: number) => {
              Text(`${gear} 档`)
                .fontSize(13)
                .fontColor(device.value === gear ? '#FFFFFF' : Theme.TEXT)
                .padding({ left: 16, right: 16, top: 7, bottom: 7 })
                .borderRadius(10)
                .backgroundColor(device.value === gear ? Theme.PRIMARY : '#F1F4F9')
                .onClick(() => {
                  this.notify(DeviceService.setValue(device.deviceId, gear));
                })
            })
          }
          .width('100%')
        } else if (device.deviceType === 'airConditioner') {
          Slider({
            value: device.value,
            min: 16,
            max: 30,
            step: 1,
            style: SliderStyle.OutSet
          })
            .selectedColor(Theme.PRIMARY)
            .trackColor('#E7ECF5')
            .onChange((value: number) => {
              this.notify(DeviceService.setValue(device.deviceId, Math.round(value)));
            })
          Row({ space: 8 }) {
            ForEach(AC_MODES, (mode: string) => {
              Text(mode === 'cool' ? '制冷' : mode === 'heat' ? '制热' : '自动')
                .fontSize(13)
                .fontColor(device.mode === mode ? '#FFFFFF' : Theme.TEXT)
                .padding({ left: 16, right: 16, top: 7, bottom: 7 })
                .borderRadius(10)
                .backgroundColor(device.mode === mode ? Theme.PRIMARY : '#F1F4F9')
                .onClick(() => {
                  this.notify(DeviceService.setMode(device.deviceId, mode));
                })
            })
          }
          .width('100%')
        } else {
          Slider({
            value: device.value,
            min: 0,
            max: 100,
            step: device.deviceType === 'lamp' ? 5 : 10,
            style: SliderStyle.OutSet
          })
            .selectedColor(device.deviceType === 'lamp' ? Theme.WARN : Theme.ACCENT)
            .trackColor('#E7ECF5')
            .onChange((value: number) => {
              this.notify(DeviceService.setValue(device.deviceId, Math.round(value)));
            })
        }

        Text(DeviceService.valueRange(device.deviceType))
          .fontSize(10)
          .fontColor('#A5AFC0')
          .width('100%')
      }
      .width('100%')
    }
    .padding(16)
    .borderRadius(18)
    .backgroundColor(Theme.CARD)
    .shadow({ radius: 12, color: '#142E5B12', offsetY: 5 })
  }

  valueText(device: DeviceState): string {
    if (device.deviceType === 'lamp') {
      return `${device.value}%`;
    }
    if (device.deviceType === 'fan') {
      return `${device.value} 档`;
    }
    if (device.deviceType === 'airConditioner') {
      return `${device.value}℃`;
    }
    return `${device.value}%`;
  }

  build() {
    Column() {
      this.PageHeader()
      Scroll() {
        Column({ space: 14 }) {
          Text('提示：开关与参数变化会立即写入内存状态，规则引擎读取的是同一份设备数据。')
            .fontSize(11)
            .fontColor(Theme.SUB)
            .width('100%')
            .padding(12)
            .borderRadius(12)
            .backgroundColor(Theme.SOFT_BLUE)
          ForEach(this.devices, (device: DeviceState) => {
            this.DeviceControl(device)
          })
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
