# 开发过程记录

本项目按需求说明书 7.2 节的三人分工，在全新仓库中以三名成员身份重建提交历史：`main` 保留公共基线与整合结果，每名成员在独立特性分支完成本人模块，再通过 Pull Request 合并回 `main`。

## 一、分支、PR 与提交总览

| 成员 | GitHub 账号 | 特性分支 | PR | 本人提交 |
| --- | --- | --- | --- | --- |
| 宋旭（01） | SX0612 | `feature/member-a-rule-engine` | [#1](https://github.com/SX0612/smart-dorm-automation/pull/1) | `eb10ae8` feat(engine)、`a4812e6` test(engine)、`06fdea6` docs(part-a) |
| 刘永康（02） | XGMCG | `feature/member-b-device-environment` | [#2](https://github.com/SX0612/smart-dorm-automation/pull/2) | `256a1ac` feat(device-env)、`0b93542` test(device-env)、`b9a633f` docs(part-b) |
| 陈宇航（03） | yusheng4477 | `feature/member-c-rule-storage-log` | [#3](https://github.com/SX0612/smart-dorm-automation/pull/3) | `040cc0b` feat(rules)、`7525eb1` feat(storage-log)、`2928fa5` test(storage-log)、`8a2e654` docs(part-c) |

公共基线与合并记录：

- `4e6cacd` chore: 初始化仓库（SX0612）
- `0e73034` chore: 初始化工程配置、公共资源与数据模型（SX0612，`main` 基线）
- `ee1f281` Merge pull request #1（宋旭的特性分支）
- `0236a43` Merge pull request #2（刘永康的特性分支）
- `1c80437` Merge pull request #3（陈宇航的特性分支）

## 二、模块内容与过程

### 宋旭（SX0612）：规则引擎与首页自动化执行

- `eb10ae8` feat(engine): 实现 ConditionEvaluator、ConflictResolver、RuleEngine 与首页自动化执行入口
- `a4812e6` test(engine): 添加 A01–A03 规则引擎单元测试
- `06fdea6` docs(part-a): 补充 `parts/01-member-a-rule-engine/` 交付包、业务流程图与运行截图
- 验证：夜间休息模式下运行自动化，结果为“匹配 4 条规则 · 成功 4 · 冲突跳过 1 · 失败 0”，日志记录冲突跳过及占用规则。

### 刘永康（XGMCG）：设备管理与环境模拟

- `256a1ac` feat(device-env): 实现四类设备管理与环境模拟服务及设备页、环境页
- `0b93542` test(device-env): 添加 B01–B03 设备与环境单元测试
- `b9a633f` docs(part-b): 补充 `parts/02-member-b-device-environment/` 交付包、业务流程图与运行截图
- 验证：设备开关、亮度、档位、空调模式与目标温度、窗帘开合均可调；环境输入 45℃ 被拒绝并提示，原值保持。

### 陈宇航（yusheng4477）：规则管理、持久化与日志

- `040cc0b` feat(rules): 完成规则增删改查、启停与优先级排序
- `7525eb1` feat(storage-log): 接入 Preferences 持久化、启动恢复与执行日志
- `2928fa5` test(storage-log): 添加 C01–C03 规则、持久化与日志单元测试
- `8a2e654` docs(part-c): 补充 `parts/03-member-c-rule-storage-log/` 交付包、业务流程图与运行截图
- 验证：规则保存与重启恢复、同优先级按 ruleId 排序、损坏数据回退默认；执行日志按时间倒序展示。

## 三、最终验证

- 单元测试：`Tests run: 10, Failure: 0, Error: 0, Pass: 10, Ignore: 0`（A01–A03、B01–B03、C01–C03 及工程自带示例），最终测试注册在整合提交中统一启用。
- 三份本地报告：均为 23 页，已转 PDF 检查表 2.1、表 4.1、表 5.1 排版；姓名与学号处保留占位符。
- 三份个人报告与四段运行演示视频仅保存在本地 `reports/`、`video/`，不随仓库上传。
