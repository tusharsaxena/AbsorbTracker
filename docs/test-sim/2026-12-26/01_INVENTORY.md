# Test and sim mode re-look 2026-12-26: inventory

`/dev-copilot:wow-test-sim-mode-data` (dev-copilot 2.37.0), Phase 1 (research), run on branch
`feat/2026-12-26-release` at `f6d0cfe`, read-only on addon code.

**Why now.** The owner asked on 2026-12-26 to "regenerate test/sim mode data for all addons in the
roster", ahead of a release of every addon. The last deep re-look is `docs/test-sim/2026-12-16/`
(TS2, merged 2026-12-17 with release 2.1.0). This bundle reads everything on the branch since the
`2.1.0-release` tag (`556f6e8`) and re-checks the earlier matrix against today's code.

- **Standard:** Ka0s WoW Addon Standard **v2.142.0 (2026-12-26)**, read from the sibling
  `../WowAddonStandards` checkout, clean, HEAD `10ff37b` equal to `git ls-remote origin master`:
  `standards/STANDARDS.md`, then by its Sections list preview-mode and its neighbors (options-ui,
  launcher, slash-commands, skinning, standalone-windows, frame-layering, compat, clients,
  client-quirks, forever-quirks, events-frames-taint, localization, savedvariables, library-stack,
  testing, automated-tests, documentation, anti-patterns). preview-mode itself has not changed in
  substance since v2.133.0 (its only later commit, `b72fee3`, renames Item Search in one citation).
- **Library:** LibKa0s **v1.142.0** (root `CLAUDE.md` provenance line). Vendored Sim minor 9,
  SimTimeline 3, SimPanel 13, SimPanelRender 8, so the Sim document read is
  `docs/api/Sim/version-9.3.13.8-docs.md` at tag `v1.142.0` of the sibling checkout. It is the same
  document TS2 read (no Sim file changed between v1.135.0 and v1.142.0).
- **Clients:** `retail+forever` (`scripts/roster_clients.py AbsorbTracker`).
- **Deviations read:** `docs/ARCHITECTURE.md` → `## Documented deviations`. The `localization-§1`
  English-only row still covers the English sim labels and refusal lines. No row touches test or sim.
- **Previous answers:**
  - `docs/test-sim/2026-12-16/`: TS-1 to TS-6 all landed (`f960a6b`, `710bfb1`, `c49d1e9`,
    `3afb8a6`, `TS2-5`, `f184e39`); nothing deferred. Side findings SF-B (stand-down stop reason
    `"preview"`), SF-C (SIM-15's unlock clause) and SF-D (diagnostics prints raw `IsShown`) carried.
  - `docs/automated-tests/20261217-223030/ANALYSIS.md` → `## Preview and simulation data`: the 2.1.0
    answer, **Refreshed**, nothing deferred.

## What changed since 2.1.0-release (`556f6e8..f6d0cfe`)

The diff of `core/`, `modules/`, `settings/`, `locales/` and `defaults/` was read whole (10 files,
119 lines outside `tests/`).

| Commit(s) | Change | Player-visible? | Test/sim impact |
|---|---|---|---|
| `a7a4984` (PL-R X-1) | Kept tabs on General and Appearance (`settings/General.lua` `keep = true`); the Appearance unit picker is a view switch (`settings/UnitPanel.lua`) | Settings panel only | General's Master controls tab holds **Lock frame** (the unlock preview's switch) and **Sim mode**; a kept tab now re-shows those boxes instead of rebuilding them (see TS-1) |
| `c13b4ee`, `9de3568` (PL-R) | `NS.TimeOpen` [TIMING] lines on settings draws, tab clicks, unit picks and the skin picker; font preload and picker warm on the idle queue | Debug console only | None: the skin picker still enters the unlock preview by the same handler (`core/SkinSetup.lua:348-354`, only wrapped) |
| `ad117d6` (#154) | Diagnostics report written a step a frame (`stepReports`); stand-down cancels it | Debug console only | None: the report's `sim` section is unchanged (`modules/Diagnostics.lua:377`) |
| `0fa9202` … `5a26c8d` | Re-vendors to LibKa0s v1.138.0 … v1.142.0 | Library chrome | Sim files unchanged; TestStrip, fader and DragHandle unchanged in what this addon calls |
| README, docs, standard stamps | | No | None |

No render path, data set, scenario, step, driver, refusal or locale string the modes use changed.

## 1.1 What the addon draws

Unchanged since `docs/test-sim/2026-12-16/01_INVENTORY.md` 1.1 and the 2026-12-14 inventory it
builds on: six HUD bars (Player, Target, Focus absorb; the same three heal-absorb, off by default),
no window of the addon's own; the library's debug console, copy window, perf panel and sim step
panel. Every option row a render path reads (`settings/Appearance.lua`, `settings/UnitPanel.lua`)
is the same set; the diff added none. The one new row-adjacent state is the **kept** Master controls
tab (settings panel, not a display).

Event-driven features: unchanged (absorb gained, drained, refreshed, broken; heal absorb gained and
healed; target and focus change; combat start; stand-down). Each has its scenario step as recorded
in 2026-12-14 and 2026-12-16.

## 1.2 Inventory of test and sim data

Discovery re-run at `f6d0cfe` (`git ls-files` name pattern and the switch/builder `git grep` of the
playbook, outside `libs/`, `tests/_kit/` and `docs/`). Same hits as 2026-12-16 plus the new test
files below.

- **A. Test mode.** None of its own, by the preview-mode test-mode Exception: unlocking is the
  preview, *Lock frame* its switch (`settings/General.lua:20` layout comment, `:263` `locked`
  onChange). The placeholder paint `NS.PaintPlaceholder` (`modules/Display.lua`) is unchanged.
- **B. Unlock preview.** Unchanged: every enabled bar shows three-fifths full reading *Absorb*,
  heal-absorb bars their own placeholder; re-lock clears it; a running session survives both
  directions (TS2's TS-2).
- **C. Simulator.** Unchanged: `core/SimSetup.lua` seam, `modules/Sim.lua` descriptor, scenarios
  `fight`, `drain`, `refresh`, `healabsorb` (`modules/Sim.lua:76`), each on both clients, no
  one-client gate. Refusals and stop paths as TS2 left them.
- **D. One-shot previews.** The skin picker's eye (unlock preview through the same handler);
  `/at debug hold <value> [secs]`. Unchanged.
- **E. Sample people.** None: the bars draw no name. No `Sample…`/`Mock…` literal outside `tests/`.
- **F. Suites.** New since 2.1.0: `tests/test_kepttabs.lua` (5 cases; Appearance re-read pinned,
  General pinned only for "builds nothing"), `tests/test_timing.lua`, `tests/perf.lua` frame-budget
  scenarios. The test/sim suites of 2026-12-16 (`test_sim.lua`, `test_sim_strip.lua`,
  `test_sim_start_panel.lua`, `test_fade.lua`, `test_skin_picker_preview.lua`) are unchanged and
  green.
- **G. Smoke rows.** `docs/smoke-tests.md` SIM-1–17 and FADE-1–11: FADE-11, SIM-16 and SIM-17 marked
  `pass (owner-marked 2026-12-17)`; PRR3-SMOKE (`9c0f6ec`) recorded the owner's pass on the checks
  new since 2.1.0. No blank Result on a test or sim row.
- **H. Docs.** `docs/scope.md`, `docs/slash-dispatch.md`, README Usage (now in feature sub-sections,
  `ee5c8b2`): the sim and unlock lines read as the code does.

## 1.4 The client split

Unchanged. No feature or scenario is one-client; the bars and the sim draw the same on both. The data
names no game content (no spell, item or encounter id: `modules/Sim.lua:56` "No spell is named";
amounts are fractions of `Host.FALLBACK_SCALE`), so **Currency is satisfied, not skipped**, on both
clients at Interface 120107 / 16001.

## 1.5 Secret values and combat

Unchanged from 2026-12-09 and 2026-12-14: the absorb amounts arrive secret on Retail in combat and
the kit's secret simulator drives the paint path (`K`); the sim refuses in combat and stops on
combat start (SIM-9); the unlock preview hides on combat per the visibility ladder. Nothing in the
span touches a combat path.

## 1.7 Baseline

Through `~/.claude/dev-copilot/bin/ka0s-bounded`, output in the session scratchpad:

| Check | Retail | WoW Forever |
|---|---|---|
| `lua tests/run.lua --jobs auto` | 1295 passed, 0 failed, 1 skipped (1296) | 1295 passed, 0 failed, 1 skipped (1296) |
| `luacheck .` | 0 warnings / 0 errors in 103 files | (one run) |

Green. TS2's SF-E (four cases failing under `--jobs auto`) no longer reproduces.
