# Test and sim mode re-look 2026-12-31, second run: coverage and standards check

Marks: `U` the unlock preview, `S` a scenario step, `P` a one-shot preview, `K` a headless case only, `M` a smoke
row, `—` not covered, `n/a` cannot apply.

## The matrix

The 55 rows of `docs/test-sim/2026-12-31/02_COVERAGE.md` are carried. Q1, its one gap, was fixed in that run. No row is
new, and none changed its mark.

| # | Row | Coverage | Note |
|---|---|---|---|
| Q1 | The step window's words after Bar maximum changes while it is open | `S:*`, `M:SIM-19` | Covered since `0a595ba` |
| Q2 | A linked bar moved from the settings page while previewed or simulated | `U`, `S:*`, `M:LOOK-24` | Unchanged by the plain Attach box |

| Totals, per client | This run |
|---|---|
| Rows | 55 |
| Drawn by `U`, `P` or `S`, and correct | 41 |
| `K` only, accepted | 7 |
| `—` or wrong | 0 |
| `n/a` | 7 |

**Event-driven features with no scenario step:** none new. The why-nots of 2026-12-14 stand.

## Standards check (v2.154.0)

| Rule | Status |
|---|---|
| preview-mode, *Kept current at every release* | Coverage: nothing new to draw. Currency: no game content is named. Fidelity: the headless cases for all four scenarios pass on both clients |
| preview-mode, the rest | Compliant, carried: neither the section nor the code it covers changed |
| standalone-windows, *Typed text is saved on Enter or Save*, options-ui-§36, anti-pattern #151 (new in v2.154.0) | No preview or sim surface has a text box |
| Neighbor sections | Carried from 2026-12-30; their other changes since are counts and version stamps |
