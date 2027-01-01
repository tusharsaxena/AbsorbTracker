# Absorb Tracker: debug coverage, inventory (2026-12-31)

- **Standard:** v2.153.1
- **Evaluated:** 422d75b33ea28c9f7cd009314a234bd1a3f9d5d9
- **Clients:** Retail and WoW Forever (roster). One codebase; every row below is for both.
- **LibKa0s:** v1.151.1, read from the vendored files.
- **Earlier bundle:** `docs/debug-coverage/2026-12-30/`, whose ten rows this commit builds. The newest audit
  (`docs/audits/2026-12-30/`) files no debug-logging deviation.
- **Changed since that bundle:** its ten rows, the audit fixes AT-100 to AT-104, the simulator's re-look, the settings
  review and the save box of LibKa0s v1.151.1. Their files were read again, and every debug call in the addon with them.
- **Commit gate:** 1335 passed, 0 failed, 1 skipped, for Retail and for WoW Forever, in order and with four jobs;
  luacheck 0 warnings, 0 errors in 106 files; 45 frame budgets, 0 over; no function above CCN 14.

Debug logging is off at every login and lasts one session (`NS.State.debug`).

## Flows and decision points

| Flow | Class | Where | Trace today |
|---|---|---|---|
| F1 login, saved settings upgraded | main | `core/Database.lua:506` | `[Migrate]`, held until logging is on |
| F2 login, bars built, launcher | main | `core/AbsorbTracker.lua:70`, `core/LauncherSetup.lua:178` | `[Init]`, `[Launcher]`, held until logging is on |
| F3 absorb event to repaint | main | `core/AbsorbTracker.lua:297` | `[Absorb]` for the player's shield; `[Combat] left` counts events and repaints |
| F4 heal absorb event to repaint | minor | `core/AbsorbTracker.lua:335` | `[Absorb]` for the player's; counted in `[Combat] left` |
| F5 a bar is shown or hidden, and why | main | `modules/Display.lua:489` | `[Bar]`, on change, with the reason |
| F6 unit swap (target, focus) | minor | `core/AbsorbTracker.lua:372` | `[Bar]` when it changes what shows |
| F7 bar placed, attached, target missing or refused | main | `modules/Display.lua:221`, `modules/Attach.lua:122` | `[Bar]`, on change |
| F8 attached bar re-placed after combat | minor | `modules/Attach.lua:319`, `modules/Attach.lua:342` | `[Bar] re-attach`, held and let go |
| F9 bar dragged | minor | `modules/Bar.lua:36`, `modules/Attach.lua:223` | `[Set] drag`, or `[Bar]` when it cannot be measured |
| F10 frame picked to attach to | minor | `modules/Attach.lua:262` | `[Set]` when it lands; `[Bar]` when canceled or refused |
| F11 combat entered and left | main | `core/AbsorbTracker.lua:411`, `core/AbsorbTracker.lua:444` | `[Combat]` |
| F12 setting written, refused, reset | main | `settings/Slash.lua:837`, `settings/OptionsSetup.lua:101`, `settings/Schema.lua:392` | `[Set]`; a value the setting refuses is silent (DC-1) |
| F13 profile switched, copied, reset | main | `core/AbsorbTracker.lua:545`, `core/AbsorbTracker.lua:557`, `core/AbsorbTracker.lua:567` | `[Profile]`, `[Set]` |
| F14 profile deleted | main | `core/AbsorbTracker.lua:574` | `[Set]`, from the verb and the page |
| F15 profile verb refused | minor | `settings/Slash.lua:537` | `[Cmd]`, with the guard |
| F16 stand-down and stand-up | main | `core/Lifecycle.lua:110`, `core/Lifecycle.lua:143` | `[Lifecycle]`, `[Life]`, `[Bar]` |
| F17 verb unknown or refused | minor | `settings/Slash.lua:767` | `[Cmd]` |
| F18 settings opened, refused in combat | main | `settings/OptionsSetup.lua:92` | `[Cfg]`, `[TIMING]` |
| F19 first-run skin picker and notice | minor | `core/SkinSetup.lua:334`, `core/SkinSetup.lua:375` | `[TIMING]` when it shows, `[Skin]` when held |
| F20 event refused by the client | minor | `core/AbsorbTracker.lua:156` | `[Events]`, once; and the report |
| F21 sim, and debug hold | minor | `modules/Sim.lua:308`, `modules/Display.lua:169` | `[Sim]`, `[Bar] hold` |
| F22 long frames | minor | `core/DebugLogSetup.lua` | `[TIMING]`, while logging is on |

A stand-down also closes the sim's window, a frame pick and the skin picker (AT-100, AT-101). The `[Lifecycle]` line is
their trace; none needs its own.

## The addon's own lines

| Tag | Where | Fires |
|---|---|---|
| `[Migrate]` | `core/Database.lua:269`, one seam for every line | once per login that upgrades, when logging is turned on |
| `[Events]` | `core/AbsorbTracker.lua:156` | once per refused event |
| `[Absorb]` | `core/AbsorbTracker.lua:285`, `:290`, `:292`, `:318`, `:325`, `:327` | on change |
| `[World]` | `core/AbsorbTracker.lua:360` | per loading screen |
| `[Combat]` | `core/AbsorbTracker.lua:434`, `:453`, `:456` | per edge |
| `[Profile]`, `[Set]` for profiles | `core/AbsorbTracker.lua:484`, `:547`, `:575` | per event |
| `[Bus]` | `core/Bus.lua:105` | per caught error |
| `[Life]` | `core/Lifecycle.lua:110`, `:143` | per edge |
| `[Launcher]` | `core/LauncherSetup.lua:67` | per event |
| `[Skin]` | `core/SkinSetup.lua:349`, `:395` | once per hold |
| `[Bar]` attached | `modules/Attach.lua:122` | on change |
| `[Bar]` drop, pick, re-attach | `modules/Attach.lua:236`, `:277`, `:283`, `:292`, `:329`, `:346` | per event, once per hold |
| `[Bar]` hold | `modules/Display.lua:159`, `:169`, `:176` | per event |
| `[Bar]` shown or hidden | `modules/Display.lua:498` | on change |
| `[Set]`, `[Cmd]` refusals | `settings/General.lua:246`, `settings/Slash.lua:354`, `:360`, `:371`, `:449`, `:538`, `:652` | per event |
| `[Cfg]` render error | `settings/UnitPanel.lua:462` | per distinct error |

The library writes `[Debug]`, `[Init]`, `[Set]`, `[Cmd]`, `[Cfg]`, `[Launcher]`, `[Lifecycle]`, `[Sim]`, `[TIMING]`, `[Perf]`
and `[Diag]` through the sinks the addon passes it.

## The report's sections (`modules/Diagnostics.lua`)

As on 2026-12-30: state, lifecycle, settings, units, frames, media, colors, absorb, events, rejected, repaint, counters,
sim, ui and timing. The counters line now counts the player's heal absorb events too.
