# Analysis — 20261210-115114

- **Addon:** AbsorbTracker 1.12.0 (record schema 2, client interface 16001 — WoW Forever)
- **Record validated:** dump `addon` = `AbsorbTracker`, the repository this bundle sits in; dump
  `version` = `1.12.0`, matching `AbsorbTracker.toc:5`; dump `schema` = 2, matching the vendored
  `libs/LibKa0s/Perf.lua:54` (`lib.SCHEMA = 2`); dump `interface` 16001 is the Forever half of the
  TOC's `## Interface: 120105, 16001`. Both arms have frames (2202 and 2414), so the delta was
  computed rather than zeroed. Every rounded figure in [`report.md`](report.md) reconciles with the
  four-decimal figure in [`dump.json`](dump.json). Nothing failed.
- **Captured:** 2026-12-10 11:51 local (the record's `timestamp`, which is when the run finished),
  label `2026-12-10 11:49`
- **Who / where:** Traxex (realm blank in the record), level 48 Hunter · Desolace (no subzone) · solo
- **Delta:** +1.58 ms/frame — **nominally above the floor, and not attributable to the addon** (see
  The arms)
- **Previous capture:** [20260909-013016](../20260909-013016/ANALYSIS.md)

## Headline

The first capture on WoW Forever, and the first on 1.12.0. The addon's bracketed code cost
**0.0417 ms per second of combat** (0.9168 ms of Lua over a 22.007 s arm, [`dump.json`](dump.json)),
**0.0004 ms of a 9.99 ms frame**. But the run barely exercised the addon: **`absorbEvent` never
fired**, so not one absorb change reached the handler in arm A. A solo level-48 hunter has no absorb
source, and every bucket figure here is the cost of the bars' **transition** work (combat edges and
target swaps), not of tracking absorbs. The frame-time delta (+1.58 ms/frame) clears the 0.5 ms/frame
line on paper, but it is about 3,800 times what the buckets account for, the arms are a third of the
length the floor was measured on, and the previous two captures read −0.18 and +0.26. Read it as the
environment moving, not as a cost. The actionable result is the protocol: the next Forever capture
needs a character that actually gets absorbs.

## The arms

Both figures come from [`dump.json`](dump.json)'s `fps` block; the rounded forms are in
[`report.md`](report.md).

| Arm | Seconds | Frames | Avg fps | ms/frame |
|---|---|---|---|---|
| active (addon running) | 22.0070 | 2202 | 100.0591 | 9.9941 |
| suspended (addon inert) | 20.3190 | 2414 | 118.8051 | 8.4172 |
| **delta** (active − suspended) | +1.688 | −212 | −18.746 | **+1.5769** |

The magnitude is above the ~0.5 ms/frame line at which `performance-§8` says a delta starts to carry
information, so "unresolved" is not quite the right word. "Not attributable" is. Three reasons:

1. **The buckets account for almost none of it.** The addon's Lua cost 0.0004 ms/frame in arm A
   (0.9168 ms over 2202 frames). The delta is about 3,800 times that. Lua the addon runs is what the
   buckets measure, so whatever the 1.58 ms is, it is not the addon's Lua.
2. **The arms are short.** The ±0.3 ms/frame run-to-run spread in this store's README was measured on
   60–80 s arms. These are 22.0 s and 20.3 s, about a third as long, so the spread here is wider by an
   amount no capture has measured. The 0.5 ms line is not calibrated for arms this short.
3. **The direction is not repeatable across captures.** 20260807 read −0.18 ms/frame and 20260909 read
   +0.26, both with the bars shown, as they were here. An addon cost that only appears on one client
   and one run is more likely the fight than the addon.

The one thing suspend removes that the buckets do not count is the engine's cost of drawing the two
visible bars (player and target), because suspend hides the frames. Two 200×20 status bars with one
line of text each are not a credible 1.58 ms/frame, and they were visible in the two earlier captures
too, without a delta like this. So that is a possibility, not an explanation. The arms differ by 7.7%
in length (B shorter) and ran 16 s apart.

## The buckets — what the addon actually cost

Every figure from [`dump.json`](dump.json)'s `buckets`; `ms/s` is `totalMs` over the **active** arm's
22.0070 s, as [`report.md`](report.md) computes it. Buckets nest — **do not sum the column**.

| Bucket | Calls | Total ms | ms/s | Max ms | Parent |
|---|---|---|---|---|---|
| `repaintPass` | 7 | 0.6378 | 0.0290 | 0.1117 | none declared — a root (`core/PerfSetup.lua:63`) |
| `paintBar` | 12 | 0.2497 | 0.0113 | 0.0345 | declares `within: repaintPass`, and `observedWithin: repaintPass` — **observed** |
| `appearance` | 0 | 0 | 0 | 0 | none declared — a root (`core/PerfSetup.lua:68`); **0 calls: it never ran** |
| `visibility` | 21 | 0.2790 | 0.0127 | 0.0376 | declares `within: appearance` — **not observed**, and `appearance` never ran |
| `absorbEvent` | — | — | — | — | declared at `core/PerfSetup.lua:62`, **absent: never fired** |

**Total accounted cost: 0.0417 ms per second of combat**: 0.9168 ms of Lua across the roots
(`repaintPass` + `visibility`; `appearance` is 0) over 22.0070 s. That is 0.0004 ms per frame against
a 9.9941 ms frame, or 0.004%. `paintBar` is not added, because it was observed inside `repaintPass`.

`appearance` appears in the table this time with zero calls, where the earlier captures omitted it.
Zero calls and absence say the same thing: `NS.UpdateBarAppearance` never ran in the arm.

The ratios that survive a change of combat duration:

- **1 repaint pass per `VISIBILITY` publish.** `visibility` ran 21 times, which is 3 units × 7
  publishes, and `repaintPass` ran 7 times. `OnUnitSwap` and `OnEnterWorld` publish `VISIBILITY` and
  `REPAINT` together (`core/AbsorbTracker.lua:299-316`), and so do the combat-edge handlers below them, so every pass in
  this run is consistent with a transition rather than an absorb change. `OnMaxHealthChanged`
  (`core/AbsorbTracker.lua:293-294`) can also publish `REPAINT`; if it fired, the throttle merged it.
- **1.71 bar paints per pass** (12 / 7). Focus did not exist, and the target was not always there.
- **0.32 passes per second.** The default 0.1 s throttle allows up to 10, so the throttle never bound.
- **0.0911 ms per repaint pass**, of which 0.0554 ms is the fan-out outside `paintBar`;
  **0.0208 ms per bar paint**; **0.0133 ms per visibility apply**.
- **Worst single call anywhere: 0.1117 ms** (`repaintPass`), 1.1% of one 9.99 ms frame.

### Why `absorbEvent` never fired

`UNIT_ABSORB_AMOUNT_CHANGED` was registered on all three unit frames: the diagnostics run just after
the report says `player frame: UNIT_ABSORB_AMOUNT_CHANGED=yes`, and the same for target and focus
([`report.md`](report.md), Diagnostics). The diagnostics counter reads `absorb events=0`, but it counts
only while debug logging is on, and debug was switched on after the run, so it is not evidence for the
arm. The likelier cause is the character: a solo hunter on Forever has no shield of its own, and
nothing in the run gave it one. The capture cannot tell apart "no absorb happened" and "the event does
not fire on Forever". `docs/forever-quirks.md` records no AbsorbTracker quirk either way, and this
capture is not evidence for one.

## What the capture did not hold constant

From the context block and run log in [`report.md`](report.md):

- **Arm length.** A ran 22.007 s, B ran 20.319 s, 7.7% shorter. Both are about a third of the 60–80 s
  the protocol's resolution figure assumes.
- **The pulls.** Nothing ties the two arms to the same mob. A 16 s gap separates them (`Experiment A
  ENDED` 11:50:31, `Experiment B RECORDING` 11:50:47), with the suspend landing at 11:50:45.
- **No `/reload` and no zone change.** One `run started` banner and no world transition in the log.
  The `where:` line is taken once, at 11:49:21, so arm B's zone is inferred from the absence of a
  transition.
- **Solo, open world, both arms.** Desolace is a quiet zone, which is what `performance-§7` asks for.
- **The suspend is clean in the log.** `addon SUSPENDED — inert` before arm B armed and `addon
  RESUMED — events and frames restored` before the save, as `performance-§6` requires. As in every
  earlier capture, `dump.json` carries one aggregate `buckets` object for the whole run, so "arm B
  contributed nothing" is the library's design (`Perf.suspended` short-circuits the paths) rather than
  something this record shows.
- **Debug logging was off during the run.** The paste's `[Debug] logging enabled` line is at 11:51:16,
  after the report. The run's lines are all `[Perf]`.

## What moved

Compared against [20260909-013016](../20260909-013016/dump.json) on `ms/s` and per-call ratios. This
comparison is weak, and the table should be read with that in mind: different client (Forever 16001
against Retail 120100), different addon version (1.12.0 against 1.9.0), different class (hunter
against Protection paladin), and this run had no absorbs at all.

| Figure | 20260909 | 20261210 | Movement |
|---|---|---|---|
| Accounted cost | 0.1421 ms/s | 0.0417 ms/s | −71% |
| absorb events per second | 2.018 | 0 | the path did not run |
| ms per repaint pass | 0.0705 | 0.0911 | +29% |
| ms per bar paint | 0.0216 | 0.0208 | −4% |
| ms per visibility apply | 0.0059 | 0.0133 | +125% |
| paints per pass | 1.985 | 1.714 | −14% |
| worst single call | 0.1862 ms | 0.1117 ms | −40% |

- **The −71% is not an improvement.** It is the absorb path not running: the previous capture's
  `absorbEvent` and its 183 calls are simply gone, and so are the absorb-driven passes.
- **`ms per bar paint` held** (0.0216 against 0.0208) across two clients and four minor versions. That
  is the one like-for-like figure here, and it did not move.
- **`ms per visibility apply` doubled, and `ms per pass` rose 29%**, on 21 and 7 calls. Sub-0.1 ms
  figures on a different client, with seven samples, are worth watching, not acting on.
- **`paints per pass` fell** because focus did not exist and the target was not always present, not
  because the fan-out changed.
- **`appearance` did not move: it has not run in any of the three captures.**
- **20260909's Action 4 is closed.** That capture recorded `interface` 120100 against a TOC reading
  120007. The TOC now carries `120105, 16001`, and this record's 16001 matches its Forever half.

## Actions

1. **Retake the Forever capture on a character that gets absorbs.** A priest with Power Word: Shield,
   a mage with Ice Barrier or Mana Shield, or a group with a priest shielding the player. Until
   `absorbEvent` fires on Forever, the store has no in-game evidence for the addon's core path on that
   client. **New here.**
2. **Use 60–80 s arms on the same mob type.** Both arms here ran about 20 s, which leaves the
   frame-time delta without a calibrated floor. A longer pair would show whether +1.58 ms/frame
   repeats, which is the only thing that would make it a finding. **New here.**
3. **`appearance` has gone three captures without running: make a run exercise it.** Touch a settings
   row during arm A so `NS.UpdateBarAppearance` runs and settles whether `visibility` is really nested
   inside it (`core/PerfSetup.lua:69-73`). Carried forward from 20260909's Action 1, still open.
4. **If a long-arm retake still shows a delta above 1 ms/frame with the buckets this small, look at the
   bars' draw cost.** The only thing suspend removes that the buckets cannot see is the two visible
   frames. Not recommended on this evidence, because the earlier captures showed no such delta with the
   same bars. **New here.**

**Baseline for Forever (transition work only, no absorbs):** 0.0417 ms/s accounted cost, 0.0911 ms
per pass, 0.0208 ms per paint, 0.0133 ms per visibility apply, 1.71 paints per pass, 0.1117 ms worst
call.
