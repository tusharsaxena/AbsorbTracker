# 02 Candidates: LibKa0s v1.131.1 -> v1.132.0

Sources: `git -C ../LibKa0s log --oneline v1.131.1..v1.132.0` (10 commits), the v1.132.0 `CHANGELOG.md` block, and the moved majors' API documents at the tag (`docs/api/Options/version-41.5.48.4.7.2.9.19.3.2.4.22.3.13.7.5.8.8.13.3.1.2.5.2-docs.md`, `docs/api/Widgets/version-32.4.7.19.3.8.8.8.5.2.3.1-docs.md`, `docs/api/Skin/version-19.1.28.11.20.19.2.1.21.1.5.10-docs.md`, `docs/api/Perf/version-19.1.1.14-docs.md`, `docs/api/Sim/version-9.3.13.7-docs.md`, `docs/api/testkit/version-75-docs.md`).

## Class A: reached this addon on the re-vendor alone (delivered, not offered)

| Item | What it does here | Evidence |
|---|---|---|
| LK-136, Perf 19 | `/at perf` records carry `context.client` and the report leads its context with `client:    Retail (...)` or `client:    WoW Forever (...)`; on Forever the `who:` line names the whole player. | v1.132.0 `CHANGELOG.md`, *A perf capture names its client* |
| LK-135, OptionsComposeMaster 3 | General's *Lock frame* tooltip reads the new preview sentence, "or your own content" included. Its re-pin is a blocker fix (01_DELTA 3g), not a choice. | v1.132.0 `CHANGELOG.md`, *The Lock frame preview sentence* |
| LK-REV, kit 75 | The kit's real-name check (`T.guardRealName`, `T.assertNoRealName`, `T.REAL_NAME`) is available to the suite. | `docs/api/testkit/version-75-docs.md` |

## Class B: host change required

| Candidate | Evidence | Files here | Recommendation | Blast radius |
|---|---|---|---|---|
| LK-138: draw `Sim.SampleYouAs` / `SampleYou` wherever test or sim would name the player, and wrap the fixture in `T.assertNoRealName` | v1.132.0 `CHANGELOG.md`, *The sample "you"*; `docs/api/Sim/version-9.3.13.7-docs.md` | `tests/test_sample_names.lua` | **Adopt the guard only.** Nothing here draws the player's name: `grep -rnE 'UnitName\(|UnitFullName|GetRealmName|GetNormalizedRealmName|CharacterKey|RealmKey|GetUnitName|UnitNameUnmodified' --include='*.lua' . \| grep -v '/libs/\|/_kit/'` finds nothing in the addon or its tests, and the strips label the unit's kind (`L["Player"]`, `L["Target"]`, `L["Focus"]`, `modules/Bar.lua` `buildHandle`). There is no label to swap, so no `SampleYouAs` call. A case runs the unlocked preview and a whole `/at sim` fight under `T.assertNoRealName` so a later label that names the player goes red. | Additive (one test case) |
| LK-FP: `W.FramePick`, `W.ResolveFrame`, `ANCHOR_POINTS` for AbsorbTracker#6 | v1.132.0 `CHANGELOG.md`, *A frame picker for every host* | `settings/`, `modules/Display.lua`, `core/WidgetsSetup.lua` | **Not in this item.** The run builds it as its own item, AT-6 (M3), on this branch. | Additive |
| LK-137: `HeaderButtons` `spec.minimize` and `W.Fold` | v1.132.0 `CHANGELOG.md`, *A stock minimize mark and a fold* | none | **Not applicable.** This addon owns no titled window and builds no `HeaderButtons`; the HUD rollout is a separate follow-up issue of the run. | n/a |
| LK-TABS: a muted tab (`muted = true`) | v1.132.0 `CHANGELOG.md`, *A muted tab* | none | **Not applicable.** No tab here stands for a section that can be switched off. | n/a |
| LK-EUI: `S.Checkbox` `borderInset` / `hover` under EllesmereUI | v1.132.0 `CHANGELOG.md`, *An EllesmereUI-painted checkbox* | none | **Not applicable.** No `S.Checkbox` call here. | n/a |

## Class C: whole-module adoption

No major is new in this range; whole-module candidates are unchanged from earlier bundles and stay as those bundles recorded them.
