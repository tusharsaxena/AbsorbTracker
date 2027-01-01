# Test and sim mode re-look 2026-12-30: coverage and standards check

Marks: `U` the unlock preview, `S` a scenario step, `P` a one-shot preview, `K` a headless case only, `M` a smoke
row, `—` not covered, `n/a` cannot apply.

## The matrix

The 49 rows of 2026-12-16 and 2026-12-26 are carried: nothing they cover changed. N1 and N2 (the kept Master
controls tab) are now fully pinned by `tests/test_kepttabs.lua:178`. Three rows are new, the same on both clients.

| # | Row | Coverage | Note |
|---|---|---|---|
| O1 | The step window at a Tool window scale other than 1 | `n/a`, `M:FADE-12`, `M:FADE-14` | The library's window, with no test data in it |
| O2 | A bar turned on, or given another Bar maximum, while a session is paused or on its last step | `—` | **Gap, TS-4.** Not painted until the next step |
| O3 | A running session is marked on screen until it ends | `S`, but **not always** | **Gap, TS-1.** The step window can be closed, and with every bar off nothing is left |

| Totals | Retail | Forever |
|---|---|---|
| Rows | 52 | 52 |
| Drawn by `U`, `P` or `S` | 37 | 37 |
| `K` only, accepted | 6 | 6 |
| `—` or wrong (O2, O3) | 2 | 2 |
| `n/a` | 7 | 7 |

**Event-driven features with no scenario step:** none new. The why-nots of 2026-12-14 stand.

## Standards check (v2.153.1)

| Rule | Status |
|---|---|
| preview-mode, the test-mode bullet's Exception; no state on the lock verbs (anti-pattern #80) | Compliant |
| preview-mode, *Placement outranks a visibility rule out of combat* | Compliant (`modules/Display.lua`, `NS.ShouldShowBar`) |
| preview-mode, *A display fades in and out* (anti-pattern #134) | Compliant |
| preview-mode, *Where the strip sits*, HUD display docked to its unlock anchor (anti-patterns #97, #118) | Compliant |
| preview-mode, *The in-game simulator*: the step panel pinned while no strip is certain to stay | **Not met: TS-1.** The same finding as the audit's AT-102 |
| preview-mode, the simulator: routing, refusals, nothing sent or stored, clean stop, panel on every start (anti-pattern #126), three surfaces (anti-pattern #112), a lock toggle leaves the session alone | Compliant |
| preview-mode, *Sample characters* (anti-pattern #128) and no invented ids | Nothing named, so nothing to breach |
| preview-mode, *Kept current at every release* | Coverage: the release adds nothing the preview draws. Currency: no game content is named. Fidelity: every scenario plays to its end headless; TS-4 is the one state where a bar does not show the step |
| slash-commands-§7: the idle step window survives a disable | **Not met.** The audit's AT-101, already filed as blocking; not counted again here |
| testing-§12, client-quirks-§2 (secrets) | Compliant |
| options-ui-§15, launcher-§2, events-frames-taint-§11, localization, savedvariables, frame-layering | Carried from 2026-12-26; no code they cover changed |
