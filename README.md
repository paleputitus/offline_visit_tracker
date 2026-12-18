# Offline Visit Tracker

A Flutter mobile application for logging shop visits without an internet connection. Visits are saved on the device and synchronized through a local fake API when internet access is available.

## Requirements

- Flutter and Dart. The project was developed with Flutter 3.50.1 and Dart 3.14.0.
- Android Studio with an Android SDK and emulator, or a physical Android device.
- For iOS, macOS with Xcode and an iOS simulator or signed physical device. Install CocoaPods if required by your Flutter setup.

## Setup and run

1. Open a terminal in the project folder.
2. Check the Flutter installation and connected devices.

   ```bash
   flutter doctor
   flutter devices
   ```

3. Install dependencies and start the app.

   ```bash
   flutter pub get
   flutter run
   ```

   To select a particular device, use `flutter run -d <device-id>`.

## Using the app

- **Today's Visits** shows visits created on the current local calendar day, newest first. Each card shows its outcome, notes, and Pending or Synced status.
- Tap **Log a Visit**, enter a shop name, select an outcome, and optionally add notes. Saving writes the visit to SQLite immediately.
- The connection indicator reports internet reachability. The pending count includes visits from earlier days, which remain eligible for sync.
- When connected, pending visits are retried automatically. **Retry sync** also requests an immediate attempt. For demonstration, the fake API fails the first attempt for each visit, then accepts a retry.
- Close and reopen the app to verify that saved visits remain available. Turn internet access off, log a visit, and restore access to observe automatic synchronization. Internet reachability checks may take several seconds.

## Storage and synchronization

SQLite stores each visit with a UUID, creation time, status, failure count, and next retry time. New visits start as Pending. A successful fake API call changes the local status to Synced. Failures retain the visit and schedule an exponential delay starting at five seconds, capped at five minutes.

The controller permits only one synchronization run at a time. The fake server stores a receipt keyed by visit ID in SQLite. Repeated sends of an accepted ID succeed without creating another receipt, including after a restart or a failure to update the local status. A real backend would need to enforce the same idempotency rule on the server.

The fake API is entirely local and does not upload visit data. The internet checker makes reachability requests to its default external endpoints. Synchronization runs while the app is active and resumes when the app opens or returns to the foreground. The app does not register background jobs.

## Project structure

```text
lib/
  main.dart                       App startup, theme, and lifecycle
  models/visit.dart               Visit data and SQLite conversion
  data/visit_database.dart        SQLite schema and connection
  data/visit_repository.dart      Visit storage operations
  data/sync_service.dart          Sync interface and idempotent fake API
  data/internet_monitor.dart      Internet reachability stream
  controllers/visit_controller.dart
                                  Screen state, retries, and sync coordination
  screens/                        Today's Visits and Log a Visit
  widgets/visit_card.dart         Visit display
test/                             Storage, controller, and form tests
```

## Validation

```bash
flutter analyze
```

```bash
flutter test
```

Storage tests use SQLite through `sqflite_common_ffi` on the development machine. They cover persistence and duplicate receipts. Controller tests cover offline saving, reconnection, backoff, overlapping sync requests, and date filtering. The widget test covers form validation and saving.

To format Dart files, run `dart format lib test`.

## Future Improvements

- Integrate a real backend API.
- Add user authentication.
- Add background synchronization.
- Add photo attachments for shop visits.
- Expand automated testing.
