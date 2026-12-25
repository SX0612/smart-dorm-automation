# 三部分代码与交付物总览

本项目按需求说明书 7.2 节的三人职责，把源码、测试、截图、视频和个人报告分别整理为三个部分；同时保留根目录下可直接编译运行的 HarmonyOS 工程（唯一可构建源码仍为 `entry/src/main/ets/`）。

| 部分 | 负责人 | 负责模块 | 源码快照 | 测试 | 报告 | 演示视频 |
| --- | --- | --- | --- | --- | --- | --- |
| 01 | 成员A（01）· SX0612 | 规则引擎与联动执行 | [01-member-a-rule-engine](01-member-a-rule-engine/) | A01–A03 | `reports/01-成员A-规则引擎-个人报告.docx`（本地） | `video/part-a-rule-engine.mp4`（本地） |
| 02 | 成员B（02）· XGMCG | 设备管理与环境模拟 | [02-member-b-device-environment](02-member-b-device-environment/) | B01–B03 | `reports/02-成员B-设备与环境-个人报告.docx`（本地） | `video/part-b-device-environment.mp4`（本地） |
| 03 | 成员C（03）· yusheng4477 | 规则管理、持久化与日志 | [03-member-c-rule-storage-log](03-member-c-rule-storage-log/) | C01–C03 | `reports/03-成员C-规则管理与持久化日志-个人报告.docx`（本地） | `video/part-c-rule-storage-log.mp4`（本地） |

## 公共基础（三人共同约定）

- `entry/src/main/ets/common/models/Models.ets`：统一数据模型与范围常量
- `entry/src/main/ets/common/models/Defaults.ets`：默认环境、四类设备、场景与 R01–R05 规则
- `entry/src/main/ets/common/theme/Theme.ets`：界面颜色常量
- `entry/src/main/ets/pages/Index.ets`：首页集成（场景切换、运行自动化入口、最近摘要）
- 工程配置、资源与 `screenshots/` 原始运行截图

## 说明

- 各 `parts/0x-.../src` 是对应成员负责源码的交付快照，便于按人查阅；参与编译的规范路径见各 README 表格。
- 单元测试位于 `entry/src/test/`，已按成员拆分为 `Engine.test.ets`、`DeviceEnv.test.ets`、`StorageLog.test.ets`，`List.test.ets` 统一注册。
- 三人各自使用本人 GitHub 账号提交对应部分，提交记录见本地各报告表 4.1 与根目录 README。
- 三份个人报告与四段演示视频仅保存在本地 `reports/`、`video/` 目录，不随仓库上传。
