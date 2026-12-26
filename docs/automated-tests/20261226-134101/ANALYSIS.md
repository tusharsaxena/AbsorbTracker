# Analysis — 20261226-134101

- **Addon:** AbsorbTracker 2.1.1 → 2.2.0 (release run)
- **Verdict:** green
- **Commit:** 7709353 (master)
- **Previous run:** 20261226-111325 (the 2.1.1 release run, earlier today)

## Headline

This is the 2.2.0 release run. The owner ruled on 2026-12-26 that every addon ships as 2.2.0, so the untagged 2.1.1 release is re-versioned rather than followed by a new one; the code is the same. All four suites pass on a clean tree under the Retail profile, no function is above CCN 15, and there are no blind or crashed files ([`manifest.json`](manifest.json)), so all six release-gate conditions hold. The headless suite also passes under the Forever profile: 1296 passed, 1 skipped, 0 failed, 1297 total (console of `KA0S_KIT_CLIENT=forever lua tests/run.lua`, which writes no bundle). The two test files in the 1000–1500 band are still owed a fix or a tracked deviation ID.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261226-111325 |
|---|---|---|---|---|
| lint | pass (gates the run and the commit) | 0 warnings / 0 errors in 103 files | [`lint.txt`](lint.txt) | unchanged |
| tests | pass (gates the run and the commit) | 1296 passed, 1 skipped, 0 failed, 1297 total (Retail). Forever: 1296 passed, 1 skipped, 0 failed, 1297 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | unchanged at 1297 cases |
| perf | pass (recorded; gates the tag, not the commit) | 8 scenarios, budgets 42/42 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | API and byte figures unchanged; ms figures slower across the board (machine load, see below) |
| complexity | pass (recorded; gates the tag, not the commit) | see below | [`complexity.txt`](complexity.txt) | unchanged: NLOC 24673, functions 3801, avg CCN 1.8, max 15 |

| Metric | Value |
|---|---|
| Total NLOC | 24673 |
| Functions | 3801 |
| Avg NLOC / function | 6.4 |
| Avg CCN | 1.8 |
| Max CCN | 15 |
| Avg tokens / function | 50.1 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 2 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

Every suite is a clean pass.

## What moved

- **Code:** nothing. The three commits since the previous run (`7582b2c` Release 2.1.1, `d306885` its Version History row, `7709353` the pre-release record) touch only the version strings, the README and docs.
- **lint, tests, complexity:** identical figures.
- **perf:** the same 8 scenarios with identical API and byte figures; ms/iter moved in both directions with no code change (`paintBars` 0.03101 → 0.04194, `appearancePass` 0.539 → 0.767, `bgClassSwap` 0.00343 → 0.00240), so the swing is machine load from the release runs going on in parallel, not a regression. All 42 frame-budget checks within.
- **complexity:** `StandDown` (`core/Lifecycle.lua:87`) is still the one function at CCN 15, at the limit and not over it.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `tests/test_display.lua` | 1184 | Unchanged; 2.2.0 re-versions the untagged 2.1.1, so still the third release run Accepted (2.0.0, 2.1.0, 2.2.0): owed a fix or a tracked deviation ID (anti-pattern #53) |
| 1000–1500 (on notice) | `tests/test_schema.lua` | 1127 | Unchanged; 2.2.0 re-versions the untagged 2.1.1, so still the third release run Accepted (2.0.0, 2.1.0, 2.2.0): owed a fix or a tracked deviation ID (anti-pattern #53) |

## Preview and simulation data

- **Answer:** Refreshed (carried from the 2.1.1 release run)
- **Asked:** 2026-12-26, by `/dev-copilot:bump-version` for 2.1.1 (the owner delegated the answer to the run lead); this re-version adds no code, so the answer stands
- **Files reviewed:** test-mode data: `core/Data.lua`, `modules/Display.lua`; simulator: `modules/Sim.lua`, `modules/Diagnostics.lua`; suites: `tests/test_sample_names.lua`, `tests/test_skin_picker_preview.lua`, `tests/test_sim.lua`, `tests/test_sim_start_panel.lua`, `tests/test_sim_strip.lua`.
- **Commits since the previous release touching them:** 1 (against 7 that touched `core/`, `modules/` or `settings/`; `<since>` is the `2.1.0-release` tag); none since the 2.1.1 release run.
- **Note:** Refreshed by the test and sim re-look of 2026-12-26 (`docs/test-sim/2026-12-26/`): `15e6dc8` (TS3-1, a kept Master controls tab re-reads Sim mode and Lock frame on its return).

## Showcase

Showcase: captured at dfe28e2 (2026-12-12), 31 UI commits since

Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots.

## Actions

1. `tests/test_display.lua` and `tests/test_schema.lua`: split each by subject, or record a tracked deviation ID for the length (carried from the 2.1.1 run, no tracking yet).
