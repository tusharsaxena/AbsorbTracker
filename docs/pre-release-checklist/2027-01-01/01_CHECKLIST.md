# AbsorbTracker: release checklist, 2027-01-01 (check, standard v2.154.0)

Last release: 2.2.0-release (2026-12-26), 65 commits since, plus 8 merges. HEAD ae74835 on feat/2026-12-30-pre-release.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `git fetch` ok; `git rev-list --count HEAD..origin/master` 0; `git status --porcelain` empty. On feat/2026-12-30-pre-release (no upstream, not pushed), which this moment allows |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | CLAUDE.md:48 v1.152.0 = newest tag at the remote; byte identity rides the commit gate (B4) |
| releasing-§2.B3 | Standard reference current | pass | TOC, README badge and CLAUDE.md all present; both quirks stamps 2.154.0 = current 2.154.0 |
| releasing-§2.B4 | Four-suite battery | pass | Gate at HEAD: 1337 passed, 0 failed, 1 skipped on Retail and on Forever, and the same for both with `--jobs 4`; `luacheck .` 0/0 in 105 files. Battery: docs/automated-tests/20270101-023702 for 2.3.0 at 8fdb34e, clean tree: lint, tests, perf (45/45 budgets) and complexity `pass`, 0 functions over CCN 15, blindFiles 0, crashedFiles 0; ANALYSIS.md records the Forever pass at 0 failed; `holds --step tests --version 2.3.0` prints `holds` |
| releasing-§2.B5 | Interface numbers current | pass | AbsorbTracker.toc `120107, 16001`, Retail then Forever as the roster asks; equal to the Live numbers the chain passed (`retail=120107 forever=16001`); 16001 is also clients-§1; `badges_match` true (12.1.7, 1.60.1) |
| releasing-§2.B6 | Quirks catalogs current | pass | docs/midnight-quirks.md and docs/forever-quirks.md present and expected, both 2.154.0 |
| releasing-§2.B7 | Loads clean on each client | block | docs/smoke-tests.md:647 (REL-LOAD-1): "Retail: owner reported pass (2026-12-25); Forever: owner reported pass (2026-12-25)". The tag is dated 2026-12-26, so neither run is of this build |
| releasing-§2.B8 | No smoke debt since the tag | block | 32 checks new or reworded since 2.2.0-release; 9 cleared, 23 blank, 0 failed (list below) |
| releasing-§2.B9 | No open critical or high bug | pass | `gh issue list --repo tusharsaxena/AbsorbTracker --state open --label bug` with `severity:critical` and `severity:high`: both empty |
| releasing-§2.B10 | Schema change has an upgrade test | n/a | The schema did not change: highest step 11 at the tag and at HEAD. The core/Database.lua diff only moves the [Migrate] log lines to the at-enable queue; no step's work, no key and no path changed |
| releasing-§2.B11 | Hot paths have a fresh capture | block | Combat event handlers changed since the tag, first among them `OnHealAbsorbChanged` (core/AbsorbTracker.lua:335, UNIT_HEAL_ABSORB_AMOUNT_CHANGED; 422d75b). The newest capture, docs/perf-analysis/20261210-115114 (7147f40, 2026-12-10), is older. No waiver in the attempt file. How small the change is: below |
| releasing-§2.B12 | Version named everywhere | owed | After the bump |
| releasing-§2.B13 | No doc drift outside the README | block | Two stale lines: docs/ARCHITECTURE.md:472 says the largest authored file is `tests/test_sim.lua` at 972 lines and the 1000-1500 band is empty, but `tests/test_debugcoverage.lua` is 1028; docs/smoke-tests.md:21 indexes DIAG-1–62, but the file goes to DIAG-64 (:422). What was checked is below |
| releasing-§2.B14 | CurseForge page matches the repo | owed | docs/curseforge.json is tracked; published (`X-Curse-Project-ID: 1450165`). After the bump: `/dev-copilot:wow-update-curseforge-project apply` |
| releasing-§2.B15 | Test and sim data re-looked at | pass | docs/automated-tests/20270101-023702/ANALYSIS.md, *Preview and simulation data*: Current. The newest fix list, docs/test-sim/2026-12-31-3/03_FIX_LIST.md, is empty; no P1 row is open |
| releasing-§2.B16 | README passes the README check | pass | No finding. 240 lines; counter 198, 162, 144, 224, 150, 170, 215, configuration line 30 (README.md:148), total 1293 (cap 1500); rule by rule below |
| releasing-§2.B17 | No open MUST deviation at Medium or above | pass | docs/audits/2026-12-31 (standard 2.154.0): 0 MUST failures. Its one row, AT-94, is a SHOULD graded Low |
| releasing-§2.B18 | The log can explain a bug; no unsafe line | pass | docs/debug-coverage/2026-12-31-3: `holds --step debug` prints `holds`; its fix list has no row, its plan is closed |
| releasing-§2.W1 | Older smoke debt | warn | 37 older checks not cleared, all blank (list below) |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | Bugs: medium 0, low 0. Enhancements 1: #34 Merge absorbs and heal absorbs onto one bar, with distinct overlay colors and styles |
| releasing-§2.W3 | Screenshots older than the look | warn | `media/screenshots/` last committed 2026-12-27. Newer commits that change the settings pages or the sim: 798843c, a829fb8, 4c7ec5d, bc18dbe, 430c007. The bars look the same. Showcase: captured at dfe28e2 (2026-12-12), 56 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Nothing for players changed | pass | `pkgmeta.nothing_for_players` false: the release would ship changes |
| releasing-§2.W5 | Seed lists current | n/a | No docs/validate-seeds.md: the addon ships no seed list |
| releasing-§2.W6 | Open MUST deviations graded Low | pass | None in docs/audits/2026-12-31 |
| releasing-§2.W7 | Noisy debug output, small gaps | pass | No open row in docs/debug-coverage/2026-12-31-3. 112 lines in a normal session, 2 in a steady state |

Verdict: blocked by B7, B8, B11, B13.

## B4, the commit gate

CLAUDE.md writes the sharded runs as `--jobs auto`; they were run with `--jobs 4` to leave the machine room. Everything went through `ka0s-bounded`.

## Smoke checks new since 2.2.0-release and not cleared (B8)

All blank. Lines are docs/smoke-tests.md's.

| Check | Line | Why it counts |
|---|---|---|
| PANEL-13 | 86 | new since the tag |
| PROFILE-19 | 112 | new since the tag |
| STATE-6 | 123 | new since the tag |
| STATE-7 | 124 | new since the tag |
| LOOK-24 | 202 | reworded since the tag |
| LOOK-42 | 219 | new since the tag |
| LOOK-43 | 220 | new since the tag |
| LOOK-44 | 221 | new since the tag |
| LOOK-45 | 222 | new since the tag |
| LOOK-46 | 223 | new since the tag |
| FADE-14 | 301 | new since the tag |
| MIGRATE-9 | 311 | new since the tag |
| SIM-3 | 357 | reworded since the tag |
| SIM-4 | 358 | reworded since the tag |
| SIM-5 | 359 | reworded since the tag |
| SIM-18 | 372 | new since the tag |
| SIM-19 | 373 | new since the tag |
| DIAG-59 | 417 | new since the tag |
| DIAG-60 | 418 | new since the tag |
| DIAG-61 | 419 | new since the tag |
| DIAG-62 | 420 | new since the tag |
| DIAG-63 | 421 | new since the tag |
| DIAG-64 | 422 | new since the tag |

Cleared: PANEL-3, PANEL-6, PANEL-11, COMBAT-1, LOOK-15, LOOK-17, FADE-12, FADE-13, LAUNCH-3.

## Older open smoke checks (W1), all blank

- INSTALL (1): INSTALL-2 (:49)
- PROFILE (2): PROFILE-17 (:110), PROFILE-18 (:111)
- BAR (7): BAR-17 (:157), BAR-18 (:158), BAR-24 (:164), BAR-25 (:165), BAR-27 (:167), BAR-28 (:168), BAR-29 (:169)
- LOOK (5): LOOK-7 (:185), LOOK-8 (:186), LOOK-20 (:198), LOOK-21 (:199), LOOK-25 (:203)
- SKIN (10): SKIN-5 (:233), SKIN-11 (:239), SKIN-17 (:245), SKIN-33 (:261), SKIN-34 (:262), SKIN-44 (:272), SKIN-45 (:273), SKIN-46 (:274), SKIN-48 (:276), SKIN-49 (:277)
- MIGRATE (3): MIGRATE-2 (:308), MIGRATE-7 (:309), MIGRATE-8 (:310)
- DIAG (5): DIAG-1 (:338), DIAG-52 (:410), DIAG-54 (:412), DIAG-55 (:413), DIAG-56 (:414)
- SIM (3): SIM-6 (:360), SIM-7 (:361), SIM-8 (:362)
- GLYPH (1): GLYPH-1 (:29)

## Hot paths (B11)

Base: 2.2.0-release, later than the newest capture.

Changed handlers, all in core/AbsorbTracker.lua and all by 422d75b (the debug coverage work):

- `OnHealAbsorbChanged` (:335), UNIT_HEAL_ABSORB_AMOUNT_CHANGED. It now asks whether the unit is the player and logging is on; only then does it count the event and call `traceHealAbsorb` (:314).
- `OnEnterCombat` (:411) and `OnLeaveCombat` (:444), once a fight each: one more counter reset, and a longer log line behind the same gate. `Attach.LeaveCombat` (modules/Attach.lua:333) adds two log calls when a re-attach was held.

With logging off the added cost is that one test per heal absorb event. The row still blocks, because the exemption covers a handler that runs only while a debug mode is on, and this one runs in play. The offline suite puts the API calls and bytes per iteration level with 2.2.0, but it cannot stand in for the capture. This is a fair candidate for a waiver.

Judged not a hot path:

- core/Database.lua, core/SkinSetup.lua, core/DebugLogSetup.lua, core/WidgetsSetup.lua, defaults/Profile.lua: login, log lines, stubs, a default.
- core/Lifecycle.lua and the rest of modules/Attach.lua: the stand-down, the pick and the placing of a bar. The `OnUpdate` in both diffs is in a comment; the picker's own handler did not change.
- modules/Display.lua: the anchoring of a bar, and one call at the end of the APPEARANCE pass. modules/Sim.lua: the sim only. modules/Diagnostics.lua: the report. settings/: pages and verbs.
- LibKa0s, 32 files: no added or removed line sets an `OnUpdate`, registers an event or hooks a game tooltip. WidgetsSaveBox.lua is new and this addon does not use it.

## B13, what was checked

- Links and anchors in the 27 live docs: all resolve. The Documentation map against `docs/`: every doc has its row.
- The line counts in docs/module-map.md: all equal the files.
- Paths and `file:line` citations in the docs and in the addon's comments: no line past the end of its file, and the eleven rows of docs/settings-panel.md, *Fixed by design*, cite the right code. Names that resolve to nothing here are removed files named as such, or files of LibKa0s and the standard.
- The 21 rows of `NS.COMMANDS` (settings/Slash.lua:74-138) against docs/slash-dispatch.md and docs/ARCHITECTURE.md.
- Counts: docs/test-cases.md:1658, the README badge and the gate agree on 1337. The smoke index agrees with the file apart from the DIAG row.
- Exports with no caller: test seams and the library stubs the kit's parity test asks for; nothing new.

## B16, the README check

| Rule | Result |
|---|---|
| H1, badges (Midnight 12.1.7, Forever 1.60.1, Tests 1337/1337), description, clients sentence | pass |
| Usage: seven sub-sections, no lead, no table, first-run path first, skin sentence, configuration line | pass |
| How the bar works, FAQ, Troubleshooting, Reporting a bug, Issues | pass |
| Version History, top row 2.2.0 = the TOC | pass |
| Credits (Phosphor, Open Iconic), no library inventory, no logo, no numbered list, no placeholder | pass |
| Slash parity both ways, links and anchors | pass |
