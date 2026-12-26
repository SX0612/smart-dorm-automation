# 智宿联动：智能宿舍实验室自动化规则编排 App

基于 HarmonyOS ArkTS + ArkUI 的课程期末项目，模拟宿舍照明、风扇、空调和窗帘四类设备，通过可编排的自动化规则实现环境联动。应用不依赖真实硬件与网络，可离线完整演示。

- 开发框架：ArkTS / ArkUI（Stage 模型）
- 目标平台：HarmonyOS 5.0.5（API 17），兼容 API 14+
- 开发工具：DevEco Studio 5.0.13.240
- 运行设备：Huawei Phone 模拟器（1260×2720）
- 共享仓库：https://github.com/SX0612/smart-dorm-automation
- 协作方式：三人各自在特性分支完成本人模块，通过 Pull Request 合并至 `main`

## 协作分支

| 成员 | GitHub 账号 | 特性分支 | Pull Request |
| --- | --- | --- | --- |
| 宋旭（01） | SX0612 | `feature/member-a-rule-engine` | [#1](https://github.com/SX0612/smart-dorm-automation/pull/1) |
| 刘永康（02） | XGMCG | `feature/member-b-device-environment` | [#2](https://github.com/SX0612/smart-dorm-automation/pull/2) |
| 陈宇航（03） | yusheng4477 | `feature/member-c-rule-storage-log` | [#3](https://github.com/SX0612/smart-dorm-automation/pull/3) |

## 一、三人分工

| 成员 | 负责模块 | 源码位置 | 单元测试 | 个人报告（本地） | 演示视频（本地） | GitHub 账号 |
| --- | --- | --- | --- | --- | --- | --- |
| 宋旭（01） | 规则引擎与联动执行 | `features/engine/` | `Engine.test.ets`（A01–A03） | `reports/01-宋旭-规则引擎-个人报告.docx` | `video/part-a-rule-engine.mp4` | SX0612 |
| 刘永康（02） | 设备管理与环境模拟 | `features/devices/`、`features/environment/`、`DevicePage`、`EnvironmentPage` | `DeviceEnv.test.ets`（B01–B03） | `reports/02-刘永康-设备与环境-个人报告.docx` | `video/part-b-device-environment.mp4` | XGMCG |
| 陈宇航（03） | 规则管理、持久化与日志 | `features/rules/`、`features/logs/`、`common/storage/`、`common/state/`、规则/日志页面、`EntryAbility` | `StorageLog.test.ets`（C01–C03） | `reports/03-陈宇航-规则管理与持久化日志-个人报告.docx` | `video/part-c-rule-storage-log.mp4` | yusheng4477 |

三部分代码、截图与测试记录按成员整理在 [`parts/`](parts/README.md) 下；三份个人报告与演示视频只保存在本地 `reports/`、`video/` 目录，不随仓库上传：

```
parts/
├── README.md                              三部分总览
├── 01-member-a-rule-engine/               宋旭：源码快照、A01–A03 测试、截图、测试记录
├── 02-member-b-device-environment/        刘永康：源码快照、B01–B03 测试、截图、测试记录
└── 03-member-c-rule-storage-log/          陈宇航：源码快照、C01–C03 测试、截图、测试记录
```

根目录仍是可直接编译运行的 HarmonyOS 工程，规范源码位于 `entry/src/main/ets/`；`parts/` 是按人归档的交付快照。

## 二、功能清单

| 模块 | 功能 |
| --- | --- |
| 首页 | 环境摘要、场景切换、设备状态、运行自动化、最近执行摘要、功能入口 |
| 设备管理 | 智能灯/风扇/空调/窗帘的开关与参数控制（亮度、档位、模式与目标温度、开合比例） |
| 环境模拟 | 温度 10–40℃、湿度 20–90%、光照 0–1000 lux、夜间模式；滑块与精确输入，越界拒绝 |
| 规则管理 | 规则新增、编辑、删除、启停；优先级 1–100；AND/OR；条件与动作可视化编辑 |
| 规则引擎 | 环境快照、启用规则筛选、条件判断、优先级排序、同优先级 ruleId 稳定排序、冲突跳过、动作失败捕获 |
| 执行日志 | 成功、条件不满足、规则停用、冲突跳过、动作失败五类结果；按时间倒序；最多 200 条 |
| 持久化 | Preferences 保存环境、设备、规则、日志、当前场景和最近执行摘要；启动自动恢复 |
| 单元测试 | 9 条 hypium 用例按三名成员拆分，每人 3 条，覆盖正常、边界、异常 |

## 三、工程结构

```
entry/src/main/ets/
├── pages/
│   ├── Index.ets              首页
│   ├── DevicePage.ets         设备管理
│   ├── EnvironmentPage.ets    环境模拟
│   ├── RuleListPage.ets       规则列表
│   ├── RuleEditPage.ets       规则编辑
│   └── LogPage.ets            执行日志
├── features/
│   ├── devices/DeviceService.ets
│   ├── environment/EnvironmentService.ets
│   ├── rules/RuleService.ets
│   ├── engine/ConditionEvaluator.ets
│   ├── engine/ConflictResolver.ets
│   ├── engine/RuleEngine.ets
│   └── logs/LogService.ets
└── common/
    ├── models/Models.ets      统一数据模型
    ├── models/Defaults.ets    默认设备、规则和场景
    ├── state/AppStore.ets     内存态全局仓库
    ├── state/StatePersister.ets 持久化抽象
    ├── storage/StorageService.ets     Preferences 读写
    ├── storage/PreferencesPersister.ets 持久化实现
    ├── storage/StateGuard.ets  本地数据校验
    └── theme/Theme.ets         颜色常量

entry/src/test/
├── Engine.test.ets            宋旭：A01–A03
├── DeviceEnv.test.ets         刘永康：B01–B03
├── StorageLog.test.ets        陈宇航：C01–C03
├── TestHelpers.ets            测试规则构造辅助
├── LocalUnit.test.ets         工程自带示例
└── List.test.ets              统一注册入口
```

## 四、运行步骤

1. 使用 DevEco Studio 5.0.13 或更高版本打开工程根目录。
2. 等待 ohpm 同步完成（依赖仅 `@ohos/hypium` 与 `@ohos/hamock`）。
3. 启动 Huawei Phone 模拟器（HarmonyOS 5.0.5 / API 17）。
4. 点击 Run 运行 `entry` 模块，或使用命令行构建：

```powershell
$env:DEVECO_SDK_HOME="<DevEco Studio 安装目录>\sdk"
& "<DevEco Studio 安装目录>\tools\node\node.exe" "<DevEco Studio 安装目录>\tools\hvigor\bin\hvigorw.js" --mode module -p product=default -p buildMode=debug assembleHap
```

5. 生成的 HAP 位于 `entry/build/default/outputs/default/`，可通过 hdc 安装：

```powershell
hdc install -r entry/build/default/outputs/default/entry-default-unsigned.hap
hdc shell aa start -a EntryAbility -b com.example.myapplicationbigwork
```

## 五、演示流程

1. 首页点击「运行自动化」，默认环境（26℃/55%/300 lux）下所有规则条件不满足，日志记录“条件不满足”。
2. 切换到「夜间休息模式」（29℃/75%/10 lux/夜间开启）。
3. 再次点击「运行自动化」，可观察到：
   - R03 闷热自动制冷（优先级 90）匹配，空调开启并切换制冷；
   - R01 高温自动通风（优先级 80）匹配，风扇开启；
   - R02 光线不足开灯（优先级 70）匹配，智能灯开启；
   - R05 夜间静音关风扇（优先级 50）与 R01 对风扇的开关动作冲突，被跳过，日志注明占用规则。
4. 打开「执行日志」查看成功、条件不满足、冲突跳过等记录及触发原因。
5. 结束应用进程后重新启动，环境、设备、规则、日志和当前场景均恢复。

## 六、运行演示视频

视频保存在本地 `video/` 目录（不随仓库上传），均在 Huawei Phone 模拟器上真实录制，由 `scripts/record_demo.py` 驱动生成：

| 文件 | 内容 | 时长 |
| --- | --- | --- |
| `video/demo-full.mp4` | 完整流程演示（启动 → 设备/环境 → 规则 → 运行 → 日志 → 重启恢复） | 约 92 秒 |
| `video/part-a-rule-engine.mp4` | 宋旭 演示片段 | 约 27 秒 |
| `video/part-b-device-environment.mp4` | 刘永康 演示片段 | 约 26 秒 |
| `video/part-c-rule-storage-log.mp4` | 陈宇航 演示片段 | 约 23 秒 |

章节时间戳见本地 `video/README.md` 与 `video/chapters.json`。

## 七、单元测试

测试源码位于 `entry/src/test/`，共 9 条业务用例（另含 1 条工程自带示例），每名成员 3 条。运行命令：

```powershell
$env:DEVECO_SDK_HOME="<DevEco Studio 安装目录>\sdk"
& "<DevEco Studio 安装目录>\tools\node\node.exe" "<DevEco Studio 安装目录>\tools\hvigor\bin\hvigorw.js" test --mode module -p product=default -p buildMode=debug
```

最近一次执行结果（完整记录见 [`docs/test-result.txt`](docs/test-result.txt)）：

```
class=EngineTest
test=A01_and_rule_matched            result=Success
test=A02_temperature_boundary        result=Success
test=A03_action_missing_device       result=Success
class=DeviceEnvTest
test=B01_environment_update          result=Success
test=B02_environment_bounds          result=Success
test=B03_environment_reject          result=Success
class=StorageLogTest
test=C01_rule_persist_roundtrip      result=Success
test=C02_same_priority_stable        result=Success
test=C03_corrupt_data_fallback       result=Success
Tests run: 10, Failure: 0, Error: 0, Pass: 10, Ignore: 0
```

## 八、运行截图

| 首页 | 设备管理 | 环境模拟 |
| --- | --- | --- |
| ![](screenshots/03-run-result.jpeg) | ![](screenshots/01-device.jpeg) | ![](screenshots/03-env-check.jpeg) |

| 规则列表 | 规则编辑 | 执行日志 |
| --- | --- | --- |
| ![](screenshots/02-rules.jpeg) | ![](screenshots/02-rule-edit-filled.jpeg) | ![](screenshots/03-logs.jpeg) |

| 重启前 | 重启后恢复 |
| --- | --- |
| ![](screenshots/04-before-restart.jpeg) | ![](screenshots/04-after-restart.jpeg) |

## 九、默认规则

| 编号 | 名称 | 条件 | 动作 | 优先级 |
| --- | --- | --- | --- | --- |
| R01 | 高温自动通风 | 温度 ≥ 28℃ | 风扇开启 | 80 |
| R02 | 光线不足开灯 | 光照 ≤ 30 lux | 智能灯开启 | 70 |
| R03 | 闷热自动制冷 | 温度 ≥ 28℃ 且 湿度 ≥ 70% | 空调开启并切换制冷 | 90 |
| R04 | 夜间关闭照明 | 夜间模式为开 且 光照 ≥ 100 lux | 智能灯关闭 | 60 |
| R05 | 夜间静音关风扇 | 夜间模式为开 | 风扇关闭 | 50 |

## 十、交付材料

- 个人报告（三份，仅本地保存、不随仓库上传）：`reports/`（宋旭 / 刘永康 / 陈宇航）
- 三部分代码与证据：`parts/`（见 `parts/README.md`）
- 运行演示视频（仅本地保存、不随仓库上传）：`video/`（完整视频与三个分片段，见 `video/README.md`）
- 开发过程记录：`docs/progress.md`
- 测试输出记录：`docs/test-result.txt`
- 架构图 / 流程图：`docs/architecture.png`、`docs/flow.png`、`docs/flow-b.png`、`docs/flow-c.png`
- 报告生成脚本：`scripts/build_reports.py`；视频录制脚本：`scripts/record_demo.py`

## 十一、已知限制

- 设备与环境均为本地模拟，不接入真实智能家居硬件或云平台。
- 未实现用户账号、多端同步与多人协作。
- 规则条件字段限定为温度、湿度、光照和夜间模式四项。
- 模拟器安装使用未签名 HAP；真机安装需在 DevEco Studio 中配置签名。
