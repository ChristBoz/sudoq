# suDOq testing

Two kinds of tests: automatic ones that run on the computer, and manual
scripts that are run on a real phone.

## Automatic tests

```
flutter test
```

| Folder | What it checks |
|---|---|
| `test/logic/` | The rules: thresholds, limit validation, day rollover, focus mode, suggested limit, app filter, time format, Sudoku |
| `test/state/` | App behaviour on fake services: readings, warnings, saving, history, overview lists, focus mode, blocker rules, demo mode |
| `test/services/` | The background check: which notifications are sent and when |
| `test/widget_test.dart` | The screens end to end: onboarding, overview, app page, limits, focus mode, limit notice, the Sudoku gate |

None of these need a phone. They do not prove that Android returns
correct usage numbers or that the blocker fires; the manual scripts
below cover that.

## Core script (one run = steps 1 to 14)

Reference device: ______________________  Android version: ______

Before each run: uninstall suDOq, then install it again (`flutter run`).

| # | Step | Expected | Covers |
|---|---|---|---|
| 1 | Open suDOq | Onboarding explains both permissions | FR01 |
| 2 | Tap "Continue without these permissions" | Overview shows "Usage data unavailable" and a dash, not 0 | FR01, AC06 |
| 3 | Tap "Grant usage access", switch suDOq on, go back | Notice disappears; total screen time, week chart and app list appear | FR01, FR03 |
| 4 | Compare the total and two apps with Digital Wellbeing | Within a few minutes of each other | FR03 |
| 5 | Check the app list | App icons and names shown, most used first; no home screen or system entries | FR03 |
| 6 | Tap a past day in the week chart | Title, total and app list change to that day | US05 |
| 7 | Tap an app | Its page shows today's time, times opened, 7-day chart and today by hour | US01 |
| 8 | Limits tab, with no limits | "No limits yet." with an "Add a limit" button | AC07 |
| 9 | "Add a limit" | Entertainment apps listed; WhatsApp/Phone only after "Show all apps"; search works | FR02 |
| 10 | Pick an app, enter 0, then -5, then abc | Saving is blocked with a message each time | AC05 |
| 11 | Enter a limit 5 minutes above today's usage, save | Limits tab shows "used / limit" for the app | FR04 |
| 12 | Use that app until 80% of the limit, wait up to 15 min | One "80% of your goal" notification, not repeated | FR06, AC02 |
| 13 | Keep using it past the limit, wait up to 15 min | Notification with Play Sudoku / View usage / Dismiss | FR07, AC01 |
| 14 | Settings → Play Sudoku: try to change a clue, enter a wrong digit, exit | Clue stays; conflict is marked and explained; exit works | FR08 |

## Blocking script (the Sudoku gate)

Needs both permissions: "Usage access" and "Display over other apps".
Quick setup: give one app a 1-minute limit and use it for a minute, or
turn on Demo mode and add simulated minutes from the app's page.

| # | Step | Expected |
|---|---|---|
| B1 | Limits tab, with "Display over other apps" off | Notice "Sudoku cannot appear over apps" with a button to allow it |
| B2 | Allow it, return to suDOq | Notice disappears; a permanent "suDOq is watching" notification is present |
| B2b | With a limit set, check the Limits tab | If battery use is not Unrestricted: "Battery saver may stop blocking" with a button; after setting Unrestricted and returning, it disappears |
| B3 | Open an app that is under its limit | Nothing happens |
| B4 | Open an app that is past its limit | Within about a second, "Daily limit reached" with a Sudoku appears |
| B5 | Try the back button | You land on the home screen, not in the app |
| B6 | Open the app again, tap "Leave" | Home screen again |
| B7 | Open the app again, check "Continue" | Disabled until the puzzle is solved |
| B8 | Solve the puzzle, tap "Continue" | The app opens and can be used |
| B9 | Go to the home screen, open the app again | A new, different puzzle appears |
| B10 | While using the app after solving, turn the screen off and on | The app is still usable, no new puzzle |
| B11 | Use an app until it crosses its limit while open | The puzzle appears within about 15 seconds |
| B12 | Settings: switch off "Require Sudoku" | Apps past their limit open normally |
| B13 | Settings: pause monitoring | Apps past their limit open normally |
| B14 | Restart the phone, do not open suDOq, open the blocked app | The puzzle still appears |
| B15 | Leave the phone unused for an hour, then repeat B4 | The puzzle still appears (the service survived) |

## Focus mode script

| # | Step | Expected |
|---|---|---|
| F1 | Focus tab → "Choose apps", tick one app with no limit, Done | The app is listed under "Blocked apps" |
| F2 | Open that app | Nothing happens (focus mode is off) |
| F3 | Focus tab → tap "30m" | Status: "Focus mode is on", "Session ends at ..." |
| F4 | Open that app | "Focus mode is on" with a Sudoku appears |
| F5 | Solve it, continue; then leave and reopen the app | Usable after solving; a new puzzle on reopening |
| F6 | Focus tab → "End session", open the app | Opens normally |
| F7 | Switch on "Weekly schedule" with a window covering now and today ticked | Status: "Focus mode is on", "Scheduled until ..." |
| F8 | Open the app | The Sudoku appears |
| F9 | Untick today's weekday | Status: off; the app opens normally |
| F10 | Set a window that passes midnight (e.g. 22:00 to 07:00) and check before, during and after | On only inside the window |
| F11 | With a schedule active, close suDOq completely and open the app | The Sudoku still appears |

Extra checks (not every run):

| Step | Expected | Covers |
|---|---|---|
| Close suDOq completely and reopen | Limits, focus mode and switches are still there | Storage |
| Edit a limit after 3+ days of data | A suggested limit is offered and can be ignored | FR05 |
| Settings: delete usage history | Past days show dashes; today restarts from now; limits kept | FR09 |
| Settings: Appearance → Dark, then Light | The whole app changes at once and stays after a restart | Theme |
| Turn on airplane mode, repeat steps 9 to 14 | Everything works offline | NFR04 |
| Phone font size at maximum | No cut-off text or buttons | NFR05 |
| Leave the app open past midnight, then use the limited app | Warnings can fire again the new day | Day rollover |

Demo mode (Settings) adds a "+5 min (simulated)" button to the page of
each app that has a limit. It is for demonstrating limits quickly.
Simulated minutes are labelled and are not real usage.

## Results log

Reliability target: 20 consecutive runs without a crash (NFR06).
Overview target: opens within 2 seconds after access is granted (NFR03).

| Run | Date | All steps passed? | Crash? | Overview open time | Notes |
|---|---|---|---|---|---|
| 1 | | | | | |
| 2 | | | | | |
| 3 | | | | | |

(continue to 20)

Usability target: at least 4 of 5 testers set a limit and open Sudoku
without help (NFR02).

| Tester | Set a limit unaided? | Opened Sudoku unaided? | Friction points |
|---|---|---|---|
| 1 | | | |
| 2 | | | |
| 3 | | | |
| 4 | | | |
| 5 | | | |
