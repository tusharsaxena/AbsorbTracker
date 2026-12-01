# 04 Execution plan

One M2 item in this repo, on `feat/2026-12-01-revendor-libka0s-v1-124`, after RV124-AT.

## PS-AT: the DragHandle place spec and the anchor-docked sim strip

1. **Characterize today.** `tests/test_draghandle.lua` gains a case pinning the anchor (`BOTTOM` to the bar's `TOP` at `DRAG_HANDLE.GAP`); the existing width, sim-strip edge, stack, flip and move-path cases already pinned the rest. Green before any production change.
2. **The new behaviour, red first.** New and re-pinned cases, all red against the pre-PS-AT code (checked by stashing `modules/Bar.lua` and `modules/Display.lua`: 11 failed):
   - `test_draghandle`: the spec carries `place = { extent = bar }` with no grow, side, onDrop or snap and every handle answers `Place` / `Extent`; the anchor on `handle:Place()`; the flip under a bar at the screen's top (`IsFlipped`, `Side`); the default stack keeps every unflipped strip clear of the bar above; the width cases measure the bar frame (armed through the kit's `__setGeom`).
   - `test_sim_strip`: docked `dock = "anchor"` on its own handle; in the hidden handle's slot on a locked bar; stacked beyond a shown handle (22 px); as wide as the handle; flipped with the handle; right-click opens the bar's settings only while the handle shows; every move path (restore, drop, appearance pass, `ShowSimStrips`) calls `handle:Place()`, and nothing is placed while nothing shows.
3. **Implement.** `modules/Bar.lua`: `place = { extent = bar }` on the spec, the host `SetPoint` removed, the sim strip docked `dock = "anchor"`, `NS.PlaceSimStrip` replaced by `NS.PlaceBarHandle`. `modules/Display.lua`: the per-pass `ApplyWidth` removed, the handle shown or hidden with `SetShown`, then `NS.PlaceBarHandle`; `RestoreBarPosition` calls it. No feature-detect beyond `handle.Place`: LibStub serves Widgets 31 or newer whenever this copy loads, and with no library there is no handle (the documented degradation).
4. **Gate.** `ka0s-bounded luacheck .` 0/0; `ka0s-bounded lua tests/run.lua` and `KA0S_KIT_CLIENT=forever` both green; the 1500-line cap; `tests/perf.lua` pass. `docs/test-cases.md` regenerated, README badge set, `docs/ARCHITECTURE.md` and `docs/module-map.md` follow.
5. **Smoke.** BAR-28 and SIM-7 added to `docs/smoke-tests.md` (owner's to run).
6. **Commit** `PS-AT: ...`, with this bundle's 02-04 and the updated 05_SUMMARY.md.
