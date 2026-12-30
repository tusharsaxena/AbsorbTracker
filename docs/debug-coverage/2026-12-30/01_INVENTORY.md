# Absorb Tracker: debug coverage, inventory (2026-12-30)

- **Standard:** v2.153.1
- **Evaluated:** a12dd864e0f6a5102ba66f8ac26588801cb11865
- **Clients:** Retail and WoW Forever (roster). One codebase; every row below is for both.
- **LibKa0s:** v1.150.0, read from the vendored files.
- **Earlier bundles:** none. The newest audit (`docs/audits/2026-12-30/`) files no debug-logging deviation.
- **Read in the standard:** `debug-logging` whole; `releasing-§2` B18 and W7; `events-frames-taint-§8`; anti-patterns
  #90 and #91. In the other sections the check names (performance, preview-mode, slash-commands, clients, the two quirks
  sections, testing, documentation) only the passages on debug output were looked up.
- **Commit gate:** 1301 passed, 0 failed, 1 skipped, for Retail and for WoW Forever, in order and with `--jobs auto`;
  luacheck 0 warnings, 0 errors in 103 files.

Debug logging is off at every login and lasts one session (`NS.State.debug`).

## Flows and decision points

| Flow | Class | Where | Trace today |
|---|---|---|---|
| F1 login, saved settings upgraded | main | `core/Database.lua:492`, `core/Database.lua:474` | `[Migrate]`, but never at a login (DC-3) |
| F2 login, bars built, launcher | main | `core/AbsorbTracker.lua:68`, `core/LauncherSetup.lua:178` | `[Init]`, `[Launcher]`, held until logging is on |
| F3 absorb event to repaint | main | `core/AbsorbTracker.lua:294`, `modules/Timer.lua:17` | `[Absorb]` for the player's shield; `[Combat] left` counts events and repaints |
| F4 heal absorb event to repaint | minor | `core/AbsorbTracker.lua:309` | none (DC-9) |
| F5 a bar is shown or hidden, and why | main | `modules/Display.lua:485` | `[Bar]`, on change, with the reason |
| F6 unit swap (target, focus) | minor | `core/AbsorbTracker.lua:342` | `[Bar]` when it changes what shows |
| F7 bar placed, attached, target frame missing | main | `modules/Display.lua:221`, `modules/Attach.lua:115` | `[Bar]`, on change; the wrong reason when the client refuses (DC-7) |
| F8 attached bar re-placed after combat | minor | `modules/Attach.lua:274`, `modules/Attach.lua:292` | the result alone (DC-6) |
| F9 bar dragged | minor | `modules/Bar.lua:36`, `modules/Attach.lua:214` | `[Set] drag`; a drop that cannot be measured is chat only (DC-8) |
| F10 frame picked to attach to | minor | `modules/Attach.lua:240` | `[Set]` when it lands; canceled or refused is not logged (DC-8) |
| F11 combat entered and left | main | `core/AbsorbTracker.lua:381`, `core/AbsorbTracker.lua:414` | `[Combat]` |
| F12 setting written, refused, reset | main | `settings/Schema.lua:392` | `[Set]`; a refusal by a verb is `[Cmd]` |
| F13 profile switched, copied, reset | main | `core/AbsorbTracker.lua:510`, `core/AbsorbTracker.lua:522`, `core/AbsorbTracker.lua:532` | `[Profile]`, `[Set]` |
| F14 profile deleted | main | `settings/Slash.lua:628` and the Profiles page | none (DC-4) |
| F15 profile verb refused | minor | `settings/Slash.lua:605` to `settings/Slash.lua:641` | none (DC-5) |
| F16 stand-down and stand-up | main | `core/Lifecycle.lua:100`, `core/Lifecycle.lua:133` | `[Lifecycle]`, `[Life]`, `[Bar]` |
| F17 verb unknown or refused | minor | `settings/Slash.lua:771` | `[Cmd]` |
| F18 settings opened, refused in combat | main | `settings/OptionsSetup.lua:92` | `[Cfg]`, `[TIMING]` |
| F19 first-run skin picker and notice | minor | `core/SkinSetup.lua:334`, `core/SkinSetup.lua:374` | `[TIMING]` when it shows; held for combat is silent (DC-10) |
| F20 event refused by the client | minor | `core/AbsorbTracker.lua:153` | `[Events]`, once; and the report (DC-2 on its cost) |
| F21 sim, and debug hold | minor | `modules/Sim.lua:299`, `modules/Display.lua:165` | `[Sim]`, `[Bar] hold` |
| F22 long frames | minor | `core/DebugLogSetup.lua:246` | `[TIMING]`, while logging is on |

## The addon's own lines

| Tag | Where | Fires |
|---|---|---|
| `[Migrate]` | `core/Database.lua:281` to `:532`, 13 lines | per upgrade step, at login |
| `[Events]` | `core/AbsorbTracker.lua:153` | once per refused event |
| `[Absorb]` | `core/AbsorbTracker.lua:282`, `:287`, `:289` | on change |
| `[World]` | `core/AbsorbTracker.lua:330` | per loading screen |
| `[Combat]` | `core/AbsorbTracker.lua:404`, `:423`, `:426` | per edge |
| `[Profile]`, `[Set]` for profiles | `core/AbsorbTracker.lua:453`, `:512`, `:514`, `:525`, `:527`, `:533` | per event |
| `[Bus]` | `core/Bus.lua:104` | per caught error, text joined behind the flag |
| `[Life]` | `core/Lifecycle.lua:100`, `:133` | per edge |
| `[Launcher]` | `core/LauncherSetup.lua:67` | once |
| `[Bar]` attached | `modules/Attach.lua:124` | on change |
| `[Bar]` hold | `modules/Display.lua:159`, `:169`, `:176` | per event |
| `[Bar]` shown or hidden | `modules/Display.lua:494` | on change |
| `[Set]`, `[Cmd]` refusals | `settings/General.lua:246`, `settings/Slash.lua:354`, `:360`, `:371`, `:449` | per event |
| `[Cfg]` render error | `settings/UnitPanel.lua:437` | per error |

The library writes `[Debug]`, `[Init]`, `[Set]`, `[Cmd]`, `[Cfg]`, `[Launcher]`, `[Lifecycle]`, `[Sim]`, `[TIMING]`, `[Perf]`
and `[Diag]` through the sinks the addon passes it. Every descriptor with a `debug` field is given one. The frame pick has
no such field.

## The report's sections (`modules/Diagnostics.lua`)

| Section | What it prints |
|---|---|
| state | stored and code schema version, profile, enabled, stood down |
| lifecycle | the holds, the perf state, the bus |
| settings | what differs from the defaults |
| units | per bar: enabled, linked, exists, should show, why, last applied |
| frames | per bar: shown, size, anchor, stored position, attached to |
| media, colors | per bar: what each stored name resolved to, and the colors |
| absorb | per bar: the amount read now, and max health |
| events, rejected | what is registered, per bar, and what the client refused |
| repaint, counters | pending, hold, events and repaints since the last fight began |
| sim, ui, timing | the simulator, the settings and the launcher, how long pages took |
