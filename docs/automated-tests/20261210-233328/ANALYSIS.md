# Analysis — 20261210-233328

- **Addon:** AbsorbTracker 1.12.0 → 2.0.0 (release run)
- **Verdict:** green
- **Commit:** 9c04c27 (feat/2026-12-10-release-2.0.0)
- **Previous run:** 20261210-022453

## Headline

This is the 2.0.0 release run, and all four suites pass on a clean tree under the Retail profile. No function is above CCN 15, and there are no blind or crashed files ([`manifest.json`](manifest.json)), so all six release-gate conditions hold. The headless suite also passes under the Forever profile: 1184 passed, 1 skipped, 0 failed, 1185 total (console of `KA0S_KIT_CLIENT=forever lua tests/run.lua`, which writes no bundle). The only change since the previous run is one new skin-picker case that arrived with the LibKa0s v1.131.0 re-vendor. Nothing needs action.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261210-022453 |
|---|---|---|---|---|
| lint | pass (gates the run and the commit) | 0 warnings / 0 errors in 93 files | [`lint.txt`](lint.txt) | nothing |
| tests | pass (gates the run and the commit) | 1184 passed, 1 skipped, 0 failed, 1185 total (Retail). Forever: 1184 passed, 1 skipped, 0 failed, 1185 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 1184 → 1185 cases, one added |
| perf | pass (recorded; gates the tag, not the commit) | 8 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | `appearancePass` 139.2 → 150.9 bytes/iter; no `api/iter` moved |
| complexity | pass (recorded; gates the tag, not the commit) | see below | [`complexity.txt`](complexity.txt) | NLOC 21110 → 21131, functions 3283 → 3287; averages and max held |

| Metric | Value |
|---|---|
| Total NLOC | 21131 |
| Functions | 3287 |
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

Every suite is a clean pass on both profiles. The one skipped case is the standing diagnostics-contract skip. This addon keeps `Kit.diagnostics.enablesLogging` at its default, so the opt-out branch does not apply, and the case above it covers the behavior ([`tests.txt`](tests.txt), line 1133). It is a skip carrying its reason, not a pass. The Forever run skips the same case.

The complexity figures are sighted: `blindFiles` and `crashedFiles` are both present and 0 ([`manifest.json`](manifest.json)).

## What moved

This run measures the 5 non-merge commits since `345b386`: the previous run's record (`d5b8f48`), the README title pass (`4cdc565`), an in-game perf capture record (`7147f40`), the LibKa0s v1.131.0 re-vendor (`8b360c5`) and the Interface bump to 120107 (`7fbb95b`). None of them touched `core/`, `modules/` or `settings/`.

- **lint:** 0/0 over 93 files, unchanged ([`lint.txt`](lint.txt)).
- **tests:** 1184 → 1185 cases, 1184 passed, 1 skipped, 0 failed, on both profiles ([`tests.txt`](tests.txt)). The new case is *Skin picker: a new profile closed with no choice keeps the client's default skin, worn and stored*, added to `tests/test_skin_picker.lua` by the re-vendor commit `8b360c5`.
- **perf:** 8 scenarios, as before. No scenario's `api/iter` moved. `appearancePass` went from 139.2 to **150.9** bytes/iter ([`perf.txt`](perf.txt)). It stays under its 175-byte ceiling with 24.1 bytes of headroom, and it matches the 150.2 to 151.3 the direct runs measured when the ceiling was set. The previous run's analysis noted that this 200-iteration scenario's warm-up share moves with how the runner is invoked, and no addon code changed in between. Every timing was slower (for example `paintBars` 0.01232 → 0.01785 ms/iter), and so was every suite's wall time (tests 24809 → 42036 ms, [`manifest.json`](manifest.json)). Other release runs were sharing the host, so this is load, and timings are not comparable across runs.
- **complexity:** NLOC 21110 → 21131 and functions 3283 → 3287, from the new case in `tests/test_skin_picker.lua`. Avg NLOC held at 6.3, avg CCN at 1.8, max CCN at 14 and avg tokens at 49.2. Warnings, blind files and crashed files stayed at 0. The band still holds the same 2 files, `tests/test_display.lua` (1097) and `tests/test_schema.lua` (1109), both unchanged ([`complexity.txt`](complexity.txt)).

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None. This is a release run, so the gate makes this table empty by construction.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `tests/test_display.lua` | 1097 | Accepted, watch, carried forward. One subject, the display paint path; the length is case count, not tangle. Re-check at 1300. First release run carrying it as Accepted. |
| 1000–1500 (on notice) | `tests/test_schema.lua` | 1109 | Accepted, watch, carried forward. One subject, schema integrity; the length is case count, not tangle. Re-check at 1300. First release run carrying it as Accepted (it crossed at `20261031-202021`, after the 1.12.0 release run). |

Nothing newly crossed since the previous run.

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-10, by `/dev-copilot:bump-version` (owner answer given in conversation)
- **Files reviewed:** test-mode data: `core/Data.lua`, `modules/Display.lua`; simulator: `modules/Sim.lua`, `modules/Diagnostics.lua` (reaches `LibKa0s-Sim-1.0`); suites: `tests/test_sample_names.lua`, `tests/test_skin_picker_preview.lua`, `tests/test_sim.lua`, `tests/test_sim_start_panel.lua`, `tests/test_sim_strip.lua`
- **Commits since the previous release touching them:** 41 (against 95 that touched `core/`, `modules/` or `settings/`; `<since>` is the `1.12.0-release` tag)
- **Note:** Refreshed by the 2026-12-09 test and sim mode pass, recorded in `docs/test-sim/2026-12-09/`. Its fix commits that touched the listed files: `ee7b1c8` (TS-1, combat starting mid-sim stops the session), `0df84e4` (TS-2, a locked sim shows every enabled bar), `96d50a3` (TS-3, the sim fills against the player's max health), `1508f22` (TS-4, the held-shield case reads the bar) and `fbe0345` (TS-6, the diagnostics report carries a sim section). The same pass also landed `bd8b7ad` (TS-5, secret values on the kit's simulator, in `tests/test_display.lua`) and `0863cdc` (TS-7, smoke index and docs).

## Actions

None.
