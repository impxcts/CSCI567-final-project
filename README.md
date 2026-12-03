# StudySpot

Find study groups that are actually happening on the Chico State campus.

Ever wanted to study with people in your class but had no idea if anyone was meeting today? Or showed up to a "study group" and nobody was there? StudySpot is a mobile app that shows you study groups happening near you, and lets organizers prove their group is really meeting by checking in with a photo from the spot.

Built by Jesse Ortiz for CSCI 567.

## How it works

1. **Post a group.** Pick your class, a spot on campus (like a floor of Meriam Library or the BMU), and a time.
2. **Find a group.** Filter the feed to your classes and sort it by how close each group is to you.
3. **Ask to join.** Send a request. The organizer accepts or declines it.
4. **Check in.** When the session starts, the organizer takes a photo at the meeting spot. The app checks their location first, so everyone else knows the group is real.

## What's built

**Accounts**
- Sign up, log in, log out, and reset your password
- A "My classes" list on your profile

**The feed**
- Live list of upcoming groups (new posts, joins and check-ins show up without refreshing)
- "My classes" filter
- Sort by soonest or by nearest, using your phone's location
- Labels for groups that are meeting now, groups you're hosting, and groups you're in

**Posting**
- Class, topic, campus spot, date, time, and optional notes
- Quick picks from your classes
- "Use the spot I'm closest to" picks a campus spot based on your location

**Joining**
- Request to join, cancel a request, or leave a group
- Organizers see pending requests and accept or decline them

**Maps**
- "Open in Google Maps" and walking "Directions" buttons on every group
- "View on Google Maps" when picking a spot, to double-check where it is

**Check-ins**
- Opens 15 minutes before the start time and closes 3 hours after
- The organizer has to be within 150 m (about 490 ft) of the posted spot
- A photo is required, and it shows up on the group for everyone
- The organizer can end the session when it's over

**Security**
- Firestore rules repeat the important checks on the server: you can only post as yourself, only organizers can accept requests or check in, check-ins must be near the spot and inside the time window, and a group can't be marked "meeting now" without a real check-in.

## Built with

- **Flutter** (Dart) for the app
- **Firebase Authentication** for accounts
- **Cloud Firestore** for the database, live updates, and check-in photos
- **geolocator** for GPS
- **image_picker** for the camera
- **url_launcher** for opening Google Maps (no API key needed)

Check-in photos are compressed and stored in Firestore instead of Firebase Storage. That keeps the project on Firebase's free Spark plan.

## Running it yourself

You'll need [Flutter](https://docs.flutter.dev/get-started/install), the [Firebase CLI](https://firebase.google.com/docs/cli), and your own Firebase project.

1. Clone the repo and open the folder.
2. Generate the platform folders (your `lib/` code stays put):
   ```bash
   flutter create . --project-name studyspot --platforms android,ios,web
   ```
3. Add the location, camera, and maps packages:
   ```bash
   flutter pub add geolocator image_picker url_launcher
   ```
4. In the [Firebase console](https://console.firebase.google.com/), create a project and turn on:
   - **Authentication**, with the Email/Password sign-in method
   - **Firestore Database**
5. Connect the app to your Firebase project. This creates `lib/firebase_options.dart`:
   ```bash
   firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure --platforms=android,web
   ```
   Add `ios` to that list once you have Xcode and CocoaPods installed.
6. Copy everything in `firestore.rules` into Firestore's **Rules** tab and click **Publish**. Do this again any time the rules file changes.
7. Add the phone permissions (see below).
8. Run it:
   ```bash
   flutter pub get
   flutter run -d chrome
   ```

To run the tests: `flutter test`

### Phone permissions

Chrome asks for location on its own. Phones need these added once.

**Android:** in `android/app/src/main/AndroidManifest.xml`, add these lines right above the `<application` tag:

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

**iOS:** in `ios/Runner/Info.plist`, add these inside the main `<dict>`:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>StudySpot uses your location to sort nearby groups and verify check-ins.</string>
<key>NSCameraUsageDescription</key>
<string>StudySpot uses the camera for check-in photos.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>StudySpot uses your photos for check-in pictures.</string>
```

### Testing location when you're not on campus

You can pretend to be at Meriam Library (`39.728066, -121.846302`):

- **Chrome:** open DevTools, press Cmd+Shift+P (Ctrl+Shift+P on Windows), type "Sensors", and set a custom location.
- **Android emulator:** click the three dots on the emulator toolbar, open **Location**, and set the coordinates.
- **iOS Simulator:** use **Features**, then **Location**, then **Custom Location**.

On a computer, "Take photo" opens a file picker instead of the camera.

### If something goes wrong

- **"The database said no" or "Missing or insufficient permissions"**: publish the latest `firestore.rules` and make sure you're logged in.
- **Package version errors**: run `flutter pub add firebase_core firebase_auth cloud_firestore geolocator image_picker url_launcher`.
- **Error about `initialValue` in `create_group_screen.dart`**: your Flutter is older than 3.35. Change `initialValue:` to `value:` or run `flutter upgrade`.
- **Location never loads in Chrome**: click the icon at the left of the address bar and allow location.
- **Android build error about minSdk**: set `minSdk = 23` in `android/app/build.gradle.kts`.
- **`firebase: command not found`**: install the Firebase CLI, then open a new terminal.

## What's in the repo

```
lib/
  main.dart                       Starts Firebase and the app
  auth_gate.dart                  Shows the login screen or the feed
  data/
    campus_locations.dart         Chico State study spots with coordinates
  models/
    study_group.dart              A study group post
    join_request.dart             A request to join a group
    check_in.dart                 An organizer's check-in (photo + location)
  screens/
    login_screen.dart             Log in and forgot password
    sign_up_screen.dart           Create an account
    home_screen.dart              The live feed, filters and sorting
    my_classes_screen.dart        Add and remove your classes
    create_group_screen.dart      Post a new study group
    group_details_screen.dart     Group info, joining, requests, organizer tools
    check_in_screen.dart          Location check + photo + check in
  services/
    auth_service.dart             Everything that talks to Firebase Auth
    user_profile_service.dart     Your profile and classes
    study_group_service.dart      Groups, join requests and check-ins
    location_service.dart         Location permission and GPS
  utils/
    geo.dart                      Distance math and check-in rules
    maps.dart                     Google Maps links
    validators.dart               Form checks
test/
  widget_test.dart                Tests for form checks, distances, check-in rules and map links
firestore.rules                   Database security rules
ai-usage/                         AI prompts, responses, and how I used them
```

## How the data is stored

**`users/{userId}`** holds your name, email, your classes, and when you signed up.

**`study_groups/{groupId}`** holds one post each: class, title, optional details, the meeting spot and its coordinates, start time, organizer, members, and status (`scheduled`, `active` once checked in, or `ended`).

**`study_groups/{groupId}/join_requests/{userId}`** holds one request per person: their name and whether it's `pending`, `accepted`, or `declined`.

**`study_groups/{groupId}/check_ins/{checkInId}`** holds the check-in photo (a small compressed JPEG), where the organizer was, and how far that was from the spot.

## Where the campus coordinates come from

Meriam Library and the BMU use published coordinates. The other spots were measured from the official campus map, lined up using Meriam Library and Bidwell Mansion. Two other landmarks checked the same way came out within about 20 to 30 m, which is well inside the 150 m check-in radius. To fine-tune a spot, right-click it in Google Maps, copy the coordinates, and update `lib/data/campus_locations.dart`.

## References

- [Flutter docs](https://docs.flutter.dev/)
- [Add Firebase to a Flutter app](https://firebase.google.com/docs/flutter/setup)
- [Firebase Authentication for Flutter](https://firebase.google.com/docs/auth/flutter/start)
- [Cloud Firestore for Flutter](https://firebase.google.com/docs/firestore/quickstart)
- [Firestore security rules](https://firebase.google.com/docs/firestore/security/get-started)
- [geolocator package](https://pub.dev/packages/geolocator)
- [image_picker package](https://pub.dev/packages/image_picker)
- [Chico State campus map (PDF)](https://www.csuchico.edu/_assets/documents/office/admissions/printable-campus-map.pdf)
- [Meriam Library and BMU coordinates (LocalWiki Chico)](https://localwiki.org/chico/Meriam_Library)
- [Bidwell Mansion coordinates (Wikipedia)](https://en.wikipedia.org/wiki/Bidwell_Mansion_State_Historic_Park)

I used Claude Opus to help prototype parts of this project. Every prompt, the full response, and notes on what I kept or changed are in the [`ai-usage/`](ai-usage/) folder.

## Stretch goals

If there's time:

- A history of each organizer's past check-ins, so people can build trust over time
- Opt-in notifications when a group for one of your classes starts nearby
