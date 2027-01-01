# 04 — Technical Design

Remediation is a separate engagement. Nothing here has been applied.

## AT-100, AT-100a — stop a frame pick on stand-down

- **Before:** `StandDown` drops the repaint, the preview, the skin picker and the report fill, and leaves a
  pick running.
- **After:** `modules/Attach.lua` gains `Attach.CancelPick()`, which calls `Widgets.FramePickStop()` when
  the member exists. The Widgets stub does not carry it, and its `FramePick` starts nothing, so the guard is
  enough; `tests/test_surface_parity.lua` derives the reached set and may ask for the stub member, in which
  case add a no-op. `StandDown` calls it beside `NS.ClearPreview`.
- `FramePickStop` runs no callback, so nothing is written and the settings do not reopen.
- The picker is shared by every addon on the same LibKa0s copy, and `FramePickStop` stops whichever pick is
  active. Keep a file-local flag set on a successful start and cleared in `onPick` and `onCancel`, and call
  the library only while it is set. `../AuraMaster/modules/FramePicker.lua` does this.
- **Test:** a step 4 case that starts a pick, disables through the write seam, and asserts no pick is active
  and no timer or `OnUpdate` is left. Repeat under the perf hold.

## AT-101, AT-101a — hide the step window on stand-down

- **Before:** disabling with the step window open and idle leaves the window up.
- **After:** `StandDown` calls `NS.Sim:HidePanel()` after `NS.ClearPreview()`. The library-absent stub
  already answers `HidePanel`. The hide fires `onShown`, which refreshes the *Sim mode* box.
- Put the call in `StandDown`, not in `NS.SimStop`, because a second debug hold also reaches `SimStop` and
  must not close the window.
- **Test:** step 5 opens the idle window before disabling and asserts it is hidden and `NS.IsSimOn()` is
  false; the survey takes in the window as well as the bars.

## AT-102 — pin the step window during a session

- **Before:** the close mark and Escape close the window while a session plays.
- **After:** `close = "session"` in the descriptor's `panel` table (Sim minor 8, already vendored). Both are
  gone while a session runs and back when it is idle. Stop, `/at sim stop` and unticking *Sim mode* still end
  it.
- **Changes what the player sees.** SIM-3 and SIM-5 in `docs/smoke-tests.md` ask the player to close the
  window mid-run, so both need rewording, and their results go blank for the owner to run again.
- **Test:** in `tests/test_sim.lua`, the window's name is absent from `UISpecialFrames` during a session and
  present once idle.

## AT-103 — the two long suites

- **Before:** 1184 and 1127 lines, "Accepted" for a third release run.
- **After:** `tests/test_display.lua` split by subject (for example the paint path and the show ladder), and
  `tests/test_schema.lua` split between integrity and row content. Each file under 1000 lines, listed in
  `tests/run.lua`, with the case total unchanged. The watch list drops both rows at the next release run.
- If the owner prefers to wait, the watch list points at `AT-103` instead.

## AT-104 — measure the mode ends

- **Before:** two start scenarios, no end scenarios.
- **After:** `previewStop` (setup `/at unlock`, act `/at lock`) and `simStop` (setup `/at sim start fight`,
  act `/at sim stop`) through `B:transition`, each with a byte ceiling and an API-call or frame count, with
  the measured figure and date in a comment. The *Mode starts* row in `docs/performance.md` becomes *Mode
  starts and ends*.

## AT-80 — docs pass

- **Before:** the eleven items in 02.
- **After:** each line states what the code does today. Where a number adds nothing, drop it so it cannot go
  stale again (items 3 to 7).

## AT-94 — hub size

- **Before:** 490 lines.
- **After:** about 400, by moving detail from *Slash Commands* (47 lines) to `slash-dispatch.md` and from
  *Event Subscriptions* (51 lines) to `data-flow.md`, each leaving a summary and a link. Both headings stay.
