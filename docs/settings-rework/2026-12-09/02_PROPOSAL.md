# Settings rework 2026-12-09: proposal

Phase 2a of `/dev-copilot:wow-settings-rework`. It is checked against Ka0s WoW Addon Standard
**v2.128.0** and LibKa0s **v1.129.0**, and it builds on [01_INVENTORY.md](./01_INVENTORY.md).
**No schema path moves.** Every change below touches only `page`, `group`, `subgroup` and
declaration order, a composer's documented words field, or a tooltip or locale string. Stored
values and profiles need no migration. Two decisions are left to the owner (D1 and D2, at the
end). Everything else is decided, and the reason is given next to it.

## 1. What is confusing now

| # | Point | Evidence (row, tab, surface it changes) |
|---|---|---|
| 1 | Appearance > Bar is overloaded, and it mixes placing the bar with painting it | 11 lines, a button and 5 headings. *Size* and *Position* change the frame's size and place. *Fill*, *Background* and *Border* change its paint (`settings/Appearance.lua:288-428`) |
| 2 | Two *Reset position* buttons, with different blast radii and the same words | General > Master controls → every bar (`settings/General.lua:153`, tooltip *"Move the frame back to where it started."*). Appearance > Bar > Position → the picked bar (`settings/Appearance.lua:233`) |
| 3 | *Enable this unit* is drawn on Appearance and reset by General | Stamped `page = "general"`, `group = "Behavior"` (`settings/General.lua:309-344`), drawn in the Appearance band (`settings/UnitPanel.lua:281`). It is the bar's existence, not a performance setting |
| 4 | General > Behavior leads with an unheaded setting that is not a master switch | `throttleWindow` has no `subgroup`, and `sim.stepDelay` sits under *Simulator* (`settings/General.lua:346-391`). options-ui-§7 lets only a leading master switch sit unheaded |
| 5 | The Defaults tooltips do not list what they reset | General's resets the whole Skin tab (measured), and its tooltip says *"every General setting … including which bars are shown"* |
| 6 | The way-back line names a page and not a control | *"Re-enable it on the Appearance page or with /at toggle %s."* (`locales/enUS.lua:62-65`, `modules/Bar.lua:62`, `:115`) |
| 7 | Bar fonts and the Skin tab's font override do not point at each other | Composer tooltips on `fontFromSkin` and `fontFlags`. Library-owned, so it goes upstream (side finding 4) |

## 2. The proposed layout

Legend: **moves** names a row that changes page, tab or subsection. **stays** names a row that does
not move, with the rule that holds it there.

### Landing page: stays

Not reorganized (options-ui-§5).

### General

```
[ Master controls ][ Behavior ][ Skin ]
```

**Master controls (stays).** The composed canonical set: [Enable Absorb Tracker][General visibility]
/ [Master scale][Master opacity] / [Lock frame][Sim mode] / [Debug console][Minimap button] / [Reset
position][Reset all settings] (options-ui-§15, `lockIsPreview`).
- **Words:** `MasterControls{ resetPositionTooltip = … }` *"Move every bar back into the default
  stack: the Player bar at the screen's center, Target above it, Focus above that."* This is the one
  canonical text options-ui-§15 lets a host replace, and it fixes point 2's tooltip half. The label
  stays *Reset position*, because it is canonical.

**Behavior (moves one heading in):**

```
-- Performance --
[Update throttle (seconds)]
-- Simulator --
[Simulation step delay (seconds)]
```

- `throttleWindow`: **gains `subgroup = "Performance"`** (point 4). The heading names the trade the
  row makes (repaint rate against CPU), which the label does not, so options-ui-§7's one-row merge
  does not apply. The row cannot merge into *Simulator*, which is a different subject and whose name
  options-ui-§21 fixes. The heading's name is Claude's call, because the standard names none. That
  gap is logged.
- `sim.stepDelay`: **stays** under *Simulator* (options-ui-§21, *Shared family names*).
- `units.<unit>.enabled` × 3: **moves off this group** under D2. Under D2's other answer they stay
  here, skipRender, and nothing on screen changes.

**Skin (stays).** This is the library's host tab, keyed `Appearance` and labeled `Skin`. It is last
because there is no Keybindings tab (skinning-§3). Every word on it is the library's.

**Defaults tooltip (rewritten, options-ui-§13):**
- with D2 = restamp: *"Restore Master controls, Behavior and Skin on this profile to their addon
  defaults."*
- with D2 = keep: *"Restore Master controls, Behavior and Skin on this profile to their addon
  defaults, and show every bar again."*

### Appearance

```
[ Unit v ] [x] Enable this unit [x] Link to Player [ Copy from Player ]      <- band, stays
-----------------------------------------------------------------------------
[ Size and position ][ Bar ][ Text ]                                          <- D1 = split
```

**Band (stays).** One row, four cells (options-ui-§14). Under D2 = restamp, the enable box's row
becomes stamped to this page (below). The widget, its words and its cell do not change.

**Size and position (new tab, D1).** It is declared first in `addUnitRows`, so it is the first tab
(`OptionsTabbed.lua:45-56`). A drag strip's settings mark (`NS.OpenUnitSettings`) therefore lands
the player on the bar's size and place, which is what they were just doing.

```
-- Size --
[Bar width (px)]        [Bar height (px)]
-- Position --
[X offset]              [Y offset]
[Reset unit position]
```

- `barWidth`, `barHeight`: **move** from *Bar > Size* to *Size and position > Size* (`group` only).
- `position.x`, `position.y`: **move** from *Bar > Position* to *Size and position > Position*
  (`H.PositionBlock{ group = "Size and position" }`). The Reset button follows by itself, because
  `afterSubgroup` is keyed by the subgroup name (`OptionsFlow.lua:181-190`).
- **Words:** `H.PositionBlock{ resetText = "Reset unit position" }`, a documented spec field
  (LibKa0s `docs/api/Options/…-docs.md`, `resetText`, *"The button's words"*). It takes the band
  picker's noun, as options-ui-§21's *Acts on an instance* asks (the band already says *Enable this
  unit*), and it no longer reads the same as Master controls' addon-wide *Reset position* (point 2).
  The tooltip stays *"Put this bar back in the default stack …"*.
- These names are options-ui-§16 *"Size and position (SHOULD)"* verbatim: the tab *Size and
  position*, its subsections *Size* and then *Position*. There is no *Layer*, because the addon has
  no strata row.

**Bar (D1 = split: fewer rows; otherwise stays as is).**

```
-- Fill --        [Bar texture][Bar opacity] / [Bar color][Use class color] / [Use the skin's texture][Use the skin's color]
-- Background --  [Background texture] / [Background color][Use class color] / [Use the skin's color]
-- Border --      [Border style][Border thickness (px)] / [Border color][Use class color] / [Use the skin's border][Use the skin's color]
```

- Every row **stays**: this is options-ui-§16 *"One tab per styled surface"*, which gives a status
  bar one tab, *Bar*, with *Fill*, *Background* and *Border* in that order. The `bgTexture`
  tooltip's *(Fill)* tail stays true, because the parent is still on this tab.

**Text (stays).** The composed font block plus its skin companions (options-ui-§16, *"A tab styling
a surface's text is named Text"*).

**`units.<unit>.enabled` (D2 = restamp):** **moves** to `page = "appearance"`, `group = "Unit"`.
They are still skipRender, still `alwaysPerUnit`, and still have no `subgroup`.
- `untabbedSkipRender` already keeps an all-skipRender group off the strip (`OptionsTabbed.lua:66-80`),
  so `Unit` draws no tab, exactly as `Link` draws none.
- They can stay declared in `settings/General.lua`, which loads before `settings/Appearance.lua`.
  That makes `Unit` the first group `NS.SchemaForPage` sees, but because it draws no tab, the strip
  order does not move.
- Appearance's Defaults then resets them, General's stops, and `/at list` prints them under
  `[appearance]`.

**Defaults tooltip (rewritten, options-ui-§13):**
- with D2 = restamp: *"Restore every Appearance setting on this profile to its addon default, on
  every unit: which bars are shown, their size and position, bar and text. Every bar goes back in
  the default stack."*
- with D2 = keep: today's text, with *"size and position, bar and text"* named and the General
  sentence kept.

### Words outside the panel

- Strip X tooltip and chat line (point 6). The two locale keys become *"Re-enable it with Enable this
  unit on the Appearance page, or with /at toggle %s."* and *"%s bar hidden. Re-enable it with Enable
  this unit on the Appearance page, or with /at toggle %s."* Keys are the English text
  (localization-§2), so the old keys go in the same change. The box sits in the band, under no tab,
  so there is no `> <Tab>` to append.

### Profiles: stays

options-ui-§3, and the AceDBOptions page is exempt from the strip.

## 3. Why it stays inside the standard

| Check | Section | Result |
|---|---|---|
| Landing page | options-ui-§5 | Untouched. |
| General page, first tab *Master controls*, canonical set | options-ui-§15, anti-pattern #68 | Untouched. The one change is `resetPositionTooltip`, the host field §15 names for exactly this. Labels stay the composer's (anti-pattern #106 not touched). |
| Keybindings tab | options-ui-§20, anti-pattern #98 | Not owed: there is no `Bindings.xml`. |
| Profiles page | options-ui-§3 | Untouched. |
| Tab strip | options-ui-§13, anti-pattern #69 | General keeps 3 tabs and Appearance goes from 2 to 3, well under eight. Every new tab holds at least two lines: *Size and position* has 2 lines plus a button, and *Bar* has 9. Every row keeps a `group`. Defaults stays page-wide, and both tooltips are rewritten in the same change. The active tab stays session state, and a stale one heals to the first. |
| Subsection headings | options-ui-§7, anti-pattern #71 | Behavior gains the heading its second subject requires. Each subgroup's `order` range stays contiguous, so no heading is drawn twice. **Tension:** *Size* under the tab *Size and position* restates a stem of the tab name, which §7 forbids, while §16 names exactly these subsections. Here the more specific rule (§16) is followed, and the contradiction is logged as a standard gap. |
| Sub-page count | options-ui-§4 | Still three counting Profiles, so no load-on-demand addon is owed. |
| Labels | options-ui-§21 | *Reset unit position* uses the picker's noun with no article. *Size and position* joins with "and". Location strings stay in `<Page> > <Tab>` form. The way-back line now quotes the control's exact label. |
| Hidden sections | options-ui-§22 | No selector picks a group of rows, so not applicable. Nothing changes. |
| Color swatches | options-ui-§17 | No swatch moves. Every companion stays to the right of its swatch, with `classColorSource = "unit"`. |
| Reorder lists | options-ui-§18, anti-pattern #75 | None. |
| A row stamped to the page that draws it | options-ui-§14 | D2 = restamp meets the SHOULD. D2 = keep stays on the MAY, with both tooltips saying so. |
| Skin tab | skinning-§3 | Untouched: General, last, the library's words. |
| Test mode switch | preview-mode, options-ui-§15 | Untouched: `lockIsPreview`, *Sim mode* beside *Lock frame*, as the roster's *next to Lock frame* says. |
| Default keys | launcher-§6 | There are no bindings. Not applicable. |
| Defaults | savedvariables-§2 | No path and no default moves, so no migration and no `SCHEMA_VERSION` bump. |
| Case inventory and badge | testing-§5 | Phase 2b adds strip-order cases, so `docs/test-cases.md` and the README badge are regenerated. |
| Doc homes | documentation-§3 | `docs/settings-panel.md`, `docs/module-map.md`, `docs/smoke-tests.md` and `README.md` are updated in 2b. Nothing new needs a home. |

**Nothing in the proposal is a deviation,** so no row is owed to `## Documented deviations`.

## 4. Trade-offs

| Trade-off | Choice | Why |
|---|---|---|
| Tabs against subsections, on the Bar tab | Split into *Size and position* plus *Bar* (D1, recommended) | The standard's block guidance draws exactly this line, and each tab then fits on about one screen. The cost is one click between sizing and painting, which a player rarely does in the same visit. |
| Owner's ATF-03 placement | Leave it to the owner (D1) | *"In appearance > bar just below size"* is an explicit owner ask. The split keeps Position directly below Size but moves both onto their own tab. A layout call should not overturn an owner's words silently. |
| What each Defaults resets (D2) | Restamp the enables to Appearance (recommended) | The page that draws a row resets it (options-ui-§14's SHOULD). The cost: a player resetting Appearance to restyle from scratch also gets every hidden bar back. That is cheap and visible, because the shipped default is all three on (ATF-02), and the tooltip names it. Neither page holds costly user data, so the cosmetic-next-to-costly rule is not in play. |
| Cross-addon consistency | MultiMeters' Behavior tab leaves its perf rows unheaded above *Simulator* too | After this change the two addons differ until MultiMeters' own rework. The gap row asks the standard to name the heading, so both converge on one word. |
| Library-owned words | Left alone: the `fontFlags` and companion tooltips | They are composer text, and the fix is upstream (gap row). A `tooltips` override is not appropriate, because the canonical text does not misdescribe the wiring (options-ui-§16). |
| Test churn | Accepted | Cases that pin the layout move with it: `tests/test_schema.lua:36` (tab names), `:57` (Bar subsections), `:89-94` (per-tab row counts), `:725-727` (enable stamp, D2), `tests/test_positionrows.lua:86` (group), `tests/test_widgets.lua:588` (enable stamp, D2), `tests/test_panelpages.lua` / `tests/test_positionrows.lua` button lookups by *Reset position* text (Appearance's becomes *Reset unit position*). A case that only ever exercised the first tab: `tests/test_positionrows.lua`'s *the Bar tab's sliders writing the position* draws the page and finds the sliders. That keeps working, because Position moves onto the new **first** tab. `tests/test_panelmirror.lua:212,370` select `Bar` explicitly and stay valid. |
| Smoke records | Step paths updated, layout rows re-owed | Rewritten, and owing a new sign-off: PANEL-3 (Behavior's headings), LOOK-1 (Appearance strip), LOOK-3 and PANEL-6 (Defaults tooltips and blast radius, D2), LOOK-22 to LOOK-24 (*Size and position* tab, *Reset unit position*), BAR-13 / BAR-26 (way-back line). Path updates only, keeping their sign-off: LOOK-5, LOOK-7, LOOK-9, LOOK-11, BAR-19, BAR-22 (still *Bar*). |

## 5. Side findings (reported, not changed)

1. **`docs/module-map.md:1038` (row 26) lags the code.** It says *"the two-tab strip: Bar, with four
   subsections … Size, Fill, Background, Border"*. Position (ATF-03) is the fifth. Owner:
   `/dev-copilot:sync-docs`.
2. **General's Defaults brings the first-run skin picker back.** It resets `skin.pickerSeen`
   (measured: `RestoreDefaults("general")` → `false`), so the picker shows again on that profile.
   skinning-§3 says the picker shows *"once per profile, on a profile that has not seen it"*.
   Whether a Defaults press makes a profile one that has not seen it is a behavior question, not a
   layout one. One fix is adding `skin.pickerSeen` to `resetExempt` (`settings/Schema.lua:400`),
   but only on the owner's word. The rewritten tooltip names *Skin* and does not promise the
   picker either way.
3. **MultiMeters has the same unheaded perf row above *Simulator*** (`MultiMeters/settings/Schema_General.lua:243-264`).
   This is another repo, so it is reported here and not touched.
4. **Library wording** (upstream, LibKa0s): the `fontFlags` tooltip says *"on this addon's Skin
   tab"* where options-ui-§21 asks for *"General > Skin"*. The *Use the skin's font* and *Use the
   skin's texture* tooltips do not say where the skin's font or texture override is set. Logged as a
   gap. It is not overridden here.

## 6. Open decisions

**D1. Split Appearance > Bar into *Size and position* and *Bar*?**
- **Recommended: yes.** It follows options-ui-§16's two SHOULDs, takes the longest tab down from 11
  lines to 9, and gives size-and-place its own first tab, which is where the drag strip's settings
  mark lands.
- No: keep ATF-03's single *Bar* tab with *Size* and *Position* at its top. That is compliant on
  the MUSTs, and it departs from two SHOULDs that nobody has ruled on.

**D2. Stamp *Enable this unit* to the Appearance page?**
- **Recommended: yes.** The page that draws it resets it (options-ui-§14 SHOULD), `/at list` groups
  it with its page, the enables leave the unrelated `Behavior` group, and both Defaults tooltips
  lose their cross-page sentence.
- No: keep it stamped to General with the disclosure, which is compliant under the §14 MAY, and
  avoid the PANEL-6 and LOOK-3 re-sign-off.

Claude's calls, made without asking:
- the *Performance* heading on Behavior;
- *Reset unit position*;
- the `resetPositionTooltip` words;
- both Defaults tooltip rewrites;
- the way-back line;
- leaving every library-owned word alone.

**Stop.** Phase 2b (execute) runs only on the owner's approval, recorded in `03_PLAN.md`.
