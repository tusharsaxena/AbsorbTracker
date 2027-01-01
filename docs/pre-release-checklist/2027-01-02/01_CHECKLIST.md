# AbsorbTracker: release checklist, 2027-01-02

HEAD 552473be on master. Moment: after-bump. Standard v2.154.0. Carried rows speak of the commit they were read at, and their lists are in the ready record: `git show 0be14b09^:docs/pre-release-checklist/2027-01-02/01_CHECKLIST.md`.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current branch | pass | `git status --porcelain` empty; on master; HEAD and origin/master are both 552473be after `git fetch` |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | carried from the ready record of 2027-01-02: CLAUDE.md:48 v1.152.0 = newest tag at the remote; byte identity rides the commit gate (B4) |
| releasing-§2.B3 | Standard reference current | pass | carried from the ready record of 2027-01-02: TOC, README badge and CLAUDE.md all present; both quirks stamps 2.154.0 = current 2.154.0 |
| releasing-§2.B4 | Four-suite battery | pass | The gate on this tree, in a clone (0be14b09, the same tree as HEAD): Total: 0 warnings / 0 errors in 105 files; 1337 passed, 0 failed, 1 skipped, 1338 total (4 shards); 1337 passed, 0 failed, 1 skipped, 1338 total (4 shards). The battery docs/automated-tests/20270101-023702 for 2.3.0 still covers it (`holds --step tests` prints `holds`) |
| releasing-§2.B5 | Interface numbers current | pass | carried from the ready record of 2027-01-02: AbsorbTracker.toc `120107, 16001`, Retail then Forever as the roster asks; equal to the Live numbers the chain passed (`retail=120107 forever=16001`); 16001 is also clients-§1; `badges_match` true (12.1.7, 1.60.1) |
| releasing-§2.B6 | Quirks catalogs current | pass | carried from the ready record of 2027-01-02: docs/midnight-quirks.md and docs/forever-quirks.md present and expected, both 2.154.0 |
| releasing-§2.B7 | Loads clean on each client | pass | carried from the ready record of 2027-01-02: docs/smoke-tests.md:649 (REL-LOAD-1): "Retail: owner reported pass (2027-01-01); Forever: owner reported pass (2027-01-01)", after the tag's date, 2026-12-26 |
| releasing-§2.B8 | No smoke debt since the tag | pass | carried from the ready record of 2027-01-02: `smoke.blocking` is empty: all 34 checks new or reworded since 2.2.0-release are cleared, 25 of them by 1333073, the owner's word of 2027-01-01 (list below) |
| releasing-§2.B9 | No open critical or high bug | pass | `gh issue list --repo tusharsaxena/AbsorbTracker --state open --label bug` with `severity:critical`, then `severity:high`: both list nothing |
| releasing-§2.B10 | Schema change has an upgrade test | n/a | carried from the ready record of 2027-01-02: The schema did not change: highest step 11 at the tag and at HEAD. The core/Database.lua diff only moves the [Migrate] log lines to the at-enable queue; no step's work, no key and no path changed |
| releasing-§2.B11 | Hot paths have a fresh capture | block (waived by the owner 2027-01-01: "skip perf", no further reason given) | carried from the ready record of 2027-01-02: `OnHealAbsorbChanged` (core/AbsorbTracker.lua:335; 422d75b) and two more combat handlers changed after the newest capture, docs/perf-analysis/20261210-115114 (2026-12-10). The waiver is in the attempt file (322b7c7). Details below |
| releasing-§2.B12 | Version named everywhere | pass | `AbsorbTracker.toc` and the README Version History top row (2027-01-02) say 2.3.0, and so does `core/Namespace.lua:7` |
| releasing-§2.B13 | No doc drift outside the README | pass | Only the files changed since the ready record were looked at, 5 of them: each change is the version number (and its release date), the README row. None misstates the code |
| releasing-§2.B14 | CurseForge page matches the repo | pass | The live project, read on authors.curseforge.com after the last save, against master at 552473be: all 19 fields `same` (`preview` false) |
| releasing-§2.B15 | Test and sim data re-looked at | pass | carried from the ready record of 2027-01-02: docs/automated-tests/20270101-023702/ANALYSIS.md, *Preview and simulation data*: Current. The newest fix list, docs/test-sim/2026-12-31-3/03_FIX_LIST.md, is empty; no P1 row is open |
| releasing-§2.B16 | README passes the README check | pass | carried from the ready record of 2027-01-02: No finding. README.md has not changed since the last record. 240 lines, Usage 1293 words (cap 1500), no sub-section over 300 |
| releasing-§2.B17 | No open MUST deviation at Medium or above | pass | carried from the ready record of 2027-01-02: docs/audits/2026-12-31 (standard 2.154.0): 0 MUST failures. Its one row, AT-94, is a SHOULD graded Low |
| releasing-§2.B18 | The log can explain a bug; no unsafe line | pass | carried from the ready record of 2027-01-02: docs/debug-coverage/2026-12-31-3: `holds --step debug` prints `holds`; its fix list has no row, its plan is closed |
| releasing-§2.W1 | Older smoke debt | warn | carried from the ready record of 2027-01-02: 37 older checks not cleared, all blank (list below) |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | carried from the ready record of 2027-01-02: Bugs: medium 0, low 0. Enhancements 1: #34 Merge absorbs and heal absorbs onto one bar, with distinct overlay colors and styles |
| releasing-§2.W3 | Screenshots older than the look | warn | carried from the ready record of 2027-01-02: `media/screenshots/` last committed 2026-12-27. Newer commits that change the settings pages or the sim: 798843c, a829fb8, 4c7ec5d, bc18dbe, 430c007. The bars look the same. Showcase: captured at dfe28e2 (2026-12-12), 56 UI commits since. Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots. |
| releasing-§2.W4 | Nothing for players changed | pass | carried from the ready record of 2027-01-02: `pkgmeta.nothing_for_players` false: the release would ship changes |
| releasing-§2.W5 | Seed lists current | n/a | carried from the ready record of 2027-01-02: No docs/validate-seeds.md: the addon ships no seed list |
| releasing-§2.W6 | Open MUST deviations graded Low | pass | carried from the ready record of 2027-01-02: None in docs/audits/2026-12-31 |
| releasing-§2.W7 | Noisy debug output, small gaps | pass | carried from the ready record of 2027-01-02: No open row in docs/debug-coverage/2026-12-31-3. 112 lines in a normal session, 2 in a steady state |

## B13: the files changed since the ready record

- `AbsorbTracker.toc`
- `README.md`
- `core/Namespace.lua`
- `docs/module-map.md`
- `docs/slash-dispatch.md`
