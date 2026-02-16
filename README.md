# Prayer Times — iOS App

Islamic prayer times with Dynamic Island Live Activity.

## Requirements

| Requirement | Detail |
|---|---|
| Xcode | 16+ |
| iOS Deployment Target | 16.2+ |
| Device (Dynamic Island) | iPhone 14 Pro / 14 Pro Max or newer |
| Apple Developer Account | Required for Live Activities |

---

## Setup (5 minutes)

### 1. Open in Xcode

```bash
open PrayerTimes.xcodeproj
```

### 2. Set Signing

In Xcode:
1. Select the **PrayerTimes** target → **Signing & Capabilities**
2. Set your **Team** (Apple Developer account)
3. Change the **Bundle Identifier** if needed (default: `com.hammad.PrayerTimes`)
4. Select the **PrayerTimesWidget** target → repeat the same steps
   - Widget Bundle ID must stay as: `com.hammad.PrayerTimes.PrayerTimesWidget`

### 3. Run on Device

**Dynamic Island only works on a physical iPhone 14 Pro or later.** Simulators don't support Live Activities in Dynamic Island.

Connect your device → Select it as the run target → ▶ Run.

---

## Architecture

```
PrayerTimes/                  ← Main app target
├── PrayerTimesApp.swift
├── ContentView.swift          ← Prayer list + Live Activity trigger
├── Views/SettingsView.swift   ← Calculation method + manual location
├── Models/
│   ├── Prayer.swift           ← Prayer & DailyPrayers structs
│   └── CalculationMethod.swift ← MWL, ISNA, Egyptian, Makkah, Karachi, Tehran, Jafari
└── Services/
    ├── PrayerCalculator.swift ← Full astronomical calculation (no deps)
    ├── LocationService.swift  ← CoreLocation wrapper
    └── LiveActivityManager.swift ← ActivityKit start/update/stop

PrayerTimesShared/             ← Compiled into BOTH targets
└── PrayerTimesAttributes.swift ← ActivityKit data model

PrayerTimesWidget/             ← Widget extension target
├── PrayerTimesWidgetBundle.swift
└── PrayerTimesWidgetLiveActivity.swift ← Dynamic Island views
```

## Features

- **5 daily prayers**: Fajr, Dhuhr, Asr, Maghrib, Isha
- **7 calculation methods**: MWL, ISNA, Egyptian, Makkah, Karachi, Tehran, Jafari
- **GPS location**: Auto-detects via CoreLocation; manual fallback in Settings
- **Dynamic Island**:
  - Compact: moon icon + countdown timer
  - Expanded: current prayer + next prayer + all 5 times
  - Minimal: moon icon
- **Lock screen**: Full prayer schedule banner
- **Dark mode**: Native

## Prayer Calculation

Implements the standard astronomical algorithm (praytimes.org) from scratch — no external dependencies. Fajr/Isha calculated via sun angle below horizon. Dhuhr = solar noon. Asr = shadow ratio 1 (Shafi'i). Maghrib = sunset.

---

## Troubleshooting

**Live Activity doesn't start**: Ensure Settings → [App Name] → Live Activities is enabled.

**Wrong times**: Try switching calculation method in Settings. Most common: ISNA for North America, MWL for Europe/UK.

**Dynamic Island not showing**: Must be iPhone 14 Pro or newer. Other iPhones will show on lock screen only.
