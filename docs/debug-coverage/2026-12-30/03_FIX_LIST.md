# Absorb Tracker: debug coverage, fix list (2026-12-30)

Every row is for both clients. None is in the newest audit (`docs/audits/2026-12-30/`).

## Blocks a release

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:modules/Attach.lua:NoteResolve` | F7 | `modules/Attach.lua:115` | debug-logging-§4 |
| DC-2 | `DEBUG:unsafe:core/AbsorbTracker.lua:noteRejected` | F20 | `core/AbsorbTracker.lua:153` | debug-logging-§4 |
| DC-3 | `DEBUG:missing:core/Database.lua:RunMigrations` | F1 | `core/Database.lua:492` | debug-logging-§8 |
| DC-4 | `DEBUG:missing:core/Database.lua:InitDB:OnProfileDeleted` | F14 | `core/Database.lua:16`, `settings/Slash.lua:628` | debug-logging-§8, §10 |

| Row | Before | After, with an example | Fires | Test |
|---|---|---|---|---|
| DC-1 | Each placing of a bar with a stored position builds the line's text and key, logging on or off | Nothing is built while logging is off; the same line while it is on | on change, as today | logging off, 100 placings format nothing; logging on, one line per change |
| DC-2 | Each refused registration builds the line's key, logging on or off | Nothing is built while logging is off | once per event, as today | logging off, a refused event joins no text; the report still lists it |
| DC-3 | The upgrade runs at login, when logging is always off, so none of its 13 lines can land, not even a failed step's reason | The lines wait and appear when logging is turned on: `[Migrate] v7 -> v11`, `[Migrate] step v9 failed: <reason>` | once per login that upgrades | an old store upgraded with logging off, then on: the lines are there once; a failing step gives its reason; a current store holds nothing |
| DC-4 | Nothing, from the verb or the page | `[Set] deleted profile 'Alt'`, from one callback that both use | per deletion | a deletion by the verb and one straight through the database: one line each |

DC-2 costs something only on a client that refuses an event. It is listed as blocking because an unsafe line always is.

## Does not block

| Row | Stable id | Flow | Where | Rule |
|---|---|---|---|---|
| DC-5 | `DEBUG:missing:settings/Slash.lua:PROFILE_VERBS` | F15 | `settings/Slash.lua:605`, `:616`, `:618`, `:625`, `:627`, `:641` | debug-logging-§8 |
| DC-6 | `DEBUG:missing:modules/Attach.lua:Refresh` | F8 | `modules/Attach.lua:282`, `:292` | debug-logging-§8 |
| DC-7 | `DEBUG:missing:modules/Display.lua:RestoreBarPosition` | F7 | `modules/Display.lua:229` | debug-logging-§8 |
| DC-8 | `DEBUG:missing:modules/Attach.lua:SaveDrop` | F9, F10 | `modules/Attach.lua:227`, `:252`, `:257` | debug-logging-§8 |
| DC-9 | `DEBUG:missing:core/AbsorbTracker.lua:OnHealAbsorbChanged` | F4 | `core/AbsorbTracker.lua:309` | debug-logging-§8 |
| DC-10 | `DEBUG:missing:core/SkinSetup.lua:MaybeShowSkinPicker` | F19 | `core/SkinSetup.lua:341`, `:374` | debug-logging-§8 |

| Row | Before | After, with an example | Fires | Test |
|---|---|---|---|---|
| DC-5 | Chat only | `[Cmd] refused profile delete: current profile`, `[Cmd] refused profile copy: not found` | per refusal | each guard played |
| DC-6 | Nothing until the bar moves | `[Bar] re-attach held: in combat`, `[Bar] re-attach done: combat ended` | once per hold | a frame that loads in combat; 100 loads in one fight give one line |
| DC-7 | `[Bar] player bar attach target LateFrame not found`, though it was found | `[Bar] player bar could not attach to LateFrame: <the client's words>` | on change | a refused anchor gives this line and not the other |
| DC-8 | Chat only for the drop; nothing for a pick canceled or refused | `[Bar] player drop not measured: offsets kept`, `[Bar] player pick canceled`, `[Bar] player pick refused: in combat` | per event | each end played |
| DC-9 | Nothing | `[Absorb] heal absorb up: 0 -> 700`, `[Absorb] heal absorb gone: 700 -> 0`, and the events counted in `[Combat] left` | on change, player only | up and gone give one line each; 100 events behind one debuff give no more; a secret amount prints no number |
| DC-10 | Nothing | `[Skin] picker held: in combat`, `[Skin] notice held: in combat` | once per hold | the picker asked for in combat |

DC-9 is a judgment: the amount of a heal absorb is what its bar is for, but the `[Bar]` line and the report's absorb and
events sections already explain a bar that shows nothing, so it is not counted as blocking.

**Better left untraced** (to go in `docs/debug.md` with the ruling): the amounts of the target's and the focus's bars,
which change with every swap; each repaint; dragging before the drop.

## For LibKa0s

- **L-1** `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer` (`libs/LibKa0s/DebugLogTiming.lua:121`): a timed page open
  formats its parts, heap and total before the console checks whether logging is on. This addon times the General and
  Appearance pages and the skin picker. Low severity.
- **L-2** `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit` (`libs/LibKa0s/OptionsWidgets.lua:1008`): dragging in a
  color picker writes one `[Set]` line per throttled step, up to 20 a second, so a three-second drag can put about 60
  lines in the log. Only the color kept at the end matters to a reader. Low severity.
- `libs/LibKa0s/Slash.lua:516` and `libs/LibKa0s/Lifecycle.lua:149` join their line the same way, once per refused verb
  and once per edge. Named for the same report, not a row.

## Side findings

- A loading screen's `[World] login` wording can hardly ever land, since logging is off at login. Only the zone change
  form is seen. Harmless.
- `docs/debug.md` has a paragraph on what is not logged but no `## Not traced on purpose` heading. A ruling that leaves a flow
  untraced should add it.
