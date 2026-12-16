# Test and sim mode re-look 2026-12-16: coverage and the standards check

Marks as the playbook defines them: `T` test mode, `U` the unlock preview, `S:<scenario>#<step>` a
scenario step, `P` a one-shot preview, `K:<file>:<line>` a headless case only, `M:<ID>` a smoke row,
`—` not covered, `n/a` cannot apply. `S:*` means every scenario (`fight`, `drain`, `refresh`,
`healabsorb`). There is no `T` column: the addon has no test mode of its own (preview-mode's
*Exception*). The Retail and Forever columns are identical for every row (nothing is gated per client;
the fader is the library's on both), so one column pair stands for both and the totals are given per
client.

## The fade (new since the last re-look)

| ID | Row | U (unlock) | S (sim) | K | M | Gap |
|---|---|---|---|---|---|---|
| F1 | A bar the ladder hid fades **in** when unlocking shows it, with its placeholder | U | n/a | — (`tests/test_fade.lua` holds the bars locked) | — | TS-3, TS-4 |
| F2 | Those bars fade **out** when re-locking hides them (the placeholder unmarked is the Exception's carve-out) | U | n/a | — | — | TS-3, TS-4 |
| F3 | A bar the sim alone shows fades **in** at the start, its cyan strip riding the fade | n/a | S:*#prepare | — (`tests/test_sim.lua:542` reads the end state, fades instant) | — (SIM-10 predates the fade) | TS-3, TS-5 |
| F4 | A bar the sim alone showed fades **out** at the stop, **marked while it still draws sim data** | n/a | S:*#stop draws it **unmarked**: the strip hides at once, the bar keeps the last step's value through the fade-out | — | — | **TS-1 (P1)** |
| F5 | The same at combat start (the sim's combat stop) | n/a | S:*#stop via SIM-9, **unmarked** as F4 | `K:tests/test_sim.lua:505` (end state only) | M:SIM-9 (predates the fade) | **TS-1 (P1)** |
| F6 | A step painted during a fade-in leaves the ramp alone | n/a | S:*#1 (`paintHold` sets no alpha) | `K:tests/test_fade.lua:154` (live repaint) | M:FADE-7 (live) | covered |
| F7 | The placeholder painted during a fade-in leaves the ramp alone | U (`modules/Display.lua:133`) | n/a | — | — | TS-3 (one clause) |
| F8 | Unlocking or re-locking **during a session** neither stops it nor restarts it | — (unlock **stops** the session) | — (re-lock **stops** it) | — | SIM-15 asserts "the sim keeps running", contradicted by the code | **TS-2 (P1)** |
| F9 | The step panel fades in and out (the library's) | n/a | S | library suite | M:FADE-8 | covered |
| F10 | The step panel docks beside a bar that is shown, not one mid fade-out | n/a | S (raw `IsShown`, `modules/Sim.lua:191`) | — | — | TS-6 |
| F11 | Fade off, or 0 s, under the unlock and the sim: at once | U | S | `K:tests/test_fade.lua:206` (enable route only) | M:FADE-5, FADE-6 (live only) | TS-3, TS-4 |
| F12 | The resting alpha under the preview is the bar's opacity | U | S | `K:tests/test_fade.lua:225` | M:FADE-2 (live) | covered |
| F13 | The Window tab's rows | n/a (a settings page, not a display) | n/a | `K:tests/test_fade.lua:65` | M:FADE-1 | n/a |
| F14 | The library's console, copy window and perf panel fade | n/a (library windows, no test data) | n/a | `K:tests/test_fade.lua:125` | M:FADE-6, FADE-8 | n/a |

**Event-driven features with no scenario step.** E12 (a bar fades on a show or hide) is reached by
every scenario's prepare and stop, so it needs no step of its own. E13 (a paint mid-fade) is reached
by the first step of every scenario. Neither asks for a new scenario.

## The 2026-12-14 rows today

The 30 focus rows of `docs/test-sim/2026-12-14/02_COVERAGE.md` were re-read against today's code. Every
`—` that bundle raised was closed by TS-1 to TS-9 and stays closed: the sim paints each kind its own
track (`Host.TrackFor`, `modules/Sim.lua:220-223`), `healabsorb` plays and refuses as designed
(`modules/Sim.lua:61`, `:163-179`), the strip and the placeholder name their kind (`modules/Bar.lua:229-231`;
`modules/Display.lua` `PLACEHOLDER_TEXT`), the secret heal-absorb case is in place, and SIM-12 to
SIM-15 and BAR-32 and BAR-33 carry owner marks. Fidelity holds: no field the data feeds has lost its
reader, no option a step sets was removed, and every scenario plays to its end headless
(`tests/test_sim.lua`, `tests/test_bar_max.lua`). Its four accepted `K`-only rows (combat-only or
seam-bound) and three `n/a` rows stand with their reasons.

## Totals

Rows: the 14 fade rows above, plus the 30 rows of 2026-12-14. Per client (Retail and Forever alike):

| | Fade rows | 2026-12-14 rows | All |
|---|---|---|---|
| Covered by `U`, `P` or `S`, and correct | 8 (F1, F2, F3, F6, F7, F9, F11, F12) | 23 | 31 |
| Drawn by `U`/`S` but **wrong** (unmarked or stopping) | 3 (F4, F5, F8) | 0 | 3 |
| Drawn but **untested** (no `K` and no `M` on that route) | F1, F2, F3, F7, F10, F11 (counted above) | 0 | — |
| `K` only (with or without `M`) | 0 | 4 (accepted) | 4 |
| `—` | 1 (F10's dock choice) | 0 | 1 |
| `n/a` | 2 (F13, F14) | 3 | 5 |

## The standards check

Cited against standard v2.134.0 as fetched. preview-mode has no numbered subsections, so its rules
are cited by heading.

| Rule | Where | Verdict |
|---|---|---|
| preview-mode, *Preview / test mode*, the test-mode bullet's **Exception** (unlocking is the preview; no `test` verb, no Test mode row; lock verbs take no state, anti-pattern #80) | `settings/General.lua:20`, `:59`; `modules/Display.lua:438` | Compliant (unchanged) |
| preview-mode, *Placement outranks a visibility rule out of combat* | `modules/Display.lua:436-439` | Compliant (unchanged) |
| preview-mode, **A display fades in and out** (MUST from the re-vendor of `LibKa0s v1.134.0`): every show and hide, a test or sim mode and an unlock included, through the fader; a toggle reads the logical state | `modules/Display.lua:500` is the one route for the unlock, the sim and live alike | Compliant in code. **Not pinned** for the unlock and sim routes (TS-3). `Host.PanelAnchor`'s raw `IsShown` is a dock choice, not a toggle, so not a breach; TS-6 tidies it |
| standalone-windows, *Fading in and out*: parts of a display do not fade (C8); a display with an opacity setting states its resting alpha; every show of a routed frame through the fader | `modules/Bar.lua:243-252` (strip, plain `SetShown`, a part); `:490` (`alpha` spec); no bare `Show`/`Hide` on a bar after `:482` | Compliant |
| anti-pattern #134 | as above, and the Window tab (`settings/General.lua:445-449`), `W.RegisterFade` (`modules/Display.lua:46-48`) | Not present |
| preview-mode, *Where the strip sits* and *In a simulation the step panel stays*; the simulator bullet "every window and every HUD display drawing simulated data also carries the strip's simulation flavor" (anti-pattern #97) | `modules/Sim.lua:310` hides every strip before the bars' fade-out begins | **Finding: TS-1.** A bar the sim alone showed draws the last step's simulated value for the whole fade-out (0.2 s by default, up to 1 s) with no strip. The step panel is still up, but the bar itself is a HUD display drawing simulated data |
| preview-mode, *The in-game simulator*, the refusal bullet: "In a host that lets a session run while unlocked, unlocking or re-locking during a session neither stops it nor restarts it" (v2.131.1); a host that cannot give way refuses while unlocked and its spec says so | The host lets a session start unlocked (`Host.Refusal`, `modules/Sim.lua:153-173`, citing v2.129.0), but the lock row's `onChange` stops it (`settings/General.lua:263` → `modules/Display.lua:152` → `modules/Sim.lua:247`) | **Finding: TS-2.** Neither shape the rule allows: it starts unlocked, then a lock toggle stops it. `docs/scope.md:15` names neither behavior |
| preview-mode, the simulator's refusals (stood down, combat, instance, group; no explicit test mode to refuse under the Exception) | `modules/Sim.lua:163-173` | Compliant (unchanged) |
| preview-mode, *MUST NOT* send, act on a real player or write SavedVariables; a clean stop | empty seam, `deliver` answers 0, session-only hold; `NS.Sim:OnStop` | Compliant (unchanged) |
| preview-mode, the step panel on every start (anti-pattern #126) | the library's start, Sim minor 9 | Compliant |
| preview-mode, three surfaces onto one handler and the Master-controls *Sim mode* box (anti-pattern #112) | `core/LauncherSetup.lua:167-168`, `settings/General.lua:20` | Compliant |
| preview-mode, host members off the library instance; `seam:Unwrapped()` asserted empty | `NS.SimHost`; `tests/test_sim.lua:72` | Compliant |
| preview-mode, *Sample characters*, rules 1 to 6 (anti-pattern #128) | no named person anywhere | Compliant (vacuous) |
| preview-mode, *MUST NOT hand an invented game-content id to the client* | no id in the preview or the sim | Compliant (vacuous) |
| preview-mode, *Kept current at every release*: Coverage, Currency, Fidelity | this bundle | Coverage: the fade is drawn by the unlock and every scenario, gaps TS-1 to TS-6. Currency: vacuous. Fidelity: holds (no dead field, removed option or vanished control) |
| options-ui-§15, §24 (the Window tab; *Lock frame*'s words, v2.134.0) | `settings/General.lua` | Compliant for test/sim purposes (the Window tab is FADE-1's) |
| options-ui-§21, *Shared family names* (the Simulator row) | General > Behavior > Simulator | Compliant (unchanged) |
| launcher-§2 (*Locked* and *Sim mode* entries, grayed while disabled) | `core/LauncherSetup.lua:160-168` | Compliant (unchanged) |
| slash-commands-§7 (the stood-down refusals, by hold) | `Host.Refusal` → `NS.RefusalLine` | Compliant (unchanged) |
| events-frames-taint-§11 (sends under either mode) | nothing sent | Compliant (vacuous) |
| localization: new labels through the locale table | the 2026-12-14 strip line is routed (`locales/enUS.lua`); TS-2 and TS-1 add no player-facing string; the `localization-§1` English-only row covers the sim's hardcoded lines | Compliant |
| savedvariables: session-only stores | the hold, `Host.showing`, `Host.scale` are module state | Compliant |
| frame-layering-§2 (the strip in the chrome band) | the library's docking | Compliant |
| standalone-windows, *Locking* and anti-pattern #135 (grips on locked windows, v2.134.0) | no addon window resizes; every grip is library-built | n/a |
| preview-mode, the minimized window's fold marker (`W.Fold`, `LibKa0s v1.134.0`) | the addon has no window that folds | n/a |
| testing, a test that cannot fail | `tests/test_fade.lua` pins the enable route only; nothing pins the unlock or sim routes through the fader (TS-3) | P3 depth |
| automated-tests-§5, documentation | the re-look lives here; `docs/test-sim/` is registered once in `docs/ARCHITECTURE.md`'s Documentation map | Compliant |
