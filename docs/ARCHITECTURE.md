# Architecture

Orient-yourself map for **Ka0s Absorb Tracker** (modular layout). User-facing behavior is in
[../README.md](../README.md); how to verify is in [testing.md](./testing.md); topic detail lives
alongside this file in `docs/`.

## Overview

Three movable absorb status bars — player, target, and focus — each displaying the total of all
active absorb shields on that unit as one combined value. A new profile shows all three, unlinked
and stacked at the screen's center (a profile from before ATF-02 keeps target and focus off and
linked, ladder step v11); either can "mirror" the player's appearance live, or take a one-shot "copy from player"
snapshot and then diverge. Every bar reads `UnitGetTotalAbsorbs(unit)` against `UnitHealthMax(unit)`
on every event-driven, throttled repaint, paints a `BackdropTemplate` + `StatusBar` + `FontString`
stack (`AbsorbTrackerFrame` / `AbsorbTrackerTargetFrame` / `AbsorbTrackerFocusFrame`), and exposes
every visual knob through both a three-page Blizzard Settings panel — each page a tab strip
(options-ui-§13), with a chrome block carrying the Unit picker and the mirror controls (options-ui-§14)
above the Appearance page's — and the `/at`
slash CLI via fully-qualified `units.<unit>.<key>` paths. Bar fill, background, border and the
absorb-amount text each support an opt-in class-color override, resolved from the class of
the bar's **own** unit (options-ui-§17); position and the per-unit `enabled` flag are per-unit and are **never**
mirrored, whatever the mirror flag says. The two ways of bringing a unit in line with the player are
distinct: **mirror** is a live link (`units.<unit>.mirror = true` — the unit re-reads the player's
settings on every paint), **copy** is a one-shot snapshot (`NS.Units.CopyFromPlayer(unit)` —
deep-copies once, then the unit diverges). Position is saved per-profile via AceDB. Retail Midnight and
WoW Forever from one codebase (Interface 120105, 16001), English only.

The addon is an **AceAddon** (`core/AbsorbTracker.lua`) mixing in AceEvent / AceTimer / AceConsole.
`NS`, the second of the two varargs the client hands every TOC-loaded file, is the shared private
namespace bus in every file; there is no `_G[addonName]` table. The files that hand the folder
name (the first vararg) to a vendored library bind it as `addonName`; every other file opens
`local _, NS = ...` so luacheck can report a bound name nothing reads. Which files, and why:
[module-map.md → The `NS` bus](./module-map.md#the-ns-bus).

## Module Map

Load order is dependency order (see `AbsorbTracker.toc`): Libraries → Locales → Core → Defaults →
Modules → Settings.

Six of the rows below are *setup* files rather than implementation: `core/CoreSetup.lua`,
`core/DebugLogSetup.lua`, `core/Lifecycle.lua`, `core/PerfSetup.lua`, `core/LauncherSetup.lua` and
`settings/OptionsSetup.lua` each hand a **descriptor** to one of the seven descriptor-taking LibKa0s
majors — `LibKa0s-Core-1.0`, `-DebugLog-1.0`, `-Lifecycle-1.0`, `-Perf-1.0`, `-Launcher-1.0`,
`-Options-1.0`, `-Slash-1.0` — and publish what comes back under the `NS.*` name the addon already
used, plus a degradation stub for when the library is absent. `settings/Slash.lua` does the same thing
for `-Slash-1.0` without a separate setup file. `core/MediaSetup.lua` and `core/EnvSetup.lua` are the
eighth and ninth seams, and the two odd ones: `LibKa0s-Media-1.0` and `LibKa0s-Env-1.0` take no
descriptor, only this addon's FOLDER name — a texture path is absolute from `Interface\AddOns\` and a
TOC manifest is keyed by folder, and a vendored copy cannot know which folder it was copied into.
`core/SkinSetup.lua` is the tenth: `LibKa0s-Skin-1.0` takes an **owner** registration (the folder
name, a label and this addon's read and write seams) rather than a descriptor, and hands back the
owner's facade, `NS.Skin` (see [Skins](#skins)).
**Fourteen majors bound by name** of the twenty-nine `libs/LibKa0s/` vendors (the files `libs/LibKa0s/LibKa0s.xml` lists); Compat,
Pool, Item, Glow, Toast, Charts, IconBrowser, Tooltip, Role, Callout, WaypointArrow, ForeverDB, Verdict, Feed and TooltipBlock are registered and unread. `LibKa0s-Sim-1.0` is bound by `modules/Sim.lua`
(`NS.Sim`, the `/at sim` session). `LibKa0s-Widgets-1.0` has its own seam,
`core/WidgetsSetup.lua`, which resolves the major once and publishes `NS.Widgets`: the live major, or a
stub carrying the members the addon reaches (`DragHandle` answering nil, so no strip is
drawn, `TestStrip` answering nil, so no sim strip is drawn, `DRAG_HANDLE` with `HEIGHT` and `GAP`
of 0 and `TEST_STRIP` with `HEIGHT` 0, so the default stack keeps no strip room), plus `ContextMenu`
answering nil, which nothing here calls but every stub owes.
`modules/Bar.lua` reads it to build each bar's unlocked drag handle and `modules/Display.lua` reads its
`DRAG_HANDLE` and `TEST_STRIP` sizes for the default stack; DebugLog also reaches the major for its Copy window. See [Five extracted libraries, one descriptor
each](./performance.md#five-extracted-libraries-one-descriptor-each).

There is no `:NewModule()` hierarchy. Modules are plain files hanging functions on `NS`, and a
caller reaches a function defined in a later-loaded file through `NS.X` directly — looked up at call
time, guarded with `if NS.X then … end` where the load-order coupling is soft. Cross-module
*notifications* do not use that route at all; they run over the bus (see [Message Bus](#message-bus)).

| File | Responsibility |
|------|----------------|
| `core/EnvSetup.lua` | The `LibKa0s-Env-1.0` seam: `NS.Meta(field)` / `NS.Version()` over the vendored library, told this addon's own folder name. It replaced the whole of `core/Compat.lua`, whose one export was the same TOC-metadata reader nine addons had each written for themselves. |
| `core/MediaSetup.lua` | The `LibKa0s-Media-1.0` seam: `NS.Icon` / `NS.MediaFont` over the vendored payload, and the one `Media.RegisterLSM` call. Loads before `Constants.lua`, which reads it. |
| `core/Constants.lua` | `NS.Constants`: fallback texture/border/font paths, `FONT_MONO` / `FONT_MONO_NAME` (debug console, resolved from the Media seam), `LOGO_PATH` (the About page's 300×300 logo) and `LOGO_ICON_PATH` (the 128×128 icon the TOC's `## IconTexture`, the minimap button and a broker display all read — a different file, layout-§4), plus `MINIMAP_PATH`, the one stored path that lives in the global store, and `LAYERS`, the one frame-layering table (see [Frame layering](#frame-layering)). |
| `core/Namespace.lua` | `NS.name` / `NS.version` / `NS.PREFIX` (cyan `[AT]`) and the hot-path `floor`/`max` caches. |
| `core/State.lua` | `NS.State` — session-only runtime state (the debug flag and `rejectedEvents`, the event names the client refused this session; never persisted). |
| `core/Bus.lua` | The closed cross-module message bus, and the `LibKa0s-Bus-1.0` seam: `NS.bus` (shared publish target, host code), `NS.busRecord` (the library's stand-down record), `NS.NewBusTarget()` (one tracked target per receiver), `NS.BusStandDown()` / `NS.BusStandUp()` (the latch's two calls), and the `NS.MSG` catalog (`REPAINT`/`APPEARANCE`/`VISIBILITY`/`POSITION`/`UNITS`), declared through `Bus.Catalog`. With the library absent, the untracked-target stub. |
| `core/CoreSetup.lua` | Wires the addon into `LibKa0s-Core-1.0` — the guard, the stringifier and the printer are vendored library code, not addon code. Publishes `NS.Print` (prefixed chat, built via `lib:New{...}` with the `[AT]` prefix passed as a function), `NS.Util.print` (the same function object), `NS.Format` (the printer's format seam: a format string and its parts, so a chat line hands its values to the printer rather than joining them first), `NS.IsConcatSafe`, `NS.SafeToString`, `NS.ResolveColor` and the pcalled event registration helper `NS.SafeRegisterEvent` / `NS.SafeRegisterUnitEvent` / `NS.SafeRegisterEvents`, with working fallbacks when the library is absent. The secret-safe debug sink is `NS.Debug` (published by `core/DebugLogSetup.lua`); every debug arg routes through `NS.SafeToString`. |
| `core/SkinSetup.lua` | The `LibKa0s-Skin-1.0` seam (skinning-§1): registers the owner `"AbsorbTracker"` at file load with its read and write seams (`NS.SkinChoice`, `NS.WriteSkinChoice`, both through the settings seam) and publishes `NS.Skin`, the owner's facade, plus `NS.SkinOverride`, `NS.ApplySkinChoice` / `NS.ApplySkinIgnore` / `NS.ApplySkinOverride`, the AceGUI paint helpers `NS.SkinPaintAce` / `NS.SkinPaintAceTree`, the first-run picker (`NS.MaybeShowSkinPicker` / `NS.HideSkinPicker` / `NS.SkinPickerSpec`) and the two Skin rows' values (`NS.SKIN_SOURCE_OPTIONS`, `NS.SKIN_OPTIONS`). Registers the one `OnLooksChanged` listener, which republishes `APPEARANCE` so the bars repaint on a switch. Load-bearing: after `core/CoreSetup.lua`, above every module (the drag strips are built with this owner at file load) and every page. Degrades to a facade whose every primitive is a no-op and every token nil. See [Skins](#skins). |
| `core/PerfSetup.lua` | Wires the addon into `LibKa0s-Perf-1.0` (issue #17) — the probe itself is a vendored library, not addon code. Builds `NS.Perf` via `lib:New{...}`: the addon's name/version/SavedVariables global, the bucket declarations (order + nesting), and the stand-down latch (`lifecycle = NS.lifecycle`) — it carries no `suspend`/`resume` pair; the addon goes inert without a `/reload` through `NS.StandDown` / `NS.StandUp` in `core/Lifecycle.lua`. The TOC order is `core/CoreSetup.lua` → `core/Lifecycle.lua` → `core/PerfSetup.lua`: it loads after `core/Lifecycle.lua`, whose latch the descriptor carries, and before any module takes `local Perf = NS.Perf` as an upvalue. See [Performance & Profiler Attribution](#performance--profiler-attribution) below. |
| `core/Data.lua` | The settings read seam (`GetSetting`: the `LibKa0s-Schema-1.0` runtime's read with the shipped defaults behind it, dotted-path aware, so `units.target.barWidth` and flat `locked` both work; every write is `NS.SetByPath`), the minimap row's own inverted `get`/`set` (`NS.MinimapShown` / `NS.SetMinimapShown`), LSM fetchers with fallbacks (each takes a `unit`, resolved through `NS.Units.Get`, and through the skin's token while that unit's *Use the skin's ...* companion is on: `NS.MediaKey`, `NS.GetBorderSize`; see [Skins](#skins)), and the class-color-aware color resolvers (each takes a `unit`; the class color is that unit's own, per options-ui-§17, and the background keeps its own darkened per-class palette — the one surface §17 exempts from the shared `NS.ResolveColor`). |
| `core/Database.lua` | `NS:InitDB` (AceDB + profile callbacks) and `NS:RunMigrations` (schema-version seam). |
| `core/Units.lua` | `NS.Units` — unit identity (`LIST`/`LABEL`), mirror resolution (`IsMirrored`/`SourceUnit`/`Get`), per-unit position read/write, and `CopyFromPlayer`. The only file that reads `db.profile.units` for appearance. |
| `core/LauncherSetup.lua` | The `LibKa0s-Launcher-1.0` seam — see [Launcher](#launcher) below. Builds the one LDB object at file load and publishes `NS.Launcher`; `Register()` waits for `OnInitialize`, because the table it hands LibDBIcon is `db.global.minimap` and there is none until `NS:InitDB` has run. Degrades to a stub answering the same five members off the store, so the Master-controls checkbox is still honest with the library absent. |
| `core/WidgetsSetup.lua` | The `LibKa0s-Widgets-1.0` seam: resolves the major once and publishes `NS.Widgets`, which `modules/Bar.lua` and `modules/Display.lua` capture at load (a load-bearing TOC line, before the modules). Degrades to a stub carrying only what the addon reaches: `DragHandle` answering nil (no strip), `TestStrip` answering nil (no sim strip), `DRAG_HANDLE = { HEIGHT = 0, GAP = 0 }` and `TEST_STRIP = { HEIGHT = 0 }` (no strip room), and `ContextMenu` answering nil (owed by every stub). |
| `core/DebugLogSetup.lua` | Wires the addon into `LibKa0s-DebugLog-1.0` — the on-screen console (`debug-logging`) is a vendored library, not addon code. Builds `NS.DebugLog` via `lib:New{...}` and binds `NS.Debug` bare off it. What this file supplies: the frame-name prefix, the title, the monospace font, the `/at` slash name, the call-time `print`/`safeToString` hooks, the `onVisibilityChanged` panel refresh, the diagnostics report's `brandName` and call-time `diagnostics` sections hook (debug-logging-§14), the `[Init]` session summary, the locale-routed chat lines (`DIAG_WRITTEN`, and `REPORT_WRITTEN`, the one pointer `D:Report` prints, debug-logging-§15), and — the part that must not move — `isEnabled`/`setEnabled` over `NS.State.debug`, so the logging flag stays this addon's single truth. Degrades to a stub that still flips the flag when the library is absent, whose `RunDiagnostics` prints the library-absent line and writes nothing, and whose `Report` streams a report to chat with no pointer. **Reports** (debug-logging-§15, LibKa0s#79): `/at profile list` is this addon's one report verb and writes through `NS.DebugLog:Report`, ungated, revealing the console, with one chat pointer; `/at list`, bare `/at profile`, `/at debug events` (one line) and every acknowledgment or refusal stay in chat, and the perf reports are LibKa0s-Perf's own (see [debug.md](./debug.md#reports)). The library's surface is unchanged: `FormatPlain`/`FormatColored`, `SetEnabled`, `Show`/`Hide`/`Toggle`/`IsShown`, the `debug-logging-§11` always-shown scrollbar (`UpdateScrollBar`) + bottom line counter (`UpdateStatus`, `lib.MAX_BUFFER = 3000`), `ConsoleCheckbox()` — the General page's checkbox spec that shows/hides the window (not the logging flag) — and the harness-facing `CopyText`/`FindLine`/`BufferSize`/`LastLine` plus the raw `buffer` array. The copy window itself is no longer DebugLog's own: as of minor 12 it is `LibKa0s-Widgets-1.0`'s `CopyWindow`, which the module hard-floors on (`NEEDS_WIDGETS = 7`) — the one place this addon reaches an eighth major, and it reaches it indirectly. |
| `core/AbsorbTracker.lua` | AceAddon promotion; `OnInitialize` (InitDB, the profile's skin through `NS.ApplySkinChoice`, slash register, launcher register — in that order, because the launcher needs the DB), `OnEnable` (the login sequence, ending with the first-run skin picker), event handlers, `OnProfileChanged` (which also re-applies the new profile's skin). |
| `defaults/Profile.lua` | Six flat globals (`enabled`/`visibility`/`scale`/`alpha`/`locked`/`throttleWindow` — the first four are options-ui-§15's Master controls set; there is no `hidden` master toggle) + `NS.defaults.profile.units.{player,target,focus}` (each unit's own appearance table, built by a factory so no table is shared across units; the three *Use the skin's ...* companions among its keys, default on) + `NS.defaults.profile.skin` (the skin this profile wears, eight keys; see [Skins](#skins)) + `NS.defaults.global.schemaVersion = 0` (savedvariables-§1: the pre-migration floor, never the current version. The runner's target is `NS.SCHEMA_VERSION` = **7**, derived in `core/Database.lua` from the ladder's last step — v2 retired `updateInterval`, v3 introduced `profile.units`, v4 dropped the dead `hidden` toggle, v5 mapped `showOnlyInCombat` onto `visibility`, v6 put every bar's media back on the skin, v7 moved a stored `OUTLINE` flag to From skin. A default equal to the current version would be stripped by AceDB's `removeDefaults` at every logout and backfilled onto a legacy account that stored no stamp, making both read as already migrated); `NS.flatDefaults` alias, `NS.unitDefaults` (= `defaults.profile.units.player`, the canonical per-row default source for `settings/Appearance.lua`). |
| `locales/enUS.lua` | `NS.L` metatable-fallback locale (English source keys). English-only (the `localization-§1` row in [Documented deviations](#documented-deviations)); the only strings routed through it are the drag handle's, the library-absent line, the diagnostics report's two, the report pointer (`REPORT_WRITTEN`) and the `profile` row's help text. |
| `modules/Bar.lua` | `NS.CreateBar(unit, globalName)` builds one bar frame; `NS.bars` (keyed `player`/`target`/`focus`, frames `AbsorbTrackerFrame`/`AbsorbTrackerTargetFrame`/`AbsorbTrackerFocusFrame`) at file load; there are no player aliases, every caller indexes `NS.bars[unit]`. Each bar owns its own `backdropInfo` (background) and `borderInfo` (edge, drawn by `bar.border`, a frame above the fill) tables (border size differs per unit; `SetBackdrop` keys off table identity), `bar.overlay` (the mouse-off frame hosting the value text) and `bar.handle`, the unlocked **drag handle**: `LibKa0s-Widgets-1.0`'s `DragHandle` (a dark strip with a gold 1px edge, the unit's name centered in gold, three marks at its right end, left to right a `?` help mark, a settings mark and an X close mark in the corner, the order, spacing and header tints WidgetsDragHandle minor 15 owns), named `<frame>Handle`, placed by the widget's place spec (`place = { extent = bar }`, PS-AT, LibKa0s#120): `BOTTOM` to the bar's `TOP` at the widget's `DRAG_HANDLE.GAP`, as wide as the bar, flipped under it while the stack would leave the top of the screen; no `onDrop` or `snap`, so `savePosition` stays the one save. The addon supplies only its strings (routed through `NS.L`), its skin `owner` (the folder name: the strip's colors above are Ka0s Default's, and every other skin paints its own), the `help`, `close` and `settings` icons from `NS.Icon`, `canDrag` (asks the lock), `onClose` (the X turns off that one bar: `units.<unit>.enabled = false` through `NS.SetByPath`, every bar including the player's, then one chat line naming the way back), `onSettings` with its own `settingsTooltip` (AF-STRIP-AT, WidgetsDragHandle minor 15, where the settings mark is standard: the gear opens this bar's own settings, `NS.OpenUnitSettings(unit)` in `settings/Appearance.lua`, which opens the Appearance page through `NS.OpenOptionsPanel("appearance")` and, unless the open was refused in combat, moves its Unit picker to this bar's unit; it writes no setting. AD-86-AT's `settings = true` sent it to the landing page) and `onDragStop`, which saves through the same local `savePosition` the bar body's own `OnDragStop` uses, and no `tooltipPlace` hook (AD-92-AT, LibKa0s#92): the strip's, the `?`'s, the X's and the gear's tooltips are the widget's to place, attached centered above the strip through `LibKa0s-Tooltip-1.0`'s `PlaceAttached` (the strip is the bar's title bar, a chrome element), below it only without room above, never the cursor; see *Tooltip placement*, below. The bar body stays draggable. AbsorbTracker owns no titled window of its own, so `W.HeaderButtons` (LibKa0s#86) has no caller here; the library's windows it opens (the debug console, its Copy window, the perf and sim panels) build their own marks. With the widget absent `bar.handle` is nil and no strip is drawn — the library's documented degradation. Each bar also carries `bar.simStrip` (AD-88-AT), the simulation's cyan `TestStrip` (`kind = "sim"`, the localized *SIM: a simulated shield, not live data.* and the `info` mark), docked by the library with `dock = "anchor"` on the bar's drag handle (PS-AT, Widgets minor 31): stacked beyond the handle on its side, as wide as it, in the handle's slot while a locked bar hides it, and flipped under the bar with the handle while the stack would leave the top of the screen; it sits in the bar's chrome band and takes the mouse only while the handle shows, its right-click the handle's (this bar's settings). Born hidden; `NS.ShowSimStrips(on)` shows or hides every bar's strip (from `modules/Sim.lua`'s prepare and stop), and `NS.PlaceBarHandle(bar)` places the handle and its strip again (`handle:Place()`, while either shows) after the host moves a bar (a drop, `RestoreBarPosition`, an appearance pass), because a move fires no script and, with no `place.onDrop`, the library does not re-place after a drop. Nil without the widget. |
| `modules/Display.lua` | Every function takes a `unit` (defaulting to `"player"`): `RestoreBarPosition`, `UpdateBarAppearance`, `ShouldShowBar`/`ApplyVisibility` (the four-step visibility ladder), `UpdateAbsorbBar` (the paint path). `RestoreBarPosition` and `UpdateBarAppearance` re-place the drag handle and its sim strip (`NS.PlaceBarHandle`). `UpdateBarAppearance` shows each bar's drag handle while unlocked and hides it while locked; the place spec sizes it (as wide as the bar, or its own natural width over a narrower bar). `NS.ForEachUnit(fn)` and `NS.DefaultPosition(unit)` (stacks target/focus above the player bar, one bar height plus the handle's `HEIGHT + GAP` plus the docked sim strip's `TEST_STRIP.HEIGHT + GAP` plus 8px apart, so neither an unlocked strip nor the sim strip docked beyond it ever sits over the bar above it) also live here. Subscribes to `APPEARANCE`/`VISIBILITY`/`POSITION` on its own `NS.Display.__ev` bus target, fanning each handler out over `NS.ForEachUnit` so the bus messages stay payload-free. |
| `modules/Timer.lua` | Coalescing repaint scheduler (`NS.RequestRepaint`) — a trailing-edge one-shot AceTimer throttle. |
| `modules/Sim.lua` | The absorb fight simulator (SG-AT-1) on `LibKa0s-Sim-1.0`: `NS.Sim` (the session and its step window, or an inert stub with the library absent), the three scenarios (`fight`, `drain`, `refresh`), each step painted through `NS.PaintHold` under a session-long `NS.HoldPreview` with every bar's cyan sim strip shown (`NS.ShowSimStrips`, AD-88-AT) until the stop, and `NS.SimStop` / `NS.IsSimRunning` / `NS.ToggleSim`. Nothing is stored; a stop hands the bars back to live data. |
| `modules/Diagnostics.lua` | The diagnostics report's sections (debug-logging-§14, DX-AT), `NS.Diagnostics.Sections()`. Read-only; the markers, header, cap and chat line are `LibKa0s-DebugLog-1.0`'s helper. `/at diagnostics` and `/at debug diagnostics` run it. |
| `settings/Schema.lua` | The schema registry + read/write seam (`SetByPath`), value formatting, and `ValidateSchema`. `NS.FormatSchemaValue` is a thin delegate to `LibKa0s-Slash-1.0`'s `lib.FormatValue`, so the `/at get` echo and the `[Set]` debug line cannot disagree about how a color or an empty string reads; the type-aware parser is the library's `lib.ParseValue` (`NS.ParseSchemaValue` and the private `parseBool`/`parseNumber`/`parseString`/`parseColor` helpers are gone). Rows carry `unit`, `alwaysPerUnit`, and `skipRender` fields; `SchemaForPage(page, unit)` filters to one unit's rows (or all, when `unit` is omitted); `ResolvePath`/`SetPath` walk dotted paths (`units.<unit>.<key>`) so flat globals and per-unit keys share one seam. |
| `settings/Slash.lua` | AceConsole registration, the ordered `NS.COMMANDS` verb table (21 verbs as measured on 2026-11-06), and the host verbs that reach into this addon's own state (`enable`/`disable`/`lock`/`unlock`/`toggle`/`update`/`profile`/`debug`/`diagnostics`/`sim`/`perf`/`resetall`/`resetposition`, with the value hold under `debug hold`) plus the mirror note. The dispatcher itself, the help renderer, the row and key/value formatters, the value renderer, the `/at list` builder and the type-aware value parser are `LibKa0s-Slash-1.0` (vendored, `libs/LibKa0s/Slash.lua`); this file builds the CLI with `SlashLib:New{...}` and passes `NS.COMMANDS` in. Degrades to a stub that keeps the host verbs working — and names the missing library on each schema verb — when the library is absent. |
| `settings/OptionsSetup.lua` | Wires the addon into `LibKa0s-Options-1.0` — the canvas shell, the schema-row → AceGUI translation, the schema composers, the two-column flow engine and the always-visible scrollbar patch are vendored library code (`libs/LibKa0s/{Options,OptionsWidgets,OptionsCompose,OptionsScroll}.lua`), not addon code. It replaces four files that used to be this addon's own toolkit (`Panel.lua`, `Helpers.lua`, `ScrollPatch.lua`, `Widgets.lua`). Holds the brand string as a **file-scope local** (`PARENT_TITLE = NS.Constants.BRAND`, the one brand constant, never a second literal), handed to the library as `descriptor.parentTitle` rather than published on the namespace — the two files that used to read it off `NS` are inside the library now. Then assigns `NS.Helpers = lib:New(descriptor)` — the library instance **itself**, not a decorated copy, so every existing `NS.Helpers.*` call site keeps working — plus thin `NS.RegisterOptionsPage` / `NS.CreateOptionsPanel` / `NS.OpenOptionsPanel` / `NS.RefreshOptionsPanel`. What this file supplies is the part that is ours: `get`/`set` (through `NS.GetSetting`/`NS.SetByPath`, so a panel change takes exactly the path `/at set` takes), `applyDefault`, `allRows`, `rowsForPage`, `skipRestoreAll` (excludes the Profiles page — its rows are AceDBOptions-supplied and resetting them is data loss — and every profile-backed row), `resetProfile` (→ `db:ResetProfile()`, because Reset All Settings **is** a profile reset per options-ui-§12), `scheduleTimer`, `getLSM`, `validate`, `onAceGUI`, `buildMain`, `colorDecode`/`colorEncode`, `print` and `debug`, and `addonName`, the folder name from the first vararg, which the library's IdList help-mark art is built from (LibKa0s#42; latent here, no id list). Its stub is **load-completing, not member-answering** — the one setup file that breaks the addon's honest-line-per-member pattern, because `settings/Appearance.lua` calls `NS.Helpers.LSMValues` inside schema-row literals at *file load* and a nil there would abort the file, taking most of `NS.Schema` with it. Its five composers are hollow (each answers `{}`, options-ui-§1); the composed `enabled` and `locked` paths reach the store through `settings/Schema.lua`'s `writeThrough` list. |
| `settings/UnitPanel.lua` | The two pieces of the old toolkit that did not generalize. **Decorates** `NS.Helpers` — which *is* the library instance — rather than sitting beside it, so page files call `H.RenderUnitPanel` and `H.RenderSchema` interchangeably. `Helpers.RenderUnitPanel(ctx, pageKey)` draws the page's ONE **chrome block** (`PageHeader`, in the chrome band: the Unit picker — the panel's one and only — with the picked unit's "Enable this unit" box beside it, a `units.<unit>.enabled` row stamped to General and written through `NS.SetByPath` (item 020); plus, for target and focus, the "Link to Player" checkbox and the "Copy from Player" button; one row of four quarter cells for every unit, the player's last two empty, so the band height never depends on the unit, ABS-L11) and then the **tab strip** (one tab per `group`, drawn for every unit including a mirrored one, whose rows are replaced by a one-line hint), as a full rebuild via the library's `ClearScroll` + `RenderTabbedSchema` with OptionsTabs minor 8's `untabbedSkipRender`, `disabledReplaces` and `rerender` (LibKa0s v1.66.0, issue #32). The two link controls govern every tab, so options-ui-§14 puts them in the band above the strip and not in the scroll below it, and a page draws at most one block — so the picker goes inside `PageHeader`'s frame and `PageBanner` is never called. `PageHeader` pcalls the builder, so a raise inside the block costs the block rather than the strip and the rows under it; the block's AceGUI widgets are recorded on `ctx.__chromeWidgets` and released back to the pool after the following render. There is a re-entrancy guard and a two-tier refresher: always re-sync the link and enable boxes in place, re-render only when mirror state actually changed (an unconditional re-render would `ClearScroll` the very widget whose `OnValueChanged` is still on the stack). `Helpers.ResetAllPositions()` is the single reset-position implementation, shared by `/at resetposition` and the General page's Reset Position button (Reset All Settings is a profile reset now, and the saved positions come back with the profile, so it is no longer on that path). Loads after `settings/OptionsSetup.lua` (it takes `local Helpers = NS.Helpers` at load). |
| `settings/About.lua` | The parent page (logo + Notes + slash-command list), declared as a spec and drawn by the library's `BuildLandingPage`. |
| `settings/{General,Appearance,Profiles}.lua` | The three sub-pages; each registers schema rows + a deferred page builder — except Profiles, which registers no rows and renders AceDBOptions directly. Appearance generates its rows once per unit in `NS.Units.LIST` (path prefixed `units.<unit>.`, tagged `unit = unit`) and defers its page render to `Helpers.RenderUnitPanel` instead of `Helpers.RenderTabbedSchema` — the two reach the same `NS.Helpers` table from opposite sides, one addon code (`settings/UnitPanel.lua`), the other library code (`libs/LibKa0s/OptionsWidgets.lua`); General has no Unit picker, but does carry the three `units.<unit>.enabled` toggles — the one place a per-unit path is edited outside that picker. Both pages draw their groups as a **tab strip** (options-ui-§13), so a `group` is a tab and no section headings are drawn. General's strip ends with the library's **Skin** tab (`H.AppearanceTab`, keyed `Appearance`), which draws the eight `skin.*` rows as its own controls. |

### Per-client features

The addon serves Retail and WoW Forever (clients-§1; the roster's Clients value is `Retail · Forever`).
**All features serve both clients.** No module, settings page or tab, slash verb, launcher entry, key
binding or event registration carries a `clients` declaration, and the addon never asks which client it
is on. Nothing it reads is client-specific: `UnitGetTotalAbsorbs` and `UnitHealthMax` exist on both, and
it ships no seed list (clients-§5). The headless suite runs under both kit profiles (clients-§6), and
the kit's missing-globals suite checks the tracked source against both clients' API sets.

## Invariants

Rules the code depends on that reading one file will not reveal. The visual/taint ones live under
[Taint Notes](#taint-notes); these are the structural ones.

- **Color getters resolve at call time.** `NS.GetBarColor(unit)` / `GetBgColor(unit)` /
  `GetBorderColor(unit)` (`core/Data.lua`) re-read that unit's `useClassColor*` on every paint, so a
  class change, respec or profile switch needs no refresh wiring. **Do not cache a resolved color on
  a frame** — that is what re-introduces the wiring.
- **`core/Units.lua` is the only file that reads `db.profile.units` for appearance.** Every other
  file — `modules/Bar.lua`, `modules/Display.lua`, `core/Data.lua`, the settings pages — goes through
  `NS.Units.Get(unit, key)`, so mirror resolution ("does this unit read its own config or the
  player's?") lives in exactly one place. Do not add a second read site.
- **TOC metadata goes through `core/EnvSetup.lua`.** `NS.Meta(field)` and `NS.Version()` are the
  only metadata accessors; never call `C_AddOns.GetAddOnMetadata` inline. The seam's own fallback,
  for an install with no LibKa0s, is `C_AddOns` then nil; the pre-11.0 bare-global rung was deleted
  as dead code (compat: no client the TOC admits provides it), so no file spells it.
- **Every LibKa0s seam publishes the same `NS` names whether the library loaded or not.** The ten
  seams listed under [Module Map](#module-map) each answer with the library's instance or with a
  degradation stub under one name, and the rest of the addon codes against that symmetry rather than
  checking for the library. `settings/OptionsSetup.lua`'s stub is the one deliberate exception to
  the honest-line-per-member pattern — it is **load-completing, not member-answering**, and
  [settings-panel.md](./settings-panel.md) says why; `loadDegraded()` in `tests/test_perf.lua` loads
  the whole TOC without the library and pins the degraded row count and its named gap to the full
  one. Do not weaken it.

## Settings Schema

`NS.Schema` is a flat array of **105 rows**; each `settings/<page>.lua` calls
`NS.RegisterSchemaRows({...})` at file load, and the same array drives the panel widgets
(`LibKa0s-Options-1.0`) and the `/at list|get|set|reset|resetall` CLI, so adding an option is one
schema row. **Nineteen** rows carry an absolute path, all on General: the six flat globals
(`enabled`, `visibility`, `scale`, `alpha`, `locked`, `throttleWindow`), the simulator's
`sim.stepDelay`, the session-only `state.debugConsole` and `state.sim` (the Sim mode box, R6-SIM),
the global-store `global.minimap.shown` and the nine `skin.*` rows the Skin tab draws. The other **86** are unit-relative (`units.<unit>.<key>`): the three
`units.<unit>.enabled` toggles on General, plus the Appearance page's 83 (twenty-seven keys × three
units, and a `mirror` row for target and focus). A row's `group` is its **tab** (options-ui-§13), in
declaration order, and 80 of the rows are emitted by `LibKa0s-Options-1.0`'s composers rather than
typed out.

The runtime is **`LibKa0s-Schema-1.0`**, instanced in `settings/Schema.lua` as `NS.SchemaRuntime`.
Every write goes through the one seam **`NS.SetByPath`** (store, `[Set]` line, `onChange`,
announce). A path with no row is refused, except `enabled` and `locked` on a library-less load,
which the descriptor's `writeThrough` list stores. A bulk copy or reset logs one `[Set]` line
through the `NS.Bulk` bracket.

This addon holds **no structural registry** (architecture-§5): the tracked units are the fixed
`Units.LIST`. It holds two pieces of **named non-setting state**:

- **The anchor of `units.<unit>.position`** (`point`, `relPoint`): owner `core/Units.lua`
  (`Units.SetAnchor`). Writers: the bar's drag-stop (`modules/Bar.lua`) and the position resets
  (`settings/UnitPanel.lua`). Since ATF-03 the offsets are a preference: the Appearance page's
  Position rows (`units.<unit>.position.x` / `.y`) address them, so the drag and the resets write
  them through `NS.SetByPath` (architecture-§5, "a row wins"); [schema.md](./schema.md#unitsunitposition)
  lists every writer.
- **`AbsorbTrackerPerfDB`**: owner `core/PerfSetup.lua`. Its one writer is `LibKa0s-Perf-1.0`'s
  `P.Save`, reached only by `/at perf finish`.

The runtime binding, the bulk bracket, the validator, the full writer list for each named state and
the row grammar are in [schema.md](./schema.md).

## Message Bus

Cross-module communication runs through a closed, named message bus (`core/Bus.lua`,
architecture-§4), not direct `NS.X` calls. Producers — the event layer (`core/AbsorbTracker.lua`),
the slash surface (`settings/Slash.lua`), the settings pages (`settings/{General,Schema}.lua`) and
the reset helper `Helpers.ResetAllPositions` (`settings/UnitPanel.lua`) — publish via
`NS.bus:SendMessage(...)`. Each consumer
subscribes on its **own** target from `NS.NewBusTarget()` (never two receivers on one shared object;
CallbackHandler keys callbacks by `(message, target)`, so a shared target would silently overwrite —
anti-pattern #32). All messages are payload-free: the consumer re-reads live state (settings,
absorbs) when it fires.

| Message (`NS.MSG`) | Sender | Consumer | Effect |
|---|---|---|---|
| `Ka0s_AbsorbTracker_RepaintRequested` (`REPAINT`) | event / slash / lifecycle layer | `modules/Timer.lua` (`NS.Timer.__ev`) | Coalesced repaint via `NS.RequestRepaint` → `NS.UpdateAbsorbBar` |
| `Ka0s_AbsorbTracker_AppearanceChanged` (`APPEARANCE`) | settings / lifecycle layer | `modules/Display.lua` (`NS.Display.__ev`) | `NS.UpdateBarAppearance` (size / texture / colors / border / font) |
| `Ka0s_AbsorbTracker_VisibilityChanged` (`VISIBILITY`) | event / settings layer | `modules/Display.lua` (`NS.Display.__ev`) | `NS.ApplyVisibility` (the show/hide gate) |
| `Ka0s_AbsorbTracker_PositionChanged` (`POSITION`) | slash / lifecycle / reset layer | `modules/Display.lua` (`NS.Display.__ev`) | `NS.RestoreBarPosition` (restore from profile) |
| `Ka0s_AbsorbTracker_UnitsChanged` (`UNITS`) | settings / slash / profile layer, whenever a per-unit `enabled` flag changes | `core/AbsorbTracker.lua` (`NS.Events.__ev`) | `addon:SyncUnitEventFrames` — registers the absorb / max-health / swap events only for enabled units. Deliberately distinct from `VISIBILITY`, which also fires on combat and target-swap transitions and must not churn registrations |

How the tracked targets stand down with the latch, the fan-out, what is deliberately not on the bus
and the AceDB callbacks: [message-bus.md](./message-bus.md).

## Slash Commands

Registered via AceConsole in `settings/Slash.lua`: `/at` and the alias `/absorbtracker` both dispatch
to `Sl:OnSlash`, which hands the line straight to `LibKa0s-Slash-1.0`. The library lowercases only
the verb — preserving case in the remainder, so schema paths and profile names survive — and looks it
up in the ordered `NS.COMMANDS` table this addon passed in. Twenty-one verbs (the reserved `skin`, the
skin picker on demand, among them since LibKa0s v1.82.0, and `sim`, the made-up absorb fight), of which `profile`
and `debug` carry sub-verb tables of their own (`PROFILE_VERBS`, `DEBUG_VERBS`), `perf` and `sim`
hand their remainder to their library, and `toggle` parses a token. `/at profile <name>` switches to an existing profile through the
library's `CliProfile` (Slash minor 17) and never creates one; see [profiles.md](./profiles.md).
A bare `/at`, empty or whitespace-only, runs the
`config` verb and opens the settings panel on its landing page; `/at help` prints the command list
(slash-commands-§4).

**Schema paths are fully qualified.** `/at set units.target.barWidth 250` works; the pre-1.9
`/at set barWidth 250` is rejected, because `FindSchemaRow` has no bare-key row for a per-unit
setting. Only the nineteen absolute rows under [Settings Schema](#settings-schema) take a bare path.

**`/at enable` and `/at disable` are ALIASES, not a second switch** (slash-commands-§2). Both write
the `enabled` path the Master controls tab's Enable checkbox writes, through the same `NS.SetByPath`
seam, and hold no state of their own. The dispatcher survives the disabled state — it is **setup,
not a feature** — which is what keeps the pair from being one-way. What the write actually does is
in [lifecycle.md](./lifecycle.md).

**A disabled addon refuses a FEATURE verb, on one tagged line naming `/at enable`** (slash-commands-§2,
a SHOULD this addon takes). The gate is `LibKa0s-Slash-1.0`'s. Live are the standard's thirteen plus
`resetposition` and `profile`; `skin`, `lock`, `unlock`, `toggle`, `sim`, `update` and `debug hold` refuse. The live
set is argued verb by verb in [slash-dispatch.md](./slash-dispatch.md).

**There is no `test` verb.** The unlocked view is the preview (options-ui-§15): `/at unlock` and
`/at lock` are the switch, and the one-shot value hold is `/at debug hold <value> [secs]`. `/at sim`
is a separate thing, a scripted shield fight played on the bars from a step window
(`modules/Sim.lua`), and the Master controls **Sim mode** box and the launcher's Sim mode entry are
the same act. Both read on while the step window is shown or a sim runs (R7-SIM): a tick from off
opens the window idle, as bare `/at sim` does, and an untick stops a running sim and closes the
window. Every start of a session opens the window (LibKa0s v1.113.0, Sim minor 5: the session's own
Start shows it after `prepare`, so `Host.Prepare` opens none of its own; FB2-AT-01). The window's
own `OnShow` and `OnHide` refresh an open page. While a sim runs every bar
carries the cyan **SIM** strip on its top edge, outside it (preview-mode, *Where the strip sits*;
`modules/Bar.lua`), and the step window stays on screen as well. There is no amber test strip,
because there is no test mode, and no mode word, because the bars have no header.

The verb table, the sub-verb trees, the mirror note, the help convention and the degraded arm are in
[slash-dispatch.md](./slash-dispatch.md).

## Launcher

`core/LauncherSetup.lua` builds **one** LibDataBroker `launcher` object, named for the addon's folder
and labeled `NS.Constants.BRAND`, which LibDBIcon draws as the minimap button (launcher-§1).
Left-click opens the settings panel and right-click opens the library's options menu (launcher-§2,
Launcher minor 4) with three checkboxes, **Enabled** and **Locked**, each running its slash verb's own
`NS.COMMANDS` handler (`/at enable|disable`, `/at lock|unlock`), and **Sim mode** (Launcher minor 7),
the Master controls Sim mode box's own pair (`NS.IsSimMode` / `NS.ToggleSimMode`, the `/at sim`
act), then the library's **Open settings** and **Open skin selector** rows; while disabled the
library grays *Locked*, *Sim mode* and *Open skin selector*. The button's tooltip is the library's (Launcher minor 3), fed `version`, `isEnabled` and
`isLocked`, and it shows while disabled too. The button's visibility is the global-store
`global.minimap.shown` row, which survives every reset (launcher-§3). The object, the two buttons,
the menu, the tooltip, the inverted visibility row and the icon's format are in
[launcher.md](./launcher.md).

## The disabled state is total

`slash-commands-§7`: disabling the addon **stands it down**, unregistering every event, bus
subscription and timer in the same turn, rather than hiding the bars. One `LibKa0s-Lifecycle-1.0`
latch (`core/Lifecycle.lua`) carries two holds, `disabled` and `perf`. What stands down, what
survives as setup, and how `StandUp` rebuilds from current state: [lifecycle.md](./lifecycle.md).
A stand-up in combat (or an `OnEnable` after a `/reload` mid-fight) ends with `NS.RelockForCombat`,
the helper `OnEnterCombat` re-locks through, so unlocked bars show live data for the rest of the fight.

## Event Subscriptions

AceAddon lifecycle in `core/AbsorbTracker.lua`:

- **`OnInitialize`** (ADDON_LOADED): `NS:InitDB()` (AceDB + `RunMigrations` + profile callbacks),
  `NS.ApplySkinChoice()` (the profile's skin, before any page or bar paints), `NS.Slash:Register()`,
  then `NS.Launcher:Register()`.
- **`OnEnable`** (PLAYER_LOGIN timing): `ClearLSMCache` → `GetLSM` → **`NS.SyncEnabledHold()`**,
  then, **only while the latch is up**, publish `POSITION` → `APPEARANCE` → `REPAINT` and register
  the events. An addon that comes up disabled registers nothing at all. `CreateOptionsPanel` sits
  outside that gate, because the settings registration is setup, and `NS.MaybeShowSkinPicker` follows
  it: the first-run skin picker, which shows nothing while the latch is down.
- **`UNIT_ABSORB_AMOUNT_CHANGED` / `UNIT_MAXHEALTH`** ride one private `RegisterUnitEvent` frame per
  unit (`addon:SyncUnitEventFrames`, re-run on `UNITS`), registered only while that unit's bar is
  enabled. `PLAYER_TARGET_CHANGED` / `PLAYER_FOCUS_CHANGED` (AceEvent → `OnUnitSwap`) are gated the
  same way.
- **AceEvent, unconditional:** `PLAYER_ENTERING_WORLD` (`OnEnterWorld`), `PLAYER_REGEN_DISABLED`
  (`OnEnterCombat`, which re-locks unlocked bars first) and `PLAYER_REGEN_ENABLED` (`OnLeaveCombat`).
- **Every registration is pcalled** (events-frames-taint-§1). All seven call sites go through
  `NS.SafeRegisterEvent` / `NS.SafeRegisterUnitEvent` (`LibKa0s-Core-1.0`), so a refused name costs
  only itself and lands in `NS.State.rejectedEvents`.

The handlers never call the display module; they publish on the bus. Each handler's work, the
combat rollup, rejected-event reporting and the login diagram are in [data-flow.md](./data-flow.md).

### The per-unit frames are the unit-filter carve-out

The private frames above are not a deviation. events-frames-taint-§1 **permits** a private
`CreateFrame("Frame")` whose only job is to filter `UNIT_*` events to the units `RegisterUnitEvent`
names — the events-frames-taint-§1 unit-filter carve-out — and each of these meets its conditions:

- **Only that job.** Each frame gets exactly one `SetScript("OnEvent", onEvent)` and its
  `RegisterUnitEvent` calls for `UNIT_ABSORB_AMOUNT_CHANGED` / `UNIT_MAXHEALTH`, made through
  `NS.SafeRegisterUnitEvent` (the file-local `safeRegisterUnit` in `addon:SyncUnitEventFrames`),
  one unit token per frame. No other event, script or ticker is ever put on it.
- **Held.** The frames live at `addon.__unitEventFrames`, keyed by unit.
- **Torn down.** `StandDown` in `core/Lifecycle.lua` walks `addon.__unitEventFrames` and calls
  `UnregisterAllEvents` on each, so a disabled addon has no per-unit registration left
  (slash-commands-§7).
- **Created once, reused.** `SyncUnitEventFrames` builds the table only while
  `self.__unitEventFrames` is nil; every later call (the `UNITS` message, `StandUp`) changes only
  the registrations on the frames it already has.

They are the addon's only raw event frames; everything else rides AceEvent. The register row this
used to carry, filed as `AT-31` in `docs/audits/2026-08-05/`, was retired on 2026-09-24 once the
standard wrote the carve-out.

## Taint Notes

- **Combat-lockdown gate on `/at config` (refuse, options-ui-§2).** `Settings.OpenToCategory` is
  protected; calling it in combat taints the panel for the session. When `InCombatLockdown()` is
  true, `NS.OpenOptionsPanel` **refuses** — the wrapper is `settings/OptionsSetup.lua`'s, the check
  and the notice are `libs/LibKa0s/Options.lua`'s (`lib.STRINGS.COMBAT_REFUSED`), printed through the
  descriptor's `print` so the line still carries `[AT]` and logged through its `debug` under tag
  `"Cfg"`. One gray, `[AT]`-tagged notice (*"cannot open settings during combat — Blizzard's
  category-switch is protected"*), then a return, never touching the protected call. It does **not** defer-and-replay on
  `PLAYER_REGEN_ENABLED`; the user re-runs `/at config` after combat. The gate lives inside the
  open function, so every caller (slash verb, `/run`, internal) is refused.
- **Bar visibility Show/Hide is taint-free.** All three bar frames (`AbsorbTrackerFrame` /
  `AbsorbTrackerTargetFrame` / `AbsorbTrackerFocusFrame`) are plain (non-secure) frames, so
  `NS.ApplyVisibility` calling `bar:Show()` / `bar:Hide()` on combat or target/focus transitions
  carries no protected-frame restriction.
- **`SetBackdrop(nil)` before `SetBackdrop(info)`.** WoW's backdrop API is a no-op when the table
  identity is unchanged even if its fields changed; `UpdateBarAppearance` clears first.
- **Secret values.** `UnitGetTotalAbsorbs` may return a "secret" value — it is passed straight to
  `AbbreviateNumbers` / `StatusBar:SetValue`, never through `tonumber`.

## Frame layering

The whole stack is the header comment on `NS.Constants.LAYERS` in `core/Constants.lua`
(frame-layering-§5); every strata and level this addon writes reads that table, and nothing here
copies its numbers. The tiers, lowest first:

- **HUD** — the three bars, `MEDIUM`, stated on each root, toplevel (peers that overlap stack
  whole) and clamped. Inside a bar: the backdrop background on the root, then the fill, the border
  frame, the text overlay frame, and the unlocked drag strip on top, which also ignores the bar's
  alpha. `NS.ApplyBarLayers` (`modules/Bar.lua`) sets those offsets and the appearance pass
  re-asserts them.
- **Library and Blizzard tiers the addon relies on** — the minimap button (LibDBIcon), the Settings
  panel (`HIGH`), the debug console, the perf panel and the first-run skin picker (`DIALOG`,
  toplevel, beside the Reset-all StaticPopup), the console's copy window (`FULLSCREEN`), the color picker
  (`FULLSCREEN_DIALOG`), and tooltips and AceGUI dropdown pull-outs (`TOOLTIP`). None of these is the addon's own write.

`tests/test_layers.lua` pins the bar's ladder through the kit's frame-layer recorder, and pins that
no call site in `core/`, `modules/` or `settings/` passes a strata literal or an absolute level.

## Tooltip placement

standalone-windows' *Tooltip placement* (v2.113.0, adopted by AD-92-AT, LibKa0s#92) binds every
tooltip of a HUD display. Absorb Tracker places **no tooltip of its own**: it has no `SetOwner` call,
no tooltip frame, no chart and no cursor anchor, and it owns no titled window. The bars carry no
tooltip; the one HUD surface that does is the unlocked drag strip.

- **The drag strips: chrome, attached above, placed by the library.** A HUD display's drag strip is
  its title bar, so the strip's tooltip and its `?`, X and settings marks' are chrome tooltips:
  centered on the strip, `TIP_GAP` (2 px) above it, below only without room above, never at the
  cursor. `modules/Bar.lua` hands the widget no `tooltipPlace` hook, so `LibKa0s-Widgets-1.0`'s
  DragHandle places them through `LibKa0s-Tooltip-1.0`'s `PlaceAttached` (WidgetsDragHandleTip
  minor 1; from minor 2, LibKa0s v1.107.0, the widget ignores a `tooltipPlace` anyway); a mark places by its strip. A strip whose rect reads secret or unplaced opens its tooltip above
  its nearest readable ancestor, the bar, by the same absolute point, and shows none when nothing up
  the tree reads (WidgetsDragHandleTip minor 3, LibKa0s v1.108.0, LibKa0s#99). The addon's own `NS.Util.PlaceTooltipBeside` (TP-AT-02), which put them
  beside the single strip, is retired. `tests/test_draghandle.lua` pins it on a fake screen.

**Left where they are, and why.** Each is outside what this addon places:

| Tooltip | Placed by | Why it stays |
|---|---|---|
| Every settings page's row, tab, nav and picker tooltip (General, Appearance, Profiles, the Skin tab, the Ka0sMedia_* pickers, AceConfigDialog's) | `LibKa0s-Options-1.0` and Ace3, inside Blizzard's Settings canvas | *What it does not bind*: settings canvas pages are options-ui's, not this rule's |
| The launcher's right-click options menu | the client's menu system (`MenuUtil.CreateContextMenu`) | *What it does not bind*: a client-placed tooltip |
| The broker row on a LibDataBroker display | the display (Titan Panel, ChocolateBar, ...) | *What it does not bind*: an LDB display places its own tooltip |
| The minimap button | `LibKa0s-Launcher-1.0` (minor 11), `PlaceLauncher` | bound (launcher-§7), but the library's code; the addon fills no tooltip (no `onTooltipShow`) |
| The debug console and its Copy window, the perf panel, the sim panel and step rows, the skin picker | the library's own windows | bound, but the library's to place, and `LibKa0s v1.105.0` moved them |

The addon adds no lines to a tooltip Blizzard anchors (no `TooltipDataProcessor` or tooltip hook).

## Skins

Absorb Tracker wears a skin from `LibKa0s-Skin-1.0` (skinning-§1, chosen per profile under §2; the rollout is Ka0sAddonsCommonTasks
`docs/2026-10-29-SKINNING_ROLLOUT/`, after LootHistory's lead). It draws no window of its own, so the
skin reaches the HUD bars, their drag strips and the library's own surfaces.

- **The seam.** `core/SkinSetup.lua` registers the owner `"AbsorbTracker"` (the folder name) at file
  load with its read and write seams, `NS.SkinChoice` and `NS.WriteSkinChoice`, both through the
  settings seam (`NS.GetSetting`, `NS.SetByPath`), and publishes `NS.Skin`, the owner's facade. The
  choice is the profile's `skin` block: `source` and `skin`, the Scope's `ignorePanel` (on for a new
  profile, so the settings pages keep the client's look) and `ignoreFonts`, the Font and texture
  overrides `font` and `texture` (an LSM key each, `""` for the skin's own), the Font `outline`
  (`all`, `hud`, `off`) and `pickerSeen`. All eight are skip-render rows on General, drawn by the library's **Skin** tab (key `Appearance`), the
  strip's last tab (skinning-§3; [schema.md](schema.md), [settings-panel.md](settings-panel.md)).
- **Repaint flow.** `NS.ApplySkinChoice` runs right after `NS:InitDB` and on every profile switch,
  copy and reset (`adoptProfile`, `core/AbsorbTracker.lua`), applying the stored pair with the stored
  exceptions and overrides; each Skin row's `onChange` applies only its own half, so a tab pick is one
  effective change. `Skin:SetChoice` repaints every frame recorded for this owner and then fires
  `OnLooksChanged`, whose one listener republishes `APPEARANCE`: the bars are not recorded frames, so
  they repaint through the appearance pass every other restyle takes.
- **The HUD bars** (skinning-§6). Only texture, border and font follow the skin. Each unit carries
  three *Use the skin's ...* companions, the composers' `fromSkin` rows, default on (rollout X3):
  `barTextureFromSkin` governs the fill and the background texture (`bar.texture`; the skin has no
  background-texture token), `borderFromSkin` the border style and its thickness (`bar.borderStyle`,
  `bar.borderSize`, so a skin's thin edge is never drawn at the stored 12 px) and `fontFromSkin` the
  face only (`hud.font`). While a companion is on, the picker it governs is disabled and shows the
  skin's value; the stored pick is kept for when the player turns it off. The border is the
  exception (LibKa0s v1.85.0): a skin's `None` is no border of its own, so the stored style and
  thickness draw under it and the rows stay live, and a real style in a skin wins. `border` ships
  `None` for that reason, and a following bar with no edge reads the skin's size, not the stored 12. `NS.MediaKey`
  (`core/Data.lua`) resolves through `NS.Skin.Resolve`, which honors the Skin tab's Font and texture
  overrides, and never through `S.BarTexture`, which would replay the skin's texture over an unticked
  pick at the next switch. It runs in the appearance pass only, never on the absorb hot path. Since
  FS-AT-FLIP (LibKa0s v1.85.0, the owner's ruling of 2026-11-01, which reverses rollout X4 and D7)
  the fill, background, border and text colors and the Font shadow follow the skin too, each by a
  companion of its own (`barColorFromSkin`, `bgColorFromSkin`, `borderColorFromSkin`,
  `fontColorFromSkin`, `fontShadowFromSkin`), default on. The three owner tokens `at.barFill`,
  `at.barBg` and `at.barBorder` (`core/SkinSetup.lua`) keep this addon's pixels under Ka0s Default
  and follow `bar.fill`, `bar.bg` and `bar.border` elsewhere; the text reads `hud.text`
  (`S.HudTextColor`) and the shadow `S.HudShadow`. A class color comes first and has no companion.
  Since FB-AT-01 (LibKa0s v1.112.0, Core minor 20, options-ui-§17 v2.119.0) the order is the
  library's `FollowColor`: a class color that **resolves**, else the skin's color while the companion
  is on, else the swatch, so a target or focus bar whose class does not resolve (no unit, an NPC)
  follows the skin rather than the swatch. While the bars are unlocked or the sim is on, an absent
  target or focus resolves the player's class (the preview stand-in), and a target or focus swap
  repaints that bar's four colors (`NS.ApplyBarColors`, `modules/Display.lua`).
  The stored swatch waits for the companion to go off and is what a degraded facade draws. Since
  LibKa0s v1.82.0 the size and the flags meet the skin too: while
  `fontFromSkin` is on, the value text draws `S.HudFontSize(stored)` (`NS.GetFontSize`, ruling
  D-09), the stored size scaled by the skin's HUD size so the number is as wide in every skin (the
  stored value is never rewritten); and the Font flags default to **From skin** (`"@skin"`, D-07),
  drawn through `S.FontFlags` (`NS.GetFontFlags`), so the Skin tab's **Font outline**
  (`skin.outline`: All text, HUD text only, Off) decides the outline while a picked flag wins. **Ignore fonts** wins for the face: while it is on,
  `NS.MediaKey` answers the stored `font`, over the skin's `hud.font` and a font override, as the
  drag-strip label keeps its face. The library enforces it (LibKa0s v1.81.0, Skin minor 8): while
  the owner ignores fonts, `Resolve` answers the stored value for `hud.font` and `Token` answers
  nil, so `NS.MediaKey` keeps no check of its own, and it reports the face as the skin's only while
  the companion is on **and** the skin answers the token (the `skin=` column of `/at diagnostics`).
  `S.HudFont` draws the face, size, flags and shadow on one font object per string
  (`modules/Display.lua`), because a 12.0.7 client draws only a font object's shadow. The stored
  *Font shadow* row draws black at 1, -1.
- **Gloss** (cause A3). `S.BarGloss` draws a white shine over the fill's top half
  (`modules/Display.lua`), while the skin sets `bar.gloss` and the bar follows the skin's texture. Glass
  is the one shipped skin that does; Ka0s Default draws none.
- **The v8 step** (`NS.ResetProfileToSkin`, `core/Database.lua`). Existing profiles follow the skin,
  once per profile through `Skin.FollowOnce`, recorded in `skin.fullSkinReset`, from the ladder,
  every init and every profile event. It sets the eight companions and writes `"@skin"` to `fontFlags`; every stored color and
  pick is kept, and a companion turned off afterwards stays off. It never names a class toggle, a
  size or a `skin.ignore*` key.
- **The one-time reset** (the owner's O2). Schema v6 (`core/Database.lua`) sets every stored companion
  back on, once, on every stored profile, through `Skin.ResetToSkin`; the picks and the colors are
  kept, and a companion the player unticks afterwards stays off. On a real upgrade the visible
  reset comes from the defaults (rollout X3: the companions are new in this release and default
  on, so no pre-v6 profile stores one); v6 is the explicit, idempotent record of O2, a no-op unless
  a companion is stored. Under Ka0s Default that is a visible
  change on the bars (rollout X5): the Ka0s Default bar texture, no border (the skin's `None` style)
  and the skin's HUD face (Oxanium SemiBold through v1.81.0, Prototype since LibKa0s v1.82.0), in
  place of Blizzard Raid Bar, Blizzard Tooltip at 12 px and Friz Quadrata.
- **The drag strips** are built with `owner = addonName` (WidgetsDragHandle minor 6): their fill,
  edge, label and marks are the skin's and repaint on a switch. Since LibKa0s v1.81.0
  (WidgetsDragHandle minor 7) the label is drawn in the skin's body face (Prototype under Ka0s
  Default, where the template drew Friz Quadrata; *Ignore fonts* gives it the template back), and
  the tooltips' title, body and footer take the skin's `gtip.title` / `gtip.value` / `gtip.footer`
  (Ka0s Default's are the old literals). They sit on the HUD, a window, so they pass no `panel`
  flag and *Ignore settings panel* leaves them skinned (Ka0sAddonsCommonTasks D-01).
- **The library's surfaces.** The settings pages, the debug console and its copy window, and the perf
  panel are painted by the library for this owner, the settings pages only while **Ignore settings
  panel** is off; the windows wear the skin whatever that switch says. Since LibKa0s v1.81.0 every
  string the console and the perf panel draw (the console's title-bar labels and Diagnostics link,
  the panel's step and command columns) is in the skin's face and obeys **Ignore fonts**, and their
  resize grips take the skin's `icon.grip` (the client's art under Ka0s Default and WoW Default). The Appearance chrome block's four AceGUI widgets go through `NS.SkinPaintAce` after
  each `Create`, and the Profiles page's AceConfigDialog tree through `NS.SkinPaintAceTree` after each
  `Open`.
- **The first-run skin picker** (the owner's O3). `NS.MaybeShowSkinPicker` shows the library's picker
  (`O.SkinPicker`, OptionsSkinPicker 1) at the end of `OnEnable` and after every profile event while
  the profile's `skin.pickerSeen` is false and the addon stands up; in combat it waits for
  `PLAYER_REGEN_ENABLED`. `/at skin` (`NS.RunSkinVerb`, `O.SkinVerb`) shows the same picker on
  demand, whatever `pickerSeen` says. Since LibKa0s v1.83.0 it draws the Skin tab's rows under the
  skin list: Font and Texture (media pickers with a reset icon), Font outline and the Scope. A
  change only previews; **Apply** and the gear save it through
  `NS.WriteSkinChoice`, the gear opening General on its Skin tab, and the close control and Escape
  put the stored skin back. Every close the player makes sets `pickerSeen`. **The eye is unlock
  mode** (R6-PV, LibKa0s OptionsSkinPicker minor 11's `spec.preview`, `mode = "unlock"`): this addon
  has no window or test mode, so its surface is the unlocked bars and "hidden" means locked. A fresh
  show on locked bars unlocks them, the eye locks and unlocks them (lit while unlocked), and every
  close the player makes (Apply, Apply to all, the gear, the close control, Escape) puts back the
  lock it opened on. Each enter and exit is the `/at unlock` / `/at lock` row's own handler, the call
  the launcher's Lock entry makes, so the Lock frame checkbox, the launcher and the echo stay in
  step and the `locked` row still refuses an unlock in combat. Unlock is a stored setting: a /reload
  while the picker is up leaves the bars unlocked until `/at lock`. `NS.HideSkinPicker` (the
  stand-down, and first on every profile event) takes it down without marking it seen and moves no
  lock, except that a profile switch puts the lock back on the profile the picker opened on (raw,
  in `db.sv.profiles`, since that profile is no longer active).
- **EllesmereUI** (skinning-§5). The provider is the library's (`SkinEUI.lua`), and the TOC lists EllesmereUI under
  `## OptionalDeps`. With source `eui` and its gate holding, EllesmereUI's facade answers the tokens,
  the HUD's included; otherwise the addon wears its Ka0s skin and the Skin tab names the failing
  condition. Ka0s to EllesmereUI applies live; EllesmereUI back to Ka0s asks for a reload.
- **Not skinned** (skinning-§7): the Blizzard Settings window around the pages, the Reset-all
  `StaticPopup`, `GameTooltip`'s frame (the strip's tooltip lines are the widget's), the LibDBIcon
  minimap button and its tooltip, `ColorPickerFrame`, the About page logo,
  the class colors (game meaning) and the chat output (the cyan `[AT]` tag and the gold and gray
  lines slash-commands mandates).
- **Degraded.** Without the library `NS.Skin` answers every primitive as a no-op and every token as
  nil, so every media value resolves to the stored pick, the look this addon drew before skins;
  `tests/test_surface_parity.lua` holds the stub to the live facade. `tests/test_skinsetup.lua`,
  `test_skin_hud.lua`, `test_skin_flip.lua`, `test_skin_picker.lua`, `test_skin_notice.lua` and
  `test_skin_tools.lua` pin the rest.

## Known Limitations

- **Retail and WoW Forever** (Interface 120105, 16001), one codebase and no client branching: every
  feature serves both clients ([Per-client features](#per-client-features)). No Classic flavor.
- **English only** — a ratified decision, not an unfinished job. The `NS.L` seam is exported and
  routes only the drag handle's strings; the row, and why it is compliant, is `localization-§1` in
  [Documented deviations](#documented-deviations) below, its single home.
- **Three bars — player, target, focus.** Group / raid / arena / boss units are out of scope
  ([scope.md](./scope.md)).
- **With LibKa0s missing, a disable leaves the bus subscriptions live.** `core/Bus.lua`'s
  untracked-target stub (`options-ui-§1`) still gives every receiver a private target, but it
  records nothing, so the latch's stand-down has no record to take down: the five bus
  subscriptions stay registered on a disabled addon. The show ladder and `NS.RequestRepaint` still
  answer to the latch, so nothing is drawn. The one receiver whose work is a REGISTRATION, the
  `UNITS` handler in `core/AbsorbTracker.lua` (it calls `SyncUnitEventFrames`), asks the latch
  first and does nothing while down, so a publish on a disabled addon cannot put the per-unit
  frames or the swap events back; StandUp re-syncs from current state (`tests/test_bus.lua` pins
  it on the degraded load). What is lost is the registration-level stand-down of the five bus
  subscriptions themselves on that one install shape, which is also already without Options, Slash
  and the rest of LibKa0s.
- **A Master scale change may move a dragged bar** (unverified in a client). Saved positions are
  stored in the bar's own scaled space (`modules/Bar.lua`'s `savePosition`) and reapplied unchanged
  (`modules/Display.lua`'s `NS.RestoreBarPosition`), while the bar takes `SetScale` from Master scale,
  so the distance from the anchor scales with it. Pending smoke check BAR-18 (review S-05); a fix is
  designed only if it confirms.

## Documentation map

Every `.md` under `docs/` appears in exactly one table below (`documentation-§3`) — except this
file, the hub the map itself lives in. Frozen and generated bundles are named once each and never enumerated per run: `docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`, `docs/superpowers/`, `docs/perf-analysis/<run>/`, `docs/investigations/`, `docs/revendor/`. The `README.md` beside the `<run>` folders (and `automated-tests/RESULTS.md`) are registered in the tables below.

The repo **root** ships exactly three docs plus `LICENSE`, and never a fourth: the player-facing
`README.md`, the `CLAUDE.md` stub and `DEPENDENCIES.md` (the toolchain contract). Everything else
lives under `docs/`.

**`docs/agent-context.md` does not exist in this repo and MUST NOT be created** (anti-pattern #49;
the standard deleted it in v2.17.0, and documentation-§3 says why a stored copy of the scaffolding pack
is followed rather than ignored). Root `CLAUDE.md` is the repo's only agent brief, and it points here.
Older bundles and plans under `docs/` that still name the file are frozen history: never "restore" it.

### Required (documentation-§3, Tier 1)

| Doc | Covers |
|---|---|
| `scope.md` | What the bar tracks, and the absorbs it deliberately leaves alone |
| `module-map.md` | Every non-vendored file, its responsibility, and load order |
| `schema.md` | The persisted shape, every default, and the migration seam |
| `settings-panel.md` | The panel tree, per-option behavior, and the write seam |
| `data-flow.md` | Bootstrap, then absorb event in → coalesced repaint → what the bar shows; the settings-write and profile-change paths |
| `common-tasks.md` | Recipes for the changes made most often here |

### Conditional (documentation-§3, Tier 2)

| Doc | Status | Trigger |
|---|---|---|
| `slash-dispatch.md` | Present | 21 verbs as measured on 2026-11-06, over the eight-or-more threshold, and `profile` carries a subcommand tree (`PROFILE_VERBS`) |
| `midnight-quirks.md` | Present | Clients includes Retail (documentation-§3, client-quirks-§1): the vendored `client-quirks` catalog block, then the addon’s own client-version workarounds |
| `forever-quirks.md` | Present | Clients includes Forever (`Retail · Forever`; documentation-§3, forever-quirks-§1): the vendored `forever-quirks` catalog block, then the addon’s own WoW Forever section, which is empty |
| `profiles.md` | Present | AceDB profiles are user-visible — the Profiles settings page |
| `message-bus.md` | Present | Spill target of the hub's ~60-line rule (the more-than-ten-message trigger is not met: five messages); the catalog table stays in `## Message Bus` |
| `compat-layer.md` | Not applicable | Not applicable — this addon calls no deprecated or version-variant client API outside LibKa0s's majors (compat, v2.65.0 applicability condition); the TOC metadata read is LibKa0s-Env-1.0's, reached through `core/EnvSetup.lua`, whose library-absent fallback is `C_AddOns` then nil |
| `debug.md` | Present | The diagnostics report is a debug surface of the addon’s own (documentation-§3, v2.68.0): its sections, caps and what it never reads, plus the `debug events` and `debug hold` words, the report verbs that write to the console with one chat pointer (debug-logging-§15) and the trace tags |
| `perf-analysis/README.md` | Present | The performance harness is wired (`core/PerfSetup.lua`) |

### Verification and record

| Doc | Covers |
|---|---|
| `testing.md` | How to run the harness and lint; the green commit gate |
| `smoke-tests.md` | The in-game smoke-test suite |
| `test-cases.md` | The generated case inventory (authoritative pass count) |
| `performance.md` | The addon performance page |
| `automated-tests/README.md` | What the automated-test record is and how to produce it |
| `automated-tests/RESULTS.md` | One row per run; generated, except the watch list's Disposition column |

### Addon-specific (documentation-§3, Tier 3)

| Doc | Covers |
|---|---|
| `lifecycle.md` | The disabled state: the lifecycle latch, its two holds, what stands down and what survives |
| `launcher.md` | The minimap button and broker row: the one object, the two buttons, the options menu and its disabled state, the status tooltip, the visibility row, the icon |
| `recorded-decisions.md` | Retired register rows, and recorded choices that are not deviations |

## Documented deviations

Ratified departures from the Ka0s WoW Addon Standard, in the row shape `documentation-§3` fixes.
**This is the single home**: a decision may be reasoned at length in an audit bundle, a topic doc or
this repo's GitHub issues, and the row cites it — but a deviation that is not in this table is not
ratified. A fresh `/dev-copilot:wow-standards-audit` reads the register first and records a match as
accepted rather than re-filing it.

| Rule | What differs | Why | Decided | Re-check trigger |
|---|---|---|---|---|
| `events-frames-taint-§8` (SHOULD half) | 17 chat lines in `settings/Slash.lua` pre-format their arguments (`settings/Schema.lua`, the row's other file, has none left; re-measured 2026-09-29 with the grep `docs/audits/2026-09-23/03_EVIDENCE.md` records under `AT-78`, after `SP-AT-02` moved the profile switch's two lines into LibKa0s-Slash) — `print(("%s bar %s"):format(...))`, `print("Deleted profile '" .. name .. "'")` — instead of handing the parts to the shared printer as `print("fmt", a, b)` | **Re-graded, not deferred.** §8's pre-formatting MUST is now **scoped** to call sites whose arguments can reach a value read from one of the named combat-protected APIs (`UnitGetTotalAbsorbs`, `UnitHealth`/`UnitHealthMax`, threat, aura amounts); outside that trigger set it is a **SHOULD NOT**, because the risk is drift, not secrets. Every one of the 17 sites formats only values this addon owns — a version string, a unit label, a profile name, a user-typed hold value, a schema path — so none is in the trigger set and none can be handed a secret. The two sites that DO read `UnitGetTotalAbsorbs` (`core/AbsorbTracker.lua`, `traceAbsorb` and `addon:OnLeaveCombat`) already pass their arguments to the sink unformatted and guard with `NS.IsConcatSafe`; the seam's own guarantee (library stringifier, `table.concat`-based probe) is untouched and unconditional. Filed as `AT-35` in `docs/audits/2026-08-05/` against the pre-scoping text | 2026-08-05 | Any of these lines gaining an argument that is, or derives from, a return value of one of §8's named APIs — that site converts as a MUST — or §8's trigger set growing to cover one of them |
| `localization-§1` | This addon ships **English only**: the `NS.L` seam is exported and `locales/enUS.lua` ships, but user-facing strings are hardcoded English rather than routed through `NS.L`, except these, which are routed and whose keys are the only ones `enUS.lua` lists: the unlocked drag handle's (`modules/Bar.lua`: the three unit labels, its four tooltips' strings and its close mark's chat line); the library-absent line (`L["%s is unavailable: the LibKa0s library did not load."]`, keyed by its English text per localization-§2, printed by `settings/Slash.lua`'s library-absent stub for each schema verb, slash-commands-§1, and by `core/DebugLogSetup.lua`'s stub for `/at diagnostics`); the diagnostics report's two (debug-logging-§14: the `diagnostics` row's help text in `settings/Slash.lua`'s `COMMANDS`, and the report's one chat line, which `core/DebugLogSetup.lua` hands LibKa0s-DebugLog as its `DIAG_WRITTEN` string); the report pointer every other report prints (debug-logging-§15, `L["%s: %d lines written to the debug console. Use Copy to share it."]`, handed over as `REPORT_WRITTEN` and printed by `/at profile list`); and the `profile` row's help text (`settings/Slash.lua`'s `COMMANDS`, `L["List profiles, or switch to one: profile <name>"]`, the collection's one description for the verb, LibKa0s-Slash minor 17). The disabled-verb refusal that used to be routed left the addon at LibKa0s v1.42.0, because `slash-commands-§7` makes that line the collection's wording rather than the addon's and `lib.L` does not reach it, and its key went with it — `enUS.lua` carries no key nothing reads, which `localization-§3` requires rather than merely permits | A deliberate decision, not a backlog item. `localization-§3` names this one of the routing SHOULD's **two terminal compliant states** — English-only, recorded — so this row IS the compliant end state and an audit records it as accepted rather than re-filing the SHOULD. Both localization MUSTs are met unconditionally: the seam is exported and `enUS.lua` ships, carrying no dead keys. Filed as `AT-30` in `docs/audits/2026-08-05/`; deferred twice before as [PLAN-02](https://github.com/tusharsaxena/AbsorbTracker/issues/24), closed here | 2026-08-05 | The first non-English locale file added to `locales/` |
| `options-ui-§13` (SHOULD: a tab holds at least two lines) | General's **Behavior** tab draws one line, **Update throttle (seconds)**; it also carries the three per-unit `enabled` rows, which are `skipRender` and drawn in the Appearance band | The owner's item 020 ruling (Ka0sAddonsCommonTasks `docs/2026-10-24-KEYBINDS_LAYOUT_STRATA/`, ABS-L-new1, cross-addon XC-22/XC-23): an addon-wide performance knob goes on a General tab named Behavior, the name MultiMeters and QuickComms ship, never into Master controls' `extra` slot, and the one-line tab is accepted for that parity. `tests/test_schema.lua`'s two-visible-control case names the tab in `EXEMPT` with this reason | 2026-10-24 | A second Behavior row arriving (the exemption then falls away), or the standard naming a home for performance knobs other than a General tab named Behavior |

The four rows retired on 2026-08-05 and the `savedvariables-§1` per-profile-stamp row retired on
2026-10-07, each when the standard changed under it, and four choices recorded
because an audit would otherwise surface them cold (the `Helpers.__lastUnitCtx` test seam, the fixed
debug font and logo, no host window, the bootstrap spelling) are in
[recorded-decisions.md](./recorded-decisions.md). None of them is a deviation.

### Files over the 1500-line cap

`layout-§1` caps every **authored** `.lua` file this repository tracks at 1500 lines, `tests/`
included. Vendored code (`libs/`, `tests/_kit/`) is the only carve-out that reaches anything here;
nothing in this repo is generated non-shipping data, so the generated-data carve-out has no instance
and the runner hands the gate no exempt set. A file over the cap has three terminal states: peeled,
an open issue naming the seam a peel would follow, or a ratified row in the register above carrying
a re-check trigger. The census records which one, one row per over-cap file; the 1000-1500 band is
observed and dispositioned in the automated-tests watch list alone (`automated-tests-§4`).

Nothing is over the cap today. The largest authored file is `tests/test_schema.lua` at 1097 lines
(then `tests/test_display.lua` at 1001), measured on 2026-11-21 with `git ls-files '*.lua' | grep -v '^libs/' | grep -v '^tests/_kit/' |
xargs wc -l | sort -rn`. `tests/test_slashcmds.lua` was peeled into `tests/test_perfcmds.lua` when it
crossed the cap, its value-hold cases later moved to `tests/test_debughold.lua` with the verb, and its `/at profile` cases moved to `tests/test_slashprofile.lua` when it reached 1472 lines. In the 1000–1500 band, on 2026-10-31, its `enable`/`disable` and disabled-gate cases moved to `tests/test_slashgate.lua` and `tests/test_widgets.lua`'s real-page cases to `tests/test_realpages.lua`, both ahead of anti-pattern #53's third release run. `tests/test_helpers.lua` (1447) had its rendered-page cases peeled into `tests/test_panelpages.lua` before it reached the cap (R-14), and that file's mirror half later moved to `tests/test_panelmirror.lua` when it entered the 1000–1500 band. The vendored `tests/_kit/test_layout_cap.lua` gates this census against the tree.

## Performance & Profiler Attribution

The addon is purely reactive — **no `OnUpdate`, no repeating ticker, no combat-log parsing, no
hot-path hooks**. Its whole runtime cost is a C-filtered `UNIT_*` event, a coalescing one-shot
repaint timer, and one bar update fanned across the three units.

The measurements, the profiler-attribution caveats and what the numbers do and do not cover are in
**[performance.md](performance.md)**.
