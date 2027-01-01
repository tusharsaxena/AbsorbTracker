# Test and sim mode re-look 2026-12-31, third run: inventory

`/dev-copilot:wow-test-sim-mode-data release` (dev-copilot 3.2.0), run by the pre-release chain on
branch `feat/2026-12-30-pre-release` at `82f2ca9`. The last re-look is `docs/test-sim/2026-12-31-2/`, committed at
`a5cad79`. It no longer held, because later commits touched `core/` and `settings/`.

- **Standard:** Ka0s WoW Addon Standard **v2.154.0 (2026-12-31)**, from the sibling `../WowAddonStandards` checkout:
  clean, HEAD `e0d5927` equal to `git ls-remote origin master`. It is the version and commit the last bundle was
  checked against, so the sections were not re-read and their verdicts are carried.
- **Library:** LibKa0s **v1.152.0**, not touched since the last bundle, so the Sim document is the same too.
- **Clients:** `retail+forever` (`scripts/roster_clients.py AbsorbTracker`).
- **Owner answers:** none is waiting for this step.

## What changed since the last bundle

The whole diff of `core/`, `modules/`, `settings/` and `tests/` from `a5cad79` was read. `modules/` did not change.

| Change | Effect on the preview or the sim |
|---|---|
| Three tooltips end with their default (`a5b2cf5`, `settings/Appearance.lua`, `settings/General.lua`) | None on the bars. The heal absorb bars' tooltip still names `/at sim start healabsorb`, which is still a scenario (`modules/Sim.lua:76`) |
| A refused `/at reset` says why, in chat and in the log (`a0b8313`, `settings/Slash.lua`) | None on the bars |
| Two comments corrected (`core/AbsorbTracker.lua`, `settings/UnitPanel.lua`) | None |

## 1.1 What the addon draws

Six HUD bars, no window of its own, as before. No bar element, drawing option, state or event-driven feature was added
or removed.

## 1.2 Test and sim data

Groups A to H stand as listed in `docs/test-sim/2026-12-31/01_INVENTORY.md` and corrected in
`docs/test-sim/2026-12-31-2/01_INVENTORY.md`. The smoke rows with a blank Result are still `SIM-3` to `SIM-8`,
`SIM-18`, `SIM-19`, `FADE-14`, `STATE-6` and `STATE-7`. This run adds none.

## 1.4 The client split

No difference between the clients. The data names no item, spell or encounter, so no id can be out of date.

## 1.5 Secret values and combat

No read or paint path that runs in combat changed, so the secret cases listed last time stand. The sim still refuses
in combat and stops when it starts.

## 1.7 Baseline

| Check | Retail | WoW Forever |
|---|---|---|
| `lua tests/run.lua --jobs 1` | 1337 passed, 0 failed, 1 skipped | 1337 passed, 0 failed, 1 skipped |
| `lua tests/run.lua --jobs 4` | 1337 passed, 0 failed, 1 skipped | 1337 passed, 0 failed, 1 skipped |
| `luacheck .` | 0 warnings / 0 errors in 105 files | (one run) |
