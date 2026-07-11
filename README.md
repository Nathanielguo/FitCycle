# FitCycle

<p align="center">
  <strong>Cycle-based fat-loss tracking for iOS, built with Apple-native technologies and local-first privacy.</strong>
</p>

<p align="center">
  <a href="README.md"><strong>English</strong></a>
  ·
  <a href="README.zh-CN.md">简体中文</a>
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

FitCycle is a privacy-first iOS app for structured fat-loss cycles. It helps a user set a time-boxed goal, log meals, water, exercise, and weight, read HealthKit data when available, and understand daily progress through Apple-native dashboards, milestones, reminders, and widgets.

The product intentionally avoids accounts, ads, subscriptions, backend services, and paywalled tracking. All user data stays local.

> [!NOTE]
> **Product stance:** HealthKit and Apple Watch are optional automation layers. Core tracking remains available through manual records and profile-based estimates, while personal data stays on device.

## Table Of Contents

- [Screenshots](#screenshots)
- [Highlights](#highlights)
- [Feature Matrix](#feature-matrix)
- [Architecture](#architecture)
- [Tech Stack](#tech-stack)
- [Data Model](#data-model)
- [HealthKit](#healthkit)
- [Widgets](#widgets)
- [Food And Exercise Library](#food-and-exercise-library)
- [Build And Run](#build-and-run)
- [Quality Gates](#quality-gates)
- [Screenshot Fixture](#screenshot-fixture)
- [Privacy And Safety](#privacy-and-safety)
- [Repository Status](#repository-status)
- [License](#license)

## Screenshots

<p align="center">
  <img src="docs/screenshots/fitcycle-today.png" width="220" alt="FitCycle Today screen">
  <img src="docs/screenshots/fitcycle-log.png" width="220" alt="FitCycle Log screen">
  <img src="docs/screenshots/fitcycle-trends.png" width="220" alt="FitCycle Trends screen">
  <img src="docs/screenshots/fitcycle-profile.png" width="220" alt="FitCycle Profile screen">
</p>

<p align="center">
  <sub>Today dashboard · Daily log · Trend dashboards · Profile and achievements</sub>
</p>

## Highlights

- **Cycle-first planning**: fat-loss plans are time-boxed from 7 days to 12 months instead of being an endless calorie diary.
- **Apple-native experience**: SwiftUI, SwiftData, Swift Charts, HealthKit, WidgetKit, UserNotifications, StoreKit 2, SF Symbols, and system materials.
- **Local-first privacy**: no server, no account system, no analytics pipeline, and no remote user database.
- **Manual mode is first-class**: Apple Watch and HealthKit improve automation, but the app remains usable with manual records and estimated burn.
- **Safety boundaries**: plan validation blocks underage use, unsafe BMI targets, excessive weekly loss, and unrealistic daily intake budgets.
- **Motivation without gamification bloat**: 57 milestone achievements, celebration surfaces, compact widgets, and local reminders.
- **China-focused nutrition library**: 2,317 built-in foods and drinks covering home cooking, regional meals, takeout, beverages, snacks, packaged items, and fast food.
- **No third-party dependencies**: the app stays inside Apple frameworks for long-term maintainability.

## Feature Matrix

| Area | What FitCycle Supports |
|---|---|
| Onboarding | Profile setup, target cycle, activity level, HealthKit permission, reminders, language, appearance |
| Today | Intake, burn, remaining budget, fat-equivalent deficit, water progress, cycle progress, weight trend, quick logging |
| Log | Meals, drinks, water, exercise, weight, date navigation, HealthKit workout sync, overlap warning |
| Trends | Month, cycle, and overall dashboards with calorie, weight, BMI, protein, deficit, consistency, and exercise metrics |
| Profile | Health profile, current plan, settings, diet-method reference, achievements, about, Tip Jar |
| Achievements | 57 milestone types, badge wall, full-screen detail, silent lower-tier backfill |
| HealthKit | Optional read/write integration with measured burn, workouts, weight, water, dietary energy, sleep, and heart metrics |
| Notifications | Local meal, water, daily review, intermittent fasting, cheat day, and extended-fast safety reminders |
| Widgets | Small and medium iOS widgets with daily status, deficit, water, cycle, and weight signals |
| Localization | Simplified Chinese and English via String Catalog |

## Architecture

```mermaid
flowchart TD
    App["FitCycleApp<br/>SwiftUI lifecycle"] --> Views["SwiftUI Views<br/>Today · Log · Trends · Profile"]
    Views --> SwiftData["SwiftData ModelContext<br/>local user records"]
    Views --> HealthSnapshot["HealthDataSnapshot<br/>live burn and health summary"]
    HealthSnapshot --> HealthKit["HealthKitService<br/>optional Apple Health access"]
    Views --> Engine["CalculationEngine<br/>BMR · TDEE · budget · validation · milestones"]
    Views --> Notifications["NotificationService<br/>local reminders"]
    Views --> Store["StoreService<br/>StoreKit 2 Tip Jar"]
    SwiftData --> Publisher["WidgetSnapshotPublisher"]
    HealthSnapshot --> Publisher
    Publisher --> AppGroup["App Group snapshot<br/>group.com.nathanielguo.fitcycle"]
    AppGroup --> Widget["FitCycleWidget<br/>WidgetKit extension"]
```

The main app owns all persistence and calculations. The widget extension reads a compact App Group snapshot instead of opening the app database directly, which keeps widget rendering simple and predictable.

## Tech Stack

| Layer | Technology |
|---|---|
| Minimum OS | iOS 26.0 |
| Language | Swift |
| UI | SwiftUI |
| Persistence | SwiftData |
| Charts | Swift Charts |
| Health data | HealthKit |
| Notifications | UserNotifications |
| Widgets | WidgetKit, App Groups |
| Monetization | StoreKit 2 consumable Tip Jar |
| Localization | String Catalog, `zh-Hans`, `en` |
| Testing | Swift Testing |
| Dependencies | Apple system frameworks only |

## Data Model

| Model | Purpose |
|---|---|
| `UserProfile` | Gender, birth date, height, activity level, units, language, appearance, nickname |
| `Plan` | Start date, duration, start weight, target weight, status, cheat day, fasting mode |
| `FoodEntry` | Meal type, food name, amount, calories, macros, source |
| `ExerciseEntry` | Exercise type, duration, calories, manual or HealthKit source |
| `WaterEntry` | Water amount, note, source |
| `WeightEntry` | Weight value and source |
| `CustomFood` | User-created food and drink items |
| `Milestone` | Achievement type, plan relationship, unlock date |

## HealthKit

HealthKit is an automation layer, not a product dependency. If permission is unavailable or incomplete, FitCycle falls back to manual records and profile-based estimates.

### Read

- Weight, body fat percentage, BMI
- Active energy, resting energy, steps
- Workouts
- Sleep analysis
- Resting heart rate, HRV, VO2 Max
- Dietary energy

### Write

- Weight
- Dietary energy
- Water intake

## Widgets

FitCycle ships a WidgetKit extension with small and medium widget layouts. Widgets are designed for glanceable status, not dense reporting:

- Daily deficit or over-budget state
- Intake and burn
- Water progress
- Current cycle day and remaining days
- Current weight and short-term trend

## Food And Exercise Library

| Resource | Count | Notes |
|---|---:|---|
| Built-in foods and drinks | 2,317 | China-focused meals, delivery foods, snacks, drinks, packaged items, and fast food |
| Exercise MET items | 58 | Cardio, strength, sports, mind-body, and daily activities |
| Achievement types | 57 | Progress, streak, logging, exercise, weight loss, diet habits, completeness, cycle growth |

Nutrition values are practical estimates for consistent self-tracking. They are not medical-grade dietetics data.

## Build And Run

### Requirements

- Xcode with iOS 26 SDK
- iOS 26 simulator or device
- Apple Developer signing for HealthKit, App Groups, and Widget extension capabilities

### Open In Xcode

```sh
open FitCycle.xcodeproj
```

### Build

```sh
xcodebuild build \
  -project FitCycle.xcodeproj \
  -scheme FitCycle \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

### Test

```sh
xcodebuild test \
  -project FitCycle.xcodeproj \
  -scheme FitCycle \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Quality Gates

Recommended checks before publishing or tagging:

```sh
git diff --check
python3 -m json.tool FitCycle/Resources/foods.json >/tmp/fitcycle-foods-json-check
python3 -m json.tool FitCycle/Resources/exercises.json >/tmp/fitcycle-exercises-json-check
xcodebuild build -project FitCycle.xcodeproj -scheme FitCycle -destination 'platform=iOS Simulator,name=iPhone 17'
xcodebuild test -project FitCycle.xcodeproj -scheme FitCycle -destination 'platform=iOS Simulator,name=iPhone 17'
```

Widget-only validation can be isolated with:

```sh
xcodebuild build \
  -project FitCycle.xcodeproj \
  -target FitCycleWidget \
  -sdk iphoneos \
  OBJROOT=/private/tmp/fitcycle-widget-obj \
  SYMROOT=/private/tmp/fitcycle-widget-sym
```

## Screenshot Fixture

The README screenshots were captured from the real app running on an iPhone 17 simulator. A Debug-only fixture seeds local demo data when the app is launched with:

```sh
--fitcycle-demo-screenshots
```

An initial tab can be selected with:

```sh
--fitcycle-screenshot-tab=today
--fitcycle-screenshot-tab=log
--fitcycle-screenshot-tab=trends
--fitcycle-screenshot-tab=profile
```

This fixture is compiled only in Debug builds and does not run unless the launch argument is present.

## Privacy And Safety

- No backend.
- No account system.
- No ads.
- No analytics pipeline.
- No third-party SDKs.
- HealthKit permission is optional.
- Local notifications are scheduled on device.
- Tip Jar purchases do not unlock additional functionality.

FitCycle is a personal tracking tool, not a medical device. Calorie burn, fasting guidance, nutrition values, weight trends, and HealthKit-derived summaries are estimates for self-management. Users should consult qualified professionals for medical, eating-disorder, pregnancy, chronic-disease, or high-risk weight-loss guidance.

## Repository Status

Current repository state is pre-release product hardening. Suggested GitHub topics after publishing:

```text
ios swift swiftui swiftdata healthkit widgetkit nutrition local-first privacy-first fat-loss
```

## License

Copyright (c) Nathaniel Guo. All rights reserved.

No open-source license has been granted unless a separate `LICENSE` file is added.
