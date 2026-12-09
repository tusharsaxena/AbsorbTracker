# Settings rework 2026-12-09: plan and ledger

Phase 2b of `/dev-copilot:wow-settings-rework`, run from [APPROVAL.md](./APPROVAL.md) (decision
**approve-amended**) over [02_PROPOSAL.md](./02_PROPOSAL.md) and [01_INVENTORY.md](./01_INVENTORY.md).
Checked against Ka0s WoW Addon Standard v2.128.0 and LibKa0s v1.129.0. The proposal, the inventory
and the approval are frozen from approval on; only the ledger below moves.

**No branch is created.** The run lead's fence puts this work on the already checked-out
`feat/2026-12-09-addon-polish`, a repo-local convention that takes precedence over the command's
`feat/<date>-settings-rework` step. Commit subjects start `SR: `.

## The approved layout

**No schema path moves, no default moves, and no `SCHEMA_VERSION` bump is owed.** Only `page`,
`group`, `subgroup`, declaration order, a composer's documented words field and tooltip or locale
strings change.

```
General      [ Master controls ][ Behavior ][ Skin ]
  Master controls   unchanged (options-ui-§15); resetPositionTooltip names the stack
  Behavior          -- Performance --  [Update throttle (seconds)]        <- heading added
                    -- Simulator --    [Simulation step delay (seconds)]
  Skin              unchanged (skinning-§3, library words)

Appearance   [ Unit v ] [x] Enable this unit [x] Link to Player [ Copy from Player ]   <- band
             [ Size and position ][ Bar ][ Text ]                                      <- D1
  Size and position -- Size --      [Bar width (px)] [Bar height (px)]
                    -- Position --  [X offset] [Y offset] / [Reset unit position]
  Bar               -- Fill -- / -- Background -- / -- Border --   (rows unchanged)
  Text              unchanged
  (group Unit)      units.<unit>.enabled x 3, skipRender, no tab                       <- D2
  (group Link)      units.<unit>.mirror, skipRender, no tab

Profiles     unchanged (options-ui-§3)
```

## The owner's answers (from APPROVAL.md)

- **D1, split Appearance > Bar into *Size and position* and *Bar*: yes.** options-ui-§16 makes both
  shapes SHOULDs. Position stays directly under Size (the ATF-03 adjacency), on its own first tab.
  This replaces ATF-03's choice of tab. The §7-stem vs §16 tension follows §16, the more specific
  rule, and is gaps row 2, not a deviation.
- **D2, restamp `units.<unit>.enabled` to page `appearance`, group `Unit`: yes.** options-ui-§14's
  SHOULD. The rows leave General's Behavior group; both Defaults tooltips lose the cross-page
  sentence. `untabbedSkipRender` keeps `Unit` off the strip, and a test pins it (amendment 5).

## Claude's calls (approved, some amended)

- The *Performance* heading on General > Behavior (options-ui-§7; gaps row 1).
- *Reset unit position* through `H.PositionBlock`'s `resetText` (options-ui-§21, *Acts on an instance*).
- `resetPositionTooltip` words, with one casing shared with the per-unit `resetTooltip` (amendment 3).
- Both Defaults tooltip rewrites, as amended (amendments 1 and 2).
- The way-back line and its two locale keys, old keys removed in the same change (localization-§2).
- Every library-owned word left alone (upstream; gaps row 3).

## Amendments applied

1. General's Defaults tooltip: *"Restore Master controls, Behavior and Skin on this profile to their
   addon defaults. The Minimap button is left as it is."*
2. Appearance's Defaults tooltip: *"Restore every Appearance setting on this profile to its addon
   default, on every unit: which bars are shown, Link to Player, size and position, bar and text.
   Every bar goes back in the default stack."*
3. One casing for the stack, the band picker's labels, in `resetPositionTooltip` and the per-unit
   `resetTooltip`.
4. `docs/module-map.md` row 26 describes the new strip.
5. Cases pin, for all three units, the strip (*Size and position*, *Bar*, *Text*; no `Unit` or
   `Link` tab), `RestoreDefaults("appearance")` resetting `units.<unit>.enabled`, and
   `RestoreDefaults("general")` no longer doing so, each naming the mutation it dies under.
6. Two commits: the row moves with their test updates, then the words.

## Side findings left alone

| Id | Finding | Where it went |
|---|---|---|
| 1 | `docs/module-map.md:1038` lagged the code (no Position) | Folded into this phase (amendment 4) |
| S-1 | General's Defaults resets `skin.pickerSeen`, so the first-run picker comes back | `Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/plan-data/side-findings/AbsorbTracker.md`, row S-1; one fix across the collection with RangeMaster |
| S-2 | MultiMeters' unheaded performance row above *Simulator* | Same file, row S-2; tied to gaps row 1 |
| 4 | Library `fontFlags` / companion tooltip wording | Upstream LibKa0s; already `plan-data/gaps/AbsorbTracker.md` row 3 |

## Ledger

| # | Step | Status | Commit |
|---|---|---|---|
| 1 | Plan (this file); no branch, by the run's fence | done | 54a0323 |
| 2 | Rows: Size and position tab (D1), enables to `appearance` / `Unit` (D2), Performance heading | done | 54a0323 |
| 3 | Hooks: the Position `afterSubgroup` hook follows its subgroup unchanged; no map edit owed | done | 54a0323 |
| 4 | Duplicates: none on this panel | n/a | |
| 5 | Words: Defaults tooltips (amendments 1, 2), `resetText` *Reset unit position*, `resetPositionTooltip` and the per-unit `resetTooltip` in one casing (amendment 3), way-back locale keys (old keys removed) | done | SR: words (this commit) |
| 6 | Tests: layout cases moved, strip and reset-set cases added (amendment 5); tooltip and reset-button words pinned; inventory and badge (1172) | done | 54a0323, SR: words (this commit) |
| 7 | Docs: settings-panel, module-map (row 26), schema, scope, README, ARCHITECTURE, common tasks, file headers, smoke rows | done | 54a0323, SR: words (this commit) |
| 8 | Gate: luacheck 0/0, `lua tests/run.lua` and `KA0S_KIT_CLIENT=forever` green, eol per `git check-attr`, 1500-line cap | done | before each commit |
| 9 | Finish: report to the run lead; smoke rows owed are listed in `docs/smoke-tests.md` | done | |
