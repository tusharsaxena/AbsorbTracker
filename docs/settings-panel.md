# Settings panel

How the addon registers its multi-page Blizzard Settings UI. The schema-driven content of each page is documented in [schema.md](./schema.md); this doc is about the *registration shell* — `LibKa0s-Options-1.0`, the three `settings/*.lua` files that wire the addon into it, and the per-page `settings/<page>.lua` declarations.

## Source layout

**The shell is not this addon's code any more.** `LibKa0s-Options-1.0` — the vendored `Options*.lua` files, one major; the table names the ones this page leans on — owns the canvas panel factory, the unified header, the page registry, the widget makers, the chrome band, the schema composers and the two-column flow engine, plus the always-visible scrollbar patch. What stays here is the part that is ours: where a value lives, which rows belong to which page, what a color looks like on disk, and the two pieces that did not generalize.

| File | Role |
|------|------|
| `libs/LibKa0s/Options.lua` | The shell. `CreatePanel` / `EnsureDefaultsButton` / `EnsureScroll` / `ClearScroll` / `RestoreDefaults` / `RestoreAllDefaults` / `RefreshAllPanels` / `LSMValues` / `RegisterOptionsPage` / `CreateOptionsPanel` / `OpenOptionsPanel`, the private page queue and panel registry, and `lib.LAYOUT` (every metric from `PADDING_X` to `BUTTON_PAIR_REL`). |
| `libs/LibKa0s/OptionsWidgets.lua` | `RenderField` (dispatches by `row.type`) + the five widget makers (CheckBox / Slider / Dropdown / EditBox / ColorPicker) + `Section` / `AddSpacer` / `AttachTooltip` / `InlineButtonPair` / `SessionCheckbox`. |
| `libs/LibKa0s/OptionsFlow.lua` / `OptionsTabbed.lua` | The two-column flow engine and the tabbed page, peeled from `OptionsWidgets.lua` and `OptionsTabs.lua` at LibKa0s v1.84.0. Same members on the same instance. `OptionsFlow.lua` holds `RenderRows` (two-column layout over an explicit row list, skipping `skipRender` rows) and the thin `RenderSchema(ctx, pageKey, ...)` wrapper; the live `RenderTabbedSchema` is in `OptionsTabbed.lua`, which replaces the untabbed fallback `OptionsFlow.lua` keeps. Its parts, `TabStrip` / `PageBanner` / `PageHeader` (the chrome band, options-ui-§13/§14), stay in `OptionsTabs.lua`, and `SetChromeHeight` is in `Options.lua`. |
| `libs/LibKa0s/OptionsCompose.lua` | The schema composers (options-ui-§15/§16/§17): `MasterControls` / `BarGroup` / `BorderGroup` / `FontGroup` / `ColorPair`, plus `FONT_FLAGS` / `FONT_FLAGS_SORT`, `VISIBILITY_SORT`, `MASTER_GROUP` and `CLASS_COLOR_NOTE`. Pure functions returning arrays of ordinary schema rows — they create no widget and read no state. |
| `libs/LibKa0s/OptionsScroll.lua` | `PatchAlwaysShowScrollbar` — the always-visible scrollbar override. |
| `libs/LibKa0s/OptionsSaveBox.lua` | The save box (LibKa0s v1.151.0, options-ui-§36): `SaveBox` / `SaveBoxState` / `DropSaveDrafts`, what an `EditBox` row draws. |
| `libs/LibKa0s/OptionsAppearance.lua` / `OptionsSkinPicker.lua` | The **Skin** tab (`AppearanceTab`, keyed `Appearance`, labeled *Skin*) and the skin picker (`SkinPicker` / `SkinVerb` / `HideSkinPicker`), both drawn for an owner the `LibKa0s-Skin-1.0` seam registered (`core/SkinSetup.lua`). See [The Skin tab and the first-run picker](#the-skin-tab-and-the-first-run-picker). |
| `libs/LibKa0s/OptionsMedia.lua` | The media pickers (LibKa0s v1.83.0): AceGUI types `Ka0sMedia_Font`, `_Statusbar`, `_Border`, `_Background` and `_Sound`, drawing each entry in its face or beside its swatch or play button. See [LSM swatch dropdowns](#lsm-swatch-dropdowns). |
| `settings/OptionsSetup.lua` | The descriptor, and the degradation stub. Holds the brand string as a file-scope `PARENT_TITLE` local (read from `NS.Constants.BRAND`, not a second literal) passed in as `descriptor.parentTitle` (there is no `NS.PARENT_TITLE`), builds `NS.Helpers = lib:New(descriptor)`, and publishes the four thin wrappers `NS.RegisterOptionsPage` / `NS.CreateOptionsPanel` / `NS.OpenOptionsPanel` / `NS.RefreshOptionsPanel`. |
| `settings/UnitPanel.lua` | The two pieces that did not generalize: `Helpers.RenderUnitPanel(ctx, pageKey)` (the Appearance page's one chrome block — Unit picker + the two mirror controls — and its tab strip, full rebuild per call) and `Helpers.ResetAllPositions()` / `Helpers.ResetUnitPosition(unit)` (every bar's position, or the edited one's, back to the stacked default through the Position rows), plus `NS.UnitPickerState()` for the diagnostics report (ATF-01). |
| `settings/About.lua` | `Helpers.BuildMainContent` — the top-level "Ka0s Absorb Tracker" page as a spec, drawn by the library's `BuildLandingPage` (logo + Notes + slash command list). |

`NS.Helpers` **is** the library instance, not a table decorated from a copy of it. `settings/UnitPanel.lua` and `settings/About.lua` begin with `local _, NS = ...` then `local Helpers = NS.Helpers` and hang their members on that same table, so a page file calls `H.RenderUnitPanel` and `H.RenderSchema` without knowing or caring which side owns which. That identity is deliberate twice over: decoration only works because the library's own members live on the table being decorated, and a test that swaps a member out to spy on it (`tests/test_panelpages.lua` does exactly that with `ResetAllPositions`) is swapping the one the library's own callers see.

TOC order under `# Settings` is `settings/Schema.lua` → `Slash.lua` → `OptionsSetup.lua` → `UnitPanel.lua` → `About.lua` → `General` / `Appearance` / `Profiles`. `OptionsSetup.lua` must load before every page file, because those call `NS.Helpers.LSMValues` inside schema-row literals at **file load** — see [the degradation stub](#the-degradation-stub) below.

### The descriptor

`settings/OptionsSetup.lua` hands the library one table of callbacks. The library never learns a settings path, a page name or a database:

| Field | What this addon supplies |
|------|------|
| `parentTitle` / `mainPanelName` | `NS.Constants.BRAND` (`"Ka0s Absorb Tracker"`) and `"AbsorbTrackerMainPanel"`. |
| `addonName` | The folder name, from the first vararg. The library builds its IdList help-mark art path from it (LibKa0s#42); latent here, since no page draws an id list. |
| `print` / `debug` | `NS.Print` (cyan `[AT]` prefix) and `NS.Debug`. |
| `get` / `set` / `applyDefault` | `NS.GetSetting` / `NS.SetByPath` / `NS.ApplyDefault` — so a panel write takes exactly the path a `/at set` takes. |
| `rowsForPage(pageKey, filter)` / `allRows` | `NS.SchemaForPage` and `NS.Schema`. `filter` is `ctx.unit`, passed through uninterpreted — that is what makes a per-unit page render only the selected unit's rows while General (`ctx.unit` nil) gets every unit's. |
| `skipRestoreAll` | Skips `row.page == "profiles"` (those rows are AceDBOptions-supplied and resetting them would delete user data) **and** every profile-backed row, leaving the walk only the `sessionOnly` rows a profile reset cannot reach. |
| `resetProfile` | `db:ResetProfile()` — Reset All Settings **is** a profile reset (options-ui-§12), so the library empties the active profile rather than writing each row's default back. Saved positions live in the profile and come back with it, which is why `Helpers.ResetAllPositions` is no longer on this path. |
| `profilesPage` | `true` — this addon ships the AceDBOptions Profiles page, so the Master controls tab's *Reset all settings* tooltip reads *"Reset the current profile to its defaults — the same thing Profiles → Reset Profile does. Your other profiles are not affected."* (options-ui-§12). LibKa0s-Options-1.0 minor 18; it changes that tooltip and nothing else. |
| `scheduleTimer` | `NS.addon:ScheduleTimer` (Ka0s standard library-stack-§1, not a raw `C_Timer`), backing the color picker's 50 ms drag throttle. The library takes it as a descriptor field because embedding AceTimer would be its second dependency-budget breach. |
| `getLSM` / `validate` | `NS.GetLSM` and `NS.ValidateSchema`. |
| `onAceGUI` | `function(AceGUI) NS.AceGUI = AceGUI end` — see below. |
| `buildMain` | Forwards to `NS.Helpers.BuildMainContent`, resolved at call time because `settings/About.lua` loads *after* `OptionsSetup.lua`. |
| `colorDecode` / `colorEncode` | The `{r=, g=, b=, a=}` named-key shape `core/Data.lua`'s color resolvers read. Written out rather than left to the library's identical default, because the shape is a real contract with the rest of the addon and a silent default is a poor place for it to live. |

### The `NS.AceGUI` upvalue

The library resolves AceGUI through LibStub — once at `:New`, again in `CreateOptionsPanel` — and pushes the result out through the descriptor's `onAceGUI` hook, which this addon stores as `NS.AceGUI`. `settings/UnitPanel.lua` and `settings/About.lua` read that stashed field rather than re-`LibStub`-ing on each call. Because the hook fires inside `CreateOptionsPanel` before any page builder runs, the field is always populated by the time a builder or refresher touches it. If AceGUI is absent, `CreateOptionsPanel` prints `lib.STRINGS.NO_ACEGUI` and returns; `RenderUnitPanel` independently bails on a nil `NS.AceGUI`.

### The degradation stub

If `libs/LibKa0s/` is absent, `settings/OptionsSetup.lua` returns early with a hand-built `NS.Helpers`. **It is load-completing, not member-answering** — and that breaks the pattern every other setup file in this addon follows, on purpose.

`core/CoreSetup.lua` and `core/DebugLogSetup.lua` degrade to a table that answers each member with an honest "not installed" line. That calculus does not survive contact with this one, and the reason is not importance — it is *when* the missing code is reached. `settings/Appearance.lua` evaluates `NS.Helpers.LSMValues("statusbar")` inside a schema-row literal, at **file load**. With `LSMValues` nil that is `attempt to call field 'LSMValues' (a nil value)`, so `settings/Appearance.lua` never finishes loading, so `NS.RegisterSchemaRows` never runs for the appearance page, so most of `NS.Schema` is missing — and `/at list`, `/at set units.player.barWidth`, `/at reset` and the profile defaults all break with it. The addon would not degrade; it would half-load, and nothing would say so.

So the stub publishes every member a page file touches at load time. Measured, one member at a time, by whether the page files still finish loading over a library-absent load, that set is **six**: `LSMValues`, plus the five schema **composers** — `ColorPair`, `FontGroup`, `BorderGroup`, `BarGroup` and `MasterControls` — which `settings/General.lua` and `settings/Appearance.lua` call inside `NS.RegisterSchemaRows`, again at file load. `RestoreAllDefaults` (the `StaticPopup` body in `settings/General.lua`, a table literal evaluated at load) is kept anyway because the call it answers is a recovery path — `/at resetall` for a user whose panel will not open.

The stub's composers are **hollow**: each answers `{}` (`MasterControls` answers `{}` plus a no-op afterGroup tail, so `settings/General.lua`'s two-value call still gets a callable), per options-ui-§1 and anti-pattern #73. The rows a composer emits are the library's, and a host copy of them is a copy however little of the row it reproduces. What a library-less session loses is what it has lost anyway, the panel and the schema CLI (`settings/Slash.lua`'s own stub answers every schema verb with "unavailable"). The two composed paths a host verb still writes, `enabled` and `locked`, reach the store through `settings/Schema.lua`'s `WRITE_THROUGH` list, whose announce dispatches the host's own reaction ([schema.md](./schema.md), "With LibKa0s absent"). `MASTER_GROUP` is not published: its one reader is General's `build()`, which a library-less load never reaches (`tests/test_surface_parity.lua` exempts it by name). `tests/test_perf.lua` pins the full row count, the degraded count and the gap between them attributed per composed tab; `tests/test_optionssetup.lua` pins that each composer exists and answers the empty block. The layout constants `ROW_VSPACER`, `SECTION_HEADING_H`, `BUTTON_PAIR_REL`, `CHROME_GAP`, `TAB_H` and `BANNER_H` are **not** there: they are copies of `lib.LAYOUT`'s values, and the only ones this addon reads (`ROW_VSPACER`, `SECTION_HEADING_H`, `BUTTON_PAIR_REL`, `BANNER_H`) are read from inside a render a library-less build never reaches, and a host copy of a library constant is the copy that goes stale (`tests/test_optionssetup.lua` pins their absence, `tests/test_surface_parity.lua` exempts them by name). The four **callable** members of the chrome band — `SetChromeHeight`, `TabStrip`, `PageHeader`, `RenderTabbedSchema` — *are* there, as no-ops, because a page builder reaches them (`PageBanner` is not: the Appearance page's one chrome block is a `PageHeader`, so nothing in this addon calls the banner). `RestoreAllDefaults` is real, not a no-op: the rows are the schema's and the schema loaded fine, so a reset still works with no panel at all. Losing the panel is survivable; losing the reset would not be. Everything else is reached from `CreateOptionsPanel` or from a page builder, both user-triggered, so those are no-ops, and `NS.CreateOptionsPanel` / `NS.OpenOptionsPanel` print one honest MISSING line.

`RenderUnitPanel` is deliberately **absent** from the stub: `settings/UnitPanel.lua` loads after this file and publishes the real one either way, and it already bails on a nil `NS.AceGUI`. A no-op here would read as though the degraded build had its own, which it does not.

The six members LibKa0s v1.35.0 added — `ChoiceGrid`, `IdInput`, `IdList`, `ResolveId`, `UnnamedCandidates` and the `ID_NAME_HINT` table — are in the stub even though no file here calls them: the owner asked for them inert on every consumer's stub, so the three widget makers are no-ops, the two resolvers answer nil and the hint is an empty table. `tests/test_surface_parity.lua` records why they are not on its `ignore` list.

Note what is also not here: no copy of a widget maker, no copy of the flow engine, no copy of the header. Hand-copying the code whose drift the extraction exists to end is the one duplicate the standard's `testing-§8` most specifically forbids. The guard is `tests/test_perf.lua`'s `loadDegraded()`, which loads the whole TOC without the library and pins the degraded row count, and the gap to the fully-loaded count, per composed tab. That case is the only thing standing between this stub and a silent half-load.

## Three pages plus an about page

At page granularity, before the detail below:

| Page | Tabs | Covers |
|------|------|--------|
| General | **Master controls**, **Behavior**, **Window**, **Skin** | *Master controls*: turn the whole addon off, choose when it shows at all (always / only in combat / only out of combat / never), scale and fade every bar together, lock them (the lock is also the preview switch — unlocked shows placeholders on every enabled bar), start the made-up absorb fight from the **Sim mode** box beside the lock (the same act as `/at sim`), show the debug console, show or hide the minimap button, and the two reset buttons (*Reset position* moves every bar back into the default stack). *Behavior*: under a **Performance** heading, the repaint throttle — how fast the bars may redraw during a burst of changes — and, under a **Simulator** heading, the simulation step delay, how long `/at sim` waits between steps. *Window*: whether the bars and this addon's windows fade in and out, and how long each fade takes (0 s is no fade). *Skin*: the skin this addon wears (a Ka0s skin or EllesmereUI's), its font and texture overrides, the Scope (keep the settings pages and the fonts as they are) and the copy to every Ka0s addon. |
| Appearance | **Size and position**, **Bar**, **Text** | A **Unit** picker at the top of the page chooses which bar you are styling — Player, Target or Focus, or one of the three heal-absorb bars (AT-8) — with that bar's **Enable this unit** box beside it, and every tab below applies to that one. *Size and position* (the first tab, so the page and a drag strip's settings mark open on it until another tab is picked in the session): *Size* (width and height), then *Position* (X and Y offset from the bar's anchor and **Reset unit position**, which puts only the picked bar back, ATF-03; a drag moves the sliders and a slider moves the bar), then *Attach* (AT-6: **Attach to frame**, a frame's global name, with **Pick a frame** beside it, which closes the settings and runs LibKa0s' frame picker; then **Frame anchor point** and **Bar anchor point**, the nine points. Attaching keeps the bar where it is and makes the offsets count from the frame; empty puts it back on the screen; refused in combat; a frame not loaded yet is used once it loads. The box is LibKa0s's save box: it stores on Enter or its **Save** button, shows whether its text is stored, and keeps unsaved text for its bar until it is saved, taken back with Escape, or replaced by a pick, a position reset, **Defaults** or a profile change), then *Layer* (**Frame strata**, Background to High, default Medium: the layer this bar draws in, AT-9). *Bar*: three subsections — *Fill* (texture, opacity, color, *Use the skin's texture*, then **Fill direction**, left to right or right to left, AT-4, then **Bar maximum**, Max health, Custom value or Percentage of max health, with the chosen mode's **Custom maximum** or **Share of max health (%)** beside it and no value row under Max health, AT-15), *Background* (texture and color behind the fill), *Border* (style, thickness, color, *Use the skin's border*, then **Border offset (px)**, -10 to 20, which moves the edge out past the bar or in over it, AT-3). *Text*: two subsections — *Font* (font, size, color, flags and shadow for the absorb amount, and its three *Use the skin's ...* boxes), then *Placement* (**Text position** (inside left, center or right, outside left or right, above, below, or hidden; AT-2) and **Text X offset (px)** / **Text Y offset (px)**, grayed while the position is Hidden). Each *Use the skin's ...* box is on by default and grays the pickers it governs, which then show the skin's choice. The page's **Defaults** resets which bars are shown too: the per-unit enables are drawn and stamped here, and its tooltip reads *"Restore every Appearance setting on this profile to its addon default, on every unit: which bars are shown, Link to Player, size and position, bar and text. Every bar goes back in the default stack."* |
| Profiles | — | Save different setups and switch between them. |

```
┌─ Ka0s Absorb Tracker (about page: logo + Notes + slash command list) ┐
│   ├─ General      [ Master controls ][ Behavior ][ Window ][ Skin ]  │
│   ├─ Appearance   [ Unit v ]  [x] Enable this unit                   │
│   │               [ Size and position ][ Bar ][ Text ]               │
│   └─ Profiles  (only if AceDBOptions is present)                     │
└──────────────────────────────────────────────────────────────────────┘
```

**Bar, Border and Font used to be three pages.** They are the tabs of one Appearance page now,
and the reason is the Unit picker rather than the row count: each of those pages drew its **own**
copy of it, `ctx.unit` is per-panel state, and so styling the target bar meant picking "Target"
three separate times over three copies of one piece of session state. options-ui-§14 says that
picker belongs in the page's chrome band and that there must be exactly **one** of it. No path moved with
them — a row's `page` is where it is *edited*, never where it is *stored*.

`/at config` opens the parent page and expands the sub-page tree so every sub-page is visible at once. The user clicks the page they want from the tree. A bare `/at` does the same, because the slash library runs the `config` verb for an empty line (slash-commands-§4); the command list moved to `/at help`.

The parent and every sub-page register as **canvas-layout categories**: a custom Blizzard `Frame` is registered with `Settings.RegisterCanvasLayoutCategory` (parent) / `Settings.RegisterCanvasLayoutSubcategory` (each sub-page) and Blizzard renders it in its own settings panel slot. The schema-driven sub-pages (General / Appearance) lay out their schema rows as **AceGUI widgets** (`CheckBox` / `Slider` / `Dropdown` / `ColorPicker`) inside an AceGUI `ScrollFrame` parented to the page's `body` frame, under a pinned **chrome band** holding the page's tab strip and, on Appearance, the chrome block above it.

**Appearance is per-unit; General and About are not.** Appearance renders through `Helpers.RenderUnitPanel(ctx, pageKey)` (`settings/UnitPanel.lua`), which draws the **Unit** picker (Player/Target/Focus and their three heal-absorb bars) in its chrome block and filters the rows to the selected unit. General has no Unit picker — its fourteen drawn unit-agnostic rows (`enabled`, `visibility`, `scale`, `alpha`, `locked`, `state.sim`, `state.debugConsole`, `global.minimap.shown`, `throttleWindow`, `sim.stepDelay`, and the Window tab's `general.fade`, `general.fadeIn`, `general.fadeOut`, `general.toolScale`) and the nine `skin.*` rows its Skin tab draws apply to the addon as a whole, and it holds no per-unit row: the six `units.<unit>.enabled` rows are stamped to Appearance, as the skipRender `Unit` group, and the band draws the picked unit's (below) — and About has no settings at all.

Profiles is the only page that still uses AceConfig — it routes `AceConfigDialog:Open("AbsorbTracker-Profiles", container)` into an AceGUI `SimpleGroup` parented to the canvas body, so the AceDBOptions UI lands inside our shell with the same header.

## Unified header

Every page (about + sub-pages) builds the same header via `Helpers.CreatePanel(name, title, opts)`:

- `GameFontNormalHuge` title in **breadcrumb** form: `"Ka0s Absorb Tracker ▸ <Page>"` for sub-pages, where the separator is the inline-atlas escape `|A:common-icon-forwardarrow:16:16|a` (a real texture, not a font glyph — font-agnostic and locale-safe). The about page passes `opts.isMain = true` to render the unprefixed `"Ka0s Absorb Tracker"`. The Blizzard left-tree label (driven by `panel.name`) stays unprefixed so the tree indents under the parent without visual repetition.
- `Options_HorizontalDivider` atlas underneath the title, tinted to the title's font color (read off the title FontString rather than hardcoded so a theme retune tracks automatically).
- Optional **Defaults** button (width `DEFAULTS_W = 110`) at TOPRIGHT — General and Appearance opt in via `opts.defaultsButton = true`. It calls `Helpers.RestoreDefaults(pageKey, ctx)`, which reverts that page's rows across every bar; `/at reset` takes a single setting path, not a page name. As of `LibKa0s-Options-1.0` minor 5 it is no longer the only way in: `CreatePanel` also stamps the Blizzard canvas callbacks `OnCommit` / `OnRefresh` / `OnDefault` on the panel, and `OnDefault` **forwards** (rather than assigns) to whatever `panel.defaultsOnClick` holds at click time — which is what lets every page park its handler *after* `CreatePanel` returns and still be reached by Blizzard's own footer defaults control. That control is not per-page, so a page that parks nothing gets a callable no-op instead of an error. No page file changed for any of this; `tests/test_helpers.lua` pins it so a re-vendor cannot take it away unnoticed. About page and Profiles deliberately omit it (about page has no settings; Profiles has its own destructive controls inside the AceDBOptions UI).
- Layout constants: `PADDING_X = 16`, `HEADER_TOP = 20`, `HEADER_HEIGHT = 54`. The body frame anchors `(0, -(HEADER_HEIGHT + 8))` below TOPLEFT. These live in `lib.LAYOUT` and are **not** reachable as `Helpers.*`; the ones the instance does republish are `SECTION_HEADING_H`, `ROW_VSPACER`, `BUTTON_PAIR_REL` and the chrome band's `CHROME_GAP` / `TAB_H` / `BANNER_H`, for a host that draws its own rows or its own chrome against them. This addon reads `BANNER_H` alone, which `settings/UnitPanel.lua` uses to size the block it hands `PageHeader`.

`CreatePanel` returns a `ctx` table threaded through the rest of the helpers: `{ panel, body, chrome, chromeHeight = 0, scroll = nil, refreshers = {}, lastGroup = nil, pageKey }`. A tabbed page additionally carries `ctx.activeTab`; the Appearance page carries `ctx.unit`, `ctx.__bannerWidget`, `ctx.__chromeWidgets` and the transient `ctx.__rendering` re-entry guard. `ctx.chrome` is the pinned band above the scroll (options-ui-§13/§14): the chrome block's frame and the tab buttons are parented to it, and `SetChromeHeight` is what moves the scroll's top edge to clear them. Every ctx is appended to the library's panel registry so `RefreshAllPanels` can re-run its refreshers. The registry itself is private; the addon-visible handles are the test seams `Helpers.__panels()` and `Helpers.__panelFor(pageKey)`, which exist because a suite otherwise has no handle on a live ctx — and a real bug shipped here precisely because one page's ctx was unreachable and therefore never asserted on.

## File-load registration vs. enable-time registration

`settings/OptionsSetup.lua` runs at file-load time (early), but `NS.db` doesn't exist until the AceAddon lifecycle has run `NS:InitDB`. The shell separates the two phases:

1. **File-load.** Each `settings/<page>.lua` calls `NS.RegisterOptionsPage(key, name, builder)` to enqueue itself on the library's private page queue. The builder is a closure that will run later. (The schema rows themselves also register at file-load via `NS.RegisterSchemaRows` — see [schema.md](./schema.md).)
2. **Enable.** `addon:OnEnable` (in `core/AbsorbTracker.lua`, at PLAYER_LOGIN timing) calls `NS.CreateOptionsPanel()` as the last step of its login sequence, which is a one-line delegate to the library's own. In order, the library:
   - Re-resolves AceGUI through LibStub and hands it out via `onAceGUI` (bails with a chat notice if it is unavailable). Re-resolved rather than trusting the handle taken at `:New` time, because an AceGUI absent at load may be present by PLAYER_LOGIN, and this is the one place that can report it.
   - Runs the descriptor's `validate` hook — `NS.ValidateSchema()`, which chat-prints any malformed rows or unresolvable paths and never blocks.
   - Builds the about-page canvas (`CreatePanel(..., { isMain = true })`) and registers it via `Settings.RegisterCanvasLayoutCategory` + `Settings.RegisterAddOnCategory`, deferring the body render — the descriptor's `buildMain`, which forwards to `Helpers.BuildMainContent` — to the panel's first `OnShow`.
   - Walks the queued pages, calling `builder(mainCategory)` on each entry. Each builder constructs its own canvas via `Helpers.CreatePanel`, declares its body through `Helpers.SetRenderer` — which defers the AceGUI render to the panel's first `OnShow` (the body has 0 width at enable time; AceGUI lays out against current width) and carries the combat lock with it — and returns the result of `Settings.RegisterCanvasLayoutSubcategory(mainCategory, panel, name)`.
   - If the builder returns `nil` (e.g. `settings/Profiles.lua` when AceDBOptions is missing), the page is silently skipped.

## `RegisterOptionsPage(key, name, builder)`

```lua
NS.RegisterOptionsPage("appearance", "Appearance", function(mainCategory)
    local H   = NS.Helpers
    local ctx = H.CreatePanel("AbsorbTrackerAppearancePanel", "Appearance", {
        pageKey         = "appearance",
        defaultsButton  = true,
        defaultsTooltip = "Restore every Appearance setting on this profile to its addon default, "
            .. "on every unit: which bars are shown, Link to Player, size and position, bar and "
            .. "text. Every bar goes back in the default stack.",
    })
    -- Parked, not wired: the button does not exist until the panel's first
    -- OnShow (Helpers.EnsureDefaultsButton), which attaches this.
    ctx.panel.defaultsOnClick = function()
        H.RestoreDefaults("appearance", ctx)
    end

    -- SetRenderer, never a hand-wired ctx.panel:SetScript("OnShow", ...): the library owns that
    -- script, and with it the Defaults button and the combat lock (see the sidebar note under
    -- the combat-lockdown gate below). No `rendered` one-shot guard either -- SetRenderer owns
    -- WHEN, and RenderUnitPanel is a full rebuild (ClearScroll + re-render) on every call, so a
    -- later draw is intentional and safe.
    H.SetRenderer(ctx, function(c)
        H.RenderUnitPanel(c, "appearance")
    end)

    return Settings.RegisterCanvasLayoutSubcategory(mainCategory, ctx.panel, "Appearance")
end)
```

- `key` — short identifier used in `pageKey` (the schema's `page` filter) and in the panel frame's global name.
- `name` — display name shown in the Blizzard Settings tree AND used as the `<Page>` half of the breadcrumb header.
- `builder(mainCategory)` — must return the sub-category from `Settings.RegisterCanvasLayoutSubcategory`, or `nil` to skip registration.

## `Helpers.RenderUnitPanel(ctx, pageKey)` — the Appearance page

The per-unit page renderer, and one of the two things `settings/UnitPanel.lua` keeps. It did not generalize: it reads `NS.Units` and the mirror partition, which no other Ka0s addon has. Everything it stands on — `ClearScroll`, `EnsureScroll`, `PageHeader`, `RenderTabbedSchema` (and the `TabStrip` and `RenderRows` it draws through), `AttachTooltip` — is the library's, reached through the same `NS.Helpers` table.

On every call (the first `OnShow`, a re-render after `RefreshAllPanels` marked the page dirty, a unit switch, a tab click, a mirror-checkbox toggle, or a Copy click) it rebuilds the chrome block; the tab's body is rebuilt too unless a kept body stands for it (`keep`, in the table below), and otherwise it does a **full rebuild**: `Helpers.ClearScroll(ctx)` releases every AceGUI child and resets the section-heading tracker + `ctx.refreshers`, then draws two bands, top to bottom:

1. **The chrome block** (chrome, options-ui-§14) — always, and there is exactly **one**. `Helpers.PageHeader` pins a frame in the band above the strip and, with `layout = "Flow"` (OptionsHeader minor 2, LibKa0s v1.130.0, G-36), hands the builder an AceGUI `SimpleGroup` of its own on that frame, which the host fills: a **Unit** dropdown listing `NS.Units.LABEL` in `NS.Units.LIST` order (parked on `ctx.__bannerWidget` so a suite can drive the selection the way a click would) in the first of the band's four quarter cells, the picked unit's **"Enable this unit"** box in the second (every unit, the player included; writes `units.<unit>.enabled` via `NS.SetByPath`, so the row's `onChange` fires as it does for `/at toggle`), and — for target and focus, never the player, which is the link source — a **"Link to Player"** checkbox (on the heal-absorb bars, **"Link to Player heal absorb"** and **"Copy from Player heal absorb"** for targetheal and focusheal, never for playerheal, their source; AT-8) in the third cell (writes `units.<unit>.mirror` via `NS.SetByPath`, re-renders on change) and a **"Copy from Player"** button in the fourth (`NS.Units.CopyFromPlayer(unit)` — a one-shot deep-copy of the appearance keys that also clears `mirror`, then re-renders). The button publishes **no** `NS.MSG.APPEARANCE` of its own: `CopyFromPlayer` writes all thirty-six values through `NS.SetByPath`, and every appearance row falls through to the schema's default `onChange`, which broadcasts it. A publish here would be a thirty-seventh restyle after thirty-six that had already run.

   **Why the enable box is here, and stamped here.** §14 names *enable* on the edited instance among the band's acts and §15 keeps per-instance settings on the instance's own page, so turning a bar on and styling it is one page (item 020, ABS-L01). It has to be the band, not a tab: a linked unit's *Bar* and *Text* are replaced by the hint (`disabledReplaces`), and its enable is not part of the link. Since the settings rework of 2026-12-09 (D2) the row is stamped to this page too, `page = "appearance"`, `group = "Unit"`: §14's SHOULD is that the page drawing a row resets it, so Appearance's Defaults brings hidden bars back, General's no longer reaches them, and `/at list` prints them under `[appearance / <unit>]`. Both tooltips say so: Appearance's lists *which bars are shown* first among what it resets, and General's reads *"Restore Master controls, Behavior, Window and Skin on this profile to their addon defaults. The Minimap button is left as it is."* (Window since FF-2), naming the one row on those tabs `resetExempt` keeps (launcher-§3). (Until then they stayed stamped to General under §14's MAY, with both Defaults tooltips disclosing the cross-page reach.) The rows are declared in `settings/General.lua`, which loads first, so `Unit` is the first group the page sees; it is all `skipRender`, so `untabbedSkipRender` keeps it off the strip exactly as it keeps `Link`. The box's label and tooltip are the schema row's own, so the panel and `/at list` say the same words.

   **Why one block, and why the link controls are in it.** §14 puts every control that applies to the whole page in this band, *"above the strip — never in the scroll below it"*, and names *copy* among the page-wide acts. Both link controls govern every tab: mirroring replaces every tab's linked rows with the hint, and `CopyFromPlayer` copies every appearance key on every one of them. They were drawn in the **scroll**, below the strip, which is the failure that rule describes — a page-wide control that reads as belonging to whichever tab happens to be selected and disappears on the next click. And a page draws at most one chrome block (`PageHeader` and `PageBanner` release the same ledger and write the same `ctx.__bannerHeight`, so the second call replaces the first), so the picker is built **inside** the block's frame and `PageBanner` is not called at all — §14's own instruction for a page that needs a picker *and* other page-wide controls. The copy button is not a schema row and cannot be — it has no path — and the link and enable boxes draw rows that carry `skipRender` for that reason: their widget is here.

   The block is drawn **before** the strip, because `PageHeader` records its share of the band in `ctx.__bannerHeight` and `TabStrip` adds that to the rows it reserves for itself — the other way round and the tabs would draw on top of the picker. The block declares its own height, `Helpers.BANNER_H`, the same for every unit: it is ONE row of four quarter cells (ABS-L11, options-ui-§14 "the band is ONE ROW"), and a link source (Player, Player heal absorb) leaves the last two cells empty rather than closing them up, so every control sits at the same x and the strip never moves when the picker changes. Each control is a quarter-width child of that Flow group (`SetRelativeWidth(0.25)`), and AceGUI's Flow layout lines the checkboxes and the button up with the dropdown's control rather than its label (each widget's `alignoffset`); the host anchors nothing itself. `tests/test_panelpages.lua` pins the equal band height and the four cells, in order, for every bar. The widgets are also recorded on `ctx.__chromeWidgets`, the suites' handle on them. The **library** releases the group, and every widget in it, one render late: the next `PageHeader` hides and holds it and the one after releases it, so the group holding a widget whose own callback started the render is never pooled while that callback runs. Until LibKa0s v1.130.0 this page hand-anchored the four widgets into two half frames on the band frame and kept that release ledger itself.
2. **The tab strip** (chrome, options-ui-§13) and the active tab's content — **always**, mirrored or not. `Helpers.RenderTabbedSchema` draws it, with three opts OptionsTabs minor 8 added for this page (LibKa0s v1.66.0, issue #32). The tabs are one per distinct `group` among the unit's rows, in registration order; a stale `ctx.activeTab` heals to the first rather than rendering a blank page under a full strip. For a **mirrored** unit the strip is drawn exactly as it is for any other and the linked rows give way to a hint — *"Linked to Player. Size, layer, bar and text come from the Player bar. Untick Link to Player above to give this unit its own look."* — under it. On *Bar* and *Text* the hint stands alone. On *Size and position* the *Position* and *Attach* rows, with **Reset unit position** and **Pick a frame**, follow it and work: a bar's place is never part of the link (settings review of 2026-12-30, D-2). *Size* and *Layer* hide themselves there, through `shownWhen` on the unit's mirror flag (`settings/Appearance.lua`).

   That is a reversal. A mirrored unit used to get **no strip at all**, on the argument that its tabs hold nothing to click through. options-ui-§13 answers that the other way round: the strip is a property of the **page**, not of its state, and the only pages exempt from it are ones the flow engine never renders (the Profiles sub-page and the landing page). A page that loses its chrome for one state is the page that looks broken, so the strip is drawn first and unconditionally and the mirrored state became content *inside* the page.

   The mirror row itself carries `skipRender` and a `group` of `Link`. It carries a group because options-ui-§13 wants every row attributable to a section; it draws no tab because the page passes `untabbedSkipRender = true`, which keeps a group whose rows are all `skipRender` off the strip; its widget is bespoke chrome rather than a tab's content. Naming the subject and drawing no tab for it is the honest pair — the alternative was a whole tab holding one invisible row.

The strip went through `Helpers.RenderTabbedSchema` only at LibKa0s v1.66.0. Until then the page drove `Helpers.TabStrip` itself over a host partition, because `RenderTabbedSchema` could not draw this body: its partition made a tab of the `Link` group, its `disabledFor` drew the rows disabled under the notice rather than replacing them, and its tab click was `ClearScroll` plus a rows-only redraw of itself, which reset `ctx.refreshers` and lost the block refresher registered after the body. The three opts the page now passes close those gaps one each:

| Opt | What it does here |
|---|---|
| `untabbedSkipRender = true` | the `Unit` group (the picked unit's enable) and the `Link` group (its mirror flag), each of whose rows are all `skipRender`, are no tab |
| `disabledFor` + `disabledNotice`, `disabledReplaces = true` | on *Bar* and *Text* a mirrored unit draws the hint *instead of* its rows (`disabledFor` answers the mirror state the render captured, the same value the block refresher compares against, and false on *Size and position*, where the `chrome` opt draws the same hint above the tab's own rows). The hint is the library's notice in its default font, `GameFontHighlightSmall`, which is also AceGUI's own `Label` font, so it reads as the `Label` the page drew itself before; it is followed by a `ROW_VSPACER` |
| `rerender = function(c) Helpers.RenderUnitPanel(c, pageKey) end` | a tab click sets `ctx.activeTab` and re-runs the whole page render, the same path the picker and the mirror checkbox take, so the chrome block and the block refresher survive it. Since 2026-12-20 it runs under `NS.TimeOpen` (`Appearance tab`, docs/debug.md) |
| `keep = true` (OptionsTabbed 4, 2026-12-20) | **kept tabs** (the perf run's X-1): a tab click takes the body it leaves off the scroll, hidden with its refreshers, and a click back re-shows the same widgets, values re-read, instead of building them again. The body is keyed by page, `ctx.unit`, tab, disabled state and, through `keepKey`, whether the unit is linked, so the Unit picker, which runs `RenderUnitPanel` under `Helpers.ViewSwitch`, re-shows a unit's kept tab too. Every structural refresh (a profile or skin change, Defaults, a mirror flip's re-render, `RefreshAllPanels` re-rendering the page) lets every kept body go. The chrome block above the strip is still rebuilt on every click (its cells and their group, 3 to 5 widgets) |

`tests/test_realpages.lua`'s two AT-15 cases (every unit's strip and every tab's rows; a mirrored unit's every tab draws the hint) were written against the host composition and stayed green, untouched, across the adoption; the second was rewritten for D-2 of the settings review of 2026-12-30, and pins which rows a linked unit keeps. `tests/test_panelmirror.lua` adds the two its gaps would have broken: a tab click keeps the block refresher, and `Link` is never a tab.

It then registers one final **block refresher** on `ctx.refreshers`. **This is not decoration.** The link and enable boxes and the Copy button in band 1 are built inline, not through `Helpers.RenderField`, so none registers a refresher of its own — without this one, `Helpers.RefreshAllPanels` structurally could not update them, and nothing re-ran the mirrored/unmirrored partition that decides whether band 2 shows rows or the hint. `Helpers.RestoreDefaults("appearance", ctx)` resets `units.focus.mirror` to its default `true` and then runs only the refreshers, so the block's checkbox would still read unchecked and the appearance rows would stay on screen over a now-mirrored unit (same after `/at set units.focus.mirror true`, and after a profile switch). It self-corrected on the next `OnShow`, which is what made it present as "the panel lied to me once".

   The refresher is **two-tier**, and the split is the whole point. `libs/LibKa0s/OptionsWidgets.lua`'s file-local `set` calls `RefreshAllPanels` after *every* schema write, so this closure runs on every checkbox click, slider drag and LSM pick on the page:

   - **Always** — re-sync the block's two boxes in place via `cb:SetValue(NS.Units.IsMirrored(unit))` and `en:SetValue(NS.Units.IsEnabled(unit))`, so the enable box follows `/at toggle`, `/at set`, the strip's X and the page's own Defaults. Cheap; tears nothing down.
   - **Only when the mirror state changed** since this render (`mirrored` is captured in a local at render time) — call `RenderUnitPanel` again, because a mirror flip is the only thing that can invalidate that partition: it decides which rows a tab draws and whether the hint stands in for them. The strip itself is drawn either way.

   An unconditional re-render would rebuild the entire page on every ordinary appearance write, and the *mechanism* is the risk rather than the waste: `ClearScroll` releases the very widget whose `OnValueChanged` / `OnMouseUp` is still on the stack — a `Ka0sMedia_*` dropdown with an open pullout, a slider mid-drag — and takes scroll position and tooltips with it. `makeColorPicker` already declines to call `RefreshAllPanels` for exactly this class of reason.

   Registered **last**, so the row refreshers ahead of it have already run; `RefreshAllPanels` iterates the pre-render table, so a closure registered by a re-render is never re-invoked in the same pass. `RenderUnitPanel` additionally sets `ctx.__rendering` for the duration of a render and returns immediately if it is already set, so a refresh fired from *inside* a render cannot recurse.

   The refresher runs **only while the page is shown**. The Appearance page declares its body through `SetRenderer` (`settings/Appearance.lua`), so the library's refresh gate marks a hidden page dirty without running its refreshers, and the next `OnShow` rebuilds it (options-ui-§11, anti-pattern #39). A mirror flip written while the page is closed therefore costs no rebuild until the page is opened. `tests/test_panelmirror.lua` pins it ("a hidden Appearance page is not rebuilt by a mirror flip; its next OnShow rebuilds it", AbsorbTracker#20).

## `Helpers.RenderRows(ctx, rows, afterGroup?, pairWith?)` / `Helpers.RenderSchema(ctx, pageKey, afterGroup?, pairWith?)`

The two-column layout engine. `RenderRows` takes an **explicit row list** (what `RenderUnitPanel` passes it, pre-filtered and partitioned) and emits each row — except any carrying `skipRender` (e.g. the mirror flag itself, drawn bespoke by the header above) — as an AceGUI widget through `Helpers.RenderField`, packing pairs of rows into 50%-width Flow rows (each pair wrapped in a full-width `SimpleGroup` so AceGUI gives both children exactly half the width). `RenderSchema` is a thin wrapper: `RenderRows(ctx, NS.SchemaForPage(pageKey, ctx.unit), afterGroup, pairWith)` — used by General, which has no per-unit rows and never sets `ctx.unit`, so the `unit` filter is a no-op there. Section breaks (whenever `row.group` changes) emit a full-width `Heading` widget (`GameFontNormalLarge`) flanked by side dividers, with `SECTION_TOP_SPACER = 10` / `SECTION_BOTTOM_SPACER = 6` around it. Every two-column row is followed by a `ROW_VSPACER = 8` spacer for breathing room. A final `scroll:DoLayout()` runs after the last row.

A row marked `solo = true` flushes any in-progress two-column row first, then renders alone (left half of its own row, right half empty). **No shipped row asks for it any more.** `barTexture` carried it purely to stop the Bar tab's pairs splitting across lines — a parity count done by hand, which any added row would have broken silently — and the composers' `startsLine` does that job by construction instead: it flushes the pending line *before* its own row, so a declared pair can never be split however many widgets precede it. `tests/test_widgets.lua` pins both fields against synthetic rows, the same way it pins `disabledIf`.

The optional `afterGroup` map is `{ [groupName] = function(ctx) ... end }`. Each callback fires once, immediately after the group's last schema row is rendered (and before the next group's heading), then is nilled out (one-shot). General uses this for the button pair `H.MasterControls` hands back as its **second return value** — "Reset position" + "Reset all settings" — under the **Master controls** tab. The group name **is** the hook key, so `settings/General.lua` reads `H.MASTER_GROUP` rather than spelling the literal twice: a rename that reached only one of the two would detach the pair and nothing would error. There is no *before*-group hook; a footnote after a tab's last row is the shape that hook has.

The optional `pairWith` map (fourth argument) is `{ [path] = function(ctx, rowGroup) ... end }`. It attaches a **non-schema** widget as the right partner of a named schema path's row, fired one-shot and only when that path is the lone widget on its current row (so the pair stays 50/50 and never overflows to three-wide). **This addon no longer uses it.** Its one site was the bespoke Debug console checkbox riding beside `throttleWindow`; options-ui-§15 moved that toggle onto the Master controls tab as an ordinary schema row, which is also what let `/at get` and `/at set` reach it. The seam is still the library's and is still pinned, against a synthetic row.

The General page is **four tabs**: the schema array's own order is the strip, and the library's Skin tab
(`opts.tabs`) takes the place of its group, `Appearance`, which is last:

```
[ Master controls ][ Behavior ][ Window ][ Skin ]

Master controls  [Enable Absorb Tracker]  [General visibility]
                 [Master scale]           [Master opacity]
                 [Lock frame]             [Sim mode]            <- no Test mode: Sim pairs with the lock
                 [Debug console]          [Minimap button]
                 [Reset position]         [Reset all settings]  <- afterGroup, the composer's tail
Behavior         Performance
                 [Bar update interval (seconds)]
                 Simulator
                 [Simulation step delay (seconds)]
Window           [Fade windows and displays]
                 [Fade-in duration (s)]   [Fade-out duration (s)]   <- grayed while the fade is off
Skin             the library's tab (O.AppearanceTab), drawing the nine skin.* rows itself
```

**The Window tab is the library's three fade rows and its Tool window scale** (LibKa0s#98, FF-2; LibKa0s#167):
`H.FadeRows{ base = "general", toolScale = { windows = {...}, masterScale = true } }` answers `general.fade`, `general.fadeIn` and `general.fadeOut` with the library's labels, range (0 to 1 s
in 0.05 steps) and defaults (on, 0.2 s, 0.2 s), and `settings/General.lua` registers them after Behavior,
so the tab sits after the page's schema-drawn tabs and before Skin, the place standard v2.133.0 gives it.
The library reads the three values at every show and hide, through the getter `modules/Display.lua`
registers, for the six bars and for its own windows (debug console, copy window, perf panel, sim step
panel); so each fade row's `onChange` is a declared no-op. **Tool window scale** (`general.toolScale`, 0.5 to 2 in
0.05 steps, default 1) scales the debug console, copy, performance, simulation step and skin picker windows,
separate from Master scale; the row's `onChange` is the library's and resizes the open ones at once, each around
its own center, and the fade switch does not gray it. Its tooltip is composed from the windows the file's
`TOOL_SCALE` names (LibKa0s#179): "Scales this addon's debug console, copy, simulator, performance and skin picker
windows. Separate from Master scale." With no library the stub's `FadeRows` answers no
rows, and the tab is not drawn.

**Lock frame's tooltip is the composer's `lockIsPreview` sentence** (compose minor 9) — unlocking shows
placeholder content and is this addon's test mode — followed by the one host note the composer accepts,
`notes.locked`: *"Unlocking is refused in combat, and entering combat locks the bars again."* Both
halves of that note are true in code: the `locked` onChange refuses an unlock in combat, and
`OnEnterCombat` re-locks.

**Master controls leads, and it is not this addon's choice** (options-ui-§15). Every Ka0s addon's
General page opens on a tab named exactly `Master controls` carrying exactly that set, in that
order, so the one thing every player looks for first — how do I turn this off, how do I make it
smaller, how do I put it back — is in the same place under the same words everywhere. The set is
canonical rather than a menu: it may not be reordered, renamed or split, and the only rows an addon
may omit are the four frame-only ones (master scale, master alpha, lock frame, reset position) and
only when it is **frameless**. This one is not — `modules/Bar.lua` calls `SetMovable(true)` on every
bar — so those four are here. **Test mode is the one legitimate omission:** options-ui-§15 exempts an
addon whose unlocked view already IS its preview, which this one is, and a Test mode box beside Lock
frame would be two switches for one state (anti-pattern #80).

**Minimap button came in at** launcher-§3, `OptionsCompose` minor 7. The composer's fourth line is
`[Minimap button] [Test mode]`, and which of the two opens the line is not a preference: EVERY addon
has a minimap button and only some have a test mode, so the always-present row takes column one and
the optional one pairs beside it. This addon names no `testModePath`, so without the Sim mode box
below the row would draw alone; with it, Debug console opens the fourth line and Minimap button
pairs beside it, as the diagram above shows.

**Sim mode sits beside Lock frame** (R6-SIM, `OptionsCompose` minor 19, options-ui-§15). An addon
with a simulation shows a session-only **Sim mode** checkbox beside Test mode; with no Test mode row
the composer pairs it with Lock frame, the switch nearest a test mode here, and Debug console then
opens the next line with Minimap button beside it. `settings/General.lua` hands the composer
`isSimMode = NS.IsSimMode` and `toggleSim = NS.ToggleSimMode`, the SAME pair the launcher descriptor
carries (`core/LauncherSetup.lua`), so the box, the launcher's Sim mode entry and `/at sim` are one
act. The row is `state.sim`, `sessionOnly`, default false, and its `get` / `set` are the composer's
over those hooks: nothing is stored, and `/at get state.sim` and `/at set state.sim` reach it.
Ticking from idle is the bare `/at sim`: it opens the *Absorb Tracker - SIM* step window, and
nothing plays until a scenario is started there, and the box reads ticked while the window is shown
or a sim runs (`NS.IsSimOn`, R7-SIM). Unticking it is `/at sim stop` and also closes the window. A start the library refuses (in
combat) leaves it unticked. Reset all settings writes its default, false, so it stops a running sim
and never starts one. `modules/Sim.lua` calls `NS.Helpers.RefreshScalars()` from the session's
listener and from the descriptor's `panel.onShown`, which the library calls on every change of the
step window's shown flag (Sim minor 7, ABT-13), so a sim started or stopped by any
route (the verb, the launcher, the step window, or one that ends itself) and the window closed by its
close button or Escape show on an open page at once. The window has neither while a session runs
(`close = "session"`, AT-102), so it is always there to say that a simulation is on. The row's `onChange` is a declared no-op: the
session paints the bars itself, and the schema's `announce` would otherwise restyle all six.

**The row says SHOWN and what it stores says HIDDEN.** It is emitted by naming `minimapPath` on the
`H.MasterControls` call, and the path is taken **verbatim and unprefixed** because the table it
names is outside the block's profile prefix: `global.minimap.shown`, which reads in the row's own
sense (launcher-§3) while the value lives in LibDBIcon's **own** `minimap` table in the **global**
store, under its `hide` key — no `shown` key is ever stored. Global is the decision rather than an accident — a minimap
button belongs to the installation, so a profile switch must not move it. Storing
LibDBIcon's own key rather than a second boolean beside it is what keeps the checkbox and the
library's own writes from ever disagreeing (anti-pattern #81); the price is that the row's `get` and
`set` **invert**, and it is paid once, in `core/Data.lua`'s read/write seam, next to the
session-settings branch it most resembles. The `set` also calls `NS.Launcher:SetShown`, so the
button appears or vanishes immediately rather than at the next reload. The row is **stored**, not
`sessionOnly`: a reload must not bring back a button the player dismissed. The button's hover
tooltip reports the **Enabled** and **Lock frame** rows of this same block (`Enabled:`, `Locked:`)
and has no `Test mode:` line, because the block has no Test mode row. The button's left click opens
this panel; its right-click options menu offers three rows of this block as checkboxes, **Enabled**,
**Locked** and **Sim mode**, the first two running their slash verb's handler (`/at enable|disable`,
`/at lock|unlock`) and the third the Sim mode box's own pair, with *Locked* and *Sim mode* grayed
while the addon is disabled (launcher-§2). See [launcher.md](./launcher.md) for the
object, the menu and the tooltip.

**This one row survives every reset, and that is a property of the setting — not of where it is
stored.** Whether the button is shown is a per-installation *display preference*, in the same class
as the **angle** the player dragged it to, which LibDBIcon keeps in the very same table and which no
reset touches. launcher-§3 therefore requires it to survive **both** options-ui-§12's *Reset all
settings* **and** a page-scoped **Defaults** button, and this page ships both. They are not the same
problem:

| Act | Reaches the row? | Why |
|---|---|---|
| *Reset all settings* (button, `/at resetall`, the popup) | **No** | It is a profile reset (`resetProfile` → `db:ResetProfile()`), and the value is in `db.global`. The library also narrows its row walk to the `sessionOnly` rows, and `vetoedFromResetAll` vetoes the row on top of that. Three independent reasons. |
| **Defaults** on General | **It did** | `LibKa0s-Options-1.0`'s `RestoreDefaults` walks `rowsForPage("general")` and consults **no veto at all**. The minimap row is on that page carrying `default = true`, so one press put a deliberately hidden button back. |

The second is the half the old *"global store, profile reset, therefore unreachable"* argument never
covered: it was a true claim about one act, restated as if it were about all of them. The exemption
is the schema runtime's **`resetExempt`** (`settings/Schema.lua`, `LibKa0s-Schema-1.0`), which
`ApplyDefault` honors while a bracket is open — and both library resets open one around their
walk, so a third reset added upstream that brackets its sweep inherits it. (It was a wrapper on the
Options descriptor's `applyDefault` until the runtime moved to the library; a reset driven through
the instance's own `ApplyDefault` would bypass a wrapper.) `/at reset global.minimap.shown` is
deliberately **not** covered: a single named reset opens no bracket, and a player who names this
row is asking for exactly this row. `tests/test_launcher.lua` presses the page's real
`defaultsOnClick` and asserts the stored `hide` survived, and that every other General row still
came back.

**It is composed, never typed out.** `H.MasterControls` emits the block from one declaration and
returns the closing button pair as its second value; hand-writing it is anti-pattern #73. What
`settings/General.lua` supplies is the part that is genuinely ours: each row's starting default, and
each row's `onChange`, attached by **path** after the fact so a change to the canonical order
upstream cannot silently move a handler onto the wrong row.

**Four of those rows are new and four moved.** `enabled`, `visibility`, `scale` and `alpha` did not
exist before this adoption. `locked` came off the first Behavior tab (an earlier tab of that name), the two resets came off the old Bars
tab's `afterGroup`, and `state.debugConsole` replaced a bespoke `SessionCheckbox`. Each has exactly
**one** declaration now — two controls over one setting is the failure the whole pass exists to
remove.

**`visibility` replaced a boolean, and that took a migration.** `showOnlyInCombat` could only ever
answer two of `Always` / `Only in combat` / `Only out of combat` / `Never`, so the row's stored
**type** changed — and a stored-value type change takes a `schemaVersion` bump and a ladder step in
the same change as the row, never an edit to the defaults table. That is `core/Database.lua`'s **v5**
(`true` → `"inCombat"`, `false` → `"always"`, on every profile in the store, not just the active
one). Contrast the tab rename: adopting the name `Master controls` moves a `group`, which is not a
stored path and needs no migration at all.

**Master opacity is not `barAlpha`.** The per-unit `barAlpha` (*Bar opacity*) on the Appearance page
dims **one** bar; Master opacity (stored leaf `alpha`) dims all six, and options-ui-§15 forbids
conflating an addon-wide row with a per-instance one. `NS.GetBarAlpha` multiplies them, so all three paint sites take the product without
any of them knowing there are two numbers. The six per-unit `enabled` toggles are the same shape of
distinction against the addon-wide `Enable` row: those are *which bars exist*.

**Behavior draws two sliders** (item 020, ABS-L-new1, XC-22/XC-23; SG-AT-1). The tab was *Bars*:
the three enables under *Tracked units* and the throttle under *Updates*. With the enables drawn in
the Appearance band, the throttle is left, and XC-23 sends an addon-wide performance knob to a
General tab named **Behavior** — the name MultiMeters and QuickComms ship — rather than into Master
controls' `extra` slot. The simulator's **Simulation step delay (seconds)** (`sim.stepDelay`) is the
tab's second drawn row, under its own **Simulator** heading. The throttle above it sits under a
**Performance** heading (settings rework 2026-12-09): it carried none from XC-22 until then, but
options-ui-§7 lets only a leading governing row (a master switch, a selector or a shared input,
U-05b) sit unheaded, the throttle governs nothing below it, and it cannot join *Simulator*, a
different subject whose name options-ui-§21 fixes. The standard leaves this heading's name free on
purpose (gap G-46, declined at standard v2.129.0: the subject differs from addon to
addon), so *Performance* is this addon's choice, not a placeholder. The three per-unit enables
rode in this group as skipRender rows until the same rework restamped them to Appearance's `Unit`
group (D2). The one-line tab was a
ratified options-ui-§13 deviation until the second row arrived; the row is retired in
[recorded-decisions.md](./recorded-decisions.md).

**The pairing is a pure product of row order**, since `RenderRows` fills left-then-right in the order `SchemaForPage` returns. Re-numbering any one `order` re-columns the whole tab; `tests/test_widgets.lua` asserts the pairs by label, `tests/test_schema.lua` asserts each tab's full path sequence, and its page → tab → row-count partition case asserts the counts, so a stray renumber or a row drifting into the wrong tab fails the suite rather than the eye.

General holds no unit-scoped row. The six enable toggles carry their `unit` tag on the Appearance page, so the page's render filters them to the picked unit's, while its Defaults walks `SchemaForPage("appearance", nil)` and resets all six at once. They also keep `alwaysPerUnit = true`, which is what stops `/at get units.focus.enabled` from carrying the "(mirrored)" note.

The **Debug console** checkbox toggles the **visibility of the console window only** — the same as the bare `/at debug`. It deliberately does **not** change the debug logging flag (`NS.State.debug`); that stays on `/at debug on|off` and the window's own header toggle. It **is** a schema row now, at the path `state.debugConsole` and carrying `sessionOnly = true` (options-ui-§15) — where it used to be a bespoke `SessionCheckbox` injected through `pairWith`. Its value still never reaches the profile: `settings/General.lua` stamps the `{ get, set }` pair `NS.DebugLog:ConsoleCheckbox()` already answers onto the row as its own `get` / `set`, which `LibKa0s-Schema-1.0` consults before any path walk, so `NS.GetSetting` and `NS.SetByPath` route it to the window rather than to `db.profile`. What being a row buys is reach: `/at get state.debugConsole` and `/at set state.debugConsole true` work, where no CLI verb could see the bespoke checkbox. `settings/Schema.lua`'s validator exempts `sessionOnly` rows from the "path must resolve against `defaults.profile`" check for the same reason — not being in the profile is the point of them. Whenever the window's visibility changes by any route — this checkbox, bare `/at debug`, the header Close button, or Esc (`UISpecialFrames`) — the console frame's `OnShow`/`OnHide` hooks fire `LibKa0s-DebugLog-1.0`'s `onVisibilityChanged` descriptor hook, which `core/DebugLogSetup.lua` points at `NS.Helpers.RefreshAllPanels` — so an open settings panel's checkbox stays in sync. `ConsoleCheckbox()` itself returns a plain `{ label, tooltip, get, set }` table: a data contract the library hands over and this addon assembles into a widget, so neither side reaches into the other.

**There is no Test mode checkbox, and that is the rule rather than an omission.** options-ui-§15 exempts an addon whose unlocked view already is its preview, and unlocking here does the whole job: every enabled bar paints the placeholder fill, live repaints stand down, and **rungs 3 and 4 of `NS.ShouldShowBar` are skipped**, so a target or focus bar shows with nothing targeted and under any **General visibility** (`NS.InPreview` and the lock rung, in `modules/Display.lua`). That last part is what the removed row used to contribute; moving the rung onto the lock is what made removing it free. Entering combat re-locks — `OnEnterCombat` writes `locked` true through `NS.SetByPath`, prints `Bars locked — combat started` and calls `NS.RefreshOptionsPanel` so an open box ticks — which is where the old "combat ends test mode" guarantee went. Unlocking in combat is refused with a chat line, in the `locked` onChange, the single seam every writer goes through; re-locking in combat is always allowed, so the refusal cannot strand a player unlocked mid-fight. There is no `test` verb either, for the same reason. The one-shot value hold survives as a pure diagnostic under `/at debug hold <value> [secs]`: a fake value held for 0.5 to 60 seconds, which toggles nothing.

## The Skin tab and the first-run picker

**The Skin tab** is `LibKa0s-Options-1.0`'s (`H.AppearanceTab`, OptionsAppearance minor 5, keyed
`Appearance` and labeled *Skin*), built once in `settings/General.lua` with
`{ get = NS.SkinChoice, set = NS.WriteSkinChoice }` and handed to `RenderTabbedSchema` as
`opts.tabs`. With no Keybindings tab on this page it is last (skinning-§3). It draws **Skin source**
(Ka0s skins or EllesmereUI, with the failing condition named when EllesmereUI cannot be used), the
skins under a **Look** heading, **Font and texture** (`Ka0sMedia_*` pickers, *Skin's default* in a
new profile, whose leading row previews the face or bar it stands for), **Font outline** (*HUD text
only* in a new profile), the Scope
(**Ignore settings panel**, on in a new profile, and **Ignore fonts**, off) and **Copy to every Ka0s
addon…**. A pick calls `Skin:SetChoice` first and writes through `NS.WriteSkinChoice` after, so the
row's `onChange` finds nothing left to apply and the pick is one repaint. The nine rows behind it
are ordinary `skipRender` schema rows ([schema.md](./schema.md)), so the defaults, both resets and
`/at get|set skin.*` reach them. **Ignore settings panel** is on for a new profile (the owner's
2026-10-27 call, as in LootHistory), so under any skin these pages keep the client's look until the
player turns it off; the bars, the strips, the console and the perf panel wear the skin either way.

**The pages paint for the owner.** The Options instance's AceGUI handle is the owner's proxy, which
paints every widget it creates; the Appearance chrome block's four widgets also go through
`NS.SkinPaintAce` after each `Create`, and the Profiles page paints AceConfigDialog's tree with
`NS.SkinPaintAceTree` after each `Open`, because AceConfigDialog acquires its widgets past the proxy.
Each widget goes back to the shared AceGUI pool stock when it is released, so another addon's pages
never inherit this addon's skin.

**The first-run picker** is `O.SkinPicker`, a `DIALOG` window titled *Choose a skin*, 308 wide and as
tall as its rows, with
*Ka0s Absorb Tracker* on its own line above the dropdown (`frame.ownerLabel`; the window widens so
the name is never cut off, LibKa0s v1.81.0), shown by `NS.MaybeShowSkinPicker` (`core/SkinSetup.lua`) at the end of `OnEnable`
and after every profile event while the profile's `skin.pickerSeen` is false and the addon stands
up, held to `PLAYER_REGEN_ENABLED` in combat. `/at skin` (`NS.RunSkinVerb`, `O.SkinVerb`) shows it on
demand, whatever `skin.pickerSeen` says. Since LibKa0s v1.83.0 it draws the Skin tab's rows under the
skin list: *Font* and *Texture* (`Ka0sMedia_*` pickers, each with a reset icon), *Font outline* and
the Scope, and choosing another skin clears the override in the preview. A change previews; **Apply**
and the gear save it through `NS.WriteSkinChoice`, the
gear opening this page on its Skin tab (`page = "general"`, `tab = "Appearance"`); the close control
and Escape put the stored skin back. Its **eye** is unlock mode (`spec.preview`, `mode = "unlock"`,
R6-PV): opened on locked bars the picker unlocks them, the eye locks and unlocks them through the
`/at lock` / `/at unlock` handlers (so the **Lock frame** box on Master controls follows it), and
every close the player makes puts the lock back. One picker is up at a time across Ka0s
addons; a queued one answers `nil, "queued"`.

## Widget makers and refresher closures

Each row dispatches to a maker by `row.type`:

| Type | Widget | Notes |
|------|--------|-------|
| `bool` | `CheckBox` | Reads and writes the stored value directly. |
| `number` | `Slider` | Snaps to `step` on `OnMouseUp`. |
| `string` | `Dropdown` (or `Ka0sMedia_Statusbar` / `_Border` / `_Font` when `dialogControl` names one) | Falls back to a plain `Dropdown` when no picker can be built. |
| `color` | `ColorPicker` | Honors `hasAlpha`. It *can* gray out when `disabledIf`'s sibling toggle is on — **no row in this addon asks it to** any more; see [schema.md](./schema.md) for why the four class-color swatches stay live under both modes. |

The library has a fifth maker — `EditBox`, selected by `dialogControl = "EditBox"` on a string row. Since LibKa0s v1.151.0 it draws a **save box** (`OptionsSaveBox.lua`, options-ui-§36): Enter or the box's **Save** button stores the text, nothing else does, and the box shows whether what it holds is stored. The six **Attach to frame** rows (`units.<unit>.position.relativeTo`) are the ones drawn that way here. Each carries a `draftKey`, so unsaved text is kept for that bar on that profile, until a pick, a position reset or a profile switch, copy or reset drops it. `skin.font` and `skin.texture` declare the maker too, but both are `skipRender`: the Skin tab draws them as its own LSM dropdowns.

Each maker reads via `NS.GetSetting(row.path)` and writes via `NS.SetByPath(row.path, value)` — the documented single-write seam (store, `[Set]` line, `onChange` and announce in one call, `LibKa0s-Schema-1.0`'s `Set`; see [schema.md](./schema.md)). Every maker also registers a **refresher closure** in `ctx.refreshers`. The closure re-reads the value and pushes it back into the widget (via `widget:SetValue` / `SetColor`, which AceGUI does NOT fire `OnValueChanged` for — so no recursion). After every widget write, `Helpers.RefreshAllPanels()` runs every refresher on every panel ctx, so paired controls re-sync immediately (e.g. `/at set units.player.barWidth 300` moves the open panel's slider on the same frame).

Tooltips on every widget go through `Helpers.AttachTooltip`, which `SetCallback`s `OnEnter` / `OnLeave` (or `HookScript`s them on a plain Blizzard frame) to drive `GameTooltip` anchored on `widget.frame`. Label = `row.label`, body = `row.desc`.

### Live color preview

The `ColorPicker` maker treats `OnValueChanged` (fires during drag) as the live-preview write and `OnValueConfirmed` (fires only on cancel, with the original color) as the immediate commit. Each drag fire goes through a **50 ms throttle** so a sustained drag doesn't repaint the bar 60×/s; cancel commits immediately so the bar snaps back to the pre-drag color without waiting on the throttle window.

The throttle is a single re-armed **AceTimer** one-shot — `timer = NS.addon:ScheduleTimer(fn, 0.05)` (Ka0s standard library-stack-§1, **not** a raw `C_Timer.NewTimer`). A reused `pendingArgs` table holds the latest RGBA, so a 60 Hz drag produces O(1) garbage instead of 60 closures + 60 arg tables per second; the one-shot self-clears (`timer = nil` inside the callback) so there's no `CancelTimer`. The throttled commit path intentionally does **not** call `RefreshAllPanels` — traversing every panel widget every 50 ms during a drag would be wasteful.

## Always-visible scrollbar

`Helpers.PatchAlwaysShowScrollbar(scroll)` (in `libs/LibKa0s/OptionsScroll.lua`, called from `Helpers.EnsureScroll` right after the AceGUI `ScrollFrame` is created) rebinds the AceGUI `ScrollFrame`'s `FixScroll` / `MoveScroll` / `OnRelease` so the scrollbar never auto-hides. Short pages (General) keep the same right-edge gutter as long ones (Appearance's Text tab) — the thumb just grays out (vertex color `0.5,0.5,0.5,0.6`) and locks at value 0 when content fits the viewport. The patch restores stock behavior on widget release so the AceGUI pool returns to a clean state for the next acquirer.

## Profile change refresh

When AceDB fires `OnProfileChanged` / `OnProfileCopied` / `OnProfileReset` (registered in `NS:InitDB`, `core/Database.lua`, one handler per event so each logs its own debug line), the active profile flips and the handler takes the first-run skin picker down quietly, forgets text typed in a settings box and not saved (`Helpers.DropSaveDrafts`), applies the new profile's skin (`NS.ApplySkinChoice`), offers the picker again on a profile that has not seen it, runs the bar repaint chain, then calls `NS.RefreshOptionsPanel()`. That routes to `Helpers.RefreshAllPanels()`, which walks every panel ctx in the library's registry. It is the **structural** tier of a two-tier refresh, and since every page here declares a renderer through `SetRenderer` it means: a page that is on screen re-renders now, and a hidden one is flagged dirty and re-renders on its next `OnShow`. (A ctx with no renderer — none of this addon's — falls back to running its `ctx.refreshers` ungated, which is the migration seam the library keeps for hosts that have not adopted the helper.)

The same `RefreshAllPanels` runs after every `/at set` and `/at reset` write (via the `set` / `applyDefault` closures in `settings/Slash.lua` → `NS.SetByPath`, directly or through `NS.ApplyDefault`, then `RefreshOptionsPanel`), and after `/at resetall`, which takes a different route: `runResetAll` calls `NS.Helpers.RestoreAllDefaults`. On the live path that is the library's `RestoreAllDefaults` (`libs/LibKa0s/Options.lua`), which resets the `sessionOnly` rows through the options descriptor's `applyDefault` (`settings/OptionsSetup.lua`, a bare `NS.ApplyDefault` with no refresh of its own), calls the descriptor's `resetProfile`, and ends with its own `RefreshAllPanels`. On the degraded path it is the stub in `settings/OptionsSetup.lua`, which makes the same two moves itself. On both paths the profile reset also refreshes through `NS.OnProfileReset`, and both are bracketed (the descriptor's `bulkBegin`/`bulkEnd` live, `NS.Bulk.Run` degraded), so the whole act logs one line, the handler's `[Set] reset profile '<name>' to defaults (N rows)`. A page's **Defaults** button is bracketed the same way and logs `[Set] reset <page>: N rows`, N being the rows it changed. A panel widget's own `set()` takes the **scalar** tier instead — the file-local `set()` in `libs/LibKa0s/OptionsWidgets.lua` calls `RefreshScalars`, which re-runs `ctx.refreshers` in place on a page that is on screen and never rebuilds it. That distinction is what keeps a checkbox click from releasing, under its own `OnValueChanged`, the widget that fired it. Each refresher re-reads its row's value via `NS.GetSetting` and pushes it into the widget — values that did not survive the write update, values that did are no-ops. Panel-driven and slash-driven mutations both keep open panels in sync; they differ only in how much of the page they are entitled to redraw.

## `OpenOptionsPanel` and the combat-lockdown gate

`NS.OpenOptionsPanel` (`settings/OptionsSetup.lua`) is a one-line delegate to `O.OpenOptionsPanel` in `libs/LibKa0s/Options.lua`. The gate is the library's, and the behavior is unchanged from when this addon owned it:

1. Under `InCombatLockdown()` — emit a `Cfg` debug line, print `lib.STRINGS.COMBAT_REFUSED`, return. Nothing else runs.
2. Otherwise — guard `Settings and Settings.OpenToCategory` and the captured `mainCategoryID`, then `Settings.OpenToCategory(mainCategoryID)` followed by `expandMainCategory()`.

The delegate passes an optional page key through and returns the library's answer (false when refused in combat, true when opened). One caller passes a key: `NS.OpenUnitSettings(unit)` in `settings/Appearance.lua`, what a drag strip's settings mark calls (AF-STRIP-AT). It opens the `appearance` page and, unless the open was refused, sets that page's `ctx.unit` to the strip's unit and refreshes the page structurally, as the Unit picker does. It writes no setting.

`Settings.OpenToCategory` is part of Blizzard's protected Settings API. Calling it during combat would taint the panel — even after combat ends, the tainted panel can refuse to open or break unrelated UI. Per Ka0s standard options-ui-§2 the gate **refuses** rather than defers: it prints a single gray, `[AT]`-tagged notice (canonical text *"cannot open settings during combat — Blizzard's category-switch is protected"*, gray hex `aaaaaa`) and returns, never touching the protected category-switch under lockdown. It does **not** defer-and-replay — `addon:OnLeaveCombat` (`core/AbsorbTracker.lua`) only re-applies visibility and repaints now, with no queued open to replay — because a panel that auto-opens the instant combat ends steals focus during post-pull recovery; the user re-runs `/at config` when ready. The gate lives inside `OpenOptionsPanel` (not just the slash dispatcher), so `/run` scripts and any internal caller are refused too. The notice reaches chat through the descriptor's `print` hook, which routes to `NS.Print`, so it still carries the cyan `[AT]` prefix.

`/at config` (dispatched through `NS.COMMANDS` in `settings/Slash.lua`) always opens the **parent** category (the about page) and then calls `expandMainCategory()` to expand the Blizzard Settings left-tree entry so every sub-page is visible. `expandMainCategory` walks `SettingsPanel:GetCategoryList():GetCategoryEntry(mainCategory):SetExpanded(true)` — `SettingsPanel` internals are private API, so the whole call is wrapped in `pcall`; if any of those calls disappears in a future patch, the panel still opens, just without the tree-expansion side effect.

The user picks the sub-page they want from the expanded tree. There is no "default sub-page" mechanism — the parent always opens, the tree always expands.

### The other door: the Blizzard AddOns sidebar

`OpenOptionsPanel`'s gate covers a bare `/at`, `/at config`, `/at options` and any `/run` caller, because they all go through it. It does **not** cover the **Settings → AddOns** sidebar, and that is a second door into the same pages: Blizzard shows the canvas frame directly, so the panel's `OnShow` is the only code that runs. A page that parks its own `OnShow` is therefore ungated on the one path a player is most likely to take mid-pull, and all three of this addon's pages did exactly that until the `SetRenderer` adoption.

Each page now declares its body through **`Helpers.SetRenderer(ctx, fn)`** (`libs/LibKa0s/Options.lua`) instead of setting `OnShow` itself. The library's `OnShow` builds the Defaults button, then — in combat — applies the **combat lock** (LibKa0s v1.46.1, options-ui-§2/§13): the page is **not** closed; it gets a gray cover (`ctx.__combatCover`, reading *"Settings are locked during combat."*), nothing renders, and one gray, `[AT]`-tagged `lib.STRINGS.COMBAT_LOCKED_NOTICE` line (*"settings are locked during combat — changes are refused until it ends"*) is printed per combat. Writes, the Defaults button and tab switches are refused until `PLAYER_REGEN_ENABLED`, which takes the cover down and draws the page from current state. The library watches `PLAYER_REGEN_*` only while one of its pages is on screen (`lib.__shownPages`). Nothing about the lock is this addon's, including its wording — adopting the helper is the whole of the fix, which is why no page carries a copy of the guard (options-ui-§2 forbids a second one on the settings surface). `/at config` itself is unchanged: `OpenOptionsPanel` still refuses in combat with `COMBAT_REFUSED`, above.

`SetRenderer` also owns **when** a page draws — first show, and again on the next show after `Helpers.RefreshAllPanels` marked it dirty while it was hidden (an on-screen page re-renders immediately). That replaced the per-page `rendered` one-shot flags, and it is why every renderer either opens with `Helpers.ClearScroll` or, like `RenderUnitPanel`, does its own.

`tests/test_realpages.lua` drives the General and Appearance panels' `OnShow` under a mocked `InCombatLockdown` and asserts both are covered, neither drew, the Settings window was **not** closed (no `SettingsPanel:Close`, no `HideUIPanel`), and exactly one `COMBAT_LOCKED_NOTICE` line was printed across both shows. The Profiles page is on the same helper but cannot be driven headless — AceDBOptions is absent in the harness, so the page self-skips — and `docs/smoke-tests.md` COMBAT-4 walks all three in the client.

## LSM swatch dropdowns

Texture / border / font select fields use `dialogControl = "Ka0sMedia_Statusbar"`, `"Ka0sMedia_Border"` or `"Ka0sMedia_Font"` on their schema row — all three live in `settings/Appearance.lua`: the statusbar ones in the Bar tab's Fill and Background subsections, the border one in its Border subsection, and the font one on the Text tab. `Helpers.RenderField` → `makeDropdown` asks the library which type the row draws, in `dropdownType` (`libs/LibKa0s/OptionsWidgets.lua`):

```lua
local function dropdownType(row)
    local asked = row.dialogControl
    if not asked or asked == "Dropdown" then return "Dropdown" end
    local mediaType = lib.__MediaWidgetType
    local picker = mediaType and mediaType(asked)
    if picker then return picker end
    return O.AceGUI:GetWidgetVersion(asked) and asked or "Dropdown"
end
```

The `Ka0sMedia_*` pickers are the library's (`libs/LibKa0s/OptionsMedia.lua`) and the only media pickers in the collection, by the owner's ruling of 2026-11-01. Each is AceGUI's stock `Dropdown` under a type name of its own: the closed row and every pull-out row draw the entry in its own face or beside its swatch, and the skin paints the row and its pull-out as a Dropdown, which is the reason for the ruling. LibSharedMedia-3.0 stays vendored because the pickers read their lists from it. AceGUI-3.0-SharedMediaWidgets is gone from this addon.

The dropdown's `values` table is supplied by `Helpers.LSMValues(mediaType)`, which returns a deferred closure that pulls the live `NS.GetLSM():HashTable(mediaType)` at dropdown-render time. Schema rows in `settings/Appearance.lua` set `values = NS.Helpers.LSMValues("statusbar")` (etc.) at file-load — the closure is then invoked by `makeDropdown`'s `valuesHash()` every time the dropdown re-renders, so newly-registered LSM media show up without an addon reload.

While a unit's *Use the skin's ...* companion is on, the pickers it governs (*Bar texture* and *Background texture* under the texture's, *Border style* and *Border thickness (px)* under the border's, *Font* under the font's) are disabled and show the skin's value; the stored pick stays in the profile and comes back when the box is unticked ([schema.md](./schema.md)). The color and shadow companions (*Use the skin's color*, *Use the skin's shadow*) gray nothing: a swatch stays live under options-ui-§17, and its tooltip says it is not read.

## About page (top-level "Ka0s Absorb Tracker")

`Helpers.BuildMainContent(ctx)` (defined in `settings/About.lua`, fired by the library from the main panel's first `OnShow` through the descriptor's `buildMain` hook — which resolves the member at call time precisely because `About.lua` loads *after* `settings/OptionsSetup.lua`) is one call to the library's own landing-page renderer, `Helpers.BuildLandingPage(ctx, SPEC)`. `About.lua` declares the spec; `LibKa0s-Options-1.0` draws it, and clears the scroll first — the page is re-rendered on every re-show after a refresh marked it dirty (a `/at set`, a panel edit, a profile change), so a renderer that only appended stacked a second copy of every block under the first. The spec produces three blocks in the AceGUI scroll:

1. **Logo.** `spec.logo` is `NS.Constants.LOGO_PATH` (`media/logos/absorbtracker.logo.tga`), drawn at `LAYOUT.LANDING_LOGO` (300×300), anchored TOPLEFT inside a full-width SimpleGroup.
2. **TOC `Notes` blurb** — full-width `Label` with `GameFontHighlight`, left-justified. `spec.notes` is a **function**, because the library resolves it at render time and the TOC field is not readable when the spec is declared at file scope. The Notes string is read through `NS.Meta` (`core/EnvSetup.lua`, the `LibKa0s-Env-1.0` seam).
3. **Slash Commands section** — a full-width `Heading` widget (`GameFontNormalLarge`) followed by one `Label` row per string returned by `NS.Slash:LandingRows()`, formatted `|cFFFFFF00/at <cmd>|r — |cFFFFFFFF<desc>|r`: gold command, an em dash with a **single** space either side, and a **white** description. That is `LibKa0s-Slash-1.0`'s one row formatter — literally the same function `/at help` prints through, minus the two-space chat indent, which belongs to the chat renderer because a settings-panel label sitting under a heading does not need one. So the about list and the help block cannot drift. The list itself is `NS.COMMANDS` (`settings/Slash.lua`), handed to the library rather than owned by it — as a `rows` function for the same reason `notes` is one: `NS.COMMANDS` keeps growing as later files load, so a re-render must re-read it.

## An upstream defect this addon used to work around

Kept because the shape recurs, and because a reader meeting the composed media rows should know
what they used to do. **It is history as of LibKa0s v1.26.0** — nothing in this repo works around
it any more.

`OptionsCompose` minor 2 and earlier declared every media-backed row as `values = function() return
O.LSMValues(kind) end` — a closure returning a **closure**, where the flow engine's `enumList` calls
it once and expects a table. It got a function, its `type(v) ~= "table"` arm answered an empty list,
and its own "no options" report was gated on `row.values == nil`, so the affected dropdowns rendered
**with nothing in them and nothing said why**. That was three rows per unit here: `barTexture`,
`border` and `font` — `bgTexture` is this addon's own hand-written row and sets its `values` directly,
so it was never affected.

`settings/Appearance.lua` corrected it on the rows it owned, with a `fixMediaValues` that re-pointed
each composed media row at `H.LSMValues(kind)`, and **not** in `libs/` — a downstream patch to a
vendored file is overwritten by the next re-vendor and takes the fix with it, so a defect there is
reported upstream and fixed there. That is what happened: minor 3 reads `O.LSMValues(kind)` once at
row-declaration time and assigns the deferred reader straight into `values`
(`libs/LibKa0s/OptionsCompose.lua`: `O.FontGroup`, `O.BorderGroup`, `O.BarGroup`), so `enumList`'s single unwrap now lands on a
table. The workaround and its three call sites were deleted in the v1.26.0 re-vendor.

The **contract** that replaced it is worth knowing, because breaking it fails silently rather than
loudly: a host supplying its own `O.LSMValues` must return **a function**
(the `O.LSMValues` CONTRACT comment in `libs/LibKa0s/OptionsCompose.lua`). Hand back a table instead and nothing errors — the row
simply freezes its media list at whatever was registered when the file loaded, so media registered
later never appears. This addon's `Helpers.LSMValues` returns a deferred closure and
`tests/test_data.lua` pins that ("LSMValues yields a self-keyed map of the live LSM hash table"). `tests/test_schema_integrity.lua` still asserts that every row carrying a
`dialogControl` answers a **populated** list; it is now the acceptance test for the upstream fix
rather than the guard on a local patch.

## See also

- [schema.md](./schema.md) — what a row in `NS.Schema` looks like and how it drives both the panel and the slash CLI.
- [profiles.md](./profiles.md) — how profile changes drive `RefreshOptionsPanel`.
- [midnight-quirks.md](./midnight-quirks.md) — patch-day breakage catalog.

## Fixed by design

Values the player cannot change, each on the owner's ruling. A settings review does not raise a row again until
its **Re-open when** happens (options-ui-§27).

| Element | Where | Fixed value | Why | Re-open when | Ruled |
|---|---|---|---|---|---|
| The bar at an amount of 0 | `modules/Display.lua:437` | stays on screen, empty | The amount can be secret in combat, and no addon may compare a secret with 0. | The client lets an addon show or hide a frame by a secret amount. | 2026-12-31, settings/2026-12-30 |
| A sound when a shield ends | none | no sound | The same secret amount: the addon cannot know that the shield ended (issue #16, declined). | The client gives a plain event or a sound hook for an absorb ending. | 2026-12-31, settings/2026-12-30 |
| Target and Focus bars with no target or focus | `modules/Display.lua:448` | hidden | There is no unit to read, and an empty bar would read as a target with no shield. | A player asks to keep the empty bar in place. | 2026-12-31, settings/2026-12-30 |
| Gap between the bar's edge and its fill and background | `modules/Bar.lua:452`, `modules/Display.lua:282` | fill 3 px; background a quarter of the border, at least 1 px | It keeps both inside the border's rounded corners. *Border offset (px)* moves the border itself. | A border style in the picker shows the fill outside its corners. | 2026-12-31, settings/2026-12-30 |
| How dark a class-colored background is | `core/Data.lua:258` | 20% of the class color | The fill stays readable over it. *Background color* takes any other color. | A player cannot tell the fill from the background with both class-colored. | 2026-12-31, settings/2026-12-30 |
| Amount text padding, gap and box width | `core/Constants.lua:117` | 4 px inside, 2 px outside, 200 px wide | The two text offsets move the text from there, and 200 px holds the longest short number at the largest font. | An amount is cut off at the largest font size. | 2026-12-31, settings/2026-12-30 |
| Start places of the bars | `modules/Display.lua:19` | a stack, 8 px apart plus the drag strips | It is only where a bar starts. The offsets and a drag place each bar. | A player asks for the bars to move as one group. | 2026-12-31, settings/2026-12-30 |
| Placeholder in the unlocked view | `modules/Display.lua:89` | 60% full, *Absorb* or *Heal absorb* | Sample data for placing a bar. It never shows in play. | The unlocked view cannot show a look a setting offers. | 2026-12-31, settings/2026-12-30 |
| Bars stay on the screen while dragged | `modules/Bar.lua:449` | always | A bar off the screen could not be grabbed again. | A player asks to park a bar partly off the screen. | 2026-12-31, settings/2026-12-30 |
| The bars lock when combat starts | `core/AbsorbTracker.lua:403` | always | A drag strip in combat would take clicks and cover the live amount. | The standard lets a preview run in combat. | 2026-12-31, settings/2026-12-30 |
| *Percentage of max health* while the client hides max health | `core/Data.lua:533` | the bar uses full max health | No addon may do arithmetic on a secret (owner's ruling, 2026-12-13). | The client offers a percent of a secret value. | 2026-12-31, settings/2026-12-30 |
