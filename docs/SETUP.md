# AltComms — Developer Setup Guide

## Prerequisites

| Tool | Version | Notes |
|------|---------|-------|
| Flutter | 3.41.4+ | `flutter --version` |
| Dart | 3.11.1+ | Included with Flutter |
| Android Studio / Xcode | Latest | For mobile targets |
| VS Code | Any | Recommended IDE |

## Quick Start

```bash
# 1. Clone / navigate to project
cd altcomms

# 2. Install dependencies
flutter pub get

# 3. Run (choose a target)
flutter run -d android
flutter run -d ios
flutter run -d windows
flutter run -d chrome          # Web (TTS uses Web Speech API)
```

## Platform Notes

### Android
- Min SDK: 21 (Android 5.0)
- TTS: Uses system TTS engine (Google TTS recommended)
- `android/app/src/main/AndroidManifest.xml` — no extra permissions needed for offline use

### iOS / iPadOS  
- Min target: iOS 16.0
- TTS: AVSpeechSynthesizer (offline, built in)
- Add to `ios/Runner/Info.plist` if using camera/gallery for symbol images:
  ```xml
  <key>NSCameraUsageDescription</key>
  <string>Take photos to use as AAC symbols</string>
  <key>NSPhotoLibraryUsageDescription</key>
  <string>Choose photos to use as AAC symbols</string>
  ```

### Windows
- Requires [NuGet CLI](https://www.nuget.org/downloads) in PATH for `flutter_tts`
- After installing NuGet: `flutter build windows --debug`

### Web
- TTS uses Web Speech API (browser must support it)
- SQLite replaced by IndexedDB via `sqflite_common_ffi_web` (add in v1.1)
- Currently builds but DB is in-memory on web

### macOS
```bash
flutter build macos --debug
```

### Linux
```bash
sudo apt-get install libsecret-1-dev libjsoncpp-dev
flutter build linux --debug
```

## Project Structure

```
lib/
├── core/
│   ├── constants/          # App-wide constants, route names
│   ├── database/           # SQLite schema + DAOs (profiles, boards, symbols)
│   ├── errors/             # Failure sealed classes
│   ├── router/             # GoRouter config + redirect logic
│   ├── storage/            # SharedPreferences wrapper
│   ├── theme/              # Colors, typography, spacing, 4 themes
│   └── utils/              # Logger, haptics
├── features/
│   ├── boards/             # Board & symbol CRUD, grid widget, provider
│   ├── communication/      # Message bar, breadcrumb, main screen
│   ├── onboarding/         # 3-page first-run wizard
│   ├── profiles/           # Profile CRUD, selection, editor
│   ├── settings/           # All settings (theme, TTS, a11y)
│   └── tts/                # flutter_tts wrapper, voice settings
└── shared/
    └── presentation/widgets/   # LoadingIndicator, ErrorView, EmptyState
```

## Key Files

| File | Purpose |
|------|---------|
| `lib/main.dart` | Entry point — bootstrap + ProviderScope |
| `lib/bootstrap.dart` | Async init (DB, prefs, TTS) |
| `lib/app.dart` | Root MaterialApp.router with theme + i18n |
| `lib/core/database/app_database.dart` | SQLite singleton + migrations |
| `lib/core/router/app_router.dart` | All routes + redirect guard |
| `lib/features/boards/data/repositories/board_seeder.dart` | Seeds default vocabulary |
| `lib/features/communication/presentation/pages/communication_page.dart` | Main AAC screen |

## Adding a New Feature

1. Create `lib/features/<name>/` with `domain/`, `data/`, `presentation/` subdirectories
2. Define domain entities in `domain/entities/`
3. Add DB table in `app_database.dart` → `_onCreate` (bump `kDbVersion`)
4. Add DAO in `core/database/daos/`
5. Implement repository in `data/repositories/`
6. Add Riverpod providers in `presentation/providers/`
7. Build pages/widgets in `presentation/pages/` and `presentation/widgets/`
8. Register routes in `core/router/app_router.dart`

## Database Migrations

Bump `kDbVersion` in `core/constants/app_constants.dart` and add migration in `_onUpgrade`:

```dart
Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
  if (oldVersion < 2) {
    await db.execute('ALTER TABLE profiles ADD COLUMN theme_override TEXT');
  }
  // Add further version gates below
}
```

## Adding OpenDyslexic Font

1. Download from https://opendyslexic.org/
2. Place `OpenDyslexic-Regular.otf`, `OpenDyslexic-Bold.otf`, `OpenDyslexic-Italic.otf` in `assets/fonts/`
3. Un-comment the `fonts:` block in `pubspec.yaml`
4. The dyslexia font toggle in Settings will then work

## Running Tests

```bash
# Unit + widget tests
flutter test

# Single test file
flutter test test/features/boards/board_repository_test.dart

# With coverage
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
```

## v1.1 Roadmap

- [ ] Visual schedule viewer
- [ ] Usage analytics dashboard  
- [ ] Board drag-and-drop editor
- [ ] Symbol library search + import
- [ ] Quick phrases management page
- [ ] Backup/restore (ZIP export)
- [ ] Emotion wheel board
- [ ] Calm mode (reduced visual stimulation)
- [ ] Web SQLite (sqflite_common_ffi_web)

## v1.2 Roadmap

- [ ] On-device phrase prediction (tflite)
- [ ] SLP goal tracking
- [ ] Social stories viewer
- [ ] Partner display mode
- [ ] OBF (Open Board Format) import/export
