# Test and sim mode re-look 2026-12-31: plan and ledger

Approval: `release` carries the owner's ruling of 2026-12-28. Files 01 to 03 are frozen; only the ledger moves.

## Calls made

- **Fixed through the library's own field.** The step window asks the host for each label (`panel.stepLabel`), so no
  list is rebuilt and the session keeps its place.
- **The window is repainted only when the share changes.** The check runs on every appearance pass, so a slider drag
  does not redraw the window. The perf run stays at 45 checks with 0 over, and no ceiling was changed.
- **No new scenario or state word.** The release adds nothing the preview or the sim draws.
- **SIM-12 keeps its pass.** Its steps and what it expects did not change. The new behavior has its own row, SIM-19.

## Ledger

| Row | What | Status | Commit |
|---|---|---|---|
| TS-1 | The step window follows a new Bar maximum | Done | `0a595ba` |

Gate after the fix: 1337 passed, 0 failed, 1 skipped, under both client profiles, one job and four; luacheck 0/0.
