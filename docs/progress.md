# 开发过程记录

本项目按“一个大任务一个过程”的方式推进，每个阶段均完成代码、编译、模拟器运行和截图，并单独提交；最终按需求说明书 7.2 节的三人职责整理为三个部分。

## 一、开发阶段（代码与截图）

### 阶段一：工程骨架、设备管理与环境模拟（成员B 负责模块）

- 提交：`949a510` feat: 搭建工程骨架，完成设备管理与环境模拟模块
- 内容：统一数据模型 Models.ets、默认数据与场景、AppStore 单例；DeviceService、EnvironmentService；首页、设备页、环境页。
- 验证：首页展示 26℃/55%/300 lux 与四类设备；设备开关与参数可调；环境页输入 45℃ 被拒绝且状态保持原值。
- 截图：`screenshots/01-home.jpeg`、`01-device.jpeg`、`01-env.jpeg`、`01-env-invalid.jpeg`

### 阶段二：自动化规则管理（成员C 负责模块）

- 提交：`2d2964b` feat: 完成规则管理模块，支持增删改查、启停与优先级排序
- 内容：RuleService 校验、保存、删除、启停与排序；规则列表页、规则编辑页（条件/动作/优先级/AND-OR）。
- 验证：规则列表按优先级展示；新建“测试规则”后规则数量由 5 条变为 6 条。
- 截图：`screenshots/02-home.jpeg`、`02-rules.jpeg`、`02-rule-edit.jpeg`、`02-rule-edit-filled.jpeg`、`02-rules-saved.jpeg`

### 阶段三：规则引擎与执行日志（成员A 负责模块）

- 提交：`3293dc1` feat: 实现规则引擎与执行日志，支持条件快照、优先级排序和冲突跳过
- 内容：ConditionEvaluator、ConflictResolver、RuleEngine、LogService；日志页与首页运行入口。
- 验证：夜间休息模式下运行自动化，结果为“匹配 4 条规则 · 成功 4 · 冲突跳过 1 · 失败 0”；日志区分成功、条件不满足、冲突跳过，并注明占用规则。
- 截图：`screenshots/03-home-before.jpeg`、`03-night-scene.jpeg`、`03-run-result.jpeg`、`03-logs.jpeg`

### 阶段四：数据持久化与单元测试（成员C 负责模块 + 全组）

- 提交：`271a50a` feat: 接入 Preferences 持久化与启动恢复，新增 9 条 hypium 单元测试
- 内容：StorageService、StateGuard、StatePersister、PreferencesPersister；启动恢复；9 条测试。
- 验证：切换夜间场景并运行自动化后结束进程，重启仍恢复 29℃/75%/10 lux、设备状态、6 条日志与最近摘要；`hvigorw test` 结果为 Tests run: 10, Failure: 0。
- 截图：`screenshots/04-before-restart.jpeg`、`04-after-restart.jpeg`
- 记录：`docs/test-result.txt`

## 二、按三人职责拆分与提交

### 成员A（01）· SX0612：规则引擎与联动执行

- `cfc0d73` test: 按三人职责拆分 hypium 单元测试并保留 A01–A03 引擎用例
- `0bc2a73` docs(part-a): 添加成员A规则引擎交付包

### 成员B（02）· XGMCG：设备管理与环境模拟

- `aa546f3` docs(flow-b): 添加设备管理与环境模拟业务流程图
- `ccfc929` docs(part-b): 添加成员B设备与环境交付包

### 成员C（03）· yusheng4477：规则管理、持久化与日志

- `1caa942` docs(part-c): 添加成员C规则管理、持久化与日志交付包

### 收尾与报告

- 三份个人报告保存在本地 `reports/` 目录，不随仓库上传（`reports/` 已加入 `.gitignore`）；此前提交过的报告文件在本次收尾提交中从仓库移除。
- 四段运行演示视频保存在本地 `video/` 目录，不随仓库上传（`video/` 已加入 `.gitignore`）。
- 根目录 README、`parts/` 总览、报告/录屏脚本与配图一并提交，仓库仅保留代码与三部分交付包。
- 仓库：https://github.com/SX0612/smart-dorm-automation

## 三、最终验证

- 单元测试：`Tests run: 10, Failure: 0, Error: 0, Pass: 10, Ignore: 0`（A01–A03、B01–B03、C01–C03 及工程自带示例）。
- 运行演示视频：`video/demo-full.mp4`（约 92 秒）与三段成员片段，1260×2720、约 6.72 fps。
- 三份本地报告：均为 23 页，已转 PDF 检查表 2.1、表 4.1、表 5.1 排版；姓名与学号处保留占位符，提交前需替换。
