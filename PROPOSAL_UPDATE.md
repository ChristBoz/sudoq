# suDOq: changes since the proposal

Replacement text for the parts of the proposal that no longer match the
app. Paste each block over the section it names.

---

## Cover / "Proposed semester MVP" line

**Old:** Usage statistics for selected apps | Editable daily limits | Limit
notifications | Offline 4 × 4 Sudoku challenge

**New:** Screen-time overview of all apps | Per-app daily limits (hours,
minutes, seconds) | Sudoku gate on apps past their limit | Focus mode |
Offline 4 × 4 Sudoku

---

## Section 03 – add to the functional requirements

| ID | Functional requirement |
|---|---|
| FR10 | When an app past its daily limit is opened, show a 4 × 4 Sudoku that must be solved before the app can be used. Leaving or pressing back returns to the home screen. Each new opening requires a new puzzle. |
| FR11 | Focus mode: block chosen apps behind the same Sudoku during a weekly schedule or a session started by hand, regardless of usage. |
| FR12 | Show total screen time, a seven-day chart, phone unlocks, and every app used today, most used first, with per-app detail (times opened, hourly use). |

Change FR04 to: *"Let users set a positive daily limit for each app in
hours, minutes and seconds, and edit or remove it at any time."*

---

## Section 04 – user story US03 and criterion AC04

**US03 (new wording):** As a student, I want an app to require a short
Sudoku once I pass my own limit, so that I have to stop and make a
deliberate choice instead of opening it automatically.

**AC04 (new wording):** Given an app is past its limit, when the user
solves the puzzle, then the app opens and stays usable until the user
leaves it; the tracked usage and the limit are unchanged, and opening the
app again requires a new puzzle.

---

## Section 05 – "Why Sudoku, not an enforced unlock?" box

Replace the box with:

> **Why an enforced Sudoku?**
> Early testing of the reminder-only version showed that a notice is easy
> to dismiss without thinking. Requiring a short puzzle adds deliberate
> friction at the exact moment of automatic opening. To avoid frustration
> the puzzle is small (4 × 4, at least 7 clues), always solvable step by
> step, has a "Check my answers" button, and the requirement can be paused
> or switched off in Settings. It is a self-control aid the user sets up
> for themselves, not a lock imposed by someone else.

---

## Section 06 – MoSCoW and the "Decision gate: app blocking" box

Move from WON'T NOW / feasibility spike into MUST:
*"Sudoku gate on apps past their limit, and in focus mode."*

Replace the decision-gate box with:

> **App blocking: implemented**
> A foreground service checks once a second which app is on screen
> (UsageStatsManager) and brings the suDOq puzzle to the front using the
> "Display over other apps" permission. It does not use the Accessibility
> API, which avoids that Google Play policy. Limitations: the blocked app
> is visible for about a second before the puzzle appears; the phone's
> battery saver can stop the service unless suDOq's battery use is set to
> Unrestricted (the app detects this and warns the user); and the user
> can always pause or disable blocking, so it is not tamper-proof.

---

## Section 07 – "Documented AI suggestions and human decisions"

**Old "Rejected suggestion":** Force users to solve Sudoku before they can
use the phone again.

**New "Revised decision":** We first rejected forcing a Sudoku as coercive.
After building the reminder-only version we revised this: the puzzle is
now required, but only per app, only past a limit the user chose, and it
can be paused or switched off. Forced unlocking of the whole phone remains
rejected.

Add to the risk table:

| Risk / constraint | Mitigation |
|---|---|
| Sudoku gate frustrates users or feels impossible | Small 4 × 4 puzzles with at least 7 clues, always solvable without guessing, "Check my answers" button, pause/disable in Settings |
| Battery saver stops the blocker | Detect it and guide the user to set battery use to Unrestricted |

---

## Instructor approval

Section 06 says blocking needs instructor approval before it is promised.
Mention this change explicitly when submitting, for example:

> Since the proposal, we implemented the app-blocking feature that was
> listed as a feasibility spike: apps past their limit now require a short
> Sudoku to open. We have updated sections 03–07 accordingly and would
> appreciate your confirmation that this is acceptable for the project.
