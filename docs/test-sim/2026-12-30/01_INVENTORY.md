# Test and sim mode re-look 2026-12-30: inventory

`/dev-copilot:wow-test-sim-mode-data release` (dev-copilot 3.1.0), run by the pre-release chain on
branch `feat/2026-12-30-pre-release` at `b1e79b4`. The last re-look is `docs/test-sim/2026-12-26/`.

- **Standard:** Ka0s WoW Addon Standard **v2.153.1 (2026-12-30)**, from the sibling `../WowAddonStandards`
  checkout: clean, HEAD `2a41941` equal to `git ls-remote origin master`. `preview-mode` was read whole. For
  `standalone-windows`, `skinning`, `testing`, `automated-tests`, `client-quirks`, `clients` and
  `anti-patterns` only part of what was added since v2.142.0 (`4c6e653`, the last bundle's version) was read.
  The other neighbor sections were not re-read; their verdicts are carried and marked so in `02_COVERAGE.md`.
- **Library:** LibKa0s **v1.150.0**. Vendored Sim 9, SimTimeline 3, SimPanel 14, SimPanelRender 9. Of
  `docs/api/Sim/version-9.3.14.9-docs.md` the difference from the document the last bundle read and its
  passages on `close` were read.
- **Clients:** `retail+forever` (`scripts/roster_clients.py AbsorbTracker`).
- **Earlier answers:** nothing was deferred in 2026-12-26. Its TS-1 landed (`15e6dc8`). The 2.2.0 release run
  answered *Refreshed* (`docs/automated-tests/20261226-134101/ANALYSIS.md`).

## What changed since the last bundle

The diff of `core/`, `modules/`, `settings/`, `locales/` and the TOC was read whole.

| Change | Player-visible? | Effect on the preview or the sim |
|---|---|---|
| **Tool window scale**, a fourth row on General > Window (`settings/General.lua:455`) | yes | None on the bars. It sizes the library's windows, the sim's step window among them |
| Version 2.2.0, comments | no | none |
| LibKa0s v1.142.0 to v1.150.0 | library windows | SimPanel 14 and SimPanelRender 9 take the scale; "nothing is owed in code" |

No render path, data set, scenario, step, refusal or string that either mode uses changed.

## 1.1 What the addon draws

Unchanged: six HUD bars (three absorb, three heal-absorb, the latter off by default), no window of its own.
The option rows a render path reads are the same set. No event-driven feature was added.

## 1.2 Test and sim data

- **A. Test mode.** None of its own: unlocking is the preview (preview-mode's Exception).
- **B. Unlock preview.** `NS.PaintPlaceholder` (`modules/Display.lua:126`): three-fifths full, reading *Absorb* or
  *Heal absorb* by kind. Fixed values, so it draws the same every time.
- **C. Simulator.** `modules/Sim.lua`: `fight` (10 steps), `drain` (5), `refresh` (5) and `healabsorb` (7), all on both
  clients. The seam wraps nothing and `deliver` answers 0. Fixed fractions of each bar's maximum.
- **D. One-shot.** `/at debug hold <value> [secs]`; the skin picker's eye drives the lock.
- **E. Sample people.** None. The bars draw no name.
- **F. Suites.** `test_sim`, `test_sim_strip`, `test_sim_start_panel`, `test_skin_picker_preview`, `test_sample_names`, and the
  sim and unlock cases of `test_fade`, `test_bar_max` and `test_kepttabs`.
- **G. Smoke rows.** `SIM-1` to `SIM-17`, `FADE-1` to `FADE-14`. Blank Results: `SIM-4` to `SIM-8` and `FADE-14`. The 2026-12-26
  bundle said no test or sim row was blank. That was wrong for `SIM-4` to `SIM-8`.
- **H. Docs.** README's *The sim*, `docs/scope.md:15`, `docs/slash-dispatch.md:183` match the code. `docs/module-map.md`
  did not (TS-3).

## 1.4 The client split

No difference between the clients. The data names no item, spell or encounter, so no id can be out of date.

## 1.5 Secret values and combat

- The absorb, heal absorb and max health reads arrive secret on Retail in combat. Two cases drive the paint with
  the kit's secrets (`tests/test_display.lua:1095`, `:1151`).
- The sim refuses in combat and stops when it starts (`tests/test_sim.lua:306`, `:562`; SIM-8, SIM-9).

## 1.7 Baseline

| Check | Retail | WoW Forever |
|---|---|---|
| `lua tests/run.lua --jobs auto` | 1301 passed, 0 failed, 1 skipped | 1301 passed, 0 failed, 1 skipped |
| `luacheck .` | 0 warnings / 0 errors in 103 files | (one run) |

## Probe

A temporary case in a copy of the repo, outside it, checked three mid-session states:

- Target turned on while `fight` runs: the bar shows with its strip, and nothing paints it until the next step
  (0 fill writes at the enable, 1 after the next step).
- The Player bar's Bar maximum changed to *Custom value* while `fight` is paused: the same, 0 writes, then 1.
- Every bar turned off and the step window hidden while `fight` runs: the session is still active, with 0 bars and no
  window on screen.
