# Test and sim mode re-look 2026-12-16: fix list

This is Phase 2a (propose). The rows are ranked P1, then P2, then P3, and each one closes the
`02_COVERAGE.md` cells it names. Nothing here has been executed. Phase 2b runs from the approved rows
below.

## Owner approval

The owner gave this instruction in the conversation that launched this run (2026-12-16):

> "update test/sim mode data (we'll be releasing changes soon) for all addons that support it"

Under that instruction, the run lead's computed task marks these rows **APPROVED**:

- every P1 row;
- every P2 and P3 row that closes a gap on a feature changed since `2.0.0-release`: test-mode data, a
  held state word, a scenario or step, a characterization case, a smoke row or a doc line.

Rows only about older, unchanged features are **DEFERRED** for the owner.

**Approved: TS-1 to TS-6.** TS-1 and TS-2 are P1. TS-3 to TS-6 close gaps on the fade (FF-2), which
the release adds. **Deferred: none.** No row here is about an older feature alone. TS-2's subject, a
lock toggle during a session, predates the release, but it is P1 and so approved; the new rows the
release adds (SIM-15's unlock clause) depend on it.

## Coverage now

The release's batch features are covered: the 2026-12-14 re-look closed every gap on the heal-absorb
bars, attach, the layout options and the Bar maximum, and its rows hold against today's code. The one
feature since then is **the fade**, and it reaches both modes through the one show route
(`modules/Display.lua:500`): unlocking and a sim's start fade the bars in, re-locking and a sim's stop
fade them out. Two things are wrong around it, and the routes are not pinned:

- **The stop unmarks a bar that still draws sim data.** The strips hide at once, then the bars the
  sim alone showed fade out still holding the last step's value (TS-1).
- **A lock toggle stops a running session**, which preview-mode rules out for a host that lets a
  session start unlocked, as this one does (TS-2). The 2026-12-09 and 2026-12-14 re-looks missed it,
  and SIM-15's step "Then `/at unlock` (the sim keeps running)" cannot hold today (SF-C).
- No case or smoke row reads a fade on the unlock or sim routes (TS-3, TS-4), and the step panel
  docks by the raw shown flag (TS-6).

Totals: **44 rows** (14 fade rows, 30 rows of 2026-12-14), the same on both clients.

| | Retail | Forever |
|---|---|---|
| Covered by `U`, `P` or `S`, and correct | 31 | 31 |
| Drawn by `U` or `S`, but wrong | 3 (F4, F5, F8) | 3 |
| `K` only (with or without `M`) | 4 (accepted in 2026-12-14) | 4 |
| `—` | 1 (F10) | 1 |
| `n/a` | 5 | 5 |

## The fix list

| ID | Priority | Gap | Cells | Fix kind | Files | Characterization test (red without the fix) | Smoke row owed | Clients | Decision |
|---|---|---|---|---|---|---|---|---|---|
| TS-1 | **P1, marker** | At a sim's stop, `NS.Sim:OnStop` (`modules/Sim.lua:308-316`) calls `NS.ShowSimStrips(false)` first, so every cyan strip hides at once. The VISIBILITY pass that follows starts the fade-out of each bar the sim alone showed (a Target bar with no target, every bar under *Only in combat*), and `NS.UpdateAbsorbBar` skips a bar the ladder now hides (`modules/Display.lua:528-530`). So for the fade-out (0.2 s by default, up to 1 s) that bar draws the sim's last value with no marker. Probed headless (scratchpad, fader `live`): after `/at sim stop` the Target bar is `FadeShown == false`, raw `IsShown == true`, `IsFading == "out"`, strip `IsShown == false`. preview-mode's simulator bullet requires every HUD display drawing simulated data to carry the strip (anti-pattern #97). The same holds for the combat stop (SIM-9). Fix: the stop hides the strip only on a bar that stays logically shown (`W.FadeShown`); a bar fading out keeps its strip, which, as its child, goes with the bar at the fade's real hide. `NS.ApplyVisibility`'s show path sets the strip to the session's state (`NS.SimShowsBars()`), so a strip left on a faded-out bar never comes back over live data. | F4, F5 | **data** (marker lifetime) | `modules/Sim.lua` (`OnStop`), `modules/Bar.lua` (`NS.ShowSimStrips` takes the logical state), `modules/Display.lua` (`NS.ApplyVisibility`'s show branch syncs the strip) | `tests/test_sim_strip.lua`: *a bar the sim alone showed keeps its strip until its fade-out ends, and shows none when it comes back live*. Fader `live` (`W.FadeMode("live")`, restored after), Target bar on with no target, bars locked, `fight`, then `/at sim stop`: the Target bar `FadeIsFading == "out"` and its strip shown; `W.FadeFinish()` → bar hidden; a target appears (`UnitExists` true) and the bar fades in → its strip hidden; the Player bar (stays shown) lost its strip at the stop. `-- red under: ShowSimStrips(false) on every bar before the VISIBILITY pass`. Churn: `tests/test_sim_strip.lua:197-205` (strips hidden by the stop) holds, since kit revision 76 finishes fades instantly | **SIM-16**: Fade-out duration 1.00, bars locked, Player and Target bars on, nothing targeted. `/at sim start fight` → the Target bar fades in with its cyan strip. `/at sim stop` → the Player bar's strip goes at once; the Target bar fades out **with its strip on it** until it is gone. Target something → the Target bar fades in showing your live value and **no** strip. Repeat with a training dummy: start, pull → the same on *Simulation stopped: combat started.* Put the duration back to 0.20 | both | **APPROVED** |
| TS-2 | **P1, standard** | A lock toggle stops a running session. The `locked` row's `onChange` calls `NS.ClearPreview()` (`settings/General.lua:263`), which calls `NS.SimStop()` (`modules/Display.lua:152`), which stops the session with `"preview"` (`modules/Sim.lua:244-249`). Probed headless: `IsActive()` goes false after `NS.SetByPath("locked", false)` on a locked session, and after `NS.SetByPath("locked", true)` on an unlocked one. `Host.Refusal` deliberately lets a session start unlocked (`modules/Sim.lua:153-173`, citing v2.129.0). preview-mode, *The in-game simulator*, the refusal bullet: in a host that lets a session run while unlocked, unlocking or re-locking during a session neither stops it nor restarts it; a host that cannot give way refuses while unlocked and its spec says which. This host does neither. Fix: the lock row ends a `/at debug hold` only when no session is running, so the session and its hold survive both directions; while a session paints, the appearance pass does not repaint the placeholder over its step (the step stays until the next one, or the current step is re-played); re-locking keeps every bar the session shows (`NS.SimShowsBars`). The debug hold, a stand-down, combat and the session's own stop still end it. `NS.SimStop`'s comment and the stop text keep their other callers. | F8 | **scenario** (the session's lifetime) | `settings/General.lua` (the `locked` `onChange`), `modules/Display.lua` (`NS.ClearPreview` gains a way to leave a session alone, or the lock path clears the debug hold only; the appearance pass's placeholder paint yields to a running session), `modules/Sim.lua` (`NS.SimStop`'s comment) | `tests/test_sim.lua`: *sim: unlocking and re-locking during a session neither stops it nor restarts it*. Bars locked, `fight`, step to 2: `NS.SetByPath("locked", false)` → `IsActive()` true, the same step current, the Player bar's `SetValue` the step's value (not the 0.6 placeholder), its strip shown; `NS.SetByPath("locked", true)` → still active, same step, the Target bar (no target) still shown. Then `/at debug hold 5000 3` still ends it. `-- red under: the lock onChange's ClearPreview stopping the session`. Churn: `tests/test_sim.lua:175` (*clearing the preview mid-sim (a lock toggle, a stand-down) ends the session*) keeps its assertion, since `NS.ClearPreview` itself still ends a session, but its title drops *a lock toggle*; `tests/test_sim_strip.lua:201`'s comment likewise | **SIM-17**: bars locked, Player and Target bars on, nothing targeted. `/at sim start fight`, step to the second step. `/at unlock` → no chat line, the step window stays on its step, the bars keep the step's value (not *Absorb*) and their cyan strips, now beyond the drag handles. `/at lock` → the same, and the Target bar stays shown. Play on to the end → *Shield breaks*. Tick and untick **Lock frame** in Master controls mid-session → the same. Then `/at debug hold 5000` mid-session → the session ends as before | both | **APPROVED** |
| TS-3 | P3, depth | No case reads a fade on the unlock or sim routes. `tests/test_fade.lua`'s `withBar` holds the bars locked (`:28-40`), and every sim case reads end states under the kit's instant fades. A bare `Show` or `Hide` added to either mode's path (anti-pattern #134), or a placeholder paint that jumped the ramp, would pass. | F1, F2, F3, F7, F11 | **suite-only** | `tests/test_fade.lua` (238 lines) | *fade: unlocking fades in a bar the ladder hid, with its placeholder, and re-locking fades it out*; *fade: a sim's start fades in the bars it alone shows, and its stop fades them out*; *fade: the fade off shows and hides them at once on both routes*. Fader `live`, `W.FadeStep`: after `NS.SetByPath("locked", false)` the Target bar (no target) is `FadeIsFading == "in"` and its alpha below its resting alpha through a `NS.PaintPlaceholder`, then at rest; re-lock → `"out"`, raw shown until `W.FadeFinish()`. The same for `sim start`/`sim stop`. `-- red under: a bare Show or Hide on the unlock or sim path, or a SetAlpha in PaintPlaceholder` (seen red by planting a bare `bar:Show()` in `NS.ApplyVisibility`'s unlock branch, then reverted) | none (TS-4 and SIM-16 are the in-game side) | both | **APPROVED** |
| TS-4 | P3, smoke | No smoke row watches the unlock preview fade. FADE-2 to FADE-7 use live shows (a target, an enable); none unlocks. | F1, F2, F11 | **smoke** | `docs/smoke-tests.md` (FADE theme) | none beyond TS-3 | **FADE-11**: fades at 1.00, bars locked, Target and Focus bars on, nothing targeted or focused. `/at unlock` → the Target and Focus bars fade in, three-fifths full and reading *Absorb*, at their own opacity; their drag handles appear at once. `/at lock` → they fade out and are gone; the Player bar stays. Untick **Fade windows and displays** → unlock and lock show and hide them at once. Put the settings back. Run on Retail and on WoW Forever | both | **APPROVED** |
| TS-5 | P3, doc | The doc ripple for TS-1 to TS-4 and TS-6. preview-mode asks a host's simulator spec to name how a lock toggle treats a session; `docs/scope.md:15` names nothing. | F4, F8 (doc) | **doc** | `docs/scope.md:15` (lock toggles leave a session running; a bar fading out at the stop keeps its strip); `README.md:104-115` (one clause: unlocking or locking mid-sim keeps it playing); `modules/Sim.lua`'s header and `NS.SimStop` comment; `docs/smoke-tests.md` Index (FADE-1–11, SIM-1–17) and its change-log paragraph; `docs/testing.md` if it names the cases; `docs/test-cases.md` and the README badge, regenerated | `tests/test_docs.lua` and the generated-inventory check stay green | none beyond TS-1, TS-2, TS-4 | both | **APPROVED** |
| TS-6 | P3, fidelity | `Host.PanelAnchor` (`modules/Sim.lua:188-194`) docks the step panel beside the first bar whose raw `bar:IsShown()` is true. During a fade-out that is a bar about to vanish: `/at sim` within the fade-out of `/at toggle player` docks the idle panel beside the Player bar, which then disappears. FF-2 recorded it as not done. standalone-windows, *Fading in and out*: an open-state read on a routed frame reads `W.FadeShown`. | F10 | **scenario** (panel dock) | `modules/Sim.lua` (`Host.PanelAnchor` reads `NS.Widgets.FadeShown`, with the degraded stub answering `IsShown`); `core/WidgetsSetup.lua` (the stub gains `FadeShown`); `tests/test_surface_parity.lua` (the parity set) | `tests/test_sim.lua`: *sim: the step panel docks beside a bar that is shown, not one fading out*. Fader `live`, Player and Target on with a target, `/at toggle player`, then `Host.PanelAnchor()` → the Target bar, not the Player bar. `-- red under: PanelAnchor reading raw IsShown` | none (an edge too brief to smoke by hand) | both | **APPROVED** |

Every executed row also owes the ripple that TS-5 itemizes, and the regenerated `docs/test-cases.md`
and badge once the count moves.

## Claude's calls on the open decisions

No one is available to answer the playbook's open-decision question, so these calls were made here
and are recorded for the owner.

1. **TS-2's shape: keep the session across lock toggles, not refuse while unlocked.** The host
   already starts a session unlocked (G-48 of the 2026-12-09 polish, standard v2.129.0), SIM-15 and
   SIM-9 run the sim unlocked, and the strip already docks beyond a shown handle. Refusing while
   unlocked would remove a working path the owner has signed off and change three smoke rows.
2. **TS-1's shape: the strip stays on a bar through its fade-out.** The other two ways out were
   worse. Skipping the fade-out for a bar the sim showed breaks the fade's MUST (every hide fades).
   Blanking the bar's value before it fades reads as a glitch and is a paint the ladder does not
   otherwise make. The strip is the bar's child, so it leaves with the bar and needs no timer.
3. **No new scenario and no new step.** The fade has no event a step could add: every scenario's
   prepare and stop already exercise E12, and its first step E13.
4. **No state words.** The Exception forbids a state argument on the lock verbs (anti-pattern #80).
5. **Smoke rows are tuned to 1.00 s fades.** At the 0.2 s default a missing strip or a jump is too
   brief to judge by eye. Each row puts the default back.
6. **SIM-15 is left as it is.** Its steps and expectation stay the same, and once TS-2 lands they
   hold, so its sign-off stands under the playbook's rule. SF-C records why the owner may want to
   re-run its unlock clause.

## Trade-offs

- **One data set against many states.** Nothing new is held: the unlock and the scenarios already
  draw every fade state; the gaps are a marker's lifetime and a session's, plus pins.
- **Overflow without noise.** Not touched: no data set changes.
- **Determinism.** Unchanged: every step is a constant fraction of the session's max health. The
  fade cases drive the fader by `W.FadeStep`, never by time.
- **A scenario against a suite case.** The fade gets cases (TS-3, TS-6) and smoke rows (TS-4, and
  SIM-16 and SIM-17 under TS-1 and TS-2), no scenario.
- **Per-client scenarios.** Nothing per client: the fader and every route are the same on both, and
  each smoke row runs on both.
- **Test churn.** `tests/test_sim.lua:175`'s title (TS-2); the Widgets surface-parity set gains
  `FadeShown` (TS-6); the case count, `docs/test-cases.md` and the README badge move with TS-1, TS-2,
  TS-3 and TS-6.

## Side findings (reported, left alone)

- **SF-B (code, low; carried from 2026-12-09's SF-2 and 2026-12-14's SF-B).** `NS.SimStop` stops with
  the reason `"preview"` for a stand-down as well as a hold (`modules/Sim.lua:247`); the Sim
  document's H6 asks for `Stop("standDown")` first in the stand-down steps. Behavior is right; only
  the reason word and its stop line are off. An older feature, so it stays a side finding. TS-2
  narrows `NS.SimStop`'s callers but does not change this.
- **SF-C (record, medium).** SIM-15 (`docs/smoke-tests.md:350`) reads "Then `/at unlock` (the sim
  keeps running)" and is marked `pass (owner-marked 2026-12-16)` by the R9-SMOKE bulk mark ("on the
  owner's word"). Under today's code the unlock ends the session (TS-2's probe), so that clause cannot
  have been seen to pass. Its other clauses (attach, border offset, text position, fill direction,
  strata under the sim) are unaffected. Once TS-2 lands, the owner may want to re-run the unlock
  clause; SIM-17 covers it directly.
- **SF-D (code, low; recorded by FF-2 as not done).** The diagnostics report prints a bar's raw
  `IsShown` (`modules/Diagnostics.lua:149`), so a bar mid fade-out reads `shown=true`. It also prints
  `IsVisible` and the alpha, and it is a read-only report, not a toggle. Left alone; a
  `/dev-copilot:review` matter if it ever misleads.

## Upstream items

None. The fader's `FadeShown`, `FadeIsFading` and `FadeMode`/`FadeStep` already give every row here
what it needs, and the strip is the host's to show and hide (Widgets' TestStrip). A fader hook for
"the fade-out's real hide" would let TS-1 avoid the show-path sync, but the child-of-the-bar shape
makes it unnecessary, so nothing is filed.

## Deferred carry-overs

- **From `docs/test-sim/2026-12-09/` and `docs/test-sim/2026-12-14/`:** none was deferred; all sixteen
  rows landed.
- **From the 2.0.0 release answer** (`docs/automated-tests/20261210-233328/ANALYSIS.md`): *Refreshed*,
  nothing deferred.
- **Older-feature rows this re-look deferred:** none. The 2026-12-14 matrix's accepted `K`-only rows
  and the 2026-12-09 matrix's (another class's color, a `nil` read, combat re-lock, the refusals)
  stand with their reasons. TS-2 touches an older behavior but is P1, so it is approved, not deferred.
