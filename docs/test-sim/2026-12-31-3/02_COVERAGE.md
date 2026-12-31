# Test and sim mode re-look 2026-12-31, third run: coverage and standards check

Marks: `U` the unlock preview, `S` a scenario step, `P` a one-shot preview, `K` a headless case only, `M` a smoke
row, `—` not covered, `n/a` cannot apply.

## The matrix

The 55 rows of `docs/test-sim/2026-12-31/02_COVERAGE.md` are carried, with the marks the second run gave Q1 and Q2.
No row is new, and none changed its mark.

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
| preview-mode, the rest, and its neighbor sections | Compliant, carried: neither the standard nor the code they cover changed |
