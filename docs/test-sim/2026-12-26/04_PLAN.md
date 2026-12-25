# Test and sim mode re-look 2026-12-26: plan and ledger

Phase 2b. Files 01 to 03 are frozen from approval on; only the ledger below moves.

## Approval

The owner asked for the test and sim data of every roster addon to be regenerated and said "use your best
judgement for this, dont wait for my approval". The run lead recorded the go-ahead in Ka0sAddonsCommonTasks
`docs/2026-12-26-RELEASE/TEST_SIM_RULINGS.md`: Absorb Tracker takes **TS-1**. No row was deferred.

## Claude's calls

- **What "Sim mode off" means in the case.** The box reads `NS.IsSimMode`, which is on while a session runs
  *or* its step window shows (`NS.IsSimOn`, `modules/Sim.lua`). `/at sim stop` alone leaves the step window up,
  so the box stays ticked by design. The case stops the session and closes the step window while the tab is
  away, then expects the box unticked. The fix list's step said "stop the session"; this is the same check with
  the window closed too.
- **Falsifiability, checked outside the repo.** In a throwaway copy with the library's kept-body re-show running
  no refresher (`OptionsTabbed.lua`'s `pcall(fn)` loop removed), the new case fails ("Sim mode reads the session
  started while away") alongside the Appearance case that already pinned the re-read. The repo was not touched.
- **No smoke row.** The box's live tick is SIM-2 and SIM-3, already signed off; the kept tab changes only how the
  box is re-shown, which the suite covers.

## Rows left for later

None. The side findings (SF-B, SF-C, SF-D) stay reported and left alone, as 03_FIX_LIST.md lists them.

## Ledger

| Row | What | Status | Commit |
|---|---|---|---|
| TS-1 | `tests/test_kepttabs.lua`: a kept Master controls tab re-reads Sim mode and Lock frame on its return | Done | TS3-1 |
