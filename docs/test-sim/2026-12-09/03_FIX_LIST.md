# Test and sim mode re-look 2026-12-09: fix list

Phase 2a (propose). Ranked P1, then P2, then P3. Each row closes the cells of `02_COVERAGE.md` that
it names. Nothing here has been executed: Phase 2b waits on approval of these rows.

## Coverage now

The addon draws three HUD bars, and its preview is the unlocked view (preview-mode, the Exception). The
unlocked placeholder, `/at debug hold` and the three-scenario `/at sim` together reach most of what a
player sees. Every appearance option and skin draws, all three bars draw at once, and the sim's strip
and step panel are complete and compliant. There are four gaps:

- The sim does not stop when combat starts while the bars are locked.
- A locked sim paints bars that the visibility mode or a missing unit hides.
- The sim's fill is scaled against a 100K floor rather than the unit's health, and its numbers are
  Retail-sized on Forever.
- The secret-value case uses plain numbers for max health.

Totals: **37 rows**.

| | Retail | Forever |
|---|---|---|
| Covered by `U`/`P`/`S` | 23 | 22 |
| `K` only | 7 (6 accepted) | 7 (6 accepted) |
| `—` | 5 | 6 |
| `n/a` | 2 | 2 |

## The fix list

| ID | Priority | Gap | Cells | Fix kind | Files | Characterization test (red without the fix) | Smoke row owed | Clients |
|---|---|---|---|---|---|---|---|---|
| TS-1 | **P1, unsafe** | A sim running when combat starts is not stopped while the bars are locked: `addon:OnEnterCombat` only re-locks (`core/AbsorbTracker.lua:349-359`, `:341-342` returns early on locked bars), so the session goes on and its 6 h hold (`modules/Sim.lua:23`, `:112`) keeps live repaints off the bars through a real fight. The bars draw a made-up shield in combat. The Sim document's H6 names combat as a host reason to `Stop`, and preview-mode's *leave the addon exactly as it was* and its combat refusal show the intent. Probed headless (`01_INVENTORY.md` §1.7). | row 33 | **scenario** (host stop) | `core/AbsorbTracker.lua` (`OnEnterCombat`: stop an active session first, `NS.Sim:Stop("combat")`), `modules/Sim.lua` (`stopText.combat`) | `tests/test_sim.lua`: *sim: combat starting mid-sim stops the session and releases the hold, locked or unlocked*. `-- red under: OnEnterCombat only re-locks, so a locked sim survives the pull`. Asserts `NS.Sim:IsActive() == false`, `NS.testHoldUntil == nil`, every strip hidden, and the stop line printed | **SIM-9**: bars locked, `/at sim start fight`, pull a dummy → the sim stops with its line, every cyan strip and the step panel's run end, and the bar follows the live shield in combat | both |
| TS-2 | **P1, fidelity** | A locked sim paints bars the show ladder hides. `NS.PaintHold` paints only bars `NS.ShouldShowBar` answers true for (`settings/Slash.lua:315-324`), and `Host.Prepare` shows nothing. So with *General visibility* at *Only in combat* or *Never*, the steps play to an empty screen and the step panel floats, and with no target or focus only the Player bar moves. Meanwhile `core/Data.lua:325` already gives an absent unit's class to the sim as if its bar showed. Probed headless. | row 20 | **scenario** (the sim's world shows its bars) | `modules/Display.lua` (`NS.ShouldShowBar` and `visibilityReason`: a running session passes the visibility and unit-exists rungs as unlocking does, below the stand-down and per-unit rungs), `modules/Sim.lua` (prepare and stop publish VISIBILITY) | `tests/test_sim.lua`: *sim: a locked sim shows every enabled bar, whatever the visibility mode or the unit*. `-- red under: the ladder ignores the session, so visibility "inCombat" hides every bar the sim paints`. Asserts each enabled bar `IsShown()` and carries the step's text under `inCombat`, `never` and no target. A second assertion checks that the stop hides them again | **SIM-10**: bars locked, *General visibility* *Only in combat*, no target, out of combat, `/at sim start fight` → Player, Target and Focus show and play with their strips; stop → they hide | both |
| TS-3 | **P2** | The sim's fill is not the live fill. Live, the fill is the absorb over the unit's max health (`modules/Display.lua:480-487`). The sim scales each value against `math.max(n, 100000)` (`settings/Slash.lua:321`), so 120K, 158K and 200K all draw a full bar and no step means "a shield as big as your health". Its values (20K to 200K, `modules/Sim.lua:28-31`) are Retail-sized and implausible on Forever's vanilla-era data. Proposed: steps become fractions of the player's max health, read once at `prepare` (out of combat by the refusal; a secret read falls back to a constant), and painted with that health as the scale through `NS.PaintHold(value, scale)`. Labels are by fraction, so the idle panel preview reads no client value. One `fight` step goes past max health to show the capped full bar. `/at debug hold` keeps its 100K floor. | rows 4, 5, 35 (Forever) | **scenario** (step data) and **data** | `modules/Sim.lua` (`FIGHT` as fractions, `Host.Prepare` reads and holds the scale, `Host.Play`), `settings/Slash.lua` (`paintHold` takes an optional scale) | `tests/test_sim.lua`: *sim: each step fills the bar as live would: value over the player's max health, full past it*. `-- red under: paintHold's 100K floor scale`. Asserts `statusBar` min/max equal the mocked `UnitHealthMax("player")` and the value the step's fraction times it, under both kit profiles | **SIM-11**: the fight's fill against your own health: at 60% of max health the bar is three-fifths full; the over-max step reads full; on Forever the numbers are your own scale. SIM-1's expected values change, so its Result is cleared and it owes a new sign-off; FOREVER-11 keeps its steps and its sign-off | both |
| TS-4 | P3, depth | `tests/test_sim.lua:116` (*the held shield is what the last step painted*) records `NS.PaintHold`'s argument, so a paint that reached no bar still passes (testing-§12) | supports row 2 | **suite-only** | `tests/test_sim.lua` | Rewrite the case to read the Player bar's `valueText` and `statusBar` after the first and last steps. `-- red under: paintHold returning without painting` | none | both |
| TS-5 | P3, depth | The secret-value case uses a hand-rolled stand-in for the absorb and a **plain** max health (`tests/test_display.lua:1026-1059`). It never hands a secret to `SetMinMaxValues` or `AbbreviateNumbers`. The kit's simulator (`tests/_kit/secrets.lua`, `Kit.secret`, `Kit.installSecretValue`) is unused across `tests/` | row 8; strengthens row 7 | **suite-only** | `tests/test_display.lua` (1060 lines, stays under the 1500 cap) | *a secret absorb and a secret max health both reach the widgets untouched*, on `Kit.secret`. `-- red under: any arithmetic or comparison on either read`. Asserts `rawequal` on what `SetMinMaxValues`, `SetValue` and `AbbreviateNumbers` were handed | none (BAR-29 checks it live) | both |
| TS-6 | P3, depth | The diagnostics report has no `sim` section (`modules/Diagnostics.lua`), which the Sim document's H8 asks of every host. The library contract asks it; the standard does not | row 36 | **doc** (diagnostics section) | `modules/Diagnostics.lua` | `tests/test_diagnostics.lua`: *diagnostics: the sim section reports idle, and a running scenario with its step and hold*. `-- red under: no sim section` | **DIAG-57**: `/at sim start drain`, step twice, `/at diagnostics` → a `sim` section names `drain`, step 2 of 5, the panel shown and the hold armed; after stop it reads idle | both |
| TS-7 | P3, doc | Smoke drift. The Index says `BAR-1–28` and `SIM-1–7` while BAR-29 and SIM-8 exist (`docs/smoke-tests.md:15`, `:21`). SIM-1 names the panel *Absorb Tracker - Simulation*, but since LK-78 its title is *Absorb Tracker - SIM* (`modules/Sim.lua:174`), so its sign-off covered words that are no longer on screen | rows 28, 29 (doc) | **smoke** and **doc** | `docs/smoke-tests.md` | none (doc only) | The Index ranges move to the new IDs (BAR-1–29, SIM-1–11, DIAG-1–57). SIM-1 is rewritten with TS-3's new values anyway, so its Result is cleared once | both |
| TS-8 | standard | preview-mode's simulator refuses "while test mode is on", and under the Exception the unlocked view *is* the test mode, yet the standard's own strip-docking bullet describes a sim strip beside a shown drag handle, which is an unlocked display. AbsorbTracker runs its sim unlocked by design (SIM-7). Whether the refusal binds a `lockIsPreview` addon is unstated. | the refusal row of the standards check | **standard** | none here | none | none | both |

Every executed row also owes the doc ripple of preview-mode and documentation:

- `docs/scope.md:14` and the README's sim paragraph (`README.md:62-70`) say that the sim stops when combat
  starts, shows every enabled bar, and plays against your own health.
- The `docs/testing.md` suite rows.
- `docs/test-cases.md` and the README badge, regenerated when the count moves.
- `docs/test-sim/` registered once in `docs/ARCHITECTURE.md` → `## Documentation map` as a repo-own
  frozen store.
- Each touched file's header comment.

## Trade-offs

- **One data set against many states.** The addon has no held state words and needs none: unlocking
  already shows every bar, and `/at debug hold <value>` is the on-demand state for a number. No new
  state word is proposed.
- **Overflow without noise.** TS-3 puts exactly one over-max step in `fight` (a shield larger than your
  health) rather than making the default `drain` start full, so the drain still reads as a drain. The
  text overflow (row 9) is already covered by the placeholder and the hold at the minimum bar height.
- **Determinism.** Every builder is a constant table. TS-3 keeps that: the fractions are fixed, and the
  only input is the player's own max health, read once per session. Two runs on one character are
  identical, and the smoke rows state the fill in fractions, not numbers.
- **A scenario against a suite case.** No new scenario is proposed. The three that exist cover the only
  event-driven features a player watches (E1–E3). Target swaps and the combat edge cannot be simulated
  without a Compat seam (see the next bullet), and they are covered live by LOOK-12 and COMBAT-5. TS-4 and
  TS-5 are suite cases because they are edge paths.
- **A Compat seam against painting.** The fully faithful sim would answer `UnitGetTotalAbsorbs` and
  `UnitHealthMax` through a seam, so that `NS.UpdateAbsorbBar` paints the steps itself. The addon has no
  compat family, and compat's applicability condition says one is "not required and not wanted" when no
  version-variant call exists. A family holding plain pass-through reads only for the sim would be that
  unwanted file. TS-3 takes the cheap faithful route instead: the live arithmetic (value over max health)
  with the player's real health as the scale.
- **Per-client scenarios.** Not needed: no scenario is client-specific, and TS-3's fractions are
  plausible on both clients without a client check (the addon has none, and a new one would have to come
  through `NS.Compat`, clients-§3).
- **Test churn.** TS-3 changes:
  - `tests/test_sim.lua:58`, which reads `value` as a number per step, so it moves to the fraction field;
  - `tests/test_sim.lua:116`, whose 120000 and 20000 become fractions, and which TS-4 rewrites anyway;
  - SIM-1's expected values.

  TS-2 changes no existing case: the ladder cases in `tests/test_visibility.lua` and
  `tests/test_display.lua` run with no session. TS-1 adds a case and changes none.

## Side findings (reported, left alone)

- **SF-1 (doc, low).** The `localization-§1` English-only row in `docs/ARCHITECTURE.md` →
  `## Documented deviations` lists "the only" keys `enUS.lua` carries. It omits three routed keys:
  - the sim strip's `L["SIM: a simulated shield, not live data."]` (`locales/enUS.lua:70`,
    `modules/Bar.lua:216`);
  - the `sim` row's help text (`settings/Slash.lua:126`);
  - the perf refusal line (`locales/enUS.lua:103`, `core/Lifecycle.lua:235`).

  The row's claim is stale. Compliance is not affected.
- **SF-2 (code, low).** The sim's stop reason for a lock toggle, a stand-down and a second hold is
  always `"preview"` (`modules/Sim.lua:129`), so a stand-down stops with *Simulation stopped: the bars
  were released.* rather than a stand-down reason. The Sim document's H6 asks for `Stop("standDown")`
  first in the stand-down steps (`core/Lifecycle.lua:92` reaches it through `NS.ClearPreview`). The
  behavior is right and only the reason word is off.

## Upstream items

- **U-1 (LibKa0s, documentation).** The Sim document at v1.129.0 (`docs/api/Sim/version-7.3.12.5-docs.md`)
  still says two things the standard has since overruled:
  - H7 and C.11 call the simulator "Slash-only: no launcher entry" and the step delay "never a schema
    row". The standard has had a launcher *Sim mode* entry and a Master-controls *Sim mode* box since
    v2.99.0 (preview-mode; launcher-§2; options-ui-§15), and options-ui-§21 names the pacing row
    *Simulation step delay (seconds)*.
  - H8's marker cell cites "standard v2.86.0" and a title marker, where v2.110.0 made the docked strip
    the marker.

  This is recorded in `Ka0sAddonsCommonTasks/docs/2026-12-09-ADDON_POLISH/plan-data/gaps/AbsorbTracker.md`
  per the run's ruling (c). No local patch.
- **TS-8** is recorded there too, as a standard gap.

## Deferred carry-overs

None. This is the first `docs/test-sim/` bundle, and no release `ANALYSIS.md` has recorded a
*Deferred* answer.

## Open decisions (recommendations)

1. **TS-2, how a locked sim shows its bars.**
   - (a) A running session passes the visibility and unit-exists rungs, as unlocking does.
   - (b) The sim refuses to start when no bar would show.

   **Recommend (a):** it matches the unlock preview and the class stand-in already in `core/Data.lua:325`,
   and the player sees what the sim is for.
2. **TS-3, the scale.**
   - (a) Fractions of the player's max health.
   - (b) Fixed per-client tables.

   **Recommend (a):** (b) needs a client check that the addon would have to build through `NS.Compat`.
3. **Which P3 rows now.** **Recommend all four** (TS-4 to TS-7): each is small, and TS-4 and TS-7 ride
   on TS-3's changes anyway.
4. **TS-1's stop line.** **Recommend** `Simulation stopped: combat started.` as `stopText.combat`.
5. **TS-8.** Left to P4 as a standard gap. Nothing in Phase 2b depends on it, because the addon's
   behavior (a sim allowed while unlocked) stays as it is until the standard rules.
