# Absorb Tracker: debug coverage, plan (2026-12-31)

Status: closed

The owner answered both rows on 2026-12-31: yes, as recommended. DC-1 is built. The library row is the main session's to report
on LibKa0s. The rows of 2026-12-30 are built and closed in that bundle's own plan.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:missing:settings/Slash.lua:set` | yes, 2026-12-31 | `tests/test_debugcoverage.lua` | DIAG-63 | edf69234 |
| L-1 | `DEBUG:missing:LibKa0s/Slash.lua:emitRefusal` | yes, 2026-12-31 | | | none here: a LibKa0s issue |

The settings page's box is a plain text box again since LibKa0s v1.152.0: a refused name gives way to the stored one, and
does not stay in the box as the fix list says.

## The counts

| | Before | After |
|---|---|---|
| Lines in a normal session | 112 | 112 |
| Lines in a steady state of 100 passes | 2 | 2 |
| Lines in the diagnostics report | 133 | 133 |

The session refuses no setting, so its count does not move. Each refused write adds one line. The after counts are in
`docs/debug-coverage/2026-12-31-2/02_COVERAGE.md`.
