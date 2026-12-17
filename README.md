# Field Visit Logger

An offline-first Flutter mobile app for field agents to log shop visits when mobile signal is unreliable. Visits are saved locally first and synced automatically in the background with retry on failure.

## What Was Implemented

- **Two Screens**
  - **Today's Visits** (`lib/ui/today_screen.dart`): Displays visits logged today, a banner for unsynced items, per-visit sync status (`Synced`, `Syncing…`, `Not synced`, `Failed – will retry`), pull-to-refresh, and a manual **Sync now** button.
  - **Log Visit** (`lib/ui/log_visit_screen.dart`): Form with shop name (required), outcome (`Sale`, `Follow-up`, `Not interested`, `Shop closed`), optional note, and optional shop-front photo.
- **Offline-First Persistence** (`lib/data/visit_repository.dart`)
  - Uses `sqflite` (SQLite) so every visit is written to local storage before any network sync is attempted and survives app restarts.
  - Recovers any stale `syncing` records back to `pending` on app startup.
- **Sync & Retry Logic** (`lib/sync/sync_service.dart`, `lib/sync/visit_api.dart`)
  - Syncs to `FakeVisitApi`, which simulates network latency and a 50% failure rate, and deduplicates requests by client-generated UUID.
  - Retries failed syncs using capped exponential backoff (starting at 2s, doubling per attempt, capped at 5 minutes).
  - Automatically triggers sync after saving a visit, on app startup/resume, and when network connectivity returns (`connectivity_plus`), or manually via **Sync now**.
- **State Management** (`lib/state/visit_provider.dart`)
  - Uses `provider` (`ChangeNotifier`) to coordinate UI state, lifecycle events, and sync triggers.
- **Stretch Features**
  - **Shop-front photo**: Captures a photo via `image_picker` and copies it to app documents storage.
  - **Unit tests** (`test/sync_service_test.dart`): Covers sync success, failure and backoff scheduling, capped exponential backoff, forced manual sync, and startup recovery of stale `syncing` visits.

## Project Structure

```text
lib/
├── main.dart
├── models/visit.dart
├── data/visit_repository.dart
├── sync/
│   ├── visit_api.dart
│   └── sync_service.dart
├── state/visit_provider.dart
└── ui/
    ├── today_screen.dart
    └── log_visit_screen.dart
test/
└── sync_service_test.dart
```

## How to Run

### Prerequisites
- Flutter SDK (tested with Flutter 3.50.3 / Dart 3.14.3; optionally via [FVM](https://fvm.app/))
- **Windows:** Enable Developer Mode (`start ms-settings:developers`) so Flutter plugins can create symlinks.
- **iOS (if running on iOS):** Add `NSCameraUsageDescription` to `ios/Runner/Info.plist` for the shop-front camera feature.

### Commands

Run with `flutter` (or `fvm flutter` if using FVM):

```bash
# Install dependencies
flutter pub get
# fvm flutter pub get

# Run on a connected device or emulator
flutter run
# fvm flutter run

# Run static analysis
flutter analyze
# fvm flutter analyze

# Run unit tests
flutter test
# fvm flutter test
```
