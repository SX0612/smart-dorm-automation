# 开发过程记录

本项目按“一个大任务一个过程”的方式推进，每个阶段均完成代码、编译、模拟器运行和截图，并单独提交。

## 阶段一：工程骨架、设备管理与环境模拟

- 提交：`949a510` feat: 搭建工程骨架，完成设备管理与环境模拟模块
- 内容：统一数据模型 Models.ets、默认数据与场景、AppStore 单例；DeviceService、EnvironmentService；首页、设备页、环境页。
- 验证：首页展示 26℃/55%/300 lux 与四类设备；设备开关与参数可调；环境页输入 45℃ 被拒绝且状态保持原值。
- 截图：`screenshots/01-home.jpeg`、`01-device.jpeg`、`01-env.jpeg`、`01-env-invalid.jpeg`

## 阶段二：自动化规则管理

- 提交：`2d2964b` feat: 完成规则管理模块，支持增删改查、启停与优先级排序
- 内容：RuleService 校验、保存、删除、启停与排序；规则列表页、规则编辑页（条件/动作/优先级/AND-OR）。
- 验证：规则列表按优先级展示；新建“测试规则”后规则数量由 5 条变为 6 条。
- 截图：`screenshots/02-home.jpeg`、`02-rules.jpeg`、`02-rule-edit.jpeg`、`02-rule-edit-filled.jpeg`、`02-rules-saved.jpeg`

## 阶段三：规则引擎与执行日志

- 提交：`3293dc1` feat: 实现规则引擎与执行日志，支持条件快照、优先级排序和冲突跳过
- 内容：ConditionEvaluator、ConflictResolver、RuleEngine、LogService；日志页与首页运行入口。
- 验证：夜间休息模式下运行自动化，结果为“匹配 4 条规则 · 成功 4 · 冲突跳过 1 · 失败 0”；日志区分成功、条件不满足、冲突跳过，并注明占用规则。
- 截图：`screenshots/03-home-before.jpeg`、`03-night-scene.jpeg`、`03-run-result.jpeg`、`03-logs.jpeg`

## 阶段四：数据持久化与单元测试

- 提交：`271a50a` feat: 接入 Preferences 持久化与启动恢复，新增 9 条 hypium 单元测试
- 内容：StorageService、StateGuard、StatePersister、PreferencesPersister；启动恢复；9 条测试。
- 验证：切换夜间场景并运行自动化后结束进程，重启仍恢复 29℃/75%/10 lux、设备状态、6 条日志与最近摘要；`hvigorw test` 结果为 Tests run: 10, Failure: 0。
- 截图：`screenshots/04-before-restart.jpeg`、`04-after-restart.jpeg`
- 记录：`docs/test-result.txt`

## 阶段五：文档、报告与交付

- 提交：`79d0a97` docs: 添加 README、测试记录与架构/流程图
- 内容：README、架构图与流程图、测试记录、个人报告、过程记录。
- 仓库：https://github.com/SX0612/smart-dorm-automation
