# Analysis — 20261210-022453

- **Addon:** AbsorbTracker 1.12.0
- **Verdict:** green
- **Commit:** 345b386 (feat/2026-12-10-side-findings)
- **Previous run:** 20261209-184144

## Headline

All four suites pass on a clean tree under the Retail profile. No function is above CCN 15, and there are no blind or crashed files ([`manifest.json`](manifest.json)), so the release-gate inputs hold. The headless suite also passes under the Forever profile: 1183 passed, 1 skipped, 0 failed, 1184 total (console of `KA0S_KIT_CLIENT=forever lua tests/run.lua`, which writes no bundle). This run, labeled `side-findings`, records the S-8 fix. `appearancePass` now reads 90.0 api/iter and 139.2 bytes/iter against a re-pinned 175-byte ceiling. The previous run read 87.0 and 436.2 against 442. The drop is a runner fix, not an addon change ([`perf.txt`](perf.txt)).

## Suites

| Suite | Status | Result | Artifact | Moved since 20261209-184144 |
|---|---|---|---|---|
| lint | pass (gates the run and the commit) | 0 warnings / 0 errors in 93 files | [`lint.txt`](lint.txt) | nothing |
| tests | pass (gates the run and the commit) | 1183 passed, 1 skipped, 0 failed, 1184 total (Retail). Forever: 1183 passed, 1 skipped, 0 failed, 1184 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | nothing |
| perf | pass (recorded; gates the tag, not the commit) | 8 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | `appearancePass` 87.0 → 90.0 api/iter, 436.2 → 139.2 bytes/iter |
| complexity | pass (recorded; gates the tag, not the commit) | see below | [`complexity.txt`](complexity.txt) | NLOC 21109 → 21110; everything else held |

| Metric | Value |
|---|---|
| Total NLOC | 21110 |
| Functions | 3283 |
| Avg NLOC / function | 6.3 |
| Avg CCN | 1.8 |
| Max CCN | 14 |
| Avg tokens / function | 49.2 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 2 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

Every suite is a clean pass on both profiles. The one skipped case is the standing diagnostics-contract skip. This addon keeps `Kit.diagnostics.enablesLogging` at its default, so the opt-out branch does not apply, and the case above it covers the behavior ([`tests.txt`](tests.txt), line 1132). It is a skip carrying its reason, not a pass. The Forever run skips the same case.

The complexity figures are sighted: `blindFiles` and `crashedFiles` are both present and 0 ([`manifest.json`](manifest.json)).

## What moved

This run measures the 5 commits since `4ad763d`: the addon-polish merge, the owner's smoke rows, the LibKa0s v1.130.1 re-vendor and the S-8 fix (`345b386`).

- **lint:** 0/0 over 93 files, unchanged ([`lint.txt`](lint.txt)).
- **tests:** 1184 cases, 1183 passed, 1 skipped, 0 failed, unchanged on both profiles ([`tests.txt`](tests.txt)). The S-8 fix touches only `tests/perf.lua`, which the headless suite does not run, so no case was owed.
- **perf:** 8 scenarios, as before. `appearancePass` went from 87.0 to **90.0** api/iter and from 436.2 to **139.2** bytes/iter ([`perf.txt`](perf.txt)). The previous run's hypothesis was wrong. The DragHandle `ApplyLevel` tables are not back: the library has named its marks with no per-call table since DragHandle minor 9. Running each commit's tree in isolation put the 146.3 → ~436 rise at `73e4d5e`, the LibKa0s v1.107.0 re-vendor. That release made the strip's gear mark standard (DragHandle minor 15), and `ApplyLevel` re-levels it. The perf runner's counting layer wrapped the help and close marks but not `handle.settings`. Each of the gear's `SetFrameLevel` lookups therefore went through the kit mock's fallback, which builds a fresh closure on every lookup. That added 288 bytes a pass across three bars, booked as the addon's allocation, and the gear's three calls went uncounted. `345b386` wraps the gear mark. The three extra calls are real: one `SetFrameLevel` per gear mark, the re-level frame-layering-§3 requires. Steady-state allocation did not change. At 20,000 iterations the pass reads 49.0 bytes both at `e16da97` (before v1.107.0) and at the fix, so no addon allocation needed removing. The ceiling moved from 442 to **175** (151.3, the highest of the fix-time direct runs on the Forever profile, plus 24), and the call pin from 87 to **90**. The derivation is in `tests/perf.lua` and `docs/performance.md`. This bundle's 139.2 is 11 to 12 bytes under the 150.2 and 151.3 the direct runs measured. The scenario's 200 iterations amortize one-off warm-up allocation, and that share moves a little with how the runner is invoked. Against the higher figure the ceiling still leaves 23.7 bytes of headroom, and 35.8 against this run's. No other scenario's `api/iter` or `bytes/iter` moved. Timings were faster across the board (for example `paintBars` 0.02078 → 0.01232 ms/iter). Per-suite wall times also fell: lint 7511 → 3709 ms, perf 1506 → 553 ms ([`manifest.json`](manifest.json)). The previous run queued behind 7 busy slots, so this is host load, and timings are not comparable across runs.
- **complexity:** NLOC 21109 → 21110, from the one added code line in `tests/perf.lua`. Functions held at 3283, avg NLOC at 6.3, avg CCN at 1.8, max CCN at 14 and avg tokens at 49.2. Warnings, blind files and crashed files stayed at 0. The band still holds 2 files, `tests/test_display.lua` (1097) and `tests/test_schema.lua` (1109), both unchanged ([`complexity.txt`](complexity.txt)).

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `tests/test_display.lua` | 1097 | Accepted, watch, carried forward from [`20261209-184144`](../20261209-184144/). One subject, the display paint path; the length is case count, not tangle. Re-check at 1300. |
| 1000–1500 (on notice) | `tests/test_schema.lua` | 1109 | Accepted, watch, carried forward. One subject, schema integrity; the length is case count, not tangle. Re-check at 1300. |

## Actions

None. The previous run's Action 1 (the `appearancePass` headroom) is closed by `345b386`, tracked as side finding S-8 of the 2026-12-09 addon polish.
