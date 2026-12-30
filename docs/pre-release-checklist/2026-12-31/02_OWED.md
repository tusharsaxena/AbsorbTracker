# AbsorbTracker: owed before the release, 2026-12-31

## The owner, in game

- **REL-LOAD-1** (docs/smoke-tests.md:619), B7: log in and `/reload` on Retail and on WoW Forever with this build. The last passes are from 2026-12-25, a day before the tag.
- **FADE-14** (docs/smoke-tests.md:292), B8: blank, new since the tag. Run it on both clients.
- **SIM-4** (docs/smoke-tests.md:348), B8: blank, reworded since the tag.
- If AT-102 / TS-1 is answered yes, SIM-3 (:347) and SIM-5 (:349) are reworded and need a new run.

Best run after the accepted fixes are in, so one session covers the build that ships. No capture is needed (B11).

## The owner, a decision

Blocks the release (7):

- `AT-100` (modules/Attach.lua:245): Should disabling the addon also cancel a frame pick that is in progress (plan row 1, slash-commands-§7 MUST, Medium; includes the missing test, AT-100a)? Recommended: Yes. The library already has the call for this.
- `AT-101` (modules/Sim.lua:268): Should disabling the addon also close the simulator's step window when nothing is playing (plan row 2, slash-commands-§7 MUST, Medium; includes the missing test, AT-101a)? Recommended: Yes.
- `DEBUG:unsafe:modules/Attach.lua:NoteResolve` (modules/Attach.lua:115): DC-1: stop building the attached-bar log line while logging is off? Recommended: Yes. No visible change.
- `DEBUG:unsafe:core/AbsorbTracker.lua:noteRejected` (core/AbsorbTracker.lua:153): DC-2: stop building the refused-event log line while logging is off? Recommended: Yes. No visible change.
- `DEBUG:missing:core/Database.lua:RunMigrations` (core/Database.lua:492): DC-3: keep the settings-upgrade lines from login and show them when logging is turned on? Recommended: Yes. Without it nobody can tell from a log why settings changed after an update.
- `DEBUG:missing:core/Database.lua:InitDB:OnProfileDeleted` (core/Database.lua:16): DC-4: log a deleted profile? Recommended: Yes. Switch, copy and reset already have a line.
- `SIM:2026-12-30:TS-1` (docs/test-sim/2026-12-30/03_FIX_LIST.md:8): Should the simulator's step window lose its close mark and Escape while a simulation runs? This is the same change as AT-102, so one answer covers both; it is asked again because this check grades it as blocking. Recommended: Yes. It is one line, and the library already supports it.

AT-102 and SIM:2026-12-30:TS-1 are the same change, so give both the same answer.

Changes files, so the release waits for an answer (22); `leave` is an answer:

- `AT-102` (modules/Sim.lua:318): Should the simulator's step window lose its close mark and Escape while a simulation runs (plan row 3, preview-mode MUST, Low)? Recommended: Yes. It changes what the player can click, so SIM-3 and SIM-5 need a new run.
- `AT-103` (docs/automated-tests/RESULTS.md:182): Should the two test files over 1000 lines be split now (plan row 5, automated-tests-§4 and performance-§10 MUST, Low)? Recommended: Yes, or 'not now' to track it under AT-103.
- `AT-104` (tests/perf.lua:764): Should the performance suite also measure turning the preview and the simulator off (plan row 4, performance-§13 MUST, Low)? Recommended: Yes.
- `AT-80` (docs/ARCHITECTURE.md:155): Should one docs pass correct the eleven places where the docs no longer match the code (plan row 6, documentation-§5 and §6 MUST, Low)? Recommended: Yes, after the code rows.
- `AT-94` (docs/ARCHITECTURE.md:1): Should docs/ARCHITECTURE.md be brought back near 400 lines (plan row 7, documentation-§3 SHOULD, Low)? Recommended: Not now is reasonable: it is a SHOULD and nothing depends on it.
- `SETTINGS:gap:docs/settings-panel.md:fixed-by-design` (docs/settings-panel.md:543): Adopt the 11-row list of looks and behaviors that are fixed on purpose (D-1)? Recommended: Yes, all 11 rows.
- `SETTINGS:gap:settings/UnitPanel.lua:linked bar position` (settings/UnitPanel.lua:347): Let a linked bar be moved and attached from the settings page (D-2)? Recommended: Yes. The settings already exist and work; the page only hides them.
- `SETTINGS:gap:modules/Display.lua:amount format` (modules/Display.lua:577): Add an Amount format setting: Short, Full, or Full and blank at 0 (D-3)? Recommended: Leave for this release. It depends on a Retail check in combat that nobody has made yet.
- `SETTINGS:move:Appearance/Text` (settings/Appearance.lua:770): Add the headings Font and Placement on Appearance > Text (D-4)? Recommended: Yes.
- `SETTINGS:words:General/Behavior` (settings/General.lua:410): Rename Update throttle (seconds) to Bar update interval (seconds), and state the defaults on General > Behavior (D-5)? Recommended: Yes. Wording only.
- `SETTINGS:words:Appearance/band` (settings/UnitPanel.lua:285): Clarify four tooltips above the Appearance tabs, mainly Copy from Player (D-6)? Recommended: Yes. Wording only.
- `SETTINGS:words:Appearance/Size and position` (settings/Appearance.lua:546): State the default in six tooltips on Appearance > Size and position (D-7)? Recommended: Yes. Wording only.
- `SETTINGS:words:Appearance/Bar` (settings/Appearance.lua:297): State the default in nine tooltips on Appearance > Bar, and say that Use class color wins over Use the skin's color (D-8)? Recommended: Yes. Wording only.
- `SETTINGS:words:Appearance/Text` (settings/Appearance.lua:212): State the default in five tooltips on Appearance > Text, and say that Use class color wins over Use the skin's color (D-9)? Recommended: Yes. Wording only.
- `DEBUG:missing:settings/Slash.lua:PROFILE_VERBS` (settings/Slash.lua:605): DC-5: log why a /at profile command was refused? Recommended: Yes.
- `DEBUG:missing:modules/Attach.lua:Refresh` (modules/Attach.lua:282): DC-6: say in the log that moving an attached bar waits for combat to end? Recommended: Yes.
- `DEBUG:missing:modules/Display.lua:RestoreBarPosition` (modules/Display.lua:229): DC-7: log the client's own reason when it refuses to attach a bar to a frame? Recommended: Yes. Today's line points at the wrong cause.
- `DEBUG:missing:modules/Attach.lua:SaveDrop` (modules/Attach.lua:227): DC-8: log a drop that could not be measured, and a frame pick that was canceled or refused? Recommended: Yes.
- `DEBUG:missing:core/AbsorbTracker.lua:OnHealAbsorbChanged` (core/AbsorbTracker.lua:309): DC-9: log the player's heal absorb coming up and going, as the shield does? Recommended: Yes, for the player only. Target and focus would write a line at every swap.
- `DEBUG:missing:core/SkinSetup.lua:MaybeShowSkinPicker` (core/SkinSetup.lua:341): DC-10: say in the log that the first-run skin picker or skin notice waits for combat to end? Recommended: Yes.
- `SIM:2026-12-30:TS-4` (docs/test-sim/2026-12-30/03_FIX_LIST.md:11): Should a bar that is turned on, or given another Bar maximum, during a simulation show the current step at once? Recommended: Yes, but it can wait: it lasts about a second unless the simulation is paused or finished.
- `README:Tool window scale` (README.md:113; settings/General.lua:462): Should the README mention the Tool window scale setting, which is new since 2.2.0? Recommended: Yes. It is a new setting players can see, and Usage stays inside its word limits.

Reports for LibKa0s, which do not hold the release (4):

- `SETTINGS:gap:LibKa0s:number box` (libs/LibKa0s/OptionsWidgets.lua:1021): Report to LibKa0s that a number setting cannot be drawn as a plain number box (D-10)? Recommended: Yes, report it. It does not block this release.
- `SETTINGS:words:LibKa0s/composed rows` (libs/LibKa0s/OptionsCompose.lua:751): Report to LibKa0s that some shared tooltips say only their own label, and that the Skin tab does not state its defaults (D-11)? Recommended: Yes, one issue for both addons.
- `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer` (libs/LibKa0s/DebugLogTiming.lua:121): Report on LibKa0s that the open timer builds its log text while logging is off? Recommended: Yes, one low-severity issue for all addons. Nothing changes in this addon.
- `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit` (libs/LibKa0s/OptionsWidgets.lua:1008): Report on LibKa0s that dragging in a color picker fills the debug log? Recommended: Yes, one low-severity issue for all addons. Nothing changes in this addon.

Also:

- The version: 2.3.0, and its notes (03_VERSION.md).
- Warnings to read: W1 (38 older smoke checks), W2 (#34), W3 (screenshots), W6 (6 Low deviations), W7 (8 debug rows).

## A command

- B13: docs/schema.md:542, the link to an anchor that does not exist. `/dev-copilot:sync-docs`.
- B16: README.md:113, Tool window scale. `/dev-copilot:wow-readme apply`, once answered.
- B17 and B15: AT-100, AT-101 and TS-1. `/dev-copilot:wow-apply-fixes`, once accepted.
- B18: DC-1 to DC-4. `/dev-copilot:wow-debug-coverage fix`, once approved.
- B4 and B15: `/dev-copilot:wow-automated-tests release=2.3.0 commit`, after all of the above.
- W3: `/dev-copilot:wow-screenshot-showcase`, if the owner wants new captures.

`/dev-copilot:wow-pre-release AbsorbTracker` runs all but the last of these.

## The bump

- B12: `/dev-copilot:bump-version 2.3.0`, when the record reads ready.

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply` (releasing-§4 step 6), then this checklist again with `after-bump`.
