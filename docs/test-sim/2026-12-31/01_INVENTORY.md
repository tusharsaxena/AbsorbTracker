# Test and sim mode re-look 2026-12-31: inventory

`/dev-copilot:wow-test-sim-mode-data release` (dev-copilot 3.1.1), run by the pre-release chain on
branch `feat/2026-12-30-pre-release` at `75ad3b3`. The last re-look is `docs/test-sim/2026-12-30/`, at `b1e79b4`.

- **Standard:** Ka0s WoW Addon Standard **v2.153.1 (2026-12-30)**, from the sibling `../WowAddonStandards` checkout:
  clean, HEAD `2a41941` equal to `git ls-remote origin master`. That is the commit the last bundle measured against,
  so its verdicts were kept for code that did not change. Read again: `preview-mode`, *The in-game simulator*,
  *Where the strip sits* and *Kept current at every release*. The neighbor sections were not re-read.
- **Library:** LibKa0s **v1.151.1**. Vendored Sim 9, SimTimeline 3, SimPanel 14, SimPanelRender 9, the same as last
  time. Of `docs/api/Sim/version-9.3.14.9-docs.md`, the passages on `stepLabel` were read.
- **Clients:** `retail+forever` (`scripts/roster_clients.py AbsorbTracker`).
- **Owner answers:** `SIM:2026-12-30:TS-1` and `SIM:2026-12-30:TS-4` were both yes. The `fixes` step built them
  (`430c007`, `f279faf`), and both are checked again below. None is waiting for this step.

## What changed since the last bundle

The diff of `modules/`, `core/Lifecycle.lua`, `core/SkinSetup.lua`, `core/WidgetsSetup.lua`, `settings/Slash.lua` and
`settings/UnitPanel.lua` was read; the rest was read as commit summaries.

| Change | Effect on the preview or the sim |
|---|---|
| The step window has no close mark and ignores Escape during a session (`modules/Sim.lua`, `close = "session"`) | Closes last time's O3 |
| A bar turned on or rescaled mid-session shows the current step (`NS.RepaintSimStep`) | Closes last time's O2, and shows up Q1 below |
| Standing down closes the idle step window and stops a frame pick (`core/Lifecycle.lua`) | The window's lifetime. Pinned by three cases in `tests/test_disabled.lua` |
| A linked bar's Position and Attach rows are drawn on the settings page | The bar's place already applied live; the preview draws it there |
| A client refusal of an anchor, heal absorb counts and other log lines (DC-1 to DC-10) | Log only |
| Settings words, the save box | None on the bars |

## 1.1 What the addon draws

Six HUD bars, no window of its own, as before. No bar element, drawing option or event-driven feature was added.

## 1.2 Test and sim data

- **A. Test mode.** None of its own: unlocking is the preview (preview-mode's Exception).
- **B. Unlock preview.** `NS.PaintPlaceholder` (`modules/Display.lua`): fixed values, by kind.
- **C. Simulator.** `modules/Sim.lua`: `fight` (10 steps), `drain` (5), `refresh` (5), `healabsorb` (7), on both clients.
- **D. One-shot.** `/at debug hold <value> [secs]`; the skin picker's eye.
- **E. Sample people.** None. The bars draw no name.
- **F. Suites.** As last time, plus the cases added for TS-1, TS-4, AT-100 and AT-101.
- **G. Smoke rows with a blank Result.** `SIM-3` to `SIM-8`, `SIM-18`, `FADE-14`, `STATE-6`, `STATE-7`.
- **H. Docs.** README *The sim*, `docs/scope.md`, `docs/slash-dispatch.md`, `docs/module-map.md` match the code.

## 1.4 The client split

No difference between the clients. The data names no item, spell or encounter, so no id can be out of date.

## 1.5 Secret values and combat

No read or paint path that runs in combat changed in what it hands a bar. The secret cases stand
(`tests/test_display.lua:730`, `:772`, `:828`). The sim still refuses in combat and stops when it starts.

## 1.7 Baseline

| Check | Retail | WoW Forever |
|---|---|---|
| `lua tests/run.lua --jobs 4` | 1335 passed, 0 failed, 1 skipped | 1335 passed, 0 failed, 1 skipped |
| `luacheck .` | 0 warnings / 0 errors in 106 files | (one run) |
