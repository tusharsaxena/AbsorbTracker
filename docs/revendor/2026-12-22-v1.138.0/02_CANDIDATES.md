# Candidates: LibKa0s v1.137.0 -> v1.138.0

Source: the tag's CHANGELOG v1.138.0 block (its "What a consumer owes" / "To adopt" lines) and the run's adoption
matrix (Ka0sAddonsCommonTasks `docs/2026-12-21-IS_REDESIGN_LK140/04_EXECUTION_PLAN.md`, M3).

## A. Delivered on the re-vendor alone

- Kept tab bodies survive every view switch, and a first visit draws above the fold (LibKa0s#160; Options 43,
  OptionsFlow 5, OptionsTabbed 5, OptionsScroll 15, OptionsNav 8). This addon already passes `keep = true`
  (settings/General.lua:635, settings/UnitPanel.lua:353).
- Header title bounded against the far-side controls (LibKa0s#140; SkinPaintTitle 1, WidgetsHeader 8).
- `S.IconBorder`'s default zoom reads `ICON_CROP` (0.08) (SkinPaintControls 22).

## B. Host change required

1. Icon crop sites onto `Core.CropIcon` / `Core.SetIcon` / `W.IconText`, zoom floor `Core.IconFloor` (owner R11, R18).
   Additive/replacing small host code. Files: any hand-written crop in modules/ and settings/.
2. `stepReports = true` on the debug console, so RunDiagnostics steps (LibKa0s#154, DebugLog 27). Additive;
   alternative is keeping the recorded "RunDiagnostics not stepped" deviation.

## C. Whole-module adoption

TooltipBlock roles (#142), WaypointArrowProvider (#141), Export job (#159), ReorderPool (#161), VirtualBand (#162),
ForeverDB/Recipes (#153, #155-#158): this addon draws no such surface. Not candidates for this addon.
