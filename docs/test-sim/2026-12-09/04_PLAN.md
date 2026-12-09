# Test and sim mode re-look 2026-12-09: plan and ledger

Phase 2b of `/dev-copilot:wow-test-sim-mode-data`, run from [03_FIX_LIST.md](./03_FIX_LIST.md) over
[01_INVENTORY.md](./01_INVENTORY.md) and [02_COVERAGE.md](./02_COVERAGE.md). Checked against Ka0s WoW
Addon Standard v2.128.0 and LibKa0s v1.129.0. Files 01 to 03 are frozen from approval on; only the
ledger below moves. A row's Commit cell is filled by the next commit, since a commit cannot name
its own hash.

**No branch is created.** The run lead's fence puts this work on the already checked-out
`feat/2026-12-09-addon-polish`, a repo-local convention that takes precedence over the command's
`feat/<date>-test-sim` step. Commit subjects start `TS: `.

## Approval

The run lead approved the fix list on the owner's behalf, under the owner's ruling for the
2026-12-09 addon-polish run (a run lead acting on the owner's recorded go-ahead counts, per the
command's Phase 2). **Decision: approve.** Every row TS-1 to TS-7 is taken. TS-8 is a standard
finding with no local change, and it goes to P4. Nothing is dropped.

## Answers to the open decisions

The lead delegated these to this run's judgment. Each follows the fix list's recommendation.

1. **TS-2, how a locked sim shows its bars: (a).** A running session passes the visibility and
   unit-exists rungs of `NS.ShouldShowBar`, as unlocking does. The stand-down and per-unit `enabled`
   rungs still win. This matches the unlock preview and the class stand-in already in
   `core/Data.lua:325`. Option (b), refusing to start, would hide the very thing the sim exists to
   show. The rung asks `NS.IsSimRunning()` (a session active), not `NS.IsSimOn()`: an idle step window
   paints nothing, so it must not show a bar.
2. **TS-3, the scale: (a), fractions of the player's max health.** Read once at `prepare`, out of
   combat by the refusal. A read that is not a plain positive number (a secret, a nil, a zero) falls
   back to the 100K constant `/at debug hold` already uses. Option (b) needs a client check that the
   addon would have to build through `NS.Compat` (clients-§3).
3. **Which P3 rows now: all four** (TS-4 to TS-7). Each is small, and TS-4 and TS-7 ride on TS-3's
   changes anyway.
4. **TS-1's stop line:** `Simulation stopped: combat started.` as `stopText.combat`.
5. **TS-8:** left to P4 as a standard gap, already a row in
   `Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/plan-data/gaps/AbsorbTracker.md`. Nothing here
   depends on it.

## Claude's calls

- **TS-1 stops the session before the re-lock.** `OnEnterCombat` calls `NS.Sim:Stop("combat")` first,
  so an unlocked sim also stops with the combat line rather than the re-lock's *the bars were
  released* line. The session's `OnStop` already clears the hold and repaints.
- **TS-3's step fractions** keep the old story's shape. The old values over the old 200K peak become
  fractions of max health: `fight` drains 0.6 to 0.1, lands a shield at 1.25 (past max health, so the
  bar reads full and the text shows the number), then breaks. Labels read *Shield at 60% of health*,
  so the idle window's step list reads no client value.
- **TS-3's paint** passes the scale through `NS.PaintHold(value, scale)`. With no scale the hold keeps
  its 100K floor, so `/at debug hold` is unchanged.
- **TS-6's section** is named `sim`, after the Sim document's H8, and reports the session state, the
  scenario, the step, the panel and the hold.
- **SF-1 and SF-2** are left alone as the fix list says, and recorded as side findings S-3 and S-4 in
  `Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/plan-data/side-findings/AbsorbTracker.md`.

## Rows left for later

- **TS-8** (standard): P4, as above.
- **U-1** (LibKa0s documentation): already a gaps row. No local patch.

## Ledger

| ID | Fix | Status | Commit |
|---|---|---|---|
| TS-1 | Combat starting mid-sim stops the session, locked or unlocked | done | ee7b1c8 |
| TS-2 | A locked sim shows every enabled bar, whatever the visibility mode or the unit | done | 0df84e4 |
| TS-3 | The sim fills against the player's max health, with one over-max step | done | 96d50a3 |
| TS-4 | The held-shield case reads the bar, not `PaintHold`'s argument | done | 1508f22 |
| TS-5 | A secret absorb and a secret max health reach the widgets, on `Kit.secret` | done | bd8b7ad |
| TS-6 | The diagnostics report carries a `sim` section | done | fbe0345 |
| TS-7 | Smoke index ranges and SIM-1's panel title | done | (this commit) |
| TS-8 | Standard: does the sim refusal bind a `lockIsPreview` addon | P4 | n/a |
