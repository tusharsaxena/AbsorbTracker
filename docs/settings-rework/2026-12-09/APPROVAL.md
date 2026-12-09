# Settings rework 2026-12-09: lead approval

The run lead's delegate approved this bundle on the owner's behalf, under the owner's ruling for the
2026-12-09 addon-polish run. It was checked against [02_PROPOSAL.md](./02_PROPOSAL.md),
[01_INVENTORY.md](./01_INVENTORY.md), the addon's `settings/` code and Ka0s WoW Addon Standard
v2.128.0 (`options-ui`, `skinning`).

## Decision: approve-amended

The diagnosis holds and the layout is right. Phase 2b runs with the proposal as written plus the six
amendments below. No schema path moves, no default moves, and no `SCHEMA_VERSION` bump is owed.

## Answers to the open decisions

**D1. Split Appearance > Bar into *Size and position* and *Bar*: YES.**
options-ui-§16 gives both shapes as SHOULDs: one *Bar* tab per styled surface with *Fill*,
*Background* and *Border*, and a *Size and position* tab with *Size* then *Position*. The ATF-03 ask
(*"position settings in appearance > bar just below size"*) was about adjacency: Position goes
directly under Size. The split keeps that. Position still sits directly under Size, and the two now
share a tab of their own. This ruling replaces ATF-03's choice of tab, and nothing else in that ask
changes. The drag strip's settings mark landing on the new first tab, on size and place, is a real
gain for the player who has just dragged a bar. There is a tension: *Size* under *Size and position*
breaks options-ui-§7's stem MUST, while options-ui-§16 names those exact subsections. Follow §16,
the more specific rule. The contradiction is already logged as a standard gap
(`Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/plan-data/gaps/AbsorbTracker.md`, row 2), and it
is not a deviation here.

**D2. Stamp *Enable this unit* to the Appearance page (group `Unit`): YES.**
options-ui-§14's SHOULD is that the page drawing a row resets it. Today the enables sit in General's
`Behavior` group, the performance tab, which has nothing to do with whether a bar exists. Restamping
also removes the cross-page sentence from both Defaults tooltips. That sentence is the MAY's cost,
and a player reads past it. The cost is that Appearance's Defaults brings every hidden bar back. That
is visible and cheap, because the default is all three on, and the tooltip names it. Re-signing
PANEL-6 and LOOK-3 is accepted. `untabbedSkipRender` keeps the `Unit` group off the strip, as it
already does for `Link`. Amendment 5 pins that in a test rather than leaving it argued.

**Claude's calls, reviewed one by one:**
- *Performance* heading on General > Behavior: approved. options-ui-§7 forbids an unheaded setting
  that is not a master switch. The row cannot join *Simulator* (options-ui-§21, *Shared family
  names*). *Performance* names the trade the throttle makes. The missing standard name is logged
  (gaps row 1).
- *Reset unit position*: approved. It uses the band picker's noun with no article (options-ui-§21,
  *Acts on an instance*). It no longer reads the same as Master controls' addon-wide *Reset
  position*. `resetText` is the documented spec field.
- `resetPositionTooltip` words: approved, with amendment 3 (consistent casing).
- Both Defaults tooltip rewrites: approved in direction, with amendments 1 and 2. As drafted, each
  one says something false or leaves something out.
- The way-back line and its two locale keys: approved. It quotes the control's exact label
  (options-ui-§21, *Location strings*). The old keys go in the same change (localization-§2).
- Leaving every library-owned word alone: approved. The fix is upstream, the canonical text does not
  misdescribe the wiring, and a host `tooltips` override would fork composer text.

## Side findings, ruled

1. **`docs/module-map.md:1038` lags the code** (it lists four Bar subsections and misses Position):
   **fix it in phase 2b**, not in a later `/dev-copilot:sync-docs`. Phase 2b rewrites that row
   anyway, because the strip changes. See amendment 4.
2. **General's Defaults resets `skin.pickerSeen`**, which brings the first-run picker back:
   **a real defect, but not in this rework.** The flag is picker memory, not a setting. It belongs
   beside `skin.fullSkinReset` in `resetExempt` (`settings/Schema.lua:400`), so that a sweep cannot
   reach it. A profile reset still clears it, which is right, because a reset profile is one that has
   not seen the picker (skinning-§3). RangeMaster has the same defect, and the same delegate ruling
   recorded it there. So it is fixed once across the collection, not inside a layout change that
   promises to move rows only. It is recorded as S-1 in
   `Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/plan-data/side-findings/AbsorbTracker.md`.
   Until it is fixed, the rewritten General tooltip names *Skin* as a whole and promises nothing about
   the picker, which is accurate.
3. **MultiMeters has the same unheaded performance row above *Simulator***: another repo, so it is
   not touched from here. It is recorded as S-2 in the same side-findings file. The standard gap
   (gaps row 1) is what brings both addons to one heading word.
4. **Library wording** (the `fontFlags` *"this addon's Skin tab"* and the companion tooltips that do
   not say where the skin override is set): upstream LibKa0s. It is already recorded as gaps row 3,
   so it is not repeated as a side finding and not overridden here.

## Amendments (binding on phase 2b)

1. **General's Defaults tooltip must not promise the minimap button.** `global.minimap.shown` is in
   `resetExempt` (`settings/Schema.lua:400`, launcher-§3), so *"Restore Master controls … to their
   addon defaults"* claims something false about the *Minimap button* row on that same tab.
   options-ui-§13 says the tooltip says what it resets. With D2 = restamp, use: *"Restore Master
   controls, Behavior and Skin on this profile to their addon defaults. The Minimap button is left
   as it is."*
2. **Appearance's Defaults tooltip must list every band control it resets.** It now spells out what
   it resets, so the list has to be complete. `units.<unit>.mirror` (*Link to Player*) is on this
   page and is reset too. Use: *"Restore every Appearance setting on this profile to its addon
   default, on every unit: which bars are shown, Link to Player, size and position, bar and text.
   Every bar goes back in the default stack."*
3. **One casing for the stack.** The new `resetPositionTooltip` says *"the Player bar … Target …
   Focus"*, and the existing per-unit `resetTooltip` (`settings/Appearance.lua:234`) says *"the
   player bar … target … focus"*. Both describe the same stack and should read the same. Use the band
   picker's labels in both, which means rewording the per-unit tooltip to match.
4. **Fold side finding 1 into phase 2b.** `docs/module-map.md` row 26 describes the new strip
   (*Size and position*: Size, Position; *Bar*: Fill, Background, Border; *Text*), and its stale
   four-subsection text goes.
5. **Pin the reset sets and the strip, not just the tab names.** Phase 2b adds cases that, for all
   three units: (a) Appearance's strip is exactly *Size and position*, *Bar*, *Text*, and the `Unit`
   and `Link` groups draw no tab; (b) `RestoreDefaults("appearance")` writes
   `units.<unit>.enabled` back to its default; (c) `RestoreDefaults("general")` no longer writes it.
   Each case names the mutation it dies under (restamping the enables back to `general`; dropping
   `untabbedSkipRender`; declaring `Bar` before `Size and position`), per testing-§12.
6. **Commit order.** Make the row moves and their test updates one commit, and the words (tooltips,
   `resetText`, locale keys) a second, so that a bisect separates a layout regression from a wording
   one. The smoke re-sign-off list in 02_PROPOSAL.md §4 stands as written, and LOOK-3 and PANEL-6 are
   rewritten to the amended tooltips.
