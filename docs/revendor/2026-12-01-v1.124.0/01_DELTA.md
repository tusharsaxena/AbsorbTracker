Delta: LibKa0s v1.113.0 -> v1.124.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.124.0 LibKa0s testkit tools` (tag commit d77d4858, pushed). Run under item RV124-AT of Ka0sAddonsCommonTasks `docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/` (Steps 0-4 of `/dev-copilot:wow-revendor-libka0s` 2.13.0). Candidates and adoptions are that run's milestone M2 and were decided upfront by the owner (its `00_PLAN.md`, *Owner rulings*), so this item has no interview and files nothing.

## Step 0. Pre-flight

The newest single-tag bundle, `2026-11-20-v1.108.0`, states base v1.107.0; `git show 65fb2f7^:CLAUDE.md` (the commit before its re-vendor) names v1.107.0. ok.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `47:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.113.0 (MIT).` The last commit touching either payload, `git log -1 --format=%H -- libs/LibKa0s tests/_kit` -> `0c4392d` (GLYPH-01), leaves the line at v1.113.0. `diff -rq` of the v1.113.0 extract against `libs/LibKa0s` and `tests/_kit` is clean apart from the undeclared icons and the voice pack (no sounds line). Base v1.113.0. Base correction: none.

`git -C ../LibKa0s log --oneline v1.113.0..v1.124.0 | wc -l` -> 93 commits; `git -C ../LibKa0s diff --shortstat v1.113.0 v1.124.0` -> 319 files changed, 477441 insertions(+), 657 deletions(-) (ForeverDB's data tables are most of it).

## 3b/3c. Minors

The vendored minors match v1.113.0 file for file (3b). Files whose constant moves or that are new in this range, from the tag's `LibKa0s.xml` (3c loop); every other file is unchanged:

| File | Old | New |
|---|---|---|
| CorePixel.lua | PIXEL_MINOR 1 | PIXEL_MINOR 2 |
| Tooltip.lua | MINOR 1 | MINOR 2 |
| TooltipBlock.lua | (new) | MINOR 1 |
| ForeverDB.lua | (new) | MINOR 4 |
| Verdict.lua | (new) | MINOR 3 |
| VerdictConstants.lua | (new) | CONSTANTS_MINOR 1 |
| VerdictClassData.lua | (new) | CLASSDATA_MINOR 1 |
| VerdictTierTokens.lua | (new) | TIERTOKENS_MINOR 1 |
| VerdictEvaluate.lua | (new) | EVALUATE_MINOR 1 |
| VerdictReads.lua | (new) | READS_MINOR 1 |
| VerdictCollect.lua | (new) | COLLECT_MINOR 1 |
| VerdictFacts.lua | (new) | FACTS_MINOR 1 |
| VerdictScore.lua | (new) | SCORE_MINOR 1 |
| VerdictGear.lua | (new) | GEAR_MINOR 2 |
| VerdictSettings.lua | (new) | SETTINGS_MINOR 2 |
| Feed.lua | (new) | MINOR 3 |
| FeedModel.lua | (new) | MODEL_MINOR 5 |
| FeedRow.lua | (new) | ROW_MINOR 4 |
| FeedRowFit.lua | (new) | FIT_MINOR 1 |
| FeedInput.lua | (new) | INPUT_MINOR 2 |
| FeedPreview.lua | (new) | PREVIEW_MINOR 1 |
| Media.lua | MINOR 13 | MINOR 14 |
| Widgets.lua | MINOR 30 | MINOR 31 |
| WidgetsDragHandle.lua | DRAG_MINOR 17 | DRAG_MINOR 18 |
| WidgetsHeader.lua | HEADER_MINOR 2 | HEADER_MINOR 3 |
| WidgetsDragPlace.lua | (new) | PLACE_MINOR 1 |
| DebugLogDiagnostics.lua | DIAG_MINOR 11 | DIAG_MINOR 15 |
| Options.lua | MINOR 38 | MINOR 39 |
| OptionsTabs.lua | TABS_MINOR 17 | TABS_MINOR 18 |
| OptionsSwitch.lua | SWITCH_MINOR 1 | SWITCH_MINOR 2 |
| OptionsIconChooser.lua | (new) | CHOOSER_MINOR 1 |
| IconBrowser.lua | BROWSER_MINOR 2 | BROWSER_MINOR 3 |
| Sim.lua | MINOR 5 | MINOR 6 |

New majors: TooltipBlock, ForeverDB, Verdict (ten files), Feed (six files). New secondaries on consumed majors: `WidgetsDragPlace.lua` (Widgets) and `OptionsIconChooser.lua` (Options). No file is removed, no consumer file is behind (no skew), and no `NEEDS_*` floor rises.

## 3d. Diffs

Before the copy, against the v1.124.0 extract: content differs exactly in the files above plus the kit files in 3f. After the copy and before the prune, `diff -r --strip-trailing-cr` of the extract against both payloads must be empty; after the prune only the `Only in <extract>/LibKa0s/media/icons` and `media/sounds` lines remain. Both sides are CRLF on disk (`git check-attr eol` -> crlf). The result is in `05_SUMMARY.md`.

## 3e. Consumption

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v /libs/ | grep -v /tests/`: Core (`core/CoreSetup.lua`), Bus, Lifecycle, Launcher, Media, DebugLog, Env, Widgets (`core/WidgetsSetup.lua`; DragHandle in `modules/Bar.lua`), Skin (`core/SkinSetup.lua`, `core/Database.lua`), Perf, Sim (`modules/Sim.lua`), Options (`settings/OptionsSetup.lua`), Slash (`settings/Slash.lua`, `settings/Schema.lua`), Schema. Not consumed: TooltipBlock, ForeverDB, Verdict, Feed, Tooltip, IconBrowser.

## 3f. Kit

`Kit.VERSION` 60 -> 68. Kit files changed: `README.md`, `bindings_xml.lua`, `client_globals_forever.lua`, `framework.lua`, `inventory.lua`, `run-automated-tests.sh`, `vendor_sync.lua`; new: `mock_foreverdb.lua`, `toc_paths.lua`, `test_toc_paths.lua`. Both payloads move together by construction (the v1.9.0 pairing rule).

## 3g. Contract delta

Read for the moved majors this addon consumes (3c x 3e):

- **Core (CorePixel minor 2).** `Core.PixelSize` added; `__PixelSize` stays as the same function. Additive.
- **Media minor 14.** `ICONS` gains `dash` before the generated names; no name moves, so the declaration below still resolves.
- **Widgets minor 31, WidgetsDragHandle minor 18, WidgetsDragPlace minor 1.** `spec.place` and `dock = "anchor"` are opt-in (the place spec is PS-AT in M2). Discovery measured `handle:ApplyWidth` byte-identical, so `tests/perf.lua`'s appearance-pass pins should hold; the gate confirms.
- **WidgetsHeader minor 3.** Badge, crop and shown state on a header mark: additive, no caller here.
- **Sim minor 6.** `Sim:Cover` is lib-level; the seam's four members and this addon's seam stub do not move.
- **DebugLogDiagnostics 11 -> 15.** The report's major list names ForeverDB, Verdict, Feed and TooltipBlock; no member change.
- **Options minor 39 (OptionsIconChooser 1), OptionsTabs 18, OptionsSwitch 2, IconBrowser 3.** `O.IconChooser` and four lease members attach to every instance; `shownWhen { all = }` and a fourth banner act are additive.

### Blockers (fixed in the copy commit)

1. **Kit revision 68's inventory** fails until `tests/run.lua` declares `{ name = "test_toc_paths", dir = "tests/_kit/" }` (LibKa0s `CHANGELOG.md` v1.123.0, *Re-vendor notes (REL-01)*). Added beside the other kit suites.
2. **Options surface parity.** `tests/run.lua` registers the live Options INSTANCE (`NS.Helpers`) as the surface source, and Options minor 39 attaches `O.IconChooser`, `O.IconChooserLease`, `O.IconChooserStandDown`, `O.IconChooserStandUp` and `O.IconChooserIsStoodDown` to it (`libs/LibKa0s/Options.lua` at the tag, `lib:New`). `settings/OptionsSetup.lua`'s degraded stub has none, and this addon has no caller, so the five names join `tests/test_surface_parity.lua`'s ignore list under its no-caller rule (as `Drawer` and `RefreshPanel`).

Checked, not blockers: the TOC comment paths resolve to tracked files (so `test_toc_paths` should pass); `tests/test_loadorder.lua` reads the XML fresh, with no hand-kept file list; no suite pins a moved minor exactly; no host stub mirrors a changed member.

## 3h. Unrecorded tags

The 3h listing (vendored since the store's horizon `2026-08-25`, minus recorded) prints:

```
v1.109.0
v1.111.0
v1.112.0
v1.113.0
```

So one consolidated span bundle is written beside this one: `../2026-12-01-v1.109.0-v1.113.0/`.

## 3i. Icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> line 48, directly under the provenance line: `chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, settings, volume-high.` Kept as written; every name exists at v1.124.0. No sounds line, so no voice pack ships. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop for a name the host forgot to declare.

## 3j. Whole-folder icon tests

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: `tests/test_mediasetup.lua:122` builds a name set from `lib.ICONS` (a lookup, not a file loop) and `:154` opens only declared names; `tests/test_optionssetup.lua:563` opens `info.tga`, which is declared. Nothing assumes the whole folder.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit`: nothing.
