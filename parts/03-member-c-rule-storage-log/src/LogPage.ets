import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { ExecutionLog } from '../common/models/Models';
import { LogService } from '../features/logs/LogService';
import { Theme } from '../common/theme/Theme';

const FILTERS: string[] = ['all', 'success', 'conflictSkipped', 'failed', 'notMatched', 'disabled'];
const FILTER_LABELS: string[] = ['全部', '成功', '冲突', '失败', '未匹配', '停用'];

@Entry
@Component
struct LogPage {
  @State logs: ExecutionLog[] = LogService.getAll().slice();
  @State filter: string = 'all';

  onPageShow(): void {
    this.refresh();
  }

  refresh(): void {
    this.logs = LogService.getAll().slice();
  }

  filteredLogs(): ExecutionLog[] {
    if (this.filter === 'all') {
      return this.logs;
    }
    return this.logs.filter((log: ExecutionLog) => log.result === this.filter);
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
        Text('执行日志')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
        Text(`共 ${this.logs.length} 条 · 最新在前`)
          .fontSize(11)
          .fontColor('#D6E1FF')
      }
      .alignItems(HorizontalAlign.Start)
      Blank()
      Text('清空')
        .fontSize(12)
        .fontColor('#FFFFFF')
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .borderRadius(14)
        .backgroundColor('#33FFFFFF')
        .onClick(() => {
          AlertDialog.show({
            title: '清空日志',
            message: '确定清空全部执行日志吗？',
            primaryButton: {
              value: '取消',
              action: () => {
              }
            },
            secondaryButton: {
              value: '清空',
              fontColor: Theme.DANGER,
              action: () => {
                LogService.clear();
                promptAction.showToast({ message: '日志已清空', duration: 1500 });
                this.refresh();
              }
            }
          });
        })
    }
    .width('100%')
    .padding({ left: 12, right: 16, top: 18, bottom: 20 })
    .linearGradient({ angle: 135, colors: [['#1B3FA8', 0], ['#3B6BFF', 1]] })
  }

  @Builder
  LogCard(log: ExecutionLog) {
    Column({ space: 6 }) {
      Row({ space: 8 }) {
        Text(LogService.resultLabel(log.result))
          .fontSize(10)
          .fontColor(LogService.resultColor(log.result))
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .borderRadius(8)
          .backgroundColor('#F4F6FB')
        Text(log.ruleName)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.TEXT)
          .layoutWeight(1)
          .maxLines(1)
        Text(LogService.formatTime(log.timestamp))
          .fontSize(10)
          .fontColor(Theme.SUB)
      }
      .width('100%')
      Text(`触发：${log.triggerReason}`)
        .fontSize(11)
        .fontColor(Theme.SUB)
        .width('100%')
      Text(`动作：${log.actionDescription}`)
        .fontSize(11)
        .fontColor(Theme.TEXT)
        .width('100%')
      Text(`${log.ruleId} · ${log.detail}`)
        .fontSize(10)
        .fontColor('#A5AFC0')
        .width('100%')
    }
    .padding(12)
    .borderRadius(14)
    .backgroundColor(Theme.CARD)
    .width('100%')
  }

  build() {
    Column() {
      this.PageHeader()

      Row({ space: 6 }) {
        ForEach(FILTERS, (filter: string, index: number) => {
          Text(FILTER_LABELS[index])
            .fontSize(11)
            .fontColor(this.filter === filter ? '#FFFFFF' : Theme.TEXT)
            .layoutWeight(1)
            .textAlign(TextAlign.Center)
            .padding({ top: 7, bottom: 7 })
            .borderRadius(9)
            .backgroundColor(this.filter === filter ? Theme.PRIMARY : '#FFFFFF')
            .onClick(() => {
              this.filter = filter;
            })
        })
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 10, bottom: 10 })
      .backgroundColor('#EDF1F9')

      Scroll() {
        Column({ space: 8 }) {
          ForEach(this.filteredLogs(), (log: ExecutionLog) => {
            this.LogCard(log)
          }, (log: ExecutionLog) => log.id)
          if (this.filteredLogs().length === 0) {
            Column({ space: 6 }) {
              Text('暂无日志')
                .fontSize(14)
                .fontColor(Theme.TEXT)
              Text('返回首页点击「运行自动化」生成执行记录')
                .fontSize(11)
                .fontColor(Theme.SUB)
            }
            .width('100%')
            .padding(40)
            .borderRadius(16)
            .backgroundColor(Theme.CARD)
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 12, bottom: 24 })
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
