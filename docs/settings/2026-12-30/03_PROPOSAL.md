# Settings review 2026-12-30: proposal

## The target panel

The pages, the tabs and their order stay. Two tabs change shape, five places get better words, and
`docs/settings-panel.md` gains its fixed-by-design register.

| Page > tab | Change |
|---|---|
| General > Master controls, Window, Skin | none |
| General > Behavior | one new label, two tooltips (D-5) |
| Appearance > band | four tooltips (D-6) |
| Appearance > Size and position | a linked bar keeps *Position* and *Attach* (D-2); six tooltips (D-7) |
| Appearance > Bar | nine tooltips (D-8) |
| Appearance > Text | headings *Font* and *Placement* (D-4); five tooltips (D-9); a new row only if D-3 is built |
| Profiles | none |

Paths, defaults, ranges and saved values stay as they are in every decision.

## Decisions

### D-1: adopt the fixed-by-design register (SC-3)

- **Question id:** `SETTINGS:gap:docs/settings-panel.md:fixed-by-design`
- **Now:** nothing written says which looks and behaviors are fixed on purpose.
- **Proposed:** `docs/settings-panel.md` gains `## Fixed by design` with the 11 rows drafted below.
- **Consequences:** documentation only. Later reviews stop asking about these rows until their *Re-open when* happens.
- **Recommendation:** adopt all 11.

### D-2: let a linked bar be placed from the panel (SC-1)

- **Question id:** `SETTINGS:gap:settings/UnitPanel.lua:linked bar position`
- **Now:** a linked bar's three tabs show one hint line and no rows.
- **Proposed:** on *Size and position*, the hint is followed by *Position* and *Attach*, which work. *Size* and *Layer*
  stay hidden there, because they come from the linked bar. *Bar* and *Text* keep the hint alone.
- **Recommendation:** build. The settings exist and work; the page only hides them.

| Field | Value |
|---|---|
| Element | the place and the attached frame of a linked bar |
| Kind | position |
| Control | no new row: *X offset*, *Y offset*, *Reset unit position*, *Attach to frame*, *Pick a frame*, *Frame anchor point*, *Bar anchor point* are drawn |
| Label and tooltip | unchanged; the hint reads "Linked to Player. Size, layer, bar and text come from the Player bar. Untick Link to Player above to give this unit its own look." |
| Default | unchanged |
| Range and units | unchanged |
| Scope | per bar, on the profile |
| Placement | Appearance > Size and position, sections *Position* and *Attach* |
| Hot path | no |
| Apply | unchanged, through `NS.SetByPath` |
| Stored key | the existing `units.<u>.position.*` |
| Test | a linked bar's tab lists exactly its `alwaysPerUnit` rows, an unlinked one all of them, and *Bar* and *Text* none |
| Smoke | LOOK-24 is rewritten with a blank Result |
| Clients | both |
| Follow-ups | the library's `disabledReplaces` draws no rows at all, so the host filters this tab's rows and draws the hint itself (`settings/UnitPanel.lua:347`); `tests/perf.lua` gains a linked-bar figure if one is missing |

### D-3: how the amount is written, and the 0 (SC-2)

- **Question id:** `SETTINGS:gap:modules/Display.lua:amount format`
- **Now:** always the short form, `174K`, and `0` for nothing.
- **Proposed:** the row below, after an in-game check on Retail.
- **Recommendation:** leave for this release. It rests on one unmeasured fact, whether Retail's `TruncateWhenZero`
  takes a secret amount in combat, and only an in-game probe answers it.

| Field | Value |
|---|---|
| Element | the amount text's form |
| Kind | what shows |
| Control | a new dropdown, *Amount format*: Short (174K), Full (174312), Full, blank at 0 |
| Label and tooltip | *Amount format*: "How the amount is written. Full, blank at 0 shows no text while there is nothing to absorb. Default: Short (174K)." |
| Default | Short, as today |
| Range and units | the three choices |
| Scope | per bar; part of the look, so linked and copied |
| Placement | Appearance > Text, first row of *Placement*, which would become *Amount* (4 rows) |
| Hot path | yes: read once when the setting changes and kept on the bar, never per repaint |
| Apply | the next repaint |
| Stored key | `units.<u>.amountFormat` |
| Test | each choice calls its own client function once per repaint; a missing function falls back to Short |
| Smoke | one row per client, in combat, for each choice |
| Clients | both; *Full, blank at 0* only where the client's function is measured with a secret |
| Follow-ups | the README FAQ, `docs/scope.md`, `docs/midnight-quirks.md` with the measurement |

### D-4: two headings on Appearance > Text (SL-1)

- **Question id:** `SETTINGS:move:Appearance/Text`
- **Now:** 12 rows in one block with no heading.
- **Proposed:** *Font* over the first nine, *Placement* over *Text position* and the two offsets. No row changes place.
- **Consequences:** both clients, all six bars. The tab builds two more widgets than its ceiling allows
  (`appearanceTabText`, 29 today, ceiling 30), so that ceiling moves to the new figure.
- **Recommendation:** build.

### D-5: General > Behavior wording (SR-1, SR-2)

- **Question id:** `SETTINGS:words:General/Behavior`
- **Now:** *Update throttle (seconds)*, "Lower = snappier but more CPU."; neither row says its default.
- **Proposed:** *Bar update interval (seconds)* with the tooltip under SR-1, and "Default: 1 second." on *Simulation
  step delay (seconds)*.
- **Consequences:** `README.md`, `docs/settings-panel.md` and the smoke step that quote the old label follow. The slash
  path stays `throttleWindow`.
- **Recommendation:** fix.

### D-6: the Appearance band's wording (SR-3 to SR-6)

- **Question id:** `SETTINGS:words:Appearance/band`
- **Now:** *Copy from Player* does not say what it leaves out, and three tooltips are thin or incomplete.
- **Proposed:** the four texts in `02_FINDINGS.md`.
- **Consequences:** six bars; the smoke steps that quote the old texts follow.
- **Recommendation:** fix.

### D-7: Appearance > Size and position, defaults in the tooltips (SR-7)

- **Question id:** `SETTINGS:words:Appearance/Size and position`
- **Proposed:** the six sentences under SR-7.
- **Recommendation:** fix.

### D-8: Appearance > Bar wording (SR-8, SR-9)

- **Question id:** `SETTINGS:words:Appearance/Bar`
- **Now:** the three *Use the skin's color* boxes do not say that *Use class color* wins; nine rows say no default.
- **Proposed:** the texts under SR-8 and SR-9.
- **Recommendation:** fix.

### D-9: Appearance > Text wording (SR-8, SR-10)

- **Question id:** `SETTINGS:words:Appearance/Text`
- **Proposed:** the texts under SR-10, with SR-8's pattern on *Use the skin's color*.
- **Recommendation:** fix.

### D-10: ask the library for a number box (U-1)

- **Question id:** `SETTINGS:gap:LibKa0s:number box`
- **Now:** *Custom maximum* is a slider with ten million stops.
- **Proposed:** one issue on `LibKa0s` for a number row drawn as a box, which *Custom maximum* takes at a later
  re-vendor.
- **Recommendation:** report it. Typing a number under the slider works today.

### D-11: report the library's wording gaps (U-2)

- **Question id:** `SETTINGS:words:LibKa0s/composed rows`
- **Proposed:** one issue on `LibKa0s`, the same one KickCD's review of today asks for. Nothing changes here.
- **Recommendation:** report it, once for both addons.

D-4 comes before D-3 if both are ever built. The rest do not depend on one another.

## The standards check

| Rule | Result |
|---|---|
| options-ui-§25, §27 (coverage, the register) | SC-1 to SC-3 |
| options-ui-§3, §14 (pages, band) | met |
| options-ui-§7, §13 (headings) | SL-1 |
| options-ui-§15 (*Master controls*) | met; *Lock frame* is the test mode, so there is no *Test mode* row |
| options-ui-§16, §17 (composed blocks, class color) | met; *Attach* sits between *Position* and *Layer* (Taste notes) |
| options-ui-§20 (*Keybindings*) | does not apply: no bindings |
| options-ui-§21, §32, §33 (words) | SR-1 to SR-10 |
| options-ui-§22 (hidden controls) | met |
| options-ui-§24 (*Window*, with *Tool window scale*) | met |
| options-ui-§28 (one control per setting) | met |
| options-ui-§29 (hot path) | met; the older reads are a side finding |
| options-ui-§31 (names, orphans) | met |
| options-ui-§34, §35 (density, label length) | met; Text is at the 12-row ceiling |

## Trade-offs

- **Two shapes for one tab.** After D-2, *Size and position* draws four sections for an unlinked bar and two for a
  linked one. The hint says why.
- **Longer tooltips.** The default adds a few words to 24 rows, which is what the rest of the panel already does.
- **A familiar word goes.** *Throttle* is gone from the label. The slash path keeps it.

## Mockups

Appearance > Size and position with *Link to Player* on (D-2):

```text
 Unit [ Target v ]   [x] Enable this unit
 [x] Link to Player                      [ Copy from Player ]
 [ Size and position ] [ Bar ] [ Text ]
 Linked to Player. Size, layer, bar and text come from the Player bar.
 Untick Link to Player above to give this unit its own look.
 --- Position ---
 X offset (px)  [----o----]      Y offset (px)  [------o--]
 [ Reset unit position ]
 --- Attach ---
 Attach to frame [            ]  [ Pick a frame ]
 Frame anchor point [ Center v ] Bar anchor point [ Center v ]
```

Appearance > Text (D-4):

```text
 --- Font ---
 Font, Font size, Font color, Use class color, Font flags, Font shadow,
 Use the skin's font, Use the skin's color, Use the skin's shadow
 --- Placement ---
 Text position      [ Inside, center v ]
 Text X offset (px) [----o----]  Text Y offset (px) [----o----]
```

## Fixed-by-design draft

Every row waits for the owner (D-1).

| # | Element | Where | Fixed value | Why | Re-open when | Ruled |
|---|---|---|---|---|---|---|
| F-1 | The bar at an amount of 0 | `modules/Display.lua:436` | stays on screen, empty | The amount can be secret in combat, and no addon may compare a secret with 0. | The client lets an addon show or hide a frame by a secret amount. | pending |
| F-2 | A sound when a shield ends | none | no sound | The same secret amount: the addon cannot know that the shield ended (issue #16, declined). | The client gives a plain event or a sound hook for an absorb ending. | pending |
| F-3 | Target and Focus bars with no target or focus | `modules/Display.lua:444` | hidden | There is no unit to read, and an empty bar would read as a target with no shield. | A player asks to keep the empty bar in place. | pending |
| F-4 | Gap between the bar's edge and its fill and background | `modules/Bar.lua:452`, `modules/Display.lua:278` | fill 3 px; background a quarter of the border, at least 1 px | It keeps both inside the border's rounded corners. *Border offset (px)* moves the border itself. | A border style in the picker shows the fill outside its corners. | pending |
| F-5 | How dark a class-colored background is | `core/Data.lua:258` | 20% of the class color | The fill stays readable over it. *Background color* takes any other color. | A player cannot tell the fill from the background with both class-colored. | pending |
| F-6 | Amount text padding, gap and box width | `core/Constants.lua:117` | 4 px inside, 2 px outside, 200 px wide | The two text offsets move the text from there, and 200 px holds the longest short number at the largest font. | An amount is cut off at the largest font size. | pending |
| F-7 | Start places of the bars | `modules/Display.lua:19` | a stack, 8 px apart plus the drag strips | It is only where a bar starts. The offsets and a drag place each bar. | A player asks for the bars to move as one group. | pending |
| F-8 | Placeholder in the unlocked view | `modules/Display.lua:89` | 60% full, *Absorb* or *Heal absorb* | Sample data for placing a bar. It never shows in play. | The unlocked view cannot show a look a setting offers. | pending |
| F-9 | Bars stay on the screen while dragged | `modules/Bar.lua:449` | always | A bar off the screen could not be grabbed again. | A player asks to park a bar partly off the screen. | pending |
| F-10 | The bars lock when combat starts | `core/AbsorbTracker.lua:381` | always | A drag strip in combat would take clicks and cover the live amount. | The standard lets a preview run in combat. | pending |
| F-11 | *Percentage of max health* while the client hides max health | `core/Data.lua:533` | the bar uses full max health | No addon may do arithmetic on a secret (owner's ruling, 2026-12-13). | The client offers a percent of a secret value. | pending |
