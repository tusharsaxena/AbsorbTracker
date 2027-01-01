# Schema

The schema-driven settings system. One flat array, walked by both the canvas-layout sub-pages (rendered as AceGUI widgets) and the `/at` slash dispatcher. Adding a new user-facing setting is one row in some `settings/<page>.lua` — the panel widget and the `/at set <path>` CLI are wired automatically.

## Why one schema

Two parallel surfaces — the Blizzard Settings panel and the `/at` slash CLI — historically had per-setting code in both places. That meant every new option touched at least three files (the panel page, the slash dispatcher, the docs). The schema collapses both surfaces onto a single declarative array. Each row is the *complete* description of a setting; the renderer for each surface walks the array and produces the right widget / output.

The array itself and its helpers live in `settings/Schema.lua` (`NS.Schema`). The per-page rows are registered from `settings/General.lua` and `settings/Appearance.lua`.

**A row's `group` is its TAB.** Both pages draw their sections as a tab strip (options-ui-§13), and the partition is by `group` **in declaration order** — so the schema array *is* the strip, and a group's rows must stay **contiguous**. A row filed under a group the page has already left would print that heading a second time further down.

## Row shape

```lua
{
    path    = "barWidth",        -- key in db.profile (also `/at set <path>`) — or a dotted
                                  -- per-unit path, "units.<unit>.barWidth"
    page    = "appearance",      -- which settings/<page>.lua renders it
    unit    = "player",          -- per-unit rows only: which unit this row belongs to (nil for
                                  -- unit-agnostic rows, e.g. General's addon-wide rows)
    group   = "Size and position",  -- the page's TAB this row belongs to; tabs are drawn in the
                                  -- order each group's FIRST row was registered
    order   = 10,                -- render order within the group

    type    = "bool" | "number" | "string" | "color",
                                  -- `group` is mandatory (options-ui-§13): EVERY row
                                  -- carries one; a page whose rows declare none cannot draw a strip
    subgroup = "Size",           -- a heading drawn INSIDE a tab, for a tab that mixes control
                                  -- KINDS (options-ui-§7). Never repeats its tab's own name
    label   = "Bar width (px)",  -- widget label + `/at list`/`get` display
    tooltip = "...",             -- tooltip text. `desc` is the older spelling and is still read:
                                  -- the flow engine answers `row.tooltip or row.desc`, so the
                                  -- composed rows carry `tooltip` and the hand-written ones `desc`
    default = 200,               -- restored by `/at reset <path>`, `/at resetall`, and
                                  -- a page's Defaults button

    -- type-specific:
    min, max, step,                                  -- number
    values        = NS.Helpers.LSMValues("statusbar"),  -- string (select); k=v map or fn
                                  -- NOTE: evaluated at FILE LOAD, so settings/OptionsSetup.lua
                                  -- must load first — see settings-panel.md, "The degradation stub"
    dialogControl = "Ka0sMedia_Statusbar",         -- string (LSM swatch dropdown)
    sorting       = { "", "OUTLINE", ... },         -- string: explicit option order
    hasAlpha      = true,                           -- color

    classColorSource = "unit",              -- color pair: WHOSE class this surface means, DECLARED
                                             -- rather than inferred (options-ui-§17)
    classColorUnit   = "target",            -- ... and which unit, when the source is "unit"

    -- behavior:
    onChange      = function(v) ... end,    -- defaults to UpdateBarAppearance
    fmt           = "%.1f sec",             -- /at list/get formatting hint
    solo          = true,                   -- panel only: render alone in the LEFT HALF of a row
    startsLine    = true,                   -- panel only: flush the pending line BEFORE this row,
                                             -- so a declared pair can never be split
    sessionOnly   = true,                   -- the value is NOT in the profile; the row's own
                                             -- get / set answers it
    alwaysPerUnit = true,                   -- per-unit rows only: stays editable even while this
                                             -- unit mirrors the player (e.g. the "enabled" row)
    skipRender    = true,                   -- stays in the schema (so /at get|set and Defaults
                                             -- still see it) but is drawn bespoke by the panel
                                             -- or by a library tab instead of by RenderRows —
                                             -- e.g. the mirror flag, drawn as the header
                                             -- checkbox, and the nine skin.* rows the Skin tab
                                             -- draws
    disabledIf    = "units.player.barTextureFromSkin", -- panel only: gray the widget while
                                             -- that sibling bool is on (never on a color row)
    skinValue     = function() ... end,     -- panel only: the value a disabled row shows, the
                                             -- skin's (the composers' own `fromSkin` field)
    shownWhen     = { path = "units.target.mirror", equals = false },
                                             -- panel only: draw the row only while that path holds
                                             -- that value (a linked unit's Size rows and Frame
                                             -- strata; Bar maximum's two sliders, one per mode)
}
```

## Registration

`settings/General.lua` registers `H.MasterControls`'s composed block **first**, then loops `NS.Units.LIST` for one `units.<unit>.enabled` toggle per unit (declared here but stamped to the **Appearance** page, group `Unit`, since the settings rework of 2026-12-09, so the page that draws them resets them; options-ui-§14), then the throttle and the step delay, then the Window tab's three fade rows and Tool window scale, then the nine `skin.*` rows of the Skin tab. That order is load-bearing rather than tidy: options-ui-§15 requires `Master controls` to be the **first** tab, and the strip's order is the order each group's first row was registered. `settings/Appearance.lua` instead defines an `addUnitRows(unit)` function and calls it once per tracked unit:

```lua
local _, NS = ...
local unitDefaults = NS.unitDefaults

local function addUnitRows(unit)
    local p = "units." .. unit .. "."
    local rows = {
        { path = p .. "barWidth", page = "appearance", unit = unit, group = "Size and position",
          subgroup = "Size", order = 10,
          type = "number", label = "Bar width (px)", default = unitDefaults.barWidth,
          min = 50, max = 500, step = 1, fmt = "%d px" },
        -- ...
    }
    NS.RegisterSchemaRows(rows)
end

for _, unit in ipairs(NS.Units.LIST) do addUnitRows(unit) end
```

Each call generates six rows per appearance key — one per `NS.Units.LIST` entry, the three heal-absorb bars (AT-8) included — with the path prefixed `units.<unit>.` and tagged `unit = unit`, so `NS.SchemaForPage(page, unit)` can filter the page down to whichever unit is selected in the panel's Unit picker.

**Defaults reference `unitDefaults` (per-unit pages) or `flatDefaults` (General's globals).** `defaults/Profile.lua` is the single place to change a default — the schema rows just point at it. `NS.flatDefaults` is an alias of `NS.defaults.profile` (the six flat globals, `general`, `sim`, `skin` and `units`); `NS.unitDefaults` is an alias of `NS.defaults.profile.units.player`, the canonical per-row default source shared by every unit (a color picker's default doesn't change based on which unit is selected). The one exception is the heal-absorb bars' fill (AT-8): `barColor` and `barColorFromSkin` read the unit's own `NS.defaults.profile.units[unit]`, which ships them a red-purple swatch with the skin companion off. Don't hard-code default values in schema rows.

## How the row drives both surfaces

```
                  NS.Schema (flat array, settings/Schema.lua)
                          │
      the addon hands the rows out through two descriptors
            ┌─────────────┴──────────────┐
            ▼                            ▼
   settings/OptionsSetup.lua      settings/Slash.lua
   (rowsForPage / allRows)        (findRow / allRows)
            │                            │
            ▼                            ▼
   LibKa0s-Options-1.0            LibKa0s-Slash-1.0
   (OptionsWidgets.lua)           (Slash.lua)
            │                            │ walks the array
            │ section break on           │ for /at list / get / set / reset
            │   row.group change         │
            │ pairs adjacent rows        │
            │   into 50/50 Flow rows     │
            │ honors `solo = true`       │
            ▼                            ▼
   AceGUI widgets                Type-validated CLI write through SetByPath
   (CheckBox / Slider /                  │
    Dropdown / ColorPicker)              ▼
            │                  fires row.onChange
            │                  (default: UpdateBarAppearance)
            ▼
   widget callback → SetByPath → fires row.onChange
                                → Helpers.RefreshAllPanels
                                  (re-syncs every open panel's
                                   widgets against the new value)
```

`NS.SetByPath` (in `settings/Schema.lua`, the `LibKa0s-Schema-1.0` instance's `Set`) is the single write seam: it refuses a path with no schema row, stores the value (a table as a copy), logs the `[Set]` debug line, fires the row's `onChange`, then the announce (`APPEARANCE` for a row with no `onChange`). A reset to a row's default comes through it too: `NS.ApplyDefault` builds the copied default and calls `SetByPath`. Inside an `NS.Bulk` bracket — a page's Defaults, Reset All, Copy from Player — the seam logs nothing per row and instead tallies the writes that changed a stored value; the bracket then emits one `[Set] <act> <scope>: N rows` line when it closes (debug-logging-§10). The library opens and closes that bracket through the options descriptor's `bulkBegin`/`bulkEnd`, and the host's own acts use `NS.Bulk.Run`. It does **not** itself refresh the panel — the slash path calls `NS.RefreshOptionsPanel` afterward (inside the `set` / `applyDefault` closures `settings/Slash.lua` hands the library), and the panel widgets' own `set()` closures end with `Helpers.RefreshAllPanels`.

## The runtime: `LibKa0s-Schema-1.0`

**The runtime is `LibKa0s-Schema-1.0`** (adopted at the LibKa0s v1.55.0 re-vendor; contract in
LibKa0s `docs/api/Schema/version-1-docs.md`). The rows are this addon's; the machinery around them
is the library's instance, built in `settings/Schema.lua` over the live `NS.Schema` array and
stashed as `NS.SchemaRuntime`: the path primitives, the path index, the write seam, the bulk
bracket, the reset count and the shape check. The host's names are bound to its members, so no
call site moved (`NS.SetByPath = S.Set`, `NS.FindSchemaRow = S.FindRow`, `NS.RegisterSchemaRows =
S.AddRows`, `NS.ApplyDefault = S.ApplyDefault`, `NS.Bulk = { Begin, End, Run }`,
`NS.ResolvePath` / `NS.SetPath` = the library's `Read` / `Write`). The descriptor says where a
stored row lives (`resolveRoot`: the active profile, or `db.global` for a `global.` path), what a
write announces (`APPEARANCE` for a row with no `onChange`), and that the minimap row and
`skin.fullSkinReset` are `resetExempt`. Two rows carry their own `get`/`set`, stamped by `settings/General.lua`: the
session-only console toggle and the global-store minimap button. With LibKa0s absent the file
falls back to the write-completing, log-silent stub `options-ui-§1` names (runtime-completing):
reads, writes, reactions and the sweep veto still work, so the host verbs, Reset All and the
combat re-lock keep writing; the `[Set]` line, the bracket's tally and the reset count do not.
The hollow composers and the write-through list on that load are below, under
[With LibKa0s absent](#with-libka0s-absent-hollow-composers-and-the-write-through-list).

## The bulk bracket

A **bulk copy or reset** is one
`[Set] <act> <scope>: N rows` line (debug-logging-§10): inside a bracket (`NS.Bulk`) the seam mutes
its per-row line and tallies the writes whose read-back value moved. The
library brackets a page's Defaults and Reset All through the Options descriptor's
`bulkBegin`/`bulkEnd` (LibKa0s-Options-1.0 minor 16). `NS.Bulk.Run` brackets the two host acts,
`Units.CopyFromPlayer` and the degraded Reset All. N counts rows actually written, so a Defaults
press on a page already at its defaults logs `0 rows`. A nested bracket is one act, logged once at
depth 0, and an act that reset the whole profile logs no bulk line: the profile-event handler logs
it (see [message-bus.md → The other callback bus: AceDB](./message-bus.md#the-other-callback-bus-acedb)). An act that ends with an error (`bulkEnd` handed an `err`, or
`NS.Bulk.Run` catching one) still logs its one line, with ` (stopped by an error)` appended; the
mute is released and the error re-raised. `/at resetall` does not reach `LibKa0s-Slash-1.0`'s `CliResetAll`, so
the Slash descriptor carries no bracket.

## Behavior knobs

### `disabledIf = "<sibling-path>"` (color only) — supported, and FORBIDDEN on a color row

The ColorPicker maker (`libs/LibKa0s/OptionsWidgets.lua`) reads `disabledIf` inside its refresher closure and calls `cp:SetDisabled(GetSetting(sibling))`, re-evaluated after every panel write and on profile change. **No row in this addon sets it**, and that is a reversal worth writing down.

Each of the four color swatches — `barColor`, `bgColor`, `borderColor`, `fontColor` — used to gray itself out while its "Use class color" partner was on, and each toggle's own `desc` advertised that it would. The argument was that a control the code is not currently reading should say so. options-ui-§17 has since settled it collection-wide: `disabledIf` on a color row is **anti-pattern #74**, and `tests/test_schema_integrity.lua` fails the build if one comes back.

What it cost is the ordinary order of operations. Setting a color **before** deciding you want the class one is normal, and a grayed swatch makes that a two-visit job: turn the toggle off, set the color, turn the toggle back on.

The half of the old argument that survives is that the row *is* unread under the other mode, and that is what the tooltip says now instead of graying the widget out — in the composers' own words (`H.CLASS_COLOR_NOTE`). The alpha channel was always live under either mode — the resolver takes the class RGB and keeps the swatch's `a` — so the swatch was never fully dead even under the old design, which is the clearest evidence the graying was overstating the case.

`tests/test_widgets.lua` keeps the library feature pinned against a **synthetic** row, and pins the reversal itself against the four real ones.

**Two non-color rows do set it**, and they are the skin's, not the class color's: `bgTexture` under `barTextureFromSkin` (`settings/Appearance.lua`'s `followsSkin`) and `borderSize` under `borderFromSkin` (the composer's `fromSkin = "bar"`). Each is a picker the skin governs while that *Use the skin's ...* companion is on, the same rule the composers apply to their own pickers (`fromSkin`), and each carries the composers' `skinValue` field so the grayed widget shows the skin's value. The stored pick is not touched; turning the companion off brings it back. `tests/test_skin_hud.lua` pins both.

### `onChange` (any type)

Defaults to `NS.UpdateBarAppearance`. Override when the row's side effect differs:

- `throttleWindow` — a declared no-op, so a slider drag restyles nothing (the throttle window itself is read live by `NS.RequestRepaint`, not applied via `onChange`).
- `units.<unit>.enabled` → publishes `UNITS` (re-syncs that unit's event registrations), then `APPEARANCE`, then `REPAINT` **only when the bar ends up enabled** — a bar being switched off needs no paint work, and one just switched on is still holding whatever value it had when it went away.

### `fmt = "%.1f sec"` (number only)

Formatting hint for `/at list` / `/at get` output, applied by `lib.FormatValue` (LibKa0s-Slash-1.0), which `NS.FormatSchemaValue` delegates to. Without `fmt`, a number renders via `tostring(v)`.

### `sorting = { ... }` (string select)

Explicit option order for a select widget when the natural key sort isn't desired. `fontFlags` and `visibility` both carry one; both come from the composers now (`H.FONT_FLAGS_SORT`, `H.VISIBILITY_SORT`) rather than from a private table in a page file — which is the point of having one list per collection rather than one per addon.

### `solo = true` (panel layout, any type)

Tells `Helpers.RenderSchema` to render this row alone in the **left half** of its own line instead of pairing it with the next row in the 50/50 grid. **No row in this addon sets it any more.** `barTexture` carried it to keep the Bar tab's pairs from splitting across lines, and `throttleWindow` carried it to be a legal `pairWith` host; the first job belongs to `startsLine` now and the second is gone with the bespoke Debug console checkbox. `tests/test_widgets.lua` keeps the library feature pinned against a synthetic row, exactly as it does `disabledIf`. Has no effect on the slash CLI.

### `startsLine = true` (panel layout, any type)

Flushes any in-progress two-column row **before** this row, so whatever follows starts on a fresh
line. It is what makes a declared pair unsplittable: a color swatch carries it, so the swatch and
its "Use class color" companion land side by side however many widgets precede them. That used to be
a parity count done by hand in a comment — and any added row broke it silently. The composers set it
for you; a hand-written pair must set it itself.

### `sessionOnly = true` (any type)

The row's value is **not** in the profile and must never reach it. What answers it is the
**row's own `get` / `set`** — stamped onto the composed row by `settings/General.lua`, and consulted
by `LibKa0s-Schema-1.0` before it touches `db.profile` — so the panel widget, `/at get` and `/at set`
all reach the live value down the same path every other row takes. There is one such row,
on Master controls: `state.debugConsole`, the console toggle, bound to the `{ get, set }` pair
`NS.DebugLog:ConsoleCheckbox()` answers. The Sim mode box, `state.sim`, is the other session row
there, and its `get` / `set` are the composer's own over the launcher's sim pair (R6-SIM), so the
host stamps nothing on it. (`state.testMode` was the second until options-ui-§15
exempted this addon from the Test mode row — unlocking already is the preview.)
`NS.ValidateSchema` exempts such a row from the
"path must resolve against `defaults.profile`" check — not being in the profile is the point of it
— and `tests/test_schema_integrity.lua` exempts it from "every row declares a default", because there is
nothing for a reset to restore a window's visibility *to*. The default-parity case skips session
rows, since `defaults.profile` holds nothing for them.

## Public API

All defined in `settings/Schema.lua`.

```lua
-- Registration (settings/*.lua)
NS.RegisterSchemaRows(rows)             -- append rows to NS.Schema

-- Lookup
NS.FindSchemaRow(path)                  -> row | nil
NS.SchemaForPage(pageKey, unit)         -> { rows }   -- groups kept in first-seen registration
                                                              -- order, then row.order within each
                                                              -- group. `unit` filters to that
                                                              -- unit's rows plus any unit-agnostic
                                                              -- rows (General's); omit `unit` to
                                                              -- get every unit's rows (what
                                                              -- RestoreDefaults / RestoreAllDefaults
                                                              -- / `/at list` want).

-- Dotted-path walkers (per-unit settings live at units.<unit>.<key>; flat keys pass through
-- unchanged so the flat globals need no special case)
NS.ResolvePath(tbl, path)               -> value | nil
NS.SetPath(tbl, path, value)

-- Write / reset (fires row.onChange; reads go through NS.GetSetting)
NS.SetByPath(path, value)               -- store + [Set] line + onChange + announce (the documented
                                                -- single seam: /at set, the panel widget set(),
                                                -- and every reset through ApplyDefault)
NS.ApplyDefault(row)                    -- reset to row.default through SetByPath (deep-copies
                                                -- table defaults; used by /at reset, /at resetall,
                                                -- and per-page Defaults buttons)

-- The bulk bracket (debug-logging-§10): one [Set] line per bulk copy or reset
NS.Bulk.Begin(act, scope)               -- open; the descriptor's bulkBegin
NS.Bulk.End(act, scope, count, err, info) -- close; the descriptor's bulkEnd. At depth 0 emits
                                                -- `[Set] <act> <scope>: N rows`, N = writes that
                                                -- changed a value; nothing if info.profileReset;
                                                -- ` (stopped by an error)` appended if any level
                                                -- got a non-nil err
NS.Bulk.Run(act, scope, walk)           -- a host act in a bracket that always closes, then
                                                -- re-raises the walk's error unchanged

-- The profile reset's count (OnProfileReset's `(N rows)`, debug-logging-§10)
NS.ResetProfileCounted(db)              -- db:ResetProfile() with that count left pending;
                                                -- cleared on return or raise, error re-raised
NS.ConsumeResetCount()                  -> number|nil -- the pending count, taken once (nil when
                                                -- the reset was not addon-driven: no `(N rows)`)

-- Slash IO (formatting only — the type-aware parser is LibKa0s-Slash-1.0's lib.ParseValue)
NS.FormatSchemaValue(row, value)        -> string    -- thin delegate to lib.FormatValue

-- Validation
NS.ValidateSchema()                     -> errors, resolved, missing
```

### `NS.ValidateSchema()`

Called once through the descriptor's `validate` hook (`settings/OptionsSetup.lua`, `validate = function() NS.ValidateSchema() end`), which `LibKa0s-Options-1.0`'s `CreateOptionsPanel` runs before the page builders — at `OnEnable` (PLAYER_LOGIN timing), after every `settings/<page>.lua` has registered its rows. It walks `NS.Schema` and, for each row, checks:

- the row is a table with a non-empty string `path`,
- `page` is one of `general`, `appearance`, `profiles`,
- `type` is one of `bool`, `number`, `string`, `color`,
- **(Ka0s standard architecture-§5)** the `path` resolves against `NS.defaults.profile` via `NS.ResolvePath` — or, for a `global.` path, against `NS.defaults.global` — dotted per-unit paths (`units.target.barWidth`) walk the nested `units` table the same way flat paths (`locked`) index directly, so a typo anywhere in a per-unit path is caught the same as a flat one. Rows on the `profiles` page are exempt (their options are AceDBOptions-supplied). So is a row that owns its storage through its own `get` (architecture-§5's closure-backed exemption): the minimap row, whose path `global.minimap.shown` names the row's sense while its value is LibDBIcon's `db.global.minimap` `hide` key, inverted by the row's get/set, so there is no `shown` default to resolve.

It returns **three** counts — `errors` (shape violations), `resolved` (paths found in `defaults.profile`), and `missing` (present rows whose `path` has no matching default). The validator only *prints* malformed rows through `NS.Print`; it never refuses to register.

This is exercised headlessly by `tests/test_schema.lua`, which asserts the live schema validates with `errors == 0` and `missing == 0`, plants a bogus-path row to confirm `missing == 1`, and plants an invalid page/type row to confirm the shape-error count.

## With LibKa0s absent: hollow composers and the write-through list

On a library-less load `settings/Schema.lua` falls back to its write-completing, log-silent stub, and `settings/OptionsSetup.lua`'s stub answers each of the five composers (`MasterControls`, `BarGroup`, `BorderGroup`, `FontGroup`, `ColorPair`) with an **empty block** (options-ui-§1; a host copy of a composer is anti-pattern #73). So the degraded schema is the **hand-written rows alone** — 81 of the 279 — and the 198 composed rows are the one named gap: Master controls 8, Window 4, and per unit Position 2, Bar 20 (Fill 10, Background 3, Border 7) and Text 9 (each composer's *Use the skin's ...* companion is one composed row). `tests/test_perf.lua` pins all three figures and the per-tab attribution.

Two composed paths are still written by host code on that load: `enabled` (`/at enable`, `/at disable`) and `locked` (`/at lock`, `/at unlock`, the combat re-lock, the launcher menu's Locked entry — which runs `/at lock` / `/at unlock` itself). They are declared in `settings/Schema.lua`'s `WRITE_THROUGH = { "enabled", "locked" }`, handed to `SchemaLib:New` as `writeThrough` (LibKa0s-Schema-1.0 minor 2, options-ui-§1 route (a)) on both the live instance and the stub. A write to a listed path with no row is stored raw and announced with a synthetic `{ path, writeThrough = true }` row. The `announce` sees `row.writeThrough` and dispatches the host's own reaction from `NS.MasterReactions` (the `masterOnChange` table `settings/General.lua` publishes), so the enable edge still moves the stand-down latch and an in-combat unlock is still refused. A path with a row always takes the row, so on a full load the list changes nothing. Any other row-less path is still refused. Reads need no row: `NS.GetSetting` walks the store and falls back to the shipped defaults.

## Slash CLI mapping

The slash surface is `settings/Slash.lua`, registered via AceConsole (`NS.addon:RegisterChatCommand("at", ...)` and `("absorbtracker", ...)`). The dispatcher itself — the help renderer, the `key = value` and value formatters, the list builder and the type-aware parser — is **LibKa0s-Slash-1.0** (`libs/LibKa0s/Slash.lua`), shared across every Ka0s addon. `settings/Slash.lua` hands it a descriptor: the verb table, the schema seams (`get` / `set` / `findRow` / `applyDefault`), the row order (`allRows`), and the `[appearance / player]` group key. The value-shaped verbs walk `NS.Schema` through that descriptor:

| Command | What it does |
|---------|--------------|
| `/at list` | Walks the descriptor's `allRows` — page by page (general, appearance), with Appearance listed **once per unit** (`appearance / player`, `appearance / target`, `appearance / focus` and the three heal-absorb bars' — `PER_UNIT_PAGES` in `settings/Slash.lua`) — and prints each row's full dotted path with the current value, rendered by `lib.FormatValue` and paired by `lib.FormatKV`. |
| `/at get <path>` | Looks up one row via `FindSchemaRow` (the path must be the full dotted form, e.g. `units.target.barWidth`) and prints the same formatted pair. |
| `/at set <path> <value>` | Calls `lib.ParseValue(row, text)` (LibKa0s-Slash-1.0) to coerce the tail into the typed value, then `SetByPath` to write + fire `onChange`, then `RefreshOptionsPanel`. Invalid input prints a type-specific error (`expected true/false/on/off/1/0/yes/no`, `expected a number`, `allowed values: A, B, C`, `expected: r g b [a] (each 0-1 or 0-255)`). **Fully-qualified paths only** — `/at set units.target.barWidth 250` works, `/at set barWidth 250` does not (the unqualified pre-1.9 form is gone; `FindSchemaRow` has no per-unit rows registered under the bare key). |
| `/at reset <path>` | Resolves one row via `FindSchemaRow(path)` and calls `ApplyDefault` on it, then `RefreshOptionsPanel`. A row that refuses its default (Attach to frame, in combat) keeps its value, and chat and the log say why. One setting, not a page — a whole page across every bar is that page's **Defaults** button (`NS.Helpers.RestoreDefaults`). |
| `/at resetall` | Resets the **active profile** to the shipped defaults — a profile reset (options-ui-§12), the same act as Profiles → Reset Profile. `skipRestoreAll` vetoes the Profiles page and every profile-backed row, so `ApplyDefault` runs only over the `sessionOnly` rows a profile reset cannot reach; the descriptor's `resetProfile` then calls `db:ResetProfile()`. Saved positions live in the profile and come back with it. |

Per-setting subcommands like `/at width 250` or `/at color classcolor on` were removed in favor of `/at set <path> <value>` — today that path is fully qualified: `/at set units.player.barWidth 250` and `/at set units.player.useClassColorBar true`.

## Stored vs. resolved — the mirror seam

Ask *"what is focus's `barWidth`?"* and three layers give three different answers. None of them is
wrong; the point of this section is that the split is **deliberate**, so it is written down once
here instead of being rediscovered from three files.

| Layer | Answer | Why |
|-------|--------|-----|
| **`NS.Units.Get(unit, key)`** (`core/Units.lua`) | **Resolved** — follows the mirror. While `units.focus.mirror` is true it returns the **player's** value. | This is what the bar renders. `modules/Bar.lua`, `modules/Display.lua` and `core/Data.lua` read appearance *only* through here, so "mirror the player" lives in exactly one place. |
| **`NS.GetSetting(path)`** (`core/Data.lua`) | **Stored** — `ResolvePath(db.profile, path)`, mirror ignored. Returns focus's *own* saved `barWidth`, whatever the bar is currently showing. | It is the read half of the same seam `/at set` writes through. Resolving on read would make `get` and `set` asymmetric: `/at set units.focus.barWidth 400` followed by `/at get units.focus.barWidth` would echo the player's number. The write half is unresolved for the same reason: `NS.SetByPath` writes the path it is given, so a write while mirrored never silently edits the *player's* bar. |
| **The panel** (`Helpers.RenderUnitPanel`) | **Hidden** — while a unit is mirrored its linked rows are not rendered at all; the chrome block and the tab strip are drawn exactly as they are for any other unit, and a hint takes the rows' place. Its `alwaysPerUnit` *Position* and *Attach* rows are drawn under the hint on *Size and position* (settings review of 2026-12-30, D-2). | The stored value is not what the user would see on screen, so offering a widget for it would be a lie. `Helpers.RenderUnitPanel` makes that call directly off `NS.Units.IsMirrored(ctx.unit)` for *Bar* and *Text*; on *Size and position* the two *Size* rows and *Frame strata* carry `shownWhen` on the unit's `mirror` path. |

The seam is only dangerous where it is **silent**, so the slash surface says so out loud: `/at get`,
`/at set` and `/at list` append a subordinate gray `(mirrored — the bar shows Player's appearance)`
note to any row whose unit is currently mirroring (`MirrorNote` in `settings/Slash.lua`). Only
appearance rows are annotated — `enabled` and `mirror` carry `alwaysPerUnit = true` and are honored
per-unit even while mirrored, so a note on them would be wrong in the other direction.

Two consequences worth remembering:

- **A write to a mirrored unit is not lost, it is parked.** `/at set units.focus.barWidth 400` really
  does store 400. Untick the mirror (or `/at set units.focus.mirror false`) and 400 is what the focus
  bar renders.
- **`Units.CopyFromPlayer` is the bridge.** It deep-copies the player's thirty-six appearance keys into
  the unit's own storage and clears `mirror`, which makes the stored and resolved answers agree — once.
  It is a snapshot, not a second live link.

## No structural registry

**This addon holds no structural registry** in architecture-§5's sense: the tracked units
are the fixed `Units.LIST` (`player`, `target`, `focus` and their three heal-absorb peers,
`core/Units.lua`), which the player
cannot add to or remove from, and `units.<unit>.*` is a fixed-key map the schema rows address
directly. So there is no registry writer and no registry load pass to name here. The seeding of
`units[unit]` in `core/Database.lua` (`MigrateProfileToV3`, `backfillUnitKeys`) is savedvariables-§1
default-shape repair over that fixed list, not registry membership.

## Named non-setting state

### `units.<unit>.position`

**A preference since ATF-03, with one piece of named non-setting state inside it.** Each bar's
saved place is `db.profile.units.<unit>.position = { point, relPoint, x, y }`, nil for the stacked
default (`NS.DefaultPosition`). The Appearance page's **Position** rows, `units.<unit>.position.x`
and `.y` (H.PositionBlock, `settings/Appearance.lua`), address the two offsets, so every write of
an offset goes through `NS.SetByPath` (architecture-§5, "a row wins"). The rows are closure-backed:
`get` answers the stored offset or the stacked default's, `set` writes the whole table keeping the
anchor and the other axis, and a write that lands the bar on its stacked default at the screen's
center stores nil instead. Each row's `default` is its axis of the stacked default, read when asked.

The **anchor** (`point`, `relPoint`) is geometry only a drag determines: no row addresses it and no
control chooses it, so it is named non-setting state, set in place by `Units.SetAnchor` and needing
no register row. The **one owner is `core/Units.lua`**: `Units.SetPosition(unit, pos)` assigns the
key (from the rows' `set` only, at runtime), `Units.SetAnchor(unit, point, relPoint)` sets the
anchor in place, and `Units.Position` reads it, never mirror-resolved. Every writer, with the act
that reaches it:

- **Drag-stop.** The bar's `OnDragStop` handler (`modules/Bar.lua` `savePosition`) sets the drop's
  anchor through `Units.SetAnchor` and writes both offsets through `NS.SetByPath`, in one `drag`
  bracket. With LibKa0s absent (the composer is hollow, so there are no rows) it stores the whole
  table through `Units.SetPosition` as before.
- **The Position rows.** A slider, its edit box, `/at set units.<unit>.position.x <n>` and
  `/at reset` on one of them, each through `NS.SetByPath`; the row's `onChange` publishes
  `POSITION` outside a bracket.
- **Reset position.** `Helpers.ResetAllPositions` and `Helpers.ResetUnitPosition`
  (`settings/UnitPanel.lua`) set the anchor to the center and apply both rows' defaults, in one
  `reset` bracket, then publish `POSITION` once. Four acts reach them: `/at resetposition`
  (`settings/Slash.lua`), the General page's **Reset Position** button (`settings/General.lua`), the
  Appearance page's **Defaults** (all six bars) and its Position block's **Reset unit position** (the
  unit the page edits; the composer's `resetText`). With no rows they clear the table through `Units.SetPosition(unit, nil)`.

Nothing else writes it at runtime. Reset All Settings (`/at resetall`, the descriptor's
`resetProfile` and the degraded-path `Helpers.RestoreAllDefaults`) is the options-ui-§12 profile
reset: `db:ResetProfile()` replaces the profile whole, positions with it. The `afterRestoreAll`
hook that once called `ResetAllPositions` is gone. AceDB's profile swap and copy replace it the same
way. The v3 lift (`NS.MigrateProfileToV3`, `core/Database.lua`) moves a pre-v3 flat
`profile.position` onto `units.player.position`; that is the load pass. `Units.CopyFromPlayer`
deliberately does not copy it. A drop and a reset each log one bracketed `[Set]` line
(debug-logging-§10); the anchor's in-place set is not traced.

### `db.global.skinNotice`

Named non-setting state in architecture-§5's sense: a record of what the account has already been
shown, which no control chooses and no setting row addresses. It is a number, the
`lib.SKIN_NOTICE_VERSION` this addon last recorded for LibKa0s-Options' one-time skin notice
(OptionsSkinPicker minor 9, SG-L3), stored account-wide so a profile switch never shows the notice
twice. It has no default: absent until the first record. Its **one owner is `core/SkinSetup.lua`**,
whose file-local `noticeStore` hands the library a `get` and a `set` over `db.global`. The one writer
is `noticeStore.set`, called only from inside the library's `O.SkinNotice`, which this file reaches
through `NS.MaybeShowSkinNotice` (itself reached from `NS.MaybeShowSkinPicker` at `OnEnable` and after
a profile switch, copy or reset, `core/AbsorbTracker.lua`). Two acts write it:

- **Live.** The first login on a raised `SKIN_NOTICE_VERSION` in which this addon is the first to ask
  claims the notice, records the version and shows the picker; when another addon claimed it first
  this session, this one records the version and shows nothing.
- **Stood down.** A disabled addon (`NS.IsStoodDown`) calls `O.SkinNotice` record-only: it records the
  version when the notice is already seen or claimed, and otherwise writes nothing and shows nothing.

In combat nothing is recorded; one tracked bus target asks again on `PLAYER_REGEN_ENABLED`. No reset
clears it: Reset All Settings is a profile reset and `db.global` is outside the profile, and nothing
in this addon calls `db:ResetDB()`. It is not traced.

### `AbsorbTrackerPerfDB`

Named non-setting state in architecture-§5's sense: recorded data written by a vendored
library. The perf capture ring is the second SavedVariables global, `{ schema, runs }`,
which savedvariables-§4 sanctions and keeps outside the AceDB tree. Each record is a capture the
library measured, so the player authors no entry's value. Its **one owner is
`core/PerfSetup.lua`**: its descriptor hands `LibKa0s-Perf-1.0` the global's name (`sv`) and sets no
`ring`, so the library default applies. Nothing in this addon's own code writes it. The one writer
is the library's `P.Save` (`libs/LibKa0s/Perf.lua`). One act reaches it: `/at perf finish`
(`SUBS.finish`). That call does three things in one pass:

- appends the run;
- trims the oldest records past the ring's size, which is the retention prune, and logs one line
  when it trims;
- discards a ring stored under an older record schema, and logs one line when it drops records.

Both drops are logged, each once per save as a single summary line, never one line per record
(debug-logging-§8/§9). The trim has been traced since `LibKa0s-Perf-1.0` minor 11.

`/at perf cancel` saves nothing. AceDB's profile reset, swap and copy never reach this global.

## What's *not* schema-driven

- **Action buttons** like Reset position. They're rendered via `Helpers.InlineButtonPair`, attached to a sub-page through `Helpers.RenderTabbedSchema`'s `afterGroup` callback. The **Reset position** + **Reset all settings** pair is `H.MasterControls`'s **second return value** — the composer hands back the hook and `settings/General.lua` wires it under the group the composer filed its rows in: `RenderTabbedSchema(ctx, "general", { [H.MASTER_GROUP] = masterTail })`. The group name *is* the hook key, which is why the literal is read off the instance rather than spelled twice. Each page's **Defaults** button (`Helpers.RestoreDefaults(pageKey, ctx)`) is likewise not a row.
- **The non-key/value verbs.** `help`, `config`, `skin`, `enable`, `disable`, `lock`, `unlock`, `toggle`, `debug`, `diagnostics`, `sim`, `perf`, `update`, `version`, `resetposition`, and `profile` live as dedicated entries in the ordered `NS.COMMANDS` table in `settings/Slash.lua` — 21 verbs in all, counting the five schema-driven ones (`list`, `get`, `set`, `reset`, `resetall`). `enable` and `disable` are the reserved pair and are **aliases** for the `enabled` row (slash-commands-§2): they write that path through `NS.SetByPath` and hold no state of their own. The table is passed **into** LibKa0s-Slash-1.0 rather than owned by it: the About page renders the same rows (via `NS.Slash:LandingRows()`, the library's formatted list), and a library that owned the table would drag the options surface into depending on it. An unknown verb prints `unknown command '<verb>'` then the help list.
- **The Profiles sub-page.** `AceDBOptions:GetOptionsTable(db)` builds its own options table; no schema rows.

## Settings reference (every schema row)

Defaults live in `defaults/Profile.lua`'s `NS.defaults.profile`. The six globals below are flat, single rows on the General page, beside the nine `skin.*` rows its Skin tab draws. The six per-unit `enabled` toggles are declared in the same file, as `skipRender` rows, but they are **drawn** in the Appearance page's band, as "Enable this unit" beside the Unit picker, and since the settings rework of 2026-12-09 (D2) **stamped** there too, in the `Unit` group, so the Appearance page's Defaults button resets them and the General page's does not (options-ui-§14's SHOULD; until then they were stamped to General under its MAY, item 020, ABS-L01). Every other setting is **per-unit**: `settings/Appearance.lua` registers the same thirty-six appearance keys, the Position block's two offsets (`position.x` / `position.y`) and the Attach block's three rows (`position.relativeTo`, `position.relPoint`, `position.point`, AT-6), six times each — once per `NS.Units.LIST` entry (`player`, `target`, `focus`, `playerheal`, `targetheal`, `focusheal`) — at the dotted path `units.<unit>.<key>`, all sharing one canonical `default` from `NS.unitDefaults` (= `defaults.profile.units.player`) except a heal-absorb bar's `barColor` and `barColorFromSkin`, which take that bar's own shipped default (AT-8). Every one of those keys but the five position rows, which are never mirrored or copied, is also in `NS.Units.APPEARANCE_KEYS`, which is what the mirror and `CopyFromPlayer` walk; `tests/test_units.lua` asserts the two agree in both directions. `/at get units.target.barWidth` reads the target bar's width; `/at get barWidth` (the pre-1.9 unqualified form) finds nothing.

**Row counts, per tab:**

| Page | Tab | Rows |
|------|-----|------|
| General | Master controls | 8 |
| General | Behavior | 2 (Performance 1, Simulator 1) |
| General | Window | 4 (the fade's three, then Tool window scale) |
| General | Skin (group `Appearance`) | 9 (all `skipRender`: the library's tab draws them) |
| Appearance | *(group `Unit`, no tab)* | 1 (`skipRender`: the band's Enable this unit box) |
| Appearance | Size and position | 8 (Size 2, Position 2, Attach 3, Layer 1) |
| Appearance | Bar | 21 (Fill 10, Background 4, Border 7) |
| Appearance | Text | 12 (Font 9, Placement 3) |

Appearance counts are **per unit** (the page renders one unit at a time behind the banner); General's are unfiltered, because that page renders with `ctx.unit` nil; it holds no per-unit row, so Behavior counts only the two rows it draws, the throttle and the step delay. The Master controls tab's two **reset buttons** are not rows and are not counted — they are the tab's closing button pair. `mirror` (the four linkable bars only: target, focus, targetheal, focusheal) is in no row either: it carries `skipRender`, so `H.RenderTabbedSchema`'s `untabbedSkipRender` (OptionsTabs minor 8) keeps its all-`skipRender` Link group off the strip and the page's chrome block draws it, as it does the `Unit` group's enable. `tests/test_schema.lua` asserts this table.

### General page (flat globals, and the per-unit enable toggles declared beside them)

| Path | Type | Default | Range / Values | Description |
|------|------|---------|----------------|-------------|
| `enabled` | bool | `true` | — | **New.** The addon-wide switch (options-ui-§15) — "turn this off without unloading it". **Not a draw gate** (slash-commands-§7): its `onChange` is `NS.SyncEnabledHold()`, which takes or releases the `disabled` hold on the lifecycle latch (`core/Lifecycle.lua`), and standing down unregisters every event, bus subscription and timer in the same turn. `NS.ShouldShowBar` reads the latch, never this value. It sits above the six per-unit flags and does **not** replace them: those are *which bars exist*, this is *whether the addon runs at all*, and §15 forbids conflating an addon-wide row with a per-instance one. Label "Enable Absorb Tracker". **Master controls** tab, order 0. |
| `visibility` | string | `"always"` | `always` / `inCombat` / `outOfCombat` / `never` | **New, and it replaced a boolean.** When the addon's display is shown at all. `showOnlyInCombat` could only ever answer two of the four, so the row's stored *type* changed — carried across by `core/Database.lua`'s **v5** step (`true` → `"inCombat"`, `false` → `"always"`, on every profile in the store). `onChange` publishes `NS.MSG.VISIBILITY` (and `REPAINT` when the change makes a bar visible). Label "General visibility". **Master controls** tab, order 10. |
| `scale` | number | `1.0` | 0.5 – 2 (step 0.05) | **New.** Addon-wide scale, applied as `bar:SetScale` in `NS.UpdateBarAppearance` — in the appearance pass rather than once at `CreateBar`, because it is a setting and a restyle has to re-apply it. Label "Master scale". **Master controls** tab, order 20. |
| `alpha` | number | `1.0` | 0 – 1 (step 0.05) | **New.** Addon-wide opacity. **Not** the per-unit `barAlpha`: this one dims all six bars, and `NS.GetBarAlpha` **multiplies** the two so all three paint sites take the product. Label "Master opacity" (compose minor 9; the stored leaf stays `alpha`). **Master controls** tab, order 30. |
| `locked` | bool | `false` | — | **The addon's one preview switch** (options-ui-§15, which exempts an addon whose unlocked view already is its preview from a Test mode row). If true, no bar is movable, the per-bar unit labels are hidden, and the bars show live data under the ordinary `visibility` / `UnitExists` rungs. If false, every bar is movable, every enabled bar paints the placeholder fill, live repaints stand down, and **rungs 3 and 4 of `NS.ShouldShowBar` are skipped**, so a target or focus bar shows with nothing targeted and under any `visibility` — the capability the removed Test mode row used to carry. `/at lock` / `/at unlock` flip this, entering combat forces it true (`OnEnterCombat`), and unlocking is refused in combat. Governs every unit. Label "Lock frame"; tooltip the composer's `lockIsPreview` sentence plus `notes.locked` ("Unlocking is refused in combat, and entering combat locks the bars again."). **Master controls** tab, order 40. **One write bypasses `NS.SetByPath`**: when a profile switch lands while the skin picker's preview holds the bars unlocked, `previewFor`'s `move` in `core/SkinSetup.lua` puts back the lock of the profile the picker opened on by writing `db.sv.profiles[<home>].locked` raw, because the seam addresses only the active profile; ratified as the `architecture-§5` row in [ARCHITECTURE.md → Documented deviations](./ARCHITECTURE.md#documented-deviations). |
| `state.debugConsole` | bool | *(none)* | — | **New as a row**, and `sessionOnly` — the value is the console *window's* visibility, answered by `NS.DebugLog:ConsoleCheckbox()` as the row's own `get` / `set` (stamped by `settings/General.lua`), never by `db.profile`. It was a bespoke `SessionCheckbox` injected via `pairWith`; being a row is what lets `/at get state.debugConsole` and `/at set state.debugConsole true` reach it. Carries no `default`: there is nothing for a reset to restore a window's visibility *to*. Label "Debug console". **Master controls** tab, order 50. |
| `state.sim` | bool | `false` | — | **New (R6-SIM, `OptionsCompose` minor 19)**, and `sessionOnly`: the Sim mode box, whether the step window is shown or the simulation runs (R7-SIM). The composer's row, fed `isSimMode = NS.IsSimMode` / `toggleSim = NS.ToggleSimMode`, the launcher descriptor's own pair; its `get` is `NS.IsSimMode()`, and its `set(v)` calls `NS.ToggleSimMode()` only when `v` differs: from off the bare `/at sim` (the window opens idle, so the box stays ticked), from on a stop of a running sim and the window closed. Nothing is stored. Its `default` is false, so Reset all settings stops a running sim and never starts one. `onChange` a declared no-op. Label "Sim mode", beside Lock frame (no Test mode row). **Master controls** tab. |
| `units.<unit>.enabled` | bool | `true` (player, target, focus) / `false` (playerheal, targetheal, focusheal) | — | Track and display absorbs for that unit — *which bars exist*, as distinct from the addon-wide `enabled` above it. One row per `NS.Units.LIST` entry, labeled "Enable this unit" (options-ui-§21), with a tooltip written per unit (the player's says the bar shows the absorbs "on you"; target and focus add that the unit must exist), orders 10 to 60, stamped to page `appearance` in the **Unit** group with `skipRender` and no `subgroup` (settings rework 2026-12-09, D2; until then General's Behavior group): `settings/UnitPanel.lua` draws the picked unit's in the Appearance band, writing through `NS.SetByPath`, and Appearance's Defaults resets them; `untabbedSkipRender` keeps the group off the strip. Declared in `settings/General.lua`, but General holds no unit-scoped row: `alwaysPerUnit = true`, so they stay honored — and free of the `/at get` "(mirrored)" note — even while that unit mirrors the player. Target and focus additionally need `UnitExists` before the bar appears. |
| `skin.source` | string | `"ka0s"` | `ka0s` / `eui` | Where this addon's look comes from: a Ka0s skin, or EllesmereUI's (skinning-§5). `onChange` applies only this half (`NS.ApplySkinChoice(v, nil)`); a write from the Skin tab is a no-op because the tab called `Skin:SetChoice` first. **Skin** tab, `skipRender`, order 10. |
| `skin.skin` | string | `NS.DEFAULT_SKIN`: `"forever"` on WoW Forever, `"ka0s"` on Retail (LibKa0s v1.94.0, skinning-§2) | every registered skin's key (`NS.SKIN_OPTIONS`, Ka0s Default first) | The Ka0s skin this addon wears; `/at set skin.skin <key>` refuses an unregistered key. `onChange` `NS.ApplySkinChoice(nil, v)`. **Skin** tab, `skipRender`, order 20. |
| `skin.ignorePanel` | bool | `true` | — | The Scope's first exception: keep this addon's settings pages in the client's own look while the rest wears the skin. On for a new profile, so the pages look as they did before skins. `onChange` `NS.ApplySkinIgnore(v, nil)`. **Skin** tab, `skipRender`, order 30. |
| `skin.ignoreFonts` | bool | `false` | — | The Scope's second exception: every font keeps the face the addon set, the HUD bars' number included (it draws the unit's stored **Font** over the skin's `hud.font` and a font override; the library enforces it, LibKa0s v1.81.0); the skin still colors the text. `onChange` `NS.ApplySkinIgnore(nil, v)`. **Skin** tab, `skipRender`, order 40. |
| `skin.font` | string | `""` | any LSM font key; `""` the skin's own | The Font override: a face over the skin's own (LibKa0s-Skin-1.0 minor 6). Free text (`EditBox`) on the row, not a closed list, because a media pack may register its keys after this file loads; the Skin tab and the skin picker draw it as a `Ka0sMedia_Font` picker. `onChange` `NS.ApplySkinOverride(v, nil)`. **Skin** tab, `skipRender`, order 50. |
| `skin.texture` | string | `""` | any LSM statusbar key; `""` the skin's own | The texture override, the same shape (a `Ka0sMedia_Statusbar` picker on the tab); it reaches the bars through `bar.texture` while their companion is on. `onChange` `NS.ApplySkinOverride(nil, v)`. **Skin** tab, `skipRender`, order 60. |
| `skin.outline` | string | `"hud"` | `all` / `hud` / `off` (`NS.SKIN_OUTLINE_OPTIONS`, the library's `OUTLINE_MODES` order) | The Font outline (LibKa0s v1.82.0, Skin minor 9, ruling D-06): the skin outlines all of this addon's text, its HUD text only, or none; every Font flags row left on **From skin** resolves through it, and Ignore fonts wins. The default moved from `"all"` with LibKa0s v1.83.0 (the library's `OUTLINE_DEFAULT`, ruling D-10), with no migration: a stored choice stays. The Skin tab calls `Skin:SetOutline` first and hands the mode to `NS.WriteSkinChoice` as `media.outline`; `onChange` `NS.ApplySkinOutline(v)`, so `/at set skin.outline off` applies live. Applied at load and on every profile event with the pair, the Scope and the overrides. **Skin** tab, `skipRender`, order 65. |
| `skin.fullSkinReset` | bool | `false` | — | This profile has been through the v8 step onto the skin (`NS.ResetProfileToSkin`). Set by the step; drawn by nothing, left out of a reset's row count, and `resetExempt`, so a General Defaults press cannot run the step again over companions the player turned off. |
| `skin.pickerSeen` | bool | `false` | — | The first-run skin picker was closed on this profile. Set once by the picker's `onClose`, through `NS.SetByPath`; drawn by nothing; a reset puts it back to false, so a new or reset profile sees the picker again (the owner's O3). Its `onChange` is a declared no-op. **Skin** tab, `skipRender`, order 70. |
| `throttleWindow` | number | `0.1` | 0.05 – 1 s (step 0.05) | Fastest any bar repaints during a burst of changes, via `NS.RequestRepaint`'s trailing-edge one-shot AceTimer. Label "Bar update interval (seconds)". Display hint `"%.2f sec"`. **Behavior** tab, subgroup `Performance` (settings rework 2026-12-09: options-ui-§7 lets only a leading master switch sit unheaded), order 40 — the first of the two rows that tab draws (the second is `sim.stepDelay`, under its Simulator heading): XC-23 sends an addon-wide performance knob to a General tab named Behavior (item 020, ABS-L-new1). |
| `sim.stepDelay` | number | `1` | 0.5 - 10 s (step 0.5) | The seconds `/at sim` waits between two steps while the stepper plays; read at each step (`SimHost.DelayAfter`), so a change lands on the next, and the scripted wait of a step is only the fallback. Label "Simulation step delay (seconds)". **Behavior** tab, *Simulator* subgroup, order 50 (SG-AT-1). |
| `general.fade` | bool | `true` | — | The fade (LibKa0s#98, FF-2): the six bars and the library's windows (debug console, copy window, perf panel, sim step panel) fade in on show and out on hide; off shows and hides them at once. The library's row (`H.FadeRows`), label "Fade windows and displays". Read by the library at every show and hide through the getter `modules/Display.lua` registers, so the `onChange` is a declared no-op. **Window** tab, order 10. |
| `general.fadeIn` | number | `0.2` | 0 - 1 s (step 0.05) | How long a fade-in takes; 0 shows at once. Label "Fade-in duration (s)", grayed while `general.fade` is off. **Window** tab, order 20. |
| `general.fadeOut` | number | `0.2` | 0 - 1 s (step 0.05) | How long a fade-out takes; 0 hides at once. Label "Fade-out duration (s)", grayed while `general.fade` is off. **Window** tab, order 30. |
| `general.toolScale` | number | `1` | 0.5 - 2 (step 0.05) | Tool window scale (LibKa0s#167): the size of the library's own windows for this addon (debug console, copy, performance, simulation step panel, skin picker), separate from Master scale (`scale`). Read through the same `modules/Display.lua` getter; the library's own `onChange` resizes the open windows at once, each around its center. Never grayed. **Window** tab, order 40. |

### Appearance page (per-unit, path = `units.<unit>.<key>`)

| Key | Type | Default | Range / Values | Description |
|-----|------|---------|----------------|-------------|
| `mirror` | bool | `false` (target, focus, targetheal, focusheal only — player and playerheal have no row, they are the mirror sources; unlinked for a new profile since ATF-02) | — | Live-mirror every appearance key from the player. `alwaysPerUnit = true`, `skipRender = true` — not drawn by `RenderRows`; `Helpers.RenderUnitPanel` draws it as the band's "Link to Player" checkbox instead, with this row's label and tooltip. It carries `group = "Link"` because options-ui-§13 wants every row attributable to a section, and draws no tab because `H.RenderTabbedSchema`'s `untabbedSkipRender` (OptionsTabs minor 8) keeps the all-`skipRender` Link group off the strip. |
| `barWidth` | number | `200` | 50 – 500 px | Bar width. Label "Bar width (px)". Hint `"%d px"`. **Size and position** tab, *Size* subsection. |
| `barHeight` | number | `20` | 10 – 100 px | Bar height. Label "Bar height (px)". Hint `"%d px"`. **Size and position** tab, *Size* subsection. |
| `barTexture` | string | `"Ka0s Default"` | LSM `statusbar` catalog | Status-bar fill texture. `dialogControl = "Ka0sMedia_Statusbar"`, `startsLine`. Not read while `barTextureFromSkin` is on. Composed by `H.BarGroup`. **Bar** tab, *Fill* subsection. |
| `barAlpha` | number | `1.0` | 0 – 1 (step 0.05) | Opacity of the whole frame — fill, background, border and text together, which is what makes it a different question from the three swatches' alpha channels. Promoted out of `modules/Display.lua`, where it was the literal `1` passed to `bar:SetAlpha` at two paint sites; the default IS that 1. The floor moved from 0.1 to 0 with the canonical bar block (options-ui-§16). `NS.GetBarAlpha` clamps it — the stored value comes from SavedVariables — and multiplies it by the addon-wide `alpha`. Composed by `H.BarGroup`, label "Bar opacity"; its tooltip is the host's through the composer's `tooltips` seam (compose minor 10), because the canonical words describe only the fill. **Bar** tab, *Fill* subsection. |
| `barColor` | color | `{r=0.4, g=0.7, b=1.0, a=0.8}` | 0 – 1 each | Bar-fill color. `hasAlpha = true`, `startsLine = true`, `classColorSource = "unit"`. Stays live under either class-color mode. Composed by `H.BarGroup`. **Bar** tab, *Fill* subsection. |
| `useClassColorBar` | bool | `false` | — | When true, bar fill uses **the bar's own unit's** class color, keeping `barColor`'s alpha. Label "Use class color". Composed by `H.BarGroup`. **Bar** tab, *Fill* subsection. |
| `barTextureFromSkin` | bool | `true` | — | **New.** Draw this bar's fill **and** background in the skin's `bar.texture` (the Skin tab's texture override included). While on, *Bar texture* and *Background texture* are disabled and show the skin's; the stored picks are kept. The composer's `fromSkin` companion, label "Use the skin's texture", on a line of its own; default on (rollout X3), and set back on once by the v6 step (O2). **Bar** tab, *Fill* subsection. |
| `bgTexture` | string | `"Ka0s Default"` | LSM `statusbar` catalog | Bar-background texture. `dialogControl = "Ka0sMedia_Statusbar"`. This addon's own row rather than a composed one: the Background subsection is **not** a bar group (options-ui-§16), but this backdrop genuinely has a fill texture — `modules/Display.lua` sets `backdropInfo.bgFile` from it — so the control is wired to something rather than invented to fill a heading out. Not read while `barTextureFromSkin` is on: the skin has no background-texture token, so the fill's governs both (`disabledIf` plus `skinValue`). Label "Background texture". **Bar** tab, *Background* subsection. |
| `bgColor` | color | `{r=0.2, g=0.2, b=0.2, a=0.8}` | 0 – 1 each | Background color. `hasAlpha = true`, `startsLine = true`, `classColorSource = "unit"`. Composed by `H.ColorPair`. **Bar** tab, *Background* subsection. |
| `useClassColorBg` | bool | `false` | — | When true, background uses a **darkened** class-color variant of the bar's own unit's class, keeping `bgColor`'s alpha. The darkened palette is `core/Data.lua`'s own and is the one surface options-ui-§17 exempts from the shared resolver: a darkened per-class set is a different set of hues, not the class color times a constant. Label "Use class color". Composed by `H.ColorPair`. **Bar** tab, *Background* subsection. |
| `border` | string | `"None"` | LSM `border` catalog | Border style. `dialogControl = "Ka0sMedia_Border"`, `startsLine`. Composed by `H.BorderGroup` with `keys = { borderStyle = "border" }` — the composer's canonical leaf is `borderStyle`, and `keys` is what keeps the stored path where every profile on disk already has it. Label "Border style". **Bar** tab, *Border* subsection. |
| `borderSize` | number | `12` | 0 – 16 px | Border thickness. The range is the canonical block's (options-ui-§16); it was 1 – 32. Not read while `borderFromSkin` is on: the skin's `bar.borderSize` is drawn instead (`disabledIf` plus `skinValue`), so a skin's thin or absent edge never sits on a 12 px inset. Label "Border thickness (px)". Composed by `H.BorderGroup`. **Bar** tab, *Border* subsection. |
| `borderColor` | color | `{r=0.5, g=0.5, b=0.5, a=1.0}` | 0 – 1 each | Border color. `hasAlpha = true`, `startsLine = true`, `classColorSource = "unit"`. Composed by `H.BorderGroup`. **Bar** tab, *Border* subsection. |
| `useClassColorBorder` | bool | `false` | — | When true, border uses the bar's own unit's class color, keeping `borderColor`'s alpha. Label "Use class color". Composed by `H.BorderGroup`. **Bar** tab, *Border* subsection. |
| `borderFromSkin` | bool | `true` | — | **New.** Draw the skin's `bar.borderStyle` and `bar.borderSize` where the skin states a real style; then *Border style* and *Border thickness (px)* are disabled and show the skin's. Under a skin's `None` the stored style and thickness draw and both rows stay live (LibKa0s v1.85.0). The color has its own companion. The composer's `fromSkin` companion, stored beside its picker (`border` + `FromSkin`) and defaulted through the canonical leaf (`borderStyleFromSkin`); label "Use the skin's border". Default on (X3), set back on once by v6 (O2). **Bar** tab, *Border* subsection. |
| `font` | string | `"Ka0s Prototype"` | LSM `font` catalog | Font face. `dialogControl = "Ka0sMedia_Font"`, `startsLine`. Label "Font". Composed by `H.FontGroup`. **Text** tab. |
| `fontSize` | number | `12` | 6 – 32 pt | Font size. While *Use the skin's font* is on (and Ignore fonts off) the value text draws `S.HudFontSize(stored)` (`NS.GetFontSize`, LibKa0s v1.82.0, ruling D-09): the stored size times the skin's HUD size over Ka0s Default's (Obsidian draws a stored 12 at 13), so the number is as wide in every skin; the stored value is never rewritten. Off, it draws as stored. Composed by `H.FontGroup`. **Text** tab. |
| `fontColor` | color | `{r=1.0, g=1.0, b=1.0, a=1.0}` | 0 – 1 each | Color of the absorb amount. The text had no color row at all until the Text tab gained one: the FontString was created without one and drew at a bare FontString's own default, opaque white — which is exactly what ships here, so nothing moves on an untouched install. `hasAlpha = true`, `startsLine = true`, `classColorSource = "unit"`. Composed by `H.FontGroup`. **Text** tab. |
| `useClassColorText` | bool | `false` | — | When true, the absorb amount uses the bar's own unit's class color, keeping `fontColor`'s alpha. The composer's canonical leaf is `useClassColorFont`; `keys` keeps the stored path this addon has always used. Label "Use class color". Composed by `H.FontGroup`. **Text** tab. |
| `fontFlags` | string | `"@skin"` | `@skin` (From skin) / `""` / `OUTLINE` / `THICKOUTLINE` / `MONOCHROME` / `OUTLINE, MONOCHROME` | Font outline and monochrome flags. **From skin** (`"@skin"`, LibKa0s v1.82.0's `flagsFromSkin`, ruling D-07) leads the list and is the default: the value text draws `S.FontFlags(stored)` (`NS.GetFontFlags`), OUTLINE under the Skin tab's Font outline All text or HUD text only, none under Off; any other value draws as picked. It was `"OUTLINE"`; the v7 step moves a stored `OUTLINE` to From skin. `select` widget with explicit `sorting`, both from `H.FONT_FLAGS` / `H.FONT_FLAGS_SORT`. The value set is the collection's now rather than this file's, which drops the two combinations this addon alone offered (`MONOCHROME, OUTLINE` and `MONOCHROME, THICKOUTLINE`); a profile still holding one renders exactly as before — `SetFont` takes the string either way — but the dropdown no longer offers it. Label "Font flags", where it was "Font Outline". Composed by `H.FontGroup`. **Text** tab. |
| `fontFromSkin` | bool | `true` | — | **New.** Draw the absorb amount in the skin's `hud.font` (the Skin tab's font override included), unless **Ignore fonts** is on, when the stored *Font* draws. The face only: the size and flags have their own rules, and the color and shadow their own companions. While on, *Font* is disabled and shows the skin's. The composer's `fromSkin` companion, label "Use the skin's font"; default on (X3), set back on once by v6 (O2). **Text** tab. |
| `fontShadow` | bool | `false` | — | **New.** A soft shadow behind the absorb amount, for legibility over bright art — the sixth row of the canonical font block (options-ui-§16), which this addon lacked. Honored in `NS.UpdateBarAppearance` beside the face, on the bar's font object (a 12.0.7 client draws no other shadow) and only while `fontShadowFromSkin` is off or fonts are ignored: on writes `SetShadowColor(0,0,0,1)` + `SetShadowOffset(1,-1)`, off **clears** both rather than skipping the call, so turning it back off works. Composed by `H.FontGroup`. **Text** tab. |
| `barColorFromSkin` | bool | `true` | — | Draw the fill in `at.barFill` (this addon's blue under Ka0s Default, `bar.fill` elsewhere). `barColor` is not read while this is on; a class color comes first. Label "Use the skin's color". An `extra` row of `H.BarGroup`. |
| `bgColorFromSkin` | bool | `true` | — | The same for the background, `at.barBg` (`bar.bg`). An `extra` row of `H.ColorPair`. |
| `borderColorFromSkin` | bool | `true` | — | The same for the border, `at.barBorder` (`bar.border`). An `extra` row of `H.BorderGroup`. |
| `borderOffset` | number | `0` | -10 – 20 px | How far the border sits from the bar's edge (AT-3, issue #3): positive draws it outside the bar, negative inside, over the fill; 0 is the edge it always drew on. The range is `C.MIN_BORDER_OFFSET` .. `C.MAX_BORDER_OFFSET`; `NS.GetBorderOffset` rounds and clamps what is stored, and inward also stops a pixel short of the bar's middle, so a short bar never inverts the border's rect. `NS.PlaceBarBorder` grows the border frame by it on every side and grows the bar's clamp rect with an outward offset; the drag handle measures the border while it sits outside the bar. Not governed by *Use the skin's border*: no skin states an offset. Mirrored by **Link to Player**. Label "Border offset (px)". The last `extra` row of `H.BorderGroup`, after its mandated rows (options-ui-§16). **Bar** tab, *Border* subsection. |
| `fillDirection` | string | `"LTR"` | `"LTR"`, `"RTL"` | Which edge the absorb fill grows from (AT-4, issue #4): `"LTR"`, left to right, the fill the bars always drew, or `"RTL"`, right to left. An `extra` under *Bar* > **Fill**, before the Bar maximum rows, labeled Fill direction (Left to right / Right to left). `NS.GetFillDirection` reads anything but `"RTL"` as `"LTR"`; the appearance pass, `NS.CreateBar` and the unlocked placeholder apply it with `SetReverseFill`. |
| `barMaxMode` | string | `"health"` | `"health"`, `"custom"`, `"percent"` (`C.BAR_MAX_MODES`) | What a full bar means (AT-15, issue #15): `"health"`, the unit's max health, the scale the bars always drew; `"custom"`, `barMaxValue`; or `"percent"`, `barMaxPercent` of the unit's max health. Under percent, while the client answers max health as a secret (Retail restricted content), the bar uses the max health itself: a secret cannot be multiplied (the owner's ruling of 2026-12-13). `NS.GetBarMaxMode` reads anything else as `"health"`, so no profile needs a migration; `NS.ResolveBarMax` answers the scale for the live paint, the debug hold (which keeps its 100K floor on `"health"`) and the sim. `OnMaxHealthChanged` publishes no repaint for a unit on `"custom"`. Labeled Bar maximum (Max health / Custom value / Percentage of max health), `startsLine`, an `extra` of `H.BarGroup` after Fill direction. Mirrored by **Link to Player**. |
| `barMaxValue` | number | `100000` | 1 – 10,000,000 | The Custom maximum (AT-15): the absorb amount that fills the bar. `NS.GetBarMaxValue` rounds and clamps to `C.MIN_BAR_MAX_VALUE` .. `C.MAX_BAR_MAX_VALUE`, so 0 never reaches `SetMinMaxValues`. Labeled Custom maximum, shown only while Bar maximum is Custom value (`shownWhen`, options-ui-§22). |
| `barMaxPercent` | number | `50` | 1 – 100 % | The share of max health that fills the bar (AT-15). `NS.GetBarMaxPercent` rounds and clamps to `C.MIN_BAR_MAX_PERCENT` .. `C.MAX_BAR_MAX_PERCENT`; the scale is rounded and never below 1. Labeled Share of max health (%), shown only while Bar maximum is Percentage of max health (`shownWhen`). |
| `textPosition` | string | `"INSIDE_CENTER"` | `INSIDE_LEFT`, `INSIDE_CENTER`, `INSIDE_RIGHT`, `OUTSIDE_LEFT`, `OUTSIDE_RIGHT`, `ABOVE`, `BELOW`, `HIDDEN` (`C.TEXT_POSITIONS`) | Where the absorb amount sits (AT-2, issue #2): inside the bar, left, center (the default, where it always drew) or right; outside it, left or right of the bar, above or below it; or hidden. Labeled Text position, on the **Text** tab's *Placement* subsection (settings review 2026-12-30, D-4), after the font block, a hand-written row, `startsLine`. `NS.GetTextPosition` reads anything else as `INSIDE_CENTER`; `NS.PlaceValueText` (modules/Bar.lua) draws it at creation and on every appearance pass: inside, the text spans the bar and is justified (SF-AT-1's shape); above and below span the outer frame (`NS.BarOuterFrame`), centered; left and right outside are a sized `C.TEXT_OUTSIDE_WIDTH` box off its side, justified toward the bar; Hidden hides `bar.overlay`. |
| `textOffsetX` | number | `0` | -100 – 100 px | How far the absorb amount moves right of its Text position (AT-2); left is negative. Labeled Text X offset (px), `startsLine`, under *Placement*. `NS.GetTextOffset` clamps to `C.MIN_TEXT_OFFSET` .. `C.MAX_TEXT_OFFSET` and rounds. Grayed (`disabledIf`, a predicate) while Text position is Hidden. |
| `textOffsetY` | number | `0` | -100 – 100 px | The same upward (AT-2); down is negative. Labeled Text Y offset (px), paired beside the X offset. |
| `fontColorFromSkin` | bool | `true` | — | The same for the absorb amount, `hud.text` (`S.HudTextColor`). An `extra` row of `H.FontGroup`. |
| `fontShadowFromSkin` | bool | `true` | — | Draw the absorb amount's shadow from `S.HudShadow`: none under Ka0s Default. `fontShadow` is not read while this is on, unless **Ignore fonts** is on, and the composer grays its row meanwhile (OptionsCompose minor 20, LibKa0s v1.108.0). Label "Use the skin's shadow". An `extra` row of `H.FontGroup`. |
| `strata` | string | `"MEDIUM"` | `BACKGROUND`, `LOW`, `MEDIUM`, `HIGH` | The bar's frame strata (AT-9, issue #9; frame-layering-§1): the layer it draws in, set on the bar's root by every appearance pass before the levels are re-based. The values are `LAYERS.STRATA_CHOICES`; the default is `LAYERS.STRATA.HUD`, what the bars always drew at, and `NS.GetBarStrata` answers it for anything else stored. `/at set` refuses a value outside the four. Mirrored by **Link to Player** like every appearance key. Label "Frame strata"; its tooltip is one host sentence then the library's `H.StrataTooltip(values)`, with the default last. Hand-written. **Size and position** tab, *Layer* subsection. |
| `position` | table | `nil` | — | Saved bar position `{ point, relPoint, x, y, relativeTo }`, per unit; `relativeTo` is the global name of the frame the bar is attached to (AT-6), absent on the screen. **Not** a schema row as a whole — its leaves are the Position block's `position.x` / `position.y` rows and the Attach block's `position.relativeTo` / `position.relPoint` / `position.point` rows (each with its own get and set over the table), and it is read/written via `NS.Units.Position` / `NS.Units.SetPosition`, never mirrored even when the rest of the unit's appearance is. It is architecture-§5 **named non-setting state** (geometry only a drag determines): its owner, `core/Units.lua`, and every writer (the bar's drag-stop, and `Helpers.ResetAllPositions` behind `/at resetposition` and the Reset Position button) are named under [Named non-setting state](#named-non-setting-state), so it needs no register row. Listed here for completeness. |

## See also

- [settings-panel.md](./settings-panel.md) — how the schema-built pages get registered with Blizzard's Settings UI.
- [data-flow.md](./data-flow.md) — the `SetByPath → onChange → UpdateBarAppearance` path.
- [common-tasks.md](./common-tasks.md#add-a-new-setting-general-page--a-flat-unit-agnostic-global) — recipe for adding a new schema row.
