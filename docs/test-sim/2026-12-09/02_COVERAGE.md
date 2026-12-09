# Test and sim mode re-look 2026-12-09: coverage and standards check

Rows come from `01_INVENTORY.md` §1.1, columns from §1.2. The addon is small, so there is one table for
the whole addon. Marks follow the playbook:

- **`U`** the unlock preview draws it.
- **`P`** `/at debug hold` draws it.
- **`S:<scenario>#<step>`** a sim step drives it.
- **`K:<file>:<line>`** only a headless case covers it.
- **`M:<ID>`** a smoke row checks it.
- **`—`** not covered.
- **`n/a`** cannot apply.

There is no `T` column, because the addon has no separate test mode: the unlocked view is its test mode
(preview-mode, the Exception).

**Client columns.** The addon is `retail+forever` and gates nothing per client, so every source draws the
same on both and one set of columns serves both clients. The **Forever** column records only where
Forever differs, and it carries the Forever smoke row where one exists. The suite runs under both kit
profiles, so every `K` holds on both.

## 1.3 The coverage matrix

| # | Feature or state | U | P | S | K | M | Forever | Verdict |
|---|---|---|---|---|---|---|---|---|
| 1 | Zero absorb: the bar reads `0` | — (placeholder is never 0) | P (`hold 0`) | S:fight#10, S:refresh#5 | K:test_display.lua:1026 | M:BAR-1 | same; M:FOREVER-3 | covered |
| 2 | A typical shield | — | P | S:fight#1–9, S:drain#1–5, S:refresh#1–4 | K:test_sim.lua:116 | M:BAR-1, M:SIM-1 | same; M:FOREVER-11 | covered |
| 3 | A huge absorb, abbreviated (`1.2M`) | — | P (any value) | — (max 200K) | — | M:BAR-2 | same | covered (P) |
| 4 | The fill as a fraction of the unit's max health (the live meaning) | n/a (a fixed 0.6 of 1, by design) | — (100K floor scale) | — (100K floor scale: 158K draws as full as 200K) | K:test_display.lua:1026 | M:BAR-1 | same | **K only: TS-3** |
| 5 | An absorb at or over max health (a full bar) | n/a | — | — (full for any value ≥ 100K, for the wrong reason) | — | — | same | **—: TS-3** |
| 6 | A `nil` read (draws 0 of 1) | n/a | n/a | n/a | K:test_display.lua:1026 | — | same | K only, accepted: draws the same as row 1 |
| 7 | A secret absorb (Retail combat, restricted content) | n/a (combat ends it) | n/a | n/a (refused in combat) | K:test_display.lua:1026 (hand-rolled stand-in) | M:BAR-29, M:COMBAT-1 | the system is live on Forever too (forever-quirks-§3); M:FOREVER-3 | K only, combat-only (the best a mode can reach) |
| 8 | A secret max health, alone and with a secret absorb | n/a | n/a | n/a | — (plain 100000 only) | M:BAR-29 | same | **—: TS-5** (plain numbers only) |
| 9 | A long value in a narrow bar, a wide face | U (`Absorb`) | P | S | K:run.lua skin-switch probe | M:BAR-20, M:SKIN-43 | same | covered |
| 10 | Player, Target and Focus at once | U (every enabled bar) | P (shown bars) | S (unlocked, or locked with units present) | K:test_display.lua:561 | M:BAR-10, M:SIM-7 | same | covered |
| 11 | Class color, the bar's own unit's class | U (the player's class; the stand-in for an absent unit) | P | S | K:test_color_ladder.lua | M:LOOK-11, M:LOOK-25 | same; M:FOREVER-4 | covered |
| 12 | Class color, another class (a real target's) | — (stand-in is the player) | — | — | K:test_color_ladder.lua | M:LOOK-12, M:LOOK-13 | same | K only, accepted (needs a real unit; no seam answers `UnitClass`) |
| 13 | A classless target follows the skin | — (stand-in) | — | — | K:test_color_ladder.lua | M:LOOK-25 | same | K only, accepted (as row 12) |
| 14 | A mirrored Target or Focus | U | P | S | K:test_units.lua | M:BAR-14 | same | covered |
| 15 | Every appearance option (size, textures, border, colors, font, flags, shadow, bar opacity) | U | P | S | K:test_display.lua | M:LOOK-1 … LOOK-24 | same; M:FOREVER-7 | covered |
| 16 | Every skin on the bars | U (the picker's eye) | P | S | K:test_skin_hud.lua | M:SKIN-5, M:SKIN-46 | same; M:FOREVER-9 | covered |
| 17 | Master scale and Master opacity | U | P | S | K:test_display.lua | M:BAR-18, M:BAR-22 | same | covered |
| 18 | A bar faded to 0 keeps its handle | U | n/a | n/a | K:test_draghandle.lua | M:BAR-22 | same | covered |
| 19 | Visibility *Always*, locked | n/a (unlocking overrides) | P | S (Player; Target and Focus with units) | K:test_visibility.lua | M:BAR-6 | same | covered |
| 20 | A sim started with the bars locked while the visibility mode (*Only in combat*, *Never*) or a missing target or focus hides a bar | n/a | n/a | **— (the steps paint hidden bars; with *Only in combat* or *Never* nothing on screen moves)** | — | — | same | **—: TS-2** |
| 21 | Per-unit disabled | n/a (not drawn) | n/a | n/a | K:test_display.lua:582 | M:BAR-8, M:BAR-13 | same | n/a |
| 22 | The addon stood down | n/a (not drawn) | n/a (refused) | n/a (refused) | K:test_sim.lua:179 | M:STATE-1, M:SIM-1 | same; M:FOREVER-14 | n/a |
| 23 | Unlocked: placeholder, every enabled bar shown | U | n/a | S (paints over it; stop puts it back) | K:test_display.lua:361, :561 | M:BAR-10 | same | covered |
| 24 | Locked | n/a | P | S | K:test_display.lua:379 | M:SIM-7 | same | covered |
| 25 | A value hold expiring to live data or the placeholder | n/a | P | n/a | K:test_display.lua:455 | M:DIAG-16 | same | covered |
| 26 | The drag handle: label, `?` · gear · X, tooltips, right-click | U | n/a | S (with the strip beyond it) | K:test_draghandle.lua | M:BAR-12 … BAR-28 | same | covered |
| 27 | The cyan SIM strip on each shown bar, locked and unlocked | n/a | n/a | S (every scenario) | K:test_sim_strip.lua | M:SIM-4, M:SIM-7 (owed) | same; M:FOREVER-11 | covered |
| 28 | The step panel on every start route | n/a | n/a | S | K:test_sim_start_panel.lua | M:SIM-5 (owed) | same | covered |
| 29 | The step panel docked beside the first shown bar, floating when none shows | n/a | n/a | S | — | M:SIM-1 | same | covered (S) |
| 30 | The Sim mode box and the launcher's *Sim mode* and *Locked* | n/a | n/a | S | K:test_sim.lua:241 … :460 | M:SIM-2, M:SIM-3, M:LAUNCH-3 | same; M:FOREVER-10 | covered |
| 31 | The step delay slider, 0.5 to 10 | n/a | n/a | S (paces every step) | K:test_sim.lua:71 | — | same | covered |
| 32 | Combat re-locks unlocked bars and ends the preview | n/a (ends it) | n/a | n/a | K:test_display.lua:610 | M:COMBAT-5 | same | K only, combat-only |
| 33 | A sim already running when combat starts, bars locked | n/a | n/a | **— (the sim keeps painting; live repaints stay held)** | — | — | same | **—: TS-1** |
| 34 | The sim's refusals: combat, instance, group, capture, disabled, every bar off | n/a | n/a | n/a | K:test_sim.lua:179 … :235 | M:SIM-8 (owed), M:SIM-1 | same | K only, accepted: a refusal draws nothing |
| 35 | A plausible shield for the client | n/a | P (any value) | S on Retail | — | M:SIM-1 | **— on Forever: 20K–200K is far past a vanilla-era shield** | Retail covered; **Forever —: TS-3** |
| 36 | The sim's state in the diagnostics report | n/a | n/a | — | — | — | same | **—: TS-6** |
| 37 | Chat lines: the re-lock, the refusals, the hold announce, the X's way back | n/a | P (announce) | S (stop text) | K:test_display.lua:610, test_debughold.lua | M:COMBAT-5, M:DIAG-17 | same | covered |

### Totals

37 rows, the same on both clients except row 35.

| Count | Retail | Forever |
|---|---|---|
| Covered by `U`, `P` or `S` | 23 (rows 1–3, 9–11, 14–19, 23–31, 35, 37) | 22 (row 35 moves to `—`) |
| `K` only (with or without `M`) | 7 (rows 4, 6, 7, 12, 13, 32, 34) | 7 |
| `—` | 5 (rows 5, 8, 20, 33, 36) | 6 (adds row 35) |
| `n/a` | 2 (rows 21, 22) | 2 |

Row 36 is a `—` that no player-visible data closes; it is a diagnostics line. Rows 4 and 5 share one
fix (TS-3). Of the `K`-only rows, rows 6, 7, 12, 13, 32 and 34 are
accepted with the reason in the Verdict cell, and row 4 is a gap.

### Event-driven features with no scenario step

| Feature | Step that would exercise it, or why not |
|---|---|
| E1–E3 a shield lands, drains, breaks | Covered: every scenario (`fight` plays all three, `drain` E1–E2, `refresh` E1–E3). |
| E4 a target or focus swap shows the bar and repaints its class colors | **Why not:** the sim answers no client read (an empty seam, no `NS.Compat`), so it cannot invent a target, and its class would have to come from `UnitClass`. The unlocked preview shows the Target and Focus bars with the stand-in class; LOOK-12 and LOOK-13 check a real swap. |
| E5 combat re-locks and applies the visibility mode | **Why not:** preview-mode makes a simulation refuse in combat, and TS-1 makes a running one stop at combat. A simulated combat edge would need `UnitAffectingCombat` answered through a Compat seam the addon does not have. COMBAT-5 checks it live. |
| E6 leaving combat re-applies visibility | As E5. |
| E7 a profile switch restyles the bars | Not a feature a player watches play. PROFILE rows check it live, and the profile suites headless. |

## 1.6 The standards check

The standard is v2.128.0. Each row cites the rule and does not restate it.

### preview-mode, the test mode (under the Exception)

| Rule | Evidence | Verdict |
|---|---|---|
| The Exception: unlocking shows the placeholder, so the unlocked view is the test mode and *Lock frame* its switch, with no Test mode row and no `test` verb | `settings/General.lua:56-57`, `:133-139`; `tests/test_debughold.lua:65`, `:73` | compliant |
| The preview clears on re-lock (the Exception's clear rule) | `settings/General.lua:244-246`; `tests/test_display.lua:379`, `tests/test_debughold.lua:218` | compliant |
| Combat: unlocking refused in it, combat re-locks | `settings/General.lua:221-229`; `core/AbsorbTracker.lua:341-347`; COMBAT-5, COMBAT-6 | compliant |
| Same render path (SHOULD) | the placeholder goes through `NS.UpdateBarAppearance` (`modules/Display.lua:294`) | compliant |
| The marker rule covers the explicit test mode only, so the unlocked view owes none | preview-mode, *A test mode MUST say so*, last paragraph | not applicable |
| The launcher drives the same switch: *Locked*, grayed while disabled (launcher-§2) | `core/LauncherSetup.lua:160-161`; `tests/test_launcher.lua` | compliant |
| The skin picker enters the mode (skinning-§10): the eye drives the lock, and the close restores it | `tests/test_skin_picker_preview.lua:88-200`; SKIN-46 | compliant (the one raw restore write is the ratified `architecture-§5` row) |
| Anti-pattern #80 (two switches for one state) | no `NS.State.testMode` (`modules/Display.lua:80-84`) | compliant |

### preview-mode, the in-game simulator

| Rule | Evidence | Verdict |
|---|---|---|
| Built on `LibKa0s-Sim-1.0` (first shipped after v1.75.0) | `modules/Sim.lua:153-192` | compliant |
| Compat routing, and `seam:Unwrapped()` asserted empty | an empty seam, because the sim answers no read (`modules/Sim.lua:155`); `tests/test_sim.lua:53` | compliant, vacuously (see TS-3's trade-off) |
| Refuses while stood down (by hold), while test mode is on, in combat, in an instance, in a group | `modules/Sim.lua:87-97`; `tests/test_sim.lua:179-240`; SIM-8 | compliant for stood down, combat, instance and group. **While test mode is on:** under the Exception the unlocked view *is* the test mode, yet the sim starts unlocked by design (SIM-7, and preview-mode's own anchor-docking bullet describes a sim strip beside a shown handle). The standard does not say whether the refusal binds a `lockIsPreview` addon. **Gap: standard (TS-8)** |
| Sends nothing, acts on no real player | no guarded member is needed: nothing is sent | compliant |
| Writes no SavedVariables from a simulated event | the session writes nothing; `sim.stepDelay` is a setting the player writes, sanctioned by options-ui-§21's *Shared family names* (the Sim document's C.11 still says "never a schema row"; the standard governs, see TS-8's note) | compliant |
| Leaves the addon as it was at stop | `modules/Sim.lua:187-192`; `tests/test_sim.lua:137-178` | compliant on every stop route. **But combat starting while the bars are locked does not stop the session** (row 33). The Sim document's H6 lists combat as a host reason to `Stop`. **TS-1** |
| Marks the session on screen: the step panel for the whole session, and the cyan strip on every HUD display drawing simulated data, docked by the library (v1.103.0 and later vendored) | `modules/Bar.lua:213-238`; `tests/test_sim_strip.lua`; SIM-4, SIM-7 | compliant (anti-patterns #97 and #118 clear) |
| The step panel on every start (from v1.113.0) | the library's start; the host never hides it (`modules/Sim.lua:108-117`); `tests/test_sim_start_panel.lua` | compliant (anti-pattern #126 clear) |
| Three surfaces onto one handler, no key binding; the Master-controls *Sim mode* box beside *Lock frame*, ticked while the panel shows or a session runs | `modules/Sim.lua:133-143`; `settings/General.lua:140-145`; `tests/test_sim.lua:264-460` | compliant (anti-pattern #112 clear) |
| Host members off the library instance | `NS.SimHost` (`modules/Sim.lua:19-20`) | compliant |

### preview-mode, the sample characters

| Rule | Evidence | Verdict |
|---|---|---|
| Rules 1–5 for every sample identity | there is no sample identity | not applicable |
| Rule 6 (binds at v1.113.0, vendored v1.129.0): every named person from the library; no list of the addon's own | none drawn; `tests/test_sample_names.lua:85` guards it | compliant (anti-pattern #128 clear) |

### preview-mode, *Kept current at every release*

| Count | Finding |
|---|---|
| Coverage | §1.3. Gaps: TS-1, TS-2, TS-3, TS-5, TS-6. Event-driven features without a step each carry their reason above. |
| Currency | No game-content ids anywhere in the preview or the sim. The magnitude is not current for Forever (TS-3). |
| Fidelity | Every field the sim and the preview set is still read: the fill, the text and the strip. Every option still exists. Every control a step reaches still exists. All three scenarios play to their end headless (`tests/test_sim.lua:105`). Two fidelity faults: the sim's fill scale is not the live scale (TS-3), and the sim paints bars the ladder has hidden (TS-2). |
| Release record | No release since the rule commenced, so no `ANALYSIS.md` owes the section yet. The next `/dev-copilot:bump-version` asks Step 1b, and this bundle is its evidence. |

### Neighbors

| Rule | Evidence | Verdict |
|---|---|---|
| slash-commands-§3: the `sim` row in `COMMANDS`, on the host table | `settings/Slash.lua:126-127` | compliant |
| slash-commands-§7: the dispatcher refuses `sim` while disabled; `debug hold`, a live verb, refuses itself by hold | `docs/slash-dispatch.md:98-108`; `tests/test_sim.lua:179`; `tests/test_debughold.lua:236-284` | compliant |
| slash-commands-§8: `lock` / `unlock` echo the stored value | `settings/Slash.lua:104-115` | compliant |
| options-ui-§15: *Lock frame* takes the composer's `lockIsPreview` sentence; *Sim mode* beside it | `settings/General.lua:133-145` | compliant |
| options-ui-§21: the pacing row is *Simulation step delay (seconds)* under *Simulator*, tooltip opening "Paces /at sim:" | `settings/General.lua:391-404` | compliant |
| launcher-§2: *Locked* and *Sim mode* through the addon's own handlers, grayed while disabled | `core/LauncherSetup.lua:153-170`; LAUNCH-3, FOREVER-10 | compliant |
| events-frames-taint-§11: nothing sent under either mode | the addon sends no chat | not applicable |
| localization-§1, §3: sim labels and refusal lines are hardcoded English | the ratified English-only row; the routed keys (`L["SIM: a simulated shield, not live data."]`, the perf line) are in `locales/enUS.lua:69-70`, `:102-103` | compliant (the row's list of routed keys is stale, side finding SF-1) |
| savedvariables: session-only stores | the hold and the panel position are memory only; `state.sim` is a session row | compliant |
| testing-§5: the case inventory and the badge | unchanged by Phase 1 | — |
| testing-§12: a test that cannot fail | `tests/test_sim.lua:116` records the paint call's argument, not what the bar drew | **TS-4** |
| client-quirks-§2 (and forever-quirks-§3): secret values reach widgets untouched; a case fed plain numbers proves nothing | the live paint is compliant (`modules/Display.lua:478-488`); its case uses a hand-rolled stand-in, and a plain max health | **TS-5** |
| documentation-§3: the Documentation map registers a repo-own store | `docs/test-sim/` is new and not registered yet | owed in Phase 2 (doc line in every executed row's ripple) |
| Sim document H8 (library contract, not a standard rule): a `sim` section in the diagnostics dump | `modules/Diagnostics.lua` has none | **TS-6** |
