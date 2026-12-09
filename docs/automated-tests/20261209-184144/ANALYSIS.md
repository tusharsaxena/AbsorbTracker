# Analysis — 20261209-184144

- **Addon:** AbsorbTracker 1.12.0
- **Verdict:** green
- **Commit:** 4ad763d (feat/2026-12-09-addon-polish)
- **Previous run:** 20261104-042117

## Headline

All four suites pass on a clean tree under the Retail profile. No function is above CCN 15, and there are no blind or crashed files ([`manifest.json`](manifest.json)). The headless suite also passes under the Forever profile: 1183 passed, 1 skipped, 0 failed, 1184 total (console of `KA0S_KIT_CLIENT=forever run-automated-tests.sh --suite tests --no-bundle`, which writes no bundle). This run measures the 155 commits since `6529089`. Among them are the LibKa0s v1.130.0 re-vendor, the standards refresh to v2.129.0, the settings rework and the test-sim fix list TS-1 to TS-7. Two things to note, neither a failure. `tests/test_display.lua` newly entered the 1000–1500 band. `appearancePass` now allocates 436.2 bytes/pass, up from 146.3, against its 442-byte ceiling in `tests/perf.lua`.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261104-042117 |
|---|---|---|---|---|
| lint | pass (gates the run and the commit) | 0 warnings / 0 errors in 93 files | [`lint.txt`](lint.txt) | 85 → 93 files |
| tests | pass (gates the run and the commit) | 1183 passed, 1 skipped, 0 failed, 1184 total (Retail). Forever: 1183 passed, 1 skipped, 0 failed, 1184 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 1059 → 1184 cases (+125) |
| perf | pass (recorded; gates the tag, not the commit) | 8 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | 7 → 8 scenarios (new `bgClassSwap`); `appearancePass` bytes/iter 146.3 → 436.2 |
| complexity | pass (recorded; gates the tag, not the commit) | see below | [`complexity.txt`](complexity.txt) | totals rose, averages held or fell |

| Metric | Value |
|---|---|
| Total NLOC | 21109 |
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

Every suite is a clean pass on both profiles. The one skipped case is the standing diagnostics-contract skip. This addon keeps `Kit.diagnostics.enablesLogging` at its default, so the opt-out branch does not apply, and the case above it covers the behavior ([`tests.txt`](tests.txt), line 1132). It is a skip carrying its reason, not a pass, and it has been there since 20261009-191726. The Forever run skips the same case.

The complexity figures are sighted: `blindFiles` and `crashedFiles` are both present and 0 ([`manifest.json`](manifest.json)).

## What moved

- **lint:** 0/0 held, and the file count rose 85 → 93 ([`lint.txt`](lint.txt)). `.luacheckrc`'s five exclusions (`libs/`, `docs/audits/`, `docs/reviews/`, `_dev/`, `tests/_kit/`) are unchanged, per `RESULTS.md`'s `## Lint`.
- **tests:** 1059 → 1184 cases, 1058 → 1183 passed. Skipped held at 1 and failed held at 0 ([`tests.txt`](tests.txt)). The +125 come from 155 commits: the settings rework, the LibKa0s v1.130.0 re-vendor's adopted candidates, the test-sim fix list (TS-1 to TS-6 each added or rewrote a case), the ABT review fixes and the v2.129.0 standards refresh. The Forever count matches the Retail count exactly.
- **perf:** 7 → 8 scenarios. The new one is `bgClassSwap` (ABT-19, `e50e543`), at 0.0 api/iter and 0.6 bytes/iter, which pins the class-color background memo ([`perf.txt`](perf.txt)). `api/iter` did not move in any of the seven scenarios carried over. `bytes/iter` held everywhere except `appearancePass`, which went from 146.3 to **436.2**. That passes the scenario's assertion, `APPEARANCE_BYTES_CEILING = 442` in `tests/perf.lua:271`, with 5.8 bytes of headroom. The comment above that constant traces 288 of an earlier 418 bytes to LibKa0s `handle:ApplyLevel`, one two-mark table per bar (96 × 3). The +289.9 seen here is close to that figure, so the likeliest cause is that the DragHandle re-assertion is back on the appearance path, through the PS-AT DragHandle place spec or the v1.130.0 re-vendor. That cause is a hypothesis this run did not test. Timings were slower across the board (for example `appearancePass` 0.29055 → 0.41334 ms/iter, `paintBars` 0.01302 → 0.02078). Every suite's wall time also rose: lint 2478 → 7511 ms, perf 550 → 1506 ms, complexity 3459 → 6289 ms ([`manifest.json`](manifest.json)). The bounded runner reported all 7 machine slots busy when this run queued. With call counts unchanged, that points to host load, not code. These timings are for orientation within a run and are not comparable across runs.
- **complexity:** NLOC 18425 → 21109 and functions 2832 → 3283, so the addon grew. Avg NLOC fell 6.4 → 6.3. Avg CCN held at 1.8, max CCN at 14 and avg tokens at 49.2. The code grew without getting denser. Warnings, blind files and crashed files all stayed at 0. The band count went 1 → 2: `tests/test_display.lua` newly crossed at 1097 LOC, and `tests/test_schema.lua` grew 1097 → 1109 ([`complexity.txt`](complexity.txt)).

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `tests/test_display.lua` | 1097 | **Newly crossed this run.** Accepted, watch: TS-5's secret absorb and max-health case (`bd8b7ad`) and ABT-3's nil-comparison defaults (`92a1c0b`) took it over 1000. It measures 226 functions, avg CCN 1.1, max 4 ([`complexity.txt`](complexity.txt)). It covers one subject, the display paint path, so the length comes from its case count, not from tangle. Re-check at 1300. |
| 1000–1500 (on notice) | `tests/test_schema.lua` | 1109 | Carried forward: accepted, one subject (schema integrity) whose length comes from its case count. It grew 1097 → 1109 this run. Re-check at 1300. No release run has carried it yet, so it is nowhere near the three-release shelf life. |

## Preview and simulation data

This is **not a release run** (`release: null` in [`manifest.json`](manifest.json)). The playbook asks for this section only in a release run's `ANALYSIS.md`. It is here because this workflow run asked for the re-look by hand. The answer below is provisional: `/dev-copilot:bump-version` must ask again at the next release and record that run's answer.

- **Answer:** Refreshed
- **Asked:** 2026-12-09, by hand (the 2026-12-09 addon-polish workflow, not by `/dev-copilot:bump-version`)
- **Files reviewed:** the simulator, `modules/Sim.lua` (its scenarios, `Host.Prepare`, `Host.Play`); the unlocked-view preview and the `/at debug hold` fill, `modules/Display.lua` (`NS.InPreview`, `NS.ClearPreview`, `NS.ShouldShowBar`) and `settings/Slash.lua` (`NS.PaintHold`); their suites, `tests/test_sim.lua`, `tests/test_sim_start_panel.lua`, `tests/test_sim_strip.lua`, `tests/test_display.lua` and `tests/test_sample_names.lua`. The addon has no separate test mode: its unlocked view is the preview (preview-mode, the Exception; `modules/Diagnostics.lua:101`).
- **Commits since the previous release touching them:** 21 commits since `1.12.0-release` touch `modules/Sim.lua` or the three `tests/test_sim*.lua` files (`git log 1.12.0-release..HEAD`).
- **Note:** The re-look ran as the frozen test-sim bundle `docs/test-sim/2026-12-09/`. Its `04_PLAN.md` records all seven approved rows as done: TS-1 `ee7b1c8` (combat mid-sim stops the session), TS-2 `0df84e4` (a locked sim shows every enabled bar), TS-3 `96d50a3` (fill against the player's max health, which also covers **Currency**, since the step values are no longer Retail-sized on Forever), TS-4 `1508f22`, TS-5 `bd8b7ad`, TS-6 `fbe0345` (the diagnostics `sim` section) and TS-7 `0863cdc` (smoke index and SIM-1's title). TS-8, whether the sim's test-mode refusal binds an unlock-is-preview addon, went upstream. Standard v2.129.0 ruled it as G-48 (`bfdc92f`). Two lower findings from that bundle remain open as side findings, not as re-look work: the sim strip's text missing from the English-only deviation row, and the `"preview"` stop reason on a stand-down. The new v2.129.0 marker rule (a non-sim preview wears the amber test strip) does not reach this addon, which has no test-mode flavor, only the unlocked view and the cyan sim strip. The invented-id rule does not reach it either: the sim and the preview name no game-content id.

## Actions

1. `tests/perf.lua:271`, `appearancePass`. Allocation rose 146.3 → 436.2 bytes/pass. That is under the 442-byte ceiling but leaves 5.8 bytes of headroom, so one more small allocation on the appearance path fails the perf suite. Find out what added the ~290 bytes. If it is the library's `handle:ApplyLevel` re-assertion again, the ceiling comment's derivation already justifies it, and the comment should say the 146 → 436 swing was explained. If it is something else, refill or hoist it. New here: no deviation ID or review finding owns it. It is filed as side finding S-8 for the 2026-12-09 addon-polish run.
