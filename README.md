# PennyWise

A Flutter personal-expense tracker.

## Project layout

- `lib/main.dart` — application entry point and shared Dart library.
- `lib/src/` — focused library parts for core data, UI helpers, authentication,
  transaction screens, and reports/profile screens.
- `android/` — Android Gradle project and native Android configuration.
- `test/` — widget, authentication, account-isolation, and migration tests.
- `pubspec.yaml` — Flutter/Dart dependencies and app metadata.

The Dart part files remain in the `main.dart` library so screens can share
private helpers and state without changing the app's public API.

## Run the app

Install Flutter and the Android SDK, then run these commands from the project
root:

```shell
flutter pub get
flutter run
```

## Build an Android APK

```shell
flutter build apk --release
```

The APK will be written to
`build/app/outputs/flutter-apk/app-release.apk`.

The generated Android application ID is `com.example.pennywise`. Replace the
placeholder with an ID owned by your app before publishing it.

## Local accounts and data

On first launch, choose **Log in** or **Sign up** from the welcome screen.
Accounts and transactions are stored on this device in a local SQLite database;
there is no online account, sync, or email password recovery. Passwords are
stored as salted hashes, but transaction and settings data is not encrypted.
New passwords must be at least eight characters and include an uppercase
letter, a lowercase letter, a number, and a symbol. Existing accounts can
continue using their current passwords.

The first local account keeps and adopts any transactions saved by an earlier
version of the app. Clearing app data or uninstalling the app removes the local
accounts and their data.

Amounts are stored as integer centavos. Amounts entered in the app must be
positive and use no more than two decimal places. Existing database amounts are
migrated and rounded to the nearest centavo. The database migration is covered
by the test suite; failed financial-data saves show an error instead of
pretending the change succeeded.

## Spending plans

Set a daily, weekly, or monthly spending limit from Profile, then optionally
assign portions of it to expense categories. The plan compares the limit with
expenses you record for the current period; it does not block purchases or
create transactions. Weekly periods run Monday through Sunday. Monthly plans
also set the existing monthly budget shown on the dashboard.

## Recurring reminders

Create weekly or monthly bill/income reminders from Profile. They are reminders
only; the app does not automatically add a transaction. Notifications are
opt-in and require Android notification permission. Monthly reminders use days
1–28 so they can recur in every month. Android may deliver inexact scheduled
reminders later than the selected time, depending on device power settings.

## Accessibility and appearance

The app follows the device's text-size setting, and expense filters and profile
stats reflow at larger sizes. Enable Android's **Remove animations** setting to
skip decorative motion; transitions are also kept brief during normal use.
Buttons use a consistent high-contrast palette and larger minimum tap targets.
The Android launcher uses the same purple wallet-and-coin mark as the in-app
logo, including an adaptive icon on supported Android versions.
