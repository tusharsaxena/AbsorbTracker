# AbsorbTracker: release checklist, 2026-12-31 (check, standard v2.153.1)

Last release: 2.2.0-release (2026-12-26), 17 commits since, plus 8 merges. HEAD 450301d on feat/2026-12-30-pre-release.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `git fetch` ok; `git rev-list --count HEAD..origin/master` 0; `branch.dirty` empty. On feat/2026-12-30-pre-release (no upstream, not pushed), which this moment allows |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | CLAUDE.md:48 v1.150.0 = newest tag at the remote; byte identity rides the B4 commit gate |
| releasing-§2.B3 | Standard reference current | pass | TOC, README badge and CLAUDE.md all present; both quirks stamps 2.153.1 = current 2.153.1 |
| releasing-§2.B4 | Four-suite battery | block | Quick gate at HEAD green: `ka0s-bounded lua tests/run.lua` 1301 passed, 0 failed, 1 skipped; `KA0S_KIT_CLIENT=forever` the same; both again with `--jobs auto`, the same; `ka0s-bounded luacheck .` 0/0 in 103 files. Battery: `holds --step tests --version 2.3.0` says "there is no release battery for 2.3.0 under docs/automated-tests/" (newest is 20261226-134101, release 2.2.0). The tests step held it back while seven questions block (list below); its trial was green |
| releasing-§2.B5 | Interface numbers current | pass | AbsorbTracker.toc `120107, 16001`, retail then forever as the roster asks; Retail 120107 and Forever 16001 = the Live numbers the chain passed (`retail=120107 forever=16001`); 16001 is also clients-§1; `badges_match` true (12.1.7, 1.60.1) |
| releasing-§2.B6 | Quirks catalogs current | pass | docs/midnight-quirks.md and docs/forever-quirks.md present and expected, both 2.153.1 |
| releasing-§2.B7 | Loads clean on each client | block | docs/smoke-tests.md:619 REL-LOAD-1, Result at :623: Retail and Forever both "owner reported pass (2026-12-25)". The tag is dated 2026-12-26, so neither run is of this release's build |
| releasing-§2.B8 | No smoke debt since the tag | block | 5 checks new since 2.2.0-release; 2 are blank: FADE-14 (docs/smoke-tests.md:292), SIM-4 (:348) |
| releasing-§2.B9 | No open critical or high bug | pass | `gh issue list --repo tusharsaxena/AbsorbTracker --state open --label bug` with `severity:critical` and `severity:high`: both empty |
| releasing-§2.B10 | Schema change has an upgrade test | n/a | `schema.changed` false: highest step 11 at the tag and at HEAD, no migration or database file changed |
| releasing-§2.B11 | Hot paths have a fresh capture | n/a | No `OnUpdate`, combat event handler or consumed tooltip fill changed since 2.2.0-release (list below) |
| releasing-§2.B12 | Version named everywhere | owed | After the bump |
| releasing-§2.B13 | No doc drift outside the README | block | Report-only pass: docs/schema.md:542 links to `common-tasks.md#add-a-new-setting`, and no heading has that anchor (docs/common-tasks.md:5 is "Add a new setting (General page …)"). AT-80 is unanswered, and what is left of it is the stale count in the comment at core/DebugLogSetup.lua:238 and docs/lifecycle.md:64, which follows AT-100 and AT-101. What was checked is listed below |
| releasing-§2.B14 | CurseForge page matches the repo | owed | docs/curseforge.json is tracked; published (`X-Curse-Project-ID: 1450165`). After the bump: `/dev-copilot:wow-update-curseforge-project apply` |
| releasing-§2.B15 | Test and sim data re-looked at | block | No release bundle for 2.3.0 to carry the section (B4). The re-look itself ran (docs/test-sim/2026-12-30/), and its P1 row TS-1 is open: docs/test-sim/2026-12-30/03_FIX_LIST.md:8, modules/Sim.lua:318 still passes no `close` |
| releasing-§2.B16 | README passes the README check | block | One finding, unanswered: `README:Tool window scale` (README.md:113). The setting is new since the tag and the README never names it. The shape checks pass: 238 lines; counter 198, 162, 144, 214, 109, 170, 215, configuration line 30 (README.md:146), total 1242; no lead, table, numbered list or placeholder; links resolve; Tests badge 1301/1301 = docs/test-cases.md:1614 |
| releasing-§2.B17 | No open MUST deviation at Medium or above | block | docs/audits/2026-12-30 (standard 2.153.1); `audit.claimed` empty. Open at HEAD: AT-100 (Medium), `StandDown` (core/Lifecycle.lua:87) never stops the pick started at modules/Attach.lua:245; AT-101 (Medium), `NS.SimStop` (modules/Sim.lua:268) acts only on a running session |
| releasing-§2.B18 | The log can explain a bug; no unsafe line | block | docs/debug-coverage/2026-12-30: `holds --step debug` prints `holds`. Four blocking rows open: DC-1 modules/Attach.lua:115, DC-2 core/AbsorbTracker.lua:153, DC-3 core/Database.lua:492, DC-4 core/Database.lua:16. None has a ruling or a commit |
| releasing-§2.W1 | Older smoke debt | warn | 38 older checks not cleared (list below) |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | Bugs: medium 0, low 0. Enhancements 1: #34 Merge absorbs and heal absorbs onto one bar, with distinct overlay colors and styles |
| releasing-§2.W3 | Screenshots older than the look | warn | `media/screenshots/` last committed 2026-12-27; 798843c (2026-12-28) added a row to General → Window. No other commit since changes the look. Showcase: captured at dfe28e2 (2026-12-12), 34 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Nothing for players changed | pass | `pkgmeta.nothing_for_players` false: the release would ship changes |
| releasing-§2.W5 | Seed lists current | n/a | No docs/validate-seeds.md: the addon ships no seed list |
| releasing-§2.W6 | Open MUST deviations graded Low | warn | 6: AT-102 (step window not pinned), AT-103 (two test files past 1000 lines), AT-104 (stop transitions unmeasured), AT-80 (docs; mostly fixed by a5ccc1f), AT-100a and AT-101a (missing tests) |
| releasing-§2.W7 | Noisy debug output, small gaps | warn | 8 open. In the addon, 6 missing traces: DC-5 settings/Slash.lua:605, DC-6 modules/Attach.lua:282, DC-7 modules/Display.lua:229, DC-8 modules/Attach.lua:227, DC-9 core/AbsorbTracker.lua:309, DC-10 core/SkinSetup.lua:341. For LibKa0s, 2: L-1 libs/LibKa0s/DebugLogTiming.lua:121, L-2 libs/LibKa0s/OptionsWidgets.lua:1008. Counts: 101 lines in a normal session, 2 in a steady state, 132 in the report |

## What holds the battery back (B4)

- `AT-100` (modules/Attach.lua:245)
- `AT-101` (modules/Sim.lua:268)
- `DEBUG:unsafe:modules/Attach.lua:NoteResolve` (modules/Attach.lua:115)
- `DEBUG:unsafe:core/AbsorbTracker.lua:noteRejected` (core/AbsorbTracker.lua:153)
- `DEBUG:missing:core/Database.lua:RunMigrations` (core/Database.lua:492)
- `DEBUG:missing:core/Database.lua:InitDB:OnProfileDeleted` (core/Database.lua:16)
- `SIM:2026-12-30:TS-1` (docs/test-sim/2026-12-30/03_FIX_LIST.md:8)

## Smoke checks new since 2.2.0-release (B8)

| Check | Where | Why it counts | State |
|---|---|---|---|
| FADE-12 | docs/smoke-tests.md:290 | new since tag | cleared |
| FADE-13 | docs/smoke-tests.md:291 | new since tag | cleared |
| FADE-14 | docs/smoke-tests.md:292 | new since tag | blank |
| LAUNCH-3 | docs/smoke-tests.md:313 | id line changed since tag | cleared |
| SIM-4 | docs/smoke-tests.md:348 | id line changed since tag | blank |

## Older open smoke checks (W1), all blank

- INSTALL (1): INSTALL-2 (:49)
- PROFILE (2): PROFILE-17 (:109), PROFILE-18 (:110)
- BAR (7): BAR-17 (:153), BAR-18 (:154), BAR-24 (:160), BAR-25 (:161), BAR-27 (:163), BAR-28 (:164), BAR-29 (:165)
- LOOK (5): LOOK-7 (:181), LOOK-8 (:182), LOOK-20 (:194), LOOK-21 (:195), LOOK-25 (:199)
- SKIN (10): SKIN-5 (:224), SKIN-11 (:230), SKIN-17 (:236), SKIN-33 (:252), SKIN-34 (:253), SKIN-44 (:263), SKIN-45 (:264), SKIN-46 (:265), SKIN-48 (:267), SKIN-49 (:268)
- MIGRATE (3): MIGRATE-2 (:299), MIGRATE-7 (:300), MIGRATE-8 (:301)
- DIAG (5): DIAG-1 (:328), DIAG-52 (:398), DIAG-54 (:400), DIAG-55 (:401), DIAG-56 (:402)
- SIM (4): SIM-5 (:349), SIM-6 (:350), SIM-7 (:351), SIM-8 (:352)
- GLYPH (1): GLYPH-1 (:615)

Line numbers are docs/smoke-tests.md's.

## Files read for the hot paths (B11)

Base: 2.2.0-release, later than the newest capture (docs/perf-analysis/20261210-115114).

- The addon's own: defaults/Profile.lua, modules/Display.lua, settings/General.lua, settings/OptionsSetup.lua. A default, the Tool window scale row and comments.
- LibKa0s, 30 files: CalloutSettings.lua, Charts.lua, ChartsHeatmap.lua, ChartsRender.lua, DebugLog.lua, DebugLogWindow.lua, ExportWindow.lua, IconBrowser.lua, OptionsAppearance.lua, OptionsCompose.lua, OptionsComposeMaster.lua, OptionsDefaultLine.lua, OptionsSkinPicker.lua, OptionsWidgets.lua, OptionsWindowTab.lua, PerfPanel.lua, SimPanel.lua, SimPanelRender.lua, StepperIndex.lua, TooltipBlockRoles.lua, Verdict.lua, VerdictCollect.lua, VerdictConstants.lua, VerdictFacts.lua, VerdictScore.lua, VerdictSettings.lua, WaypointArrowSettings.lua, WidgetsCopyWindow.lua, WidgetsMarker.lua, WidgetsToolScale.lua. No added or removed line sets an `OnUpdate`, registers an event or hooks a tooltip. The one file with an `OnUpdate`, OptionsSkinPicker.lua, changed only where it places its window. The scale is applied when a window is built, shown or its setting changes.
- TooltipBlockRoles.lua gained tooltip lines (`Header`, `Gap`, `Hint`), but this addon does not use that library.

## What B13 checked

Links and anchors in every live doc; the Documentation map against `docs/`, both ways; the 103 line counts in docs/module-map.md; the slash verbs in `NS.COMMANDS` against docs/slash-dispatch.md; paths named in the addon's own comments (those that do not resolve name removed files on purpose, or files in another repo); exports with no caller (four `__` members kept for tests, none new). Prose counts were spot-checked only: the docs step corrected them in a5ccc1f, and nothing but README.md and the attempt file changed after it.

Comments with a stale count, left as they are: core/DebugLogSetup.lua:238 (AT-80), and settings/Slash.lua:87 with "three bars" in several files (the audit's Info entries I-2 and I-3). The citation check does not cover counts in comments.
