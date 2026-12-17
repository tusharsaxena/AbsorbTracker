# Analysis — 20261217-223030

- **Addon:** AbsorbTracker 2.0.0 → 2.1.0 (release run)
- **Verdict:** green
- **Commit:** ffd8e95 (feat/2026-12-17-release-2.1.0)
- **Previous run:** 20261210-233328 (the 2.0.0 release run)

## Headline

This is the 2.1.0 release run, and all four suites pass on a clean tree under the Retail profile. No function is above CCN 15, and there are no blind or crashed files ([`manifest.json`](manifest.json)), so all six release-gate conditions hold. The headless suite also passes under the Forever profile: 1278 passed, 1 skipped, 0 failed, 1279 total (console of `KA0S_KIT_CLIENT=forever lua tests/run.lua`, which writes no bundle). The first gate run on 2026-12-17 (`20261217-214542`, at `c684aa9`) was refused with three functions above CCN 15 and a broken `appearancePass` pin; the REL-FIX commit `ffd8e95` cleared both, and this is the run the gate passed on. Nothing needs action.

## Suites

| Suite | Status | Result | Artifact | Moved since 20261210-233328 |
|---|---|---|---|---|
| lint | pass (gates the run and the commit) | 0 warnings / 0 errors in 101 files | [`lint.txt`](lint.txt) | 93 → 101 files |
| tests | pass (gates the run and the commit) | 1278 passed, 1 skipped, 0 failed, 1279 total (Retail). Forever: 1278 passed, 1 skipped, 0 failed, 1279 total | [`tests.txt`](tests.txt) · [`test-cases.md`](test-cases.md) | 1185 → 1279 cases |
| perf | pass (recorded; gates the tag, not the commit) | 8 scenarios | [`perf.txt`](perf.txt) · [`perf.json`](perf.json) | paint scenarios 12 → 24 calls/pass; `appearancePass` 90 → 258 calls, 150.9 → 51.6 bytes/iter |
| complexity | pass (recorded; gates the tag, not the commit) | see below | [`complexity.txt`](complexity.txt) | NLOC 21131 → 24052, functions 3287 → 3678; avg CCN 1.8 → 1.9, max held at 14 |

| Metric | Value |
|---|---|
| Total NLOC | 24052 |
| Functions | 3678 |
| Avg NLOC / function | 6.4 |
| Avg CCN | 1.9 |
| Max CCN | 14 |
| Avg tokens / function | 50.7 |
| Warnings (CCN > 15) | 0 |
| Warning rate (`Fun Rt` / `nloc Rt`) | 0.00 / 0.00 |
| Files in the 1000–1500 band | 2 |
| Files over the 1500 cap | 0 |
| Blind files (parity mismatch) | 0 |
| Crashed files (lizard raised) | 0 |

Every suite is a clean pass on both profiles. The one skipped case is the standing diagnostics-contract skip: this addon keeps `Kit.diagnostics.enablesLogging` at its default, so the opt-out branch does not apply, and the case above it covers the behavior ([`tests.txt`](tests.txt), line 1227). It is a skip carrying its reason, not a pass. The Forever run skips the same case.

The complexity figures are sighted: `blindFiles` and `crashedFiles` are both present and 0 ([`manifest.json`](manifest.json)).

## What moved

This run measures the 57 non-merge commits since `9c04c27`, the previous run's commit. The first 14 landed before the `2.0.0-release` tag: the 2.0.0 bump itself, the showcase deck, the LibKa0s v1.131.1 re-vendor, a README review, the badge row and the pre-release doc sync. The 43 since the tag are the 2026-12-13 issue batch (per-bar Frame strata, Border offset, Fill direction, Text position, Bar maximum, the frame attach and the three heal-absorb bars), its test/sim follow-up (the `healabsorb` scenario), the fade (FF-2, LibKa0s#98), the 2026-12-16 TS2 test/sim re-look, four LibKa0s re-vendors (v1.132.0 through v1.135.0), doc syncs, the `--jobs` fixes and the REL-FIX commit. 22 of the 43 touched `core/`, `modules/` or `settings/`.

**The refused first gate run.** The run at `c684aa9` (record in Ka0sAddonsCommonTasks `docs/2026-12-17-RELEASE_2_1_0/inputs/gate-run-1-refused/AbsorbTracker/`) passed lint and tests but had three functions above CCN 15 (max 19) and a failing perf suite. One commit cleared it:

- `ffd8e95` REL-FIX: split CCN>15 functions and re-pin appearancePass for the 2.1.0 gate. `NS.PlaceValueText` (17) became table-driven, `timeline` in `modules/Sim.lua` (18) and `Attach.SetTarget` (19) had their step and anchor helpers extracted, with behavior unchanged. It also re-pinned `appearancePass` in `tests/perf.lua` (see perf below).

- **lint:** 0/0, over 101 files from 93 ([`lint.txt`](lint.txt)). The eight new files are `modules/Attach.lua` and seven suites: `tests/test_attach.lua`, `tests/test_bar_max.lua`, `tests/test_border_offset.lua`, `tests/test_fade.lua`, `tests/test_fill_direction.lua`, `tests/test_text_position.lua`, and `tests/prose_waivers.lua`.
- **tests:** 1185 → 1279 cases (+94), 1278 passed, 1 skipped, 0 failed, on both profiles ([`tests.txt`](tests.txt), [`test-cases.md`](test-cases.md)). The new cases come with the issue-batch features, the heal-absorb sim data, the fade and the TS2 fixes.
- **perf:** 8 scenarios, as before ([`perf.txt`](perf.txt)). Every call-count move has a cause in this release:
  - `paintBars`, `repaintPass`, `probeOverheadOff` and `probeOverheadOn` went from 12 to **24** calls/pass. The runner enables every bar, and AT-8 added three heal-absorb bars, so the pass walks six bars at the same 4 calls each. Their bytes did not move.
  - `appearancePass` went from 90 to **258** calls/pass in three recorded steps, each pinned in `tests/perf.lua`. The issue batch's per-bar placement (strata, border offset, fill direction, text position) took it to 126. The heal-absorb bars doubled that to 252. The fade took it to 258: the fader's Show asks `IsProtected` and `IsShown` where the pass used to make one plain Show, one extra call per bar, six in all. That check is library code (LibKa0s#98), and the combat guard is why it is there. REL-FIX re-pinned the call count from 252 to 258 with this reason recorded.
  - `appearancePass` bytes went from 150.9 to **51.6** per pass, and REL-FIX tightened the ceiling from 318 to **88** (63.7, the Forever figure, + 24). This drop is the runner, not the addon. REL-FIX fixed two artifacts in the counting proxy. First, the bar's fader is keyed by the raw frame, so the proxy got a second fader with no spec, built inside the first measured pass, which counted as allocation. The proxy now takes the bar's own fader spec at setup. Second, the bars start hidden, so the first measured pass really showed them once. One warm-up pass now runs before the measurement, which also takes the counting wrapper's one-off method memo out of the figure. The ceiling had risen from 175 (the 2.0.0 pin) to 205 and then 318 during the issue batch for that memo, so 88 is the first ceiling measured without it. 51.6 sits 36.4 bytes under it.
  - `absorbEvent`, `settingsRead` and `bgClassSwap` held their calls and bytes. Timings moved both ways: the six-bar scenarios roughly doubled with the bar count (for example `paintBars` 0.01785 → 0.03354 ms/iter), while `absorbEvent` fell 0.00059 → 0.00035. Timings are not comparable across runs, because other release runs shared the host.
- **complexity:** NLOC 21131 → 24052 and functions 3287 → 3678, from the new features and their suites. Avg NLOC 6.3 → 6.4, avg CCN 1.8 → 1.9, avg tokens 49.2 → 50.7, max CCN held at 14. Warnings, blind files and crashed files stayed at 0. The band still holds the same 2 files, now longer: `tests/test_display.lua` 1097 → 1184 and `tests/test_schema.lua` 1109 → 1127 ([`complexity.txt`](complexity.txt)).

## Complexity watch list

### Functions `lizard` warned on

| Function | CCN | Location | Disposition |
|---|---|---|---|

None. This is a release run, so the gate makes this table empty by construction.

### Files by `layout-§1` band

| Band | File | LOC | Disposition |
|---|---|---|---|
| 1000–1500 (on notice) | `tests/test_display.lua` | 1184 | Accepted, watch, carried forward. One subject, the display paint path; 243 functions, avg CCN 1.2, max 7, so the length is case count, not tangle. Re-check at 1300. Second release run carrying it as Accepted (2.0.0, 2.1.0). |
| 1000–1500 (on notice) | `tests/test_schema.lua` | 1127 | Accepted, watch, carried forward. One subject, schema integrity; 83 functions, avg CCN 2.4, max 13, so the length is case count, not tangle. Re-check at 1300. Second release run carrying it as Accepted (2.0.0, 2.1.0). |

Nothing newly crossed since the previous run. Neither entry has reached three consecutive release runs as Accepted; at the next release both are owed a fix or a tracked deviation ID if they are still in the band.

## Preview and simulation data

- **Answer:** Refreshed
- **Asked:** 2026-12-17, by `/dev-copilot:bump-version` (owner answer given in conversation, for all 21 addons)
- **Files reviewed:** test-mode data: `core/Data.lua`, `modules/Display.lua`; simulator: `modules/Sim.lua`, `modules/Diagnostics.lua` (reaches `LibKa0s-Sim-1.0`); suites: `tests/test_sample_names.lua`, `tests/test_skin_picker_preview.lua`, `tests/test_sim.lua`, `tests/test_sim_start_panel.lua`, `tests/test_sim_strip.lua`. Discovery also matched `media/screenshots/showcase/social-preview.png` and three `01-sim-fight.png` captures by name; they are images, not data, and were dropped.
- **Commits since the previous release touching them:** 20 (against 22 that touched `core/`, `modules/` or `settings/`; `<since>` is the `2.0.0-release` tag; non-merge commits)
- **Note:** Refreshed by the TS2 test and sim re-look of the 2026-12-16 pre-release run, recorded in `docs/test-sim/2026-12-16/`: `5633b09` (TS2-0, the re-look bundle), `f960a6b` (TS2-1, a bar fading out at the sim's stop keeps its strip), `710bfb1` (TS2-2, a lock toggle leaves a running sim alone), `c49d1e9` (TS2-3, fade cases on the unlock and sim routes), `3afb8a6` (TS2-4, smoke row FADE-11), `f184e39` (TS2-6, the step panel docks only beside a bar logically shown), `2579511` (TS2-5, docs) and `85819b1` (TS2-REV, two suites stand alone under `--jobs auto`). The earlier TS-1..TS-9 pass of the issue batch (`6251a2f` through `dab6f7f`) added the `healabsorb` scenario and the heal-absorb placeholder wording.

## Showcase

Showcase: captured at dfe28e2 (2026-12-12), 22 UI commits since

Re-run /dev-copilot:wow-screenshot-showcase to refresh the screenshots.

## Actions

None.
