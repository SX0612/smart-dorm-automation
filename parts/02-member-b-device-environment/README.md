# 第二部分 · 成员B（02）：设备管理与环境模拟

- 负责人：成员B（02）
- GitHub 账号：XGMCG
- 负责模块：`features/devices/DeviceService.ets`、`features/environment/EnvironmentService.ets`、`pages/DevicePage.ets`、`pages/EnvironmentPage.ets`
- 个人报告：[reports/02-成员B-设备与环境-个人报告.docx](../../reports/02-成员B-设备与环境-个人报告.docx)
- 演示视频：[video/part-b-device-environment.mp4](../../video/part-b-device-environment.mp4)

## 本部分源码

| 文件 | 说明 |
| --- | --- |
| `src/DeviceService.ets` | 智能灯、风扇、空调、窗帘的开关、数值、模式控制与 `applyAction` 动作入口 |
| `src/EnvironmentService.ets` | 温度/湿度/光照/夜间模式校验、写入、学习模式与夜间休息模式场景切换 |
| `src/DevicePage.ets` | 四类设备卡片、Toggle、Slider、档位与模式按钮、Toast 反馈 |
| `src/EnvironmentPage.ets` | 实时滑块、精确输入、应用参数、预设场景、越界提示 |
| `tests/DeviceEnv.test.ets` | B01 正常、B02 边界、B03 异常三条 hypium 用例 |

## 关键接口

```ts
DeviceService.applyAction(action: DeviceAction): ActionResult
DeviceService.setValue(deviceId: string, value: number): ActionResult
EnvironmentService.update(next: EnvironmentData): string   // 空串表示成功
EnvironmentService.applyScene(sceneId: string): boolean
```

## 测试与证据

- 单元测试结果：`evidence/test-result.txt`（`DeviceEnvTest` 三条全部 Success）
- 运行截图：`evidence/screenshots/`（设备管理、环境模拟、越界提示、设备开关）
- 功能界面组图：`evidence/fig-features-b.png`
- 业务流程图：`docs/flow-b.png` / `docs/flow-b.html`
- 运行演示：`video/part-b-device-environment.mp4`（设备手动控制 → 输入 45℃ 被拒绝 → 原值保持）

## 实现要点

1. 设备参数范围：亮度 0–100%、风扇 1–3 档、空调目标温度 16–30℃、窗帘 0–100%。
2. 环境范围：温度 10–40℃、湿度 20–90%、光照 0–1000 lux；非有限数值同样拒绝。
3. 服务层统一以 `ActionResult` 或错误文案返回失败，不向页面抛出异常；非法数据不写入内存与持久化数据。
4. 手动控制与规则引擎读取同一份 `AppStore` 设备状态，保证界面显示与联动结果一致。
