# AbsorbTracker: version proposal, 2027-01-02

Carried from the record of 2027-01-01: nothing but documents changed since.

Base: 2.2.0 (the TOC at 2.2.0-release). Proposed: **2.3.0, minor**. The owner confirms it.

## What set the level

- 798843c adds a setting a player can use, Tool window scale (General → Window; default in defaults/Profile.lua). The helper names two new keys, `fade` and `toolScale`; `fade` was already in 2.2.0.
- a829fb8 puts a linked bar's Position and Attach settings on its page. The helper calls it a patch; it is raised to minor.

Lowered to patch after reading the diffs: 0a595ba and 7b10031.

Not major: `proposal.flags` is empty, the schema stays at step 11, and no slash verb was removed or renamed.

| Commit | Level | Reason |
|---|---|---|
| 2be43bc Record release checklist 2027-01-01 | none | touches only paths .pkgmeta ignores |
| 1333073 Smoke tests: the open release checks passed, the owner's word 2027-01-01 | none | touches only paths .pkgmeta ignores |
| 322b7c7 Pre-release: the owner waives the in-game capture for this release, 2027-01-01 | none | touches only paths .pkgmeta ignores |
| 211ed89 docs: correct the largest-file line, the DIAG range and two stale smoke checks | none | touches only paths .pkgmeta ignores |
| 1edd05e Record release checklist 2027-01-01 | none | touches only paths .pkgmeta ignores |
| ae74835 Record automated tests 20270101-023702 for 2.3.0 | none | touches only paths .pkgmeta ignores |
| 8fdb34e docs: say what a refused /at reset does, and fix one dead anchor | none | touches only paths .pkgmeta ignores |
| f882608 Docs: test and sim mode re-look 2026-12-31, third run | none | touches only paths .pkgmeta ignores |
| 82f2ca9 Debug coverage: close the second 2026-12-31 plan and check again | none | touches only paths .pkgmeta ignores |
| a0b8313 DC-1: say why a setting refused to be reset, in chat and in the log | patch | player files changed, nothing new named |
| 2673263 Docs: settings review 2026-12-31, third run (coverage, layout, words) | none | touches only paths .pkgmeta ignores |
| a5b2cf5 SETTINGS: put the default last in three Appearance tooltips | patch | player files changed, nothing new named |
| fc743eb Pre-release: the refused simulation's missing log line is reported on LibKa0s | none | touches only paths .pkgmeta ignores |
| e37dc2e Pre-release: the owner's answers to the last list, 2026-12-31 | none | touches only paths .pkgmeta ignores |
| fbef11a docs: sync the living docs again and correct two comment counts | patch | player files changed, nothing new named |
| a5cad79 Docs: test and sim mode re-look 2026-12-31, second run | none | touches only paths .pkgmeta ignores |
| 5925d13 Debug coverage: close the 2026-12-31 plan and check again | none | touches only paths .pkgmeta ignores |
| edf6923 DC-1: say why a setting refused a value, in chat and in the log | patch | player files changed, nothing new named |
| 18ae209 Docs: settings review 2026-12-31, second run (coverage, layout, words) | none | touches only paths .pkgmeta ignores |
| 3f78c96 DEAD:modules/Sim.lua:STEP_DELAY: remove the default pace nothing reads | patch | player files changed, nothing new named |
| 17ba561 Docs: standards audit 2026-12-31 (v2.154.0) | none | touches only paths .pkgmeta ignores |
| b9e9e0c Standard v2.154.0: restamp both quirks catalogs | none | touches only paths .pkgmeta ignores |
| f3e29b9 Pre-release: the owner's answers to the second list, 2026-12-31 | none | touches only paths .pkgmeta ignores |
| 845ef6f SB-SET: Re-vendor LibKa0s v1.152.0; Attach to frame is a plain text box again | patch | reads as a fix, re-vendor or wording change |
| e5584ab README: name Tool window scale under Visibility and fade | patch | player files changed, nothing new named |
| 50631c2 docs: sync the living docs with the code before the release | none | touches only paths .pkgmeta ignores |
| 2ce2046 Docs: test and sim mode re-look 2026-12-31 | none | touches only paths .pkgmeta ignores |
| 0a595ba SIM:2026-12-31:TS-1: the sim's step window follows a new Bar maximum | patch | lowered from minor: a label fix in the sim |
| 75ad3b3 Debug coverage: close the 2026-12-30 plan and check again | none | touches only paths .pkgmeta ignores |
| 422d75b DC-1 to DC-10: say in the log what it could not explain | patch | player files changed, nothing new named |
| 6209f89 Docs: settings review 2026-12-31 (coverage, layout, words) | none | touches only paths .pkgmeta ignores |
| 4c723ba SETTINGS: close the 2026-12-30 review and sweep the docs | patch | player files changed, nothing new named |
| af61f4a SETTINGS D-9: Text's tooltips name defaults and the class color's precedence | patch | player files changed, nothing new named |
| 1472d9b SETTINGS D-8: Bar's tooltips name defaults and the class color's precedence | patch | player files changed, nothing new named |
| 6d951bd SETTINGS D-7: Size and position names its defaults | patch | player files changed, nothing new named |
| 325fe3c SETTINGS D-6: the Appearance band's tooltips | patch | player files changed, nothing new named |
| bc18dbe SETTINGS D-5: Bar update interval, and defaults in Behavior's tooltips | patch | player files changed, nothing new named |
| 23ec4dc SETTINGS D-1: the Fixed by design register | none | touches only paths .pkgmeta ignores |
| a829fb8 SETTINGS D-2: a linked bar is placed from the settings page | minor | raised from patch: a linked bar's Position and Attach settings are on the page for the first time |
| 4c7ec5d SETTINGS D-4: Text gets the headings Font and Placement | patch | player files changed, nothing new named |
| 67c75f3 SIM:2026-12-30:TS-4: a bar changed mid-sim shows the current step at once | none | touches only paths .pkgmeta ignores |
| 266ab0e AT-80: finish the docs pass over the eleven audit items | patch | player files changed, nothing new named |
| 5333c09 AT-103: split the two test files over 1000 lines | none | touches only paths .pkgmeta ignores |
| 5b4cd9a AT-104: measure turning the preview and the simulator off | none | touches only paths .pkgmeta ignores |
| 7b10031 AT-101: split StandDown, which the two new lines took to CCN 19 | patch | lowered from minor: an internal split of `StandDown` |
| f279faf (its trailers are its subject line) SIM:2026-12-30:TS-4, the sim repaints a changed bar | patch | reads as a fix, re-vendor or wording change |
| 430c007 AT-102 + SIM:2026-12-30:TS-1: keep the sim's step window up while a session runs | patch | player files changed, nothing new named |
| 1c5d6c5 AT-101: close the sim's idle step window on stand-down | patch | player files changed, nothing new named |
| c7422fe AT-100: stop a frame pick on stand-down | patch | player files changed, nothing new named |
| 2963fb4 Re-vendor LibKa0s v1.151.1: Attach to frame shows whether it is saved | patch | reads as a fix, re-vendor or wording change |
| 08ddef1 Pre-release: LibKa0s findings filed upstream | none | touches only paths .pkgmeta ignores |
| cbc49cb Pre-release: the owner's answers of 2026-12-31 | none | touches only paths .pkgmeta ignores |
| 8a4a21d Record release checklist 2026-12-31 | none | touches only paths .pkgmeta ignores |
| 450301d README: correct the class color troubleshooting row | patch | player files changed, nothing new named |
| a5ccc1f docs: bring the living docs in line with the code before the release | none | touches only paths .pkgmeta ignores |
| af44330 TS4-1: test and sim re-look 2026-12-30 | none | touches only paths .pkgmeta ignores |
| b1e79b4 Docs: debug coverage check 2026-12-30 | none | touches only paths .pkgmeta ignores |
| a12dd86 Docs: settings review 2026-12-30 (coverage, layout, words) | none | touches only paths .pkgmeta ignores |
| 141c8de Docs: standards audit 2026-12-30 (v2.153.1) | none | touches only paths .pkgmeta ignores |
| 8ccd0e7 Re-vendor LibKa0s v1.150.0 | none | touches only paths .pkgmeta ignores |
| 50633c2 Docs: quirks catalog at standard v2.153.1, with the right AbbreviateNumbers call | none | touches only paths .pkgmeta ignores |
| 1ebafdb R2-AT: re-vendor LibKa0s v1.149.0 and name this addon's own tool windows | patch | reads as a fix, re-vendor or wording change |
| 4618658 Smoke: the owner passed the 2 checks of the 2026-12-28 issue batch | none | touches only paths .pkgmeta ignores |
| 798843c RV-AT: re-vendor LibKa0s v1.148.0 and add Tool window scale | minor | adds the setting `toolScale` |
| 7143e63 Link the README's License, Standard and Tests badges (LibKa0s#174) | patch | player files changed, nothing new named |
| e8862d1 Re-vendor LibKa0s v1.145.0: no change in game | patch | reads as a fix, re-vendor or wording change |
| c1dd972 Re-vendor LibKa0s v1.144.0: WebP is binary, no change in game | none | touches only paths .pkgmeta ignores |
| 3b73a77 Showcase: publish to CurseForge | patch | player files changed, nothing new named |
| 7d13d8a Showcase: render the deck | none | touches only paths .pkgmeta ignores |
| 6b6238f Re-vendor LibKa0s v1.143.0: no visible change | patch | reads as a fix, re-vendor or wording change |

## The release notes

Drafted by the version step, not the owner's words. The de-AI pass was run there.

- Added **Tool window scale** on General → Window. It sizes the debug console, the copy window, the perf panel, the sim's step window and the skin picker, from 0.5 to 2, and leaves the bars alone<br>- You can move a linked bar and attach it to another frame from its **Size and position** tab. The page used to hide those settings while the bar was linked, so you had to drag it or use a slash command<br>- `/at disable` cancels a **Pick a frame** in progress and closes the sim's step window. Until now the overlay stayed up and your next click still attached the bar<br>- Turning on a bar or changing its **Bar maximum** mid-sim shows the current step at once, and the step window can't be closed by its close button or Escape while a sim runs<br>- Renamed **Update throttle** to **Bar update interval**, and more tooltips say the setting's default. When `/at set` or `/at reset` is refused, chat says why

They trace to: 798843c and 1ebafdb; a829fb8; c7422fe and 1c5d6c5; f279faf and 430c007; bc18dbe, 6d951bd, 1472d9b, af61f4a, edf6923 and a0b8313.

No perf sentence: all four suites ran.
