# 智宿联动：智能宿舍实验室自动化规则编排 App

基于 HarmonyOS ArkTS + ArkUI 的课程期末项目，模拟宿舍照明、风扇、空调和窗帘四类设备，通过可编排的自动化规则实现环境联动。应用不依赖真实硬件与网络，可离线完整演示。

- 开发框架：ArkTS / ArkUI（Stage 模型）
- 目标平台：HarmonyOS 5.0.5（API 17），兼容 API 14+
- 开发工具：DevEco Studio 5.0.13.240
- 运行设备：Huawei Phone 模拟器（1260×2720）
- GitHub 账号：SX0612

## 一、功能清单

| 模块 | 功能 |
| --- | --- |
| 首页 | 环境摘要、场景切换、设备状态、运行自动化、最近执行摘要、功能入口 |
| 设备管理 | 智能灯/风扇/空调/窗帘的开关与参数控制（亮度、档位、模式与目标温度、开合比例） |
| 环境模拟 | 温度 10–40℃、湿度 20–90%、光照 0–1000 lux、夜间模式；滑块与精确输入，越界拒绝 |
| 规则管理 | 规则新增、编辑、删除、启停；优先级 1–100；AND/OR；条件与动作可视化编辑 |
| 规则引擎 | 环境快照、启用规则筛选、条件判断、优先级排序、同优先级 ruleId 稳定排序、冲突跳过、动作失败捕获 |
| 执行日志 | 成功、条件不满足、规则停用、冲突跳过、动作失败五类结果；按时间倒序；最多 200 条 |
| 持久化 | Preferences 保存环境、设备、规则、日志、当前场景和最近执行摘要；启动自动恢复 |
| 单元测试 | 9 条 hypium 用例，覆盖正常、边界、异常 |

## 二、工程结构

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
```

## 三、运行步骤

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

## 四、演示流程

1. 首页点击「运行自动化」，默认环境（26℃/55%/300 lux）下所有规则条件不满足，日志记录“条件不满足”。
2. 切换到「夜间休息模式」（29℃/75%/10 lux/夜间开启）。
3. 再次点击「运行自动化」，可观察到：
   - R03 闷热自动制冷（优先级 90）匹配，空调开启并切换制冷；
   - R01 高温自动通风（优先级 80）匹配，风扇开启；
   - R02 光线不足开灯（优先级 70）匹配，智能灯开启；
   - R05 夜间静音关风扇（优先级 50）与 R01 对风扇的开关动作冲突，被跳过，日志注明占用规则。
4. 打开「执行日志」查看成功、条件不满足、冲突跳过五类记录及触发原因。
5. 结束应用进程后重新启动，环境、设备、规则、日志和当前场景均恢复。

## 五、单元测试

测试源码：`entry/src/test/SmartDorm.test.ets`，共 9 条用例。

```powershell
$env:DEVECO_SDK_HOME="<DevEco Studio 安装目录>\sdk"
& "<DevEco Studio 安装目录>\tools\node\node.exe" "<DevEco Studio 安装目录>\tools\hvigor\bin\hvigorw.js" test --mode module -p product=default -p buildMode=debug
```

最近一次执行结果：

```
class=SmartDormCoreTest
test=A01_and_rule_matched            result=Success
test=A02_temperature_boundary        result=Success
test=A03_action_missing_device       result=Success
test=B01_environment_update          result=Success
test=B02_environment_bounds          result=Success
test=B03_environment_reject          result=Success
test=C01_rule_persist_roundtrip      result=Success
test=C02_same_priority_stable        result=Success
test=C03_corrupt_data_fallback       result=Success
Tests run: 10, Failure: 0, Error: 0, Pass: 10, Ignore: 0
```

完整记录见 `docs/test-result.txt`。

## 六、运行截图

| 首页 | 设备管理 | 环境模拟 |
| --- | --- | --- |
| ![](screenshots/03-run-result.jpeg) | ![](screenshots/01-device.jpeg) | ![](screenshots/03-env-check.jpeg) |

| 规则列表 | 规则编辑 | 执行日志 |
| --- | --- | --- |
| ![](screenshots/02-rules.jpeg) | ![](screenshots/02-rule-edit-filled.jpeg) | ![](screenshots/03-logs.jpeg) |

| 重启前 | 重启后恢复 |
| --- | --- |
| ![](screenshots/04-before-restart.jpeg) | ![](screenshots/04-after-restart.jpeg) |

## 七、默认规则

| 编号 | 名称 | 条件 | 动作 | 优先级 |
| --- | --- | --- | --- | --- |
| R01 | 高温自动通风 | 温度 ≥ 28℃ | 风扇开启 | 80 |
| R02 | 光线不足开灯 | 光照 ≤ 30 lux | 智能灯开启 | 70 |
| R03 | 闷热自动制冷 | 温度 ≥ 28℃ 且 湿度 ≥ 70% | 空调开启并切换制冷 | 90 |
| R04 | 夜间关闭照明 | 夜间模式为开 且 光照 ≥ 100 lux | 智能灯关闭 | 60 |
| R05 | 夜间静音关风扇 | 夜间模式为开 | 风扇关闭 | 50 |

## 八、交付材料

- 个人报告：`鸿蒙高级应用开发工程师认证_期末大作业个人报告_智宿联动.docx`
- 开发过程记录：`docs/progress.md`
- 测试输出记录：`docs/test-result.txt`
- 架构图 / 流程图：`docs/architecture.png`、`docs/flow.png`

## 九、已知限制

- 设备与环境均为本地模拟，不接入真实智能家居硬件或云平台。
- 未实现用户账号、多端同步与多人协作。
- 规则条件字段限定为温度、湿度、光照和夜间模式四项。
- 模拟器安装使用未签名 HAP；真机安装需在 DevEco Studio 中配置签名。
