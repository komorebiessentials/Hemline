# Hemline – CLAUDE.md

This file describes the codebase for AI assistants working in this repository. Read it in full before making any changes.

---

## Project Overview

**Hemline** is an iOS lifestyle app (App Store category: Lifestyle) that delivers AI-powered, weather-aware outfit and hair advice. It uses the user's real-time location, live weather data, and a personalised user profile to generate witty, actionable style recommendations via GPT-4o-mini.

The app is subscription-gated (StoreKit 2) and ships with an iOS home-screen widget showing a "frizz risk" status.

---

## Tech Stack

| Layer | Technology |
|---|---|
| Language | Swift 5 |
| UI Framework | SwiftUI |
| Minimum Target | iOS 18.1 |
| AI / LLM | OpenAI GPT-4o-mini (`gpt-4o-mini`) |
| Weather API | OpenWeatherMap One Call API 3.0 |
| Location | CoreLocation (`CLLocationManager`) |
| Subscriptions | StoreKit 2 |
| Notifications | UserNotifications |
| Background Refresh | BackgroundTasks (`BGAppRefreshTask`) |
| Widget | WidgetKit (systemSmall) |
| Persistence | `@AppStorage` (UserDefaults) + flat JSON files in Documents |
| Concurrency | Swift Structured Concurrency (`async`/`await`, `Task`) |
| Fonts | PlayfairDisplay (Bold, Italic, Regular) |

---

## Repository Structure

```
Hemline/
├── CLAUDE.md                        # This file
├── .gitignore
├── privacy.html                     # Hosted privacy policy (GitHub Pages)
├── terms.html                       # Hosted terms of service
├── support.html                     # Hosted support page
├── Hemline.xcodeproj/               # Xcode project
│   ├── project.pbxproj
│   ├── project.xcworkspace/
│   └── xcshareddata/
├── Hemline/                         # Main app target
│   ├── HemlineApp.swift             # App entry point, background task registration
│   ├── Info.plist                   # Background modes, BGTaskScheduler identifiers
│   ├── Hemline.entitlements         # App Group entitlement
│   ├── Assets.xcassets/             # App icons, logo, accent colour
│   ├── Models/
│   │   ├── HemlineAdvice.swift      # Codable struct for AI response
│   │   ├── HemlineUser.swift        # User profile + enums (UserSex, HairType, TemperatureUnit, NotificationFrequency)
│   │   ├── MoodEntry.swift          # Mood tracking model + MoodManager
│   │   └── WeatherModels.swift      # WeatherResponse, CurrentWeather, HourlyWeather, DailyWeather, WeatherCondition
│   ├── Managers/
│   │   ├── HemlineBrain.swift       # Central data orchestrator (ObservableObject singleton)
│   │   ├── NotificationManager.swift
│   │   └── StoreKitManager.swift    # StoreKit 2 subscription manager
│   ├── Services/
│   │   ├── LocationService.swift    # CoreLocation async wrapper
│   │   ├── OpenAIService.swift      # GPT-4o-mini advice generation
│   │   └── WeatherService.swift     # OpenWeatherMap API client
│   ├── Views/
│   │   ├── ContentView.swift        # Root view (splash → onboarding → main)
│   │   ├── OnboardingView.swift     # 5-screen TabView onboarding
│   │   ├── MainCardView.swift       # Primary weather + advice card, MoodIcon
│   │   ├── MorningRitualView.swift  # Mood check-in, affirmation, one-thing-today card
│   │   ├── DetailedAdviceView.swift # Full outfit + hair breakdown sheet
│   │   ├── HourlyForecastView.swift # Horizontal hourly scroll
│   │   ├── HourlyAdviceSheet.swift  # Per-hour AI advice sheet
│   │   ├── LoadingView.swift        # Full-screen loading state
│   │   ├── PaywallView.swift        # Subscription gate (fullScreenCover)
│   │   ├── SettingsView.swift       # User preferences sheet
│   │   └── PremiumSelector.swift    # Reusable enum picker component
│   └── Widget/
│       └── HemlineWidget.swift      # WidgetKit extension (frizz status widget)
├── HemlineTests/
│   └── HemlineTests.swift           # Unit test stubs (XCTest)
└── HemlineUITests/
    ├── HemlineUITests.swift
    └── HemlineUITestsLaunchTests.swift
```

---

## Secrets & API Keys

**`Secrets.swift` is gitignored and must never be committed.**

The app expects a file at `Hemline/Secrets.swift` (not tracked) with this structure:

```swift
enum Secrets {
    static let openAIAPIKey = "sk-..."
    static let openWeatherAPIKey = "..."
    // static let revenueCatAPIKey = "..."  // Uncomment when RevenueCat is added
}
```

When setting up a new development environment, create this file manually with valid API keys. Without it, the project will not compile.

---

## Architecture & Patterns

### Singleton Services (all `static let shared`)
Every manager and service is a singleton accessed via `.shared`:
- `HemlineBrain.shared` – orchestrates data fetching; **the only object views should call for refresh logic**
- `HemlineUser.shared` – all user preferences via `@AppStorage`
- `OpenAIService.shared` – OpenAI HTTP client
- `WeatherService.shared` – OpenWeatherMap HTTP client
- `LocationService.shared` – CoreLocation async wrapper
- `NotificationManager.shared` – UNUserNotificationCenter wrapper
- `StoreKitManager.shared` – StoreKit 2 subscription state
- `MoodManager.shared` – mood entry persistence

### MVVM with ObservableObject
- Views observe `HemlineBrain` and `HemlineUser` via `@StateObject` / `@ObservedObject`
- No separate ViewModels exist; `HemlineBrain` serves as the ViewModel
- All UI state updates from async operations must be dispatched to the main thread with `DispatchQueue.main.async` (the codebase predates `@MainActor` in some managers)

### Data Flow
```
LocationService → HemlineBrain → WeatherService → OpenAIService
                                                ↓
                                         HemlineAdvice
                                                ↓
                                    ContentView → MainCardView
```

### Request Cancellation Pattern
`HemlineBrain.refreshData()` assigns a `UUID` to `currentRequestID` at the start of each call. After every `await`, the method checks `self.currentRequestID != requestID` and returns early if a newer request has superseded it. This prevents stale responses from overwriting fresh data.

### Caching Strategy
- **Weather**: Fetched data is JSON-encoded and saved to `Documents/weather_cache.json`. Cache is considered fresh for 1 hour (`timeSinceUpdate < 3600`).
- **Advice**: Saved to `Documents/advice_cache.json`. Regenerated when weather is stale, location changes, or user profile changes.
- **Unit conversion**: Performed client-side on cached data (`HemlineBrain.convertUnits(to:)`) to avoid unnecessary API calls when the user switches between °C and °F.

---

## Key Flows

### App Launch
1. `HemlineApp.init` registers the background task identifier `com.hemline.app.refresh`
2. `ContentView` shows a splash screen (typewriter + shimmer animation on "HEMLINE")
3. `StoreKitManager` checks subscription status; splash stays until `isSubscriptionLoaded == true`
4. After splash: show `OnboardingView` (if `hasCompletedOnboarding == false`), then `PaywallView` (if `!isSubscribed`), then main content
5. Main content triggers `brain.refreshData()` only if subscribed and no cached weather exists

### Data Refresh
Call `HemlineBrain.refreshData(forceRefresh:forceAdvice:)`:
- `forceRefresh: false` (default) – respects 1-hour weather cache and location threshold (>1000 m)
- `forceRefresh: true` – bypasses weather cache, re-fetches everything
- `forceAdvice: true` – keeps cached weather but generates new AI advice (used when user profile changes)

### Advice Generation (`OpenAIService`)
- Model: `gpt-4o-mini`, `temperature: 1.0`, `max_tokens: 500`, `response_format: json_object`
- Randomly selects one of 6 AI personas per call (e.g. "The Honest Bestie", "The Vogue Editor")
- Age-aware tone: Gen-Z slang (<25), millennial professional (25–39), sophisticated (40–59), warm/elegant (60+)
- Returns a structured JSON that maps to `HemlineAdvice`
- Request timeout: 5 seconds
- Previous in-flight task is cancelled before starting a new one

### Widget Updates
After each weather fetch, `HemlineBrain.updateWidgetData(weather:)`:
1. Calculates `frizzStatus`: `"Safe"` / `"Risky"` / `"Critical"` based on humidity and wind speed
2. Maps weather icon code to an SF Symbol name
3. Writes both values to `UserDefaults(suiteName: "group.com.hemline.app")`
4. Calls `WidgetCenter.shared.reloadAllTimelines()`

The widget reads from the same App Group suite and refreshes every hour.

### Notifications
Scheduled by `HemlineBrain.analyzeAndSchedule(weather:)` after every weather fetch:
- Reads `user.notificationFrequency` and `user.notificationStartTime`
- Generates up to 4 notification slots per day
- Content is composed locally from hourly forecast data (no OpenAI call)
- All pending notifications are cleared and rescheduled on each call

---

## User Data Model (`HemlineUser`)

All fields persisted with `@AppStorage`:

| Key | Type | Default | Purpose |
|---|---|---|---|
| `userSex` | `UserSex` | `.female` | AI persona targeting |
| `hairType` | `HairType` | `.straight` | Hair advice personalisation |
| `tempUnit` | `TemperatureUnit` | `.celsius` | Display unit |
| `hasCompletedOnboarding` | `Bool` | `false` | Onboarding gate |
| `userName` | `String` | `""` | Display name (optional) |
| `userAge` | `Int` | `25` | AI tone targeting |
| `notifFrequency` | `NotificationFrequency` | `.threeHours` | Notification cadence |
| `notifStartTime` | `Double` | `28800` (8 AM) | Start time in seconds from midnight |
| `lastLatitude` | `Double` | `40.7128` (NYC) | Last known location |
| `lastLongitude` | `Double` | `-74.0060` (NYC) | Last known location |
| `lastCity` | `String` | `"New York"` | Last known city name |
| `lastCountry` | `String` | `"USA"` | Last known country |
| `launchCount` | `Int` | `0` | App Store review prompt logic |
| `firstLaunchDate` | `Double` | `0.0` | App Store review prompt logic |
| `lastReviewRequestDate` | `Double` | `0.0` | App Store review prompt logic |

Default coordinates (40.7128, -74.0060) act as sentinels: the app knows to force-refresh when it detects these defaults.

---

## `HemlineAdvice` JSON Schema

The OpenAI response is decoded into:

```swift
struct HemlineAdvice: Codable {
    let hair_advice: String          // Required
    let outfit_advice: String        // Required
    let mood: String                 // Required: one of windy|rain|heat|cold|perfect|humid
    let compliment: String           // Required: ≤3 words title (e.g. "Thunder Queen")
    let hair_reasoning: String?      // Optional: why the hair advice works
    let outfit_reasoning: String?    // Optional: why the outfit advice works
    let pro_tip: String?             // Optional: ≤15-word actionable tip
    let daily_affirmation: String?   // Optional: ≤25-word daily affirmation
    let one_thing_today: String?     // Optional: ≤20-word micro-task
}
```

---

## Monetization

Product IDs (defined in `StoreKitManager`):
- `com.hemline.subscription.monthly` → "Monthly"
- `com.hemline.subscription.yearly` → "Yearly"

Subscription status gates the main content via a `fullScreenCover` in `ContentView`. The paywall is shown whenever `!storeKit.isSubscribed && user.hasCompletedOnboarding`.

**RevenueCat integration is stubbed but commented out.** To enable it, uncomment the `import RevenueCat` and `Purchases.configure(...)` lines in `HemlineApp.swift` and add the package dependency.

---

## App Groups & Entitlements

The App Group `group.com.hemline.app` is configured in `Hemline.entitlements` and is shared between the main app target and the widget extension. Always use `UserDefaults(suiteName: "group.com.hemline.app")` (not `UserDefaults.standard`) for any data that the widget must read.

---

## Background Task

- Identifier: `com.hemline.app.refresh`
- Registered in `HemlineApp.init`
- Declared in `Info.plist` under `BGTaskSchedulerPermittedIdentifiers`
- Scheduled to run hourly (`earliestBeginDate = now + 3600`) whenever the app enters background
- Handler calls `HemlineBrain.shared.refreshData()`

---

## UI Conventions

- **Fonts**: Use `PlayfairDisplay-Bold`, `PlayfairDisplay-Italic`, or `PlayfairDisplay-Regular` for display text. System fonts for body/caption.
- **Background**: Consistent `LinearGradient(colors: [Color.orange.opacity(0.3), Color.blue.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)` across all screens. Never deviate from this.
- **Cards**: Use `.background(.ultraThinMaterial)`, `.cornerRadius(25–30)`, `.shadow(color: Color.black.opacity(0.05–0.1), radius: 10–20, x: 0, y: 5–10)`.
- **Colour scheme**: Forced `.light` via `.preferredColorScheme(.light)` in `HemlineApp`. Do not add dark mode support without removing this override.
- **Buttons**: Primary CTAs use black fill + white text. Secondary/dismiss actions use gray text, no fill.
- **MARK comments**: Use `// MARK: - Section Name` to organise long files.

---

## Development Workflow

### Building
Open `Hemline.xcodeproj` in Xcode. There is no Swift Package Manager workspace — all dependencies (currently none beyond system frameworks) are managed via Xcode directly.

If RevenueCat is to be added, it must be added via **Xcode > File > Add Package Dependencies**, then the two commented lines in `HemlineApp.swift` and `OpenAIService.swift` should be uncommented.

### Secrets Setup
Create `Hemline/Secrets.swift` (see [Secrets section](#secrets--api-keys) above) before building.

### Running Tests
```
# From Xcode: Cmd+U
# From command line (requires Xcode toolchain):
xcodebuild test -scheme Hemline -destination 'platform=iOS Simulator,name=iPhone 16'
```
Tests are currently stubs; there are no meaningful assertions yet.

### Adding a New View
1. Create the file under `Hemline/Views/`
2. Follow the card/background convention described above
3. Inject dependencies via `@ObservedObject var user = HemlineUser.shared` or by passing values from the parent
4. Do not introduce new singleton classes; use existing ones

### Adding a New API Field to `HemlineAdvice`
1. Add the property as `Optional` to `HemlineAdvice.swift`
2. Update the OpenAI system prompt in `OpenAIService.swift` to instruct the model to include it
3. Render it in the appropriate view

### Changing User Preferences
All preferences live in `HemlineUser`. Add new `@AppStorage` properties there. If a preference should trigger a data refresh, handle the `.onChange` in `ContentView` (see existing `user.unit` handler as a pattern).

---

## Important Constraints

- **Never commit `Secrets.swift`** – it is in `.gitignore`. If you see it staged, remove it.
- **Never commit `*.storekit`** files – also gitignored (contain sandbox credentials).
- **Maintain the singleton pattern** – do not instantiate services or managers as non-singletons in views.
- **All main-thread UI updates from async code** must go through `DispatchQueue.main.async { }` or be in `@MainActor` contexts. `StoreKitManager` is already `@MainActor`; the other managers are not.
- **Weather cache unit tracking**: `HemlineBrain.dataUnit` tracks the unit of the currently loaded `currentWeather`. If you add temperature-related fields, ensure they are converted in `HemlineBrain.convertUnits(to:)`.
- **Location defaults as sentinels**: The NYC coordinates (40.7128, -74.0060) are used to detect "no real location yet". Do not change these defaults without updating the `isUsingDefaults` check in `HemlineBrain.refreshData()` and the `isUsingDefaultLocation` computed property in `ContentView`.
- **Notification limit**: A maximum of 4 notifications per day are scheduled. Do not increase this without considering iOS system limits (64 pending notifications total across all apps).
- **App Store review prompt**: Triggered after ≥3 launches, ≥3 days since first launch, and ≥120 days since last request. Logic is in `HemlineUser.shouldRequestReview`.
