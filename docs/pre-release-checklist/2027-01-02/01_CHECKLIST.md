# AbsorbTracker: release checklist, 2027-01-02

Last release: 2.2.0-release (2026-12-26), 80 commits since, merges included. HEAD 3aacf577 on feat/2026-12-30-pre-release. Moment: check. Standard v2.154.0.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `git status --porcelain` empty; after `git fetch`, `git rev-list --count HEAD..origin/master` prints 0; on feat/2026-12-30-pre-release |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | CLAUDE.md:48 v1.152.0 = newest tag at the remote; byte identity rides the commit gate (B4) |
| releasing-§2.B3 | Standard reference current | pass | TOC, README badge and CLAUDE.md all present; both quirks stamps 2.154.0 = current 2.154.0 |
| releasing-§2.B4 | Four-suite battery | pass | The gate at HEAD 3aacf577, in a clone of that commit: Total: 0 warnings / 0 errors in 105 files; Retail 1337 passed, 0 failed, 1 skipped, 1338 total (4 shards); Forever 1337 passed, 0 failed, 1 skipped, 1338 total (4 shards). The battery, docs/automated-tests/20270101-023702 for 2.3.0, still covers the tree (`holds --step tests` prints `holds`): only documents changed since |
| releasing-§2.B5 | Interface numbers current | pass | AbsorbTracker.toc `120107, 16001`, Retail then Forever as the roster asks; equal to the Live numbers the chain passed (`retail=120107 forever=16001`); 16001 is also clients-§1; `badges_match` true (12.1.7, 1.60.1) |
| releasing-§2.B6 | Quirks catalogs current | pass | docs/midnight-quirks.md and docs/forever-quirks.md present and expected, both 2.154.0 |
| releasing-§2.B7 | Loads clean on each client | pass | docs/smoke-tests.md:649 (REL-LOAD-1): "Retail: owner reported pass (2027-01-01); Forever: owner reported pass (2027-01-01)", after the tag's date, 2026-12-26 |
| releasing-§2.B8 | No smoke debt since the tag | pass | `smoke.blocking` is empty: all 34 checks new or reworded since 2.2.0-release are cleared, 25 of them by 1333073, the owner's word of 2027-01-01 (list below) |
| releasing-§2.B9 | No open critical or high bug | pass | `gh issue list --repo tusharsaxena/AbsorbTracker --state open --label bug` with `severity:critical` and `severity:high`: both empty |
| releasing-§2.B10 | Schema change has an upgrade test | n/a | The schema did not change: highest step 11 at the tag and at HEAD. The core/Database.lua diff only moves the [Migrate] log lines to the at-enable queue; no step's work, no key and no path changed |
| releasing-§2.B11 | Hot paths have a fresh capture | block (waived by the owner 2027-01-01: "skip perf", no further reason given) | `OnHealAbsorbChanged` (core/AbsorbTracker.lua:335; 422d75b) and two more combat handlers changed after the newest capture, docs/perf-analysis/20261210-115114 (2026-12-10). The waiver is in the attempt file (322b7c7). Details below |
| releasing-§2.B12 | Version named everywhere | owed | After the bump |
| releasing-§2.B13 | No doc drift outside the README | pass | The sync-docs analysis was run over the whole addon again on 2027-01-02. What it found wrong in the live docs is fixed in the commits named below the table. Stale code comments: ruled by the owner 2027-01-02: leave (LibKa0s#193) |
| releasing-§2.B14 | CurseForge page matches the repo | owed | docs/curseforge.json is tracked; published (`X-Curse-Project-ID: 1450165`). After the bump: `/dev-copilot:wow-update-curseforge-project apply` |
| releasing-§2.B15 | Test and sim data re-looked at | pass | docs/automated-tests/20270101-023702/ANALYSIS.md, *Preview and simulation data*: Current. The newest fix list, docs/test-sim/2026-12-31-3/03_FIX_LIST.md, is empty; no P1 row is open |
| releasing-§2.B16 | README passes the README check | pass | No finding. README.md has not changed since the last record. 240 lines, Usage 1293 words (cap 1500), no sub-section over 300 |
| releasing-§2.B17 | No open MUST deviation at Medium or above | pass | docs/audits/2026-12-31 (standard 2.154.0): 0 MUST failures. Its one row, AT-94, is a SHOULD graded Low |
| releasing-§2.B18 | The log can explain a bug; no unsafe line | pass | docs/debug-coverage/2026-12-31-3: `holds --step debug` prints `holds`; its fix list has no row, its plan is closed |
| releasing-§2.W1 | Older smoke debt | warn | 37 older checks not cleared, all blank (list below) |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | Bugs: medium 0, low 0. Enhancements 1: #34 Merge absorbs and heal absorbs onto one bar, with distinct overlay colors and styles |
| releasing-§2.W3 | Screenshots older than the look | warn | `media/screenshots/` last committed 2026-12-27. Newer commits that change the settings pages or the sim: 798843c, a829fb8, 4c7ec5d, bc18dbe, 430c007. The bars look the same. Showcase: captured at dfe28e2 (2026-12-12), 56 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Nothing for players changed | pass | `pkgmeta.nothing_for_players` false: the release would ship changes |
| releasing-§2.W5 | Seed lists current | n/a | No docs/validate-seeds.md: the addon ships no seed list |
| releasing-§2.W6 | Open MUST deviations graded Low | pass | None in docs/audits/2026-12-31 |
| releasing-§2.W7 | Noisy debug output, small gaps | pass | No open row in docs/debug-coverage/2026-12-31-3. 112 lines in a normal session, 2 in a steady state |

## What changed since the last record (2027-01-01, at 2be43bc1)

Only documents. Every row but B1, B4, B13 and B16 is carried, and the facts behind them were read again for this record.

- 3aacf57 Docs: last sync before 2.3.0 (composed row count, the throttle row's onChange, Tool window scale in the page tables, the launcher step at login)

## The last docs sync

- 3aacf57 Docs: last sync before 2.3.0 (composed row count, the throttle row's onChange, Tool window scale in the page tables, the launcher step at login)

Left by the owner until after 2.3.0, LibKa0s#193: about nine files say "three bars"; there are six now (for example `settings/General.lua:84`, `modules/Bar.lua:78`, `core/Data.lua:391`)

# The lists of the last record, carried

Where these name a count, a line or a HEAD, they speak of 2be43bc1.

Verdict: ready. B11 is waived; B12 and B14 are owed after the bump.

## B4, the commit gate

Run at 2be43bc on a clean tree, 2027-01-01:

| Command | Result |
|---|---|
| `lua tests/run.lua` | 1337 passed, 0 failed, 1 skipped, 1338 total; exit 0 |
| `KA0S_KIT_CLIENT=forever lua tests/run.lua` | 1337 passed, 0 failed, 1 skipped, 1338 total; exit 0 |
| `lua tests/run.lua --jobs 4` | 1337 passed, 0 failed, 1 skipped, 1338 total (4 shards); exit 0 |
| `KA0S_KIT_CLIENT=forever lua tests/run.lua --jobs 4` | 1337 passed, 0 failed, 1 skipped, 1338 total (4 shards); exit 0 |
| `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` | 0 warnings / 0 errors in 105 files; exit 0 |

CLAUDE.md writes the sharded runs as `--jobs auto`. They ran with 4 shards here because other repos' gates shared the machine. The one skip is the kit's case for an addon that opts out of logging in its report, which this one does not.

## Smoke checks new since 2.2.0-release (B8)

All 34 are cleared. By the owner's word, 2027-01-01 (1333073): PANEL-10, PANEL-13, PROFILE-19, STATE-6, STATE-7, LOOK-24, LOOK-42 to LOOK-46, SKIN-3, FADE-14, MIGRATE-9, SIM-3, SIM-4, SIM-5, SIM-18, SIM-19, DIAG-59 to DIAG-64. Before that: PANEL-3, PANEL-6, PANEL-11, COMBAT-1, LOOK-15, LOOK-17, FADE-12, FADE-13, LAUNCH-3.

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

With logging off the added cost is that one test per heal absorb event. The row still blocks, because the exemption covers a handler that runs only while a debug mode is on, and this one runs in play. The offline suite puts the API calls and bytes per iteration level with 2.2.0, but it cannot stand in for the capture. The owner waived it on 2027-01-01; the waiver ends with the release tag.

Judged not a hot path:

- core/Database.lua, core/SkinSetup.lua, core/DebugLogSetup.lua, core/WidgetsSetup.lua, defaults/Profile.lua: login, log lines, stubs, a default.
- core/Lifecycle.lua and the rest of modules/Attach.lua: the stand-down, the pick and the placing of a bar. The `OnUpdate` in both diffs is in a comment; the picker's own handler did not change.
- modules/Display.lua: the anchoring of a bar, and one call at the end of the APPEARANCE pass. modules/Sim.lua: the sim only. modules/Diagnostics.lua: the report. settings/: pages and verbs.
- LibKa0s, 32 files: no added or removed line sets an `OnUpdate`, registers an event or hooks a game tooltip. WidgetsSaveBox.lua is new and this addon does not use it.

## B13, what was checked

The first run of the day checked everything below at ae74835, and the second read the two lines corrected since. Only this record changed after that.

- Links and anchors in the 27 live docs: all resolve. The Documentation map against `docs/`: every doc has its row.
- The line counts in docs/module-map.md: all equal the files.
- Paths and `file:line` citations in the docs and in the addon's comments: no line past the end of its file, and the eleven rows of docs/settings-panel.md, *Fixed by design*, cite the right code. Names that resolve to nothing here are removed files named as such, or files of LibKa0s and the standard.
- The 21 rows of `NS.COMMANDS` (settings/Slash.lua:74-138) against docs/slash-dispatch.md and docs/ARCHITECTURE.md.
- Counts: docs/test-cases.md:1658, the README badge and the gate agree on 1337. The smoke index agrees with the file.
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
