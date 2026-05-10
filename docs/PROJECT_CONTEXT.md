# Hemline Project Context

This document summarizes the current product, architecture, release state, and key flows so future AI/code sessions can continue with the right assumptions.

## Product Summary

Hemline is a weather-aware styling app. It uses the user's location, current weather, humidity, wind, temperature unit, hair type, age, and profile settings to generate practical hair and outfit advice. The app is positioned around avoiding weather-related style problems such as frizz, sweat, cold, wind, and rain while still looking polished.

The app includes onboarding, subscription gating, weather refreshes, AI styling advice, notification scheduling, a widget status, app review prompts, and settings for identity, hair type, age, temperature unit, notification frequency, and first alert time.

## Current Release State

- App version: `1.2`
- Build number: `2`
- Minimum iOS deployment target: `18.5`
- Bundle identifier: `com.pixelsbysaurav.Hemline`
- App group entitlement: `group.com.pixelsbysaurav.Hemline`
- Background refresh task identifier: `com.pixelsbysaurav.Hemline.refresh`
- StoreKit product IDs:
  - `com.hemline.subscription.monthly`
  - `com.hemline.subscription.yearly`
- Local StoreKit config: `Hemline.storekit`

The project may build with a newer installed Xcode SDK such as iOS 26.x, but the deployment target controls device availability. Current App Store availability should be iOS `18.5+`.

## Important Local Secret Handling

API keys are stored in the ignored local file:

```text
Hemline/Resources/Secrets.swift
```

This file must exist locally when archiving. It is intentionally ignored by git and should not be committed.

Current code reads:

- `Secrets.openWeatherAPIKey`
- `Secrets.openAIAPIKey`
- `Secrets.revenueCatAPIKey`

RevenueCat is currently commented out and not used by the active paywall flow.

## Main App Flow

1. `HemlineApp` starts and registers a background app refresh task.
2. `ContentView` shows a splash screen while StoreKit loads subscription status.
3. If onboarding is incomplete, `OnboardingView` collects basic user settings and asks for location/notification permission.
4. If onboarding is complete but the user is not subscribed, `PaywallView` is shown full screen.
5. If subscribed, the app fetches location and weather through `HemlineBrain`.
6. Fresh weather triggers OpenAI styling advice, widget data updates, and notification scheduling.
7. Cached weather/advice are stored in app documents for faster startup.

## Weather And AI Advice

Core manager: `Hemline/Managers/HemlineBrain.swift`

Services:

- `WeatherService` fetches OpenWeather One Call weather and reverse geocoding.
- `OpenAIService` calls OpenAI chat completions and expects JSON matching `HemlineAdvice`.
- `LocationService` asks for when-in-use location and returns coordinates.

The app refreshes weather when forced, when cached data is stale, when location changes significantly, or when defaults are still being used. Advice is refreshed when weather changes or user styling inputs change.

## Subscription Flow

Core manager: `Hemline/Managers/StoreKitManager.swift`

The app uses Apple StoreKit in-app purchases, not Apple Pay. Access is controlled by `StoreKitManager.isSubscribed`.

Key behavior:

- On launch, the manager checks `Transaction.currentEntitlements`.
- On verified transaction updates, it finishes the transaction and refreshes entitlements.
- When the app becomes active, subscription status is refreshed again.
- Only Hemline's monthly/yearly product IDs can unlock access.
- Expired or revoked entitlements do not unlock access.
- Restore purchases calls `AppStore.sync()` and then refreshes entitlements.

Expected reinstall behavior:

- Real App Store users should regain access after reinstall if the same Apple ID still has an active entitlement.
- Simulator StoreKit state is local/test-specific, so reinstall may show the paywall until a test purchase or restore is run.
- If a user cancels a subscription, Apple normally keeps the entitlement active until the paid/trial period expires. The app should block access after expiration, not immediately at cancellation time.

## Notification Flow

Notification settings live in `HemlineUser`:

- Default frequency: every 3 hours
- Options: every 1 hour, every 3 hours, every 6 hours, once a day, never
- Default first alert: 8:00 AM

Scheduling lives in `HemlineBrain.analyzeAndSchedule(weather:)` and `NotificationManager`.

Current behavior:

- Pending notifications are cleared before rescheduling.
- Notifications are not scheduled when frequency is `Never`.
- Notifications are only scheduled if authorization is granted/provisional.
- Slots are generated for today and tomorrow.
- Scheduling is capped at 4 notifications per day.
- The nearest hourly forecast is used for notification content, so half-hour alert times still work.
- Wind thresholds respect units:
  - metric/Celsius: about `6.7 m/s`
  - imperial/Fahrenheit: `15 mph`

Notification scheduling currently happens when fresh weather is fetched or when settings force a weather refresh.

## Widget Flow

Widget data is written by `HemlineBrain.updateWidgetData(weather:)` into shared app group user defaults:

```text
group.com.pixelsbysaurav.Hemline
```

The widget reads:

- `frizzStatus`
- `weatherIcon`

The app then calls `WidgetCenter.shared.reloadAllTimelines()`.

## Background Refresh

`HemlineApp` registers a `BGAppRefreshTask` using:

```text
com.pixelsbysaurav.Hemline.refresh
```

`Info.plist` includes this ID in `BGTaskSchedulerPermittedIdentifiers` and uses `fetch` in `UIBackgroundModes`.

The background task calls `HemlineBrain.shared.refreshData()` and schedules the next refresh roughly one hour later. Background refresh is opportunistic; iOS decides when and whether to run it.

## Privacy And App Store Metadata

The app includes `Hemline/PrivacyInfo.xcprivacy`.

Declared required-reason APIs:

- `NSPrivacyAccessedAPICategoryUserDefaults`
- `NSPrivacyAccessedAPICategoryFileTimestamp`

The app uses location, weather APIs, OpenAI, notifications, StoreKit, and local cache files. App Store Connect privacy answers should reflect location use and any data sent to external services for weather and AI advice.

## App Store Deployment Notes

To archive:

1. Open `Hemline.xcodeproj`.
2. Select `Any iOS Device`.
3. Ensure `Hemline/Resources/Secrets.swift` exists locally.
4. `Product` -> `Archive`.
5. Upload through Organizer.

For App Store Connect:

- Use version `1.2`.
- Attach build `2`.
- Suggested What's New:

```text
Improved iOS 18.5 support, notification scheduling reliability, subscription restore handling, widget data sharing, and App Store privacy metadata.
```

## Known Non-Blocking Warnings

Swift typechecking currently passes for `arm64-apple-ios18.5`, but emits existing Sendable warnings in `HemlineBrain` around `DispatchQueue.main.async` closures capturing `self`. These are not currently blocking, but a future cleanup could mark the relevant classes `@MainActor` or refactor state updates to structured concurrency.

## Recent Hardening Changes

- Centralized app group/background task identifiers in `AppIdentifiers.swift`.
- Aligned widget shared defaults with entitlements.
- Added privacy manifest.
- Changed deployment target to iOS `18.5`.
- Bumped version/build to `1.2 (2)`.
- Fixed notification scheduling edge cases and permission checks.
- Hardened StoreKit entitlement refresh and expiration checks.
- Made background task registration use a safe cast.
- Gated debug logs out of release builds.
