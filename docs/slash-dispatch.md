# Slash dispatch

`/at` and `/absorbtracker` are two names for one command set. The dispatcher, the help renderer, the
row and key/value formatters, the `/at list` builder and the type-aware value parser are all
**LibKa0s-Slash-1.0**'s (`libs/LibKa0s/Slash.lua`). `settings/Slash.lua` — last in the TOC, because
the table it builds has to see every page's handlers — supplies the descriptor, owns the
`NS.COMMANDS` table, and implements the verbs that are genuinely this addon's.

This page exists because the verb set is no longer flat. Twenty-one verbs (as of 2026-12-08) is over
`documentation-§3`'s eight, and five of them take a sub-verb or a token: `profile` dispatches through
a table of its own, `perf` hands its remainder to the perf library, `sim` hands its remainder to the
sim library, `toggle` parses one word, and `debug` parses one word and, under `hold`, a value and a
duration. The trigger fires on either half.

## Registration

`Sl:Register` (`settings/Slash.lua`) registers both names through AceConsole-3.0, called once
from the AceAddon `OnInitialize` (`core/AbsorbTracker.lua`, `addon:OnInitialize`, guarded so a load where
`settings/Slash.lua` never ran degrades rather than errors):

```lua
NS.addon:RegisterChatCommand("at",            function(msg) Sl:OnSlash(msg) end)
NS.addon:RegisterChatCommand("absorbtracker", function(msg) Sl:OnSlash(msg) end)
```

AceConsole is the single registrar — no `SLASH_*` globals, no `SlashCmdList` entry
(slash-commands-§1). The library registers no chat command of its own, so every line the perf verb
produces comes back as text and is printed through this addon's tagged printer rather than escaping
to `DEFAULT_CHAT_FRAME`.

## The `COMMANDS` table

`NS.COMMANDS` (`settings/Slash.lua`) is an ordered list of positional triples
`{name, description, fn(rest)}` — the shape the library reads as `entry[1]` / `[2]` / `[3]`. A table
of named fields is silently invisible to it. The handler takes `rest` **alone**, never `self` plus
`rest`.

The table is passed **into** the library on the descriptor's `commands` field rather than owned by
it, and that is deliberate: `settings/About.lua` renders the same rows through
`NS.Slash:LandingRows()`, so a slash library that owned the verbs would force the options library to
consume this one, and two libraries reaching for each other is a real dependency cycle. Crossing as
plain data is what keeps them independent.

Order in the table is the order of both `/at help` and the About page's command list. Adding a verb
is one row, wherever it reads sensibly.

### The disabled gate is the LIBRARY's, and this file declares the live set

`slash-commands-§2` says a **disabled** addon SHOULD answer a feature verb rather than act on it:
one tagged line naming `/at enable`, and nothing else. This addon takes it.

**It is no longer implemented here.** `LibKa0s-Slash-1.0` grew the gate at minor 12, restored the
v2.57.0 surface at minor 13 and answers every reserved verb exactly at minor 14 (LibKa0s v1.42.0), and grew the perf-hold refusal at minor 24 (LibKa0s v1.129.0), so `settings/Slash.lua` passes four descriptor fields and the dispatcher
does the rest:

| Field | What it is |
|---|---|
| `isEnabled` | `NS.GetSetting("enabled") ~= false`, asked at **dispatch** time and never cached, so the command straight after an `/at enable` works. It reads the STORE, not the stand-down latch — a read of the perf hold would refuse a player's feature verb mid-capture over an addon they never disabled. |
| `isPerfHeld` | `NS.lifecycle:IsHeld(NS.HOLD_PERF)`, asked per dispatch (ABT-6). While the perf hold alone is taken, a verb outside `liveVerbs` prints the library's `PERF_HELD_LINE`, `Not available during a performance capture.`, and reaches no handler; with both holds taken the disabled line wins (slash-commands-§7, *Which refusal, by hold*). This is the perf half `isEnabled` deliberately does not read. |
| `brandName` | `NS.Constants.BRAND`, the plain-text `Ka0s Absorb Tracker`, and the **same string** the LDB object carries as `label`. |
| `liveVerbs` | Built **from** `SlashLib.LIVE_VERBS` plus this addon's own two, rather than re-typed. |

What went with it was a loop that wrapped `entry[3]` for every verb not on a local `ALWAYS_LIVE`
table, and a refusal line of this addon's own routed through `NS.L`. Both were a second
implementation of a rule the dispatcher now applies, and the second one is the one that drifts.

**The refusal line is the collection's, not this addon's.** `lib.DISABLED_LINE_FORMAT` is one
spelling for the whole collection — plain-text brand, an em dash with a single space either side,
`enable it with` and the command in gold with its leading slash, no trailing period and no second
line. It is **not** routed through `NS.L`: a translated override here would give a player running
four Ka0s addons four different answers to the same question. `NS.Slash:DisabledLine()` publishes
it. The launcher no longer prints it: since `LibKa0s-Launcher-1.0` minor 4 the left click opens
the settings panel in either state and the options menu grays its feature entries while disabled,
so there is no launcher refusal line (launcher-§2).

**The refusal reaches the log as well, and it is the library's line.** The descriptor passes the
gated sink as `debug` (`LibKa0s-Slash-1.0` minor 18), so every refusal the dispatcher decides writes
one `[Cmd] refused <verb>: <guard>` line after its chat line: the disabled gate (`refused toggle:
disabled`), an unknown verb, `get` / `set` / `reset` usage and not-found, a parse or write refusal,
a reset with no default, and the profile switch's unavailable, already-current, in-combat and
unknown-profile refusals. This file used to find the gate's refusal by matching the dispatcher's
printed line against `DisabledLine()`; that match is gone, so each refusal is one line. The
refusals of this addon's own verbs, which the dispatcher never sees (`/at debug hold`, `/at toggle
<unknown unit>`, `/at profile`'s `new`, `copy` and `delete`), and a setting that refuses its own
default on `/at reset <path>`, stay this file's `[Cmd]` lines ([debug.md](./debug.md#coverage)).

The polarity is still deliberate. `liveVerbs` names what keeps answering, so **a verb added tomorrow
is gated by default** and has to argue its way onto the list:

| Verb | Why it stays live |
|---|---|
| `help`, `config`, `version` | A player must be able to reach the panel and see what they are running while the addon is off. |
| `enable`, `disable` | `enable` above all, or the pair is one-way — the standard MUSTs this one. |
| `debug`, `diagnostics`, `perf` | Diagnostics, not features. The usual reason to reach for any of them is that the addon is misbehaving. `diagnostics` is the standard's thirteenth reserved verb (debug-logging-§14) and arrived on `SlashLib.LIVE_VERBS` with Slash minor 16, so the builder picked it up with no edit here. |
| `get`, `set`, `list`, `reset`, `resetall` | The schema CLI. Reading and repairing settings is exactly what a player does while the addon is off. |
| `resetposition` | **This addon's own reading, not the standard's list.** It is `reset` for the one piece of stored state no schema row addresses (`units.<unit>.position`); refusing it would withhold from a bar's anchor the repair the CLI guarantees for every value beside it, purely because of where that anchor is stored. |
| `profile` | **Also ours.** Settings management — list, switch, copy, create, delete, reset. A player who turned the addon off to get out from under a broken profile is the one who needs to switch away from it, and `/at profile <name>` does that while disabled. Slash minor 17 ships the verb's behavior but leaves `profile` off `SlashLib.LIVE_VERBS`, a host verb each addon argues onto its own `liveVerbs`, which is why it is appended here. |

Everything else refuses: `skin`, `lock`, `unlock`, `toggle`, `sim`, `update`. Each draws, shows or
hides the thing the addon exists to do, which is `§2`'s own definition of a feature verb.

One sub-verb carries a gate of its own. `debug` is live, so the library never refuses
`/at debug hold`, but the hold paints fake values on the bars, and that is a feature. `runHold`
asks `NS.RefusalLine()` (`core/Lifecycle.lua`), which picks the line by which hold is taken
(slash-commands-§7, "Which refusal, by hold"): the same line as the gate (`Sl:DisabledLine()`) while
the `disabled` hold is taken, and the collection's `Not available during a performance capture.`
while only the `perf` hold is, which a perf capture's suspend (`/at perf measure b`) takes without
touching `enabled`. Either way it returns before parsing, painting or arming the expiry timer. The
sim's start refusal (`modules/Sim.lua`) routes a hold or a running capture through the same helper.
`on`, `off`, `diagnostics`, `events` and a bare `/at debug` still answer with the addon off.

Three inputs are worth their own sentence, because they are where minor 12 and minors 13–14 differ and
where a reader's instinct is usually wrong:

- **A bare `/at` opens the settings panel**, exactly as it does when the addon is running. This is
  the case that reversed the standard's v2.56.0 narrowing: the panel is the one surface a player
  uses to switch the addon back on by hand, and a rule that hides the off switch has mistaken which
  half of the pair it protects.
- **`/at help` prints the whole index**, with the refusal line immediately under the header and
  unindented. It is not a refusal *of* `help` — the player has to be able to SEE `enable` in the
  list — it is a statement about the rows below it, some of which are the feature verbs that ARE
  refused.
- **A typo still gets `unknown command '<verb>'` and the index.** The gate sits AFTER the `COMMANDS`
  lookup: a verb the addon ships and is standing down from is refused, and a word it does not ship
  is a case where nothing was refused and the addon genuinely did not understand.

`tests/test_slashcmds.lua` and `tests/test_disabled.lua` both walk the whole `COMMANDS` table rather
than a remembered list, so an unclassified verb goes red; and for each refusing verb they assert
**both** that the line was printed **and** that the state did not move — a case that only checks the
message passes over a gate that prints and then acts anyway. What `test_disabled.lua` adds is that
this section is only half the rule: its steps 1-6 assert the **stand-down** itself, on the
registration set, and a green slash surface says nothing about whether the addon is inert.

Forward declarations above the table let it name handlers defined below it:

```lua
local printHelp, listSettings, getSetting, setSetting
local runReset, runResetAll, runResetPosition
local runDebug, runUpdate, runProfile, runToggle, runPerf
```

## Case-preserving parse

The library lowercases only the verb; the remainder is passed through untouched. That is load-bearing
here, because every schema path in this addon is camelCase and per-unit —
`/at set units.target.barWidth 250` is the shipped form, and folding the whole line would address a
row that does not exist. `/at profile` repeats the rule one level down: `runProfile`
(`settings/Slash.lua`, `runProfile`) splits through the library's `SlashLib.SplitVerb` (Slash minor 19), which
lowercases the sub-verb and leaves its argument alone, because AceDB profile names are
case-sensitive and a folded name deletes or switches to the wrong profile. `/at debug` and
`/at toggle` split through the same function. With the library absent the stub carries the file's
one `SplitVerb`, with the same contract, pinned against the library's by `tests/test_slash.lua`. A first
word that is not a sub-verb is not lowercased at all: the whole remainder goes to the library's
`CliProfile` as a profile name.

**Schema paths are fully qualified.** The pre-1.9 unqualified `/at set barWidth 250` is rejected:
`FindSchemaRow` has no bare-key row for a per-unit setting. Only the twenty-three unit-agnostic rows —
`enabled`, `visibility`, `scale`, `alpha`, `locked`, `throttleWindow`, the simulator's
`sim.stepDelay`, the Window tab's `general.fade`, `general.fadeIn`, `general.fadeOut` and `general.toolScale`, the
session-only `state.debugConsole` and `state.sim`, the global-store
`global.minimap.shown` and the nine `skin.*` rows — take a bare path.

## The verbs

| Command | Handler | Behavior |
|---|---|---|
| `/at` (no args) | the `config` handler (library) | Runs `config` with an empty rest, so a bare `/at` opens the settings panel on its landing page (slash-commands-§4). Whitespace-only input counts as bare. The library prints help instead only for a host with no `config` verb, which is not this one. |
| `/at help` | `cli:PrintHelp` (library) | Version header, then one row per `NS.COMMANDS` entry. |
| `/at config` (alias `/at options`) | `NS.OpenOptionsPanel` (library) | Open the settings category. Combat-gated inside `OpenOptionsPanel`, so every caller is refused, not just this verb. The alias is declared on the descriptor's `aliases` map, not as a second row. |
| `/at skin` | `NS.RunSkinVerb` → `O.SkinVerb` (library) | The reserved `skin` verb (LibKa0s v1.82.0, OptionsSkinPicker minor 3, ruling D-16), right after `config`: the skin picker a new profile shows, on demand, whatever `skin.pickerSeen` says, with the same spec the first-run start hands the library (`NS.SkinPickerSpec`, core/SkinSetup.lua). Not a live verb, so the dispatcher refuses it while the addon is disabled. In combat the library prints its gray line on every call and shows nothing; behind another Ka0s addon's picker it queues. With LibKa0s absent the Options stub answers nil, `"absent"` and the verb prints the library-absent line. Its help is the library's `VERB_HELP`. |
| `/at enable` / `/at disable` | `setEnabled` | The reserved pair (slash-commands-§2), and **aliases rather than a second switch**: each writes the `enabled` path the Master controls tab's Enable checkbox writes, through the same `NS.SetByPath` seam, so the row's `onChange` runs whichever surface was used and neither surface can hold a different answer. No second key, no session flag. The echo is slash-commands-§5's single-line `path = value` form, read back from the store. **The pair is not one-way:** the write moves the `disabled` hold on the stand-down latch (`core/Lifecycle.lua`) so the addon goes genuinely inert, but the dispatcher, the `COMMANDS` table, the settings registration, the AceDB handle and the launcher registration are **setup, not features** and stay up — so a bare `/at`, `/at help`, `/at version`, the whole schema CLI and `/at enable` itself all still answer with the addon off. The launcher menu's **Enabled** entry runs these same two handlers, out of `NS.COMMANDS` (`core/LauncherSetup.lua`). |
| `/at list` | `cli:CliList` | Every schema row and its current value, grouped by `groupKey` — `[appearance / player]` for a per-unit page, a bare `[general]` otherwise. |
| `/at get <path>` | `cli:CliGet` | One row's stored value, in the same `key = value` shape `/at list` prints. |
| `/at set <path> <value>` | `cli:CliSet` | Type-aware parse, then `NS.SetByPath` plus `NS.RefreshOptionsPanel` — the same seam the panel widget writes through. The echo **re-reads** what was stored, so a clamp is visible. A value the row refuses stores nothing: chat gives the reason in place of the echo, and the log gets one `[Cmd] refused set <path>` line. |
| `/at reset <path>` | `cli:CliReset` | Reset one row to its default via `NS.ApplyDefault`. A row that refuses its default (**Attach to frame**, in combat) keeps its value: chat gives the reason and then echoes the value that stayed, and the log gets one `[Cmd] refused reset <path>: <reason>` line, written by this file's `applyDefault` closure. A whole page is the panel's Defaults button, not a verb. |
| `/at resetall` | `runResetAll` → `NS.Helpers.RestoreAllDefaults` | Reset the active profile to the shipped defaults. Shared with the panel's Reset All button and the popup; the acknowledgment sits **inside** the guard, so a load without `settings/OptionsSetup.lua` says it cannot rather than claiming success. |
| `/at resetposition` | `runResetPosition` → `NS.Helpers.ResetAllPositions` | Clear every unit's saved position and re-anchor. Same guard, same reason. |
| `/at lock` / `/at unlock` | inline | `NS.SetByPath("locked", …)`, then `echoStored("locked")` — the same helper `setEnabled` uses: it refreshes an open options panel so **Lock frame** moves with the verb, and prints slash-commands-§5's `locked = true` shape read back from the store, so an unlock the row's `onChange` refuses in combat is echoed as the `locked = true` it left behind rather than as a success line. The launcher menu's **Locked** entry runs these same two handlers, out of `NS.COMMANDS` (`core/LauncherSetup.lua`), so it writes the path through the same seam; the launcher's left click opens the settings panel and writes nothing (launcher-§2, LibKa0s-Launcher minor 4). |
| `/at toggle [player\|target\|focus\|playerheal\|targetheal\|focusheal]` | `runToggle` | Bare: flip **every** bar — all off if any is on, otherwise all on. With a unit token (one of the three absorb bars or the three heal-absorb bars): that one bar. See the note below. |
| `/at debug [on\|off]` | `runDebug` | Bare toggles the console **window**; `on`/`off` set session logging through `NS.DebugLog:SetEnabled`. |
| `/at diagnostics`, `/at debug diagnostics` | `runDiagnostics` | The diagnostics report (debug-logging-§14): `NS.DebugLog:RunDiagnostics()` turns session logging on first when it is off (`NS.DebugLog:SetEnabled(true)`, as `/at debug on` would; a `/reload` turns it off again), appends the report to the console after whatever trace is there, and shows the console. The console's orange **Diagnostics** title-bar link is a third way to run the same call. The sections are `modules/Diagnostics.lua`'s; the markers, header, cap and chat line are the library's. The only two slash forms: `/at debug diag`, `/at diag` and any other short name are not aliases (`debug diag` toggles the window like any unknown word; `diag` is an unknown command). |
| `/at debug events` | `runDebug` → `printRejectedEvents` | Every event name the client refused this session (`NS.State.rejectedEvents`, events-frames-taint-§1), comma-joined, or `Rejected events: none`. |
| `/at debug hold <value> [secs]` | `runDebug` → `runHold` | The one-shot value hold: `<value>` painted on every visible bar and held by `NS.HoldPreview` for the seconds given, 0.5 to 60 with a default of 5. It announces `Holding <value> on the bars for <secs> s`, with the seconds as typed (`2.5`, not `2`). A missing or non-numeric value, or seconds outside the range, prints `Usage: /at debug hold <value> [secs] — secs from 0.5 to 60, default 5` and holds nothing. It refuses while every bar is disabled, and while the addon is disabled (the gate note above). It used to be the top-level `test` verb. This addon's unlocked view is its preview, and options-ui-§15 and preview-mode say an addon in that shape ships no `test` verb, so `/at unlock` and `/at lock` are the switch and the hold moved under `debug`. |
| `/at sim [sub]` | `runSim` → `NS.Sim:RunVerb` (library) | The made-up absorb fight (SG-AT-1), hosted by `modules/Sim.lua` on `LibKa0s-Sim-1.0`. The grammar is the library's: bare prints the status and usage and opens the *Absorb Tracker - SIM* step window, `start [fight\|drain\|refresh\|healabsorb]` starts a scenario (`healabsorb` plays a heal absorb on the heal-absorb bars, TS-2 of `docs/test-sim/2026-12-14/`), `run` / `step` / `pause` / `resume` / `restart` / `stop` drive a running one, and `status` and `panel` answer while idle. Each step paints its shield through `NS.PaintHold` under a session-long `NS.HoldPreview`, and nothing is stored. Not a live verb, so it is refused while the addon is disabled; `modules/Sim.lua`'s refusal carries every start rule, since the library adds no world rule: a hold or a running perf capture (through `NS.RefusalLine`), then combat, an instance and a group (preview-mode, ABT-2), then, for `healabsorb`, every heal-absorb bar being off (TS-3), then every bar being off. The Master controls **Sim mode** box and the launcher's **Sim mode** entry run the same act (`NS.ToggleSimMode`, `core/LauncherSetup.lua`). |
| `/at perf [sub]` | `runPerf` → `NS.Perf.OnCommand` | The guided perf run. Sub-verbs are the library's; see [performance.md](./performance.md). |
| `/at update` | `runUpdate` | Publish `MSG.REPAINT`. |
| `/at version` | inline | `v<version>` from `NS.Version()`. |
| `/at profile [name]`, `/at profile <sub> [name]` | `runProfile` → `cli:CliProfile` or the sub-verb tree | Bare lists the profiles (the library's list, the current one marked) and then prints the sub-help. A name switches to that **existing** profile through `LibKa0s-Slash-1.0`'s `CliProfile` (minor 17); a name that is not stored is refused with the list and never created. A sub-verb runs the tree below. |

## The sub-verb trees

Five verbs parse a remainder of their own. `profile` and `debug` dispatch through a table of their
own (`PROFILE_VERBS`, `DEBUG_VERBS`), `perf` and `sim` hand their remainder on, and `toggle` parses one word;
`profile` is the one this page is really about.

**`profile`** — `runProfile` (`settings/Slash.lua`) reads the first word of the remainder,
lowercased, and picks one of three routes (spec S3 of the 2026-09-29 profile-verb run):

1. **Nothing**: `cli:CliProfile("")` prints the library's list (header `Profiles`, one row per
   profile sorted case-insensitively, the current one marked `(current)`, then the hint row
   `/at profile <name> switches profile`), and then this tree's own sub-help.
2. **A sub-verb**, matched case-insensitively: `PROFILE_VERBS`, a table keyed by the
   lowercased sub-verb, built once at load and dispatched in `runProfile`.
3. **Anything else**: `cli:CliProfile(rest)` with the whole remainder, case, inner spaces and one
   pair of surrounding quotes as the library parses them. An existing profile is switched to, the
   current one answers `Already on profile '<name>'.`, a switch in combat is refused, and a name
   that is not stored answers `No profile named '<name>'.`, a did-you-mean when exactly one stored
   name matches in another case, and the list. The verb never creates a profile.

| Sub-verb | Takes a name | What it does |
|---|---|---|
| `list` | no | A **report** (debug-logging-§15, LibKa0s#79, AD-79-AT): written to the debug console through `NS.DebugLog:Report("Profile", "profile list", ...)`, ungated, under a `[Profile] /at profile list` header, one `[Profile]` row per profile, the current one marked ` (current)`; the console is shown if hidden and chat gets one pointer, `profile list: N lines written to the debug console. Use Copy to share it.` The names are `SlashLib.ProfileNames(db)` (Slash minor 17), so `list` and the bare form print the same names in the same order; with the library absent, the store's own `GetProfiles()` list, which the DebugLog stub's `Report` prints in chat with no pointer. Bare `/at profile` stays in chat. |
| `current` | no | The current profile's name. |
| `use <name>` | yes | `cli:ProfileSwitch(name)`, the library's switch with the same refusals as route 3. It is how a profile named like a sub-verb (`list`) is reached. It used to hand any name to `db:SetProfile`, which creates a missing profile, so a typo became one. |
| `new <name>` | yes | `SetProfile` **then** `ResetProfile` — the reset has to land on the new profile, not the one being left behind. |
| `copy <name>` | yes | `db:CopyProfile(name)`. |
| `delete <name>` | yes | Refuses the current profile; otherwise `db:DeleteProfile(name, true)` and prints its own line. |
| `reset` | no | `db:ResetProfile()`. |

The sub-help is built from `PROFILE_HELP`, whose row order is the contract — the table is
what the help iterates, so the two cannot drift. Its first row is the bare-name form. The four
name-taking verbs share one guard, `needsName(verb, fn)`, which wraps at file load rather
than at dispatch: a missing name prints `Usage: /at profile <verb> <name>` and the handler never
runs, and a dispatch allocates nothing. Adding a sub-verb is one `PROFILE_VERBS` entry plus one
`PROFILE_HELP` row. The descriptor's `profiles` field hands the library `NS.db`, asked at call time.
The library logs nothing: the switch's one debug line is `[Profile] changed → <name>`, from the
addon's `OnProfileChanged` handler, which also repaints the bars and refreshes an open panel.

The whole tree is gated on AceDB: with no `db.SetProfile` the verb prints
`Profile system requires AceDB-3.0` and stops, rather than indexing a shim that has no profiles.
`profile` stays live while the addon is disabled (`liveVerbs`, above).
Detail in [profiles.md](./profiles.md).

**`perf`** — `runPerf` strips nothing and hands the remainder straight to `NS.Perf.OnCommand`, which
returns lines for this addon to print. The sub-verbs, and the panel that shares them, belong to
`LibKa0s-Perf-1.0` and are documented once in [performance.md](./performance.md) rather than copied
here.

**`debug`** — `diagnostics` is tested first and runs the report; then `DEBUG_VERBS`, a table keyed by the lowercased token: `on` or `off` sets session
logging, `events` prints the session's rejected event names, and `hold` passes the rest of the line
to `runHold`; anything else (including nothing) toggles the console window. The window and the flag are two different things, which is why the
Master controls checkbox is not a second switch for the same state. The report's sections, its
caps and the trace tags are documented in [debug.md](./debug.md).

**`toggle`** — one optional unit token, validated against `NS.Units.LABEL`; an unknown token prints
the expected list rather than silently doing nothing. Both arms write through `NS.SetByPath`, so the
enable row's `onChange` fires exactly as it does from the panel checkbox and the two affordances
cannot reach different code.

The bare form's asymmetry is deliberate. Flipping each unit independently would invert a mixed set —
player on, target off becomes player off, target on — which is not what "toggle the bars" means to
anybody. So bare `toggle` turns everything off if anything is on, and everything on otherwise.

## The mirror note

`MirrorNote` (`settings/Slash.lua`) is handed to the library through `cli:SetRowAnnotator`
(`cli:SetRowAnnotator(MirrorNote)`, at file scope). It appends `(mirrored — the bar shows Player's appearance)` in gray to a row whose unit is
currently mirroring, and it exists because `/at get` and `/at set` resolve through `NS.GetSetting`,
which walks the raw profile path and never consults `NS.Units.Get`. They therefore read and write the
unit's **stored** value, not the mirror-resolved one. That is deliberate and self-consistent — it is
exactly what `/at set` would write, and resolving on read would make get and set asymmetric — but it
is silent, and the note is what stops `/at set units.focus.barWidth 400` echoing a confident
confirmation while the focus bar does not move.

Only appearance rows are annotated. `enabled` and `mirror` carry `alwaysPerUnit` and are honored
per-unit even while mirrored, so a note on them would be a lie. The library decides only **where** an
annotation may appear — after the colored pair, on `list`/`get`/`set` and never on a reset; what it
says is this addon's, because `NS.Units.IsMirrored` and the row's `alwaysPerUnit` flag are things a
generic dispatcher knows nothing about.

## Help output convention

```
[AT] v2.2.0 — slash commands (/absorbtracker is an alias for /at)
  /at help — List available commands
  /at config — Open the settings panel
```

- Cyan `[AT]` prefix on every line, from the shared printer. The header is the library's
  `HELP_HEADER` plus `HELP_ALIAS`, which names `/absorbtracker` from the descriptor's
  `slashAliases` list.
- One row per command from the library's single formatter: gold command, an em dash with one space
  either side, white description. `PrintCmd` adds the two-space chat indent; the About page renders
  the same rows un-indented, because a panel label sitting under its own header does not want one.
- The version comes from `NS.Version()` — TOC metadata through `LibKa0s-Env-1.0` — so it cannot drift
  from the packaged manifest.
- No trailing colon on any printed line (slash-commands-§4).

## When the library is absent

`/at` is registered unconditionally, so something has to answer it. With `LibKa0s-Slash-1.0` missing,
`settings/Slash.lua`'s `if not SlashLib then` block installs a stand-in in the shape slash-commands-§1 prescribes: dispatch and
a plain help index still render, a bare `/at` still runs the `config` verb exactly as the library
does, the host verbs — which never went to the library — keep working untouched, and each schema verb
(`list`, `get`, `set`, `reset`, `resetall`) prints the collection's library-absent line through the
locale, keyed by its English text (localization-§2). So do the stub's `CliProfile` and
`ProfileSwitch` (Slash minor 17), for `/at profile`: with the library absent there is no store
adapter to trust, so they switch nothing:

```
[AT] /at list is unavailable: the LibKa0s library did not load.
```

What the degraded arm deliberately does **not** contain is a second copy of the row formatter, the
`key = value` shape or the value parser. Hand-copying the strings whose drift the extraction exists to
end is precisely the duplicate testing-§8 forbids, so a degraded help row renders plainly —
`/at list  List every setting and its current value`, command and description separated by two
spaces, no color escapes — and `PrintCmd` falls back to the same plain shape for `/at profile`'s rows.

The one library string the stub **does** carry is the disabled line's format. `STUB_DISABLED_LINE_FORMAT`
is `LibKa0s-Slash-1.0`'s `DISABLED_LINE_FORMAT`, byte for byte (em dash as the library spells it), so
the degraded `DisabledLine()` says exactly what the
live one says, gold command included. slash-commands-§1 sanctions exactly this copy and requires a pin
beside it: the value is published as `Sl.__STUB_DISABLED_LINE_FORMAT` and `tests/test_slashcmds.lua`
compares it with the live library's constant through `Kit.assertLibraryConstant`, so a re-worded
library line turns the suite red rather than leaving a stale sentence in the stub.

The stub and the real instance are both file-scope locals, which is why `Sl.__cli` is
published under the same `__` convention the options helpers use —
`tests/test_surface_parity.lua` is its only reader, and a stub surface that cannot be reached cannot
be compared against the one it stands in for.

## See also

- [module-map.md](./module-map.md) — where `settings/Slash.lua` sits in the load order.
- [schema.md](./schema.md) — the registry `/at list`, `/at get` and `/at set` walk.
- [profiles.md](./profiles.md) — what `/at profile` is driving.
- [performance.md](./performance.md) — the `perf` sub-verbs and the step panel.
- [settings-panel.md](./settings-panel.md) — the panel affordances these verbs share a body with.
