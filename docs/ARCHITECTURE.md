# Architecture

Orient-yourself map for **Ka0s Absorb Tracker** (modular layout). User-facing behavior is in
[../README.md](../README.md); how to verify is in [testing.md](./testing.md); topic detail lives
alongside this file in `docs/`.

## Overview

Three movable absorb status bars — player, target, and focus — each displaying the total of all
active absorb shields on that unit as one combined value, and three heal-absorb peers (AT-8:
`playerheal`, `targetheal`, `focusheal`, off by default) displaying `UnitGetTotalHealAbsorbs` on the
same units. A bar key is not a client unit: `core/Units.lua` maps each to its token (`Units.Token`)
and its kind (`Units.Kind`), every client call goes through the token, and `Units.Amount` is the one
read of either kind. A new profile shows all three, unlinked
and stacked at the screen's center (a profile from before ATF-02 keeps target and focus off and
linked, ladder step v11); either can "mirror" the player's appearance live, or take a one-shot "copy from player"
snapshot and then diverge. Every bar reads `UnitGetTotalAbsorbs(unit)` against its bar maximum
(`NS.ResolveBarMax`: `UnitHealthMax(unit)` by default, else a Custom maximum or a Percentage of max
health, per unit, AT-15) on every event-driven, throttled repaint, paints a `BackdropTemplate` + `StatusBar` + `FontString`
stack (`AbsorbTrackerFrame` / `AbsorbTrackerTargetFrame` / `AbsorbTrackerFocusFrame`, and
`AbsorbTracker{Player,Target,Focus}HealFrame` for the heal-absorb bars), and exposes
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
WoW Forever from one codebase (Interface 120107, 16001), English only.

The addon is an **AceAddon** (`core/AbsorbTracker.lua`) mixing in AceEvent / AceTimer / AceConsole.
`NS`, the second of the two varargs the client hands every TOC-loaded file, is the shared private
namespace bus in every file; there is no `_G[addonName]` table. The files that hand the folder
name (the first vararg) to a vendored library bind it as `addonName`; every other file opens
`local _, NS = ...` so luacheck can report a bound name nothing reads. Which files, and why:
[module-map.md → The `NS` bus](./module-map.md#the-ns-bus).

## Module Map

Load order is dependency order (see `AbsorbTracker.toc`): Libraries → Locales → Core → Defaults →
Modules → Settings. `core/` holds the bootstrap, the data and settings seams and the setup files that
bind LibKa0s majors (each publishing an `NS.*` name, live or as a degradation stub); `defaults/` the
AceDB defaults; `locales/` the `NS.L` seam; `modules/` the bar runtime, the simulator and the
diagnostics sections; `settings/` the schema, the `/at` CLI and the panel pages. There is no
`:NewModule()` hierarchy: modules are plain files hanging functions on `NS`, and cross-module
notifications run over the bus (see [Message Bus](#message-bus)). Every feature serves both Retail and
WoW Forever. The per-file responsibilities, the setup seams and the majors they bind, each module's
public API, the load-order rules and the clients-§4 per-client features are in
[module-map.md](./module-map.md).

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
- **Every LibKa0s seam publishes the same `NS` names whether the library loaded or not.** The
  seams listed under [module-map.md → Setup seams and bound majors](./module-map.md#setup-seams-and-bound-majors) each answer with the library's instance or with a
  degradation stub under one name, and the rest of the addon codes against that symmetry rather than
  checking for the library. `settings/OptionsSetup.lua`'s stub is the one deliberate exception to
  the honest-line-per-member pattern — it is **load-completing, not member-answering**, and
  [settings-panel.md](./settings-panel.md) says why; `loadDegraded()` in `tests/test_perf.lua` loads
  the whole TOC without the library and pins the degraded row count and its named gap to the full
  one. Do not weaken it.

## Settings Schema

`NS.Schema` is a flat array of **279 rows**; each `settings/<page>.lua` calls
`NS.RegisterSchemaRows({...})` at file load, and the same array drives the panel widgets
(`LibKa0s-Options-1.0`) and the `/at list|get|set|reset|resetall` CLI, so adding an option is one
schema row. **Twenty-three** rows carry an absolute path, all on General: the six flat globals
(`enabled`, `visibility`, `scale`, `alpha`, `locked`, `throttleWindow`), the simulator's
`sim.stepDelay`, the Window tab's three fade rows (`general.fade`, `general.fadeIn`,
`general.fadeOut`, FF-2) and its Tool window scale (`general.toolScale`, LibKa0s#167), the session-only `state.debugConsole` and `state.sim` (the Sim mode box, R6-SIM),
the global-store `global.minimap.shown` and the nine `skin.*` rows the Skin tab draws. The other **256** are unit-relative (`units.<unit>.<key>`): the six
`units.<unit>.enabled` toggles (declared in `settings/General.lua`, stamped to Appearance), plus the Appearance page's 250 (forty-one rows × six
units, the thirty-six appearance keys, the Position block's `position.x` / `position.y` and the Attach block's `position.relativeTo` / `position.relPoint` / `position.point` (AT-6), and a `mirror` row for the four linkable bars: target and focus link to player, targetheal and focusheal to playerheal). A row's `group` is its **tab** (options-ui-§13), in
declaration order, and 198 of the rows are emitted by `LibKa0s-Options-1.0`'s composers rather than
typed out.

The runtime is **`LibKa0s-Schema-1.0`**, instanced in `settings/Schema.lua` as `NS.SchemaRuntime`.
Every write goes through the one seam **`NS.SetByPath`** (store, `[Set]` line, `onChange`,
announce). A path with no row is refused, except `enabled` and `locked` on a library-less load,
which the descriptor's `writeThrough` list stores. A bulk copy or reset logs one `[Set]` line
through the `NS.Bulk` bracket.

This addon holds **no structural registry** (architecture-§5): the tracked units are the fixed
`Units.LIST`. It holds three pieces of **named non-setting state**:

- **The anchor of `units.<unit>.position`** (`point`, `relPoint`): owner `core/Units.lua`
  (`Units.SetAnchor`). Writers: the bar's drag-stop (`modules/Bar.lua`) and the position resets
  (`settings/UnitPanel.lua`). Since ATF-03 the offsets are a preference: the Appearance page's
  Position rows (`units.<unit>.position.x` / `.y`) address them, so the drag and the resets write
  them through `NS.SetByPath` (architecture-§5, "a row wins"); [schema.md](./schema.md#unitsunitposition)
  lists every writer.
- **`AbsorbTrackerPerfDB`**: owner `core/PerfSetup.lua`. Its one writer is `LibKa0s-Perf-1.0`'s
  `P.Save`, reached only by `/at perf finish`.
- **`db.global.skinNotice`**: owner `core/SkinSetup.lua` ([schema.md](./schema.md#dbglobalskinnotice)).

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
| `Ka0s_AbsorbTracker_AppearanceChanged` (`APPEARANCE`) | settings / lifecycle layer | `modules/Display.lua` (`NS.Display.__ev`) | `NS.UpdateBarAppearance` (size / texture / colors / border / font), then `NS.RepaintSimStep` (a running sim's current step, TS-4) |
| `Ka0s_AbsorbTracker_VisibilityChanged` (`VISIBILITY`) | event / settings layer | `modules/Display.lua` (`NS.Display.__ev`) | `NS.ApplyVisibility` (the show/hide gate) |
| `Ka0s_AbsorbTracker_PositionChanged` (`POSITION`) | slash / lifecycle / reset layer | `modules/Display.lua` (`NS.Display.__ev`) | `NS.RestoreBarPosition` (restore from profile) |
| `Ka0s_AbsorbTracker_UnitsChanged` (`UNITS`) | settings / slash / profile layer, whenever a per-unit `enabled` flag changes | `core/AbsorbTracker.lua` (`NS.Events.__ev`) | `addon:SyncUnitEventFrames` — registers the absorb / max-health / swap events only for enabled units. Deliberately distinct from `VISIBILITY`, which also fires on combat and target-swap transitions and must not churn registrations |

How the tracked targets stand down with the latch, the fan-out, what is deliberately not on the bus
and the AceDB callbacks: [message-bus.md](./message-bus.md).

## Slash Commands

Registered via AceConsole in `settings/Slash.lua`: `/at` and the alias `/absorbtracker` both dispatch
to `Sl:OnSlash`, which hands the line straight to `LibKa0s-Slash-1.0`. The library lowercases only
the verb — preserving case in the remainder, so schema paths and profile names survive — and looks it
up in the ordered `NS.COMMANDS` table this addon passed in. Twenty-one verbs as of 2026-12-08 (counted in `settings/Slash.lua`'s `NS.COMMANDS`; the reserved `skin`, the
skin picker on demand, among them since LibKa0s v1.82.0, and `sim`, the made-up absorb fight), of which `profile`
and `debug` carry sub-verb tables of their own (`PROFILE_VERBS`, `DEBUG_VERBS`), `perf` and `sim`
hand their remainder to their library, and `toggle` parses a token. `/at profile <name>` switches to an existing profile through the
library's `CliProfile` (Slash minor 17) and never creates one; see [profiles.md](./profiles.md).
A bare `/at`, empty or whitespace-only, runs the
`config` verb and opens the settings panel on its landing page; `/at help` prints the command list
(slash-commands-§4).

**Schema paths are fully qualified.** `/at set units.target.barWidth 250` works; the pre-1.9
`/at set barWidth 250` is rejected, because `FindSchemaRow` has no bare-key row for a per-unit
setting. Only the twenty-three absolute rows under [Settings Schema](#settings-schema) take a bare path.

**`/at enable` and `/at disable` are ALIASES, not a second switch** (slash-commands-§2). Both write
the `enabled` path the Master controls tab's Enable checkbox writes, through the same `NS.SetByPath`
seam, and hold no state of their own. The dispatcher survives the disabled state — it is **setup,
not a feature** — which is what keeps the pair from being one-way. What the write actually does is
in [lifecycle.md](./lifecycle.md).

**A disabled addon refuses a FEATURE verb, on one tagged line naming `/at enable`** (slash-commands-§2,
a SHOULD this addon takes). The gate is `LibKa0s-Slash-1.0`'s. Live are the standard's thirteen plus
`resetposition` and `profile`; `skin`, `lock`, `unlock`, `toggle`, `sim`, `update` and `debug hold` refuse. The live
set is argued verb by verb in [slash-dispatch.md](./slash-dispatch.md). Under the perf hold alone the same verbs refuse
with the collection's perf line instead, through the descriptor's `isPerfHeld` (Slash minor 24); the disabled line wins
when both holds are taken.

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
`modules/Bar.lua`), and the step window stays on screen as well: it has no close mark and ignores Escape until the
session ends (`close = "session"`, AT-102). There is no amber test strip,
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
  enabled. A heal-absorb bar's frame registers `UNIT_HEAL_ABSORB_AMOUNT_CHANGED` in place of the
  absorb event, on its token (AT-8). `PLAYER_TARGET_CHANGED` / `PLAYER_FOCUS_CHANGED` (AceEvent →
  `OnUnitSwap`) are gated the same way, on while either of that unit's two bars is enabled.
- **AceEvent, unconditional:** `PLAYER_ENTERING_WORLD` (`OnEnterWorld`), `PLAYER_REGEN_DISABLED`
  (`OnEnterCombat`, which stops a running sim, then re-locks unlocked bars), `PLAYER_REGEN_ENABLED` (`OnLeaveCombat`, which
  also runs an attached bar's re-resolve combat put off) and `ADDON_LOADED` (`OnAddonLoaded`, AT-6: an attached bar's target
  may belong to an addon that loads later; `NS.Attach.Refresh` re-places it, and `OnEnterWorld` runs the same).
- **Every registration is pcalled** (events-frames-taint-§1). All eight registrations (the four lifecycle events, the two swap events and each unit frame's amount and max-health events) go through
  `NS.SafeRegisterEvent` / `NS.SafeRegisterUnitEvent` (`LibKa0s-Core-1.0`), so a refused name costs
  only itself and lands in `NS.State.rejectedEvents`.

The handlers never call the display module; they publish on the bus. Each handler's work, the
combat rollup, rejected-event reporting and the login diagram are in [data-flow.md](./data-flow.md).

### The per-unit frames are the unit-filter carve-out

The private frames above are not a deviation. events-frames-taint-§1 **permits** a private
`CreateFrame("Frame")` whose only job is to filter `UNIT_*` events to the units `RegisterUnitEvent`
names — the events-frames-taint-§1 unit-filter carve-out — and each of these meets its conditions:

- **Only that job.** Each frame gets exactly one `SetScript("OnEvent", onEvent)` and its
  `RegisterUnitEvent` calls for its bar's amount event (`UNIT_ABSORB_AMOUNT_CHANGED`, or
  `UNIT_HEAL_ABSORB_AMOUNT_CHANGED` on a heal-absorb bar) and `UNIT_MAXHEALTH`, made through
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
- **Bar visibility Show/Hide is taint-free.** All six bar frames (`AbsorbTrackerFrame` /
  `AbsorbTrackerTargetFrame` / `AbsorbTrackerFocusFrame` and the three heal-absorb frames) are plain (non-secure) frames, so
  `NS.ApplyVisibility` calling `bar:Show()` / `bar:Hide()` on combat or target/focus transitions
  carries no protected-frame restriction.
- **A bar attached to another frame (AT-6, `modules/Attach.lua`).** Anchoring a plain frame TO a
  protected one (a unit frame) is allowed and does not protect the bar, so its Show/Hide stays free.
  The re-anchor is still kept out of combat: an attach or detach is refused (the row's `validate`,
  and the library's picker will not start), and a re-resolve that finds work mid-fight waits for
  `PLAYER_REGEN_ENABLED`. On Retail a frame in a secure or secret-aspect anchor family can answer its
  rect as secrets, so every geometry read is pcall'd and checked readable, and an unreadable read
  keeps the stored offsets; an attached bar's drop reads no `GetPoint` of its own. A `SetPoint` the
  client refuses falls back to the screen at the same offsets.
- **`SetBackdrop(nil)` before `SetBackdrop(info)`.** WoW's backdrop API is a no-op when the table
  identity is unchanged even if its fields changed; `UpdateBarAppearance` clears first.
- **Secret values.** `UnitGetTotalAbsorbs` may return a "secret" value — it is passed straight to
  `AbbreviateNumbers` / `StatusBar:SetValue`, never through `tonumber`.

## Frame layering

The whole stack is the header comment on `NS.Constants.LAYERS` in `core/Constants.lua`
(frame-layering-§5); every strata and level this addon writes reads that table, and nothing here
copies its numbers. The tiers, lowest first:

- **HUD** — the six bars, `MEDIUM` by default, stated on each root, toplevel (peers that overlap stack
  whole) and clamped. Inside a bar: the backdrop background on the root, then the fill, the border
  frame, the text overlay frame, and the unlocked drag strip on top, which also ignores the bar's
  alpha. `NS.ApplyBarLayers` (`modules/Bar.lua`) sets those offsets and the appearance pass
  re-asserts them. Each bar's strata is the player's to pick (AT-9, issue #9; frame-layering-§1):
  `units.<unit>.strata`, one of `LAYERS.STRATA_CHOICES` (`BACKGROUND` to `HIGH`), on Appearance >
  *Size and position* > *Layer* > **Frame strata**, mirrored by **Link to Player**.
  `NS.GetBarStrata` (`core/Data.lua`) answers `STRATA.HUD` for anything else stored, and the
  appearance pass sets the root's strata before it re-bases the levels.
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

Absorb Tracker wears a skin from `LibKa0s-Skin-1.0` (skinning-§1), chosen per profile on General →
**Skin**; `core/SkinSetup.lua` is the seam, and only the HUD bars' texture, border and font follow it.
The seam, the repaint flow, the companions, the picker and what is not skinned are in
[skins.md](./skins.md).

## Known Limitations

- **Retail and WoW Forever** (Interface 120107, 16001), one codebase and no client branching: every
  feature serves both clients ([module-map.md → Per-client features](./module-map.md#per-client-features)). No Classic flavor.
- **English only** — a ratified decision, not an unfinished job. The `NS.L` seam is exported and
  routes only a short list of strings; the row that names them, and why it is compliant, is `localization-§1` in
  [Documented deviations](#documented-deviations) below, its single home.
- **Three units — player, target, focus**, each with an absorb bar and a heal-absorb bar (AT-8).
  Group / raid / arena / boss units are out of scope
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
  so the distance from the anchor scales with it. Owed: smoke check BAR-18 (review S-05, ABT-17), which
  records `moved` or `stayed` for each Master scale change. Its 2026-10-10 owner mark read `pass`,
  which answers neither, so the check is open again. `stayed` deletes this limitation; `moved` opens
  the fix (store positions unscaled, or compensate in `NS.RestoreBarPosition`).

## Documentation map

Every `.md` under `docs/` appears in exactly one table below (`documentation-§3`) — except this
file, the hub the map itself lives in. Frozen and generated bundles are named once each and never enumerated per run: `docs/audits/`, `docs/reviews/`, `docs/automated-tests/<run>/`, `docs/superpowers/`, `docs/perf-analysis/<run>/`, `docs/investigations/`, `docs/revendor/`, `docs/test-sim/` (the test and sim mode re-looks, one `<date>/` bundle each, whose `04_PLAN.md` ledger alone moves until its run ends), `docs/settings/` (the settings reviews, `/dev-copilot:wow-settings`, one `<date>/` bundle each for coverage, layout and words, whose `04_PLAN.md` alone moves until its rulings are carried out), `docs/debug-coverage/` (the debug log and report checks, `/dev-copilot:wow-debug-coverage`, one `<date>/` bundle each, whose `04_PLAN.md` alone moves until its rulings are carried out), `docs/settings-rework/` (the settings-panel reworks, one `<date>/` bundle each, frozen once its run ends), `docs/pre-release-checklist/` (the pre-release check's record, one `<date>/` bundle each, frozen once a release tag carries it). The `README.md` beside the `<run>` folders (and `automated-tests/RESULTS.md`) are registered in the tables below.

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
| `known-limitations.md` | Not applicable | `## Known Limitations` stays under the hub's ~60-line spill rule (27 lines as measured on 2026-12-16), so it keeps its home in this file |
| `taint.md` | Not applicable | `## Taint Notes` stays under the hub's ~60-line spill rule (26 lines as measured on 2026-12-16), so it keeps its home in this file |
| `forever-probes.md` | Not applicable | No Forever port carries an unanswered probe (as measured on 2026-12-08): [forever-quirks.md](./forever-quirks.md)'s own Forever section reads "None yet" |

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
| `recorded-decisions.md` | Retired register rows, recorded choices that are not deviations, and the LibKa0s adoption record |
| `skins.md` | The skin this addon wears: the seam, the repaint flow, the HUD bars' companions, the first-run picker and notice, what is not skinned, and the degraded facade |
| `curseforge.json` | The CurseForge-only project settings (categories, flags, relations, logo hash) that `/dev-copilot:wow-update-curseforge-project` manages; absent keys are unmanaged |

## Documented deviations

Ratified departures from the Ka0s WoW Addon Standard, in the row shape `documentation-§3` fixes.
**This is the single home**: a decision may be reasoned at length in an audit bundle, a topic doc or
this repo's GitHub issues, and the row cites it — but a deviation that is not in this table is not
ratified. A fresh `/dev-copilot:wow-standards-audit` reads the register first and records a match as
accepted rather than re-filing it.

| Rule | What differs | Why | Decided | Re-check trigger |
|---|---|---|---|---|
| `architecture-§5` (one setting write outside the seam) | The skin picker's preview (`previewFor`'s `move` in `core/SkinSetup.lua`) restores the stored `locked` row with a raw table write, `db.sv.profiles[<home>].locked = lock`, when the picker closes after a profile switch: the restore belongs to the profile the picker opened on, which is no longer the active one. Every other `locked` write, the same preview's included while its profile stays active, goes through `NS.SetByPath` (by way of the `/at lock` and `/at unlock` handlers) | `NS.SetByPath` is `LibKa0s-Schema-1.0`'s `S.Set`, and its root is this addon's `resolveRoot`, which answers the **active** profile (or the global store). The seam's `instanceId` routing could be taught a profile name, but the write would still run the row's reaction and announce: `NS.MasterReactions.locked` reads the active profile's lock, clears the live preview hold and repaints the bars on screen, which belong to the new profile, its in-combat unlock refusal would re-lock the active profile, and the `[Set]` line names no profile. A restore into an inactive profile has to move its stored value and nothing else, which no seam call can do. `tests/test_skin_picker_preview.lua` (*a profile switch puts back the lock of the profile the picker opened on*) pins that the old profile is restored and the active one untouched. Audit `AT-96` in `docs/audits/2026-12-08/` (ABT-11) | 2026-12-08 | LibKa0s-Schema-1.0 gaining a write that addresses a named non-current profile without running the active profile's reactions; the restore then moves onto it |
| `events-frames-taint-§8` (SHOULD half) | 16 chat lines in `settings/Slash.lua` pre-format their arguments (`settings/Schema.lua`, the row's other file, has none left; re-measured 2026-12-08, ABT-15, with the grep `docs/audits/2026-09-23/03_EVIDENCE.md` records under `AT-78`, after `SP-AT-02` moved the profile switch's two lines into LibKa0s-Slash) — `print(("%s bar %s"):format(...))`, `print("Deleted profile '" .. name .. "'")` — instead of handing the parts to the shared printer as `print("fmt", a, b)` | **Re-graded, not deferred.** §8's pre-formatting MUST is now **scoped** to call sites whose arguments can reach a value read from one of the named combat-protected APIs (`UnitGetTotalAbsorbs`, `UnitHealth`/`UnitHealthMax`, threat, aura amounts); outside that trigger set it is a **SHOULD NOT**, because the risk is drift, not secrets. Every one of the 16 sites formats only values this addon owns — a version string, a unit label, a profile name, a user-typed hold value, a schema path — so none is in the trigger set and none can be handed a secret. The two sites that DO read `UnitGetTotalAbsorbs` (`core/AbsorbTracker.lua`, `traceAbsorb` and `addon:OnLeaveCombat`) already pass their arguments to the sink unformatted and guard with `NS.IsConcatSafe`; the seam's own guarantee (library stringifier, `table.concat`-based probe) is untouched and unconditional. Filed as `AT-35` in `docs/audits/2026-08-05/` against the pre-scoping text | 2026-08-05 | Any of these lines gaining an argument that is, or derives from, a return value of one of §8's named APIs — that site converts as a MUST — or §8's trigger set growing to cover one of them |
| `localization-§1` | This addon ships **English only**: the `NS.L` seam is exported and `locales/enUS.lua` ships, but user-facing strings are hardcoded English rather than routed through `NS.L`, except these, which are routed and whose keys are the only ones `enUS.lua` lists: the unlocked drag handle's (`modules/Bar.lua`: the six unit labels, its four tooltips' strings and its close mark's chat line); the Attach module's three (`modules/Attach.lua`: the pick's chat line `L["%s bar attached to %s."]`, the drop it could not measure, and the combat refusal the frame picker prints); the library-absent line (`L["%s is unavailable: the LibKa0s library did not load."]`, keyed by its English text per localization-§2, printed by `settings/Slash.lua`'s library-absent stub for each schema verb, slash-commands-§1, and by `core/DebugLogSetup.lua`'s stub for `/at diagnostics`); the diagnostics report's three (debug-logging-§14: the `diagnostics` row's help text in `settings/Slash.lua`'s `COMMANDS`, and the report's one chat line, which `core/DebugLogSetup.lua` hands LibKa0s-DebugLog as its `DIAG_WRITTEN` string, or as `DIAG_QUEUED`, `L["Diagnostics: %d lines written, %d to come"]`, while the stepped report still has lines to write, LibKa0s#154); the report pointer every other report prints (debug-logging-§15, `L["%s: %d lines written to the debug console. Use Copy to share it."]`, handed over as `REPORT_WRITTEN` and printed by `/at profile list`); the `profile` row's help text (`settings/Slash.lua`'s `COMMANDS`, `L["List profiles, or switch to one: profile <name>"]`, the collection's one description for the verb, LibKa0s-Slash minor 17); the `sim` row's help text (`settings/Slash.lua`'s `COMMANDS`, ``L["Play a made-up absorb fight on the bars with a step window — try `/at sim`"]``); the `skin` row's help text (`settings/Slash.lua`'s `COMMANDS`, `L["Choose a skin: open the skin picker"]`, LibKa0s's `SKIN_PICKER_STRINGS.VERB_HELP`); the sim strip's line on each bar (`modules/Bar.lua`, `L["SIM: a simulated shield, not live data."]` on an absorb bar and `L["SIM: a simulated heal absorb, not live data."]` on a heal-absorb bar, TS-4 of `docs/test-sim/2026-12-14/`); and the perf-hold refusal (`core/Lifecycle.lua`'s `NS.RefusalLine`, `L["Not available during a performance capture."]`, slash-commands-§7). The disabled-verb refusal that used to be routed left the addon at LibKa0s v1.42.0, because `slash-commands-§7` makes that line the collection's wording rather than the addon's and `lib.L` does not reach it, and its key went with it — `enUS.lua` carries no key nothing reads, which `localization-§3` requires rather than merely permits | A deliberate decision, not a backlog item. `localization-§3` names this one of the routing SHOULD's **two terminal compliant states** — English-only, recorded — so this row IS the compliant end state and an audit records it as accepted rather than re-filing the SHOULD. Both localization MUSTs are met unconditionally: the seam is exported and `enUS.lua` ships, carrying no dead keys. Filed as `AT-30` in `docs/audits/2026-08-05/`; deferred twice before as [PLAN-02](https://github.com/tusharsaxena/AbsorbTracker/issues/24), closed here | 2026-08-05 | The first non-English locale file added to `locales/` |

The four rows retired on 2026-08-05 and the `savedvariables-§1` per-profile-stamp row retired on
2026-10-07, each when the standard changed under it, the `options-ui-§13` one-line Behavior tab row
retired on 2026-12-08 when its own trigger fired, and four choices recorded
because an audit would otherwise surface them cold (the `Helpers.__lastUnitCtx` test seam, the fixed
debug font and logo, no host window, the bootstrap spelling) are in
[recorded-decisions.md](./recorded-decisions.md), with the LibKa0s adoption record (Widgets adopted). None of them is a deviation.

### Files over the 1500-line cap

`layout-§1` caps every **authored** `.lua` file this repository tracks at 1500 lines, `tests/`
included. Vendored code (`libs/`, `tests/_kit/`) is the only carve-out that reaches anything here;
nothing in this repo is generated non-shipping data, so the generated-data carve-out has no instance
and the runner hands the gate no exempt set. A file over the cap has three terminal states: peeled,
an open issue naming the seam a peel would follow, or a ratified row in the register above carrying
a re-check trigger. The census records which one, one row per over-cap file; the 1000-1500 band is
observed and dispositioned in the automated-tests watch list alone (`automated-tests-§4`).

Nothing is over the cap today. The largest authored file is `tests/test_debugcoverage.lua` at 1028
lines, the only one in the 1000–1500 band, measured on 2027-01-01 with `git ls-files '*.lua' | grep -v '^libs/' | grep -v '^tests/_kit/' |
xargs wc -l | sort -rn`. `tests/test_slashcmds.lua` was peeled into `tests/test_perfcmds.lua` when it
crossed the cap, its value-hold cases later moved to `tests/test_debughold.lua` with the verb, and its `/at profile` cases moved to `tests/test_slashprofile.lua` when it reached 1472 lines. In the 1000–1500 band, on 2026-10-31, its `enable`/`disable` and disabled-gate cases moved to `tests/test_slashgate.lua` and `tests/test_widgets.lua`'s real-page cases to `tests/test_realpages.lua`, both ahead of anti-pattern #53's third release run. `tests/test_helpers.lua` (1447) had its rendered-page cases peeled into `tests/test_panelpages.lua` before it reached the cap (R-14), and that file's mirror half later moved to `tests/test_panelmirror.lua` when it entered the 1000–1500 band. On 2026-12-31 `tests/test_display.lua` (1184) gave its preview and lock cases to `tests/test_display_preview.lua` and `tests/test_schema.lua` (1127) its per-row invariants to `tests/test_schema_integrity.lua` (AT-103). The vendored `tests/_kit/test_layout_cap.lua` gates this census against the tree.

## Performance & Profiler Attribution

The addon is purely reactive — **no `OnUpdate`, no repeating ticker, no combat-log parsing, no
hot-path hooks**. Its whole runtime cost is a C-filtered `UNIT_*` event, a coalescing one-shot
repaint timer, and one bar update fanned across the six bars.

The settings pages keep their tabs (LibKa0s OptionsTabbed 4's `keep`; the Unit picker runs under
`Helpers.ViewSwitch`), so a click back onto a tab or a unit already shown re-shows its widgets instead of
building them again, and each settings draw, tab click, unit pick and first-run picker show is timed
by the library's open timer (`NS.TimeOpen`, [TIMING] lines in `/at debug`, [debug.md](debug.md#timing-lines)).
The font preload and the skin picker's face warm run in the library's idle slot after login
(`fontPreload` and `skinPickerWarm = "idle"`). The addon loads no large data (`DEPENDENCIES.md`).

The measurements, the frame budgets, the profiler-attribution caveats and what the numbers do and do
not cover are in **[performance.md](performance.md)**.
