# Spearo — iPhone app

A 100% native SwiftUI iPhone app for **California Dive Conditions** — real-time visibility, fish probability, and spearfishing forecasts for 33 dive sites from Mendocino to San Diego.

## What's in the box

- **Native SwiftUI app** (iOS 17+), dark deep-ocean UI
- **33 real California dive sites** with GPS, difficulty, depth, entry type, target species, hazards, and seasonality
- **Live ocean data** pulled from [Open-Meteo Marine](https://open-meteo.com/) (wave height, swell, period, direction, sea-surface temperature) and [Open-Meteo Weather](https://open-meteo.com/) (air temp, wind, precipitation) — **no API keys needed**
- **NOAA tide predictions** via the public CO-OPS API
- **Fish probability engine** blending water temperature, visibility, time-of-day, seasonality, and sea state
- **Dive-quality score** (0–100) with Epic / Good / Fair / Poor / Blown Out verdicts
- **Beautiful MapKit hybrid-3D explore view** with quality-coded annotations
- **7-day forecast charts** (Dive score, Swell, Wind, Visibility) using SwiftUI Charts
- **Interpolated tide chart** (72 hr) with now-line + high/low labels
- **Favorites / Saved spots** stored in UserDefaults
- **Custom 1024×1024 app icon** (deep-ocean gradient + spearfish)
- **Launch screen** via `UILaunchScreen` + `OceanDeep` color
- Pre-configured Info.plist, Assets.xcassets, and Xcode scheme
- Bundle ID placeholder: `com.robertamarin.speariphone` (change to yours)

## Open it in Xcode

1. Copy the `ios/` folder to a Mac.
2. Double-click `ios/Speariphone.xcodeproj`.
3. Select the **Speariphone** scheme and an iPhone simulator (or a device).
4. **Signing & Capabilities** → set your Apple Developer **Team**.
5. If you want a different bundle ID, change `PRODUCT_BUNDLE_IDENTIFIER` in the target's build settings.
6. Hit **Run** (⌘R). First launch will fetch live data for all 33 sites.

## App Store checklist

- [ ] Replace bundle identifier with one registered on App Store Connect
- [ ] Bump `CFBundleShortVersionString` / `CFBundleVersion` before each archive
- [ ] Provide **screenshots** (6.7" and 6.5" at minimum) — the dark UI photographs beautifully
- [ ] Write App Store description, keywords, and privacy policy (the app only collects no user data; location is optional and used on-device only)
- [ ] Archive → Distribute App → App Store Connect

## Project structure

```
ios/
├── Speariphone.xcodeproj/          # Xcode project
├── Speariphone/
│   ├── SpeariphoneApp.swift        # @main entry point
│   ├── Info.plist
│   ├── Models/
│   │   ├── DiveSite.swift
│   │   └── Conditions.swift
│   ├── Data/
│   │   └── DiveSites.swift         # 33 California dive sites
│   ├── Theme/
│   │   └── Theme.swift             # Colors, typography, global appearance
│   ├── Services/
│   │   ├── ConditionsStore.swift   # App-wide data coordinator
│   │   ├── FavoritesStore.swift
│   │   ├── OpenMeteoMarineService.swift
│   │   ├── NOAATideService.swift
│   │   └── FishProbabilityEngine.swift
│   ├── Views/
│   │   ├── RootView.swift          # TabView
│   │   ├── ExploreMapView.swift
│   │   ├── SitesListView.swift
│   │   ├── SiteDetailView.swift
│   │   ├── ForecastOverviewView.swift
│   │   ├── FavoritesView.swift
│   │   └── Components/
│   │       ├── ConditionTile.swift
│   │       ├── FishProbabilityCard.swift
│   │       ├── ForecastChart.swift
│   │       ├── TideChart.swift
│   │       ├── AnimatedWaves.swift
│   │       └── FlowLayout.swift
│   ├── Assets.xcassets/            # App icon, accent colors, ocean colors
│   └── Preview Content/
└── README.md
```

## APIs used (no keys required)

| Data | Provider | URL |
|---|---|---|
| Swell, waves, sea temp | Open-Meteo Marine | `https://marine-api.open-meteo.com/v1/marine` |
| Air temp, wind, precip | Open-Meteo Forecast | `https://api.open-meteo.com/v1/forecast` |
| Tide predictions | NOAA CO-OPS | `https://api.tidesandcurrents.noaa.gov/api/prod/datagetter` |

All requests are over HTTPS. No analytics, no tracking, no account required.

## Attribution

- Weather data by **Open-Meteo.com** (CC BY 4.0)
- Tide predictions by **NOAA Tides & Currents**

Consider adding a small "Data by Open-Meteo & NOAA" credit on the Forecast screen before shipping.
