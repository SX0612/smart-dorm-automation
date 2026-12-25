# 第一部分 · 成员A（01）：规则引擎与联动执行

- 负责人：成员A（01）
- GitHub 账号：SX0612
- 负责模块：`features/engine/RuleEngine.ets`、`ConditionEvaluator.ets`、`ConflictResolver.ets`
- 个人报告：[reports/01-成员A-规则引擎-个人报告.docx](../../reports/01-成员A-规则引擎-个人报告.docx)
- 演示视频：[video/part-a-rule-engine.mp4](../../video/part-a-rule-engine.mp4)

## 本部分源码

| 文件 | 说明 |
| --- | --- |
| `src/ConditionEvaluator.ets` | 单条件比较、AND/OR 组合判断、触发原因文案 |
| `src/ConflictResolver.ets` | 以 `deviceId + actionType` 为单位占用动作，冲突时注明占用规则 |
| `src/RuleEngine.ets` | 环境快照、启用筛选、稳定排序、条件判断、冲突跳过、动作分发、日志与摘要 |
| `tests/Engine.test.ets` | A01 正常、A02 边界、A03 异常三条 hypium 用例 |

## 关键接口

```ts
ConditionEvaluator.evaluate(condition: RuleCondition, env: EnvironmentData): boolean
ConditionEvaluator.evaluateAll(conditions: RuleCondition[], logic: 'AND' | 'OR', env: EnvironmentData): boolean
RuleEngine.runRules(rules: AutomationRule[], env: EnvironmentData, devices: DeviceState[]): EngineResult
```

## 测试与证据

- 单元测试结果：`evidence/test-result.txt`（`EngineTest` 三条全部 Success，完整记录见 `docs/test-result.txt`）
- 运行截图：`evidence/screenshots/`（切换场景前、夜间场景、运行结果、执行日志）
- 功能界面组图：`evidence/fig-features-a.png`
- 业务流程图：`docs/flow.png` / `docs/flow.html`
- 运行演示：`video/part-a-rule-engine.mp4`（夜间场景 → 运行自动化 → 冲突跳过与日志）

## 实现要点

1. 每轮开始时复制 `EnvironmentData` 作为快照，设备动作不会改变本轮条件判断。
2. 规则按 `priority` 降序、同优先级按 `ruleId` 字典序升序排序，保证相同输入得到相同结果。
3. 冲突以“同一设备 + 同一动作类型”为单位判定，空调“开机”和“切换模式”可以同时生效，风扇“开/关”会正确互斥。
4. 夜间休息模式下运行结果为“匹配 4 条规则 · 成功 4 · 冲突跳过 1 · 失败 0”，R05 被 R01 占用并记录原因。
