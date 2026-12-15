# Test and sim mode re-look 2026-12-14: coverage and standards check

The rows come from `01_INVENTORY.md` §1.1, narrowed to the 2026-12-13 batch's features, and the
columns come from §1.2. The marks follow the playbook:

| Mark | Meaning |
|---|---|
| `U` | The unlock preview draws it. |
| `P` | `/at debug hold` draws it. |
| `S:<scenario>#<step>` | A sim step drives it. |
| `K:<file>:<line>` | Only a headless case covers it. |
| `M:<ID>` | A smoke row checks it (every focus row's Results are blank, owed from the batch). |
| `—` | Not covered. |
| `n/a` | Cannot apply. |

There is no `T` column: the unlocked view is the test mode (preview-mode, the Exception).

**Client columns.** The addon is `retail+forever` and gates nothing in the focus per client, so one
set of columns serves both clients. The suite passes under both kit profiles. The **Forever** column
records only where Forever differs.

## 1.3 The coverage matrix

| # | Feature or state | U | P | S | K | M | Forever | Verdict |
|---|---|---|---|---|---|---|---|---|
| H1 | A heal-absorb bar's own look: red-purple fill off the skin, its handle label | U (when enabled), but its text reads *Absorb* (`modules/Display.lua:67`) | P | S (every scenario, when enabled) | K:test_display.lua:1008, test_skinsetup | M:BAR-30, M:BAR-32 | same; M:BAR-30 runs on both | covered; **the placeholder's word is the absorb's: TS-5** |
| H2 | A typical heal absorb on the bar | n/a (placeholder) | P (any value) | **wrong: the shield fraction** (`modules/Sim.lua:163-170`) | K:test_display.lua:1008 (plain) | M:BAR-31 | same; M:FOREVER-16 | covered by P; **S paints the shield's data: TS-1 (P1)** |
| H3 | A heal absorb stacking, then healed through, then cleared (E8) | n/a | P (one value at a time) | **— no heal-absorb step** | — | M:BAR-31 (live) | same | **—: TS-2** |
| H4 | A heal absorb at or past max health (a full heal-absorb bar) | n/a | P (`hold` past the scale) | — (`fight#6` paints 1.25 on it, but as the shield) | — | — | same | **—: TS-2** |
| H5 | A heal-absorb bar reading `0` while a shield is up (the two kinds independent) | n/a | n/a (one value for all) | — (every bar paints the same fraction) | K:test_display.lua:1008 | M:BAR-31 | same | **—: TS-1** |
| H6 | Target and Focus heal absorb with no unit | U | P | S (the sim's rung) | K:test_sim.lua:560 (absorb bars) | — | same | covered |
| H7 | The heal-absorb bars off (the shipped default): a heal-absorb scenario has nothing to show | n/a | n/a | — (no prerequisite: a heal-absorb scenario would play to absorb bars only) | K:test_sim.lua:566 (off stays hidden) | — | same | **—: TS-3** |
| H8 | The cyan SIM strip's words on a heal-absorb bar | n/a | n/a | S, **but it reads *a simulated shield*** (`modules/Bar.lua:228`) | K:test_sim_strip.lua (presence only) | — | same | **— (wrong words): TS-4** |
| H9 | A secret heal absorb (Retail combat, restricted content) | n/a (combat ends it) | n/a | n/a (refused) | — (plain numbers only, `tests/test_display.lua:1008`) | M:LOOK-39 (a fight with a heal-absorb bar on) | live on Forever too (forever-quirks) | **—: TS-6** (combat-only, plain numbers) |
| H10 | Heal-absorb link to and copy from Player heal absorb | U | P | S | K:test_units.lua | M:BAR-32 | same | covered |
| H11 | A heal-absorb bar on a Custom or Percentage Bar maximum under the sim | n/a | P (`holdScale`) | S (the scale is right; the value is the shield's) | K:test_bar_max.lua:234 (absorb bars only) | M:SIM-12 (absorb only) | same | **—: TS-1, TS-9** |
| H12 | The step label's share word for a heal-absorb story | n/a | n/a | — (`Host.ShareOf` reads the Player bar's mode only, `modules/Sim.lua:66-68`) | K:test_sim.lua:641 (shield labels) | — | same | **—: TS-9** (rides on TS-2) |
| A1 | A bar attached to a frame, drawn at that frame | U | P | S | K:test_attach.lua:110 | M:LOOK-37 | same | covered |
| A2 | The attach frame not loaded yet: the bar on the screen at its stored offsets, then moved by Refresh (E9) | U | P | S | K:test_attach.lua:169 | M:LOOK-38 | same | covered (E9 cannot be stepped, see below) |
| A3 | The step panel and the sim strip ride an attached bar | n/a | n/a | S (the panel docks to the first shown bar, `modules/Sim.lua:130-136`) | — | — | same | **— (no check): TS-7** |
| A4 | The frame picker outlining frames | n/a (a settings tool) | n/a | n/a | K:test_attach.lua:292 | M:LOOK-37 | same | n/a |
| A5 | Attach refused in combat, a deferred Refresh at leaving combat (E10) | n/a (combat) | n/a | n/a (refused in combat) | K:test_attach.lua:198, :219 | M:LOOK-38 | same | K only, combat-only (accepted) |
| A6 | A restricted frame answering a secret rect | n/a | n/a | n/a | K:test_attach.lua:149 (stand-in) | M:LOOK-39 | n/a (LOOK-39 is Retail only) | K only, combat-only (accepted) |
| L1 | Frame strata, overlapping bars | U | P | S | K:test_layers.lua:217-237 | M:LOOK-26, M:LOOK-27 | same | covered |
| L2 | Border offset, outward and inward; the handle and strip clear an outward border | U | P | S (the strip docks by the handle's extent) | K:test_border_offset.lua:117 | M:LOOK-28, M:LOOK-29 | same | covered; the strip under a sim is unchecked in game: TS-7 |
| L3 | Fill direction, right to left | U (`modules/Display.lua:104-105`) | P | S (the appearance pass sets it; the paint leaves it) | K:test_fill_direction.lua:70, :83 | M:LOOK-30, M:LOOK-31 | same | covered |
| L4 | Text position (8 choices) and offsets | U | P | S | K:test_text_position.lua:106-204 | M:LOOK-32, M:LOOK-33 | same | covered |
| L5 | Text *Above the bar* against the bar's own drag handle (unlocked) and its docked sim strip (a locked sim) | U (draws both, possibly overlapping) | n/a | S (draws both) | — (nothing measures the text against the handle or the strip) | — (LOOK-33 asks only about *Below* against the next bar) | same | **—: TS-7** (and side finding SF-A) |
| X1 | Bar maximum: Max health | n/a (0.6 of 1, by design) | P (100K floor) | S (SIM-11) | K:test_sim.lua:604 | M:SIM-11 | same | covered |
| X2 | Bar maximum: Custom value | n/a | P | S | K:test_bar_max.lua:214, :234 | M:SIM-12 | same | covered |
| X3 | Bar maximum: Percentage of max health | n/a | P | S | K:test_bar_max.lua:122 | M:LOOK-34 | same | covered |
| X4 | Percentage falls back to max health while it reads secret | n/a | n/a | n/a | K:test_bar_max.lua:130 | M:LOOK-36 | Retail-only row | K only, combat-only (accepted) |
| X5 | A max-health change repaints only bars not on Custom (E11) | n/a | n/a | n/a (the sim reads max health once) | K:test_bar_max.lua:192 | M:LOOK-35 | same | K only, accepted (a live health change cannot be stepped through an empty seam) |
| N1 | Minimize: the HUD bars and the copy window carry none (carved out, `docs/recorded-decisions.md:142`) | n/a | n/a | n/a | — | — | same | n/a |
| N2 | Minimize: the debug console folds to its title bar | n/a (the library's window; neither mode draws in it) | n/a | n/a | the library's own suite | M:DIAG-2, M:DIAG-58 | same | n/a |

### Totals

There are 30 rows, the same on both clients. A6 and X4 have Retail-only smoke rows but count alike.

| Count | Retail | Forever |
|---|---|---|
| Covered by `U`, `P` or `S` | **13** (H1, H2, H6, H10, A1, A2, L1, L2, L3, L4, X1, X2, X3) | 13 |
| `K` only (with or without `M`) | 4 (A5, A6, X4, X5) | 4 |
| `—` | **10** (H3, H4, H5, H7, H8, H9, H11, H12, A3, L5) | 10 |
| `n/a` | 3 (A4, N1, N2) | 3 |

13 + 4 + 10 + 3 = 30. Two of the covered rows carry a fix anyway:

- H1's placeholder word (TS-5);
- H2, whose sim paint is the P1 (TS-1). It is counted as covered only because `/at debug hold` can
  paint a heal-absorb value.

### Event-driven features with no scenario step

| Feature | Step that would exercise it, or why not |
|---|---|
| E8: a heal absorb lands, stacks, is healed through and clears | **No step today.** TS-2 adds the `healabsorb` scenario: heal fractions 0.25, 0.5, 0.75, 1.2 (past max health), 0.6, 0.2, 0 on the heal-absorb bars, painted through the same `NS.PaintHold` and `NS.ResolveBarMax` path as the shield. |
| E9: a late attach target appears and the bar moves onto it | **Why not:** it is a frame appearing, not an amount. The sim's seam is empty (no `NS.Compat`), and preview-mode's simulator routes only client reads and outward actions. Inventing a frame would draw a frame that is not there. The unlocked view already draws the bar on the screen at its stored offsets while the frame is missing (A2). LOOK-38 checks the real late load. |
| E10: a deferred attach Refresh at leaving combat | **Why not:** a simulation refuses in combat, and a running one stops at combat (preview-mode; `core/AbsorbTracker.lua:393`), so no session sees the combat edge. LOOK-38 checks it live. |
| E11: a max-health change repaints the bars not on Custom | **Why not:** the sim reads max health once at prepare (`modules/Sim.lua:140-153`), and the seam answers no client read, so a step cannot change it. The paint arithmetic under each mode is what the scenarios already exercise (X1 to X3). |

## 1.6 The standards check

The standard is v2.132.0. Each row cites the rule and does not restate it.

### preview-mode, the test mode (under the Exception)

| Rule | Evidence | Verdict |
|---|---|---|
| The Exception: the unlocked view is the test mode, with no Test mode row and no `test` verb | unchanged since 2026-12-09 (`modules/Display.lua:85-87`) | compliant |
| *Its placeholder MAY show more than one state* (v2.129.0): each instance its own state | every bar draws the same text, *Absorb*, so a heal-absorb bar's placeholder names the other kind (`modules/Display.lua:67`, `:110`) | compliant (MAY); **TS-5** takes it up |
| *Placement outranks a visibility rule out of combat* (v2.129.0) | `modules/Display.lua:406-416` (the unlocked rung before visibility) | compliant, the heal-absorb bars included |
| The same render path (SHOULD) | the placeholder runs through the appearance pass, which sets strata, border offset, fill direction and text position first (`modules/Display.lua:236-306`) | compliant |
| *MUST NOT hand an invented game-content id to the client* (v2.129.0) | no id in the placeholder or the sim | compliant; TS-2's scenario must stay id-free (recorded as a constraint) |
| Clear on re-lock | unchanged | compliant |

### preview-mode, the in-game simulator

| Rule | Evidence | Verdict |
|---|---|---|
| Refusals: stood down, combat, instance, group; an unlocked display not refused under the Exception (v2.129.0, closing 2026-12-09's TS-8) | `modules/Sim.lua:111-127` | compliant |
| The simulator feeds the engine, and the displays draw what the engine makes of it (the section's opening) | the sim paints each bar the step's one fraction whatever the bar tracks: a heal-absorb bar draws a shield (`modules/Sim.lua:163-170`) | **fidelity break: TS-1** |
| Leaves the addon as it was at stop | `modules/Sim.lua:242-250` | compliant, all six bars |
| Marks the session: the cyan strip on every HUD display drawing simulated data, docked by the library (`dock = "anchor"`) | `modules/Bar.lua:225-236`; all six bars (`tests/test_sim_strip.lua:63`) | compliant on placement. **The strip's text misnames a heal-absorb bar's data: TS-4** (anti-patterns #97 and #118 clear) |
| The step panel on every start (anti-pattern #126) | unchanged; the library's start | compliant |
| Three surfaces onto one handler (anti-pattern #112) | unchanged | compliant |

### preview-mode, the sample characters

| Rule | Evidence | Verdict |
|---|---|---|
| Rules 1–6 (rule 6 binds at v1.113.0; v1.133.0 vendored) | no person drawn; the frame picker's strings are guarded (`tests/test_sample_names.lua`) | compliant (anti-pattern #128 clear) |

### preview-mode, *Kept current at every release*

| Count | Finding |
|---|---|
| Coverage | The heal-absorb bars are a configurable look the placeholder draws (H1), but their *behavior* (E8) has no scenario. The section's "every event-driven feature added since the previous release that a scenario could exercise is in a scenario step, or the scenario list says why it is not" is unmet for E8 (TS-2). The batch's layout options are drawn by the placeholder and the sim (L1 to L4, X1 to X3). E9, E10 and E11 carry their why-not above. The section's SHOULD, that a setting's row or section note names the scenario that alone draws it, applies once TS-2 lands: the heal-absorb bar's *Enable this unit* note names `/at sim start healabsorb` (TS-8). |
| Currency | No game-content ids; passes vacuously on both clients. |
| Fidelity | One break: data feeding a heal-absorb bar that is the shield's, not a heal absorb (TS-1). The strip's words follow from it (TS-4). Every option a step or the placeholder sets still exists, and every scenario plays to its end headless (`tests/test_sim.lua`). |
| Release record | The 2.0.0 release answered **Refreshed** (`docs/automated-tests/20261210-233328/ANALYSIS.md`). The batch is unreleased, so the next `/dev-copilot:bump-version` asks Step 1b again, and this bundle is its evidence. |

### Neighbors

| Rule | Evidence | Verdict |
|---|---|---|
| localization-§1 and §3: new labels through the locale table or the ratified English-only row | the strip text is routed (`locales/enUS.lua:82`); sim labels, refusals and the placeholder text are hardcoded English under the row | compliant. TS-4's new routed key owes the row's list a line, and TS-2, TS-3 and TS-5's English strings fall under the row as they stand |
| options-ui-§21: label and tooltip conventions | TS-8's tooltip addition follows them | owed in Phase 2 |
| standalone-windows, *The minimize mark* (v2.132.0) | the bars are HUDs and the copy box is carved out (`docs/recorded-decisions.md:142`); the console's mark is the library's (DIAG-58) | compliant; not a preview or sim surface |
| client-quirks-§2 (and forever-quirks): secrets reach widgets untouched; a case fed plain numbers proves nothing | the heal-absorb read passes through (`modules/Display.lua:528-541`), but its only case is plain (`tests/test_display.lua:1008`) | **TS-6** |
| testing-§12: a test that cannot fail | `tests/test_sim.lua:569` asserts a sim bar's text is not `"Absorb"`, which a heal-absorb bar painting the shield also satisfies, so it cannot catch TS-1 | TS-1's case replaces that clause for heal-absorb bars |
| testing-§5: the case inventory and the badge | unchanged by Phase 1 | owed in Phase 2 |
| documentation-§3: `docs/test-sim/` in the Documentation map | registered (`docs/ARCHITECTURE.md:378`) | compliant |
| Sim document H5: per-scenario prerequisites MAY be added by the host's `refusal(opts)` | none today | TS-3 uses it |
| Sim document H8: a `sim` section in the diagnostics dump | `modules/Diagnostics.lua` (TS-6 of 2026-12-09) | compliant; it names the scenario, so `healabsorb` needs no change there |
