# 05 — Execution Plan

7 roots and 2 dependents, keyed to `02_DEVIATIONS.md`. Each row is one commit, gated on `luacheck` and the
suite under both client profiles. Nothing is applied by this audit.

| Row | IDs | Grade | Blocks a release | Change | Proof | After |
|---|---|---|---|---|---|---|
| 1 | AT-100, AT-100a | Medium, MUST | yes | Stop the frame pick in `StandDown` | New step 4 case, red without the fix | — |
| 2 | AT-101, AT-101a | Medium, MUST | yes | Hide the step window in `StandDown` | New step 5 case, red without the fix | 1 |
| 3 | AT-102 | Low, MUST | no | `close = "session"`; reword SIM-3 and SIM-5 | New `test_sim` case; owner runs the two rows | — |
| 4 | AT-104 | Low, MUST | no | `previewStop` and `simStop` scenarios | `tests/perf.lua` reports 44 checks, 0 over | 2 |
| 5 | AT-103 | Low, MUST | no | Split the two long suites | Both under 1000 lines, case total unchanged | 1 to 3 |
| 6 | AT-80 | Low, MUST | no | One docs pass over the eleven items | Each grep in 03 re-run | 1 to 5 |
| 7 | AT-94 | Low, SHOULD | no | Bring the hub near 400 lines | `wc -l`; links and map re-checked | 6 |

Only rows 1 and 2 stand in the way of a release (releasing-§2.B17). The rest are warnings (W6) or advice.

**For the owner to run after the fixes:** a new smoke row for `/at disable` during a pick and with the step
window open, and SIM-3 and SIM-5 again if row 3 is ruled in.
