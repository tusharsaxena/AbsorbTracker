# Test and sim mode re-look 2026-12-31, second run: inventory

`/dev-copilot:wow-test-sim-mode-data release` (dev-copilot 3.2.0), run by the pre-release chain on
branch `feat/2026-12-30-pre-release` at `5925d13`. The last re-look is `docs/test-sim/2026-12-31/`, committed at
`2ce2046`. It no longer held, because later commits touched `core/`, `modules/` and `settings/`.

- **Standard:** Ka0s WoW Addon Standard **v2.154.0 (2026-12-31)**, from the sibling `../WowAddonStandards` checkout:
  clean, HEAD `e0d5927` equal to `git ls-remote origin master`. The diff from the last bundle's commit (`2a41941`)
  was read. `preview-mode` did not change in it. The sections were not re-read whole; their verdicts are carried for
  code that did not change.
- **Library:** LibKa0s **v1.152.0**. Vendored Sim 9, SimTimeline 3, SimPanel 14, SimPanelRender 9, the same as last
  time, so the Sim document (`docs/api/Sim/version-9.3.14.9-docs.md`) is the same too.
- **Clients:** `retail+forever` (`scripts/roster_clients.py AbsorbTracker`).
- **Owner answers:** none is waiting for this step.

## What changed since the last bundle

The whole diff of `core/`, `modules/`, `settings/` and `tests/` from `2ce2046` was read.

| Change | Effect on the preview or the sim |
|---|---|
| Attach to frame is a plain text box again (`845ef6f`: `modules/Attach.lua`, `settings/Appearance.lua`, `settings/UnitPanel.lua`, `core/AbsorbTracker.lua`) | None. Only the unsaved text of the box is gone; where a bar sits is stored and drawn as before |
| `Host.STEP_DELAY` removed (`3f78c96`, `modules/Sim.lua`) | None. Nothing read it: `Host.DelayAfter` takes the setting, then the step's own wait, then `Host.DEFAULT_WAIT` |
| A refused setting says why, in chat and in the log (`edf6923`, `settings/Slash.lua`, `settings/OptionsSetup.lua`) | None on the bars. It covers the sim's one setting too: `sim.stepDelay` still refuses a pace the slider cannot make (`tests/test_sim.lua:96`) |

## 1.1 What the addon draws

Six HUD bars, no window of its own, as before. No bar element, drawing option, state or event-driven feature was added
or removed.

## 1.2 Test and sim data

Groups A to H stand as listed in `docs/test-sim/2026-12-31/01_INVENTORY.md`, with these differences:

- **C. Simulator.** The same four scenarios (`fight`, `drain`, `refresh`, `healabsorb`) on both clients.
- **F. Suites.** `tests/test_savebox.lua` is gone with the save box. It never touched the preview or the sim.
- **G. Smoke rows with a blank Result.** `SIM-19` joins last time's list: `SIM-3` to `SIM-8`, `SIM-18`, `SIM-19`,
  `FADE-14`, `STATE-6`, `STATE-7`. No row was added by this run.

## 1.4 The client split

No difference between the clients. The data names no item, spell or encounter, so no id can be out of date.

## 1.5 Secret values and combat

No read or paint path that runs in combat changed. The secret cases stand (`tests/test_display.lua:730`, `:772`,
`:828`). The sim still refuses in combat and stops when it starts.

## 1.7 Baseline

| Check | Retail | WoW Forever |
|---|---|---|
| `lua tests/run.lua --jobs 1` | 1335 passed, 0 failed, 1 skipped | 1335 passed, 0 failed, 1 skipped |
| `lua tests/run.lua --jobs 4` | 1335 passed, 0 failed, 1 skipped | 1335 passed, 0 failed, 1 skipped |
| `luacheck .` | 0 warnings / 0 errors in 105 files | (one run) |
