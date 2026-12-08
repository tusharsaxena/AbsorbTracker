Delta: LibKa0s v1.124.1 -> v1.129.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.129.0 LibKa0s testkit tools` (tag object a47890cf, commit 1e8cca11, pushed: `git -C ../LibKa0s ls-remote --tags origin v1.129.0` prints it). Run under item RV-AbsorbTracker of Ka0sAddonsCommonTasks `docs/2026-12-08-COLLECTION_SWEEP/` (milestone M6, `01_SPEC.md` §6), Steps 0 to 7 of `/dev-copilot:wow-revendor-libka0s` 2.13.1, non-interactive: the run lead's standing rules stand in for the interview, and a decline is a row in the run's `DECLINES.md` register (owner ruling), never a GitHub issue.

## Step 0. Pre-flight

The newest single-tag bundle, `2026-12-02-v1.124.1`, states base v1.124.0; `git show 87a7026^:CLAUDE.md` (the commit before its re-vendor, RV1241-AT) names v1.124.0. ok.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `47:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.124.1 (MIT).` The last commit touching either payload, `git log -1 --format=%H -- libs/LibKa0s tests/_kit` -> `87a7026` (RV1241-AT), leaves the line at v1.124.1, and `git log --format='%h %s' 87a7026..HEAD -- CLAUDE.md` is empty. `diff -rq` of the v1.124.1 extract against `libs/LibKa0s` is clean apart from the undeclared icons and the voice pack (no sounds line), and against `tests/_kit` it is clean. Base v1.124.1. Base correction: none.

`git -C ../LibKa0s log --oneline v1.124.1..v1.129.0` -> 69 commits (v1.125.0 to v1.128.0, the Loot History feedback rounds and the TradeCraft recipe data; v1.129.0, milestone M3 of this sweep). `git -C ../LibKa0s diff --stat v1.124.1 v1.129.0` -> 317 files changed, 247085 insertions(+), 2118 deletions(-); most of it is `RecipesForever.lua` and `GatherNodes.lua` data, tests and `docs/api/`.

## 3b/3c. Minors

The vendored minors match v1.124.1 file for file (3b). Files whose constant moves, from the tag's `LibKa0s.xml` (3c loop); every other file is unchanged:

| File | Old | New |
|---|---|---|
| Core.lua | MINOR 20 | MINOR 21 |
| CorePixel.lua | PIXEL_MINOR 2 | PIXEL_MINOR 3 |
| TooltipBlock.lua | MINOR 1 | MINOR 2 |
| Lifecycle.lua | MINOR 3 | MINOR 4 |
| Bus.lua | MINOR 2 | MINOR 3 |
| Schema.lua | MINOR 3 | MINOR 4 |
| ForeverDB.lua | MINOR 4 | MINOR 6 |
| Recipes.lua | (new) | MINOR 2 |
| RecipesForever.lua | (new) | DATA_MINOR 1 |
| GatherNodes.lua | (new) | GATHER_MINOR 1 |
| Verdict.lua | MINOR 3 | MINOR 4 |
| VerdictSettings.lua | SETTINGS_MINOR 2 | SETTINGS_MINOR 3 |
| Toast.lua | MINOR 4 | MINOR 5 |
| Feed.lua | MINOR 4 | MINOR 5 |
| FeedModel.lua | MODEL_MINOR 6 | MODEL_MINOR 8 |
| FeedRow.lua | ROW_MINOR 5 | ROW_MINOR 8 |
| FeedRowFit.lua | FIT_MINOR 2 | FIT_MINOR 3 |
| FeedPreview.lua | PREVIEW_MINOR 2 | PREVIEW_MINOR 3 |
| CalloutSettings.lua | SETTINGS_MINOR 6 | SETTINGS_MINOR 7 |
| Charts.lua | MINOR 3 | MINOR 4 |
| Skin.lua | MINOR 18 | MINOR 19 |
| SkinAce.lua | ACE_MINOR 9 | ACE_MINOR 10 |
| Widgets.lua | MINOR 31 | MINOR 32 |
| WidgetsDragHandle.lua | DRAG_MINOR 18 | DRAG_MINOR 19 |
| WidgetsCopyWindow.lua | COPY_MINOR 7 | COPY_MINOR 8 |
| WidgetsHeader.lua | HEADER_MINOR 3 | HEADER_MINOR 4 |
| WidgetsDragPlace.lua | PLACE_MINOR 2 | PLACE_MINOR 3 |
| Export.lua | (new) | MINOR 1 |
| ExportWindow.lua | (new) | WINDOW_MINOR 1 |
| DebugLog.lua | MINOR 23 | MINOR 24 |
| DebugLogDiagnostics.lua | DIAG_MINOR 15 | DIAG_MINOR 17 |
| DebugLogGates.lua | GATES_MINOR 1 | GATES_MINOR 2 |
| Slash.lua | MINOR 23 | MINOR 24 |
| Launcher.lua | MINOR 11 | MINOR 12 |
| Options.lua | MINOR 39 | MINOR 40 |
| OptionsWidgets.lua | WIDGETS_MINOR 46 | WIDGETS_MINOR 47 |
| OptionsAppearance.lua | APPEARANCE_MINOR 7 | APPEARANCE_MINOR 8 |
| OptionsSkinPickerQueue.lua | QUEUE_MINOR 1 | QUEUE_MINOR 2 |
| OptionsMedia.lua | MEDIA_MINOR 4 | MEDIA_MINOR 5 |
| OptionsIconChooser.lua | CHOOSER_MINOR 1 | CHOOSER_MINOR 2 |
| IconBrowser.lua | BROWSER_MINOR 3 | BROWSER_MINOR 4 |
| IconBrowserLease.lua | (new) | LEASE_MINOR 1 |
| Perf.lua | MINOR 16 | MINOR 17 |
| Sim.lua | MINOR 6 | MINOR 7 |
| SimPanel.lua | SIM_PANEL_MINOR 11 | SIM_PANEL_MINOR 12 |
| SimPanelRender.lua | RENDER_MINOR 4 | RENDER_MINOR 5 |

Six files are new in this range: Recipes, RecipesForever, GatherNodes, Export, ExportWindow and IconBrowserLease, each loaded by a new `LibKa0s.xml` line. No file is removed. No consumer file is behind (no skew), and the CHANGELOG v1.129.0 block states no `NEEDS_*` floor rose.

## 3d. Diffs

Before the copy, `diff -rq --strip-trailing-cr` of the v1.129.0 extract against `libs/LibKa0s` differs in the files above (and the undeclared `media/icons` and `media/sounds` lines); against `tests/_kit` it differs in the files kit revisions 69 to 72 changed. Both sides are CRLF on disk (`git check-attr eol` -> crlf). The after-copy result is in `05_SUMMARY.md`.

## 3e. Consumption

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0"(, true)?\)' . --include='*.lua' | grep -v /libs/ | grep -v /tests/` -> Skin (`core/Database.lua:226`, `:337`, `core/SkinSetup.lua:83`), Bus (`core/Bus.lua:36`), Lifecycle (`core/Lifecycle.lua:61`), Core (`core/CoreSetup.lua:26`), Launcher (`core/LauncherSetup.lua:79`), Media (`core/MediaSetup.lua:82`), Env (`core/EnvSetup.lua:62`), DebugLog (`core/DebugLogSetup.lua:14`), Widgets (`core/WidgetsSetup.lua:29`), Perf (`core/PerfSetup.lua:16`), Sim (`modules/Sim.lua:167`), Options (`settings/OptionsSetup.lua:76`), Slash (`settings/Slash.lua:24`, `settings/Schema.lua:497`) and Schema (`settings/Schema.lua:328`). Unchanged from the v1.124.1 bundle. Not consumed: Export, Recipes, GatherNodes, Feed, Callout, Toast, Verdict, Charts, TooltipBlock, ForeverDB, IconBrowser, WaypointArrow and the rest (Step 5, class C).

## 3f. Kit

`Kit.VERSION` 68 -> 72 (`grep -n 'Kit.VERSION' <extract>/testkit/framework.lua tests/_kit/framework.lua`). Both payloads move together by construction (the v1.9.0 pairing rule). Revision 72 adds `M.__hooks()`, `M.__fireHooks(...)`, a cheaper `M.__fire`, `Kit.flushNotes` and the lint-config gate's library side; no suite here pins a kit revision (`grep -rnE 'KIT_VERSION|Kit\.VERSION' tests --include='*.lua' | grep -v _kit/` is empty).

## 3g. Contract delta

Read for the moved majors this addon consumes (3c x 3e): Core, Lifecycle, Bus, Schema, Skin, Widgets, DebugLog, Slash, Launcher, Options, Perf, Sim. The member manifests (`docs/api/<Major>/members-<key>.json`, v1.124.1 against v1.129.0) only add: Core `PixelStop`, `RefreshPixels`; Skin `Escape`; DebugLog `UNCHANGED_SUFFIX_FORMAT`; Slash `PERF_HELD_LINE`; Options `CreateMediaPicker`. Lifecycle, Bus, Schema, Widgets, Launcher, Perf and Sim manifests differ only in the key (the LKA-7 lint and documentation moves, and descriptor fields that are not members).

Behavior under surfaces whose signature did not move:

- WidgetsDragPlace 3 changes how a strip docked `dock = "anchor"` takes its width. This addon docks the sim TestStrip that way (`modules/Bar.lua:220`). The order is the engine's read of the handle's width first, "so plain geometry is unchanged" (v1.129.0 `docs/api/Widgets/version-32.4.7.19.3.8.8.8.4.2.3-docs.md:25`). The bars are on plain geometry, so nothing changes on screen.
- Slash 24's perf-hold refusal fires only when the descriptor passes `isPerfHeld` (`docs/api/Slash/version-24.2-docs.md:49`). Absent, the dispatcher is unchanged.
- Sim 7's `d.panel.onShown` and `d.panel.close` are opt-in descriptor fields (`docs/api/Sim/version-7.3.12.5-docs.md:46-49`).
- OptionsWidgets 47's function tooltips and `gapBelow`/`gapAbove` are opt-in; a string tooltip draws byte for byte as before.
- OptionsAppearance 8 adds one 8px spacer after the Skin tab's skin note (owner-visible, library-drawn). This addon draws the library's Skin tab, so the gap reaches it on the copy (class A).

`grep -rn '__Attach' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` -> nothing. No host-supplied member's call site moves.

### Blockers

None.

### Pins

`grep -rnE 'MODULES\.|_MINOR|KIT_VERSION|Kit\.VERSION' tests --include='*.lua' | grep -v '^tests/_kit/'` -> nothing, so no suite pins a moved minor, version key or kit revision. No suite hand-types the library's file list (`grep -rln 'WidgetsDragPlace.lua\|IconBrowser.lua' tests --include='*.lua' | grep -v _kit` is empty), so `Export.lua`, `ExportWindow.lua` and `IconBrowserLease.lua` need no list entry. `tests/run.lua:388-389` names kit revision 68 as the revision that brought the toc-file-§5 inventory; that is history and stays.

## 3h. Unrecorded tags

The 3h listing (vendored since the store's horizon `2026-08-25`, minus recorded) prints nothing. No span bundle.

## 3i. Icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> line 48, directly under the provenance line: `chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, settings, volume-high.` Kept as written. No sounds line, so no voice pack ships. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop for a name the host forgot to declare.

## 3j. Whole-folder icon tests

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: `tests/test_mediasetup.lua:122` builds a name set from `lib.ICONS` and `:154` opens only declared names; `tests/test_optionssetup.lua:563` opens `info.tga`, which is declared. Nothing assumes the whole folder.

## Dead stub mirrors

`grep -rn '__releaseChrome\|__createLazyMedia' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit`: nothing.
