# 05 Summary

- Tag moved v1.113.0 -> v1.124.0, base taken from the CLAUDE.md provenance line. Kit revision 60 -> 68. Thirty-three payload files move or are new (3c): the new majors TooltipBlock, ForeverDB, Verdict and Feed, the new Widgets and Options secondaries `WidgetsDragPlace.lua` and `OptionsIconChooser.lua`, and minors moved on Core, Media, Widgets, DebugLog, Options, IconBrowser, Tooltip and Sim. No file removed, no skew, no `NEEDS_*` floor rises.
- Copy: `diff -r --strip-trailing-cr` of the v1.124.0 extract against both payloads was empty before the prune, and the byte diff was empty too. After the prune the only differences are the `Only in <extract>/LibKa0s/media/icons` and `media/sounds` lines. Nothing was deleted by hand.
- Span bundle: `../2026-12-01-v1.109.0-v1.113.0/` (v1.109.0, v1.111.0, v1.112.0, v1.113.0 were vendored without a bundle). Base correction: none.
- Contract blockers, fixed in the copy commit: the `test_toc_paths` kit suite entry in `tests/run.lua`, and the five `O.IconChooser*` instance members added to `tests/test_surface_parity.lua`'s Options ignore list (no caller in this addon). No re-pin was owed: no suite pins a moved minor exactly, and `tests/perf.lua`'s appearance-pass pins hold.
- LibKa0s icons: line kept as written (13 names, all present at the tag). The prune kept the declared icons and removed all 362 voice-pack files (no sounds line). Provenance split: none.
- README credits: unchanged (Open Iconic and Phosphor ship, and both are credited). Dead stub mirrors: none.
- Gate: `ka0s-bounded luacheck .` 0 warnings / 0 errors in 92 files; `ka0s-bounded lua tests/run.lua` 1143 passed, 0 failed, 1 skipped (1144); `KA0S_KIT_CLIENT=forever` the same, 1143 / 0 / 1 (1144); the 1500-line cap through the kit's `test_layout_cap`.
- Adoption: not part of this item. Milestone M2 of Ka0sAddonsCommonTasks `docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/` adds `02_CANDIDATES.md`, `03_DECISIONS.md` and `04_EXECUTION_PLAN.md` to this bundle; the owner ruled upfront that this addon adopts the DragHandle place spec (PS-AT).

## M2 adoption (PS-AT)

- Adopted the DragHandle place spec (LibKa0s#120) on all three bars: `place = { extent = bar }`, no grow, onDrop or snap (`savePosition` stays the one save). The sim strip docks `dock = "anchor"` on the handle. The host `SetPoint` and per-pass `ApplyWidth` are gone; `NS.PlaceSimStrip` became `NS.PlaceBarHandle`, called by every move path (drop, `RestoreBarPosition`, appearance pass) and by `NS.ShowSimStrips`. All three strip marks kept. `HANDLE_ROOM` checked against the flip and unchanged (03_DECISIONS.md).
- Re-pinned: `test_draghandle` (anchor, width) and `test_sim_strip` (dock, edge, stack, flip, move paths). `tests/perf.lua` did not move (a locked pass places nothing): 87 API calls, 424.4 bytes against the 442 ceiling.
- Declined: none (02_CANDIDATES.md lists what was checked).
- Gate: `ka0s-bounded luacheck .` 0 / 0 in 92 files; `ka0s-bounded lua tests/run.lua` 1150 passed, 0 failed, 1 skipped (1151); `KA0S_KIT_CLIENT=forever` the same; the 1500-line cap; `tests/perf.lua` pass.
- Smoke owed (owner): BAR-28, SIM-7 (`docs/smoke-tests.md`).
