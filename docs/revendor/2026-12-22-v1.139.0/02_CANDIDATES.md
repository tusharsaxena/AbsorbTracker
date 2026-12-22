# Candidates: LibKa0s v1.138.0 -> v1.139.0

Source: the tag's CHANGELOG v1.139.0 block (its "What a consumer owes" lines) and the run's spec
(Ka0sAddonsCommonTasks `docs/2026-12-22-IR_FOLLOWUPS/03_SPEC.md` section 2, which names no AbsorbTracker item).

## A. Delivered on the re-vendor alone

- The band is never redrawn inside its own pass (FU-LK-VB, WidgetsVirtualBand 2). This addon draws no band, so it
  carries the fix with nothing to see.
- Opt-in extensions with no effect on a caller that passes none of them: WidgetsReorder 9 / WidgetsReorderPool 2
  (FU-LK-POOL), OptionsTabbed 6 `KeepOwn` / `KeepDefer` (FU-LK-KEEP; this addon's kept tabs at
  settings/General.lua and settings/UnitPanel.lua keep minor 5's behaviour), ExportWindow 4 / ExportChat 1
  (FU-LK-163), TooltipBlock 5 / TooltipBlockRoles 2 (FU-LK-TIPFONT).

## B. Host change required

1. `O.KeepOwn` / `O.KeepDefer` on a kept tab body (OptionsTabbed 6). Additive. No AbsorbTracker tab hangs its own
   objects on a body or fills after `render` returns, so there is nothing to attach.
2. `W.ReorderPool` kinds, heights, host widgets and stepped first build; `W.RowBox` (Widgets 35, WidgetsReorder 9,
   WidgetsReorderPool 2). Additive. This addon has no reorder list.

## C. Whole-module adoption

TooltipBlock (tooltip role fonts) and Export (export window, Print to Chat): this addon draws no such surface.
Not candidates for this addon.
