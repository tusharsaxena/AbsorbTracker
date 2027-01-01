# Test and sim mode re-look 2026-12-30: plan and ledger

Approval: `release` carries the owner's ruling of 2026-12-28. Files 01 to 03 are frozen; only the ledger moves.

## Calls made

- **No new data, scenario or state word.** The release adds nothing the preview or the sim draws.
- **SIM-1 is left as it is.** It lists three scenarios in the picker, but it is signed off, and SIM-13 checks the
  fourth. Rewording it would clear a pass for no gain.
- **TS-1 and TS-4 are not built here.** One takes a control away and the other changes what is painted, so both are
  the owner's. A yes is carried out by the chain's `fixes` step.

## Ledger

| Row | What | Status | Commit |
|---|---|---|---|
| TS-1 | Pin the step window while a session runs | Waiting for the owner | |
| TS-2 | SIM-4 reworded, Result blank | Done | TS4-1 |
| TS-3 | module-map's Sim entries | Done | TS4-1 |
| TS-4 | Paint a bar that joins a running session | Waiting for the owner | |
