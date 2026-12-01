<p align="center"><img src="FitCycle/Assets.xcassets/FitCycle.appiconset/1024.png" width="96" alt="FitCycle app icon"></p>

<h1 align="center">FitCycle</h1>

<p align="center"><strong>有目标，有节奏，记录每一天。</strong></p>
<p align="center">周期目标、饮食与运动记录，融入 Apple 原生体验。</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-26.0%2B-202B3A?style=flat-square" alt="iOS: 26.0+">
  <img src="https://img.shields.io/badge/UI-SwiftUI-087EA4?style=flat-square" alt="UI: SwiftUI">
  <img src="https://img.shields.io/badge/IPA-unsigned-A66321?style=flat-square" alt="IPA: unsigned">
  <img src="https://img.shields.io/badge/license-MIT-52616B?style=flat-square" alt="license: MIT">
</p>

<p align="center">
  <a href="#preview">界面与流程</a> · <a href="#features">功能</a> · <a href="#download">下载安装</a> · <a href="#development">开发</a> · <a href="#privacy">隐私</a> · <a href="https://github.com/Nathanielguo/FitCycle/issues">反馈问题</a>
</p>

<p align="center"><a href="README.md">English</a> · <a href="README.zh-CN.md">简体中文</a></p>

FitCycle 把固定周期目标、每天的饮食饮水、运动和体重放在一起。可以通过 Apple「健康」减少手动输入，也可以完整使用手动记录。无需账号、广告或订阅。

<a id="preview"></a>

## 页面截图

<p align="center">
  <img src="docs/screenshots/fitcycle-today.png" width="190" alt="FitCycle 今日页面">
  <img src="docs/screenshots/fitcycle-log.png" width="190" alt="FitCycle 记录页面">
  <img src="docs/screenshots/fitcycle-trends.png" width="190" alt="FitCycle 趋势页面">
  <img src="docs/screenshots/fitcycle-profile.png" width="190" alt="FitCycle 我的页面">
</p>

<p align="center">
  <sub>今日仪表盘 · 每日记录 · 趋势看板 · 我的与成就</sub>
</p>

<p align="center"><sub>模拟器真实界面，使用演示数据；并非个人健康记录。</sub></p>

<a id="features"></a>

## 核心亮点

- **周期优先**：不是无限期的热量流水账，而是从 7 天到 12 个月的固定减脂周期。
- **Apple 原生体验**：SwiftUI、SwiftData、Swift Charts、HealthKit、WidgetKit、UserNotifications、StoreKit 2、SF Symbols 和系统材质。
- **本地优先隐私**：无服务器、无账号体系、无分析管线、无远端用户数据库。
- **手动模式是一等公民**：Apple Watch 和 HealthKit 只负责自动化增强；缺失健康数据时，手动记录和估算模式仍然完整可用。
- **安全边界先行**：拦截未成年人、过低 BMI 目标、过激周减重和不现实的每日摄入预算。
- **克制的激励系统**：57 枚成就、庆祝页、桌面小组件和本地提醒，强调持续记录，不做臃肿游戏化。
- **面向中国大陆饮食场景**：内置 2,317 个食物/饮品条目，覆盖家常菜、地方餐食、外卖、饮品、零食、包装食品和快餐。
- **零第三方依赖**：全部功能基于 Apple 系统框架，降低长期维护成本。

## 功能矩阵

| 模块 | 支持内容 |
|---|---|
| Onboarding | 档案、目标周期、活动水平、HealthKit 授权、提醒、语言、外观 |
| 今日 | 摄入、消耗、可安排热量、热量缺口等价、饮水进度、周期进度、体重趋势、快捷记录 |
| 记录 | 餐食、饮品、饮水、运动、体重、日期切换、HealthKit 运动同步、重叠提醒 |
| 趋势 | 月、周期、整体三段式看板；热量、体重、BMI、蛋白、缺口、连续记录、运动指标 |
| 我的 | 身体档案、当前周期、设置、饮食法参考、成就、关于、Tip Jar |
| 成就 | 57 种成就、勋章墙、全屏详情、低阶成就幂等回填 |
| HealthKit | 可选读写；支持实测消耗、运动、体重、饮水、膳食能量、睡眠和心脏指标 |
| 通知 | 餐食、饮水、每日复盘、轻断食、放纵日、多日断食安全提醒 |
| 小组件 | 小/中尺寸桌面小组件，展示今日状态、热量缺口、饮水、周期和体重趋势 |
| 本地化 | String Catalog，简体中文和 English |

<a id="download"></a>

## 下载与安装

**[下载 IPA](https://github.com/Nathanielguo/FitCycle/releases/download/ipa-20261201-v1.8-build1/FitCycle-1.8-build1-unsigned.ipa)** · [版本说明与校验文件](https://github.com/Nathanielguo/FitCycle/releases/tag/ipa-20261201-v1.8-build1) · [全部版本](https://github.com/Nathanielguo/FitCycle/releases)

| 版本 | 最低系统 | 分发方式 |
| --- | --- | --- |
| 1.8 · Build 1 | iOS / iPadOS 26.0+ | 未签名预发布包 |

1. 从同一 Release 下载 IPA 与 `SHA256SUMS.txt`，在下载目录执行 `shasum -a 256 -c SHA256SUMS.txt` 核对文件。
2. 使用自己的有效证书和描述文件重新签名，再按签名工具的流程安装。
3. 保留项目要求的能力；含小组件时，需要同时签名主 App 与扩展。

IPA 无法直接安装。签名能力和有效期取决于自己的 Apple 开发团队；覆盖安装还需要与原应用兼容的签名身份，操作前请保留重要数据。

2026-12-01 的安装包已通过 iPhoneOS Release 构建、包结构与下载 SHA-256 校验；本次未进行真机安装或完整硬件验收。

Release 附带 `signing-entitlements.zip`，供签名时参考；HealthKit、App Groups 等能力还需描述文件支持。

本包对应 Release 标明的 GitHub 提交，不含本地尚未上传的修改。主 App 与 `FitCycleWidget` 均需签名，并配置匹配的 HealthKit 和 App Groups 能力。

<a id="privacy"></a>

## 隐私与安全边界

- 无服务器。
- 无账号体系。
- 无广告。
- 无分析管线。
- 无第三方 SDK。
- HealthKit 授权可选。
- 本地通知只在设备端调度。
- Tip Jar 不解锁额外功能。

FitCycle 是个人记录工具，不是医疗器械。热量消耗、轻断食提示、营养数值、体重趋势和 HealthKit 摘要都只是用于自我管理的估算。涉及医疗、进食障碍、孕期、慢性病或高风险减重时，应咨询合格专业人士。

项目不运营后端服务。写入 Apple「健康」的数据与 StoreKit 购买还受 Apple 服务及设备、账户设置影响；卸载应用可能丢失本机记录。

<a id="development"></a>

## 构建与运行

### 环境要求

- 带 iOS 26 SDK 的 Xcode
- iOS 26 模拟器或真机
- Apple Developer 签名，并启用 HealthKit、App Groups 和 Widget extension capability

### 使用 Xcode 打开

```sh
git clone https://github.com/Nathanielguo/FitCycle.git
cd FitCycle
open FitCycle.xcodeproj
```

### 构建

```sh
xcodebuild build \
  -project FitCycle.xcodeproj \
  -scheme FitCycle \
  -destination 'generic/platform=iOS Simulator'
```

### 测试

```sh
xcodebuild test \
  -project FitCycle.xcodeproj \
  -scheme FitCycle \
  -destination 'platform=iOS Simulator,id=SIMULATOR_UDID'
```

运行测试前，用 `xcrun simctl list devices available` 查询设备 ID 并替换 `SIMULATOR_UDID`。2026-12-01 的安装包验证没有重跑完整测试套件。

<details>
<summary><strong>架构、数据模型与内置资源</strong></summary>

## 架构

```mermaid
flowchart TD
    App["FitCycleApp<br/>SwiftUI 生命周期"] --> Views["SwiftUI Views<br/>今日 · 记录 · 趋势 · 我的"]
    Views --> SwiftData["SwiftData ModelContext<br/>本地用户记录"]
    Views --> HealthSnapshot["HealthDataSnapshot<br/>实时消耗与健康摘要"]
    HealthSnapshot --> HealthKit["HealthKitService<br/>可选 Apple 健康访问"]
    Views --> Engine["CalculationEngine<br/>BMR · TDEE · 预算 · 校验 · 成就"]
    Views --> Notifications["NotificationService<br/>本地提醒"]
    Views --> Store["StoreService<br/>StoreKit 2 Tip Jar"]
    SwiftData --> Publisher["WidgetSnapshotPublisher"]
    HealthSnapshot --> Publisher
    Publisher --> AppGroup["App Group 快照<br/>group.com.nathanielguo.fitcycle"]
    AppGroup --> Widget["FitCycleWidget<br/>WidgetKit Extension"]
```

主 App 负责所有持久化和计算。Widget extension 只读取主 App 写入的 App Group 快照，不直接打开 SwiftData 数据库，从而让小组件渲染路径更稳定、更可控。

## 技术栈

| 层级 | 技术 |
|---|---|
| 最低系统 | iOS 26.0 |
| 语言 | Swift |
| UI | SwiftUI |
| 持久化 | SwiftData |
| 图表 | Swift Charts |
| 健康数据 | HealthKit |
| 通知 | UserNotifications |
| 小组件 | WidgetKit, App Groups |
| 变现 | StoreKit 2 消耗型 Tip Jar |
| 本地化 | String Catalog, `zh-Hans`, `en` |
| 测试 | Swift Testing |
| 依赖 | 仅 Apple 系统框架 |

## 数据模型

| 模型 | 用途 |
|---|---|
| `UserProfile` | 性别、生日、身高、活动水平、单位、语言、外观、昵称 |
| `Plan` | 开始日期、周期长度、起始体重、目标体重、状态、放纵日、轻断食模式 |
| `FoodEntry` | 餐次、食物名、数量、热量、宏量营养、来源 |
| `ExerciseEntry` | 运动类型、时长、热量、手动或 HealthKit 来源 |
| `WaterEntry` | 饮水量、备注、来源 |
| `WeightEntry` | 体重值和来源 |
| `CustomFood` | 用户自定义食物和饮品 |
| `Milestone` | 成就类型、所属周期、达成日期 |

## HealthKit

HealthKit 是自动化层，不是产品基础依赖。权限不可用或数据不完整时，FitCycle 会回退到手动记录和档案估算。

### 读取

- 体重、体脂率、BMI
- 主动能量、静息能量、步数
- 运动记录
- 睡眠分析
- 静息心率、HRV、VO2 Max
- 膳食能量

### 写入

- 体重
- 膳食能量
- 饮水

## 桌面小组件

FitCycle 提供小尺寸和中尺寸 WidgetKit 小组件。小组件强调一眼可读，而不是复杂报表：

- 今日热量缺口或超支状态
- 摄入与消耗
- 饮水进度
- 当前周期第几天与剩余天数
- 当前体重与短期趋势

## 食物与运动库

| 资源 | 数量 | 说明 |
|---|---:|---|
| 内置食物与饮品 | 2,317 | 面向中国大陆饮食场景：家常菜、外卖、零食、饮品、包装食品、快餐 |
| 运动 MET 项目 | 58 | 有氧、力量、球类、身心训练、日常活动 |
| 成就类型 | 57 | 进度、连续记录、餐食记录、运动、减重、饮食习惯、数据完整、周期成长 |

营养数据用于稳定自我记录，属于实用估算，不是医学级营养数据库。

</details>

<details>
<summary><strong>补充检查与截图数据夹具</strong></summary>

## 质量检查

发布或打 tag 前建议执行：

```sh
git diff --check
python3 -m json.tool FitCycle/Resources/foods.json >/tmp/fitcycle-foods-json-check
python3 -m json.tool FitCycle/Resources/exercises.json >/tmp/fitcycle-exercises-json-check
xcodebuild build -project FitCycle.xcodeproj -scheme FitCycle -destination 'platform=iOS Simulator,name=iPhone 17'
xcodebuild test -project FitCycle.xcodeproj -scheme FitCycle -destination 'platform=iOS Simulator,name=iPhone 17'
```

Widget 可以单独验证：

```sh
xcodebuild build \
  -project FitCycle.xcodeproj \
  -target FitCycleWidget \
  -sdk iphoneos \
  OBJROOT=/private/tmp/fitcycle-widget-obj \
  SYMROOT=/private/tmp/fitcycle-widget-sym
```

## 截图数据夹具

README 中的截图来自 iPhone 17 模拟器上真实运行的 App。Debug 构建下可以用以下启动参数写入本地演示数据：

```sh
--fitcycle-demo-screenshots
```

指定启动 Tab：

```sh
--fitcycle-screenshot-tab=today
--fitcycle-screenshot-tab=log
--fitcycle-screenshot-tab=trends
--fitcycle-screenshot-tab=profile
```

该夹具只在 Debug 构建中编译，且只有提供启动参数时才会运行。

</details>

## 反馈与许可

请在 [GitHub Issues](https://github.com/Nathanielguo/FitCycle/issues) 提供设备、系统版本与复现步骤。优先使用演示记录，遮蔽个人健康信息。

本项目采用 [MIT License](LICENSE)。
