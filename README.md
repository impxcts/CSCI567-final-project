# StudySpot

[![CI](https://github.com/impxcts/CSCI567-final-project/actions/workflows/ci.yml/badge.svg)](https://github.com/impxcts/CSCI567-final-project/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Firebase](https://img.shields.io/badge/Firebase-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)

Find study groups that are actually happening on the Chico State campus.

Ever wanted to study with people in your class but had no idea if anyone was meeting today? Or showed up to a "study group" and nobody was there? StudySpot shows you study groups happening near you, and lets organizers prove their group is really meeting by checking in with a photo from the spot.

Built by Jesse Ortiz for CSCI 567 at California State University, Chico. StudySpot is open source under the [MIT License](LICENSE).

## How it works

1. **Post a group.** Pick your class, a spot on campus (like a floor of Meriam Library or the BMU), and a time.
2. **Find a group.** Filter the feed to your classes and sort it by how close each group is.
3. **Ask to join.** Send a request. The organizer accepts or declines it.
4. **Check in.** When the session starts, the organizer takes a photo at the spot. The app checks their location first, so everyone knows the group is real.

## Features

- **Accounts:** sign up with your @csuchico.edu email and a unique username, log in with your email, reset your password, and keep a list of your classes. Your username is the only name anyone else sees, and your Account page shows your account ID.
- **Live feed:** new posts, joins and check-ins show up instantly. Filter to your classes, sort by soonest or nearest.
- **Posting:** class, topic, campus spot, date, time and notes, with quick picks from your classes and "Use the spot I'm closest to".
- **Joining:** request, cancel, or leave. Organizers accept or decline.
- **Check-ins:** the organizer must be within 150 m (about 490 ft) of the spot, with a GPS reading that's accurate to 200 m and less than 2 minutes old, between 15 minutes before the start and 3 hours after, and take a photo. Each group can only be checked in once.
- **Google Maps:** a pin and walking directions for every spot, with no API key.
- **Security:** Firestore rules repeat every important check on the server.
- **Privacy:** check-ins store how far the organizer was from the spot, not their exact coordinates.

## How the code is organized

StudySpot follows [Flutter's recommended app architecture](https://docs.flutter.dev/app-architecture): views, view models, repositories and services.

```
Screen (view)      Draws the screen, forwards taps. No logic, no Firebase.
   |
View model         Holds the screen's state and actions (as commands).
   |
Repository         What the app uses. Returns typed models and Result, never throws.
   |
Service            Talks to one outside thing: Firebase Auth, Firestore, GPS, camera, Maps.
```

UI code is grouped by feature, because each feature has one screen and one view model. Data code is grouped by type, because one repository is shared by many screens. See [ARCHITECTURE.md](ARCHITECTURE.md) for the full walkthrough.

```
lib/
  main.dart                  Firebase, Provider and the router
  config/dependencies.dart   Every service and repository, created once
  routing/                   go_router routes; sends people to login or to
                             "pick a username" when needed
  domain/                    Plain Dart models and check-in rules (no Firebase)
  data/services/             Firebase Auth, Firestore, GPS, camera, Maps
  data/repositories/         Auth, profile, groups, join requests, check-ins,
                             campus spots, location, maps
  ui/core/                   Theme, shared widgets, formatters, messages
  ui/auth/                   Login, sign up, pick a username
  ui/account/                Your username, email and account ID
  ui/feed/                   The feed
  ui/create_group/           Posting a group
  ui/group_details/          Group page, joining, organizer tools
  ui/check_in/               Location check, photo, check in
  ui/my_classes/             Your classes
  utils/                     Result, Command, AppException, geo, validators
test/
  fakes/                     In-memory repositories for testing
  utils/ domain/ data/ ui/   65 tests, none of which need Firebase
```

## Built with

Flutter (Dart), Firebase Authentication, Cloud Firestore, provider, go_router, geolocator, image_picker and url_launcher.

Check-in photos are compressed and stored in Firestore instead of Firebase Storage, which keeps the project on Firebase's free Spark plan.

## Running it yourself

You'll need [Flutter](https://docs.flutter.dev/get-started/install) 3.35 or newer.

### Quick start (uses the project's existing Firebase setup)

The repo already includes `lib/firebase_options.dart` and the `web/` folder, so it runs as is against the StudySpot Firebase project:

```bash
git clone https://github.com/impxcts/CSCI567-final-project.git
cd CSCI567-final-project
flutter pub get
flutter test
flutter run -d chrome
```

Sign up with your @csuchico.edu email, a username and a password to get started. Other email addresses are refused, both in the app and by the Firestore rules. This uses the shared demo project, so please don't post anything personal. If you're building on StudySpot, set up your own Firebase project (below).

### Using your own Firebase project instead

You'll also need the [Firebase CLI](https://firebase.google.com/docs/cli).

1. In the [Firebase console](https://console.firebase.google.com/), create a project and turn on **Authentication** (Email/Password) and **Firestore Database**. To use StudySpot for a different school, change `schoolDomain` in `lib/utils/validators.dart` and the matching domain in `firestore.rules`.
2. Point the app at it. This replaces `lib/firebase_options.dart`:
   ```bash
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure --platforms=android,web
   ```
   If it asks for an Android application id, use `com.example.studyspot`.
3. Copy `firestore.rules` into Firestore's **Rules** tab and click **Publish**. Do this again whenever the file changes.

### Building for Android or iOS

Only the `web/` folder is committed. To build for phones, generate the other platform folders first (your `lib/` code stays put):

```bash
flutter create . --project-name studyspot --platforms android,ios
```

This also adds Flutter's template `test/widget_test.dart`, which tests a `MyApp` class this app doesn't have. Delete it. Then add the phone permissions below.

### Phone permissions

Chrome asks for location on its own. Phones need these added once.

**Android:** in `android/app/src/main/AndroidManifest.xml`, above the `<application` tag:

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

**iOS:** in `ios/Runner/Info.plist`, inside the main `<dict>`:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>StudySpot uses your location to sort nearby groups and verify check-ins.</string>
<key>NSCameraUsageDescription</key>
<string>StudySpot uses the camera for check-in photos.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>StudySpot uses your photos for check-in pictures.</string>
```

### Testing check-ins away from campus

Pretend to be at Meriam Library (`39.728066, -121.846302`):

- **Chrome:** open DevTools, press Cmd+Shift+P (Ctrl+Shift+P on Windows), type "Sensors", and set a custom location.
- **Android emulator:** the three dots on the toolbar, then **Location**.
- **iOS Simulator:** **Features**, then **Location**, then **Custom Location**.

Post a group that starts within 15 minutes so the check-in window is open. On a computer, "Take photo" opens a file picker.

### Continuous integration

`.github/workflows/ci.yml` runs on every push to `main` and on pull requests: formatting, `flutter analyze`, `flutter test`, and a web build. Run `dart format lib test` before committing so the formatting step passes.

### If something goes wrong

- **"The database said no"**: publish the latest `firestore.rules` and make sure you're logged in.
- **Package version errors**: run `flutter pub upgrade`, or `flutter pub add` the package named in the error.
- **Error about `initialValue`**: your Flutter is older than 3.35. Run `flutter upgrade`, or change it to `value` in `create_group_screen.dart`.
- **Location never loads in Chrome**: click the icon left of the address bar and allow location.
- **"Your GPS is only accurate to about..."**: laptops often guess location from Wi-Fi. Use a phone, or set a location in Chrome's Sensors panel.
- **"The name 'MyApp' isn't a class"**: that's Flutter's template test from `flutter create`. Delete `test/widget_test.dart`.
- **"Target of URI doesn't exist: 'firebase_options.dart'"**: run `flutterfire configure` (see above), then commit the file.
- **`flutterfire: command not found`**: run `dart pub global activate flutterfire_cli`, then add `export PATH="$PATH:$HOME/.pub-cache/bin"` to `~/.zshrc` and open a new terminal.
- **`firebase: command not found`**: run `npm install -g firebase-tools`, then `firebase login`.
- **Notices that `package:flutter/material.dart` is deprecated**: since Flutter 3.47, Material lives in its own package. These are only notices; the app still runs. To switch, run `flutter pub add material_ui`, then `dart fix --apply`.

## How the data is stored

- **`users/{userId}`**: username, classes, sign-up time. Private: only you can read your own profile. Emails and real names are never stored in Firestore. The document ID is the account ID shown on the Account page.
- **`usernames/{username}`**: which account owns each username. One document per name, so no two people can have the same one, and the rules make sure the name shown on groups and join requests is always the poster's real username.
- **`study_groups/{groupId}`**: class, title, details, spot name and coordinates, start time, organizer, members, status (`scheduled`, `active`, `ended`), check-in id.
- **`study_groups/{groupId}/join_requests/{userId}`**: username and `pending`, `accepted` or `declined`.
- **`study_groups/{groupId}/check_ins/{checkInId}`**: the photo (a small compressed JPEG), distance from the spot, GPS accuracy, time.

## Campus coordinates

Meriam Library and the BMU use published coordinates. The other spots were measured from the official campus map, lined up using Meriam Library and Bidwell Mansion; two landmarks checked the same way came out within about 20 to 30 m. They live in `lib/data/repositories/campus_location_repository.dart`.

## References

- [Flutter app architecture guide](https://docs.flutter.dev/app-architecture/guide)
- [Flutter architecture case study](https://docs.flutter.dev/app-architecture/case-study)
- [Add Firebase to a Flutter app](https://firebase.google.com/docs/flutter/setup)
- [Firestore security rules](https://firebase.google.com/docs/firestore/security/get-started)
- [provider](https://pub.dev/packages/provider), [go_router](https://pub.dev/packages/go_router), [geolocator](https://pub.dev/packages/geolocator), [image_picker](https://pub.dev/packages/image_picker), [url_launcher](https://pub.dev/packages/url_launcher)
- [Meriam Library and BMU coordinates (LocalWiki Chico)](https://localwiki.org/chico/Meriam_Library)
- [Bidwell Mansion coordinates (Wikipedia)](https://en.wikipedia.org/wiki/Bidwell_Mansion_State_Historic_Park)

I used Claude Opus to help prototype and restructure this project. Every prompt, the full response, and notes on what I kept or changed are in the [`ai-usage/`](ai-usage/) folder.

## What's next

- Move check-in verification to Cloud Functions and photos to Cloud Storage (both need Firebase's paid Blaze plan)
- Push notifications for join requests and "meeting now"
- Firebase App Check and automated security rules tests with the Emulator Suite
- A "Happening now" section and a "My groups" tab

## Contributing

StudySpot is open source, and suggestions are welcome.

- Found a bug or have an idea? [Open an issue](https://github.com/impxcts/CSCI567-final-project/issues).
- Want to change something? Fork the repo, make your change on a new branch, and open a pull request. Please run `dart format lib test`, `flutter analyze` and `flutter test` first.
- New features should follow the same structure as the rest of the app. [ARCHITECTURE.md](ARCHITECTURE.md) walks through how to add one.
- Use your own Firebase project for development (see "Using your own Firebase project instead").

## License

StudySpot is released under the [MIT License](LICENSE). You're free to use, change and share the code, including in your own projects, as long as you keep the copyright and license notice.

Copyright (c) 2026 Jesse Ortiz

