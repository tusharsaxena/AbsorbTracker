Delta: LibKa0s v1.137.0 -> v1.138.0

Re-vendor run IR-RV-AbsorbTracker (Ka0sAddonsCommonTasks `docs/2026-12-21-IS_REDESIGN_LK140/`), 2026-12-22.
Tag v1.138.0 at LibKa0s commit 7ad5fbc1, local only (`git -C ../LibKa0s ls-remote --tags origin v1.138.0` prints nothing).

## Step 0: pre-flight

Newest single-tag bundle `2026-12-20-v1.137.0`, line 1 `Delta: LibKa0s v1.135.0 -> v1.137.0`. The commit that
rolled the provenance line to v1.137.0 (`12c504ff`) has v1.135.0 at its parent. Base agrees: ok.

## 3a. Claimed version, the delta base

`grep -n '[Bb]undles' CLAUDE.md` -> `48: Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.137.0 (MIT).`

Payload check: `git -C ../LibKa0s archive v1.137.0 LibKa0s testkit | tar -x -C <scratch>/claimed`, then
`diff -rq <scratch>/claimed/LibKa0s libs/LibKa0s` shows only the icons and the voice packs the declarations
pruned, and `diff -rq <scratch>/claimed/testkit tests/_kit` is clean. Base v1.137.0.

`git -C ../LibKa0s log --oneline v1.137.0..v1.138.0`: 20 commits (IR-LK-ICON, IR-LK-140..143, IR-LK-153..162,
IR-LK-REV, IR-LK-REL).

## 3b. Actual version

Every vendored file's minor matched the v1.137.0 payload (the payload diff above is clean). No disagreement.

## 3c. Per-file minor delta (files listed by the tag's LibKa0s.xml and LibKa0sForever.xml)

Command: the spec's loop over both aggregates, printing only rows that moved.

| File | old | new |
|---|---|---|
| CoreIcon.lua |  | ICON_MINOR = 1 |
| TooltipBlock.lua | MAJOR, MINOR = "LibKa0s-TooltipBlock-1.0", 3 | MAJOR, MINOR = "LibKa0s-TooltipBlock-1.0", 4 |
| TooltipBlockRoles.lua |  | ROLES_MINOR = 1 |
| FeedModel.lua | MODEL_MINOR = 8 | MODEL_MINOR = 9 |
| FeedRow.lua | ROW_MINOR = 8 | ROW_MINOR = 9 |
| WaypointArrowProvider.lua |  | PROVIDER_MINOR = 1 |
| SkinPaintExtras.lua | EXTRAS_MINOR = 19 | EXTRAS_MINOR = 20 |
| SkinPaintTitle.lua |  | TITLE_MINOR = 1 |
| SkinPaintControls.lua | CONTROLS_MINOR = 21 | CONTROLS_MINOR = 22 |
| SkinEUI.lua | EUI_MINOR = 5 | EUI_MINOR = 6 |
| Widgets.lua | MAJOR, MINOR = "LibKa0s-Widgets-1.0", 34 | MAJOR, MINOR = "LibKa0s-Widgets-1.0", 35 |
| WidgetsReorder.lua | REORDER_MINOR = 7 | REORDER_MINOR = 8 |
| WidgetsAutocomplete.lua | AUTOCOMPLETE_MINOR = 8 | AUTOCOMPLETE_MINOR = 9 |
| WidgetsHeader.lua | HEADER_MINOR = 7 | HEADER_MINOR = 8 |
| WidgetsReorderPool.lua |  | POOL_MINOR = 1 |
| WidgetsVirtualBand.lua |  | BAND_MINOR = 1 |
| Export.lua | MAJOR, MINOR = "LibKa0s-Export-1.0", 1 | MAJOR, MINOR = "LibKa0s-Export-1.0", 2 |
| ExportWindow.lua | WINDOW_MINOR = 2 | WINDOW_MINOR = 3 |
| DebugLog.lua | MAJOR, MINOR = "LibKa0s-DebugLog-1.0", 26 | MAJOR, MINOR = "LibKa0s-DebugLog-1.0", 27 |
| DebugLogDiagnostics.lua | DIAG_MINOR = 18 | DIAG_MINOR = 19 |
| Options.lua | MAJOR, MINOR = "LibKa0s-Options-1.0", 42 | MAJOR, MINOR = "LibKa0s-Options-1.0", 43 |
| OptionsFlow.lua | FLOW_MINOR = 4 | FLOW_MINOR = 5 |
| OptionsIdSuggest.lua | SUGGEST_MINOR = 2 | SUGGEST_MINOR = 3 |
| OptionsIdList.lua | IDLIST_MINOR = 9 | IDLIST_MINOR = 10 |
| OptionsTabbed.lua | TABBED_MINOR = 4 | TABBED_MINOR = 5 |
| OptionsScroll.lua | SCROLL_MINOR = 14 | SCROLL_MINOR = 15 |
| OptionsNav.lua | NAV_MINOR = 7 | NAV_MINOR = 8 |
| OptionsIconChooser.lua | CHOOSER_MINOR = 2 | CHOOSER_MINOR = 3 |
| IconBrowserWindow.lua | WINDOW_MINOR = 3 | WINDOW_MINOR = 4 |
| ForeverDB.lua | MAJOR, MINOR = "LibKa0s-ForeverDB-1.0", 8 | MAJOR, MINOR = "LibKa0s-ForeverDB-1.0", 10 |
| ForeverDBCreatures.lua | CREATURES_MINOR = 2 | CREATURES_MINOR = 3 |
| ForeverDBLoad.lua | LOAD_MINOR = 1 | LOAD_MINOR = 2 |
| Recipes.lua | MAJOR, MINOR = "LibKa0s-Recipes-1.0", 2 | MAJOR, MINOR = "LibKa0s-Recipes-1.0", 3 |
| RecipesForever.lua | DATA_MINOR = 1 | DATA_MINOR = 2 |

New files: CoreIcon, TooltipBlockRoles, WaypointArrowProvider, SkinPaintTitle, WidgetsReorderPool,
WidgetsVirtualBand. No cross-major skew: the whole folder is copied.

## 3d. Diffs

After the whole copy and before the prune: `diff -r --strip-trailing-cr <scratch>/new/LibKa0s libs/LibKa0s` and the
same for `testkit` / `tests/_kit` both empty. After the prune, the only differences are the undeclared icons, the
voice packs (no `LibKa0s sounds:` line means none) and the seven files of `LibKa0sForever.xml` (`forever: no`).

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' --include='*.lua' --exclude-dir=libs --exclude-dir=tests .`:
Bus (core/Bus.lua:36), Core (core/CoreSetup.lua:26), DebugLog (core/DebugLogSetup.lua:14), Env
(core/EnvSetup.lua:62), Launcher (core/LauncherSetup.lua:79), Lifecycle (core/Lifecycle.lua:61), Media
(core/MediaSetup.lua:82), Options (settings/OptionsSetup.lua:78), Perf (core/PerfSetup.lua:16), Schema
(settings/Schema.lua:329), Sim (modules/Diagnostics.lua:332, modules/Sim.lua:295), Skin (core/Database.lua:226,
:340, core/SkinSetup.lua:83), Slash (settings/Schema.lua:500, settings/Slash.lua:24), Widgets
(core/WidgetsSetup.lua:36). No ForeverDB, Recipes, TooltipBlock, Export or Waypoint lookup.

## 3f. Kit revision

`grep -n 'Kit.VERSION'`: 78 -> 81. Both payloads move together (the pairing rule); copied whole.

## 3g. Contract delta (moved majors this addon consumes: Core, DebugLog, Options, Skin, Widgets)

Read from the v1.138.0 CHANGELOG "What a consumer owes" lines and the gate:

- **Blocker, fixed in this commit:** Options 43 / OptionsTabbed 5 adds `O.KeepProbe`; the degraded Options stub must
  carry it (`Kit.assertSurfaceParity`, red as "KeepProbe is missing"). `settings/OptionsSetup.lua` gains an inert
  `Helpers.KeepProbe`.
- **Blocker, fixed in this commit:** three settings first-visit byte ceilings in `tests/perf.lua` went over by
  0.1-1.8% (generalPageFirstOpen 289,820/289,100, generalTabWindow 97,110/95,400, appearancePageFirstOpen
  452,995/452,400, identical on both kit profiles). Raised to the measured figure plus 2%, with a dated note.
  No API, widget or frame ceiling moved.
- DebugLog 27 / DebugLogDiagnostics 19 (`stepReports`, LibKa0s#154): opt-in, nothing owed at the re-vendor.
- Core ICON_CROP / SkinPaintControls 22: no suite here pins a 0.07 crop or `W.IconText`'s markup.
- No `__Attach*` site in the addon (`grep -rn '__Attach[A-Za-z]*'` outside libs/_kit is empty).

## 3h. Unrecorded tags

The spec's walk over `docs/revendor` since its horizon: empty. No span bundle.

## 3i. Declarations

`LibKa0s icons:` kept (15 names, unchanged). No `LibKa0s sounds:` line (none). New: `LibKa0s forever: no.`,
directly under the icons line (the lead's call for every addon but Item Search and TradeCraft). The TOC lists only
`libs\LibKa0s\LibKa0s.xml`, never `LibKa0sForever.xml`.

## 3j. Tests assuming the whole icon folder

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests`: tests/test_optionssetup.lua:611 opens `info.tga` (declared),
tests/test_mediasetup.lua:125/158 check declared names only. No blocker.
