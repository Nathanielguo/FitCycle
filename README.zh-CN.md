# FitCycle

<p align="center">
  <strong>基于周期目标的 iOS 减脂记录 App。Apple 原生技术栈，本地优先，隐私优先。</strong>
</p>

<p align="center">
  <a href="README.md">English</a>
  ·
  <a href="README.zh-CN.md"><strong>简体中文</strong></a>
</p>

<p align="center">
  <img alt="iOS 26.0+" src="https://img.shields.io/badge/iOS-26.0%2B-111111?style=for-the-badge&logo=apple&logoColor=white">
  <img alt="Swift" src="https://img.shields.io/badge/Swift-5-FA7343?style=for-the-badge&logo=swift&logoColor=white">
  <img alt="SwiftUI" src="https://img.shields.io/badge/SwiftUI-native-0A84FF?style=for-the-badge&logo=swift&logoColor=white">
  <img alt="SwiftData" src="https://img.shields.io/badge/SwiftData-local-5E5CE6?style=for-the-badge&logo=icloud&logoColor=white">
  <img alt="HealthKit" src="https://img.shields.io/badge/HealthKit-optional-34C759?style=for-the-badge&logo=apple&logoColor=white">
  <img alt="WidgetKit" src="https://img.shields.io/badge/WidgetKit-small%20%2B%20medium-007AFF?style=for-the-badge&logo=apple&logoColor=white">
  <img alt="No third-party dependencies" src="https://img.shields.io/badge/dependencies-system%20only-111827?style=for-the-badge&logo=github&logoColor=white">
  <img alt="License" src="https://img.shields.io/badge/license-all%20rights%20reserved-lightgrey?style=for-the-badge">
</p>

FitCycle 是一款隐私优先的 iOS 周期制减脂记录工具。它帮助用户设定固定周期目标，记录饮食、饮水、运动和体重，在可用时读取 HealthKit 数据，并通过今日仪表盘、趋势页、成就、提醒和桌面小组件理解每天是否在推进当前周期。

产品刻意不做账号、广告、订阅、服务器和远端数据收集。用户数据全部留在本地设备。

## 目录

- [页面截图](#页面截图)
- [核心亮点](#核心亮点)
- [功能矩阵](#功能矩阵)
- [架构](#架构)
- [技术栈](#技术栈)
- [数据模型](#数据模型)
- [HealthKit](#healthkit)
- [桌面小组件](#桌面小组件)
- [食物与运动库](#食物与运动库)
- [构建与运行](#构建与运行)
- [质量检查](#质量检查)
- [截图数据夹具](#截图数据夹具)
- [隐私与安全边界](#隐私与安全边界)
- [仓库状态](#仓库状态)
- [许可](#许可)

## 页面截图

<p align="center">
  <img src="docs/screenshots/fitcycle-today.png" width="220" alt="FitCycle 今日页面">
  <img src="docs/screenshots/fitcycle-log.png" width="220" alt="FitCycle 记录页面">
  <img src="docs/screenshots/fitcycle-trends.png" width="220" alt="FitCycle 趋势页面">
  <img src="docs/screenshots/fitcycle-profile.png" width="220" alt="FitCycle 我的页面">
</p>

<p align="center">
  <sub>今日仪表盘 · 每日记录 · 趋势看板 · 我的与成就</sub>
</p>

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

## 构建与运行

### 环境要求

- 带 iOS 26 SDK 的 Xcode
- iOS 26 模拟器或真机
- Apple Developer 签名，并启用 HealthKit、App Groups 和 Widget extension capability

### 使用 Xcode 打开

```sh
open FitCycle.xcodeproj
```

### 构建

```sh
xcodebuild build \
  -project FitCycle.xcodeproj \
  -scheme FitCycle \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

### 测试

```sh
xcodebuild test \
  -project FitCycle.xcodeproj \
  -scheme FitCycle \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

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

## 仓库状态

当前仓库处于发布前产品打磨阶段。发布到 GitHub 后建议设置以下 topics：

```text
ios swift swiftui swiftdata healthkit widgetkit nutrition local-first privacy-first fat-loss
```

## 许可

Copyright (c) Nathaniel Guo. All rights reserved.

除非后续单独加入 `LICENSE` 文件，否则本项目未授予开源许可证。
