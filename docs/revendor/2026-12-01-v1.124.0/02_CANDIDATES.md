# 02 Candidates, LibKa0s v1.113.0 -> v1.124.0

Sources: Ka0sAddonsCommonTasks `docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/inputs/discovery.json` (entry `"addon": "AbsorbTracker"`, a scan and a skeptic pass over the whole span), re-verified against this repo after the RV124-AT copy and against LibKa0s `docs/api/Widgets/version-31.4.7.18.3.8.8.7.3.2.1-docs.md` and the vendored `libs/LibKa0s/WidgetsDragPlace.lua`.

## The one candidate: `placespec`

**DragHandle place spec (`spec.place = { extent = bar }`), and the sim strip on `dock = "anchor"`** (LibKa0s#120: WidgetsDragHandle 18, Widgets 31, WidgetsDragPlace 1; shipped v1.123.0). Discovery's recommendation: `owner`. Effort M, user-visible.

Evidence (line numbers as discovery read them, before PS-AT):

- Host code: `modules/Bar.lua:110-187` `buildHandle` (the `Widgets.DragHandle` spec, `onSettings` at :166-173); `modules/Bar.lua:184-185` the host anchor `handle:SetPoint("BOTTOM", bar, "TOP", 0, Widgets.DRAG_HANDLE.GAP)`; `modules/Display.lua:275-282` the host width `handle:ApplyWidth(barWidth)` on every appearance pass; `modules/Bar.lua:207-218` `buildSimStrip` (`TestStrip` with `dock = "hud"`, `target = bar`, `clear = bar.handle`); `modules/Bar.lua:235-237` `NS.PlaceSimStrip` and its callers (`savePosition`, `RestoreBarPosition`, `UpdateBarAppearance`); `modules/Display.lua:21-29` `HANDLE_ROOM` and `NS.DefaultPosition`'s stack spacing, which assume the strip sits on top.
- Library: the Widgets 31 doc, *The place spec*, *The anchor dock* and *What a consumer owes* ("pass `place = { extent, grow }` and `openSettings`, dock the test strip with `dock = "anchor"`, and drop the host's own `SetPoint` / width code"); `WidgetsDragPlace.lua` `AnchorSide` (no grow -> TOP), `layout` (`ApplyWidth(extent width)`, the flip when the stack would clip, docked strips stacked beyond the handle and given the mouse while it shows), `attach` (re-places only on the handle's OnShow / OnHide and the extent's OnSizeChanged), `drop` (returns before any re-layout when `place.onDrop` is absent). LibKa0s CHANGELOG v1.123.0 REL-01 names "the DragHandle place spec for every HUD anchor on DragHandle".

Change proposed: pass `place = { extent = bar }` (no grow, so the side stays TOP; no `onDrop` or `snap`, so `savePosition` keeps saving the point); drop the host `SetPoint` and the per-pass `ApplyWidth`; dock the sim strip `dock = "anchor"`, `handle = bar.handle`; every host move path calls `bar.handle:Place()` in place of `strip:Place()`; re-pin `test_draghandle`, `test_sim_strip` and, if it moves, `tests/perf.lua`'s exact API-call pin.

Value (skeptic-corrected): small. About three host lines and the per-pass width call go, and the strip follows a bar width change by itself. Re-placing after a move stays the host's job.

Risk: the default stack assumes the strip on top, so a flipped strip could cover a neighbour; the flip goes stale if any move path misses `handle:Place()`; the draghandle, sim-strip and perf pins may move. User-visible: near the screen's top the drag strip now flips under the bar (only the sim strip flipped before); the anchor-docked sim strip takes the mouse while the handle shows and routes its right-click to settings; a locked bar's sim strip moves into the handle's slot, 2 px off the bar.

## Checked, no candidate

From discovery's `notApplicable`, confirmed: `Core.PixelSize` (no `__PixelSize` read); TooltipBlock (no tooltip the addon writes into); Tooltip minor 2 `PlaceOr` / `FollowGrowth` / `HideFor` / `ShowLines` (the library places the strip tooltips, settings tooltips go through Options, the launcher has no `onTooltipShow`); `O.IconChooser` / `IB.Lease` / `IB.Resolve` (no user-picked icon); `shownWhen {all=}` (no conditional row); the header mark badge, crop and shown state (no `HeaderButtons`); Feed (no toast feed); the PageBanner fourth act (the addon uses PageHeader); ForeverDB (no Forever world data); Verdict (no gear judging); the Sim lazy stand-up, read seam and `Sim:Cover` (the seam wraps an empty table); the media dash icon; the kit `keybindThroughTab` mock (no bindings); the optional X on a HUD anchor (ruled out by AF-STRIP-AT); `openSettings` alone (a rename of `onSettings` with no gain); `place.onDrop` / `snap` (savePosition already saves the drop; snap would be a new feature).

## Blockers

Both fixed in the RV124-AT copy commit (01_DELTA.md, 05_SUMMARY.md): the `test_toc_paths` kit suite entry, and the five `O.IconChooser*` names on `tests/test_surface_parity.lua`'s Options ignore list.
