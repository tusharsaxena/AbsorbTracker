# Absorb Tracker: debug coverage, fix list (2026-12-31, second check)

One row, for both clients. It is not in the newest audit (`docs/audits/2026-12-31/`). It is the neighbor of the row built
today, which covered `/at set` and the settings page and not `/at reset`.

## Blocks a release

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-1 | `DEBUG:missing:settings/Slash.lua:applyDefault` | F12 | `settings/Slash.lua:846` | debug-logging-§8 |

| Row | Before | After, with an example | Fires | Test |
|---|---|---|---|---|
| DC-1 | In combat, `/at reset units.target.position.relativeTo` leaves the bar attached, answers `units.target.position.relativeTo = PlayerFrame` and gives no reason, in chat or in the log | `[Cmd] refused reset units.target.position.relativeTo: Can't attach a bar in combat.`, and the same reason in chat above the value | once per refused reset | the reset refused in combat: one line, and the reason in chat; the reset out of combat keeps its one `[Set]` line; logging off, no line |

The cause: the slash descriptor's `applyDefault` drops the answer of `NS.ApplyDefault`. Handing the answer to the library, as
`set` now does, is not enough: the library reads any `false` there as *no default* and would name the wrong reason. So the
addon says the reason itself and lets the library show the value that stayed.

It blocks because resetting a setting is part of a main flow, and here it ends in nothing without a line. Only the *Attach to
frame* rows refuse their default, and only in combat. The page's Defaults button is refused in combat by the library, with its
own line, and `/at resetall` resets the whole profile, so neither is affected.

## For LibKa0s

- **L-1** `DEBUG:missing:LibKa0s/Sim.lua:Start` (`libs/LibKa0s/Sim.lua:941`): a simulation that is refused (combat, an instance,
  a group, an unknown scenario, already running, the addon stood down) gives its reason in chat and writes no log line. The
  library prints every one of these, so the line is its to write, such as `[Sim] refused drain: A simulation cannot start in
  combat.` Low severity. The open issues 184 to 186 do not name it.

The library row of the earlier check (`DEBUG:missing:LibKa0s/Slash.lua:emitRefusal`) is ruled and not repeated here.

## Side findings

None. LOOK-38 in `docs/smoke-tests.md` expects a refused frame name to be named in chat, and it now is.
