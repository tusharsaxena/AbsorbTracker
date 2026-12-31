# Settings review 2026-12-31: inventory

- **Addon:** Ka0s Absorb Tracker 2.2.0 (`AbsorbTracker.toc`), branch `feat/2026-12-30-pre-release`, read at `af61f4a`.
- **Vendored LibKa0s:** v1.151.1 (the root `CLAUDE.md` provenance line).
- **Standard:** v2.153.1
- **Standard's source:** the sibling checkout `../WowAddonStandards`, clean, at `2a41941`, the version the last review
  read. Its `options-ui` section has not changed.
- **Clients:** `retail+forever` (`scripts/roster_clients.py`).
- **Follows:** `docs/settings/2026-12-30/` (all three parts, closed). This review starts from that inventory and reads
  again what changed since `141c8de`: the eight decisions built from it, the re-vendor to v1.151.1, and the audit and
  simulator fixes AT-100 to AT-104 and TS-1, TS-4.
- **How it was read:** the row table is checked against the live schema (`NS.Schema`) of a headless load through
  `tests/run.lua`'s own loader, once per client: 279 rows on each, no path added or gone. The two clients still differ in
  one default, `skin.skin`.
- **Requests:** none new since the last review.

## What changed since the last inventory

| Change | From | Effect on the panel |
|---|---|---|
| *Attach to frame* is a save box | v1.151.1 | It shows whether the typed name is saved. The row, its label and its place are the same. |
| A linked bar keeps *Position* and *Attach* | D-2 | *Size* and *Layer* hide on the link flag; the hint stands above. |
| *Font* and *Placement* on Text | D-4 | Two headings; no row moved. |
| *Bar update interval (seconds)* | D-5 | A new label on the same path, `throttleWindow`. |
| 26 tooltips | D-5 to D-9 | Every row this addon writes for a bar or on *Behavior* names its default. |
| `## Fixed by design` | D-1 | 11 rows in `docs/settings-panel.md`. |
| The step window has no close mark while a session plays; a bar turned on mid-session shows the step | TS-1, TS-4 | none: behavior of the simulator |
| The addon turned off stops a frame pick and closes the step window | AT-100, AT-101 | none |

## The renderer's rules, as read in v1.151.1

- Tabs are partitioned by `group`, in declaration order across the rows registered for the page
  (`libs/LibKa0s/OptionsTabbed.lua:58`). The TOC order of the settings files decides the strip.
- A section heading is drawn whenever `subgroup` changes inside a group (`libs/LibKa0s/OptionsFlow.lua:118`), so a
  split subgroup would draw its heading twice. A row with no `subgroup` draws none, and the library reports one that
  follows a subsection.
- `afterGroup` fires once after a group's last row and `afterSubgroup` once after a subgroup's last row, skipRender
  rows included. The *Master controls* button pair hangs on the first and *Reset unit position* on the second.
- Host tabs follow the schema tabs. *Skin* is keyed `Appearance` and takes that group's slot, after *Window*. The
  group's own rows are all `skipRender`: they exist for `/at get` and `/at set`.
- `untabbedSkipRender` keeps the groups `Unit` and `Link` off the Appearance strip. Their widgets are in the band.
- `disabledReplaces` draws a linked unit's tabs as one hint line with no rows under it
  (`libs/LibKa0s/OptionsTabbed.lua:880`).
- `disabledFor` answers per render, so a page can turn `disabledReplaces` off for one tab, and `chrome` draws above a
  tab's rows on every render. *Size and position* uses both for a linked bar.
- `shownWhen` takes a row out of the flow, heading and all when its whole section goes.
- A row's save box keeps unsaved text by `draftKey` (`libs/LibKa0s/OptionsSaveBox.lua`), new in v1.151.0.
- A composed row carries `defaultAfter`, and the hover inserts *Default: <value>.* there
  (`libs/LibKa0s/OptionsDefaultLine.lua`). A host row gets no such sentence.

## Baseline

| Check | Retail | WoW Forever |
|---|---|---|
| `lua tests/run.lua` | 1322 passed, 0 failed, 1 skipped | 1322 passed, 0 failed, 1 skipped |
| `ka0s-bounded luacheck .` | 0 warnings, 0 errors in 106 files | the same run |
| `lua tests/perf.lua` | 45 checks, 0 over | 45 checks, 0 over |

## Density (options-ui-§34) and the two-line floor (options-ui-§13)

Counted in the state that shows the most rows. Buttons are not rows.

| Page > tab | Sections (rows) | Sections | Result |
|---|---|---|---|
| General > Master controls | one, unheaded (8) | 1 | within |
| General > Behavior | Performance (1), Simulator (1) | 2 | within |
| General > Window | one, unheaded (4) | 1 | within |
| General > Skin | the library's: source, look, font and texture, scope, other addons (7 settings) | 5 | within |
| Appearance > band | Unit, Enable this unit, Link to Player, Copy from Player | none | a band, not a tab |
| Appearance > Size and position | Size (2), Position (2), Attach (3), Layer (1); a linked bar shows Position and Attach | 4 | within |
| Appearance > Bar | Fill (9; one of the two maximum rows at a time), Background (4), Border (7) | 3 | within |
| Appearance > Text | Font (9), Placement (3) | 2 | within |
| Profiles | AceDBOptions' own page | n/a | exempt |

No label is over 40 characters. The longest is *Simulation step delay (seconds)*, 31.

## Settings rows

One row per path. `<u>` stands for the six bars: `player`, `target`, `focus`, `playerheal`, `targetheal`,
`focusheal`. The defaults shown are the Player bar's. The other bars differ in four places: the heal-absorb bars start
with `enabled` off, a red-purple `barColor` (0.6/0.1/0.45/0.8) and `barColorFromSkin` off; `mirror` exists on the four
bars that have a link source; and `position.y` starts at each bar's place in the stack. All rows are on both clients,
with one difference: `skin.skin` starts at `ka0s` on Retail and `forever` on WoW Forever.

Every row's default equals the AceDB default. The one defaults key with no row is `schemaVersion`, the migration
stamp.

| Page | Tab (`group`) | Section (`subgroup`) | Path | Type | Label | Label chars | Tooltip | Default (AceDB) | min / max / step | solo / skipRender / disabledIf / shownWhen | Composed by | Read by | Surface it changes |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| General | Master controls |  | `enabled` | bool | Enable Absorb Tracker | 21 | Turn the addon off without unloading it. Default: on. | `true` |  |  | MasterControls | core/Lifecycle.lua | every bar |
| General | Master controls |  | `visibility` | string (Always; Only in combat; Only out of combat; Never) | General visibility | 18 | When this addon's display is shown at all. Default: Always. | `"always"` |  |  | MasterControls | modules/Display.lua | every bar |
| General | Master controls |  | `scale` | number | Master scale | 12 | Scales the whole addon's display. Default: 1. | `1` | 0.5 / 2 / 0.05 |  | MasterControls | core/Data.lua GetMasterScale | every bar |
| General | Master controls |  | `alpha` | number | Master opacity | 14 | Opacity of the whole addon's display. Default: 100%. | `1` | 0 / 1 / 0.05 |  | MasterControls | core/Data.lua GetMasterAlpha | every bar |
| General | Master controls |  | `locked` | bool | Lock frame | 10 | Stop the frame being dragged. While it is unlocked the display shows placeholder content, or your own content, so it can be seen and placed; this is the addon's test mode. Unlocking is refused in combat, and entering combat locks the bars again. Default: off. | `false` |  |  | MasterControls | modules/Display.lua | every bar |
| General | Master controls |  | `state.sim` | bool | Sim mode | 8 | Run the addon's simulation, the same as its sim slash command, so the display plays scripted data. Untick it to stop the simulation. Session state: a reload ends it. Default: off. | `false` |  | sessionOnly | MasterControls | core/LauncherSetup.lua | the simulator |
| General | Master controls |  | `state.debugConsole` | bool | Debug console | 13 | Show this session's developer log window. Default: off. | `nil` |  | sessionOnly | MasterControls | core/DebugLogSetup.lua | the debug console |
| General | Master controls |  | `global.minimap.shown` | bool | Minimap button | 14 | Show this addon's button on the minimap. Default: on. | `true` |  |  | MasterControls | core/Data.lua | the minimap button |
| General | Behavior | Performance | `throttleWindow` | number | Bar update interval (seconds) | 29 | The shortest time between two repaints of the bars during a burst of changes. Applies to every bar. A lower value follows changes faster and uses more CPU. Default: 0.1 seconds. | `0.1` | 0.05 / 1 / 0.05 |  | host | core/Data.lua GetThrottleWindow | how often every bar repaints |
| General | Behavior | Simulator | `sim.stepDelay` | number | Simulation step delay (seconds) | 31 | Paces /at sim: how many seconds the simulator waits between steps as it plays. A change takes effect from the next step. Default: 1 second. | `1` | 0.5 / 10 / 0.5 |  | host | modules/Sim.lua | the simulator |
| General | Window |  | `general.fade` | bool | Fade windows and displays | 25 | Fade this addon's windows and displays in when they open and out when they close, instead of showing and hiding them at once. Default: on. | `true` |  |  | FadeRows | modules/Display.lua:46 (the registered fader source) | fade of bars and tool windows |
| General | Window |  | `general.fadeIn` | number | Fade-in duration (s) | 20 | How long a window or display takes to fade in, in seconds. 0 shows it at once. Default: 0.2 seconds. | `0.2` | 0 / 1 / 0.05 | disabledIf | FadeRows | modules/Display.lua:46 (the registered fader source) | fade of bars and tool windows |
| General | Window |  | `general.fadeOut` | number | Fade-out duration (s) | 21 | How long a window or display takes to fade out, in seconds. 0 hides it at once. Default: 0.2 seconds. | `0.2` | 0 / 1 / 0.05 | disabledIf | FadeRows | modules/Display.lua:46 (the registered fader source) | fade of bars and tool windows |
| General | Window |  | `general.toolScale` | number | Tool window scale | 17 | Scales this addon's debug console, copy, simulator, performance and skin picker windows. Separate from Master scale. Default: 1. | `1` | 0.5 / 2 / 0.05 |  | FadeRows | modules/Display.lua:46 (the registered fader source) | tool windows |
| General | Skin (`Appearance`) |  | `skin.source` | string (Ka0s skins; EllesmereUI) | Skin source | 11 | Where this addon's look comes from: the Ka0s skin chosen below, or EllesmereUI. | `"ka0s"` |  | skipRender | host | core/SkinSetup.lua | the look of everything |
| General | Skin (`Appearance`) |  | `skin.skin` | string (Ka0s Default; Obsidian; Azeroth; Glass; High Contrast; Ember; WoW Default; WoW Midnight; WoW Forever) | Skin | 4 | The Ka0s skin this addon wears. Changes the bars' strips, the tool windows and the settings pages right away. | `"ka0s"` |  | skipRender | host | core/SkinSetup.lua | the look of everything |
| General | Skin (`Appearance`) |  | `skin.ignorePanel` | bool | Ignore settings panel | 21 | Keep this addon's settings panel in the game's own look. Its other surfaces still wear the skin. | `true` |  | skipRender | host | core/SkinSetup.lua | the look of everything |
| General | Skin (`Appearance`) |  | `skin.ignoreFonts` | bool | Ignore fonts | 12 | Keep every font in this addon as the game draws it. The skin still colors the text. | `false` |  | skipRender | host | core/SkinSetup.lua | the look of everything |
| General | Skin (`Appearance`) |  | `skin.font` | string EditBox | Font | 4 | The font this addon's text uses, over the skin's own. Empty keeps the skin's. | `""` |  | skipRender | host | core/SkinSetup.lua | the look of everything |
| General | Skin (`Appearance`) |  | `skin.texture` | string EditBox | Texture | 7 | The texture this addon's bars use, over the skin's own. Empty keeps the skin's. | `""` |  | skipRender | host | core/SkinSetup.lua | the look of everything |
| General | Skin (`Appearance`) |  | `skin.outline` | string (All text; HUD text only; Off) | Font outline | 12 | Where the skin outlines this addon's text: all of it, its HUD text only, or nowhere. | `"hud"` |  | skipRender | host | core/SkinSetup.lua | the look of everything |
| General | Skin (`Appearance`) |  | `skin.pickerSeen` | bool | Skin picker seen | 16 | Whether the first-run skin picker was closed on this profile. | `false` |  | skipRender | host | core/SkinSetup.lua | the look of everything |
| General | Skin (`Appearance`) |  | `skin.fullSkinReset` | bool | Moved onto the skin | 19 | Whether this profile's bars have been moved onto the skin once. | `false` |  | skipRender | host | core/SkinSetup.lua | the look of everything |
| Appearance | band (`Unit`) |  | `units.<u>.enabled` | bool | Enable this unit | 16 | Turn the Player bar on: it shows the absorbs on you. While it is off, the bar is hidden and nothing is tracked for it. Default: on. | `true` |  | skipRender | host | core/Units.lua IsEnabled | whether the bar exists |
| Appearance | band (`Link`) |  | `units.<u>.mirror` | bool | Link to Player | 14 | Use the Player bar's size, layer, bar and text settings for this bar. Position, the attached frame and Enable this unit stay this bar's own. Default: off. | `false` |  | skipRender | host | core/Units.lua IsMirrored | the bar's whole look |
| Appearance | Size and position | Size | `units.<u>.barWidth` | number | Bar width (px) | 14 | Width of this bar, in pixels. Default: 200 px. Multiplied by Master scale on General > Master controls. | `200` | 50 / 500 / 1 | shownWhen units.<u>.mirror=false (the four linkable bars) | host | modules/Display.lua | the whole bar |
| Appearance | Size and position | Size | `units.<u>.barHeight` | number | Bar height (px) | 15 | Height of this bar, in pixels. Default: 20 px. Multiplied by Master scale on General > Master controls. | `20` | 10 / 100 / 1 | shownWhen units.<u>.mirror=false (the four linkable bars) | host | modules/Display.lua | the whole bar |
| Appearance | Size and position | Position | `units.<u>.position.x` | number | X offset | 8 | How far this bar sits right of its anchor, in pixels (left is negative). The anchor is the screen's center until the bar is dragged, or the frame it is attached to (Attach, below). Dragging the bar sets it too. Default: 0. | `0` | -2000 / 2000 / 1 |  | PositionBlock | modules/Display.lua RestoreBarPosition | the whole bar |
| Appearance | Size and position | Position | `units.<u>.position.y` | number | Y offset | 8 | How far this bar sits above its anchor, in pixels (below is negative). The anchor is the screen's center until the bar is dragged, or the frame it is attached to (Attach, below). Dragging the bar sets it too. Default: 0. | `0` | -2000 / 2000 / 1 |  | PositionBlock | modules/Display.lua RestoreBarPosition | the whole bar |
| Appearance | Size and position | Attach | `units.<u>.position.relativeTo` | string EditBox | Attach to frame | 15 | The name of the frame this bar sits on, such as PlayerFrame, or use Pick a frame beside it. Empty puts the bar back on the screen. The bar stays where it is, and the offsets above become relative to the frame. A frame that is not loaded yet is used once it loads; until then the bar sits on the screen. /fstack shows frame names. Default: empty, the screen. Not in combat. | `""` |  |  | host | modules/Attach.lua Target | the whole bar |
| Appearance | Size and position | Attach | `units.<u>.position.relPoint` | string (Top left; Top; Top right; Left; Center; Right; Bottom left; Bottom; Bottom right) | Frame anchor point | 18 | The point of the frame this bar is attached to (the screen, when it is not) that the bar is anchored to. The offsets above are measured from it. Default: Center. | `"CENTER"` |  |  | host | modules/Display.lua RestoreBarPosition | the whole bar |
| Appearance | Size and position | Attach | `units.<u>.position.point` | string (Top left; Top; Top right; Left; Center; Right; Bottom left; Bottom; Bottom right) | Bar anchor point | 16 | The point of this bar that sits on the frame anchor point, moved by the offsets above. Dragging a bar that is not attached sets both points too. Default: Center. | `"CENTER"` |  |  | host | modules/Display.lua RestoreBarPosition | the whole bar |
| Appearance | Size and position | Layer | `units.<u>.strata` | string (Background; Low; Medium; High) | Frame strata | 12 | Each bar has its own; a bar linked to Player uses the Player bar's. Default: Medium. The layer this frame draws in. Background and Low draw under most of the interface, Medium is the default for displays, and High draws over other windows, in the same layer as the game's Settings window. | `"MEDIUM"` |  | shownWhen units.<u>.mirror=false (the four linkable bars) | host | core/Data.lua GetBarStrata | the whole bar |
| Appearance | Bar | Fill | `units.<u>.barTexture` | string Ka0sMedia_Statusbar | Bar texture | 11 | The bar's fill texture. Default: the skin's texture. | `"Ka0s Default"` |  | disabledIf | BarGroup | core/Data.lua GetBarTexture | the bar's fill |
| Appearance | Bar | Fill | `units.<u>.barAlpha` | number | Bar opacity | 11 | Opacity of this whole bar (fill, background, border, text). Multiplied by Master opacity on General > Master controls. Default: 100%. | `1` | 0 / 1 / 0.05 |  | BarGroup | core/Data.lua GetBarAlpha | the whole bar |
| Appearance | Bar | Fill | `units.<u>.barColor` | color | Bar color | 9 | The color the bar's fill is drawn in. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. | `rgba 0.4/0.7/1/0.8` |  |  | BarGroup | core/Data.lua GetBarColor | the bar's fill |
| Appearance | Bar | Fill | `units.<u>.useClassColorBar` | bool | Use class color | 15 | Draw this bar in the class color instead of the swatch beside it. Default: off. | `false` |  |  | BarGroup | core/Data.lua GetBarColor | the bar's fill |
| Appearance | Bar | Fill | `units.<u>.barTextureFromSkin` | bool | Use the skin's texture | 22 | Draw this bar's fill and background in the skin's texture. The two texture pickers are not read while this is on. Default: on. | `true` |  |  | BarGroup | core/Data.lua resolved | the bar's fill |
| Appearance | Bar | Fill | `units.<u>.barColorFromSkin` | bool | Use the skin's color | 20 | Draw the fill in the skin's color. Bar color is not read while this is on. Use class color wins over it. Default: on. | `true` |  |  | host | core/Data.lua GetBarColor | the bar's fill |
| Appearance | Bar | Fill | `units.<u>.fillDirection` | string (Left to right; Right to left) | Fill direction | 14 | Which edge the absorb fill grows from. Left to right starts at the bar's left edge; right to left starts at its right edge. Default: Left to right. | `"LTR"` |  |  | host | core/Data.lua GetFillDirection | the bar's fill |
| Appearance | Bar | Fill | `units.<u>.barMaxMode` | string (Max health; Custom value; Percentage of max health) | Bar maximum | 11 | What a full bar means. Max health fills the bar when the absorb equals this unit's max health. Custom value fills it at a number you set, so a small shield can read as a full bar. Percentage of max health fills it at that share of max health; while the game hides max health (restricted content on Retail), the bar uses max health. A larger absorb pins the bar full. Default: Max health. | `"health"` |  |  | host | core/Data.lua GetBarMaxMode | what a full bar means |
| Appearance | Bar | Fill | `units.<u>.barMaxValue` | number | Custom maximum | 14 | The absorb amount that fills this bar. Type the number in the box for an exact value. Default: 100000. | `100000` | 1 / 10000000 / 1 | shownWhen units.<u>.barMaxMode=custom | host | core/Data.lua GetBarMaxValue | what a full bar means |
| Appearance | Bar | Fill | `units.<u>.barMaxPercent` | number | Share of max health (%) | 23 | The share of this unit's max health that fills the bar. While the game hides max health (restricted content on Retail), the bar uses max health. Default: 50%. | `50` | 1 / 100 / 1 | shownWhen units.<u>.barMaxMode=percent | host | core/Data.lua GetBarMaxPercent | what a full bar means |
| Appearance | Bar | Background | `units.<u>.bgTexture` | string Ka0sMedia_Statusbar | Background texture | 18 | Texture drawn behind the fill, across the whole bar. Not read while Use the skin's texture (Fill) is on. Default: the skin's texture. | `"Ka0s Default"` |  | disabledIf | host | core/Data.lua GetBgTexture | the bar's background |
| Appearance | Bar | Background | `units.<u>.bgColor` | color | Background color | 16 | The background color. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. | `rgba 0.2/0.2/0.2/0.8` |  |  | ColorPair | core/Data.lua GetBgColor | the bar's background |
| Appearance | Bar | Background | `units.<u>.useClassColorBg` | bool | Use class color | 15 | Take this color from the class color instead of the swatch beside it. Default: off. | `false` |  |  | ColorPair | core/Data.lua GetBgColor | the bar's background |
| Appearance | Bar | Background | `units.<u>.bgColorFromSkin` | bool | Use the skin's color | 20 | Draw the background in the skin's color. Background color is not read while this is on. Use class color wins over it. Default: on. | `true` |  |  | host | core/Data.lua GetBgColor | the bar's background |
| Appearance | Bar | Border | `units.<u>.border` | string Ka0sMedia_Border | Border style | 12 | The border texture. Default: the skin's border. | `"None"` |  | disabledIf | BorderGroup | core/Data.lua GetBorder | the bar's border |
| Appearance | Bar | Border | `units.<u>.borderSize` | number | Border thickness (px) | 21 | Border edge width, in pixels. While Use the skin's border is on, a skin with a border of its own draws its thickness in place of this. Default: 12 px. | `12` | 0 / 16 / 1 | disabledIf | BorderGroup | core/Data.lua GetBorderSize | the bar's border |
| Appearance | Bar | Border | `units.<u>.borderColor` | color | Border color | 12 | The color the border is drawn in. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. | `rgba 0.5/0.5/0.5/1` |  |  | BorderGroup | core/Data.lua GetBorderColor | the bar's border |
| Appearance | Bar | Border | `units.<u>.useClassColorBorder` | bool | Use class color | 15 | Draw this border in the class color instead of the swatch beside it. Default: off. | `false` |  |  | BorderGroup | core/Data.lua GetBorderColor | the bar's border |
| Appearance | Bar | Border | `units.<u>.borderFromSkin` | bool | Use the skin's border | 21 | Draw the skin's border style and thickness where the skin has a border of its own. Under a skin with none, your style and thickness draw. Default: on. | `true` |  |  | BorderGroup | core/Data.lua GetBorderSize | the bar's border |
| Appearance | Bar | Border | `units.<u>.borderColorFromSkin` | bool | Use the skin's color | 20 | Draw the border in the skin's color. Border color is not read while this is on. Use class color wins over it. Default: on. | `true` |  |  | host | core/Data.lua GetBorderColor | the bar's border |
| Appearance | Bar | Border | `units.<u>.borderOffset` | number | Border offset (px) | 18 | How far the border sits from the bar's edge, in pixels. Positive pushes it outward, past the bar; negative pulls it inward, over the bar. 0 draws it on the edge. Default: 0 px. | `0` | -10 / 20 / 1 |  | host | core/Data.lua GetBorderOffset | the bar's border |
| Appearance | Text | Font | `units.<u>.font` | string Ka0sMedia_Font | Font | 4 | The face this text is drawn in. Default: the skin's font. | `"Ka0s Prototype"` |  | disabledIf | FontGroup | core/Data.lua GetFont | the bar's amount text |
| Appearance | Text | Font | `units.<u>.fontSize` | number | Font size | 9 | Height of the text, in points. Default: 12. | `12` | 6 / 32 / 1 |  | FontGroup | core/Data.lua GetFontSize | the bar's amount text |
| Appearance | Text | Font | `units.<u>.fontColor` | color | Font color | 10 | The color the text is drawn in. Not read while Use class color is on, except for its opacity, which always applies. Default: the skin's color. | `rgba 1/1/1/1` |  |  | FontGroup | core/Data.lua GetFontColor | the bar's amount text |
| Appearance | Text | Font | `units.<u>.useClassColorText` | bool | Use class color | 15 | Draw this text in the class color instead of the swatch beside it. Default: off. | `false` |  |  | FontGroup | core/Data.lua GetFontColor | the bar's amount text |
| Appearance | Text | Font | `units.<u>.fontFlags` | string (From skin; None; Outline; Thick outline; Monochrome; Monochrome outline) | Font flags | 10 | Outline and monochrome rendering. From skin follows Font outline on the General page > Skin; any other choice is drawn as picked. Default: From skin. | `"@skin"` |  |  | FontGroup | core/Data.lua GetFontFlags | the bar's amount text |
| Appearance | Text | Font | `units.<u>.fontShadow` | bool | Font shadow | 11 | Draw a soft shadow behind the text, for legibility over bright art. Default: off. | `false` |  | disabledIf | FontGroup | modules/Display.lua applyValueFont | the bar's amount text |
| Appearance | Text | Font | `units.<u>.fontFromSkin` | bool | Use the skin's font | 19 | Draw this text in the skin's font. The font picker is not read while this is on. The skin and its font are set on the General page > Skin. Default: on. | `true` |  |  | FontGroup | core/Data.lua GetFontSize | the bar's amount text |
| Appearance | Text | Font | `units.<u>.fontColorFromSkin` | bool | Use the skin's color | 20 | Draw the text in the skin's color. Font color is not read while this is on. Use class color wins over it. Default: on. | `true` |  |  | host | core/Data.lua GetFontColor | the bar's amount text |
| Appearance | Text | Font | `units.<u>.fontShadowFromSkin` | bool | Use the skin's shadow | 21 | Draw the shadow the way the skin does. Font shadow is not read while this is on. Default: on. | `true` |  |  | host | modules/Display.lua applyValueFont | the bar's amount text |
| Appearance | Text | Placement | `units.<u>.textPosition` | string (Inside, left; Inside, center; Inside, right; Outside, left; Outside, right; Above the bar; Below the bar; Hidden) | Text position | 13 | Where the absorb amount sits: inside the bar (left, center or right), outside it (left or right of the bar, or above or below it), or hidden. Default: Inside, center. | `"INSIDE_CENTER"` |  |  | host | core/Data.lua GetTextPosition | the bar's amount text |
| Appearance | Text | Placement | `units.<u>.textOffsetX` | number | Text X offset (px) | 18 | How far the absorb amount moves right of its Text position, in pixels (left is negative). Not read while Text position is Hidden. Default: 0 px. | `0` | -100 / 100 / 1 | disabledIf | host | core/Data.lua GetTextOffset | the bar's amount text |
| Appearance | Text | Placement | `units.<u>.textOffsetY` | number | Text Y offset (px) | 18 | How far the absorb amount moves up from its Text position, in pixels (down is negative). Not read while Text position is Hidden. Default: 0 px. | `0` | -100 / 100 / 1 | disabledIf | host | core/Data.lua GetTextOffset | the bar's amount text |

### Library and host widgets

| Where | Widget | Drawn by |
|---|---|---|
| General > Master controls | *Reset position* (with the host's tooltip naming the stack), *Reset all settings* | library, `afterGroup` |
| General > Skin | skin source, skin, *Copy to every Ka0s addon…*, *Font*, *Texture*, *Reset font*, *Reset texture*, *Font outline*, *Ignore settings panel*, *Ignore fonts* | library host tab, `H.AppearanceTab` |
| Appearance > band | *Unit* picker, *Enable this unit*, *Link to Player* (or *Player heal absorb*), *Copy from Player* | host widgets, `settings/UnitPanel.lua` |
| Appearance > Size and position > Position | *Reset unit position* | library, `afterSubgroup` |
| Appearance > Size and position > Attach | *Pick a frame*, beside *Attach to frame* | host widget, `settings/Appearance.lua:517` |
| Profiles | the AceDBOptions page | AceConfigDialog; skipped if its libraries are missing |

- **Defaults buttons.** General: "Restore Master controls, Behavior, Window and Skin on this profile to their addon
  defaults. The Minimap button is left as it is." Appearance: "Restore every Appearance setting on this profile to its
  addon default, on every unit: which bars are shown, Link to Player, size and position, bar and text. Every bar goes
  back in the default stack." Both match what they reset.
- **Keybindings:** no tab, because the addon ships no `Bindings.xml`.
- **Duplicates:** none. No control is drawn on two pages.
- **Location texts:** *General > Master controls* (`barWidth`, `barHeight`, `barAlpha`), *the General page > Skin*
  (library), and *Appearance > Player heal absorb > Enable this unit* (`modules/Sim.lua`). The first two exist as
  written. The third names a picker choice where a tab would stand (Taste notes).

## Elements and knobs

`R` a row, `T` a skin token, `L` a library spec or row, `/` a slash option only, `F` a row of the *Fixed by design* register, `—` a gap, `n/a` not applicable. Every
line applies to both clients.

| # | Surface | Element or knob | `file:line` | Today | Kind | Control |
|---|---|---|---|---|---|---|
| 1 | Bar | Width and height | `modules/Display.lua:266` | 200 by 20 px | size | `R:units.<u>.barWidth`, `barHeight` |
| 2 | Bar | Scale | `modules/Display.lua:325` | 1 | size | `R:scale` |
| 3 | Bar | Opacity | `modules/Display.lua:57` | 100% times 100% | look | `R:units.<u>.barAlpha`, `R:alpha` |
| 4 | Bar | Place, offsets and anchor points | `modules/Display.lua:234` | center, stacked | position | `R:units.<u>.position.*` |
| 5 | Bar | The frame it is attached to | `modules/Attach.lua:258` | none | position | `R:units.<u>.position.relativeTo` |
| 6 | Bar | Place and attached frame of a **linked** bar | `settings/UnitPanel.lua:366` | its own | position | `R:units.<u>.position.*`, drawn under the hint |
| 7 | Bar | Frame strata | `core/Data.lua:439` | Medium | position | `R:units.<u>.strata` |
| 8 | Bar | Kept on the screen while dragged | `modules/Bar.lua:449` | clamped | behavior | `F` (F-9) |
| 9 | Bar | Start places, the gap between stacked bars | `modules/Display.lua:19` | 8 px plus the drag strips | position | `F` (F-7) |
| 10 | Bar | Fill texture and its gloss | `modules/Display.lua:267` | the skin's | look | `T:bar.texture` (`barTextureFromSkin`), `R:barTexture` |
| 11 | Bar | Fill color | `core/Data.lua:355` | the skin's; heal bars red-purple | look | `T:at.barFill` (`barColorFromSkin`), `R:barColor`, `useClassColorBar` |
| 12 | Bar | Fill direction | `core/Data.lua:473` | left to right | what shows | `R:units.<u>.fillDirection` |
| 13 | Bar | What a full bar means | `core/Data.lua:533` | max health | what shows | `R:units.<u>.barMaxMode`, `barMaxValue`, `barMaxPercent` `hot` |
| 14 | Bar | Percentage of max health while the client hides it | `core/Data.lua:533` | falls back to max health | behavior | `F` (F-11) |
| 15 | Bar | Fill inset from the bar's edge | `modules/Bar.lua:452` | 3 px | geometry | `F` (F-4) |
| 16 | Bar | Background inset | `modules/Display.lua:278` | a quarter of the border thickness, at least 1 px | geometry | `F` (F-4) |
| 17 | Bar | Background texture and color | `core/Data.lua:361` | the skin's | look | `T:bar.texture`, `T:at.barBg` (`bgColorFromSkin`), `R:bgTexture`, `bgColor`, `useClassColorBg` |
| 18 | Bar | How dark a class-colored background is | `core/Data.lua:258` | 20% of the class color | look | `F` (F-5) |
| 19 | Bar | Border style, thickness, color and offset | `core/Data.lua:376` | the skin's, 0 px | look | `T:bar.borderStyle`, `T:at.barBorder`, `R:border`, `borderSize`, `borderColor`, `useClassColorBorder`, `borderOffset` |
| 20 | Amount text | Face, size, flags, color, shadow | `modules/Display.lua:314` | the skin's, 12 points | look | `T:hud.font`, `hud.text`, `hud.shadow`, `R:font`, `fontSize`, `fontColor`, `useClassColorText`, `fontFlags`, `fontShadow` |
| 21 | Amount text | Where it sits, or hidden | `modules/Bar.lua:305` | inside, center | position | `R:units.<u>.textPosition`, `textOffsetX`, `textOffsetY` |
| 22 | Amount text | How the number is written, and the 0 | `modules/Display.lua:577` | short form, 0 drawn | what shows | `—` `hot` (SC-2 of 2026-12-30, ruled later) |
| 23 | Amount text | Edge padding, outside gap, box width | `core/Constants.lua:117` | 4, 2 and 200 px | geometry | `F` (F-6) |
| 24 | Bar | Which bars exist | `core/Units.lua` | three on, three off | what shows | `R:units.<u>.enabled` |
| 25 | Bar | When the bars show | `modules/Display.lua:436` | always | trigger | `R:visibility` |
| 26 | Bar | Shown at an amount of 0 | `modules/Display.lua:436` | stays shown, empty | trigger | `F` (F-1) |
| 27 | Bar | Target and Focus bars with no target or focus | `modules/Display.lua:444` | hidden | trigger | `F` (F-3) |
| 28 | Bar | A sound when a shield ends | none | none | sound | `F` (F-2) |
| 29 | Bar | Fade in and out | `modules/Display.lua:46` | 0.2 and 0.2 seconds | timing | `R:general.fade`, `fadeIn`, `fadeOut` |
| 30 | Bar | Shortest time between repaints | `core/Data.lua:598` | 0.1 seconds | timing | `R:throttleWindow` |
| 31 | Bar | One bar taking another's look | `core/Units.lua` | unlinked | behavior | `R:units.<u>.mirror`, *Copy from Player* |
| 32 | Bar | Locked, and locked again when combat starts | `core/AbsorbTracker.lua:381` | unlocked; locks in combat | trigger | `R:locked`; the combat lock `F` (F-10) |
| 33 | Unlocked view | Placeholder fill and words | `modules/Display.lua:89` | 60%, *Absorb* or *Heal absorb* | what shows | `F` (F-8) |
| 34 | Unlocked view | Drag strip, its marks and tooltips | `modules/Bar.lua` | the library's | look | `L:Widgets.DragHandle`, skin tokens; shown by `R:locked` |
| 35 | Simulator | Strip on each bar | `modules/Bar.lua` | the library's | look | `L:Widgets.TestStrip`; shown by the session |
| 36 | Simulator | Time between steps | `modules/Sim.lua:157` | 1 second | timing | `R:sim.stepDelay` |
| 37 | Simulator | Which fight plays | `modules/Sim.lua` | fight | what shows | `L:Sim` step window, `/at sim start <name>` |
| 38 | Simulator | Script values and the 6-hour hold | `modules/Sim.lua:40` | sample data | n/a | `n/a`: demo data, and a hold the session always ends first |
| 39 | Tool windows | Scale | `modules/Display.lua:46` | 1 | size | `R:general.toolScale` |
| 40 | Tool windows | Look | `core/SkinSetup.lua` | the skin | look | `T`, the *Skin* tab |
| 41 | Settings pages | Look | `core/SkinSetup.lua` | the game's own | look | `R:skin.ignorePanel` |
| 42 | Launcher | Minimap button | `core/LauncherSetup.lua` | shown | what shows | `R:global.minimap.shown` |
| 43 | Launcher | Tooltip and menu | `core/LauncherSetup.lua` | the library's | what shows | `L:Launcher` |
| 44 | Debug console | Shown | `core/DebugLogSetup.lua` | off | what shows | `R:state.debugConsole` |
| 45 | Chat | Answers to a command or a click | `settings/Slash.lua` | one line each | what shows | `n/a`: a reply to what the player just did |
| 46 | Input | Longest frame name | `modules/Attach.lua:42` | 120 characters | limit | `n/a`: a guard on typed text, far over any real name |
