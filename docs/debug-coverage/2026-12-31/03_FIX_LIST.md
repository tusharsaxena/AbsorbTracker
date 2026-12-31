# Absorb Tracker: debug coverage, fix list (2026-12-31)

One row, for both clients. It is not in the newest audit (`docs/audits/2026-12-30/`). The check of 2026-12-30 missed it.

## Blocks a release

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-1 | `DEBUG:missing:settings/Slash.lua:set` | F12 | `settings/Slash.lua:838`, `settings/OptionsSetup.lua:101` | debug-logging-§8 |

| Row | Before | After, with an example | Fires | Test |
|---|---|---|---|---|
| DC-1 | A value the setting refuses leaves no line. `/at set units.target.position.relativeTo AbsorbTrackerFrame` answers with the old value, as if it had worked; the page's box only stays orange | From the verb, the library's own `[Cmd] refused set units.target.position.relativeTo: write refused (...)`, and chat says why. From the page, `[Set] units.target.position.relativeTo refused: A bar can't be attached to Absorb Tracker's own frames.`, and the same reason in chat | once per refused write | the verb and the page each refused: one line, and the reason in chat; an accepted value keeps its one `[Set]` line; logging off, nothing is built |

The cause: the slash descriptor's `set` drops the answer of `NS.SetByPath`, so the library cannot tell that the write was
refused (it asks for `false`, and has the lines ready). The page's `set` passes the answer on, but nobody says it. The
change is a returned answer and one line, but it also adds chat text a player sees, so the owner's yes covers both.

It blocks because writing a setting is a main flow that can end in nothing without a line. Two rows refuse a value today:
*Attach to frame* and the simulator's step delay.

## For LibKa0s

- **L-1** `DEBUG:missing:LibKa0s/Slash.lua:emitRefusal` (`libs/LibKa0s/Slash.lua:702`): a refused `set` logs `write refused
  (Invalid value for <path>)` and leaves out the row's own reason, which it prints in chat on the next line. A reader of the
  log learns that it was refused, not why. Low severity.

The two library rows of 2026-12-30 are reported as LibKa0s issues 184 and 185 and are not repeated here.

## Side findings

- LOOK-38 and LOOK-41 in `docs/smoke-tests.md` expect a refused frame name to be named in chat. Headless, neither the verb
  nor the page says it (DC-1), so LOOK-41 would fail on that step.
- `core/AbsorbTracker.lua:471` lifts an old-format profile on a switch without a line. The login upgrade already lifts every stored
  profile, so only a profile added by hand during a session could reach it. Not worth a line.
