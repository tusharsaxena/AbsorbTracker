# Absorb Tracker: debug coverage, plan (2026-12-31, second check)

Status: closed

The owner answered both rows on 2026-12-31: yes, as recommended. DC-1 is built. The library row is the main session's to
report on LibKa0s.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:missing:settings/Slash.lua:applyDefault` | yes, 2026-12-31 | `tests/test_debugcoverage.lua` | DIAG-64 | a0b83131 |
| L-1 | `DEBUG:missing:LibKa0s/Sim.lua:Start` | yes, 2026-12-31 | | | none here: a LibKa0s issue |

## The counts

| | Before | After |
|---|---|---|
| Lines in a normal session | 112 | 112 |
| Lines in a steady state of 100 passes | 2 | 2 |
| Lines in the diagnostics report | 133 | 133 |

The session refuses no reset, so its count does not move. Each refused reset adds one line. The after counts are in
`docs/debug-coverage/2026-12-31-3/02_COVERAGE.md`.
