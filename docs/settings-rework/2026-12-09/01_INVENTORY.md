# Settings rework 2026-12-09: inventory and diagnosis

Phase 1 of `/dev-copilot:wow-settings-rework` (dev-copilot 2.13.1), run against the whole panel.
This is the first settings-rework bundle in this repo, so there is nothing earlier to build on.

- **Standard:** Ka0s WoW Addon Standard **v2.128.0** (2026-12-08), read from the sibling
  `../WowAddonStandards` checkout at `913f5eb`. That checkout was clean, and its HEAD matched
  `git ls-remote origin master`. Sections read: `options-ui`, `skinning`, `preview-mode`,
  `launcher`, `savedvariables`, `localization`, `testing`, `documentation` and `anti-patterns`.
- **Library:** LibKa0s **v1.129.0**, vendored (`CLAUDE.md` provenance line).
- **Register read:** `docs/ARCHITECTURE.md` → `## Documented deviations` holds three rows:
  `architecture-§5`, `events-frames-taint-§8` and `localization-§1`. None of them touches the panel's
  layout. The `options-ui-§13` one-line-Behavior row retired on 2026-12-08 (ABT-8).
- **Source of truth:** the live schema. It was dumped by loading the TOC through the vendored kit
  (`tests/_kit/loader.lua`) and walking `NS.SchemaForPage`. It was not read off
  `docs/settings-panel.md`. **111 rows**: 25 on General, and 28 + 29 + 29 on Appearance for
  player, target and focus (only target and focus have the `mirror` row).

## 1.1 Row inventory

### Pages

| Page key | Title | Builder | Tabs, in strip order | Defaults button |
|---|---|---|---|---|
| (landing) | Ka0s Absorb Tracker | `BuildLandingPage` via `buildMain` | none (options-ui-§13 exemption) | none |
| `general` | General | `settings/General.lua` `build` | Master controls, Behavior, Skin (host tab, key `Appearance`) | `H.RestoreDefaults("general")` |
| `appearance` | Appearance | `settings/Appearance.lua` `build` → `H.RenderUnitPanel` | band (Unit picker and 3 acts), then Bar, Text | `H.RestoreDefaults("appearance")` + `H.ResetAllPositions()` |
| `profiles` | Profiles | `settings/Profiles.lua` (AceDBOptions) | none (options-ui-§13 exemption) | none (AceDBOptions' own) |

All three sub-pages register outside any `if Library then … end`. General and Appearance sit behind
`if NS.RegisterOptionsPage`, which the Options stub answers with a no-op. Profiles' builder returns
nil without AceDBOptions or AceConfigDialog, and that is a legitimate opt-out (options-ui-§5).
**Three sub-pages counting Profiles**, below options-ui-§4's five.

### General (`settings/General.lua`)

| Path | Page | Tab (`group`) | Subsection | Type | Flags | Read by | Surface it changes |
|---|---|---|---|---|---|---|---|
| `enabled` | general | Master controls | — | bool | composed | `NS.SyncEnabledHold` (`core/Lifecycle.lua`) | the whole addon (stand-down latch) |
| `visibility` | general | Master controls | — | string | composed | `NS.ShouldShowBar` (`modules/Display.lua`) | every bar's visibility (a decision) |
| `scale` | general | Master controls | — | number | composed | appearance pass (`modules/Display.lua`) | every bar's look |
| `alpha` | general | Master controls | — | number | composed | `NS.GetBarAlpha` (`core/Data.lua`) | every bar's look |
| `locked` | general | Master controls | — | bool | composed, `lockIsPreview` | `modules/Bar.lua`, `NS.ShouldShowBar`, `core/AbsorbTracker.lua` RelockForCombat | every bar's drag and its placeholder (the addon's test mode) |
| `state.sim` | general | Master controls | — | bool | composed, sessionOnly | `NS.IsSimMode` / `NS.ToggleSimMode` (`modules/Sim.lua`) | the sim window and session |
| `state.debugConsole` | general | Master controls | — | bool | composed, sessionOnly, own get/set | `NS.DebugLog:ConsoleCheckbox()` | the debug console window |
| `global.minimap.shown` | general | Master controls | — | bool | composed, global store, `resetExempt` | `NS.MinimapShown` / `NS.SetMinimapShown` (`core/Data.lua`) | the minimap button |
| `units.player.enabled` | general | **Behavior** | — | bool | **skipRender**, `alwaysPerUnit` | `NS.Units.IsEnabled`, `core/AbsorbTracker.lua` unit sync | the Player bar's existence. **Drawn in the Appearance band** |
| `units.target.enabled` | general | **Behavior** | — | bool | **skipRender**, `alwaysPerUnit` | as above | the Target bar's existence. **Drawn in the Appearance band** |
| `units.focus.enabled` | general | **Behavior** | — | bool | **skipRender**, `alwaysPerUnit` | as above | the Focus bar's existence. **Drawn in the Appearance band** |
| `throttleWindow` | general | Behavior | **— (unheaded)** | number | | `NS.GetThrottleWindow` (`modules/Timer.lua`) | repaint rate of every bar (performance) |
| `sim.stepDelay` | general | Behavior | Simulator | number | `validate` | `modules/Sim.lua` stepper | the simulator's pace |
| `skin.source` | general | Appearance (host tab "Skin") | — | string | skipRender | `NS.ApplySkinChoice` (`core/SkinSetup.lua`) | the skin owner, so every skinned surface |
| `skin.skin` | general | Appearance (Skin) | — | string | skipRender | as above | as above |
| `skin.ignorePanel` | general | Appearance (Skin) | — | bool | skipRender | `NS.ApplySkinIgnore` | the settings panel's look |
| `skin.ignoreFonts` | general | Appearance (Skin) | — | bool | skipRender | `NS.ApplySkinIgnore` | every font the library paints |
| `skin.font` | general | Appearance (Skin) | — | string | skipRender | `NS.ApplySkinOverride` | the skin's font (so every bar whose *Use the skin's font* is on) |
| `skin.texture` | general | Appearance (Skin) | — | string | skipRender | `NS.ApplySkinOverride` | the skin's texture (so every bar whose *Use the skin's texture* is on) |
| `skin.outline` | general | Appearance (Skin) | — | string | skipRender | `NS.ApplySkinOutline` | the outline of every bar's text whose *Font flags* is *From skin* |
| `skin.pickerSeen` | general | Appearance (Skin) | — | bool | skipRender, drawn by nothing | the first-run picker (`core/SkinSetup.lua`) | whether the first-run picker shows |
| `skin.fullSkinReset` | general | Appearance (Skin) | — | bool | skipRender, drawn by nothing, `resetExempt` | `core/Database.lua` | one-shot migration memory |

**Host tabs and hooks.**
- `opts.tabs = { SKIN_TAB }`, which is `H.AppearanceTab{ get, set }`, keyed `Appearance` and labeled
  `Skin`. It takes the place of the `Appearance` group in the strip (`collectTabs`, below), and is
  last because the page has no Keybindings tab (skinning-§3; the repo has no `Bindings.xml`).
- `afterGroup = { [H.MASTER_GROUP] = masterTail }` draws the *Reset position* / *Reset all settings*
  pair.
- The Defaults tooltip reads *"Restore every General setting on this profile to its addon default,
  including which bars are shown."*
- **Measured blast radius** (probe through the harness): General's Defaults resets the per-unit
  enables, and it also resets every `skin.*` row except `fullSkinReset`. That covers the skin choice,
  the Scope, the overrides, the outline and `skin.pickerSeen`.

### Appearance (`settings/Appearance.lua`), per unit; the target view shown

| Path (`units.target.` …) | Tab (`group`) | Subsection | Type | Flags | Read by | Surface it changes |
|---|---|---|---|---|---|---|
| `barWidth`, `barHeight` | Bar | Size | number | | `modules/Display.lua` | this bar's frame |
| `position.x`, `position.y` | Bar | Position | number | `H.PositionBlock`, own get/set, `commitOn = "change"`, `alwaysPerUnit` | `NS.Units.Position`, `MSG.POSITION` | this bar's place on screen |
| *(button)* Reset position | Bar | Position | — | `afterSubgroup` hook `NS.PositionResetHooks[unit]` | `Helpers.ResetUnitPosition` | this bar's place |
| `barTexture` | Bar | Fill | string | composed, `disabledIf = barTextureFromSkin` | appearance pass | fill |
| `barAlpha` | Bar | Fill | number | composed, host tooltip | `NS.GetBarAlpha` | **the whole bar** (fill, background, border, text) |
| `barColor` / `useClassColorBar` | Bar | Fill | color / bool | composed, `classColorSource = unit` | `core/Data.lua` color getters | fill |
| `barTextureFromSkin` | Bar | Fill | bool | composed companion | appearance pass | **fill and background** texture |
| `barColorFromSkin` | Bar | Fill | bool | host `extra` | color getters | fill |
| `bgTexture` | Bar | Background | string | `disabledIf = barTextureFromSkin` (Fill's companion) | appearance pass | background |
| `bgColor` / `useClassColorBg` | Bar | Background | color / bool | `H.ColorPair`, `classColorSource = unit` | color getters | background |
| `bgColorFromSkin` | Bar | Background | bool | host `extra` | color getters | background |
| `border`, `borderSize` | Bar | Border | string / number | composed, `disabledIf` (fn) | appearance pass | border |
| `borderColor` / `useClassColorBorder` | Bar | Border | color / bool | composed, `classColorSource = unit` | color getters | border |
| `borderFromSkin`, `borderColorFromSkin` | Bar | Border | bool | composed companion / host `extra` | appearance pass | border |
| `font`, `fontSize` | Text | — | string / number | composed, `font` has `disabledIf = fontFromSkin` | appearance pass | the absorb text |
| `fontColor` / `useClassColorText` | Text | — | color / bool | composed, `classColorSource = unit` | color getters | the absorb text |
| `fontFlags`, `fontShadow` | Text | — | string / bool | composed, *From skin* flags | appearance pass | the absorb text |
| `fontFromSkin`, `fontColorFromSkin`, `fontShadowFromSkin` | Text | — | bool | composed companion / host `extra` | appearance pass | the absorb text |
| `mirror` (target, focus) | Link | — | bool | skipRender, `alwaysPerUnit`. **Drawn in the band** as *Link to Player* | `NS.Units.IsMirrored` | which unit's appearance keys this bar reads |

**Host tabs, hooks and the band** (`settings/UnitPanel.lua`).
- One `H.PageHeader` block of four quarter cells: the **Unit** picker, then *Enable this unit*,
  which writes `units.<unit>.enabled` (**stamped General**), then *Link to Player*
  (`units.<unit>.mirror`), then *Copy from Player*.
- The strip comes from `H.RenderTabbedSchema` with `untabbedSkipRender`, which keeps `Link` off the
  strip, plus `disabledFor` / `disabledReplaces` for the linked hint, `rerender` and `afterSubgroup =
  { Position = NS.PositionResetHooks[unit] }`.
- The Defaults tooltip reads *"Restore every Appearance setting on this profile to its addon default,
  on every unit, and put every bar back in the default stack. Which bars are shown is reset by the
  General page's Defaults."*

**Line count on the Bar tab** (player): Size 1, Position 1 plus the button, Fill 3, Background 3,
Border 3. That is **11 lines, a button and five headings**. Text: 4.5 lines, no headings.

### Library drop-ins

| Drop-in | Where its `page`, `group` and words come from |
|---|---|
| `H.MasterControls` | the host passes `page = "general"`. Group `H.MASTER_GROUP` (*Master controls*). Labels and tooltips are the composer's, plus `notes.locked` and `lockIsPreview`. The *Reset position* tooltip is the composer default *"Move the frame back to where it started."* (`libs/LibKa0s/OptionsComposeMaster.lua:238`), because the host passes no `resetPositionTooltip` |
| `H.AppearanceTab` | key `Appearance`, label `Skin`, every word the library's (skinning-§3) |
| `H.PositionBlock` | the host passes `page`, `group = "Bar"` and tooltips. Subgroup `Position` by default. The button text is the default *Reset position*, because the host passes no `resetText` (`libs/LibKa0s/OptionsCompose.lua:732`) |
| `H.BarGroup`, `H.BorderGroup`, `H.FontGroup`, `H.ColorPair` | the host passes page, group and subgroup. Labels are the composer's. Tooltips are the composer's, except `barAlpha`, `barTextureFromSkin`, `borderSize` and `borderStyleFromSkin` (host `tooltips`) |

### Duplicates

- **No control is drawn twice.** The keybinding editor does not exist, because there is no
  `Bindings.xml`. The skin picker exists once, as the Skin tab, plus the first-run picker, which is a
  window and not a settings surface.
- **Two buttons share one label**, *Reset position*. General's (Master controls,
  `Helpers.ResetAllPositions`, **every bar**) and Appearance's (Bar > Position,
  `Helpers.ResetUnitPosition(unit)`, **this bar**) differ in blast radius. `git log -S` on
  `PositionResetHooks` leads to ATF-03 (owner feedback of 2026-11-23). The label was the composer's
  default rather than a decision.

### Location strings and dependent tails

- `Multiplied by Master scale on General > Master controls.` (`barWidth`, `barHeight`) and
  `Multiplied by Master opacity on General > Master controls.` (`barAlpha`). These are correct per
  options-ui-§21, because the addon has no General tab, so the bare `General > …` form applies.
- `bgTexture`: *"Not read while Use the skin's texture (Fill) is on."* The parent sits on the same
  tab, in another subsection.
- `fontFlags` (composer words): *"From skin follows the Font outline setting on this addon's Skin
  tab."* This is not in the `<Page> > <Tab>` form.
- Chat line and strip tooltip (`locales/enUS.lua:59-65`, `modules/Bar.lua:62`, `:115`, `:178`):
  *"Re-enable it on the Appearance page or with /at toggle %s."* and *"Click to open this bar's
  settings on the Appearance page."* The first names the page but does not quote the control
  (*Enable this unit*).

## 1.2 The renderer's rules, read from LibKa0s v1.129.0

| Rule | Where | What it means here |
|---|---|---|
| **Tab order** = the order in which each `group` is first seen among the rows the page hands the strip | `libs/LibKa0s/OptionsTabbed.lua:45-56` (`partition`). The host's `NS.SchemaForPage` (`settings/Schema.lua:461-482`) keeps registration order across groups and sorts by `order` inside a group | General: Master controls (registered first), then Behavior, then Appearance/Skin. Appearance: per unit, the first group `addUnitRows` declares leads. **A new group declared before `Bar` in `addUnitRows` becomes the first tab.** The TOC order of the settings files does not matter here, because each page's rows come from one file |
| **Host tabs** go last unless they carry `before`. A host tab keyed by an existing group takes that group's place | `OptionsTabbed.lua:82-115` (`placeTab`, `collectTabs`) | The Skin tab takes the `Appearance` group's slot, which is last |
| **Subsection heading** per contiguous run: drawn when `row.subgroup ~= ctx.lastSubgroup`, and reset at each group boundary | `libs/LibKa0s/OptionsFlow.lua:107-112`, `:87-92` | A subgroup interrupted by another draws its heading twice. Each subgroup's `order` range must stay contiguous |
| **No `subgroup`, no heading.** The tracker is not cleared by a subgroup-less row | `OptionsFlow.lua:108` | This is how `throttleWindow` leads Behavior unheaded |
| **The heading fires for `skipRender` rows too** (`startSubgroup` runs before the `skipRender` test) | `OptionsFlow.lua:368-370` | A skipRender row carrying a subgroup draws an empty heading. That is why the enables carry none |
| **`afterSubgroup`** fires after a subgroup's last row, keyed by subgroup name, once per render per group. **`afterGroup`** fires after the group's last row, even when that row is `skipRender` | `OptionsFlow.lua:173-190`, `:160-171`, `:384-385` (`endSubgroup` at `:181`, `endGroup` at `:165`) | The Position reset button follows the `Position` subgroup wherever that subgroup goes, including onto another tab |
| **`untabbedSkipRender`**: a group whose rows are all skipRender draws no tab, unless a host tab or an afterGroup hook claims it | `OptionsTabbed.lua:63-80` | `Link` draws no tab. A second all-skipRender group on Appearance would draw none either |
| **Stale active tab heals to the first** | `OptionsTabbed.lua:120-123` | Renaming or adding a tab needs no migration (the tab is session state) |

## 1.3 Diagnosis

Where a player gets lost, and the evidence for each case. The panel has been reworked several times
(item 020, ABS-L01 to L14, ATF-03, ABT-8), so the list is short.

1. **An overloaded tab: Appearance > Bar.** It holds 11 lines, a button and five headings across two
   kinds of subject. *Size* and *Position* place and size the frame. *Fill*, *Background* and
   *Border* paint it. A player who has just dragged a bar and wants to nudge it opens *Bar*. There
   they find the offsets below the size sliders, and further down three paint subsections they did
   not come for. The standard's own block guidance divides it the other way: options-ui-§16 *"One
   tab per styled surface (SHOULD)"* gives the Bar tab *Fill*, *Background* and *Border*, and
   *"Size and position (SHOULD)"* gives the size and the offsets a tab of their own, *Size and
   position*. The current shape follows the owner's ATF-03 ask (*"Add position settings in
   appearance > bar just below size sub section"*, 2026-11-23,
   `settings/Appearance.lua:190`). That ask placed Position relative to Size. It did not rule on
   which tab the pair belongs to.

2. **One name, two acts: *Reset position*.** On General > Master controls it moves **every** bar
   back to the stack (`settings/General.lua:153`). On Appearance > Bar > Position it moves **the
   picked bar** only (`settings/Appearance.lua:233`). General's tooltip is the composer's generic
   *"Move the frame back to where it started."*, so the tooltip does not separate the two either.
   options-ui-§15 names this as the one canonical text a host may replace (`resetPositionTooltip`).

3. **A setting drawn on one page and reset by another: *Enable this unit*.** The Appearance band
   draws it (`settings/UnitPanel.lua:281`). It is stamped `page = "general"`, `group = "Behavior"`
   (`settings/General.lua:309-344`). So General's Defaults turns every bar back on. Appearance's
   Defaults, on the page where the box sits, does not touch it. `/at list` prints the three rows
   under `[general]`. options-ui-§14 allows this when both tooltips say so, and both do. The same
   section's SHOULD prefers the drawing page. The rows also sit in the `Behavior` group, the
   performance tab, which they have nothing to do with. That costs a maintainer a second look but
   costs a player nothing, because the rows are skipRender.

4. **An unheaded subject on a two-subject tab: General > Behavior.** *Update throttle (seconds)*
   leads the tab with no heading, and *Simulation step delay (seconds)* sits under *Simulator*
   (`settings/General.lua:346-391`). options-ui-§7 lets exactly one setting row lead a tab
   unheaded: a master switch that turns everything below it on or off. The throttle is not one.
   It reads as though it belongs to the tab as a whole, or to the simulator.

5. **The Defaults tooltips do not list everything they reset.** General's says *"every General
   setting … including which bars are shown"*. It does not say that this includes the whole skin
   choice on the Skin tab, nor that the first-run skin picker comes back (`skin.pickerSeen` resets,
   measured above). options-ui-§13: *"Its tooltip says what it resets."*

6. **A way-back line that names a page and not the control.** When a strip's X hides a bar, the
   chat line and the X tooltip say *"Re-enable it on the Appearance page"*. The box is *Enable this
   unit*, in the band, and the line does not quote its label (options-ui-§21, *Location strings*:
   *"every control quoted by its exact on-screen label"*).

7. **Two places set a font, and neither points at the other.** *Appearance > Text > Font* sets each
   bar's own face, and *General > Skin > Font* overrides the skin's face, which every bar uses while
   its *Use the skin's font* is on. The companion's tooltip (*"Draw this text in the skin's font."*)
   and *Font flags*' (*"… on this addon's Skin tab"*) are composer words. Neither gives the location
   in the options-ui-§21 form, so a player cannot get from one row to the other. This is a library
   wording issue. It is logged as a gap and not fixed here.

**Checked and not confusing:**
- *Bar opacity* fades the whole bar, but it sits in *Fill*. The row is mandated in the bar block
  (options-ui-§16), and its host tooltip says what it reaches.
- *Sim mode* (Master controls) and *Simulation step delay* (Behavior > Simulator) sit on two tabs,
  and both placements are mandated (options-ui-§15, options-ui-§21 *Shared family names*).
- The repeated *Use class color* and *Use the skin's color* rows are told apart by their subsection
  headings, and each is the composer's.
- No page is named for a code module, and no surface tab holds rows that change another surface.
