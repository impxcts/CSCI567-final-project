# StudySpot
 
Find study groups that are actually happening on campus.
 
Ever wanted to study with people in your class but had no idea if anyone was meeting today? Or showed up to a "study group" and nobody was there? StudySpot is a mobile app that shows you study groups happening near you, and lets organizers prove their group is really meeting by checking in with a photo from the spot.
 
Built by Jesse Ortiz for CSCI 567.
 
## How it's supposed to work
 
1. **Post a group.** Pick your class, a spot on campus, and a time.
2. **Find a group.** Browse groups for your classes, sorted by how close they are.
3. **Ask to join.** Send a request to the organizer.
4. **Check in.** When the session starts, the organizer takes a photo at the meeting spot. The app checks their location to make sure they're actually there, so everyone else knows the group is real.
## Where things stand
 
This is a work in progress. Here's the honest version.
 
**Working**
- Sign up, log in, log out, and reset your password
- User profiles saved to Firestore
- A live feed of upcoming study groups (new posts show up without refreshing)
- Tapping a group to see where, when, who's hosting, and any notes
- Deleting your own posts
- Firestore security rules that check new posts on the server
**In progress**
- Posting a group. The screen is built and posts save to Firestore, but it isn't working consistently yet.
- Location services. Each post is tied to a campus spot from a preset list, but location permissions and real campus coordinates are still being sorted out.
**Not started yet**
- Filtering the feed by your classes and sorting by distance
- Join requests
- Photo check-ins with location verification
## Built with
 
- **Flutter** (Dart) for the app
- **Firebase Authentication** for accounts
- **Cloud Firestore** for the database and live updates
- Device **GPS** and **camera** (coming soon)
## Running it yourself
 
You'll need [Flutter](https://docs.flutter.dev/get-started/install), the [Firebase CLI](https://firebase.google.com/docs/cli), and your own Firebase project.
 
1. Clone the repo and open the folder.
2. Generate the platform folders (your `lib/` code stays put):
```bash
flutter create . --project-name studyspot --platforms android,ios,web
```
3. In the [Firebase console](https://console.firebase.google.com/), create a project and turn on:
   - **Authentication**, with the Email/Password sign-in method
   - **Firestore Database**
4. Connect the app to your Firebase project. This creates `lib/firebase_options.dart`:
```bash
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --platforms=android,web
```
   Add `ios` to that list once you have Xcode and CocoaPods installed.
5. Copy everything in `firestore.rules` into Firestore's **Rules** tab and click **Publish**. Do this again any time the rules file changes.
6. Run it:
```bash
flutter pub get
flutter run -d chrome
```
 
To run the tests: `flutter test`
 
### If something goes wrong
 
- **"Missing or insufficient permissions"**: publish the latest `firestore.rules` and make sure you're logged in.
- **Package version errors**: run `flutter pub add firebase_core firebase_auth cloud_firestore`.
- **`firebase: command not found`**: install the Firebase CLI, then open a new terminal.
- **iOS errors during `flutterfire configure`**: leave `ios` out of `--platforms` until Xcode is set up.
## What's in the repo
 
```
lib/
  main.dart                     Starts Firebase and the app
  auth_gate.dart                Shows the login screen or the feed
  data/
    campus_locations.dart       Preset meeting spots with coordinates
  models/
    study_group.dart            What a study group post looks like
  screens/
    login_screen.dart           Log in and forgot password
    sign_up_screen.dart         Create an account
    home_screen.dart            The live feed
    create_group_screen.dart    Post a new study group
  services/
    auth_service.dart           Everything that talks to Firebase Auth
    study_group_service.dart    Everything that reads or writes study groups
  utils/
    validators.dart             Form checks
test/
  widget_test.dart              Tests for the form checks
firestore.rules                 Database security rules
ai-usage/                       AI prompts, responses, and how I used them
```
 
## How the data is stored
 
**`users/{userId}`** holds your name, email, the classes you're in (for filtering later), and when you signed up.
 
**`study_groups/{groupId}`** holds one post each: class, title, optional details, the meeting spot and its coordinates, start time, who's organizing, who's going, and its status (`scheduled`, `active` once checked in, or `ended`).
 
## References
 
- [Flutter docs](https://docs.flutter.dev/)
- [Add Firebase to a Flutter app](https://firebase.google.com/docs/flutter/setup)
- [Firebase Authentication for Flutter](https://firebase.google.com/docs/auth/flutter/start)
- [Cloud Firestore for Flutter](https://firebase.google.com/docs/firestore/quickstart)
I used Claude Opus to help prototype parts of this project. Every prompt, the full response, and notes on what I kept or changed are in the [`ai-usage/`](ai-usage/) folder.
 
## Stretch goals
 
If there's time:
 
- A history of each organizer's past check-ins, so people can build trust over time
- Opt-in notifications when a group for one of your classes starts nearby
