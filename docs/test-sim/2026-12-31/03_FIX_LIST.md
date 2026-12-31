# Test and sim mode re-look 2026-12-31: fix list

One gap, fixed in this run. Nothing is left for the owner.

| ID | Priority | Gap | Fix kind | Files | Test | Smoke | Clients | Outcome |
|---|---|---|---|---|---|---|---|---|
| TS-1 | P2 | A step's label was fixed when its list was built. Changing **Bar maximum** with the step window open left every step, and the chat line of each step played, naming the old share (Q1) | scenario labels | `modules/Sim.lua` | two cases in `tests/test_bar_max.lua`: changed mid-session, and changed with the window idle | SIM-19, new | both | Fixed |

## Earlier rows

- `SIM:2026-12-30:TS-1` (P1) and `SIM:2026-12-30:TS-4` (P2) no longer exist: both are built.

## Side findings, left alone

- **SF-B (carried).** A stand-down stops a session with the reason `"preview"`, where the Sim document asks for
  `"standDown"`.
- **SF-D (carried).** The diagnostics report prints a bar's raw `IsShown`, so one fading out reads `shown=true`.
- **SF-E.** A bar turned on during `/at debug hold` is not painted until the hold ends. It is a debug verb that ends
  itself within 60 seconds, so it is noted and not counted as a gap.

## Upstream items and deferred carry-overs

None. The amount format (D-3 of the settings review) was answered `leave`, so the sim owes nothing for it.
