import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { AutomationRule } from '../common/models/Models';
import { RuleService } from '../features/rules/RuleService';
import { Theme } from '../common/theme/Theme';

@Entry
@Component
struct RuleListPage {
  @State rules: AutomationRule[] = RuleService.sortedRules();

  onPageShow(): void {
    this.refresh();
  }

  refresh(): void {
    this.rules = RuleService.sortedRules();
  }

  openEditor(ruleId: string): void {
    router.pushUrl({ url: 'pages/RuleEditPage', params: { ruleId: ruleId } });
  }

  confirmDelete(rule: AutomationRule): void {
    AlertDialog.show({
      title: '删除规则',
      message: `确定删除「${rule.name}」吗？删除后不可恢复。`,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '删除',
        fontColor: Theme.DANGER,
        action: () => {
          RuleService.deleteRule(rule.id);
          promptAction.showToast({ message: '规则已删除', duration: 1500 });
          this.refresh();
        }
      }
    });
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
        Text('自动化规则')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
        Text(`共 ${this.rules.length} 条规则 · 按优先级排序`)
          .fontSize(11)
          .fontColor('#D6E1FF')
      }
      .alignItems(HorizontalAlign.Start)
      Blank()
      Text('+ 新建')
        .fontSize(13)
        .fontColor('#FFFFFF')
        .padding({ left: 12, right: 12, top: 7, bottom: 7 })
        .borderRadius(16)
        .backgroundColor('#33FFFFFF')
        .onClick(() => {
          this.openEditor('');
        })
    }
    .width('100%')
    .padding({ left: 12, right: 16, top: 18, bottom: 20 })
    .linearGradient({ angle: 135, colors: [['#1B3FA8', 0], ['#3B6BFF', 1]] })
  }

  @Builder
  RuleCard(rule: AutomationRule) {
    Column({ space: 10 }) {
      Row({ space: 8 }) {
        Text(rule.enabled ? '启用' : '停用')
          .fontSize(10)
          .fontColor(rule.enabled ? Theme.ACCENT : Theme.SUB)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .borderRadius(8)
          .backgroundColor(rule.enabled ? Theme.SOFT_GREEN : '#F0F2F7')
        Text(rule.id)
          .fontSize(10)
          .fontColor(Theme.SUB)
        Blank()
        Text(`优先级 ${rule.priority}`)
          .fontSize(11)
          .fontColor(Theme.PRIMARY)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .borderRadius(8)
          .backgroundColor(Theme.SOFT_BLUE)
        Toggle({ type: ToggleType.Switch, isOn: rule.enabled })
          .selectedColor(Theme.PRIMARY)
          .onChange((isOn: boolean) => {
            RuleService.setEnabled(rule.id, isOn);
            this.refresh();
          })
      }
      .width('100%')

      Text(rule.name.length === 0 ? '未命名规则' : rule.name)
        .fontSize(17)
        .fontWeight(FontWeight.Medium)
        .fontColor(Theme.TEXT)
        .width('100%')

      Column({ space: 4 }) {
        Row({ space: 6 }) {
          Text(rule.logic)
            .fontSize(9)
            .fontColor(Theme.PRIMARY)
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .borderRadius(4)
            .backgroundColor(Theme.SOFT_BLUE)
          Text(RuleService.conditionSummary(rule))
            .fontSize(12)
            .fontColor(Theme.SUB)
            .layoutWeight(1)
            .maxLines(2)
        }
        .width('100%')
        Row({ space: 6 }) {
          Text('动作')
            .fontSize(9)
            .fontColor(Theme.ACCENT)
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .borderRadius(4)
            .backgroundColor(Theme.SOFT_GREEN)
          Text(RuleService.actionSummary(rule))
            .fontSize(12)
            .fontColor(Theme.SUB)
            .layoutWeight(1)
            .maxLines(2)
        }
        .width('100%')
      }
      .padding(10)
      .borderRadius(10)
      .backgroundColor('#F7F9FD')
      .width('100%')

      Row({ space: 10 }) {
        Button('编辑')
          .fontSize(12)
          .height(32)
          .layoutWeight(1)
          .fontColor(Theme.PRIMARY)
          .backgroundColor(Theme.SOFT_BLUE)
          .onClick(() => {
            this.openEditor(rule.id);
          })
        Button('删除')
          .fontSize(12)
          .height(32)
          .layoutWeight(1)
          .fontColor(Theme.DANGER)
          .backgroundColor(Theme.SOFT_RED)
          .onClick(() => {
            this.confirmDelete(rule);
          })
      }
      .width('100%')
    }
    .padding(16)
    .borderRadius(18)
    .backgroundColor(Theme.CARD)
    .shadow({ radius: 12, color: '#142E5B12', offsetY: 5 })
  }

  build() {
    Column() {
      this.PageHeader()
      Scroll() {
        Column({ space: 14 }) {
          Text('规则按优先级从高到低展示；同优先级按规则 ID 字典序排列。')
            .fontSize(11)
            .fontColor(Theme.SUB)
            .width('100%')
            .padding(12)
            .borderRadius(12)
            .backgroundColor(Theme.SOFT_BLUE)
          ForEach(this.rules, (rule: AutomationRule) => {
            this.RuleCard(rule)
          })
          if (this.rules.length === 0) {
            Column({ space: 6 }) {
              Text('还没有自动化规则')
                .fontSize(14)
                .fontColor(Theme.TEXT)
              Text('点击右上角「+ 新建」创建第一条规则')
                .fontSize(11)
                .fontColor(Theme.SUB)
            }
            .width('100%')
            .padding(40)
            .borderRadius(18)
            .backgroundColor(Theme.CARD)
          }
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
