# Common tasks

Recipes for the routine modifications. For deeper context on any module, see [module-map.md](./module-map.md) and the per-topic docs.

## Add a new setting (General page — a flat, unit-agnostic global)

This recipe is for a **flat** setting like `locked` / `visibility` / `throttleWindow` — one that governs every bar at once and belongs on the General page. Note the one thing it is **not** for: the eight rows of the **Master controls** tab are options-ui-§15's canonical set, emitted by `H.MasterControls`, and that set may not be reordered, renamed or added to. For an appearance setting that should exist per unit, see [Add a per-unit setting](#add-a-per-unit-setting) below instead.

The schema-driven design makes a flat setting a one-row change. The widget on the General sub-page AND the `/at set <path>` CLI come for free.

1. **Pick a `path` and a default.** The `path` is the `db.profile` key (and the `/at set <path>` argument). The default goes in `defaults/Profile.lua`'s `NS.defaults.profile`, alongside the six existing flat globals (not inside `units`):

   ```lua
   -- defaults/Profile.lua
   NS.defaults.profile = {
       -- ... enabled, visibility, scale, alpha, locked, throttleWindow ...
       myNewKnob = 42,
       units = { ... },
   }
   ```

   `NS.flatDefaults` is an alias for `NS.defaults.profile`, so General's schema rows can read per-key defaults from it. `NS:RunMigrations` (core/Database.lua) backfills any missing profile key from `NS.defaults.profile` on load, so existing profiles pick up the new key automatically.

2. **Append a schema row** in `settings/General.lua`:

   ```lua
   -- settings/General.lua
   local _, NS = ...
   local flatDefaults = NS.flatDefaults

   NS.RegisterSchemaRows({
       -- ... existing rows ...
       { path = "myNewKnob", page = "general", group = "Behavior", subgroup = "Performance",
         order = 45, type = "number", label = "My New Knob", default = flatDefaults.myNewKnob,
         min = 0, max = 100, step = 1 },
   })
   ```

   `group` is the **tab** the row lands on, and the strip is the order each group's first row was registered — so reuse an existing tab name (`Behavior` here) unless the setting really is a new subject, and keep a group's rows contiguous. Give it the heading of its subject (`Performance` here, ahead of `Simulator`'s order 50): options-ui-§7 lets only a leading master switch sit unheaded. `Master controls` is not available: options-ui-§15 fixes that set. Use `flatDefaults.myNewKnob` for the `default` field — `defaults/Profile.lua` is the single source of truth for default values.

3. **Override `onChange` if the side effect isn't the default appearance refresh.** Most settings just need to re-apply appearance — the default `onChange` publishes the `APPEARANCE` message (→ `UpdateBarAppearance`). For settings that need a different reaction:

   ```lua
   onChange = function(v) NS.SomeOtherReaction(v) end,
   ```

That's it. The widget renders on the General sub-page on the next `/reload`; `/at set myNewKnob 75` works immediately; `/at get myNewKnob` and `/at list` show the new row; `/at reset myNewKnob` and `/at resetall` reset it via `ApplyDefault`. A panel widget, `/at set` and `/at reset` all write through the single seam `NS.SetByPath` (the reset by way of `NS.ApplyDefault`, which builds the copied default), so each one stores the value, logs the `[Set]` line, then fires the row's `onChange`.

`NS.ValidateSchema` (run once at panel-registration time) will warn in chat if the new row's `path` doesn't resolve against `NS.defaults.profile` — a cheap guard against typos between step 1 and step 2.

See [schema.md](./schema.md) for the full row grammar (knobs like `disabledIf`, `dialogControl`, `fmt`, `solo`).

## Add a per-unit setting

Appearance settings are per-unit (one set per `NS.Units.LIST` entry: the player, target and focus bars and their three heal-absorb peers) rather than a single flat schema row. Use this recipe instead of "Add a new setting" above when the new knob is a bar-appearance value that should exist for every bar (and mirror the same way the existing thirty-six do). If the knob belongs to a **font**, **border** or **bar** block, it is not a hand-written row at all: options-ui-§16 fixes those row sets and the composers emit them, so an addition goes in the composer's `spec.extra` — appended **after** the mandated rows, never interleaved. Add its key to `NS.Units.APPEARANCE_KEYS` too — `tests/test_units.lua` fails if you forget, which is the point: a key missing from that list renders and stores fine and is silently left out of the mirror.

1. **Add the key to `defaults/Profile.lua`'s `appearance()` factory** (not `NS.defaults.profile` directly — `appearance()` is called once per unit so no table gets shared across units):

   ```lua
   -- defaults/Profile.lua
   local function appearance()
       return {
           -- ... existing keys ...
           myNewKnob = 42,
       }
   end
   ```

2. **Add the key to `NS.Units.APPEARANCE_KEYS`** (`core/Units.lua`) — mirror resolution (`NS.Units.Get`) and `CopyFromPlayer` both walk this list, so a key left off it silently never mirrors or copies:

   ```lua
   -- core/Units.lua
   Units.APPEARANCE_KEYS = {
       "barTexture", "bgTexture", "border", "borderSize", "borderColor",
       "font", "fontSize", "fontFlags", "fontShadow", "fontColor",
       "barWidth", "barHeight", "barAlpha",
       "barColor", "bgColor",
       "useClassColorBar", "useClassColorBg", "useClassColorBorder", "useClassColorText",
       "barTextureFromSkin", "borderFromSkin", "fontFromSkin",
       "barColorFromSkin", "bgColorFromSkin", "borderColorFromSkin", "fontColorFromSkin",
       "fontShadowFromSkin",
       "strata", "borderOffset", "fillDirection",
       "textPosition", "textOffsetX", "textOffsetY",
       "barMaxMode", "barMaxValue", "barMaxPercent",
       "myNewKnob",
   }
   ```

3. **Add the row inside `addUnitRows(unit)`** (`settings/Appearance.lua`) — the loop that already calls it once per `NS.Units.LIST` entry picks the new row up automatically. Put it with its tab's other rows: `group` is the tab, `subgroup` the heading inside it, tabs are drawn in the order each group's first row was registered, and a group's rows must stay **contiguous**. Each subsection owns an `order` range (on Size and position: Size 10-20, Position 50+, Layer 80+; on Bar: Fill 100+, Background 200+, Border 300+), so give a new row an `order` inside its subsection's range or its heading prints twice.

   ```lua
   -- settings/Appearance.lua, inside addUnitRows(unit)
   {
       path    = p .. "myNewKnob",   -- p = "units." .. unit .. "."
       page    = "appearance",
       unit    = unit,
       group    = "Size and position",
       subgroup = "Size",
       order    = 30,
       type    = "number",
       label   = "My New Knob",
       default = unitDefaults.myNewKnob,
       min = 0, max = 100, step = 1,
       shownWhen = whenUnlinked,     -- a linked key on Size and position only; see below
   },
   ```

That's it. `NS.Units.Get(unit, "myNewKnob")` reads it mirror-resolved; `/at set units.target.myNewKnob 10` and `/at get units.focus.myNewKnob` work immediately; `/at reset units.target.myNewKnob` resets that one unit's copy, and the Appearance page's Defaults button resets it across every bar; `Helpers.RenderUnitPanel` renders it on the tab its `group` names, for whichever unit the Unit picker has selected. While that unit mirrors the player, Bar and Text draw the hint in place of all their rows, so a row there needs nothing more; Size and position still draws the bar's own Position and Attach rows, so a linked key on that tab hides itself with `shownWhen = whenUnlinked`, the local at the top of `addUnitRows`. If the new key is a count in `docs/schema.md`'s page → tab table, update that and the matching case in `tests/test_schema.lua`.

`NS.ValidateSchema` will warn in chat if the path (`units.<unit>.myNewKnob`) doesn't resolve against `NS.defaults.profile` — a cheap guard against forgetting step 1 or getting the factory vs. `NS.defaults.profile` distinction backwards.

## Add a new sub-page

When a logical group of settings outgrows an existing page (or doesn't fit any of General / Appearance), add a new `settings/<NewPage>.lua`.

1. **Create `settings/<NewPage>.lua`** with the standard shape:

   ```lua
   -- `_`, not `addonName`: a settings page never reads the addon folder name, and binding a
   -- local nothing reads is a `211` that lint reports (see docs/module-map.md, "The `NS` bus").
   local _, NS = ...
   local flatDefaults = NS.flatDefaults

   NS.RegisterSchemaRows({
       { path = "newKnob1", page = "newpage", group = "Section",
         order = 10, type = "bool",
         label = "New Knob 1", desc = "...",
         default = flatDefaults.newKnob1 },
       -- ...
   })

   local function build(mainCategory)
       if not (Settings and Settings.RegisterCanvasLayoutSubcategory) then
           return nil
       end

       local H   = NS.Helpers
       local ctx = H.CreatePanel("AbsorbTrackerNewPagePanel", "New Page", {
           pageKey         = "newpage",
           defaultsButton  = true,
           defaultsTooltip = "Restore every New Page setting on this profile to its addon default.",
       })
       -- Parked, not wired: the button does not exist until the panel's first
       -- OnShow (Helpers.EnsureDefaultsButton), which attaches this.
       ctx.panel.defaultsOnClick = function()
           H.RestoreDefaults("newpage", ctx)
       end

       -- SetRenderer, never a hand-wired ctx.panel:SetScript("OnShow", ...). The library owns
       -- that script: it builds the Defaults button, and in combat it COVERS the page and draws
       -- nothing until combat ends (the combat lock, options-ui-§2/§11). The Blizzard
       -- AddOns sidebar opens a canvas without going through NS.OpenOptionsPanel, so a page holding its own OnShow has no
       -- combat guard on the one path a player takes mid-pull.
       --
       -- It also owns WHEN, so there is no `rendered` one-shot flag: first show draws, and a page
       -- flagged dirty by a refresh while it was hidden draws again on its next show. Deferring to
       -- first show is still right for the original reason too -- build runs at PLAYER_LOGIN when
       -- ctx.body has 0 width, and AceGUI lays children out against the current width.
       H.SetRenderer(ctx, function(c)
           -- ClearScroll leads, because that second draw is reachable and RenderTabbedSchema
           -- APPENDS. Skipping it is how a page grows two of every control.
           H.ClearScroll(c)
           -- RenderTabbedSchema, not RenderSchema: a `group` is a TAB (options-ui-§13), and
           -- the strip's order is the order each group's FIRST row was registered. A page
           -- with fewer than two groups falls back to RenderSchema and draws no strip --
           -- that is the library's behavior, not a bug.
           H.RenderTabbedSchema(c, "newpage")
       end)

       return Settings.RegisterCanvasLayoutSubcategory(
           mainCategory, ctx.panel, "New Page")
   end

   if NS.RegisterOptionsPage then
       NS.RegisterOptionsPage("newpage", "New Page", build)
   end
   ```

2. **Add the file to `AbsorbTracker.toc`** in the `# Settings` block, after `settings/OptionsSetup.lua` (which publishes `NS.Helpers`) and `settings/UnitPanel.lua`. **This is a hazard, not a preference**: a page file evaluates `NS.Helpers.LSMValues(...)` inside its schema-row literals at *file load*, so a page placed above `OptionsSetup.lua` aborts mid-load and takes its whole schema block with it — `/at list`, `/at set`, `/at reset` and the profile defaults all silently lose those paths. That is the exact failure `tests/test_perf.lua`'s `loadDegraded()` guards against. Registration order in the queue determines tree order, so place the line where the page should appear in the Settings tree:

   ```
   settings\General.lua
   settings\Appearance.lua
   settings\NewPage.lua
   settings\Profiles.lua
   ```

3. **Add the corresponding defaults** to `defaults/Profile.lua`'s `NS.defaults.profile`.

4. **Update the allowed-page set so the new key is valid.**
   - `_validPages` in `settings/Schema.lua` — add `newpage`, otherwise `ValidateSchema` warns that
     every row on the page has an "invalid `page`".
   - Add it to `PAGE_ORDER` in `settings/Slash.lua` if you want `/at list` to group its rows. (There
     is no `RESET_PAGES` any more: `/at reset` takes a setting path, not a page. A page is reset by
     its own Defaults button.)

The Blizzard Settings tree shows the new sub-page under "Ka0s Absorb Tracker" on next `/reload`.

## Troubleshoot the LSM dropdowns

If the texture / border / font dropdowns only show Blizzard's built-in fallback constants (`Blizzard Raid Bar`, `Blizzard Tooltip`, `Friz Quadrata TT`) plus the shared Ka0s entries, and not the full SharedMedia catalog:

**The Ka0s entries are the new floor, and they are not evidence LSM is healthy.** `core/MediaSetup.lua` calls `Media.RegisterLSM(addonName)` at file load, which registers the LibKa0s payload's fonts (`JetBrains Mono` among them) and its statusbar textures under their catalog names. So a dropdown carrying those names but nothing else means LSM *is* loaded — otherwise `RegisterLSM` returns `0, 0` and registers nothing — and the missing entries are somebody else's. Conversely, a dropdown with **no** Ka0s names at all is the stronger symptom: either LSM never loaded, or `core/MediaSetup.lua` is not in the TOC ahead of `core/Constants.lua`.

1. **Confirm LSM is loaded** in-game with `/dump LibStub("LibSharedMedia-3.0", true)`. A non-nil result means the lib is present.
2. **Confirm `NS.ClearLSMCache` ran.** It fires once in `OnEnable` (core/AbsorbTracker.lua, PLAYER_LOGIN timing); if the addon loaded before another addon registered fresh LSM entries, the cache stays warm with the pre-registration view. Force a re-cache with `/reload`. `NS.GetLSM` / `NS.ClearLSMCache` live in `core/Data.lua`.
3. **Confirm `dialogControl` is set on the schema row.** Without `dialogControl = "Ka0sMedia_Statusbar"` (or `_Border` / `_Font`), the panel renderer creates a plain AceGUI `Dropdown` instead of the previewing picker. LSM-backed rows also set `values = NS.Helpers.LSMValues("statusbar")` (or `"border"` / `"font"`).
4. **Confirm the picker registered.** `/dump LibStub("LibKa0s-Options-1.0").__MediaWidgetType("border")` answers `Ka0sMedia_Border`. The pickers live in `libs/LibKa0s/OptionsMedia.lua` and are built on AceGUI's own stock `Dropdown`, so a nil answer means that file or AceGUI's Dropdown did not load, and every media row then draws a plain `Dropdown`: the option still works and only the previews are lost.

If the dropdowns show *some* entries but not all, check that the contributing addon registers its assets with `LibStub("LibSharedMedia-3.0"):Register("statusbar", "name", path)` — some addons declare assets differently and the registration call gets missed.

## Bump the Interface line

When a new retail patch ships:

1. Open `AbsorbTracker.toc`.
2. Replace the Retail number, the first on the `## Interface:` line (`120107, 16001` today; the second is WoW Forever's), with the new build (e.g. `120107` → `120200`). The value is `(major * 10000) + (minor * 100) + patch` for the current Live Servers patch. A WoW Forever patch moves the second number the same way.
3. Test in-game on the new patch — see [smoke-tests.md](./smoke-tests.md) for the full manual QA recipe.
4. Commit. **Don't bump the addon version** — Interface compatibility is independent of addon version. The user decides when to cut a release.

If the new patch *breaks* the addon, note the regression in README's troubleshooting section.

See also: the `/dev-copilot:wow-bump-interface` skill for the automated version of this.

## Run the test gate

This addon has a headless test harness under `tests/` — any doc claiming "no automated tests" is stale. Run the green gate before you consider a change done:

```sh
lua tests/run.lua      # every suite (the list and the count: docs/test-cases.md)
KA0S_KIT_CLIENT=forever lua tests/run.lua   # the same suite under the WoW Forever kit profile
lua tests/run.lua --jobs auto   # both again sharded (add KA0S_KIT_CLIENT=forever); every suite stands on its own, see docs/testing.md
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .   # must be 0 warnings / 0 errors
luac -p <changed.lua>  # bytecode-parse each file you touched
```

`tests/run.lua` derives the addon's load list from `AbsorbTracker.toc` and loads it — after the vendored `libs/LibKa0s/*.lua` — through `tests/_kit/loader.lua`, against `tests/_kit/mock_base.lua` plus this addon's own `tests/wow_mock.lua` overlay. Then `NS:InitDB()`, then the `test_*.lua` suites. `tests/_kit/` is the shared harness vendored from LibKa0s and must stay byte-identical to it.

**When behavior changes, extend the suite.** The suites a change most often extends are below; every suite and what it covers is in [module-map.md → tests/](./module-map.md#tests--headless-harness), and the run order and case counts are in [test-cases.md](./test-cases.md):

| Suite | Covers |
|-------|--------|
| `tests/test_loadorder.lua` | The four load lists cannot drift from the TOC — `tocFiles()`'s derivation, the runner's list, `tests/perf.lua` still deriving, and (because the TOC reaches the library through an XML the loader cannot read) that both runners load every file `libs/LibKa0s/LibKa0s.xml` lists, in its order. Plus the strict LibStub mock. |
| `tests/test_schema.lua` | schema shape, `ValidateSchema` (errors / resolved / missing), `SetByPath`, `ApplyDefault`, formatters/parsers |
| `tests/test_schema_integrity.lua` | what every live schema row must hold: a label, a tooltip, a default that matches `defaults.profile`, a range or a values source, a `group`, a class-color companion for each color |
| `tests/test_layoutguard.lua` | The settings-layout guard (item 020): every stored path's type, page, default and range, written out literally as they stood before the layout pass, so a key, default or range drift, or an added or lost setting, fails by name |
| `tests/test_database.lua` | `InitDB`, `RunMigrations` idempotency, flat + per-unit backfill, schemaVersion v1→v2→v3 migration (v3 lifts pre-v3 flat keys onto `profile.units.player`), the per-profile lift across **every** saved profile, and the `OnProfileChanged` lift for a profile restored after the upgrade |
| `tests/test_envsetup.lua` | The `LibKa0s-Env-1.0` seam: `NS.Meta` / `NS.Version`, the folder name it passes, and its no-library fallback |
| `tests/test_coresetup.lua` | `core/CoreSetup.lua`: `NS.IsConcatSafe` / `NS.SafeToString` really are `LibKa0s-Core-1.0`'s own functions, `NS.Print` carries the `[AT]` tag and survives a secret arg, `NS.Format` formats its parts into one tagged line live and degraded, `NS.Print` is `NS.Util.print` (one object), and the degraded load with `libs/LibKa0s/` absent |
| `tests/test_mediasetup.lua` | The `LibKa0s-Media-1.0` seam (`core/MediaSetup.lua`): `NS.Icon` answering the vendored, **extensionless** path and `nil` for a name the library does not ship, `NS.MediaFont` and its `FONT_MONO_NAME` pairing, every mark this addon's windows draw existing in the catalog *and* on disk in the vendored copy, the folder name reaching the library, `RegisterLSM` at file load, and the degraded install where there is no art and that is not an error |
| `tests/test_debuglog.lua` | This addon's side of the debug console: `FONT_MONO` resolving through the Media seam, the descriptor's `addonName` (the folder name, which is not the frame name), the descriptor's flag seam (`NS.State.debug`, with no second copy inside the library), `NS.Debug` reaching the shared buffer, the window title, the three `/at debug` forms, and the `[Init]` summary. The console itself — formatters, buffer cap, enable seam, window, checkbox contract — is `LibKa0s-DebugLog-1.0` and is tested in the LibKa0s repo |
| `tests/test_slash.lua` | `NS.COMMANDS` dispatch through `LibKa0s-Slash-1.0`: a bare `/at` opening the panel through `config`, the `/at help` index, the unknown-verb path, `/at version`, the schema verbs' wiring (`get`/`set`/`list`, the mandated color scheme, path case preserved, out-of-range clamping), the `/at options` alias, and the `/at config` combat gate. The dispatch algorithm, the formatters and the parser are the library's and are tested in the LibKa0s repo |
| `tests/test_timer.lua` | `NS.RequestRepaint` coalescing + `throttleWindow` delay, event-handler repaint wiring |
| `tests/test_visibility.lua` | `NS.ShouldShowBar` / `NS.ApplyVisibility` ladder (the stand-down latch, driven by `enabled` through `NS.SetByPath` / per-unit `enabled` / the `visibility` dropdown / target-focus `UnitExists`), `OnEnterCombat` + `OnLeaveCombat` + `OnUnitSwap` visibility+repaint, and the options-ui-§2 guarantee that `OnLeaveCombat` never auto-opens `/at config` (no defer-and-replay) |
| `tests/test_bus.lua` | `NS.bus` / `NS.NewBusTarget` / `NS.MSG` catalog, per-target subscribe + unregister, two receivers of one message both firing (anti-pattern #33), and `REPAINT`/`APPEARANCE`/`VISIBILITY`/`POSITION` routing to their consumers (each fanning out over `NS.ForEachUnit`) |
| `tests/test_data.lua` | `GetSetting` and the `SetByPath` write it pairs with (profile read, dotted-path resolution, `flatDefaults` fallback, no-DB degradation), the per-unit LSM texture/border/font fetchers and their fallbacks, `ClearLSMCache`, `Helpers.LSMValues`, and the per-unit class-color resolvers |
| `tests/test_display.lua` | `NS.ForEachUnit`, `NS.DefaultPosition`, `RestoreBarPosition`, `UpdateBarAppearance` (size, backdrop insets, nil-then-set refresh, lock, font, mirror-resolved reads), `UpdateAbsorbBar` (hidden / `testHoldUntil` early-outs, max-health scaling, a secret absorb and max health on the kit's `T.secret`, `NoteRepaint`) — all per unit |
| `tests/test_display_preview.lua` | the unlocked placeholder, the `/at debug hold` window and its expiry, and what locking and unlocking do in and out of combat |
| `tests/test_draghandle.lua` | The unlocked drag affordance: the bar body's own drag and its save to its own unit; each bar's `LibKa0s-Widgets-1.0` `DragHandle` (spec, shown only while unlocked, width, `canDrag` on the lock, drop saving through the same writer, both tooltips and their placement attached above the strip by the library; the close mark on every strip, its click turning off that one bar through `NS.SetByPath` and printing the way back); and the degraded load with no widget — no handle, nothing raised, the body still draggable |
| `tests/test_helpers.lua` | This addon's side of the `LibKa0s-Options-1.0` seam, driven through `NS.Helpers` (which *is* the library instance): `CreatePanel` + the panel registry, the lazy Defaults-button declaration, and `RestoreDefaults` / `RestoreAllDefaults` (a profile reset, via the descriptor's `resetProfile`) / `RefreshAllPanels`. The shell's own algorithms are tested in the LibKa0s repo |
| `tests/test_panelpages.lua` | The rendered settings pages, peeled out of `test_helpers.lua` under `layout-§1`: `settings/UnitPanel.lua`'s per-unit Appearance page (Unit picker, chrome block, mirror controls, tab strip) and the General page's Reset position button with `/at resetposition` beside it |
| `tests/test_panelmirror.lua` | The Appearance page's mirror half, peeled out of `test_panelpages.lua` under `layout-§1`: the chrome block's refresher, its re-entrancy guard and failure report, the two-tier refresher, the refresher surviving a tab click, the `Link` group kept off the strip, and the hidden page's lazy rebuild |
| `tests/test_slashcmds.lua` | The remaining `/at` verbs: lock/unlock/toggle, update, `reset` (one setting path — usage, an unknown path, one row reverted with its neighbors untouched, and the argument NOT lower-cased)/resetall/resetposition (all units), get/set failure paths (fully-qualified only), the mirror note and the About page's rows going through the same formatter as `/at help` (`enable`/`disable` and the disabled gate live in `tests/test_slashgate.lua`, `/at profile` in `tests/test_slashprofile.lua`, `/at perf` in `tests/test_perfcmds.lua`, `/at debug hold` in `tests/test_debughold.lua`) |
| `tests/test_slashgate.lua` | `/at enable`, `/at disable` and the disabled gate, peeled out of `test_slashcmds.lua` under `layout-§1`: the write through the Enable row, the live-verb list and the refusal line. |
| `tests/test_slashprofile.lua` | The `/at profile` sub-dispatcher, peeled out of `test_slashcmds.lua` under `layout-§1`: list/current/use/new/copy/delete/reset with their usage lines and refusals, the bare-name switch (case, quotes, combat, already-current), the log line each profile act leaves, and the no-AceDB fallback |
| `tests/test_disabled.lua` | The `slash-commands-§7` conformance suite: disabling through `NS.SetByPath` leaves **nothing registered** (events, unit events, bus messages), no timer armed and every bar hidden, all read from the kit's recording mocks rather than a handler's return value; baseline events fired anyway write, print and show nothing; every reserved verb and the bare `/at` answer while only feature verbs refuse, and both diagnostics forms reach `RunDiagnostics`; the launcher's left click opening the panel and its menu graying Locked while Enabled stays live; re-enable rebuilds from current settings; and the `disabled` / `perf` holds in both orders |
| `tests/test_diagnostics.lua` | This addon's half of the diagnostics report (debug-logging-§14): the `diagnostics` row, every DX-AT section for every unit, the `sim` section idle and running (TS-6), changed rows as `path = value (default)`, a secret absorb printing `<secret>`, the stood-down wording, sections that change nothing while the run turns logging on for the session, the media rung read off LSM, rejected events folded in, a raising section costing one line, the capped ending, the localized chat line, the whole report filling the console a step a frame with the queued chat line (LibKa0s#154), a stand-down stopping a filling report, and the library-absent arm. The dispatcher contract is the kit's `test_diagnostics_contract.lua`, wired through `Kit.diagnostics` in `tests/run.lua`. |
| `tests/test_debugcoverage.lua` | The debug log's coverage and quiet steady state (debug-logging-§8, §9): the library's `[Lifecycle]` stand-down and stand-up edges and the `[Life]` teardown and rebuild lines, the `[World]` kind, the `[Combat]` re-lock, the `[Absorb]` readable/secret edge, a `/at debug hold`'s held and released lines, the `[Cmd]` (the library's dispatcher refusals and this addon's own) and `[Set]` refusals naming their guard, the Options combat lock's `[Cfg]` refusal once per combat, the `[Init]` dependency and enable-state suffix, and each caught error once (the console's change gates, re-armed by Clear); plus every repeating path driven with no change appending nothing |
| `tests/test_perfcmds.lua` | The `/at perf` sub-verbs, peeled out of `test_slashcmds.lua` under `layout-§1`: each sub-verb reaching the right probe call, where its output lands (console vs chat vs copy window), the panel as the entry point, and a panel click printing what typing the same command prints |
| `tests/test_debughold.lua` | `/at debug hold <value> [secs]`, the value hold that used to be the `test` verb: the usage line for a bad value or a duration outside 0.5 to 60, a fractional duration announced as typed, the every-bar-disabled refusal, the paint, the hold window and its scheduled expiry, re-locking clearing it, the hold's own disabled gate, its stand-down gate (a perf capture's suspend refuses it and arms no timer), and the old `test` verb answering `unknown command` |
| `tests/test_widgets.lua` | Schema-row → AceGUI widget translation as this addon's rows exercise it: the widget makers reached by `RenderField` dispatch, `SessionCheckbox`, and `RenderRows`/`RenderSchema` layout (`skipRender` rows omitted). The flow engine itself belongs to `LibKa0s-Options-1.0`; what this asserts is that our rows drive it into the layout we expect |
| `tests/test_realpages.lua` | The real settings pages driven through their deferred `OnShow`, peeled out of `test_widgets.lua` under `layout-§1`: subcategory registration, the Profiles self-skip, the combat cover, the Defaults button, the tab strips and About. |
| `tests/test_perf.lua` | This addon's side of the `LibKa0s-Perf-1.0` harness (issue #17): `core/PerfSetup.lua`'s descriptor is well-formed, the bracket call sites (silent when off), and suspend/resume through the `perf` hold on the lifecycle latch (the `ShouldShowBar` step-0 latch rung, event teardown/restore, `RequestRepaint` no-op, `CancelPendingRepaint`). The probe's own bucket accounting, `EncodeJSON`, `BuildRecord`, the capture ring, and `FormatReport` are tested in the LibKa0s repo, not here |
| `tests/test_units.lua` | `core/Units.lua`: `LIST`/`LABEL`, `IsEnabled`/`IsMirrored`/`SourceUnit` (player never mirrored), the mirror-resolved `Get`, `Position`/`SetPosition` (never mirrored), `CopyFromPlayer` (deep-copy + mirror clear, `position`/`enabled` untouched, and one write per appearance key, plus the mirror clear, through `NS.SetByPath` — and the only place `DeepCopy` is exercised) |
| `tests/test_optionssetup.lua` | `settings/OptionsSetup.lua` as a **file** — the descriptor's half of the reset contract and the degradation stub, the panel toolkit itself being `LibKa0s-Options-1.0`'s to test: the live and degraded builds veto the same rows from Reset All, the stub publishes all six members reached at *file load* (`LSMValues` plus the five composers, each hollow), LibKa0s v1.77.0's five members (`KeybindingsTab`, `KeybindRows`, `KEYBINDS_UNCHANGED`, `StrataTooltip`, and `ResetAllTooltip` answering only the caller's tail) and v1.78.0's and v1.79.0's four skin members (`AppearanceTab`, an inert entry with the library's key and label, `AppearanceRows`, `SkinPicker` and `HideSkinPicker`) answer inert, the degraded `enable`/`disable`/`unlock` verbs still reach the store and the host's reactions through the `writeThrough` list, the stub keeps no private copy of the library's layout constants, and `PARENT_TITLE` reaches the library through `descriptor.parentTitle`, and the descriptor passes the folder name as `addonName` with its `info` art on disk (LibKa0s#42) |
| `tests/test_docs.lua` | The shipped prose, where it is checkable: `README.md` carries no angle-bracket argument placeholders (CurseForge strips them, backticks included), `## Reporting a bug` is the standard's text with `/at` and sits where the standard puts it, and US English across every authored string and comment in the addon's own files. `libs/`, `tests/_kit/` and the frozen dated bundles under `docs/` are out of scope by design |
| `tests/test_ltrap.lua` | The `L` trap across all five LibKa0s seams: a source check that fails on any `L =` whose value can evaluate to `NS.L` (which answers every key, so it would render raw SCREAMING_SNAKE in game only), a non-vacuity case on `locales/enUS.lua`, three library-regression cases handing DebugLog / Slash / Perf the fallback-table shape and requiring the built-in English back, and two tripwires (Core, Options) for the majors that cannot express the trap today |
| `tests/test_surface_parity.lua` | Every degradation stub carries the whole live surface, asserted as a **set** per seam (Core, DebugLog, Options, Slash, Launcher, Bus, Schema, Perf, Lifecycle, Widgets, Sim and Skin) via the kit's `assertSurfaceParity`. The degraded arm is a real load with `libs/` absent (`tests/degraded_env.lua`), never a hand-stub; live-only members are named in an `ignore` set with their reason (testing-§8) |
| `tests/test_vendor_sync.lua` | `libs/LibKa0s/` and `tests/_kit/` are exactly what LibKa0s published at the tag `CLAUDE.md`'s provenance line names. Compared against the **tag**, not upstream's working tree; the provenance line is an input, not a constant; a missing sibling checkout **skips with its reason** rather than passing. The comparator is `tests/_kit/vendor_sync.lua` — part of the payload it checks |
| `tests/test_lintconfig.lua` | The lint gate is a statement about the code, not the configuration: `.luacheckrc` sets no top-level `ignore`, switches no warning class off wholesale, narrows every `files[...]` ignore to a file or a name, and no source file carries a bare inline `-- luacheck: ignore`. The config is loaded as **Lua under a sandbox**, so what is inspected is the table luacheck obeys; it fails rather than skips when it cannot look |

Add a new setting or page? `test_schema_integrity.lua` already requires a label, a desc, a
default that agrees with `defaults.profile`, and (for numbers) a `min`/`max` bracketing that default —
so a half-wired row fails the gate on its own. New slash verb? Add a `test_slash.lua` (core dispatch) or
`test_slashcmds.lua` (verb behavior) case — or `test_slashprofile.lua` if it is a `/at profile` sub-verb, `test_perfcmds.lua` if it is `/at perf`. New core behavior? Prefer a new `tests/test_<area>.lua` wired into `tests/run.lua`.

## Measure performance

Neither harness is part of the green gate. Full protocol and caveats: [performance.md](./performance.md).

```sh
lua tests/perf.lua                                   # offline: counters asserted, timings reported
lua tests/perf.lua --label after-my-change \
    --out /tmp/at-offline-mine.json               # scratch: offline records belong to the run bundle
```

In-game, as a sub-verb of the debug suite:

```
/at perf             # opens the step panel - Start is clickable from it
/at perf start       # or begin a run directly (works with logging off)
/at perf measure a   # arm Experiment A - records while in combat
/at perf measure b   # arm Experiment B - same, and suspends the addon for you
/at perf finish      # end the run, save to AbsorbTrackerPerfDB, print the summary
/at perf cancel      # or abandon it - discards the run unsaved and restores the addon
/at perf show|hide|toggle   # drive the step panel; never touches the run
/reload                    # flush SavedVariables
```

Experiments are combat-gated, so the walk between pulls is never measured. There is no manual
suspend verb: `measure b` owns it, which is what keeps the two experiments differing by the addon
and nothing else.

Captures land in the `AbsorbTrackerPerfDB` global inside
`WTF/Account/<ACCOUNT>/SavedVariables/AbsorbTracker.lua` (note: the file is named after the **addon**,
not after the saved-variable globals). A capture worth keeping is committed as a frozen bundle under
[perf-analysis/](./perf-analysis/README.md) — `report.md`, a verbatim one-line `dump.json`, and
`ANALYSIS.md` — in a directory stamped from the record's own timestamp. Record schema and the
capture index: [perf-analysis/README.md](./perf-analysis/README.md).

**If you add a bracket to a hot path**, use the gated idiom exactly — anything else costs work when
capture is off, and `tests/perf.lua`'s `probeOverhead*` scenarios will fail:

```lua
local Perf = NS.Perf                       -- load-time upvalue, at the top of the file
local t0 = Perf.on and debugprofilestop()
-- ... work ...
if t0 then Perf.Note("myBucket", debugprofilestop() - t0) end
```

Add the bucket name to `NS.Perf.BUCKET_ORDER` or it records but never prints.

## Add a section to the diagnostics report

`/at diagnostics` (debug-logging-§14) is built on `LibKa0s-DebugLog-1.0`'s helper: the library
writes the markers, the identity header, the per-section `pcall`, the cap and the chat line, and
this addon supplies sections only. Writing any of those here is anti-pattern #90.

1. **Write the section in `modules/Diagnostics.lua`** as `local function mySection(out)`. Every line
   goes through `out:add(tag, fmt, ...)` (or `out:joined` / `out:list` for a list, which wrap and
   cap), with `%s` only: the library stringifies each argument through `SafeToString` first.
2. **Read, never write.** No setter, publish, repaint request, hold, timer, `Show`/`Hide` or
   `Clear`. If the state you need lives in a file-local, publish a read-only accessor next to it
   (the way `NS.IsRepaintPending` sits in `modules/Timer.lua`) rather than reaching in.
3. **Guard every number.** Test it with `out:readable(v)` before formatting or comparing it. An
   absorb or max-health value is never compared or converted at all: pass it through the file's
   `secretSafe`, which asks `NS.IsConcatSafe` and returns `NS.SECRET` (`<secret>`) otherwise.
4. **Say when it is stood down.** If the section reads machinery that stand-down releases, print
   one `stood down: ...` line while `NS.IsStoodDown()` is true.
5. **Add it to `SECTIONS`** in report order, then describe it in [debug.md](./debug.md)'s shape
   table, and extend `tests/test_diagnostics.lua` (the every-section case's `ONCE` and `PER_UNIT` lists hold one line from each section).

## Working conventions

- Replies are terse; cite code as `file_path:line`; no summary the diff already gives.
- Comment only the non-obvious *why* (an invariant, a Blizzard quirk, a constraint), never what
  well-named code does.
- Don't create docs or planning files unless asked.
- Line endings, the WSL mirrors and the vendored-payload rule: see [testing.md](./testing.md).

## See also

- [schema.md](./schema.md) — schema row grammar.
- [settings-panel.md](./settings-panel.md) — sub-page registration mechanics.
- [midnight-quirks.md](./midnight-quirks.md) — patch-day breakage catalog.
- [forever-quirks.md](./forever-quirks.md) — the WoW Forever catalog and the addon's own Forever quirks.
- [debug.md](./debug.md) — the diagnostics report, the `debug` words and the trace tags.
