# Debug surface

The console is **`LibKa0s-DebugLog-1.0`**'s, wired by `core/DebugLogSetup.lua`: the window, the
buffer (3000 lines, `lib.MAX_BUFFER`), the **Copy** box, the `on`/`off` seam and the chat
acknowledgment are the library's, and `/at debug`, `/at debug on` and `/at debug off` drive it the
way they drive every Ka0s console (`debug-logging`; the in-game walk is the DIAG checks of
[smoke-tests.md](smoke-tests.md)). The descriptor and the instance's surface are in
[module-map.md](module-map.md#debuglogsetup-coredebuglogsetuplua).

This page covers what the library does not: the **diagnostics report**, whose sections this addon
writes, the two addon-owned `debug` words, and the trace tags this addon logs under.

The console's title bar also carries the library's orange **Diagnostics** link, just right of the
Debug On/Off label; a click runs the same report, `NS.DebugLog:RunDiagnostics()`. Running the
report, by either slash form or the link, also **turns debug logging on for the session**
(`debug-logging-§14`), as `/at debug on` would; a `/reload` turns it off again.

| Verb | Runs | Console tag | Answers |
|---|---|---|---|
| `/at diagnostics` or `/at debug diagnostics` | `NS.DebugLog:RunDiagnostics()` over `NS.Diagnostics.Sections()` (`modules/Diagnostics.lua`) | `[Diag]` markers, one tag per section | Everything a maintainer asks first: build, state, settings, each bar's show ladder, frames, media, colors, the absorb readout, events, the repaint throttle, the combat counters and the UI |
| `/at debug events` | `printRejectedEvents` (`settings/Slash.lua`) | none (chat) | The event names the client refused this session |
| `/at debug hold <value> [secs]` | `runHold` (`settings/Slash.lua`) | none (chat) | Paints a fake absorb on the bars for 0.5 to 60 s (default 5), so a layout can be checked without a shield |

All of them live on the `debug` row of `NS.COMMANDS` (`settings/Slash.lua`), and the report has its
own `diagnostics` row as well. `runDebug` tests `diagnostics` first, then `on`, `off`, `events` and
`hold`; any other word, or none, toggles the console window.

## The raw-append rule

The report writes through the library's raw append (`NS.DebugLog:Add(tag, line)`, which
`RunDiagnostics` calls), and **not** through the gated sink `NS.Debug`. So it lands in full whatever
the flag said: you do not need `/at debug on` first, and turning logging on adds nothing to it. A
report the player asked for is not idle cost, and a console that stays empty because the flag
happened to be off reads as a broken verb (`debug-logging-§4`). The run turns logging on anyway
(see **What it does to the console** below), so the next reproduction is traced as well.

Two consequences follow:

- `debug` and `diagnostics` are reserved verbs (`slash-commands-§2`), so the report still answers
  while the addon is **disabled**, through both forms. The sections that describe released machinery
  say so (see **Stood down** below). `/at debug hold` is the one `debug` word that refuses while
  disabled, because it paints the bars ([slash-dispatch.md](slash-dispatch.md)). Under a perf
  capture's suspended arm alone (`/at perf measure b`, the `perf` hold) it answers the collection's
  `Not available during a performance capture.` instead, and no expiry timer is armed; the console
  logs `[Cmd] debug hold refused: perf capture`.
- Without LibKa0s, `core/DebugLogSetup.lua`'s degraded stub keeps the verbs from raising: `Show`
  prints the one "debug console window is unavailable" line and `Add` is a no-op. `/at diagnostics`
  prints `/at diagnostics is unavailable: the LibKa0s library did not load.`, writes nothing and
  returns 0. A report of a hundred lines sent to chat instead would be worse than none.

## `/at diagnostics`

The report (`debug-logging-§14`). Run it **after** reproducing the problem, not before: it is
appended below whatever the console already holds, so the trace you just produced and the state it
left behind travel in one **Copy**.

**Two forms, no third.** `/at diagnostics` and `/at debug diagnostics` (either case, and through
`/absorbtracker` as well as `/at`) are the same call. There is no `diag`, `dump` or `dx` alias:
`/at debug diag` is an ordinary unknown word, which toggles the console like any other, and
`/at diag` is an unknown command.

**What it does to the console.** It never clears it. When logging is off it **turns logging on for
the session** first, through the flag's one seam (`NS.DebugLog:SetEnabled(true)`), so the chat
`debug logging ON` line, `[Debug] logging enabled` and the `[Init]` summary land just above the
begin marker and the identity header reads `debug logging: on`. It never turns logging off, and with
logging already on it writes no second enable line; a `/reload` turns it off again, as it always
does. This addon keeps the library's default (its descriptor does not set
`diagnosticsEnablesLogging = false`). The sections themselves only print the flag and never change
it. The report shows the console if it was hidden. Then it prints one chat line, the only localized
line of the report: *Diagnostic report written to the debug console: N lines. Use Copy to share it.*

**It fills a step a frame** (LibKa0s#154, from 2026-12-22). The console's descriptor sets
`stepReports = true`, and the report (about 130 lines) is longer than the library's
`REPORT_SYNC_LINES` (100). So the begin marker is written in the verb's frame and the rest at most 50
lines and 5 ms a step, in order, each line under its own tag; the end marker lands last, a few frames
later. While lines are still to come the chat line reads *Diagnostics: N lines written, M to come*
instead. **Copy** writes the rest first, so a copy is always whole; **Clear** drops the rest silently;
a stand-down (`/at disable`, a perf capture) stops it with one `report line(s) not written: stopped`
line. A capped report of 100 lines or fewer still writes at once.

**The shape.** The library writes the frame and this addon writes the sections, in this order:

| Part | Tag | Written by | What it holds |
|---|---|---|---|
| Begin marker | `[Diag]` | the library | `==== Ka0s Absorb Tracker diagnostics begin ====` |
| Identity header | `[Diag]` | the library | The `[Init]` summary line (version, schema, profile), the client version, build, date and interface, the locale, the debug flag, `InCombatLockdown()` and `UnitAffectingCombat("player")`, and every LibKa0s file **running** in the client with its minor. Running, because under LibStub another addon's newer copy may be the one loaded |
| `state` | `[Diag]` | this addon | The schema version stored (global and profile stamp) and in code, the active profile, stored `enabled` against the stand-down latch, and test mode: none, because the unlocked view is this addon's preview (`options-ui-§15`), so the line says whether the bars are unlocked |
| `lifecycle` | `[Life]` | this addon | The Lifecycle holds, the perf probe (capturing, run, armed) and whether the bus is live or stood down |
| `settings` | `[Set]` | this addon | The six addon-wide globals (`enabled`, `visibility`, `alpha`, `scale`, `locked`, `throttleWindow`) and `global.minimap.shown` always; every other schema row only when it differs from its default, each as `path = value (default)`; then the session-only console toggle `state.debugConsole` |
| `units` | `[Unit]` | this addon | Per bar (player, target, focus and the three heal-absorb bars, AT-8): its switch, the mirror and its source unit, `UnitExists` of its token, its `kind=` and `token=`, then `NS.ShouldShowBar` with the rung that decided it (`NS.VisibilityReason`) against what `ApplyVisibility` last applied (`NS.LastAppliedVisibility`) |
| `frames` | `[Frame]` | this addon | Per bar frame: shown and visible, alpha against `NS.GetBarAlpha`, scale, size, the live anchor against the stored position and the default-position flag, and the drag handle. `not built` for a bar never created |
| `media` | `[Media]` | this addon | Per unit, the four media rows (`barTexture`, `bgTexture`, `border`, `font`): the LibSharedMedia name the bar draws (the skin's while that key's *Use the skin's ...* companion is on, else the stored pick, `NS.MediaKey`), the path it resolved to, the rung that resolved it, asked of LSM itself: `lsm`, `lsm default` (LSM answered its own default for a name nobody registered, as when a SharedMedia pack is uninstalled) or `fallback`, and `skin=yes` or `skin=no`, whose name it is |
| `colors` | `[Color]` | this addon | Per unit: the class token of the unit the bar renders (not the mirror source's, `options-ui-§17`), the four class-color flags, and the resolved RGBA of bar, background, border and text |
| `absorb` | `[Absorb]` | this addon | Per bar: `UnitGetTotalAbsorbs` (`absorb=`), or `UnitGetTotalHealAbsorbs` (`heal absorb=`) on a heal-absorb bar, and `UnitHealthMax`, printed as they are when a concat can survive them and as `<secret>` when not |
| `events` | `[Events]` | this addon | The AceEvent events the addon holds, read off AceEvent's own registry, and each unit frame's amount event (`UNIT_ABSORB_AMOUNT_CHANGED`, or `UNIT_HEAL_ABSORB_AMOUNT_CHANGED` on a heal-absorb bar, AT-8) / `UNIT_MAXHEALTH` registration |
| `rejected` | `[Events]` | this addon | What `/at debug events` prints: every event name the client refused this session. The topic word stays for a quick look without the rest |
| `repaint` | `[Repaint]` | this addon | Whether a coalesced repaint is pending (`NS.IsRepaintPending`), the throttle window, and the time left on a `/at debug hold` |
| `counters` | `[Counters]` | this addon | `NS.SessionCounters()`: absorb events, heal absorb events, repaints and the last absorb since the last combat start. They count only while logging is on, which the line says |
| `sim` | `[Sim]` | this addon | The `/at sim` session (the Sim document's H8, TS-6): `session=idle` with whether the step window is shown and the library present, or `session=running` with the scenario, the step against the total, playing and paused, the step window, whether the hold is armed, whether the show ladder's sim rung shows the bars, and the scale (the player's max health read at the start) |
| `ui` | `[UI]` | this addon | Whether the settings panel is open, the launcher registered and shown, and any library from the addon's list that is missing from this install |
| `timing` | `[TIMING]` | the library's section, listed by this addon | The open timer's counts this session (LibKa0s DebugLogTiming 1): per label, how many, the first, the last and the largest ms, or `no timed opens this session`. The labels are below, under *Timing lines* |
| `truncated` line | `[Diag]` | the library | Only when a cap bit: `truncated: N line(s) omitted, per-list caps hit=yes/no` |
| End marker | `[Diag]` | the library | `==== Ka0s Absorb Tracker diagnostics end: N line(s) ====`, counting both markers |

A full report on a default install runs to well under 150 lines; `tests/test_diagnostics.lua`
holds it there.

**Stood down.** While the addon is disabled every section still runs. `events` prints one line,
`stood down: every registration released (holds: ...)`, rather than an empty registration set that
looks like a fault, `lifecycle` reports the bus as stood down, and `repaint` reads `pending=stood
down`. Stored configuration (settings, units, media, colors) prints as normal.

**Caps.**

- The whole report: at most `min(lib.DIAG_MAX_LINES, lib.MAX_BUFFER - 100)` lines, markers
  included. That is **1200** at LibKa0s v1.60.0 (`min(1200, 3000 - 100)`), so a full report leaves at
  least 1800 lines of trace above it in a full console. Two lines stay reserved for the `truncated`
  line and the end marker, so a capped report still ends properly.
- The rejected-events list: 40 names (the library's `DIAG_MAX_PER_LIST`), then `(+N more)`.
- A long list on one line (the AceEvent set, missing libraries) wraps onto continuation lines at
  200 characters rather than being cut.

**What it deliberately does not read or call.**

- **No writes and no machinery** in any section (the run's one write is the session logging flag,
  above). No setter or `NS.SetByPath`, no bus publish, no
  `NS.RequestRepaint`, no `SyncUnitEventFrames`, no Lifecycle hold, no timer, no `Show`/`Hide`, no
  `OpenOptionsPanel`, and never `Clear()`. It reads through the four read-only seams (`NS.VisibilityReason`,
  `NS.LastAppliedVisibility`, `NS.IsRepaintPending`, `NS.SessionCounters`) and through getters.
- **No arithmetic on a secret.** In restricted content `UnitGetTotalAbsorbs` and `UnitHealthMax`
  answer secret values. The report never compares, converts or formats them: `NS.IsConcatSafe` is
  the only question asked of them, and a secret prints as `<secret>`. It never reads the bar's own
  `GetValue` or `GetText`, which hold the same secret. A number it formats is first proved readable
  with `out:readable`; one that is not prints as `?`.
- **No protected API**, so it is safe in combat.
- **No raw values.** Every value reaches a line as an argument to the library's `out:add`, which
  stringifies it through `SafeToString` before any format sees it. Color, texture and hyperlink
  escapes are stripped, so the **Copy** text is clean.
- **Each section under its own `pcall`.** A section that raises costs one line, `section <name>
  failed: <err>`, and the next section still runs.
- **AceEvent's registry is walked, never indexed.** CallbackHandler builds an empty entry for any
  event name it is indexed with, so the `events` section uses `pairs` and changes nothing.

Nothing is redacted: the report goes to the maintainer privately with a bug report. Report lines
are English diagnostic text and do not go through `NS.L`; the one chat line does.

## Timing lines

Each settings draw and transition the 2026-12-19 perf audit named runs under `NS.TimeOpen`
(`core/DebugLogSetup.lua`), the library's open timer. With logging on, each writes one line:

`[TIMING] <label>[ (first)]: <ms> ms heap <+MB> MB[ (over the <N> ms budget)]`

| Label | Kind (budget) | When |
|---|---|---|
| `Appearance page` | open (50 ms) | The Appearance page's first draw, and a re-show after a refresh marked it dirty |
| `Appearance tab` | transition (16 ms) | A tab click on Appearance (a click back re-shows the kept tab) |
| `Appearance unit` | transition (16 ms) | A pick in Appearance's Unit dropdown (a unit picked before re-shows its kept tab) |
| `General page` | open (50 ms) | The General page's first draw, and a dirty re-show |
| `General tab` | transition (16 ms) | A tab click on General |
| `Skin picker` | open (50 ms) | The first-run skin picker's show (at login and after a profile change; `/at skin` is not timed) |

`(first)` marks the label's first line this session. The counts are kept with logging off too, so
the diagnostics report's `timing` section shows the login picker's figure. While logging is on, the
library's long-frame watch (`NS.DebugLog:WatchLongFrames(true)`) also writes
`[TIMING] long frame: <ms> ms (last work: <label>, ...)` for any frame past 100 ms; with logging off it
sets no `OnUpdate`. Read the ms against the budget; the offline widget and byte ceilings are in
[performance.md](performance.md#frame-budgets-performance-13).

## Reports

A **report** is a multi-line read-out the player asks for by name (debug-logging-§15, the owner's
ruling of 2026-11-08, LibKa0s#79). It goes to the debug console, not chat, through the library's
`NS.DebugLog:Report(tag, title, fn)`:

| Verb | Title | Console tag | What it writes |
|---|---|---|---|
| `/at profile list` | `profile list` | `[Profile]` | The header `/at profile list`, then one row per profile, indented two spaces, the current one ending ` (current)`, in `Slash.ProfileNames` order (sorted ignoring case) |
| `/at diagnostics` | (its own helper) | `[Diag]` and per section | The diagnostics report above; it keeps debug-logging-§14's own helper and chat line |
| `/at perf report`, `/at perf dump` | (LibKa0s-Perf's) | `[Perf]` | The capture's report and dump, written and revealed by the Perf library through `core/PerfSetup.lua`'s `log` and `showLog` hooks |

What a report verb does:

- **It lands whatever the logging flag reads**, through the ungated append, and it never turns
  logging on or off. It is not a trace.
- **The console opens if it is hidden.**
- **Chat gets exactly one line**, the pointer, routed through `NS.L` like the diagnostics line:
  *profile list: N lines written to the debug console. Use Copy to share it.* N counts the header.
- **A refusal stays in chat and writes nothing**: `/at profile list` without AceDB prints
  `Profile system requires AceDB-3.0` and no report.
- **Without the library** the DebugLog stub's `Report` prints the rows in chat with no pointer,
  because there is no console to point at.

What stays in chat: acknowledgments and one- or two-line answers (`/at profile current`, `/at
version`, `/at debug events`, the `get`/`set` echo), refusals, usage and errors, the help index
(`/at help`, the `Profile commands` block), the reserved `/at list`, and bare `/at profile`, which
is the library's `CliProfile` list followed by this tree's sub-help. The in-game walk is PROFILE-17
of [smoke-tests.md](smoke-tests.md).

## Coverage

With `/at debug on`, the gated sink `NS.Debug` writes these tags. They are what the report's trace
above the begin marker is made of, and they are chosen so a pasted log can answer why the addon did
what it did (`debug-logging-§8`): the flows, the state edges it reacts to, work it held and let go,
each refusal with the guard that made it, the dependencies, and each error it caught.

**Which lines are the library's.** LibKa0s writes some of these lines itself, through the gated sink
this addon passes as each descriptor's `debug` (Slash, Options, Lifecycle, Launcher, Sim): `[Lifecycle]`
whole, the dispatcher's `[Cmd] refused ...` lines, the Options major's `[Cfg]` lines and the
launcher's `[Launcher]` state lines, the sim session's `[Sim]` lines, plus `[Init]`, `[Debug]`, `[Set]` and `[Perf]` as before. The
**Written by** column names them. This addon writes no copy of a library line: its own lines say
only what the library cannot know (`[Life]`'s teardown and rebuild, its own verbs' `[Cmd]`
refusals). Its "once" and "on change" lines use the console's change gates (`DebugOnce`,
`DebugChanged`) rather than tables of its own, so the console's Clear and turning logging on
re-arm them, and the launcher's state lines go through the console's at-enable queue
(`DebugAtEnable`). `tests/test_debugcoverage.lua`, `tests/test_launcher.lua` and
`tests/test_slash.lua` pin the library lines landing here, each once, with one exception: the
Options major's `register parked (in combat)` / `register flushed (combat ended)` pair is reached
only by a first registration inside combat, which the shared harness (registered at load) cannot
replay, so that pair rests on the library's own suite (LibKa0s `tests/test_options_combat_debug.lua`).

| Tag | Written by | When |
|---|---|---|
| `[Init]`, `[Debug]` | the library, `core/DebugLogSetup.lua` (the summary) | On `/at debug on` and `off`: the flag change, and the session summary (version, schema, profile). The summary adds, only when there is something to say, the number of events the client refused, `stood down (holds: ...)` when the addon is inert at that moment, and `missing libraries: ...` for any library from the report's list this install lacks. Logging is off at login, so this is the one place the dependency line is said, once |
| `[Lifecycle]` | `LibKa0s-Lifecycle-1.0` (the library's line) | Each stand-down and stand-up edge, naming the hold that moved and the resulting set: `stood down: added disabled (holds: disabled)` (or `perf` during a capture's suspended arm) and `stood up: released disabled (holds: none)`. A call that moves no edge writes nothing |
| `[Life]` | `core/Lifecycle.lua` | Straight after the library's `[Lifecycle]` edge, what this addon's teardown and rebuild found: `teardown: pending repaint dropped=yes` or `=no`, and `rebuild from current state: N bus subscription(s) replayed`. Never the edge or the holds a second time |
| `[World]` | `core/AbsorbTracker.lua` | `PLAYER_ENTERING_WORLD`, naming the kind: `login`, `reload` or `zone change` |
| `[Skin]` | `core/SkinSetup.lua` | The first-run skin picker or the skin notice put off by combat: `picker held: in combat`, `notice held: in combat` |
| `[Combat]` | `core/AbsorbTracker.lua` | Combat starts (`entered`, or `entered: bars re-locked` when the bars were unlocked), and on leaving it one rollup, `left: N events, N heal absorb events, N repaints, final=<value>`: the player's absorb events, the player's heal absorb events, the repaints, and the final absorb when it is readable |
| `[Absorb]` | `core/AbsorbTracker.lua` | The player's shield comes up or goes away (values only when readable), and the read turning secret or readable: one line per edge through the console's change gate (`DebugChanged`), restated after a Clear or turning logging on, so a log from restricted content says why it holds no transitions. The player's heal absorb the same way: `heal absorb up: 0 → 700` (`not read yet → 700` when the first read finds one already up), `heal absorb gone: 700 → 0`, and one `heal absorb reads secret: transitions not traced until readable` per secret stretch |
| `[Bar]` | `modules/Display.lua` | A bar is shown or hidden, with the rung that decided it (only on a change, through the console's change gate `DebugChanged`, so a Clear or turning logging on restates it). A `/at debug hold` holding live repaints for N s, and its end: `hold expired` or `hold cleared early` (a re-lock, a second hold, a stand-down). From `modules/Attach.lua` (AT-6), through the same change gate: where an attached bar sits, `attached to <name>`, `attach target <name> not found: on the screen at its offsets until it loads`, `on the screen`, or `could not attach to <name>: <the client's words>` when the client refuses the anchor. Also from there: a re-attach that combat put off, `re-attach held: in combat` once per hold, and its end, `re-attach done: combat ended` or `re-attach not needed: combat ended`; a drop whose place could not be read, `<unit> drop not measured: offsets kept`; and a frame pick `canceled` or `refused: <why>` |
| `[Set]` | `LibKa0s-Schema-1.0`, `core/AbsorbTracker.lua`, `settings/General.lua`, `settings/OptionsSetup.lua` | Every setting write, as `path = value`; one line per bulk copy or reset instead of one per row (`debug-logging-§10`); a profile copied, reset or deleted (`deleted profile '<name>'`, from the verb or the Profiles page); `locked: unlock refused (in combat)`; and a value refused on the settings page, `<path> refused: <reason>`, with the reason in chat as well (from `/at set` the refusal is the library's `[Cmd]` line) |
| `[Profile]` | `core/AbsorbTracker.lua` | The active profile changed |
| `[Cmd]` | `LibKa0s-Slash-1.0` (the library's lines), `settings/Slash.lua` | A command refused, naming the guard. The library's, for every refusal the dispatcher decides, as `refused <verb>: <guard>`: the disabled gate (`refused toggle: disabled`), an `unknown verb`, `get` / `set` / `reset` `usage` and `not found`, a `parse` or `write refused`, `no default`, and the profile switch's `unavailable`, `already current`, `in combat` and `unknown profile`. This addon's, for its own verbs the dispatcher never refuses: `/at debug hold` (addon disabled, stood down, bad arguments, every bar disabled), `/at toggle` with an unknown unit, and `/at profile` `new`, `copy` and `delete`, as `refused profile <verb>: <guard>` (`no name given`, `already exists`, `current profile`, `not found`), `refused profile: AceDB-3.0 missing`, and `refused reset <path>: <reason>` when the setting itself refuses its default (Attach to frame, in combat), with the reason in chat as well |
| `[Events]` | `core/AbsorbTracker.lua` | The client refused an event registration: once per name, however many syncs retry it, through the console's change gate (`DebugOnce`), so a Clear or turning logging on re-arms it |
| `[Bus]` | `core/Bus.lua` | A subscription was refused on stand-up |
| `[Migrate]` | `core/Database.lua` | A settings upgrade: what each step changed, one `v7 → v11` line for the run, and `step vN failed: <reason>` or `pre-ladder sweep failed: <reason>`. The upgrade runs at login, when logging is off, so the lines wait in the console's at-enable queue (`DebugAtEnable`) and land once, the first time logging is turned on, after `[Init]` |
| `[Cfg]` | `LibKa0s-Options-1.0` (the library's lines), `settings/UnitPanel.lua` | The library's: the settings panel opened, a register parked in combat and its `register flushed (combat ended)`, an open refused in combat, and each act the combat lock refused, once per combat, as `<what> refused (in combat)` (`write <path>`, `defaults <page>`, `button <text>`, `toggle <label>`, `tab <key>`, `show <page>`, …). This addon's: a unit panel render that raised, once per distinct error through the console's change gate (`DebugChanged`), so a Clear re-arms it |
| `[Launcher]` | `LibKa0s-Launcher-1.0` (the library's lines), `core/LauncherSetup.lua` | The library's: `Register`'s state lines (`LibDataBroker-1.1 absent; no launcher`, `LibDBIcon-1.0 absent; broker plugin only`, `registered`), held by the console's at-enable queue and written the first time logging is turned on, after `[Init]`, once; and its event notes. This addon's: a launcher click that found no `/at` handler to run |
| `[Sim]` | `LibKa0s-Sim-1.0` (the library's lines, through `modules/Sim.lua`'s descriptor `debug`) | The `/at sim` session: `started <scenario> (size, seed)`, `ready: <scenario>`, `stopped (<reason>): N events`, and each failure the library catches (a prepare, a step, a listener, a stop step, the step window) |
| `[Perf]` | `LibKa0s-Perf-1.0` | The perf run's lines, written ungated ([performance.md](performance.md)) |

**Quiet steady state** (`debug-logging-§9`). The addon's repeating paths log nothing while nothing
they report changes: the absorb and max-health events, the coalesced repaint pass, the target and
focus swaps and the visibility pass. The absorb path logs only a shield's transition or the
readable/secret edge, for the shield and for the heal absorb, and the visibility pass only a bar
that changed state.
`tests/test_debugcoverage.lua` drives each of them repeatedly and holds the log still.

**Deliberately not logged.** A per-event or per-pass line on any path above; each target or focus
swap (a `[Bar]` line already says when one shows or hides a bar); which unit frames are
registered after a toggle (the `[Set]` line for `units.<unit>.enabled` says it, and the report's
`events` section shows the result); and a media fallback, which the report's `media` section
names per row. The disabled state's chat lines still go to chat: the `[Cmd]` line is the log's copy
of the refusal, not a second message to the player.

## Not traced on purpose

The owner's ruling of 2026-12-31, on the debug coverage check of 2026-12-30
(`docs/debug-coverage/2026-12-30/`). The next check leaves these alone.

| Flow | Why no line | Ruled |
|---|---|---|
| The amounts on the target's and the focus's bars, shield and heal absorb | They change with every swap, so a line would report the swap and not the addon. The report's `absorb` section reads them on request | 2026-12-31 |
| Each repaint | It repeats many times a second in a fight. The `[Combat] left` line counts them | 2026-12-31 |
| Dragging a bar before the drop | It repeats every frame. The drop writes the position kept, as `[Set]` | 2026-12-31 |

## Which to paste

For any bug, follow the README's **Reporting a bug** steps: `/at debug on`, reproduce the problem,
run `/at diagnostics`, then open the console with `/at debug` if it is not already open, press
**Copy** and include the entire output with the report. That one copy holds the trace and the whole
report, and the report already carries what `/at debug events` prints. A report run before
reproducing leaves logging on, so what follows it is traced too.

- For a bar that is missing or showing when it should not, run the report **while the bar is in
  that state**: the `units` section names the rung of the show ladder that decided it.
- For a bar that draws with the wrong texture, border or font, the `media` section says whether
  LibSharedMedia resolved the stored name or the addon fell back to its own literal.
