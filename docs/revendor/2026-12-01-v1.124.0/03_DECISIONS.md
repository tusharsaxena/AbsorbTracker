# 03 Decisions

No interview and no GitHub issue in this run: the owner ruled upfront (Ka0sAddonsCommonTasks `docs/2026-12-01-REVENDOR_LIBKA0S_V1_124/00_PLAN.md`, *Owner rulings*, 2026-12-01), and declines are recorded here rather than filed (owner rulings of 2026-11-06 and 2026-12-01).

## Adopted

**`placespec` -> PS-AT.** Owner ruling: *DragHandle place spec (#120): adopt in all six*, AbsorbTracker included. The lead's detail rulings, each followed:

| Ruling | Done |
|---|---|
| Pass `place = { extent = <frame>, grow = <growth> }` where the display grows | `place = { extent = bar }`. A bar does not grow, so no `grow`: the side is TOP by `AnchorSide`'s rule. |
| No `onDrop`, no snap, so the addon's own save path keeps saving the point | Neither is passed; `savePosition` (`modules/Bar.lua`) stays the one writer for both grab points. |
| Dock the sim strip with `dock = "anchor"` on the handle | `buildSimStrip` passes `dock = "anchor"`, `handle = bar.handle`; the `dock = "hud"` / `target` / `clear` spec is gone. |
| Every host move path calls `handle:Place()` | One seam, `NS.PlaceBarHandle(bar)` (replaces `NS.PlaceSimStrip`), called by the drop (`savePosition`, both grab points), `RestoreBarPosition` (which the POSITION bus runs for a profile change, copy, reset and Reset position) and every appearance pass; `NS.ShowSimStrips(true)` places through it too, so a never-fitted locked handle is fitted before its strip takes its width. It calls `handle:Place()` while the handle or the strip shows (a hidden one places itself on show). |
| Drop the host `SetPoint` and `ApplyWidth` the spec replaces | The build-time `handle:SetPoint(...)` and the per-pass `handle:ApplyWidth(barWidth)` are removed. |
| Keep all three strip marks (AF-STRIP-AT) | `?`, settings and X stay; `onClose` is still passed. |
| Check the default stacking constants (`HANDLE_ROOM`) against a strip that flips | Checked and unchanged. The flip happens only while the stack would leave the top of the screen; the default stack sits about the screen's center (the focus bar two steps above it), so no default bar flips, and `HANDLE_ROOM = DRAG.HEIGHT + DRAG.GAP` is still what keeps an unflipped strip off the bar above. A new case (`test_draghandle`, *the default stack keeps every unflipped handle clear of the bar above it*) pins both on a 1080-high screen. A bar the player drags to the top flips its strip under itself, onto empty screen or onto whatever the player put there, which is the library's documented behaviour. |
| Re-pin the draghandle, sim-strip and perf pins that legitimately move | `test_draghandle` (anchor and width cases) and `test_sim_strip` (dock, edge, stack, flip and move-path cases) re-pinned, each with its reason in the case comment and the commit body. `tests/perf.lua` did **not** move: it measures a locked appearance pass, where nothing shows and `NS.PlaceBarHandle` places nothing, so it still reads 87 API calls and 424.4 bytes (ceiling 442). |

`openSettings` was not adopted: `onSettings` already routes the gear and every right-click (the strip's, each mark's, and now the anchor-docked sim strip's through the handle's right-click) to `NS.OpenUnitSettings(unit)`. It would be a rename with no gain (discovery, `notApplicable`).

## Declined

None for this addon. `plan-data/declined.tsv` carries no AbsorbTracker row, and discovery named no other candidate (02_CANDIDATES.md, *Checked, no candidate*).

## Review addendum (PS-AT review, 2026-12-01)

The row above, *Check the default stacking constants*, was only half right, and is kept as written. The independent
review of PS-AT found that the check counted the handle and not the sim strip docked beyond it. Unlocked during
`/at sim`, the anchor-docked strip sits one `GAP` past the handle and takes the mouse there (Widgets `placeOneStrip`),
so on the old step (bar 20 + `HANDLE_ROOM` 20 + 8 = 48) the player bar's cyan strip ran from 32 to 50 px above the
player bar's top, over the target bar's bottom 12 px, taking its drags and its right-click. *Fixed in `PS-AT: Address
review findings`:* `modules/Display.lua` adds `SIM_STRIP_ROOM = TEST_STRIP.HEIGHT + DRAG_HANDLE.GAP` (20 px, read off
the library's published figures, 0 through the `core/WidgetsSetup.lua` stub) to the default step, which becomes 68.
A profile that keeps the stacked default sees Target at y 68 and Focus at y 136 (were 48 and 96); a saved position
does not move. The case is now *the default stack keeps every unflipped handle and its shown sim strip clear of the
bar above*, which measures the strip at the offset the library lays it at; `test_display`, `test_layoutguard` and
`test_surface_parity` (the stub's new `TEST_STRIP` member) are re-pinned with it, and SIM-7 gains a Reset position
clause that checks the clearance in the client.
