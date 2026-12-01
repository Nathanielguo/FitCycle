<p align="center"><img src="FitCycle/Assets.xcassets/FitCycle.appiconset/1024.png" width="96" alt="FitCycle app icon"></p>

<h1 align="center">FitCycle</h1>

<p align="center"><strong>A clear goal. A steady rhythm.</strong></p>
<p align="center">Cycle-based nutrition, activity and weight tracking. Built for iOS.</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-26.0%2B-202B3A?style=flat-square" alt="iOS: 26.0+">
  <img src="https://img.shields.io/badge/UI-SwiftUI-087EA4?style=flat-square" alt="UI: SwiftUI">
  <img src="https://img.shields.io/badge/IPA-unsigned-A66321?style=flat-square" alt="IPA: unsigned">
  <img src="https://img.shields.io/badge/license-MIT-52616B?style=flat-square" alt="license: MIT">
</p>

<p align="center">
  <a href="#preview">Preview</a> · <a href="#features">Features</a> · <a href="#download">Download</a> · <a href="#development">Development</a> · <a href="#privacy">Privacy</a> · <a href="https://github.com/Nathanielguo/FitCycle/issues">Report an issue</a>
</p>

<p align="center"><a href="README.md">English</a> · <a href="README.zh-CN.md">简体中文</a></p>

FitCycle brings a time-boxed goal, daily meals, water, activity and weight into one local-first iOS app. Use Apple Health for optional automation, or keep a complete manual log. No account, ads or subscription are required.

<a id="preview"></a>

## Screenshots

<p align="center">
  <img src="docs/screenshots/fitcycle-today.png" width="190" alt="FitCycle Today screen">
  <img src="docs/screenshots/fitcycle-log.png" width="190" alt="FitCycle Log screen">
  <img src="docs/screenshots/fitcycle-trends.png" width="190" alt="FitCycle Trends screen">
  <img src="docs/screenshots/fitcycle-profile.png" width="190" alt="FitCycle Profile screen">
</p>

<p align="center">
  <sub>Today dashboard · Daily log · Trend dashboards · Profile and achievements</sub>
</p>

<p align="center"><sub>Simulator captures with demo data; these are not personal health records.</sub></p>

<a id="features"></a>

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

<a id="download"></a>

## Download & install

**[Download IPA](https://github.com/Nathanielguo/FitCycle/releases/download/ipa-20261201-v1.8-build1/FitCycle-1.8-build1-unsigned.ipa)** · [Release notes & checksums](https://github.com/Nathanielguo/FitCycle/releases/tag/ipa-20261201-v1.8-build1) · [All releases](https://github.com/Nathanielguo/FitCycle/releases)

| Version | Minimum OS | Distribution |
| --- | --- | --- |
| 1.8 · Build 1 | iOS 26.0+ | Unsigned prerelease |

1. Download the IPA and `SHA256SUMS.txt` from the same release. Verify the file with `shasum -a 256 -c SHA256SUMS.txt` in your download directory.
2. Sign it with your own valid certificate and provisioning profile, then install it through your signing workflow.
3. Preserve the capabilities declared by the project. App extensions must be signed as well.

The IPA cannot be installed directly. Signing capability and validity depend on your Apple developer team. Updating an existing installation requires a compatible signing identity to preserve its data.

The 2026-12-01 package passed an iPhoneOS Release build, package checks and a download SHA-256 check. Device installation and a complete hardware test were not performed for this package.

`signing-entitlements.zip` is included in the release as a reference for the required capabilities. HealthKit and App Groups must also be supported by your provisioning profile.

This package matches the GitHub source commit listed in its release; it does not include unpublished local changes. Sign both the app and `FitCycleWidget`, with compatible HealthKit and App Groups capabilities.

<a id="privacy"></a>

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

The app has no project-operated backend. Data written to Apple Health and purchases made with StoreKit are also subject to Apple services and your device/account settings. Local data can be lost when the app is removed.

<a id="development"></a>

## Build And Run

### Requirements

- Xcode with iOS 26 SDK
- iOS 26 simulator or device
- Apple Developer signing for HealthKit, App Groups, and Widget extension capabilities

### Open In Xcode

```sh
git clone https://github.com/Nathanielguo/FitCycle.git
cd FitCycle
open FitCycle.xcodeproj
```

### Build

```sh
xcodebuild build \
  -project FitCycle.xcodeproj \
  -scheme FitCycle \
  -destination 'generic/platform=iOS Simulator'
```

### Test

```sh
xcodebuild test \
  -project FitCycle.xcodeproj \
  -scheme FitCycle \
  -destination 'platform=iOS Simulator,id=SIMULATOR_UDID'
```

Use `xcrun simctl list devices available` to find a simulator ID and replace `SIMULATOR_UDID` before running tests. The 2026-12-01 package verification did not rerun the complete test suite.

<details>
<summary><strong>Architecture, models & bundled data</strong></summary>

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

</details>

<details>
<summary><strong>Additional checks & screenshot fixtures</strong></summary>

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

</details>

## Feedback & license

Report an issue with your device, OS version and reproduction steps in [GitHub Issues](https://github.com/Nathanielguo/FitCycle/issues). Use demo records and redact personal health data.

Distributed under the [MIT License](LICENSE).
