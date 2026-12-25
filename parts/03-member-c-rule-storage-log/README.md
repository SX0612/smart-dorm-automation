# 第三部分 · 成员C（03）：规则管理、持久化与日志

- 负责人：成员C（03）
- GitHub 账号：yusheng4477
- 负责模块：`features/rules/RuleService.ets`、`features/logs/LogService.ets`、`common/storage/*`、`common/state/AppStore.ets`、规则/日志页面与 `EntryAbility.ets`
- 个人报告：[reports/03-成员C-规则管理与持久化日志-个人报告.docx](../../reports/03-成员C-规则管理与持久化日志-个人报告.docx)
- 演示视频：[video/part-c-rule-storage-log.mp4](../../video/part-c-rule-storage-log.mp4)

## 本部分源码

| 文件 | 说明 |
| --- | --- |
| `src/RuleService.ets` | 规则校验、保存、删除、启停、排序、文案生成 |
| `src/LogService.ets` | 日志倒序追加、200 条裁剪、结果文案与颜色 |
| `src/StorageService.ets` | Preferences 初始化、AppState 与最近执行摘要读写、异常捕获 |
| `src/StateGuard.ets` | 恢复数据的结构与字段类型校验 |
| `src/PreferencesPersister.ets` / `StatePersister.ets` | 持久化接口与 Preferences 实现，写入失败置位提示 |
| `src/AppStore.ets` | 内存态唯一数据源与持久化触发 |
| `src/EntryAbility.ets` | 启动时先恢复数据再加载首页 |
| `src/RuleListPage.ets` / `RuleEditPage.ets` / `LogPage.ets` | 规则列表/编辑、日志筛选与展示 |
| `tests/StorageLog.test.ets` | C01 正常、C02 边界、C03 异常三条 hypium 用例 |

## 关键接口

```ts
RuleService.saveRule(rule: AutomationRule): string      // 空串表示成功
RuleService.deleteRule(ruleId: string): boolean
StorageService.loadAppState(): Promise<AppState | undefined>
StorageService.saveAppState(state: AppState): Promise<boolean>
LogService.append(entries: ExecutionLog[]): void
```

## 测试与证据

- 单元测试结果：`evidence/test-result.txt`（`StorageLogTest` 三条全部 Success）
- 运行截图：`evidence/screenshots/`（规则列表、规则编辑、规则保存、执行日志、重启前后）
- 功能界面组图：`evidence/fig-features-c.png`
- 业务流程图：`docs/flow-c.png` / `docs/flow-c.html`
- 运行演示：`video/part-c-rule-storage-log.mp4`（规则列表/新建 → 日志 → 结束进程后重启恢复）

## 实现要点

1. `RuleService.validate` 校验名称、优先级 1–100 整数、条件/动作非空、字段类型、设备存在与参数范围。
2. 所有状态变化经 `AppStore.persist()` 交给 `StatePersister` 注入的实现，页面不直接调用 Preferences。
3. 启动流程先 `StorageService.init` → `loadAppState` → `StateGuard` 校验，再 `loadContent`，避免首帧覆盖已保存数据。
4. 日志按时间倒序（最新在前）插入，超过 200 条裁剪最旧记录；重启后日志与最近执行摘要可恢复。
