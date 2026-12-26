# -*- coding: utf-8 -*-
"""根据课程模板生成三份成员个人报告（智宿联动）。

用法：
    python scripts/build_reports.py [--meta reports/meta.json]
meta.json 可覆盖成员 GitHub 账号与三份报告的 Git 提交记录。
"""
import copy
import json
import os
import sys

from docx import Document
from docx.enum.table import WD_TABLE_ALIGNMENT
from docx.enum.text import WD_ALIGN_PARAGRAPH
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor
from docx.text.paragraph import Paragraph
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TEMPLATE = os.path.join(ROOT, '鸿蒙高级应用开发工程师认证_期末大作业个人报告模板.docx')
REPORT_DIR = os.path.join(ROOT, 'reports')
REPO_URL = 'https://github.com/SX0612/smart-dorm-automation'

DEFAULT_META = {
    'github': {
        'A': 'SX0612',
        'B': 'XGMCG',
        'C': 'yusheng4477',
    },
    'commits': {
        'A': [
            ['eb10ae8', 'feat(engine): 实现规则引擎与首页自动化执行入口', 'ConditionEvaluator、ConflictResolver、RuleEngine；首页自动化执行入口'],
            ['a4812e6', 'test(engine): 添加 A01–A03 规则引擎单元测试', 'entry/src/test/Engine.test.ets'],
            ['06fdea6', 'docs(part-a): 补充规则引擎模块说明、流程图与运行截图', 'parts/01-member-a-rule-engine/；docs/flow*、fig-features-a.png、fig-run.png、screenshots/03-*'],
        ],
        'B': [
            ['256a1ac', 'feat(device-env): 实现四类设备管理与环境模拟', 'DeviceService、EnvironmentService、DevicePage、EnvironmentPage'],
            ['0b93542', 'test(device-env): 添加 B01–B03 设备与环境单元测试', 'entry/src/test/DeviceEnv.test.ets'],
            ['b9a633f', 'docs(part-b): 补充设备与环境模块说明、流程图与运行截图', 'parts/02-member-b-device-environment/；docs/flow-b*、fig-features-b.png、fig-run-b.png、screenshots/01-*'],
        ],
        'C': [
            ['040cc0b', 'feat(rules): 完成规则增删改查、启停与优先级排序', 'RuleService、RuleListPage、RuleEditPage'],
            ['7525eb1', 'feat(storage-log): 接入 Preferences 持久化、启动恢复与执行日志', 'LogService、StorageService、StateGuard、PreferencesPersister、AppStore、EntryAbility、LogPage'],
            ['8a2e654', 'docs(part-c): 补充规则管理、持久化与日志模块说明、流程图与运行截图', 'parts/03-member-c-rule-storage-log/；docs/flow-c*、fig-features-c.png、fig-run-c.png、screenshots/02-*、04-*'],
        ],
    },
}

# ---------------------------------------------------------------------------
# 通用文本
# ---------------------------------------------------------------------------
P_INTRO = [
    '本项目名为“智宿联动：智能宿舍实验室”，面向高校宿舍使用者。宿舍中常见的困扰是：午后温度升高时需要人工开风扇或空调，傍晚光线不足时需要开灯，夜间休息时又希望风扇保持安静、照明关闭。这些操作单独看都很简单，但在温度、湿度、光照和昼夜状态同时变化时，人工逐一判断既繁琐又容易遗漏。',
    '应用以本地模拟的四类设备（智能灯、风扇、空调、窗帘）和环境数据为输入，允许用户像搭积木一样配置自动化规则：选择温度、湿度、光照或夜间模式作为条件，设置大于、大于等于、小于、小于等于或等于的比较关系，组合 AND/OR 逻辑，并为规则指定设备动作和 1—100 的优先级。用户在首页点击“运行自动化”后，规则引擎使用本轮统一的环境快照完成匹配，按优先级从高到低执行动作，对同一设备的互斥动作执行冲突判定，并把每条规则的触发原因、动作结果和跳过原因写入执行日志。',
    '作品的核心价值在于把“环境感知—规则判断—设备联动—结果追踪”这一闭环完整地呈现出来：所有操作离线可复现，设备状态、规则、日志与当前场景在进程重启后仍能恢复，既可作为智能宿舍的原型演示，也可作为规则引擎、状态管理和本地持久化等技术点的教学样例。',
]

P_REQ = [
    '按照需求说明书的模块划分，本期要求的功能均已实现，并在模拟器上完成了端到端验证：',
    '· 首页与状态总览：展示温度、湿度、光照和夜间模式，展示四类设备名称、开关状态与数值属性，提供设备、环境、规则、日志入口，并展示当前场景和最近一次自动化执行摘要（FR-001—FR-004）。',
    '· 设备管理：智能灯、风扇、空调、窗帘均支持手动开关；灯亮度 0—100%、风扇 1—3 档、空调制冷/制热/自动模式与 16—30℃ 目标温度、窗帘 0—100% 开合均可调整；手动修改与规则执行读取同一份设备状态（FR-010—FR-014）。',
    '· 环境模拟：温度 10—40℃、湿度 20—90%、光照 0—1000 lux、夜间模式开关均可调整；滑块与精确输入并存，越界或非数字输入会被拒绝并给出提示，内存状态保持不变（FR-020—FR-024）。',
    '· 规则管理：支持新增、编辑、删除、启用和停用；优先级限制为 1—100 的整数；条件覆盖四个字段和五种比较符；支持 AND/OR；至少一条有效条件和一条有效动作才能保存（FR-030—FR-036）。',
    '· 规则引擎与联动执行：仅评估启用规则；每轮开始时创建环境快照；匹配规则按优先级降序、同优先级按 ruleId 字典序升序执行；同一设备同一类动作由高优先级规则占用，低优先级记为冲突跳过；设备缺失或参数非法时捕获失败而不崩溃，并返回“匹配/成功/冲突/失败”四项摘要（FR-040—FR-046）。',
    '· 执行日志：记录 ruleId、规则名称、触发原因、动作描述、结果、详情与时间戳，区分成功、条件不满足、规则停用、冲突跳过和动作失败五类结果，按时间倒序展示，最多保留 200 条（FR-050—FR-053）。',
    '· 场景管理：提供“学习模式”（26℃/55%/300 lux/夜间关闭）与“夜间休息模式”（29℃/75%/10 lux/夜间开启），切换后更新环境并持久化当前场景标识，由用户再次点击运行自动化触发动作（FR-060—FR-064）。',
    '· 本地持久化：环境、设备、规则、日志、当前场景和最近执行摘要均写入 Preferences；启动时先恢复数据再加载首页；数据缺失或解析失败时回退默认数据；写入失败时置位提示标志，当前运行态仍可使用（FR-070—FR-074）。',
    '尚未实现的内容包括真实智能家居硬件接入、账号与云端同步、自然语言生成规则等，这些均属于需求说明书 2.2 节明确不纳入本期的范围。图 1.1 为主要功能界面的实际运行截图。',
]

P_ARCH_BASE = [
    '应用采用“页面层—业务服务与规则引擎层—公共状态与持久化层”的三层结构，层与层之间通过明确的接口协作，页面不直接操作存储，规则引擎不直接拼接界面数据。',
    '页面层由 Index、DevicePage、EnvironmentPage、RuleListPage、RuleEditPage 和 LogPage 六个 ArkUI 页面组成，负责输入采集、状态展示和交互反馈；业务层由 DeviceService、EnvironmentService、RuleService、RuleEngine、ConditionEvaluator、ConflictResolver 和 LogService 组成，承载校验、规则判断、排序、冲突处理与日志生成；公共层由 AppStore、StatePersister、PreferencesPersister、StorageService、StateGuard 和统一数据模型组成，负责唯一内存状态与本地持久化。',
    '以“点击运行自动化”为例：Index 调用 RuleEngine.runRules()，引擎先复制一份环境快照，再从 AppStore 读取规则与设备；ConditionEvaluator 完成逐条比较和 AND/OR 组合；匹配规则按优先级与 ruleId 排序后，ConflictResolver 按“设备 + 动作类型”占用动作，DeviceService.applyAction() 更新设备；LogService 将结果写入 AppStore 的日志数组，页面在回调后重新读取 AppStore 并刷新 @State，首页的设备卡片、执行摘要和日志入口随之更新；随后 AppStore.persist() 把最新状态交给 PreferencesPersister 异步落盘。',
]

P_DATA_TYPES = '接口传递的数据始终保持为 Models.ets 中定义的 EnvironmentData、DeviceState、AutomationRule、RuleCondition、DeviceAction 和 ExecutionLog，不额外引入页面专用的临时结构，因此规则页、引擎和持久化层看到的是同一份字段语义。'

REFS = [
    '参考资料（访问日期：2026-12-26）',
    '[1] 华为开发者联盟. HarmonyOS 开发者文档：ArkTS 状态管理概述（HarmonyOS 5.0.5 / API 17）. https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-state-management-overview',
    '[2] 华为开发者联盟. HarmonyOS 开发者文档：@Builder 装饰器与按值/按引用传递（HarmonyOS 5.0.5 / API 17）. https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/arkts-builder',
    '[3] OpenHarmony. OpenHarmony 文档仓库：ArkUI 状态管理、组件与 ArkData 参考. https://gitee.com/openharmony/docs',
    '[4] 华为开发者联盟. HarmonyOS 版本说明（Release Notes）. https://developer.huawei.com/consumer/cn/doc/harmonyos-releases/release-notes-overview',
]

# ---------------------------------------------------------------------------
# 三份报告的数据
# ---------------------------------------------------------------------------
MEMBERS = {}

MEMBERS['A'] = {
    'file': '01-宋旭-规则引擎-个人报告.docx',
    'name': '宋旭',
    'sid': '【请填写学号】',
    'member_line': '宋旭（01，SX0612）、刘永康（02，XGMCG）、陈宇航（03，yusheng4477）',
    'features_img': 'docs/fig-features-a.png',
    'features_caption': '图1.1  主要功能界面（夜间场景、运行结果、执行日志、重启恢复）',
    'flow_img': 'docs/flow-trim.png',
    'run_img': 'docs/fig-run.png',
    'arch_focus': '本人负责业务层的规则引擎与联动执行部分：RuleEngine、ConditionEvaluator、ConflictResolver；图 2.1 中“业务服务与规则引擎”一栏里的 RuleEngine 及其右侧的 ConditionEvaluator / ConflictResolver 是本人的核心工作，同时负责与首页运行入口、DeviceService 和 LogService 的集成。',
    'module_text': [
        '三个部分通过统一数据模型和约定接口衔接。以“夜间休息模式下运行自动化”为例：首页调用 RuleEngine.runRules()，引擎从 AppStore 读取规则、环境与设备；ConditionEvaluator 判断 R03 的 AND 条件，ConflictResolver 判定 R05 的风扇关闭与 R01 冲突后跳过，DeviceService.applyAction() 修改设备，LogService 把结果写入日志；随后 AppStore.persist() 保存。规则引擎只依赖接口与统一模型，不关心页面如何渲染或存储如何实现。',
        P_DATA_TYPES + '模块之间通过返回值而不是抛异常传递失败：runRules() 返回 EngineResult，applyAction() 返回 ActionResult，页面据此给出摘要、Toast 或日志提示；这样一轮执行中某个动作失败也不会中断其余规则。',
    ],
    'duty': [
        '本人在本项目中负责第一部分“规则引擎与联动执行”，对应源码 features/engine/RuleEngine.ets、ConditionEvaluator.ets 和 ConflictResolver.ets，以及单元测试 Engine.test.ets（A01–A03）。具体工作包括：设计每轮环境快照、启用规则筛选、单条件/AND/OR 判断、优先级与 ruleId 稳定排序、同设备同类动作冲突判定、动作分发与失败捕获，以及“匹配/成功/冲突/失败”四项摘要的生成。',
        '关键设计决定有两点。第一，执行顺序采用“先快照、再匹配、后执行”，并把排序做成确定性：priority 降序后以 ruleId 字典序做次级键，避免依赖数组原始顺序（RuleEngine.ets）。第二，冲突以“deviceId + actionType”为单位占用，而不是只比较设备或 action.value，这样空调的“开机”和“切模式”可以同时生效，而风扇的“开”和“关”会正确互斥（ConflictResolver.ets）。',
        '在衔接方面，RuleEngine 不直接访问页面或存储：规则从入参读取，设备动作统一交给 DeviceService.applyAction()，日志通过返回值交给 Index/LogService 处理。这样 9 条单元测试可以直接调用 runRules() 验证，不需要启动界面；实际运行时夜间模式的结果为“匹配 4 条规则 · 成功 4 · 冲突跳过 1 · 失败 0”。',
    ],
    'func': [
        '以“运行自动化”这一核心业务为例。用户在首页点击按钮后，Index.runAutomation() 读取 AppStore 中的规则、环境和设备，调用 RuleEngine.runRules()。引擎首先复制 EnvironmentData，形成本轮唯一的环境快照；随后按优先级降序、ruleId 升序对规则排序，逐条判断：停用规则记录“规则停用”，条件不满足记录“条件不满足”，满足的加入匹配列表。',
        '第二阶段执行动作：对每条匹配规则的每个动作，ConflictResolver 先检查同一设备、同一动作类型是否已被更高优先级规则占用；已占用则记录“冲突跳过”并写明占用规则；未占用则调用 DeviceService.applyAction()，校验设备是否存在、参数类型与范围是否合法，成功则占用动作并记录“执行成功”，失败则记录“动作失败”。',
        '最后，LogService 将本轮日志插入日志数组头部并裁剪到 200 条，首页根据返回值生成“匹配 4 条规则 · 成功 4 · 冲突跳过 1 · 失败 0”的摘要。重要的状态变化包括：设备开关/数值被动作改写、日志数组增长、最近执行摘要更新、上述状态被持久化。边界情况包括：环境值越界在 EnvironmentService.update() 被拒绝；动作引用不存在的设备时 applyAction() 返回失败；夜间模式下 R01 与 R05 对风扇的开关动作冲突时只执行高优先级动作。图 3.1 展示了完整流程。',
    ],
    'data_rows': [
        ['EnvironmentData', 'temperature/humidity/illumination: number；nightMode: boolean', '规则引擎的环境输入；runRules 开始时复制为快照，四项均有取值范围', 'AppStore 内存态；随 AppState JSON 持久化'],
        ['AutomationRule（含 RuleCondition、DeviceAction）', 'id/name/enabled/priority/logic；conditions: RuleCondition[]；actions: DeviceAction[]', '引擎的规则输入：条件、逻辑关系、优先级和动作', 'RuleService 维护；Preferences 中保存完整数组'],
        ['ExecutionLog（与 EngineResult）', 'ruleId、ruleName、triggerReason、actionDescription、result、detail、timestamp；summary 含 matched/success/conflict/failed', '一轮执行中每条规则/动作的可追踪记录与四项摘要', 'RuleEngine 生成并由 LogService 追加；随 AppState 持久化'],
    ],
    'iface_rows': [
        ['ConditionEvaluator.\nevaluate(condition, env)', 'RuleCondition、\nEnvironmentData', 'boolean', '字段或值类型不匹配、非有限数值时返回 false，不抛异常'],
        ['ConditionEvaluator.\nevaluateAll(conditions, logic, env)', 'RuleCondition[]、AND/OR、\nEnvironmentData', 'boolean', '条件为空返回 false；AND 全部成立，OR 任一成立'],
        ['RuleEngine.\nrunRules(rules, env, devices)', 'AutomationRule[]、环境快照、\nDeviceState[]', 'EngineResult（logs + summary）', '设备缺失/参数非法转为 failed 日志；不修改环境快照；同优先级按 ruleId 稳定排序'],
    ],
    'iface_text': [
        'evaluate() 与 evaluateAll() 在 RuleEngine 逐条判断规则时调用：evaluate() 接收单条 RuleCondition 和本轮 EnvironmentData，按字段取出温度、湿度、光照或夜间模式并执行 >、>=、<、<=、== 比较；evaluateAll() 依据 rule.logic 做 AND 全部成立或 OR 任一成立的组合。输入为空、字段未知或值类型不匹配时返回 false，不抛异常，保证一条坏规则不会影响整轮执行。',
        'runRules() 在用户点击首页“运行自动化”时被调用，接收规则数组、当前环境和设备列表，返回本轮日志与四项摘要；页面用摘要更新“最近执行”文案，并用日志数量更新入口角标。条件判断全部基于快照，因此后续动作修改设备状态不会反过来影响本轮结果；测试 A01/A02/A03 直接覆盖了这组接口的正常、边界与异常路径。',
    ],
    'code_title': '下面这段代码位于 features/engine/RuleEngine.ets 的 runRules() 方法，解决的是“同一轮执行中如何得到稳定、可解释的联动结果”这一问题。',
    'code_lines': [
        '// entry/src/main/ets/features/engine/RuleEngine.ets（节选）',
        'const ordered: AutomationRule[] = rules.slice();',
        'ordered.sort((a: AutomationRule, b: AutomationRule) => {',
        '  if (b.priority !== a.priority) {',
        '    return b.priority - a.priority;',
        '  }',
        '  return a.id < b.id ? -1 : a.id > b.id ? 1 : 0;',
        '});',
        '',
        'const isMatched: boolean = ConditionEvaluator.evaluateAll(',
        '  rule.conditions, rule.logic, snapshot);',
        '',
        'if (resolver.isConflicted(action)) {',
        '  summary.conflict++;',
        '  logs.push({ id: `L${baseTime}-${seq++}`, ruleId: rule.id,',
        '    ruleName: rule.name, triggerReason: reason,',
        '    actionDescription: description, result: \'conflictSkipped\',',
        '    detail: `${resolver.conflictWith(action)}，本动作已跳过`,',
        '    timestamp: baseTime + seq });',
        '  continue;',
        '}',
        'const result: ActionResult = DeviceService.applyAction(action);',
        'if (result.ok) {',
        '  resolver.claim(action, rule);',
        '  summary.success++;',
        '} else {',
        '  summary.failed++;',
        '}',
    ],
    'code_explain': [
        '排序部分先按 priority 降序，同优先级再用 ruleId 字典序升序，避免依赖数组遍历顺序；条件判断部分把本轮环境快照传给 ConditionEvaluator，保证设备动作不会反过来影响本轮判断；冲突部分在真正执行前检查动作是否已被占用，跳过的动作同样生成 conflictSkipped 日志并写明占用规则；执行部分把 DeviceService.applyAction() 的失败结果转成 failed 计数与日志，而不是让异常向外扩散。夜间模式下实际运行结果为“匹配 4 条规则 · 成功 4 · 冲突跳过 1 · 失败 0”，与单元测试和日志页一致。',
    ],
    'tech': [
        '规则引擎全部使用 ArkTS 类与静态方法实现：Models.ets 中用接口和联合类型约束 RuleCondition、DeviceAction、ExecutionLog 的字段，ConditionEvaluator 用 switch 显式覆盖五种比较符和四个环境字段，避免字符串魔法值；RuleEngine 用 slice() 复制规则数组与对象字面量创建环境快照，保证排序和判断不修改调用方数据。返回类型 EngineResult 把 logs 与 summary 一次性交给页面，减少页面与引擎之间的耦合。',
        '与 ArkUI 的配合集中在首页 Index：点击“运行自动化”后调用 runRules()，用返回的摘要更新 @State 文案并重新读取 AppStore 刷新设备卡片；引擎本身不引用任何 ArkUI 组件，因此可以独立测试。测试使用 @ohos/hypium，在 beforeEach 中重置 AppStore，再直接调用 ConditionEvaluator 与 RuleEngine 验证匹配、边界、冲突和失败日志，不依赖模拟器或界面。',
    ],
    'test_design': [
        '测试目标围绕规则引擎：条件比较的运算符与边界、AND/OR 组合、优先级与 ruleId 排序、冲突跳过、设备缺失时的失败捕获。测试直接调用 ConditionEvaluator.evaluate / evaluateAll 与 RuleEngine.runRules，不启动 UI 和真实硬件；AppStore 在 beforeEach 中重置为默认数据，构造的规则由 TestHelpers.buildRule 生成。',
        '正常输入选 A01：30℃/75% 的 AND 规则（温度≥28 且湿度≥70），动作是空调开机并切换制冷，期望 matched=1、success=2、ac.isOn=true、ac.mode=cool；边界输入选 A02：温度恰好 28℃ 时“>=28”成立，27.9℃ 不成立，用于固定比较符的临界行为；异常输入选 A03：动作引用不存在的 deviceId“ghost-99”，期望 failed=1、success=0、logs[0].result=failed，且不抛出异常。',
    ],
    'test_rows': [
        ['正常', '温度 30℃、湿度 75%，AND 规则：温度≥28 且 湿度≥70，动作为空调开机+制冷', '规则匹配，成功执行 2 个动作，空调 isOn=true、mode=cool', 'A01 Success；EngineTest；模拟器日志显示“匹配 4 条规则 · 成功 4 · 冲突跳过 1”'],
        ['边界', '温度恰好 28℃，条件为“>= 28”；另测 27.9℃', '28℃ 判定成立，27.9℃ 判定不成立', 'A02 Success'],
        ['异常', '规则动作引用不存在的 deviceId“ghost-99”', '捕获失败并记录 failed，不崩溃，失败数 +1', 'A03 Success；日志 detail 为“设备 ghost-99 不存在”'],
    ],
    'test_result': [
        '在工程根目录执行 hvigorw test --mode module -p product=default -p buildMode=debug 后，EngineTest 的 A01、A02、A03 全部 Success；完整输出为 Tests run: 10, Failure: 0, Error: 0, Pass: 10, Ignore: 0（完整记录见 docs/test-result.txt，本部分记录见 parts/01-member-a-rule-engine/evidence/test-result.txt）。',
        'A01 通过 summary.matched/success 与空调状态断言确认 AND 规则和两个动作；A02 通过 28℃ 与 27.9℃ 的对比固定边界；A03 断言 failed=1、success=0、logs[0].result=\'failed\'，验证异常不会中断整轮执行。模拟器端到端验证中夜间模式运行结果为“匹配 4 条规则 · 成功 4 · 冲突跳过 1 · 失败 0”，与单测结果一致。未出现未通过用例。',
    ],
    'problem': [
        '开发中遇到的一个真实问题是：A01 中空调规则同时配置了“开启”和“切换制冷”两个动作，但最初运行后只看到 summary.success=1，空调虽然开启，模式却没有切到制冷；检查日志发现第二个 setMode 动作被判定为“冲突跳过”。这与规则配置的预期不符——两个动作作用于同一台空调，但目标属性并不相同。',
        '定位过程：在 ConflictResolver.findClaim() 中对照日志发现，占用判定最初只比较 deviceId，因此同一规则对同一设备发出的 setPower 与 setMode 被当成互斥动作；而按需求，互斥应限定为“同一设备的同一类动作”。这也解释了风扇开/关冲突是正确的，但空调开机/切模式被错误拦截。',
        '修改方法：把占用键改为 deviceId + actionType，claim() 与 findClaim() 同时匹配两个字段；重新运行 A01，summary.success 变为 2，ac.isOn=true 且 ac.mode=\'cool\'。夜间模式下 R03 的两个动作都成功，R05 与 R01 的风扇 setPower 仍然正确冲突跳过。该修复由 A01 用例固定，后续回归全部通过。',
    ],
    'run': [
        '一次完整的演示流程如下。启动应用后，首页显示默认环境 26℃/55%/300 lux、学习模式、四类设备均关闭，最近执行提示为“尚未运行自动化”。',
        '在“场景切换”卡片点击“夜间休息模式”，环境变为 29℃/75%/10 lux、夜间模式开启；随后点击“运行自动化”，R03（优先级 90）匹配并开启空调、切换制冷，R01（80）开启风扇，R02（70）开启智能灯，R05（50）尝试关闭风扇时与 R01 冲突被跳过，R04 因光照不足 100 lux 未匹配。首页摘要显示“匹配 4 条规则 · 成功 4 · 冲突跳过 1 · 失败 0”，设备卡片上的开关与状态同步变为开启。',
        '打开“执行日志”，可以按全部、成功、冲突、失败、未匹配、停用筛选查看六条记录；每条记录包含时间、规则名称、触发原因、动作、结果和详情，例如“温度29℃≥28℃，湿度75%≥70% 全部成立”“已被更高优先级规则「高温自动通风」占用，本动作已跳过”。图 6.1 展示了切换场景后运行、设备状态更新与日志查看的连续过程，对应的实际操作录屏见 video/part-a-rule-engine.mp4。',
    ],
    'restore': [
        '以“当前场景 + 环境数据 + 设备状态 + 执行日志”这一组数据为例。用户切换场景时，EnvironmentService.applyScene() 写入新的 EnvironmentData 和 currentSceneId，并调用 AppStore.persist()；运行自动化后，DeviceService 修改设备、LogService 追加日志，同样触发持久化。PreferencesPersister 调用 StorageService.saveAppState()，用一个 JSON 字符串保存整份 AppState，并单独保存最近执行摘要。',
        '结束应用进程后重新启动，EntryAbility 在 onWindowStageCreate 中先初始化 StorageService，读取并校验 AppState；校验通过则替换 AppStore 的默认状态，再读取最近执行摘要，随后才加载首页。因此重启后首页仍显示夜间休息模式、29℃/75%/10 lux、空调/风扇/灯保持开启、日志数量为 6、最近摘要保持不变。',
        '异常路径也做了处理：如果 Preferences 中没有数据，使用默认数据；如果 JSON 解析失败或关键字段缺失，StorageService 返回 undefined，StateGuard 拒绝该数据，应用仍以默认状态启动；如果写入失败，PreferencesPersister 将 lastSaveFailed 置为 true，首页顶部显示“本地存储写入失败，当前运行状态仍可正常使用”，但内存状态继续可用。规则引擎下一轮读取的正是这份恢复后的环境、规则与设备，图 6.2 为结束进程前后的界面对比。',
    ],
    'summary': [
        '作为团队成员宋旭，我负责规则引擎与联动执行。开发中遇到的核心疑问是：怎样保证同一轮自动化结果稳定、可解释？我查阅了华为开发者联盟 HarmonyOS 文档《ArkTS 状态管理概述》《@Builder 装饰器》以及 OpenHarmony 的 ArkUI 文档仓库，并结合 ECMAScript 的稳定排序语义做了对比。结论是：不能依赖对象遍历顺序，必须显式定义排序键并把环境数据做成快照；接口用返回值表达失败，避免异常中断整轮执行。这让我把“优先级降序 + ruleId 升序”“deviceId + actionType 占用”写进代码与测试。',
        '在新技术方面，我关注了 ArkUI 状态管理 V2（@ObservedV2/@Trace，API 12 起提供）。官方文档与 OpenHarmony 文档都指出 V2 提供属性级观测、适合复杂嵌套对象，但 V1/V2 不能在同一自定义组件混用，现有示例和组件生态仍以 V1 为主。因此本项目的页面继续采用 @State + AppStore 快照，规则引擎保持纯业务函数；这让我认识到新技术的适用版本只是门槛，兼容成本才是迁移的关键限制。',
        '下一步我计划把规则列表页迁移到状态管理 V2 并记录改造前后对比，用 100 条规则时的页面刷新次数、滚动流畅度和 9 条测试通过率三项指标验证；资料核查途径为华为开发者联盟 Release Notes 与开发者文档、OpenHarmony docs 仓库，成效以改造前后的运行截图和测试输出为准。',
    ],
}

MEMBERS['B'] = {
    'file': '02-刘永康-设备与环境-个人报告.docx',
    'name': '刘永康',
    'sid': '【请填写学号】',
    'member_line': '宋旭（01，SX0612）、刘永康（02，XGMCG）、陈宇航（03，yusheng4477）',
    'features_img': 'docs/fig-features-b.png',
    'features_caption': '图1.1  主要功能界面（设备管理、环境模拟、越界提示、设备开关）',
    'flow_img': 'docs/flow-b-trim.png',
    'run_img': 'docs/fig-run-b.png',
    'arch_focus': '本人负责业务层的 DeviceService、EnvironmentService 以及页面层的 DevicePage、EnvironmentPage（图 2.1 中对应的设备、环境相关部分）；它们既是用户手动操作的入口，也是规则引擎执行动作、读取环境快照的数据来源。',
    'module_text': [
        '三个部分通过统一数据模型和约定接口衔接。以“手动控制设备并切换场景”为例：DevicePage 打开风扇并调到 3 档时调用 DeviceService.setValue()，EnvironmentPage 点击“应用参数”时调用 EnvironmentService.update()，两者都写入 AppStore 并 persist()；首页读取同一份 AppStore 刷新设备卡片和环境数字；点击运行自动化后，RuleEngine 读取 EnvironmentData 快照与 DeviceState 列表，通过 DeviceService.applyAction() 修改设备。设备/环境服务不依赖页面组件，页面只负责输入采集和展示。',
        P_DATA_TYPES + '模块之间通过返回值而不是抛异常传递失败：DeviceService 返回 ActionResult（ok + message），EnvironmentService.update() 返回错误文案字符串，页面据此给出 Toast 提示，原状态保持不变。',
    ],
    'duty': [
        '本人在本项目中负责第二部分“设备管理与环境模拟”，对应源码 features/devices/DeviceService.ets、features/environment/EnvironmentService.ets、pages/DevicePage.ets、pages/EnvironmentPage.ets，以及单元测试 DeviceEnv.test.ets（B01–B03）。具体工作包括四类模拟设备的开关与参数控制、环境四项数据的实时调节与精确输入、范围校验、学习模式/夜间休息模式切换和页面反馈。',
        '关键设计决定：设备与环境校验全部集中在服务层，页面只收集输入并展示结果。DeviceService 按设备类型定义参数范围（亮度 0–100%、档位 1–3、空调 16–30℃、窗帘 0–100%），EnvironmentService.validate() 统一检查有限数值与温度 10–40℃、湿度 20–90%、光照 0–1000 lux。失败通过 ActionResult 或错误文案返回，不修改原状态。',
        '在衔接方面，DeviceService 同时服务于手动页面与规则引擎：applyAction() 是引擎执行动作的唯一入口，因此手动与自动修改的是同一份 DeviceState。EnvironmentService 除供环境页调用外，还负责场景切换 applyScene()，把预设写入 AppStore 并持久化，供首页展示和规则引擎下一轮读取。',
    ],
    'func': [
        '以“在设备页打开风扇并调到 3 档、在环境页尝试输入 45℃”为主线。用户点击设备页的风扇开关时，DevicePage 调用 DeviceService.togglePower(\'fan-01\')；服务先按 deviceId 查找设备，存在则把 isOn 取反并 persist()，页面重新读取快照并赋值 @State，卡片立即显示“运行中”。选择“3 档”时 setValue(\'fan-01\', 3) 先校验风扇档位范围 1–3，再写入 DeviceState.value 并持久化。',
        '环境页同时提供滑块和精确输入。用户拖动温度滑块或点击“应用参数”时，页面构造 nextEnvironment 并调用 EnvironmentService.update(next)；validate() 依次检查温度、湿度、光照是否为有限数值并处于规定范围，任何一项不通过就返回对应错误文案，update() 直接返回且不调用 setEnvironment，因此原环境保持不变。界面通过 promptAction.showToast 显示例如“温度需在 10–40℃ 之间”，输入框恢复为 26。',
        '场景切换走 EnvironmentService.applyScene(sceneId)：找到“学习模式”或“夜间休息模式”预设后，一次性写入四项环境数据和 currentSceneId 并 persist；首页在 onPageShow 中重新读取 AppStore，顶部场景标签、环境数字和设备卡片同步刷新。边界情况包括：温度 10℃/40℃、湿度 20%/90%、光照 0/1000 lux 恰好接受；非数字输入、设备不存在、空调模式非法均以失败结果返回，不写入状态。图 3.1 为设备与环境模块的业务流程。',
    ],
    'data_rows': [
        ['EnvironmentData', 'temperature: number；humidity: number；illumination: number；nightMode: boolean', '环境模拟页编辑的四项数据，既是首页展示内容也是规则引擎输入', 'AppStore 内存态；JSON 序列化写入 Preferences'],
        ['DeviceState', 'deviceId/deviceName/deviceType；isOn: boolean；value: number；mode?: string', '智能灯、风扇、空调、窗帘的开关状态与数值属性', 'DeviceService 修改；随 AppState 整体持久化'],
        ['ScenePreset（SCENES）', 'id、name；environment: EnvironmentData', '学习模式与夜间休息模式的预设值', 'Defaults.ets 常量；applyScene 写入 AppStore 与 currentSceneId'],
    ],
    'iface_rows': [
        ['DeviceService.\napplyAction(action)', 'DeviceAction', 'ActionResult（ok + message）', '设备不存在、动作类型或参数范围非法时返回 ok=false，不修改设备'],
        ['EnvironmentService.\nupdate(nextEnvironment)', 'EnvironmentData', 'string（空串表示成功）', '越界或非数字返回具体错误文案，不写入状态'],
        ['EnvironmentService.\napplyScene(sceneId)', 'sceneId: string', 'boolean', '场景 id 不存在返回 false，不修改环境与当前场景'],
    ],
    'iface_text': [
        'applyAction() 只在规则引擎执行动作时调用，接收单个 DeviceAction，先按 deviceId 查找设备，再按 setPower / setValue / setMode 分派到 setPower()、setValue()、setMode()；返回值 ActionResult 让“设备不存在”“参数类型错误”“数值越界”等情况可以被引擎转成失败日志，而不是中断整轮执行。togglePower()、setValue()、setMode() 也供设备页手动控制直接调用，所有成功路径都会 persist()。',
        'update() 被环境页的滑块、精确输入调用，先 validate() 检查有限数值和范围，再写入 AppStore 并持久化；非法输入直接返回文案，页面用 Toast 展示，原状态保持不变。applyScene() 被首页场景卡片和预设场景列表调用，写入预设四项环境值和 currentSceneId；输入不符合预期时分别返回空串/错误文案/false，保证页面可以明确区分成功与失败。',
    ],
    'code_title': '下面这段代码位于 features/environment/EnvironmentService.ets 的 validate() 与 update() 方法，解决的是“如何保证非法环境输入不污染状态，同时让页面得到可展示的错误原因”这一问题。',
    'code_lines': [
        '// entry/src/main/ets/features/environment/EnvironmentService.ets（节选）',
        'static validate(env: EnvironmentData): string {',
        '  if (!Number.isFinite(env.temperature)) {',
        '    return \'温度必须为数字\';',
        '  }',
        '  if (env.temperature < TEMP_MIN || env.temperature > TEMP_MAX) {',
        '    return `温度需在 ${TEMP_MIN}–${TEMP_MAX}℃ 之间`;',
        '  }',
        '  if (!Number.isFinite(env.humidity)) {',
        '    return \'湿度必须为数字\';',
        '  }',
        '  if (env.humidity < HUMIDITY_MIN || env.humidity > HUMIDITY_MAX) {',
        '    return `湿度需在 ${HUMIDITY_MIN}–${HUMIDITY_MAX}% 之间`;',
        '  }',
        '  if (!Number.isFinite(env.illumination)) {',
        '    return \'光照必须为数字\';',
        '  }',
        '  if (env.illumination < ILLUMINATION_MIN ||',
        '      env.illumination > ILLUMINATION_MAX) {',
        '    return `光照需在 ${ILLUMINATION_MIN}–${ILLUMINATION_MAX} lux 之间`;',
        '  }',
        '  return \'\';',
        '}',
        '',
        'static update(next: EnvironmentData): string {',
        '  const error: string = EnvironmentService.validate(next);',
        '  if (error.length > 0) {',
        '    return error;',
        '  }',
        '  const store: AppStore = AppStore.getInstance();',
        '  store.setEnvironment(next);',
        '  store.persist();',
        '  return \'\';',
        '}',
    ],
    'code_explain': [
        'validate() 用 Number.isFinite 拦截 NaN/Infinity，再分别按温度、湿度、光照的上下限返回用户可读的错误文案；空字符串表示全部通过。update() 先校验后写入：校验失败直接返回错误，不接触 AppStore，因此不会出现“页面已提示错误但内存已被改写”的情况；校验通过才 setEnvironment() 并 persist()，成功返回空串。环境页把返回值直接交给 Toast，同时在更新后重新读取环境快照，所以输入 45℃ 时提示“温度需在 10–40℃ 之间”且首页仍为 26℃。',
    ],
    'tech': [
        '界面使用 ArkUI 声明式组件搭建：Column/Row 负责整体布局，Scroll 保证小屏幕下的可滚动性，Toggle 控制设备开关与夜间模式，Slider 调整亮度、档位、温度与光照，TextInput 接收精确数值，Button 与 AlertDialog 承担操作，promptAction.showToast 提供即时反馈。选择内置组件而不是第三方 UI 库，是因为课程工程需要离线可运行、依赖最少，且内置组件在 API 17 上行为稳定。',
        '状态管理采用 @State 与页面级刷新：设备页、环境页在 aboutToAppear/onPageShow 中从 AppStore 读取快照，用户操作成功后重新赋值触发重绘；跨页面共享的设备与环境放在 AppStore 单例中，避免通过路由参数传递大对象。首页环境指标采用 build() 内联读取 @State 字段，设备卡片 @Builder 依赖包含 deviceId/isOn/value 的 ForEach 键，保证手动与自动修改都能刷新。',
        '数据持久化通过 AppStore.persist() 触发，设备/环境服务不直接调用 Preferences；服务层的纯校验函数（validateValue、EnvironmentService.validate）可被单元测试独立调用。测试使用 @ohos/hypium 在 beforeEach 重置 AppStore，验证环境更新、边界接受与越界拒绝，不需要启动界面或真实设备。',
    ],
    'test_design': [
        '测试目标围绕设备与环境模块：环境更新是否写入状态、上下限是否被正确接受、越界输入是否被拒绝且不污染原值。测试直接调用 EnvironmentService.update()，不启动 UI 和真实硬件；AppStore 在 beforeEach 中重置为默认数据，DeviceService 的校验函数也可直接调用，不需要真实传感器或 Preferences。',
        '正常输入选 B01：温度从默认 26 调整为 30，期望返回空串且 AppStore 中温度变为 30；边界输入选 B02：先传温度 10℃、湿度 20%、光照 0，再传 40℃/90%/1000 lux，期望两次都被接受并保存；异常输入选 B03：温度 45℃ 越界，期望返回非空错误文案且原温度仍为 26。',
    ],
    'test_rows': [
        ['正常', '环境温度由 26 调整为 30', '校验通过，AppStore 中温度变为 30', 'B01 Success；DeviceEnvTest'],
        ['边界', '温度 10℃、湿度 20%、光照 0；再测 40℃/90%/1000 lux', '两组边界值均被接受并正确保存', 'B02 Success'],
        ['异常', '输入温度 45℃（越界）', '拒绝写入并提示“温度需在 10–40℃ 之间”，原值保持 26', 'B03 Success；模拟器环境页截图显示 Toast 且数值仍为 26'],
    ],
    'test_result': [
        '在工程根目录执行 hvigorw test --mode module -p product=default -p buildMode=debug 后，DeviceEnvTest 的 B01、B02、B03 全部 Success；完整输出为 Tests run: 10, Failure: 0, Error: 0, Pass: 10, Ignore: 0（完整记录见 docs/test-result.txt，本部分记录见 parts/02-member-b-device-environment/evidence/test-result.txt）。',
        'B01 通过返回值为空串与 AppStore.temperature==30 验证更新生效；B02 覆盖温度、湿度、光照三组边界的最小/最大值，确认闭区间被接受；B03 通过错误文案非空与温度仍为 26 验证“拒绝后不污染状态”。模拟器端到端验证中，环境页输入 45 并点击“应用参数”弹出“温度需在 10–40℃ 之间”，滑块与首页数字保持 26℃，与单测一致。未出现未通过用例。',
    ],
    'problem': [
        '开发中遇到的一个真实问题是：切换到“夜间休息模式”后，首页顶部场景名称已经变为“夜间休息模式”，环境标签也显示“夜间模式”，但温度、湿度、光照三个数字仍然停留在 26℃/55%/300 lux。进入环境页却能看到 29℃/75%/10 lux，说明 AppStore 中的数据是正确的，问题只出在首页的界面刷新。',
        '定位过程：先在 Index.refresh() 中确认已从 AppStore 重新读取并给 @State 赋值；再对比环境页（同样读取 AppStore，但数值直接写在 build() 中）显示正常，从而把问题缩小到首页把数值传给 @Builder MetricItem(value, label, …) 的写法。查阅 ArkUI 文档后确认：@Builder 的参数默认按值传递，父组件重绘时不会因为参数变化而重新执行该 Builder 的内容，因此数字节点保留了首次构建时的值。',
        '解决方法是把三项环境指标改为在 build() 中内联渲染，直接读取 this.environment.temperature 等状态字段；同时保留设备卡片的 @Builder，因为其 ForEach 键包含 deviceId、isOn 和 value，状态变化会重建卡片。修改后重新编译安装，切场景、运行自动化和重启恢复三种路径下数字均能即时更新，并通过截图复核。',
    ],
    'run': [
        '启动应用后，首页显示默认环境 26℃/55%/300 lux、学习模式、四类设备均关闭。点击“设备管理”，依次打开智能灯、把风扇调到 3 档、打开空调；卡片状态变为“运行中”，风扇显示“档位 3”，空调显示“制冷 26℃”。返回首页后，设备状态卡片同步显示智能灯与风扇开启。',
        '点击“环境模拟”，拖动温度、湿度、光照滑块可实时看到数值变化；在精确输入框把温度改为 45 并点击“应用参数”，页面弹出 Toast“温度需在 10–40℃ 之间”，滑块、输入框与首页环境仍保持 26℃/55%/300 lux，说明非法输入没有写入内存。',
        '返回首页切换“夜间休息模式”，环境数字更新为 29℃/75%/10 lux、夜间模式开启；这些值由 EnvironmentService.applyScene() 写入 AppStore 并持久化，供规则引擎下一轮读取。图 6.1 展示了设备手动控制、越界拒绝和场景切换的实际效果，对应录屏见 video/part-b-device-environment.mp4。',
    ],
    'restore': [
        '以“环境数据 + 设备状态 + 当前场景”这一组数据为例。用户在设备页打开智能灯、把风扇调到 3 档、打开空调，在环境页切换到夜间休息模式；每次成功操作后，DeviceService/EnvironmentService 都会调用 AppStore.persist()，PreferencesPersister 通过 StorageService.saveAppState() 把整份 AppState（含 environment、devices、currentSceneId）序列化为 JSON 写入 Preferences。',
        '结束应用进程后重新启动，EntryAbility 先初始化 StorageService 并读取 AppState，校验通过则替换 AppStore 的默认状态，再加载首页。重启后首页仍显示夜间休息模式、29℃/75%/10 lux，设备卡片保持智能灯、风扇、空调开启及风扇 3 档，说明手动修改和场景切换都已被保存并恢复。',
        '异常路径：Preferences 无数据时使用默认环境 26/55/300 与四类关闭设备；JSON 解析失败或关键字段缺失时，StorageService 返回 undefined，StateGuard 拒绝该数据，应用仍以默认状态启动；写入失败时 PreferencesPersister 将 lastSaveFailed 置为 true，首页顶部显示“本地存储写入失败，当前运行状态仍可正常使用”，设备与环境的内存操作继续可用。图 6.2 为结束进程前后的界面对比。',
    ],
    'summary': [
        '作为团队成员刘永康，我负责设备管理与环境模拟。项目中让我印象最深的技术疑问是 ArkUI 的刷新边界：为什么环境页数据正常，首页切换场景后数字却不更新？我查阅了 Huawei 开发者文档中《ArkTS 状态管理概述》《@Builder 装饰器》以及 OpenHarmony 文档仓库的 @State/@Prop/@Builder 说明，两份资料相互印证：@Builder 默认按值传递，父组件重绘不会因参数变化重新执行 Builder，跨组件共享可变对象需要 @Observed/@ObjectLink 或页面级重新赋值。最终我把首页环境指标改为 build() 内联渲染，保留设备卡片 Builder，问题解决。',
        '新技术认识方面，我关注了 ArkUI 状态管理 V2 与声明式表单校验。V2 从 API 12 提供 @ObservedV2/@Trace，粒度更细，但与 V1 不能在同一自定义组件混用；本项目目标是 API 14+，虽然版本满足，但为了与现有组件和课程示例保持一致，仍采用 V1 + 服务层集中校验。我的判断是：输入校验必须放在业务服务而不是页面组件，这样手动操作与规则引擎才能共享同一套边界规则。',
        '下一步我计划为设备页补充“越界输入自动回填原值 + 失焦校验”的交互，并用 V2 的 @Trace 改造单个设备卡片做对比；通过华为开发者联盟文档和 OpenHarmony docs 核查 API 差异，以 6 种越界输入用例、页面刷新次数和测试通过率验证效果。',
    ],
}

MEMBERS['C'] = {
    'file': '03-陈宇航-规则管理与持久化日志-个人报告.docx',
    'name': '陈宇航',
    'sid': '【请填写学号】',
    'member_line': '宋旭（01，SX0612）、刘永康（02，XGMCG）、陈宇航（03，yusheng4477）',
    'features_img': 'docs/fig-features-c.png',
    'features_caption': '图1.1  主要功能界面（规则列表、规则编辑、规则保存、重启恢复）',
    'flow_img': 'docs/flow-c-trim.png',
    'run_img': 'docs/fig-run-c.png',
    'arch_focus': '本人负责模块划分中的第三部分：RuleService、LogService、公共状态与持久化层（AppStore、StatePersister、PreferencesPersister、StorageService、StateGuard）、EntryAbility 启动恢复以及规则列表/编辑/日志三个页面；图 2.1 中公共状态与持久化部分及规则、日志相关页面为本人工作。',
    'module_text': [
        '三个部分通过统一数据模型和约定接口衔接。以“新增一条夜间关灯规则并重启”为例：RuleEditPage 校验名称、优先级、条件和动作后调用 RuleService.saveRule()，规则写入 AppStore.state.rules 并 persist；运行自动化后 LogService 将本轮日志插入头部；PreferencesPersister 通过 StorageService.saveAppState() 把整份 AppState 序列化写入 Preferences；结束进程重启后 EntryAbility 先 loadAppState 并经 StateGuard 校验，再恢复首页。日志页面只读 AppStore.state.logs，不直接访问存储。',
        P_DATA_TYPES + '模块之间通过返回值而不是抛异常传递失败：saveRule() 返回错误文案，loadAppState() 在解析失败或结构非法时返回 undefined，saveAppState() 返回 boolean，调用方据此提示或回退默认数据。',
    ],
    'duty': [
        '本人在本项目中负责第三部分“规则管理、持久化与日志”，对应源码 features/rules/RuleService.ets、features/logs/LogService.ets、common/storage/、common/state/AppStore.ets、EntryAbility.ets、pages/RuleListPage.ets、RuleEditPage.ets、LogPage.ets，以及单元测试 StorageLog.test.ets（C01–C03）。具体工作包括规则校验与增删改查/启停、日志倒序追加与 200 条裁剪、Preferences 读写、启动恢复和异常回退。',
        '关键设计决定：页面和业务服务不直接调用 Preferences，所有本地读写封装在 StorageService，并通过 StatePersister 接口注入到 AppStore。这样领域层只依赖接口，单元测试可用 JSON 序列化模拟存储；真实运行时由 PreferencesPersister 把整份 AppState 写入 smart_dorm_store，写入失败只置 lastSaveFailed 提示，不影响当前运行态。',
        '在衔接方面，EntryAbility.bootstrap() 先初始化存储、加载并校验 AppState、读取最近执行摘要，再注入 PreferencesPersister 并 loadContent(\'pages/Index\')，保证首帧不会用默认数据覆盖已保存状态。规则编辑页通过 router params 复用同一页面处理新增和编辑；日志页只读 AppStore.state.logs，通过筛选按钮展示五类结果。',
    ],
    'func': [
        '以“新建一条规则并保存，然后运行自动化查看日志”为主线。RuleListPage 点击“+ 新建”进入 RuleEditPage，用户设置名称、优先级、AND/OR、条件列表和动作列表。点击“保存规则”后，页面组装 AutomationRule 并调用 RuleService.saveRule(rule)；validate() 先检查名称非空、优先级 1–100 整数、至少一条条件与一条动作、条件字段与值类型匹配、动作引用的设备存在且参数合法。',
        '校验不通过时 saveRule() 返回具体错误文案，页面用 Toast 展示且不修改规则数组；通过后按 id 判断是更新还是新增，写入 AppStore.state.rules 并调用 persist()。AppStore.persist() 把整份 state 交给注入的 PreferencesPersister，后者调用 StorageService.saveAppState()，以 JSON 字符串写入 Preferences 的 app_state 键并 flush。规则列表页读取 sortedRules()，按优先级降序、ruleId 升序展示；启停和删除也走 setEnabled()/deleteRule() 并持久化。',
        '运行自动化后，LogService.append(entries) 将本轮日志逐条插入数组头部（最新在前），超过 200 条时删除最旧记录并持久化；日志页按 result 筛选成功、条件不满足、规则停用、冲突跳过、动作失败五类。边界情况：同优先级规则按 ruleId 固定顺序；损坏 JSON 或缺字段的数据会被 StateGuard 拒绝并回退默认状态；写入失败时 lastSaveFailed 置 true，首页显示提示但状态仍可用。图 3.1 为规则、持久化与日志的业务流程。',
    ],
    'data_rows': [
        ['AppState', 'environment、devices、rules、logs、currentSceneId', '应用运行所需的完整状态快照', 'AppStore 单例持有；StorageService 整体 JSON 存取'],
        ['AutomationRule（含 RuleCondition、DeviceAction）', 'id/name/enabled/priority/logic；conditions: RuleCondition[]；actions: DeviceAction[]', '规则管理的核心数据，保存前逐项校验', 'RuleService 增删改查；随 AppState 持久化'],
        ['ExecutionLog（及 LastRunInfo）', 'ruleId、ruleName、triggerReason、actionDescription、result、detail、timestamp；summary 与 time', '执行日志条目；最近执行摘要另存为 LastRunInfo(summary, time)', 'LogService 倒序追加并裁剪 200 条；Preferences 的 app_state / last_run 键'],
    ],
    'iface_rows': [
        ['RuleService.\nsaveRule / deleteRule', 'AutomationRule / ruleId', 'string（空串成功）/ boolean', '名称、优先级、条件、动作、设备引用校验失败拒绝保存；删除不存在的 id 返回 false'],
        ['StorageService.\nloadAppState / saveAppState', '无 / AppState', 'Promise<AppState | undefined>\nPromise<boolean>', '未初始化、JSON 解析失败、字段缺失时返回 undefined/false，不抛异常'],
        ['LogService.\nappend(entries)', 'ExecutionLog[]', 'void', '逐条插入头部，超过 200 条裁剪最旧记录并持久化；空数组不改变日志'],
    ],
    'iface_text': [
        'saveRule() 与 deleteRule() 被规则编辑页和列表页调用，保存前执行完整校验，成功后更新 AppStore.state.rules 并 persist()；setEnabled() 用于列表开关。loadAppState()/saveAppState() 只在启动与持久化时使用，由 EntryAbility 和 PreferencesPersister 调用；解析异常、字段缺失或存储未初始化时返回 undefined/false，让启动流程可以安全回退默认数据。',
        'append() 在每轮自动化执行后由 Index 调用，接收 RuleEngine 生成的 ExecutionLog 数组，将其逐条插入日志数组头部并裁剪到 200 条，再触发持久化；日志页根据 result 过滤展示。所有接口都以返回值表达成功或失败，页面据此给出 Toast 或回退，不向调用方抛异常；C01–C03 分别覆盖了保存往返、同优先级稳定性和损坏数据回退。',
    ],
    'code_title': '下面这段代码位于 features/rules/RuleService.ets 的 saveRule() 与 features/logs/LogService.ets 的 append()，解决的是“规则保存前如何拦住非法配置、执行日志如何保持倒序并限制长度”这一问题。',
    'code_lines': [
        '// entry/src/main/ets/features/rules/RuleService.ets（节选）',
        'static saveRule(rule: AutomationRule): string {',
        '  const error: string = RuleService.validate(rule);',
        '  if (error.length > 0) {',
        '    return error;',
        '  }',
        '  const rules: AutomationRule[] = AppStore.getInstance().state.rules;',
        '  const index: number = rules.findIndex(',
        '    (item: AutomationRule) => item.id === rule.id);',
        '  if (index >= 0) {',
        '    rule.updatedAt = Date.now();',
        '    rules[index] = rule;',
        '  } else {',
        '    if (rules.some((item: AutomationRule) => item.id === rule.id)) {',
        '      return \'规则 ID 已存在\';',
        '    }',
        '    rules.push(rule);',
        '  }',
        '  AppStore.getInstance().persist();',
        '  return \'\';',
        '}',
        '',
        '// entry/src/main/ets/features/logs/LogService.ets（节选）',
        'static append(entries: ExecutionLog[]): void {',
        '  const logs: ExecutionLog[] = AppStore.getInstance().state.logs;',
        '  for (let i = 0; i < entries.length; i++) {',
        '    logs.unshift(entries[i]);',
        '  }',
        '  if (logs.length > MAX_LOG_COUNT) {',
        '    logs.splice(MAX_LOG_COUNT, logs.length - MAX_LOG_COUNT);',
        '  }',
        '  AppStore.getInstance().persist();',
        '}',
    ],
    'code_explain': [
        'saveRule() 先调用 validate() 做完整校验：名称为空、优先级不是 1–100 整数、条件或动作为空、字段与值类型不匹配、动作引用的设备不存在或参数越界时，直接返回对应错误文案，页面用 Toast 展示且不修改规则数组；校验通过后按 id 更新或新增，最后 persist() 触发持久化。append() 把本轮日志正向遍历并逐条 unshift 到数组头部，使后执行的动作排在更前面，符合“最新在前”的展示约定；超过 200 条时 splice 删除尾部最旧记录，最后同样 persist()。',
    ],
    'tech': [
        '页面使用 ArkUI 声明式组件：RuleListPage 用 Scroll + ForEach 展示规则卡片，Toggle 控制启停、Button 与 AlertDialog 处理删除确认；RuleEditPage 通过 route params 接收 ruleId，复用同一页面完成新增和编辑，条件/动作使用分段按钮选择字段、比较符、逻辑关系和动作类型；LogPage 用横向筛选按钮过滤五类结果。promptAction.showToast 用于保存、删除和校验失败提示，@State 保存页面快照并在 onPageShow 中刷新。',
        '数据持久化使用 @kit.ArkData 的 Preferences：它以键值对保存字符串，适合本项目“整份 AppState 序列化”的规模；写入通过 StatePersister 接口注入，真实实现 PreferencesPersister 调用 StorageService 的 put + flush，读取在 EntryAbility 启动阶段完成，并配合 StateGuard 做结构校验。选择这种分层而不是在页面直接调用 Preferences，是为了让规则、日志、页面和测试共享同一套接口，并能在测试中替换为 JSON 模拟。',
        '状态管理采用 AppStore 单例 + 页面级 @State 快照：规则页、日志页、首页都读取同一份状态，服务在修改后调用 persist()。路由使用 @kit.ArkUI 的 router 完成页面跳转。测试使用 @ohos/hypium，在 beforeEach 中重置 AppStore，通过 JSON.stringify/parse 模拟本地存储往返，并用 AppStoreStateGuard 校验恢复数据，不启动 Preferences 或界面即可验证业务规则。',
    ],
    'test_design': [
        '测试目标围绕规则管理、持久化与日志：规则保存后能否完整恢复、同优先级规则的执行顺序是否稳定、损坏的本地数据能否被识别并回退。测试直接调用 RuleService、RuleEngine、LogService 与 StateGuard，不启动 UI 和真实 Preferences；AppStore 在 beforeEach 中重置为默认数据。',
        '正常输入选 C01：新增优先级 66 的规则 T09（光照≤30 lux 开灯），保存后把整份 AppState 经 JSON.stringify/parse 模拟“写入—重新读取”，期望 StateGuard 判定有效且 T09 的优先级、条件、动作字段完整；边界输入选 C02：两条同优先级 50 的规则 TA、TB 同时匹配，期望按 ruleId 字典序执行，日志顺序 TA、TB；异常输入选 C03：解析 {"environment":{"temperature":"bad"}}，期望 StateGuard 判定无效，调用方可回退默认状态。',
    ],
    'test_rows': [
        ['正常', '新增规则 T09 后序列化整份 AppState 再解析（Mock 本地存储）', '规则字段完整恢复：优先级 66、1 条条件、1 条动作', 'C01 Success；StorageLogTest'],
        ['边界', '两条同优先级（50）规则 TA、TB 同时匹配', '按 ruleId 字典序执行，日志顺序为 TA、TB', 'C02 Success'],
        ['异常', '解析损坏数据 {"environment":{"temperature":"bad"}}', 'StateGuard 判定无效，启动流程回退默认状态', 'C03 Success；默认状态校验为 true'],
    ],
    'test_result': [
        '在工程根目录执行 hvigorw test --mode module -p product=default -p buildMode=debug 后，StorageLogTest 的 C01、C02、C03 全部 Success；完整输出为 Tests run: 10, Failure: 0, Error: 0, Pass: 10, Ignore: 0（完整记录见 docs/test-result.txt，本部分记录见 parts/03-member-c-rule-storage-log/evidence/test-result.txt）。',
        'C01 通过对比序列化前后的规则字段验证持久化字段完整性；C02 断言 success=2 且 logs[0].ruleId=TA、logs[1].ruleId=TB，固定同优先级稳定排序；C03 断言损坏数据无效、默认状态有效，验证启动回退逻辑。模拟器端到端验证中，结束进程重启后日志 6 条与最近摘要仍恢复显示，与测试一致。未出现未通过用例。',
    ],
    'problem': [
        '开发中遇到的一个真实问题是：夜间模式下运行自动化后，执行日志第一条并不是最后处理的 R05“冲突跳过”，而是更早处理的条件不满足记录；同一轮的多条记录顺序与“最新在前”的约定不一致。日志数组本身包含全部结果，问题只在顺序与展示。',
        '定位过程：对照 RuleEngine 生成的 entries 顺序（按规则处理顺序追加）与 LogService.append() 的实现，发现最初从后往前遍历 entries 并逐条 unshift，导致最早处理的记录最后被 unshift 到头部；又因为日志页直接按数组顺序展示，于是呈现为“旧在前”。查看 docs/test-result.txt 与截图后确认该问题只在同轮多条日志时出现。',
        '修改方法：把遍历方向改为正向 for 循环，逐条 unshift，使同一轮中后执行的记录排在最前；超过 200 条仍由 splice 裁剪最旧记录。重新运行自动化后，日志页首条为 R05 冲突跳过，其后依次为 R02、R01、R03、R04，重启后顺序保持一致，对应截图 screenshots/03-logs.jpeg 与 04-after-restart.jpeg，修复提交为 950a8fc。',
    ],
    'run': [
        '启动应用并进入“自动化规则”，规则列表按优先级从高到低显示 5 条规则（R03 90、R01 80、R02 70、R04 60、R05 50），每条卡片包含启用开关、条件摘要、动作摘要以及编辑/删除按钮。点击“+ 新建”进入规则编辑页，可配置名称、优先级、AND/OR、条件列表与动作列表；保存前由 RuleService.validate() 逐项校验。',
        '切换到夜间休息模式并运行自动化后，首页“执行日志（6）”进入日志页；日志按时间倒序显示六条记录，可按全部、成功、冲突、失败、未匹配、停用筛选，每条包含规则名称、触发原因、动作、结果与详情，首条为“冲突跳过 夜间静音关风扇”。',
        '结束应用进程后重新启动，首页仍显示夜间休息模式、29℃/75%/10 lux 与最近执行摘要，日志数量为 6，进入日志页可见先前记录和顺序保持不变。图 6.1 展示规则列表、规则编辑与重启恢复的实际效果，对应录屏见 video/part-c-rule-storage-log.mp4。',
    ],
    'restore': [
        '以“当前场景 + 环境数据 + 设备状态 + 规则 + 执行日志”这一组数据为例。用户切换场景时，EnvironmentService.applyScene() 写入新的 EnvironmentData 和 currentSceneId，并调用 AppStore.persist()；运行自动化后，DeviceService 修改设备、LogService 追加日志，同样触发持久化。PreferencesPersister 调用 StorageService.saveAppState()，用一个 JSON 字符串保存整份 AppState，并单独保存最近执行摘要。',
        '结束应用进程后重新启动，EntryAbility 在 onWindowStageCreate 中先初始化 StorageService，读取并校验 AppState；校验通过则替换 AppStore 的默认状态，再读取最近执行摘要，随后才加载首页。因此重启后首页仍显示夜间休息模式、29℃/75%/10 lux、空调/风扇/灯保持开启、日志数量为 6、最近摘要保持不变。',
        '异常路径也做了处理：如果 Preferences 中没有数据，使用默认数据；如果 JSON 解析失败或关键字段缺失，StorageService 返回 undefined，StateGuard 拒绝该数据，应用仍以默认状态启动；如果写入失败，PreferencesPersister 将 lastSaveFailed 置为 true，首页顶部显示“本地存储写入失败，当前运行状态仍可正常使用”，但内存状态继续可用。图 6.2 为结束进程前后的界面对比。',
    ],
    'summary': [
        '作为团队成员陈宇航，我负责规则管理、持久化与日志。开发中遇到的技术疑问是：怎样在不依赖真实设备存储的情况下验证“保存—重启恢复”链路？我查阅了华为开发者联盟 HarmonyOS 文档中的《ArkTS 状态管理概述》、ArkData Preferences 相关章节与 OpenHarmony docs 仓库，并结合本项目实际比较了两种做法：直接在页面调用 Preferences 会导致测试必须启动 Ability，而把读写封装在 StorageService、通过 StatePersister 接口注入后，单元测试可以用 JSON 序列化模拟存储，真实运行再注入 PreferencesPersister。最终 C01/C03 两条用例固定了往返与损坏回退行为。',
        '在新技术方面，我关注了 ArkData Preferences 与启动阶段异步恢复。Preferences 以键值对保存字符串，适合本项目整份 AppState 的规模，写入需 put + flush；局限是数据量大时整份序列化开销高、缺少结构化查询，规则和日志继续增长时应评估 RDB。另一个限制是 EntryAbility 中恢复必须早于 loadContent，否则首帧会以默认状态覆盖已保存数据——本项目通过 bootstrap() 把 init/load/校验放在加载首页之前解决。',
        '下一步我计划把持久化从“整份 JSON”迁移为“AppState 元数据 + 规则表”的 RDB 版本，并保留 Preferences 作为轻量配置；用华为开发者联盟 Release Notes、ArkData 文档和 OpenHarmony docs 核查 API，设计 100 条规则/200 条日志下的保存耗时、冷启动恢复耗时与 C01–C03 测试通过率三项指标评估是否值得迁移。',
    ],
}

# ---------------------------------------------------------------------------
# Word 辅助函数
# ---------------------------------------------------------------------------
def set_run_font(run, name='宋体', size=10.5, bold=False, color=None, mono=False):
    rpr = run._element.get_or_add_rPr()
    rfonts = rpr.find(qn('w:rFonts'))
    if rfonts is None:
        rfonts = OxmlElement('w:rFonts')
        rpr.insert(0, rfonts)
    if mono:
        rfonts.set(qn('w:ascii'), 'Consolas')
        rfonts.set(qn('w:hAnsi'), 'Consolas')
        rfonts.set(qn('w:eastAsia'), 'Consolas')
    else:
        rfonts.set(qn('w:ascii'), name)
        rfonts.set(qn('w:hAnsi'), name)
        rfonts.set(qn('w:eastAsia'), name)
    run.font.size = Pt(size)
    run.font.bold = bold
    if color is not None:
        run.font.color.rgb = RGBColor.from_string(color)


def new_paragraph_after(para):
    p = OxmlElement('w:p')
    para._p.addnext(p)
    return Paragraph(p, para._parent)


def style_body(para):
    para.style = '学生正文规范'
    pf = para.paragraph_format
    pf.space_before = Pt(0)
    pf.space_after = Pt(4)
    pf.line_spacing = 1.5
    pf.first_line_indent = Pt(24)
    para.alignment = WD_ALIGN_PARAGRAPH.JUSTIFY


def style_code(para):
    para.style = '学生正文规范'
    pf = para.paragraph_format
    pf.space_before = Pt(0)
    pf.space_after = Pt(0)
    pf.line_spacing = 1.15
    pf.first_line_indent = Pt(0)
    pf.left_indent = Pt(12)
    ppr = para._p.get_or_add_pPr()
    shd = OxmlElement('w:shd')
    shd.set(qn('w:val'), 'clear')
    shd.set(qn('w:color'), 'auto')
    shd.set(qn('w:fill'), 'F3F5FA')
    ppr.append(shd)


def clear_para(para):
    p = para._p
    for child in list(p):
        if child.tag != qn('w:pPr'):
            p.remove(child)


def fill_prompt_simple(prompt_para, blocks):
    """blocks: list of ('p', text) 或 ('code', [lines])，按顺序插入/替换提示段落。"""
    clear_para(prompt_para)
    cur = prompt_para
    first_block = True
    for kind, content in blocks:
        if kind == 'p':
            para = cur if first_block else new_paragraph_after(cur)
            first_block = False
            style_body(para)
            r = para.add_run(content)
            set_run_font(r, '宋体', 10.5, False, '000000')
            cur = para
        else:
            for line in content:
                para = cur if first_block else new_paragraph_after(cur)
                first_block = False
                style_code(para)
                r = para.add_run(line if line else ' ')
                set_run_font(r, 'Consolas', 8.5, False, '1F2937', mono=True)
                cur = para
    return cur


def set_cell_text(cell, text, size=21):
    lines = str(text).split('\n')
    tc = cell._tc
    paras = tc.findall(qn('w:p'))
    template_p = paras[0]
    # 删除多余段落
    for p in paras[1:]:
        tc.remove(p)
    # 取模板 run 的 rPr
    runs = template_p.findall(qn('w:r'))
    template_rpr = None
    if runs and runs[0].find(qn('w:rPr')) is not None:
        template_rpr = copy.deepcopy(runs[0].find(qn('w:rPr')))
    for i, line in enumerate(lines):
        if i == 0:
            p = template_p
            for child in list(p):
                if child.tag != qn('w:pPr'):
                    p.remove(child)
        else:
            p = copy.deepcopy(template_p)
            for child in list(p):
                if child.tag not in (qn('w:pPr'),):
                    p.remove(child)
            tc.append(p)
        if template_rpr is not None:
            rpr = copy.deepcopy(template_rpr)
            for sz in rpr.findall(qn('w:sz')):
                sz.set(qn('w:val'), str(size))
            for sz in rpr.findall(qn('w:szCs')):
                sz.set(qn('w:val'), str(size))
            for b in rpr.findall(qn('w:b')):
                rpr.remove(b)
        else:
            rpr = OxmlElement('w:rPr')
        r = OxmlElement('w:r')
        r.append(rpr)
        t = OxmlElement('w:t')
        t.set(qn('xml:space'), 'preserve')
        t.text = line
        r.append(t)
        p.append(r)


def set_table_widths(table, widths):
    table.autofit = False
    table.alignment = WD_TABLE_ALIGNMENT.CENTER
    for i, w in enumerate(widths):
        table.columns[i].width = Inches(w)
    for row in table.rows:
        for i, cell in enumerate(row.cells):
            cell.width = Inches(widths[i])
    grid = table._tbl.tblGrid
    for i, gc in enumerate(grid.gridCol_lst):
        gc.set(qn('w:w'), str(int(widths[i] * 1440)))


def format_table(table, keep_together=True):
    for ri, row in enumerate(table.rows):
        trPr = row._tr.get_or_add_trPr()
        if trPr.find(qn('w:cantSplit')) is None:
            trPr.append(OxmlElement('w:cantSplit'))
        if ri == 0 and trPr.find(qn('w:tblHeader')) is None:
            trPr.append(OxmlElement('w:tblHeader'))
        if keep_together and ri < len(table.rows) - 1:
            for cell in row.cells:
                for p in cell.paragraphs:
                    p.paragraph_format.keep_with_next = True


def add_table_row(table):
    new_tr = copy.deepcopy(table.rows[-1]._tr)
    table._tbl.append(new_tr)


def insert_image_before(caption_para, image_path, width_in, keep_next=True):
    img_p = caption_para.insert_paragraph_before()
    img_p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    img_p.paragraph_format.first_line_indent = Pt(0)
    img_p.paragraph_format.space_before = Pt(6)
    img_p.paragraph_format.space_after = Pt(2)
    img_p.paragraph_format.keep_with_next = keep_next
    run = img_p.add_run()
    run.add_picture(image_path, width=Inches(width_in))
    return img_p


def add_caption_before(anchor_para, text):
    cap = anchor_para.insert_paragraph_before()
    cap.style = '图表标题五号'
    cap.alignment = WD_ALIGN_PARAGRAPH.CENTER
    cap.paragraph_format.keep_with_next = False
    r = cap.add_run(text)
    set_run_font(r, '宋体', 9, False, '000000')
    return cap


def fill_cover(doc, cfg):
    for p in doc.paragraphs[:20]:
        t = p.text.strip()
        if t.startswith('学生姓名：'):
            runs = p.runs
            if runs:
                runs[-1].text = '        ' + cfg['name'] + '        '
        elif t.startswith('学    号：'):
            runs = p.runs
            if runs:
                runs[-1].text = '        ' + cfg['sid'] + '        '


def find_caption(doc, prefix):
    for p in doc.paragraphs:
        if p.text.strip().startswith(prefix):
            return p
    raise RuntimeError('caption not found: ' + prefix)


def find_heading(doc, text, style='Heading 1'):
    for p in doc.paragraphs:
        if p.style.name == style and p.text.strip() == text:
            return p
    raise RuntimeError('heading not found: ' + text)


def build_report(key, cfg, meta):
    doc = Document(TEMPLATE)
    fill_cover(doc, cfg)

    # ---- 表1.1 基本信息 ----
    t4 = doc.tables[4]
    gh = meta['github'][key]
    info = [
        '智宿联动：智能宿舍自动化规则编排 App',
        '联动实验室',
        f"{cfg['name']}（{cfg['sid']}）",
        gh,
        REPO_URL,
        cfg['member_line'],
        'DevEco Studio 5.0.13.240；HarmonyOS SDK 5.0.5（API 17）；Huawei Phone 模拟器（1260×2720）',
    ]
    for i, val in enumerate(info):
        set_cell_text(t4.rows[i + 1].cells[1], val, 19)
    set_table_widths(t4, [1.25, 4.52])
    format_table(t4, keep_together=False)

    # ---- 表2.1 模块划分 ----
    t5 = doc.tables[5]
    mods = [
        ['规则引擎与联动执行\nRuleEngine / ConditionEvaluator / ConflictResolver',
         '环境快照、启用筛选、条件判断、优先级排序、冲突判定、动作分发与执行摘要',
         '规则列表 + 环境快照 + 设备列表 → EngineResult（日志与更新后的设备）',
         '宋旭（01）\nSX0612'],
        ['设备管理与环境模拟\nDeviceService / EnvironmentService / DevicePage / EnvironmentPage',
         '四类设备状态与手动控制、环境范围校验、场景切换与界面反馈',
         '用户操作 → 校验后的设备状态与环境数据',
         '刘永康（02）\n' + meta['github']['B']],
        ['规则管理、持久化与日志\nRuleService / StorageService / LogService / 规则与日志页面',
         '规则增删改查与启停、Preferences 存取、日志管理与执行结果展示',
         '规则配置 / 应用状态 → 本地数据、日志记录与页面刷新',
         '陈宇航（03）\nyusheng4477'],
    ]
    for i, row in enumerate(mods):
        for j, val in enumerate(row):
            set_cell_text(t5.rows[i + 1].cells[j], val, 18)
    set_table_widths(t5, [1.78, 1.60, 1.44, 0.95])
    format_table(t5)
    find_caption(doc, '表2.1').paragraph_format.keep_with_next = True

    # ---- 表3.1 数据模型（补一行） ----
    t6 = doc.tables[6]
    while len(t6.rows) < 1 + len(cfg['data_rows']):
        add_table_row(t6)
    for i, row in enumerate(cfg['data_rows']):
        for j, val in enumerate(row):
            set_cell_text(t6.rows[i + 1].cells[j], val, 18)
    set_table_widths(t6, [1.35, 1.93, 1.24, 1.25])
    format_table(t6)
    find_caption(doc, '表3.1').paragraph_format.keep_with_next = True

    # ---- 表3.2 接口（补一行） ----
    t7 = doc.tables[7]
    while len(t7.rows) < 1 + len(cfg['iface_rows']):
        add_table_row(t7)
    for i, row in enumerate(cfg['iface_rows']):
        for j, val in enumerate(row):
            set_cell_text(t7.rows[i + 1].cells[j], val, 18)
    set_table_widths(t7, [1.70, 1.40, 1.22, 1.45])
    format_table(t7)
    find_caption(doc, '表3.2').paragraph_format.keep_with_next = True

    # ---- 表4.1 提交记录 ----
    t8 = doc.tables[8]
    for i, row in enumerate(meta['commits'][key]):
        for j, val in enumerate(row):
            set_cell_text(t8.rows[i + 1].cells[j], val, 18)
    set_table_widths(t8, [0.82, 2.45, 2.50])
    format_table(t8)
    find_caption(doc, '表4.1').paragraph_format.keep_with_next = True

    # ---- 表5.1 测试记录 ----
    t9 = doc.tables[9]
    for i, row in enumerate(cfg['test_rows']):
        for j, val in enumerate(row):
            set_cell_text(t9.rows[i + 1].cells[j], val, 18)
    set_table_widths(t9, [0.55, 1.75, 1.55, 1.92])
    format_table(t9)
    find_caption(doc, '表5.1').paragraph_format.keep_with_next = True

    # ---- 填写 15 处正文提示 ----
    prompts = [p for p in doc.paragraphs if p.text.strip().startswith('【填写提示】')]
    assert len(prompts) == 15, len(prompts)
    blocks = [
        [('p', t) for t in P_INTRO],
        [('p', t) for t in P_REQ],
        [('p', t) for t in P_ARCH_BASE] + [('p', cfg['arch_focus'])],
        [('p', t) for t in cfg['module_text']],
        [('p', t) for t in cfg['duty']],
        [('p', t) for t in cfg['func']],
        [('p', t) for t in cfg['iface_text']],
        [('p', cfg['code_title']), ('code', cfg['code_lines'])] + [('p', t) for t in cfg['code_explain']],
        [('p', t) for t in cfg['tech']],
        [('p', t) for t in cfg['test_design']],
        [('p', t) for t in cfg['test_result']],
        [('p', t) for t in cfg['problem']],
        [('p', t) for t in cfg['run']],
        [('p', t) for t in cfg['restore']],
        [('p', t) for t in cfg['summary']] + [('p', t) for t in REFS],
    ]
    for p, blk in zip(prompts, blocks):
        fill_prompt_simple(p, blk)

    # ---- 图片 ----
    # 图1.1：插在“系统架构”标题前
    heading = find_heading(doc, '系统架构')
    cap11 = add_caption_before(heading, cfg['features_caption'])
    insert_image_before(cap11, os.path.join(ROOT, cfg['features_img']), 5.6)
    # 图2.1 系统架构图
    cap21 = find_caption(doc, '图2.1')
    insert_image_before(cap21, os.path.join(ROOT, 'docs/architecture-trim.png'), 5.6)
    cap21.paragraph_format.keep_with_next = False
    # 图3.1 业务流程图
    cap31 = find_caption(doc, '图3.1')
    insert_image_before(cap31, os.path.join(ROOT, cfg['flow_img']), 5.6)
    # 图6.1 运行效果
    cap61 = find_caption(doc, '图6.1')
    insert_image_before(cap61, os.path.join(ROOT, cfg['run_img']), 5.6)
    # 图6.2 数据恢复
    cap62 = find_caption(doc, '图6.2')
    insert_image_before(cap62, os.path.join(ROOT, 'docs/fig-restore.png'), 5.3)

    out = os.path.join(REPORT_DIR, cfg['file'])
    os.makedirs(REPORT_DIR, exist_ok=True)
    doc.save(out)
    print('saved', out)


def main():
    meta = copy.deepcopy(DEFAULT_META)
    meta_path = os.path.join(REPORT_DIR, 'meta.json')
    for i, arg in enumerate(sys.argv[1:]):
        if arg == '--meta' and i + 2 <= len(sys.argv[1:]):
            meta_path = sys.argv[i + 2]
    if os.path.exists(meta_path):
        with open(meta_path, encoding='utf-8') as fh:
            loaded = json.load(fh)
        if 'github' in loaded:
            meta['github'].update(loaded['github'])
        if 'commits' in loaded:
            meta['commits'].update(loaded['commits'])
        print('meta loaded from', meta_path)
    for key in ['A', 'B', 'C']:
        build_report(key, MEMBERS[key], meta)


if __name__ == '__main__':
    main()
