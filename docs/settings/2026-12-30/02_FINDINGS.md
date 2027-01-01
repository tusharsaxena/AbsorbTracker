# Settings review 2026-12-30: findings

## Coverage now

46 elements and knobs, the same on both clients: 24 reached by a row, 1 by skin tokens alone, 4 by a library row or
spec, 3 not applicable, and 14 with a piece no control reaches. Of those 14, one is reachable by slash command and
dragging only (SC-1), one is worth a new setting (SC-2), and 12 belong on a fixed-by-design register that does not
exist yet (SC-3).

These are coverage items and not violations: this is the addon's first bundle that covers coverage
(options-ui-§25, *Commencement*).

## Missing (SC)

- **SC-1** (P2). **A linked bar's place cannot be set in the panel.** With *Link to Player* on, all three tabs of that
  bar show only "Linked to Player. Untick Link to Player above to give this unit its own look."
  (`settings/UnitPanel.lua:300`, `:347`). Position and the attached frame are never part of the link
  (`alwaysPerUnit`, `core/Units.lua`), so five working rows are out of reach: *X offset*, *Y offset*, *Attach to
  frame*, *Frame anchor point* and *Bar anchor point*. So are *Pick a frame* and *Reset unit position*. A player who
  wants the Target bar to look like the Player bar and sit on the target frame has to unlink it first, or type
  `/at set units.target.position.relativeTo TargetFrame`. Rule: options-ui-§25, options-ui-§35 (complete: every
  feature reachable). LOOK-24 in `docs/smoke-tests.md:198` describes today's behavior, so the change replaces it.
- **SC-2** (P1). **How the amount is written, and the 0.** The text is always the client's short form, `174K`, and an
  absorb of nothing draws `0` (`modules/Display.lua:577`). Rule: options-ui-§25 (*what an addon shows*). A player asked
  to hide the 0 (CurseForge, 2026-03-20), and it was declined because the amount can be a secret value that no Lua may
  compare. That reason no longer closes it. The client has text functions that take a secret themselves:
  `C_StringUtil.FloorToNearestString` writes the whole number (used in combat on Retail and WoW Forever), and
  `C_StringUtil.TruncateWhenZero` writes nothing for 0 (measured with a secret on WoW Forever, `docs/forever-quirks.md`
  §3; **not measured with a secret on Retail**). Neither shortens the number, so hiding the 0 goes with the full form.
- **SC-3** (P3). **No fixed-by-design register.** `docs/settings-panel.md` has no `## Fixed by design` section, which
  options-ui-§27 asks of every addon. 12 elements would go on it; `03_PROPOSAL.md` drafts 11 rows, because the two
  insets share one.

## Misplaced (SL)

- **SL-1.** Appearance > Text holds two subjects with no heading: the nine font rows, then *Text position*, *Text X
  offset (px)* and *Text Y offset (px)*. Rule: options-ui-§13 and options-ui-§7 (a tab that covers more than one
  subject carries subsection headings). It is also the fullest section in the panel, 12 rows, which is
  options-ui-§34's ceiling. Fix: headings *Font* and *Placement*. No row changes place. Kind: move.

## Badly worded (SR)

22 of the 43 paths on Appearance's pages and band, and both rows on General > Behavior, have a tooltip with no
*Default: <value>.* sentence (options-ui-§32, #146). They are the rows this addon writes itself; the library adds the
sentence to the rows it composes. Each finding below includes it.

### General > Behavior

- **SR-1.** *Update throttle (seconds)* (`throttleWindow`, `settings/General.lua:410`) uses *Throttle*, which the
  glossary lists under *Not* for an interval, and its tooltip reads "Lower = snappier but more CPU." Rule:
  options-ui-§33 (Interval), #147. Fix: *Bar update interval (seconds)*, "The shortest time between two repaints of
  the bars during a burst of changes. Applies to every bar. A lower value follows changes faster and uses more CPU.
  Default: 0.1 seconds."
- **SR-2.** *Simulation step delay (seconds)* (`sim.stepDelay`, `settings/General.lua:432`): add "Default: 1 second."

### Appearance > band

- **SR-3.** *Copy from Player* (`settings/UnitPanel.lua:285`) says "Copy the Player bar's look once, then unlink so you
  can edit it." It does not say what is left out. Rule: options-ui-§21 (Copy-from: says exactly what is copied and what
  is not). Fix: "Copy the Player bar's size, layer, bar and text settings to this bar once, and turn Link to Player
  off. Position, the attached frame and Enable this unit are not copied."
- **SR-4.** *Link to Player* (`units.<u>.mirror`, `settings/Appearance.lua:817`): no default, and "all appearance
  settings" does not mention the attached frame. Fix: "Use the Player bar's size, layer, bar and text settings for this
  bar. Position, the attached frame and Enable this unit stay this bar's own. Default: off."
- **SR-5.** *Enable this unit* (`units.<u>.enabled`, `settings/General.lua:372`) says "Show the Player bar and track
  absorbs on yourself.", the *Show* pattern on an *Enable* row, and not what stops. Rule: options-ui-§33 (Enable). Fix:
  "Turn the Player bar on: it shows the absorbs on you. While it is off, the bar is hidden and nothing is tracked for
  it. Default: on." The other five bars follow, each keeping its own extra sentence; the heal-absorb bars say
  "Default: off."
- **SR-6.** The *Unit* picker (`settings/UnitPanel.lua:234`) says "Each unit is styled independently unless it is linked
  to the Player." A heal-absorb bar links to Player heal absorb. Rule: options-ui-§32 (what it changes). Fix: "Which bar
  the settings on this page apply to. Each bar has its own look unless it is linked to another."

### Appearance > Size and position

- **SR-7.** Six rows have no default: *Bar width (px)*, *Bar height (px)* (`settings/Appearance.lua:546`, `:559`),
  *Attach to frame* (`:473`), *Frame anchor point*, *Bar anchor point* (`:441`) and *Frame strata* (`:591`). Fix:
  "Default: 200 px.", "Default: 20 px.", "Default: empty, the screen.", "Default: Center." twice and "Default: Medium."
  On the two size rows it goes before the *Multiplied by Master scale* tail, which stays last.

### Appearance > Bar

- **SR-8.** Four skin boxes this addon writes itself (`colorFromSkin`, `settings/Appearance.lua:297`) say "Draw this in
  the skin's look." and nothing about class color. While *Use class color* is on, *Use the skin's color* does nothing
  (`core/Data.lua:355` to `:382`), and no text says so. Three are on this tab (Fill, Background, Border) and one on
  Text. Rule: options-ui-§32 (side effects, default). Fix, for Fill: "Draw the fill in the skin's color. Bar color is
  not read while this is on. Use class color wins over it. Default: on." On the heal-absorb bars, Fill says
  "Default: off."
- **SR-9.** Six more rows have no default: *Fill direction* ("Default: Left to right."), *Bar maximum* ("Default: Max
  health."), *Custom maximum* ("Default: 100000."), *Share of max health (%)* ("Default: 50%."), *Background texture*
  ("Default: the skin's texture.") and *Border offset (px)* ("Default: 0 px.").

### Appearance > Text

- **SR-10.** Five rows have no default: *Use the skin's color* (worded as SR-8), *Use the skin's shadow* ("Draw the
  shadow the way the skin does. Font shadow is not read while this is on. Default: on."), *Text position* ("Default:
  Inside, center."), *Text X offset (px)* and *Text Y offset (px)* ("Default: 0 px.").

### Checks with no hit

- **Tooltips.** Every drawn row has one.
- **Defaults agree.** Every schema default equals the AceDB default on both clients. The one key with no row is the
  migration stamp.
- **Dependent rows.** Every media picker and *Font shadow* under a skin box is grayed, and the box names what it
  overrides. The two maximum rows are hidden by their selector on the same tab.
- **Label length, density, names, order.** No label over 40 characters, no breach, no tab or section named for code or
  by a catch-all, and the fixed places are in order.
- **Location texts.** Every page, tab and control they name exists.
- **Live and safe.** Every write goes through the one seam and redraws at once. Combat is the library's lock.

## Upstream items

- **U-1** (LibKa0s, options-ui-§32). *Custom maximum* runs from 1 to 10,000,000 in steps of 1 on a slider about 200
  pixels wide, so a drag cannot land on a round number, and the default sits one hundredth of the way along. The box
  under the slider does take a typed number. A coarser step would shut out the small shields of low levels, so the
  right control is a number box, and the library draws a number row only as a slider or a dropdown
  (`libs/LibKa0s/OptionsWidgets.lua:1021`).
- **U-2** (LibKa0s, options-ui-§32 and §33). The same gaps KickCD's bundle of today reports as its U-1: *Background
  color* says only "The background color." (`libs/LibKa0s/OptionsCompose.lua:751`), and the *Skin* tab's rows have no
  default sentence (`libs/LibKa0s/OptionsAppearance.lua:85`).

## Side findings

- **Settings read out of the profile on every repaint.** `NS.UpdateAbsorbBar` reads *Bar maximum*, both opacities, the
  lock and the visibility through `NS.GetSetting` each time (`modules/Display.lua`). They are older than v2.138.0, so
  options-ui-§29 does not bind them, and the perf scenarios are inside their ceilings. A new row on that path has to be
  cached.
- **The audit's stale counts** in `docs/settings-panel.md` (AT-80, items 6 and 9) are not raised again here.

## Taste notes

- *Attach* sits between *Position* and *Layer*, where options-ui-§16 names only *Size*, *Position*, *Layer*. It is about
  position, and its two anchor rows also apply to a bar that is on the screen.
- The simulator's refusal says "Appearance > Player heal absorb > Enable this unit.", which puts a picker choice where a
  tab name stands.
- With *Text position* on *Hidden*, the two offsets gray and the nine font rows stay live.

## For another part

None: all three parts ran.

## Carried forward

| Item | Ruling | Reason |
|---|---|---|
| Position under *Size and position*, and the enables on Appearance (D1, D2) | built, 2026-12-09 | Both are as ruled. |
| S-1, the General Defaults brought the first-run picker back | fixed since | `skin.pickerSeen` is in `resetExempt` (`settings/Schema.lua`). |
| A sound when a shield ends (issue #16) | declined | The client allows no decision on a secret amount. Drafted as F-2. |
| Issue #34, both amounts on one bar | open, untriaged | A new display with open design questions, not a control for an existing one. |
