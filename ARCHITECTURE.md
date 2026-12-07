# StudySpot architecture

This explains how the code fits together, so anyone (including future me) can find their way around and add features the same way.

## The four layers

| Layer | Folder | Job | Knows about Firebase? |
|---|---|---|---|
| View | `ui/<feature>/widgets/` | Draws the screen and forwards taps | No |
| View model | `ui/<feature>/view_models/` | The screen's state and actions | No |
| Repository | `data/repositories/` | What the app uses: typed models, `Result`, friendly errors | Yes |
| Service | `data/services/` | Talks to one outside thing, nothing else | Yes |

Plus **`domain/`**, plain Dart models and rules shared by everything, and **`utils/`**, small building blocks.

The arrows only point down. A screen never calls a repository, and a view model never calls a service. That's what makes each piece easy to test and replace.

## Building blocks

- **`Result<T>`** (`utils/result.dart`): repositories return `Result.ok(value)` or `Result.failure(error)` instead of throwing. View models `switch` on it, so every error is handled.
- **`AppException`** (`utils/app_exception.dart`): the one error type. Its `userMessage` is always safe to show a student. `data/firebase_errors.dart` is the only place Firebase error codes are translated.
- **`Command`** (`utils/command.dart`): wraps one action like "save" or "check in". It tracks `running`, `completed` and `error`, and ignores double taps. Screens show spinners from `command.running`.
- **`CommandFeedback`** (`ui/core/command_feedback.dart`): a mixin screens use to show each command's error or success message once.
- **`CheckInPolicy`** (`domain/check_in_policy.dart`): every check-in rule (radius, accuracy, freshness, time window, photo size) in one place. `firestore.rules` repeats the same numbers.

## How one action flows: posting a group

1. **`CreateGroupScreen`** checks the text fields, then calls `vm.save.execute(form)`. While `vm.save.running` is true, the button shows a spinner.
2. **`CreateGroupViewModel._save`** checks that a spot is picked and the time isn't in the past, builds a `StudyGroupDraft`, and asks the repository to create it.
3. **`FirestoreStudyGroupRepository.create`** adds the organizer and starting status, converts the draft into a Firestore document, and returns `Result.ok(id)` or a friendly `Result.failure`.
4. **`FirestoreGroupsService.createGroup`** writes the document.
5. Back in the screen, `CommandFeedback` sees the result: on success it closes the screen (the feed shows "posted"), on failure it shows the message.
6. Meanwhile **`FeedViewModel`** is listening to `watchUpcoming()`, so the new group appears in everyone's feed.

## Dependencies and navigation

- **`config/dependencies.dart`** creates every service and repository once with Provider.
- **`routing/router.dart`** builds each screen's view model inside a `ChangeNotifierProvider`, which creates it once and disposes it (cancelling its live Firestore listeners) when the screen closes.
- The router's **redirect** replaces the old `AuthGate`: `AuthRepository` is a `ChangeNotifier`, so signing in or out anywhere sends you to the right place.
- Routes are real URLs (`/groups/abc123`), which matters for the hosted web build.

## Testing

`test/fakes/fakes.dart` has an in-memory version of every repository. View model tests create a view model with fakes, push events through fake streams, run commands, and check the state. None of the 64 tests need Firebase, a device or a network.

| Folder | What it covers |
|---|---|
| `test/utils/` | Validators, distance math, `Command` behavior |
| `test/domain/` | Check-in window and GPS reading rules |
| `test/data/` | Campus spots and Google Maps links |
| `test/ui/<feature>/` | Each view model: loading, filtering, joining, checking in, errors |

## Where the old files went

| Old file | New home |
|---|---|
| `main.dart` | `main.dart` + `ui/core/themes/app_theme.dart` |
| `auth_gate.dart` | Replaced by the redirect in `routing/router.dart` |
| `services/auth_service.dart` | `data/services/firebase_auth_service.dart` + `data/repositories/auth_repository.dart` + `data/firebase_errors.dart` |
| `services/user_profile_service.dart` | `data/services/firestore_profile_service.dart` + `data/repositories/user_profile_repository.dart` |
| `services/study_group_service.dart` | `data/services/firestore_groups_service.dart` + three repositories: study groups, join requests, check-ins |
| `services/location_service.dart` | `data/services/location_service.dart` + `data/repositories/location_repository.dart` |
| `models/*.dart` | `domain/models/*.dart`, with Firestore conversion moved into the repositories |
| `data/campus_locations.dart` | `data/repositories/campus_location_repository.dart` |
| `utils/geo.dart` | `utils/geo.dart` (distance) + `domain/check_in_policy.dart` (rules) |
| `utils/maps.dart` | `data/services/maps_launcher_service.dart` + `data/repositories/maps_repository.dart` |
| `screens/home_screen.dart` | `ui/feed/` (view model, screen, group tile) |
| `screens/login_screen.dart`, `sign_up_screen.dart` | `ui/auth/` |
| `screens/create_group_screen.dart` | `ui/create_group/` |
| `screens/group_details_screen.dart` | `ui/group_details/` (view model, screen, and five smaller widgets) |
| `screens/check_in_screen.dart` | `ui/check_in/` + `data/services/camera_service.dart` |
| `screens/my_classes_screen.dart` | `ui/my_classes/` |

## What changed in behavior

Almost nothing on purpose; it's the same app, reorganized. The few intentional changes come from the 2026 best-practices guide:

- **GPS accuracy and freshness:** check-ins reject readings worse than 200 m or older than 2 minutes.
- **No duplicate check-ins:** the rules only allow a check-in while the group is still `scheduled`.
- **Privacy:** check-ins store the distance and accuracy, not the organizer's exact coordinates.
- **Accessibility:** decorative icons are hidden from screen readers, and photos and buttons have labels.

## Adding a new feature

1. Add a domain model in `domain/models/` if needed.
2. Add or extend a service (raw access) and a repository (abstract class plus Firestore version, returning `Result`).
3. Register them in `config/dependencies.dart`.
4. Write `ui/<feature>/view_models/<feature>_view_model.dart` with state and commands.
5. Write `ui/<feature>/widgets/<feature>_screen.dart` using `context.watch` and `CommandFeedback`.
6. Add a route in `routing/router.dart`.
7. Add a fake in `test/fakes/fakes.dart` and tests in `test/ui/<feature>/`.
8. Update `firestore.rules` if the feature writes new data, and publish it.
