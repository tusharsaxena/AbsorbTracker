# Test and sim mode re-look 2026-12-31: coverage and standards check

Marks: `U` the unlock preview, `S` a scenario step, `P` a one-shot preview, `K` a headless case only, `M` a smoke
row, `—` not covered, `n/a` cannot apply.

## The matrix

The 52 rows of 2026-12-30 are carried, with O2 and O3 now covered. Three rows are new, the same on both clients.

| # | Row | Coverage | Note |
|---|---|---|---|
| O2 | A bar turned on, or given another Bar maximum, mid-session | `S:*`, `M:SIM-18` | Covered since `f279faf` |
| O3 | A running session is marked on screen until it ends | `S:*`, `M:SIM-3` | Covered since `430c007` |
| Q1 | The step window's words after Bar maximum changes while it is open | `S:*`, **but wrong** | **Gap, TS-1.** The steps kept saying *of your health* beside a bar painted against a Custom value |
| Q2 | A linked bar moved from the settings page while previewed or simulated | `U`, `S:*`, `M:LOOK-24` | Its place applies live, as an unlinked bar's does |
| Q3 | The idle step window when the addon stands down | `K:tests/test_disabled.lua:258`, `M:STATE-7` | Accepted: a stood-down addon previews nothing |

| Totals, per client | Before this run | After |
|---|---|---|
| Rows | 55 | 55 |
| Drawn by `U`, `P` or `S`, and correct | 40 | 41 |
| `K` only, accepted | 7 | 7 |
| `—` or wrong | 1 (Q1) | 0 |
| `n/a` | 7 | 7 |

**Event-driven features with no scenario step:** none new. The why-nots of 2026-12-14 stand.

## Standards check (v2.153.1)

| Rule | Status |
|---|---|
| preview-mode, *The in-game simulator*: the step panel pinned while no strip is certain to stay | **Met now** (`close = "session"`) |
| slash-commands-§7: the idle step window goes with a disable | **Met now** (AT-101) |
| preview-mode, *Kept current at every release* | Coverage: nothing new to draw. Currency: no game content is named. Fidelity: every scenario plays to its end headless; TS-1 was the one wrong label |
| preview-mode, the Exception, *Where the strip sits*, the simulator's refusals, clean stop and three surfaces, *Sample characters*, no invented ids | Compliant; no code they cover changed |
| Neighbor sections | Carried from 2026-12-30 |
