# Test and sim mode re-look 2026-12-14: fix list

This is Phase 2a (propose). The rows are ranked P1, then P2, then P3, and each one closes the
`02_COVERAGE.md` cells it names. Nothing here has been executed. Phase 2b runs from the approved rows
below.

## Owner approval

The owner gave this instruction in the conversation that launched this run (2026-12-14):

> "add test mode/sim mode data for all the new features you added - e.g. in Abosbrtracker, should add
> sim mode data for the new heal absorbs"

Under that instruction, the run lead's computed task marks these rows **APPROVED**:

- every P1 row;
- every P2 and P3 row that closes a gap on one of the 2026-12-13 batch's features: test-mode data, a
  held state word, a scenario or step, a characterization case, a smoke row or a doc line.

Rows about older features are **DEFERRED**, for the owner to choose later. Nothing in this re-look
raised a gap on an older feature, so none is deferred (see *Deferred carry-overs*).

**Approved: TS-1 to TS-9.** All nine close gaps on the batch's heal-absorb bars, attach, text
position, border offset or Bar maximum.

## Coverage now

The batch's layout options are already well served:

- The unlocked placeholder runs through the same appearance pass as live data, so strata, border
  offset, fill direction, text position and an attached position all draw in the preview.
- The sim and `/at debug hold` paint against each bar's own Bar maximum (AT-15).

**The heal-absorb bars are the hole.** The sim paints them the shield's own fraction, so a heal-absorb
bar plays a shield's story under a shield's strip (TS-1, TS-4). No scenario plays a heal absorb (TS-2).
The bars ship off, so a heal-absorb scenario has nothing to show on a default profile (TS-3). An
unlocked heal-absorb bar reads *Absorb* (TS-5), and the secret heal-absorb read has only plain-number
cases (TS-6).

Totals: **30 focus rows**, the same on both clients.

| | Retail | Forever |
|---|---|---|
| Covered by `U`, `P` or `S` | 13 | 13 |
| `K` only (with or without `M`) | 4 (all combat-only or seam-bound, accepted) | 4 |
| `—` | 10 | 10 |
| `n/a` | 3 | 3 |

## The fix list

| ID | Priority | Gap | Cells | Fix kind | Files | Characterization test (red without the fix) | Smoke row owed | Clients | Decision |
|---|---|---|---|---|---|---|---|---|---|
| TS-1 | **P1, fidelity** | A heal-absorb bar under the sim paints the **shield** fraction of each step. `Host.Play` (`modules/Sim.lua:163-170`) answers `step.fraction × NS.ResolveBarMax(unit, health)` for every bar `NS.PaintHold` walks (`settings/Slash.lua:329-341`, all six of `NS.Units.LIST`), ignoring `NS.Units.Kind(unit)`. Live, a heal-absorb bar reads `UnitGetTotalHealAbsorbs`, a quantity independent of the shield (`core/Units.lua:143-150`). The sim therefore feeds a field no renderer would show for that bar. BAR-32 (`docs/smoke-tests.md:162`) currently expects "heal-absorb ones included, plays the shield steps". Fix: each step carries one fraction per kind, `shield` and `heal`; `Host.Play` paints each bar its own kind's fraction. In `fight`, `drain` and `refresh` the heal track is 0 throughout, so a heal-absorb bar reads `0` while the shield plays, as live does with no heal absorb up. | H2, H5, H11 | **scenario** (step data) | `modules/Sim.lua` (`FIGHT` rows gain a heal column; `timeline` copies both fractions onto the step; `Host.Play` picks by kind; `Host.SCENARIO_FRACTIONS` keeps the shield track for its readers) | `tests/test_sim.lua`: *sim: a heal-absorb bar paints its own kind's track, never the shield*. Six bars enabled, `fight`, each step: every absorb bar's `SetValue` is the shield fraction times its maximum, and every heal-absorb bar's is `0`. `-- red under: Host.Play painting step.fraction on every bar`. The `:569` clause (text not `"Absorb"`) narrows to the absorb bars | **BAR-32** rewritten: with all six bars on, `/at sim start fight` → the three absorb bars play the shield, and the three heal-absorb bars read `0` with their own strips. Its Result stays blank (never signed off) | both | **APPROVED** |
| TS-2 | P2 | No scenario plays a heal absorb (E8), and nothing draws a full heal-absorb bar (H4). The section's *Coverage* count asks every event-driven feature added since the last release to be in a step or have a stated why-not. Fix: a fourth scenario, **`healabsorb`**, labeled *A heal absorb landing, stacking, then healed away*. Its heal fractions are 0.25, 0.5, 0.75, **1.2** (past max health: the bar reads full and the number shows), 0.6, 0.2, 0, with the shield track at 0. The step waits follow `fight`'s 1.5 s rhythm. Step labels are *Heal absorb at N% of your health* (or *… of the bar's maximum*, TS-9), and the last is *Heal absorb cleared*. No spell id or name appears (the invented-id bullet; currency stays vacuous). | H3, H4, E8 | **scenario** | `modules/Sim.lua` (a `HEAL` step table beside `FIGHT`; `Host.SCENARIO_STEPS.healabsorb`; `Host.SCENARIOS.names` gains `healabsorb` last) | `tests/test_sim.lua`: *sim: healabsorb plays a heal absorb on the heal-absorb bars and leaves the shield bars at 0*. It walks every step: each heal-absorb bar's value is its fraction times the bar's maximum, one step exceeds it, the last is 0, and each absorb bar reads 0. `-- red under: no healabsorb scenario` (`Start` answers unknown). The existing *three scenarios* assertions move to four (`tests/test_sim.lua:77`, `#sc.names == 3`) | **SIM-13**: Player heal absorb on, `/at sim` → the picker lists `healabsorb` fourth. Start it → the Player heal absorb bar fills a quarter, then half, then three quarters, reads full at the 120% step with the number shown, drains, and reads `0` at *Heal absorb cleared*. The Player bar reads `0` throughout. Run it on Retail and on Forever | both | **APPROVED** |
| TS-3 | P2 | The heal-absorb bars ship off, and the per-unit `enabled` rung wins under the sim (preview-mode: a mode never overrides *Enable*; `modules/Display.lua:406-416`). So `/at sim start healabsorb` on a default profile plays to nothing that moves. Fix: a per-scenario prerequisite in `Host.Refusal(opts)` (the Sim document's H5 allows one): `healabsorb` with no heal-absorb bar enabled refuses with one line, *Turn on a heal-absorb bar first: /at toggle playerheal, or Appearance → Player heal absorb → Enable this unit.* The other scenarios keep the any-bar rule. | H7 | **scenario** (refusal) | `modules/Sim.lua` (`Host.Refusal` reads `opts.scenario`; a helper `Host.AnyKindEnabled(kind)`) | `tests/test_sim.lua`: *sim: healabsorb refuses while every heal-absorb bar is off, and starts once one is on*. Asserts the line, `NS.Sim:IsActive() == false`, the *Sim mode* box unticked, then a start with `playerheal` on. `-- red under: Refusal ignoring opts.scenario` | **SIM-14**: on a fresh profile (heal-absorb bars off), `/at sim start healabsorb` → that one line, no strip, *Sim mode* stays unticked; `/at sim start fight` still plays. `/at toggle playerheal`, start `healabsorb` → it plays | both | **APPROVED** |
| TS-4 | P2 | The cyan strip on a heal-absorb bar reads *SIM: a simulated shield, not live data.* (`modules/Bar.lua:228`, one string for every bar). After TS-1 and TS-2 a heal-absorb bar draws a simulated heal absorb, so its marker misnames its data. Fix: the strip's text by kind. A heal-absorb bar's reads *SIM: a simulated heal absorb, not live data.*, a new key routed through `NS.L` like the existing one. | H8 | **data** (marker text) | `modules/Bar.lua` (`buildSimStrip` picks by `NS.Units.Kind(bar.unit)`), `locales/enUS.lua` (one key, in the file's own order), `docs/ARCHITECTURE.md` (the `localization-§1` row's list of routed keys gains it) | `tests/test_sim_strip.lua`: *each heal-absorb bar's strip names a heal absorb, each absorb bar's a shield*. Records `TestStrip`'s `text` per bar. `-- red under: one strip text for every kind` | in **SIM-13**: the Player heal absorb bar's cyan strip reads *SIM: a simulated heal absorb, not live data.* and the Player bar's still reads *a simulated shield* | both | **APPROVED** |
| TS-5 | P2 | An unlocked heal-absorb bar's placeholder reads *Absorb* (`modules/Display.lua:67`, `:110`), the absorb bar's word, so beside the Player bar only its color and handle tell it apart. Preview-mode's Exception lets the placeholder give each instance its own state (v2.129.0). Fix: the placeholder text by kind, *Heal absorb* on a heal-absorb bar and *Absorb* on the others. It is hardcoded English under the ratified `localization-§1` row, as *Absorb* is. The fraction stays 0.6. | H1 | **data** (placeholder) | `modules/Display.lua` (`PLACEHOLDER_TEXT` becomes a per-kind table; `NS.PaintPlaceholder`) | `tests/test_display.lua`: *the unlocked placeholder on a heal-absorb bar reads Heal absorb, and Absorb on an absorb bar*. Reads each bar's `valueText` after `NS.PaintPlaceholder`. `-- red under: one placeholder text for every kind`. Churn: `tests/test_sim.lua:569` compares against the bar's own kind's placeholder | **BAR-33**: Player heal absorb on, `/at unlock` → the Player bar reads *Absorb* and the Player heal absorb bar *Heal absorb*, both three-fifths full | both | **APPROVED** |
| TS-6 | P3, depth | The heal-absorb read has no secret case. `tests/test_display.lua:1008` paints `UnitGetTotalHealAbsorbs` with plain numbers. The secret case at `:1095` covers the absorb read only. A heal-absorb-only branch that compared or did arithmetic on its value would pass. | H9 | **suite-only** | `tests/test_display.lua` (1124 lines; one case keeps it under the 1500 cap) | *a secret heal absorb and a secret max health reach a heal-absorb bar's widgets untouched*, on `T.secret` (the kit's simulator). Asserts `rawequal` on what `SetValue`, `SetMinMaxValues` and `AbbreviateNumbers` receive for `targetheal`. `-- red under: any compare or arithmetic on the heal-absorb read` | none (LOOK-39 fights with a heal-absorb bar on, live) | both | **APPROVED** |
| TS-7 | P3, smoke | Three batch layout options are drawn under a running sim, but no smoke row checks them there: Text position *Above the bar* (or an upward offset) against the bar's own drag handle and its docked cyan strip (L5); the strip and the step panel on an **attached** bar (A3); the strip clearing an outward Border offset (L2). The text anchors off the outer frame's top edge at `C.TEXT_OUTSIDE_GAP` (`modules/Bar.lua:315-319`), the same edge the handle and the docked strip stack from (`modules/Bar.lua:202`). | L5, A3, L2 | **smoke** | `docs/smoke-tests.md` | none: an in-game overlap. The side finding SF-A says what to probe headless if the row fails | **SIM-15**: bars locked, Player bar attached to the player frame (LOOK-37), Border offset 8, Text position *Above the bar*, Fill direction *Right to left*, Frame strata *High*. `/at sim start fight` → the step window docks beside the attached bar; the cyan strip sits clear of the outward border; the value text is readable and not under the strip; the fill grows from the right. Then `/at unlock` (the sim keeps running): the text is not under the drag handle. Record what overlaps, if anything | both | **APPROVED** |
| TS-8 | P3, doc | The doc ripple for TS-1 to TS-5. Preview-mode's *Coverage* SHOULD asks that a setting whose state only a scenario draws name that scenario in its row or section note. | H3, H7 (doc) | **doc** | `settings/General.lua` (`ENABLE_DESC` for `playerheal`, `targetheal` and `focusheal` gains *Watch one with /at sim start healabsorb.*, options-ui-§21); `README.md:18`, `:101-107` (the sim plays heal absorbs too, and `healabsorb`); `docs/scope.md:15` (four scenarios); `docs/slash-dispatch.md` and `docs/debug.md` where they list scenarios; `docs/smoke-tests.md` Index (BAR-1–33, SIM-1–15) and its change-log paragraph; `docs/testing.md` suite rows; `docs/test-cases.md` and the README badge, regenerated; each touched file's header comment (`modules/Sim.lua`'s THE WORLD block names the two tracks) | `tests/test_docs.lua` and the generated-inventory check stay green; the tooltip string is pinned by TS-3's case reading `ENABLE_DESC.playerheal` | none beyond TS-1 to TS-5's | both | **APPROVED** |
| TS-9 | P3, depth | `Host.ShareOf()` (`modules/Sim.lua:66-68`) words every step label by **the Player bar's** Bar maximum mode. A heal-absorb story should be worded by the Player heal absorb bar's mode, or a Player heal absorb bar on a Custom maximum reads *…of your health*. AT-15's share-of-the-bar's-own-maximum paint is pinned for absorb bars only (`tests/test_bar_max.lua:234`). Fix: `ShareOf(kindSource)`, with `healabsorb`'s labels reading `playerheal`'s mode. | H11, H12 | **scenario** (labels) and **suite-only** | `modules/Sim.lua` (`Host.ShareOf` takes the source bar) | `tests/test_bar_max.lua`: *Bar maximum: the healabsorb steps are each heal-absorb bar's share of its own maximum, worded by Player heal absorb's mode*. `playerheal` on Custom 50000 and `player` on Max health: the step labels read *of the bar's maximum*, and `SetMinMaxValues` is 50000. `-- red under: ShareOf reading the Player bar` | in **SIM-13** (a second pass): Player heal absorb on **Custom value** 100000 → `healabsorb`'s steps read *Heal absorb at 25% of the bar's maximum*, and the first step reads about 25K | both | **APPROVED** |

Every executed row also owes the ripple that TS-8 itemizes, and the regenerated `docs/test-cases.md`
and badge once the count moves.

## Claude's calls on the open decisions

No one is available to answer the playbook's open-decision question, so these calls were made here
and are recorded for the owner.

1. **The scenario name:** `healabsorb`. It is one lowercase word, like `fight`, `drain` and `refresh`,
   and the panel and the verb grammar take one token. *Heal* alone could read as healing done.
2. **State words:** none. Under preview-mode's Exception the lock verbs take no state argument (MUST
   NOT; anti-pattern #80). The heal-absorb bars need none either: unlocking already draws every
   enabled bar with its own placeholder (TS-5), and `/at debug hold` stays the on-demand value.
3. **Heal absorbs in `fight`, `drain` and `refresh`:** **no**, the heal track is 0 there (TS-1). The
   alternative was a mixed fight with a heal absorb mid-story. It would change every existing step's
   label and the wording of SIM-1 and SIM-11 (both signed off) and SIM-12. `drain` and `refresh`
   (slices of the same table) would then claim one kind while drawing two. Keeping the stories apart reads cleanly,
   and with all six bars on it still shows the two kinds as independent: one plays while the other
   reads `0`.
4. **A disabled heal-absorb bar under `healabsorb`:** refused (TS-3), not shown. Showing a disabled bar
   breaks preview-mode's "it never overrides *Enable*" and the ladder's per-unit rung, which the
   2026-12-09 run kept above the sim's rung on purpose.
5. **The over-max step:** 1.2, against `fight`'s 1.25, so the two scenarios' full-bar steps are told
   apart in a screenshot.
6. **The placeholder word:** *Heal absorb*, the bar's own label noun (`core/Units.lua:22-23` without the
   unit). It is narrow enough for the default 200 px bar at the default font.
7. **`/at debug hold` stays kind-agnostic.** It is a diagnostic value for eyeballing the text and fill
   (preview-mode: not a test mode). A per-kind hold would be a second state-holding switch.

## Trade-offs

- **One data set against many states.** The heal absorb gets a scenario, not a held state. The
  Exception forbids a state argument on the lock verbs, and the debug hold already paints any value
  on demand.
- **Overflow without noise.** The over-max heal step is one step of seven, so `healabsorb` still reads
  as a stack building and draining. The default 200 px bar with *Inside, center* text is the size the
  smoke rows are tuned to.
- **Determinism.** Every step is a constant fraction. The only input is the player's max health,
  read once at prepare, as for the shield.
- **A scenario against a suite case.** One new scenario (TS-2), because E8 is what the owner asked to
  watch. TS-6 and TS-9's wording are suite cases, because they are edge paths.
- **Per-client scenarios.** `healabsorb` is listed on both clients. `UnitGetTotalHealAbsorbs` and its
  event exist on both (FOREVER-16), and the scenario reads neither (it paints), so it cannot error on
  either. No client gate.
- **Test churn.**
  - `tests/test_sim.lua`'s scenario-list assertions (three names to four).
  - `:569`, the sim text clause, narrows to absorb bars or compares against the kind's placeholder.
  - `:641`, the label case, widens to accept *Heal absorb …* and *Heal absorb cleared*.
  - `Host.SCENARIO_FRACTIONS` keeps answering the shield track for `fight`, `drain` and `refresh`, and
    gains `healabsorb`'s heal track, so `tests/test_sim.lua:604` and `tests/test_bar_max.lua:234` read
    it unchanged.
  - BAR-32's sim clause is rewritten. Its Result is blank, so there is no sign-off to clear.

## Side findings (reported, left alone)

- **SF-A (render, plausible, low).** Text position *Above the bar* anchors the text's bottom to the
  outer frame's top at `C.TEXT_OUTSIDE_GAP` (`modules/Bar.lua:315-319`). The drag handle, and the
  cyan strip docked in its slot, are placed by the library's place spec on that same outer frame
  (`modules/Bar.lua:202`). So the text plausibly sits under the handle while unlocked, and under the
  strip while a locked sim runs. It has not been proven in game. TS-7's SIM-15 is the check, and a
  confirmed overlap is a `/dev-copilot:review` render defect, not a test-sim fix.
- **SF-B (code, low; carried from 2026-12-09's SF-2).** `NS.SimStop` stops with the reason `"preview"`
  for a lock toggle, a stand-down and a second hold alike (`modules/Sim.lua:181`). The Sim document's
  H6 asks for `Stop("standDown")` first in the stand-down steps. Behavior is right; only the reason
  word and its stop line are off. It is an older feature, so it is left alone.

## Upstream items

None. The strip, the step panel, `TestStrip`'s `text` and the Sim descriptor's per-scenario `refusal`
already support every row here. The 2026-12-09 bundle's U-1 (the Sim document's stale H7 and H8) is
closed: H7 and H8 at `version-9.3.13.7-docs.md` name the three surfaces and the strip.

## Deferred carry-overs

- **From `docs/test-sim/2026-12-09/`:** none was deferred there. Its TS-8, a standard question, was
  answered by standard v2.129.0 (an unlocked display is not refused under the Exception). Nothing
  carries forward.
- **From the 2.0.0 release answer** (`docs/automated-tests/20261210-233328/ANALYSIS.md`): *Refreshed*,
  so nothing was deferred.
- **Older-feature rows this re-look deferred:** none raised. The 2026-12-09 matrix's accepted `K`-only
  rows (another class's color, a `nil` read, combat re-lock, the refusals) stand with their reasons,
  and no new gap was found on a pre-batch feature. SF-B is a side finding, not a coverage row.
