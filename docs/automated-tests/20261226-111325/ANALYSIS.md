# Analysis — 20261226-111325

- **Addon:** AbsorbTracker 2.1.0 → 2.1.1 (release run)
- **Verdict:** green
- **Commit:** 334c030 (master)
- **Previous run:** 20261217-223030 (the 2.1.0 release run)

## Headline

This is the 2.1.1 release run. All four suites pass on a clean tree under the Retail profile, no function is above CCN 15, and there are no blind or crashed files ([`manifest.json`](manifest.json)), so all six release-gate conditions hold. The headless suite also passes under the Forever profile: 1296 passed, 1 skipped, 0 failed, 1297 total (console of `KA0S_KIT_CLIENT=forever lua tests/run.lua`, which writes no bundle). The perf suite now checks frame budgets, 42 of 42 within. The two test files in the 1000–1500 band have now been accepted across three release runs and are owed a fix or a tracked deviation ID.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261217-223030 |
|---|---|---|---|---|
| lint | pass (gates the run and the commit) | 0 warnings / 0 errors in 103 files | [`lint.txt`](lint.txt) | 101 → 103 files |
| tests | pass (gates the run and the commit) | 1296 passed, 1 skipped, 0 failed, 1297 total (Retail). Forever: 1296 passed, 1 skipped, 0 failed, 1297 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 1279 → 1297 cases |
| perf | pass (recorded; gates the tag, not the commit) | 8 scenarios, budgets 42/42 | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | frame budgets new (none at the previous run); scenario figures within noise |
| complexity | pass (recorded; gates the tag, not the commit) | see below | [`complexity.txt`](complexity.txt) | NLOC 24052 → 24673, functions 3678 → 3801; avg CCN 1.9 → 1.8, max 14 → 15 |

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

- **lint:** still 0/0; two more files in scope (101 → 103), the new suites `tests/test_kepttabs.lua` and `tests/test_timing.lua`.
- **tests:** 1279 → 1297 cases ([`test-cases.md`](test-cases.md)): kept tabs, the settings open timer, the idle font preload and picker warm, the stepped diagnostics report and the re-vendor contract cases.
- **perf:** the same 8 scenarios ([`perf.txt`](perf.txt)); `paintBars` 0.03354 → 0.03101 ms/iter, `appearancePass` 0.548 → 0.539 ms/iter, API and byte figures unchanged. New this run: 42 frame-budget checks (performance-§13) over the debug console, perf panel, sim panel, skin picker and the settings pages, tabs and unit picks, each with its first-visit and its kept `Back` row; all within, and each holds deterministic bytes, API, frame and widget ceilings as well as ms.
- **complexity:** max CCN 14 → 15: `StandDown` (`core/Lifecycle.lua:87`, CCN 15) gained the stepped report's cancel (#154). At the limit, not over it.

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `tests/test_display.lua` | 1184 | Accepted across three release runs (2.0.0, 2.1.0, 2.1.1): owed a fix or a tracked deviation ID (anti-pattern #53) |
| 1000–1500 (on notice) | `tests/test_schema.lua` | 1127 | Accepted across three release runs (2.0.0, 2.1.0, 2.1.1): owed a fix or a tracked deviation ID (anti-pattern #53) |

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-26, by `/dev-copilot:bump-version` (the owner delegated the answer to the run lead)
- **Files reviewed:** test-mode data: `core/Data.lua`, `modules/Display.lua`; simulator: `modules/Sim.lua`, `modules/Diagnostics.lua`; suites: `tests/test_sample_names.lua`, `tests/test_skin_picker_preview.lua`, `tests/test_sim.lua`, `tests/test_sim_start_panel.lua`, `tests/test_sim_strip.lua`. Discovery also matched `media/screenshots/showcase/social-preview.png` and three `01-sim-fight.png` captures by name; they are images, not data, and were dropped.
- **Commits since the previous release touching them:** 1 (against 7 that touched `core/`, `modules/` or `settings/`; `<since>` is the `2.1.0-release` tag)
- **Note:** Refreshed by the test and sim re-look of 2026-12-26 (`docs/test-sim/2026-12-26/`): `15e6dc8` (TS3-1, a kept Master controls tab re-reads Sim mode and Lock frame on its return).

## Showcase

Showcase: captured at dfe28e2 (2026-12-12), 30 UI commits since

Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots.

## Actions

1. `tests/test_display.lua` and `tests/test_schema.lua`: split each by subject, or record a tracked deviation ID for the length; their third release run in the band (new here, no existing tracking).
