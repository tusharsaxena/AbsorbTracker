# AbsorbTracker: owed before the release, 2027-01-01

## The owner, in game

**B7, on each client**

- REL-LOAD-1 (docs/smoke-tests.md:643): log in and `/reload` with this build. The last passes are from 2026-12-25, a day before the tag.

**B8, 23 blank checks** (lines are docs/smoke-tests.md's)

- PANEL-13 (:86): The Behavior tab's words. New since the tag.
- PROFILE-19 (:112): A deleted profile and a refused verb leave a line. Both clients. New since the tag.
- STATE-6 (:123): Disabling stops a frame pick. New since the tag.
- STATE-7 (:124): Disabling closes the simulator's idle step window. New since the tag.
- LOOK-24 (:202): A linked bar is placed from the page. Both clients. Reworded since the tag.
- LOOK-42 (:219): Text has two headings. New since the tag.
- LOOK-43 (:220): The band's tooltips. New since the tag.
- LOOK-44 (:221): Size and position names its defaults. New since the tag.
- LOOK-45 (:222): Bar's tooltips. New since the tag.
- LOOK-46 (:223): Text's tooltips. New since the tag.
- FADE-14 (:301): Tool window scale names this addon's windows. Both clients. New since the tag.
- MIGRATE-9 (:311): The upgrade lines reach the log. Both clients. New since the tag.
- SIM-3 (:357): The Sim mode box follows the step window as well as the sim. Reworded since the tag.
- SIM-4 (:358): The cyan SIM strip on every bar. Reworded since the tag.
- SIM-5 (:359): Every start opens the step window. Reworded since the tag.
- SIM-18 (:372): A bar changed mid-sim shows the current step at once. Both clients. New since the tag.
- SIM-19 (:373): The step window follows a new Bar maximum at once. Both clients. New since the tag.
- DIAG-59 (:417): The log follows your heal absorb. Both clients. New since the tag.
- DIAG-60 (:418): The log says when a bar waits for combat to end. Both clients. New since the tag.
- DIAG-61 (:419): The log gives the client's reason for a refused anchor, and each end of a pick. Both clients. New since the tag.
- DIAG-62 (:420): The console stays quiet over a real dungeon. New since the tag.
- DIAG-63 (:421): A refused setting says why, in chat and in the log. Both clients. New since the tag.
- DIAG-64 (:422): A refused reset says why, in chat and in the log. Both clients. New since the tag.

**B11, an in-game capture**

- `OnHealAbsorbChanged` (core/AbsorbTracker.lua:335), with `OnEnterCombat` (:411) and `OnLeaveCombat` (:444), changed after the newest capture (2026-12-10). Capture by performance-§7, then `/dev-copilot:wow-perf-analysis`. Or waive it, with a reason: with logging off the change adds one test per event.

## The owner, a decision

- The version, 2.3.0, and its notes (03_VERSION.md).
- B11: the capture or a waiver.
- Warnings to read: W1 (37 older smoke checks), W2 (#34), W3 (the settings pages changed since the screenshots).

No question in the attempt file is open.

## A command

- B13, `/dev-copilot:sync-docs`:
  - docs/ARCHITECTURE.md:472: the largest authored file is `tests/test_debugcoverage.lua` at 1028 lines, the one file in the 1000-1500 band; the text says `tests/test_sim.lua` at 972 and an empty band.
  - docs/smoke-tests.md:21: the index says DIAG-1–62; the checks go to DIAG-64.
- W3: `/dev-copilot:wow-screenshot-showcase`, if the owner wants new captures.

## The bump

- B12: `/dev-copilot:bump-version 2.3.0`, when the record reads ready.

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply` (releasing-§4), then this checklist again with `after-bump`.
