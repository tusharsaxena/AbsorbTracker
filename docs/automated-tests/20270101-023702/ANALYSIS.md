# Analysis — 20270101-023702

- **Addon:** AbsorbTracker 2.2.0 → 2.3.0 (release run)
- **Verdict:** green
- **Commit:** 8fdb34e (feat/2026-12-30-pre-release)
- **Previous run:** 20261226-134101 (the 2.2.0 release run)

## Headline

**Release gate passed for 2.3.0.** All four suites pass on a clean tree, no function is above CCN 15, and there are no blind or crashed files ([`manifest.json`](manifest.json)). The headless suite also passes under the Forever profile. The addon grew by 41 cases and 1133 NLOC since 2.2.0 with no rise in average complexity. One test file, `tests/test_debugcoverage.lua`, newly entered the 1000–1500 line band; nothing blocks the release.

| Gate | Result | Detail |
|---|---|---|
| Lint | PASS | 0 warnings / 0 errors in 105 files |
| Tests (Retail) | PASS | 0 failed of 1338 |
| Forever tests | PASS | 0 failed of 1338 (1337 passed, 1 skipped) |
| Perf | PASS | 8 scenarios, frame budgets 45/45 |
| Complexity | PASS | ran; lizard 1.24.0 |
| CCN <= 15 | PASS | 0 functions over 15, max CCN 14 |
| Sighted | PASS | blindFiles 0, crashedFiles 0 |

## Suites

| Suite | Status | Result | Artifact | Moved since 20261226-134101 |
|---|---|---|---|---|
| lint | pass (gates the run and the commit) | 0 warnings / 0 errors in 105 files | [`lint.txt`](lint.txt) | 103 → 105 files, still 0/0 |
| tests | pass (gates the run and the commit) | 1337 passed, 1 skipped, 0 failed, 1338 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 1297 → 1338 cases |
| perf | pass (recorded; gates the tag, not the commit) | 8 scenarios, budgets 45/45 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 42 → 45 budget checks |
| complexity | pass (recorded; gates the tag, not the commit) | see below | [`complexity.txt`](complexity.txt) | max CCN 15 → 14, averages level |

The Forever figure is from the console of `KA0S_KIT_CLIENT=forever lua tests/run.lua`, run on the same commit straight after this bundle. That run writes no artifact.

| Metric | Value |
|---|---|
| Total NLOC | 25806 |
| Functions | 4008 |
| Avg NLOC / function | 6.3 |
| Avg CCN | 1.8 |
| Max CCN | 14 |
| Avg tokens / function | 49.9 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 1 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

Every suite is a clean pass. The one skipped case is the diagnostics contract for an addon that opts out of logging. This addon keeps the default, so the case does not apply, and the case above it in [`tests.txt`](tests.txt) holds the behavior.

## What moved

- **lint:** two more files in scope, still 0/0.
- **tests:** 41 more cases. The largest growth is `test_debugcoverage` (23 → 40), then `test_disabled` (23 → 29), `test_sim` (42 → 46) and `test_fade` (12 → 15). `5333c09` (AT-103) also moved cases out of `test_display` and `test_schema` into `test_display_preview` and `test_schema_integrity`.
- **perf, scenarios:** API calls and bytes per iteration match the previous run in all eight. Every ms figure is lower, which reads as a quieter machine rather than faster code.
- **perf, frame budgets:** 45 checks, none over. `previewStop`, `simStop` and `unitPickTargetLinked` are new. The largest window opening is `skinPickerFirstOpen` at 1.496 ms of 100, and the largest frame-class check is `reportDiagnostics` at 2.847 ms of 32. The headless mocks understate a frame's cost in the client, so what these checks hold is the deterministic counts (bytes, API calls, frames, widgets and report lines), and each check has ceilings for those.
- **perf, ceilings:** several were re-pinned since 2.2.0, each with its cause written in `tests/perf.lua`. The visible rise is `appearanceTabText`, 29 → 35 widgets, for the Font and Placement headings. `simStart` went from 21 to 23 API calls because the step window's close mark is taken away as a session starts.
- **complexity:** NLOC 24673 → 25806 and functions 3801 → 4008, while average NLOC went from 6.4 to 6.3 and average CCN stayed at 1.8. The addon grew and did not get denser. `StandDown` (`core/Lifecycle.lua:100`), the one function at 15 last time, is at 14 after `7b10031` split it. `addUnitRows` (`settings/Appearance.lua:537`) is now at 14 too.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `tests/test_debugcoverage.lua` | 1028 | **Newly crossed. Accepted — watch** (first release run). One subject, the debug log's coverage: 221 functions, avg CCN 1.3, max 6, so the length is case count, not tangle. Re-check at 1300 |

`tests/test_display.lua` and `tests/test_schema.lua`, both owed a fix last time, left the band when `5333c09` split them.

## Preview and simulation data

- **Answer:** Current
- **Asked:** 2027-01-01, by `/dev-copilot:wow-pre-release`. Read from `docs/test-sim/2026-12-31-3/`, made for this release at `82f2ca9`; it still holds.
- **Files reviewed:** the unlock preview in `modules/Display.lua`; the simulator in `modules/Sim.lua`; their suites, among them `tests/test_sim.lua`, `tests/test_display.lua`, `tests/test_bar_max.lua` and `tests/test_disabled.lua`. The addon has no test mode of its own.
- **Commits since the previous release touching them:** 9 (merges left out; `<since>` is the `2.2.0-release` tag), 6 of them in the two modules.
- **Note:** The newest look found nothing to fix and has no open row. Earlier looks for this same release did change the simulator: `430c007` keeps the step window up during a session, `f279faf` shows the current step at once when a bar changes, and `0a595ba` relabels the steps after a new Bar maximum. No P1 or P2 row is open. Side findings SF-B, SF-D and SF-E are carried in `docs/test-sim/2026-12-31/03_FIX_LIST.md`.

## Actions

1. `tests/test_debugcoverage.lua`: split it by subject if it reaches 1300 lines or is still in the band at a third release run. New here, no tracking yet.
