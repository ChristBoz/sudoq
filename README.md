# suDOq

A screen-time tracker for students, with a twist: a blocked app opens
only after you solve a short Sudoku.

- **Overview:** total screen time today, the last seven days, phone
  unlocks, and every app you used, most used first.
- **App pages:** time today, how often the app was opened, the last
  seven days, and today hour by hour.
- **Limits:** a daily limit per app, with a warning at 80%. Past the
  limit, every time you open the app you solve a Sudoku first.
- **Focus mode:** chosen apps need a Sudoku during a weekly schedule or
  a session you start by hand, however little you used them.
- **Private:** everything stays on the phone. No account, no upload.

Android only. GIN528 project by Christ Boziikian and Carlos Harb.

## Run it

```
flutter run          # on a connected Android phone
flutter test         # automatic tests, no phone needed
```

Manual test script and results log: [TESTING.md](TESTING.md).
Text to bring the proposal in line with the app: [PROPOSAL_UPDATE.md](PROPOSAL_UPDATE.md).

## How the code is organised

Each folder has one job and only uses the folders below it. When
something goes wrong, the kind of problem tells you where to look.

```
lib/
  main.dart            starts the app, refreshes when it comes to the front
  navigation.dart      opens screens for warnings, notification taps, the gate
  theme.dart           colours and shapes, light and dark
  screens/             what the user sees; no rules, no Android
    home_shell.dart        the four tabs
    overview_tab.dart      total, week chart, list of apps
    app_detail_screen.dart one app: numbers, limit, charts
    limits_tab.dart        apps with a daily limit
    focus_tab.dart         focus mode: session, schedule, apps
    settings_tab.dart      permissions and options
    app_picker_screen.dart choosing apps (for a limit or focus mode)
    gate_screen.dart       the Sudoku that must be solved
    onboarding_screen.dart first run: the two permissions
    limit_reached_screen.dart, sudoku_screen.dart
  widgets/             small reusable UI pieces (charts, rows, icons, board)
  state/app_state.dart what is currently true; the only thing screens talk to
  services/            the outside world
    usage_service.dart         Android usage data (through the Kotlin bridge)
    storage_service.dart       saving and loading on the phone
    notification_service.dart  Android notifications
    background_service.dart    the check that runs while the app is closed
    blocker_service.dart       controls the blocker (rules, gate, permission)
    usage_monitor.dart         read usage + apply the rules (app and background)
  logic/               the rules, in plain Dart, fully unit-tested
    threshold_logic.dart       when 80% and 100% fire
    usage_check.dart           the rule applied to every limited app
    focus_logic.dart           when focus mode applies
    day_rollover.dart          local midnight, once-per-day reset
    goal_validation.dart       what counts as a valid limit
    goal_suggestion.dart       the optional suggested limit
    app_filter.dart            which apps are offered by default
    time_format.dart           "2h 15m", "09:00"
    sudoku_game.dart           4 x 4 puzzle rules and random puzzles
  models/              plain data shapes

packages/sudoq_usage/  the Kotlin bridge (a small local Flutter plugin)
  android/.../SudoqUsagePlugin.kt   routes calls from Flutter
  android/.../UsageReader.kt        permission, time per app, launches, unlocks, hourly
  android/.../AppLister.kt          installed apps and their icons
  android/.../BlockerService.kt     watches which app is on screen, brings up the puzzle
  android/.../BlockerConfig.kt      the blocker's saved rules, incl. focus mode
  lib/sudoq_usage.dart              Dart side of the bridge
```

## How blocking works

1. Flutter sends the limits and focus mode to the Kotlin blocker
   (`blocker_service.dart` → `BlockerConfig.kt`) whenever they change.
2. `BlockerService.kt` runs in the background and looks once a second at
   which app is on screen.
3. If that app is past its limit, or covered by focus mode right now,
   the service brings suDOq to the front. Flutter asks "which app was
   blocked, and why?" and shows `screens/gate_screen.dart` with a new
   random puzzle.
4. Solving it reopens the app, which stays usable until the user leaves
   it. Opening it again shows a new puzzle. "Leave" or the back button
   goes to the home screen instead.

The "is focus mode on right now?" rule exists twice: in
`logic/focus_logic.dart` (to show the status) and in `BlockerConfig.kt`
(to block while Flutter is closed). Change both together.

## Where to look when something is wrong

| Symptom | Look in |
|---|---|
| Times differ from Digital Wellbeing, or permission is not detected | `UsageReader.kt`, then `services/usage_service.dart` |
| An app is missing from the list, or a system screen shows up in it | `AppLister.kt`, then `AppState.rank` |
| Icons do not show | `AppLister.icon`, then `widgets/app_icon.dart` |
| A warning fires at the wrong time, twice, or not at all | `logic/threshold_logic.dart`, `logic/usage_check.dart` |
| Warnings do not reset the next day | `logic/day_rollover.dart` |
| Focus mode is on or off at the wrong time | `logic/focus_logic.dart` and `BlockerConfig.kt` |
| Something is not remembered after closing the app | `services/storage_service.dart` |
| No notification while the app is closed | `services/background_service.dart`, `services/notification_service.dart` |
| The Sudoku does not appear when a blocked app is opened | "Display over other apps" permission, battery set to Unrestricted, then `BlockerService.kt` |
| The Sudoku appears for the wrong app, or after it was solved | `BlockerService.kt` (the pass and foreground logic) |
| The data is right but the screen is wrong or does not update | `screens/`, `widgets/`, then `state/app_state.dart` |

## Known limits

- **Blocking needs two permissions and a running service.** "Usage
  access" and "Display over other apps" must both be on, and Android
  shows a permanent "suDOq is watching" notification while the blocker
  runs. If the phone's battery saver stops the service, blocking stops
  until suDOq is opened again. suDOq detects this and shows a warning
  (Limits and Focus tabs, and Settings) with a button to set its battery
  use to Unrestricted.
- **The blocked app is visible for about a second** before the puzzle
  covers it, because the blocker looks once a second.
- **It is not tamper-proof.** The user can pause monitoring, switch the
  Sudoku requirement off, or revoke a permission. It is a self-control
  aid, not a parental lock.
- **Notices can be late.** Android runs the background check about every
  15 minutes at best. The app also checks every time it is opened.
- **Times are whole minutes per app,** so the total can be a few minutes
  below Digital Wellbeing's, and apps used for under a minute are not
  listed.
- **History goes back about a week,** as far as Android keeps detailed
  usage events.
- **Demo mode** (Settings) adds labelled simulated minutes for
  demonstrations. It is not real usage.
- **This goes beyond the submitted proposal**, which listed forced
  Sudoku as a rejected idea and app blocking as needing instructor
  approval. The proposal should be updated to match.

## Build note

`android/app/build.gradle.kts` pins `ndkVersion` to the NDK installed on
the development machine, and `shared_preferences_android` is held below
2.5.0. Both avoid a large NDK download; neither affects the app.
