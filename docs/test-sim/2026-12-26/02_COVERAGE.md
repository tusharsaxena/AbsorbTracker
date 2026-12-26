# Test and sim mode re-look 2026-12-26: coverage and standards check

Rows are `01_INVENTORY.md` 1.1; marks as the playbook defines them (`T`, `U`, `S:<scenario>#<step>`,
`P`, `K:<file>:<case>`, `M:<ID>`, `—`, `n/a`).

## The carried matrix

`docs/test-sim/2026-12-16/02_COVERAGE.md` (44 rows: 14 fade rows and the 30 rows of 2026-12-14) is
re-checked against `f6d0cfe`. The span changed no render path, data set or scenario, so every cell
stands, with TS2's fixes applied:

- F4, F5 (a bar the sim alone showed fading out at the stop): now `S:fight#stop` + strip kept,
  `K:test_sim_strip` (*keeps its strip until its fade-out ends*), `M:SIM-16`.
- F8 (lock toggle mid-session): now `S:fight#2` with the session kept, `K:test_sim` (*unlocking and
  re-locking during a session neither stops it nor restarts it*), `M:SIM-17`.
- F1–F3, F7, F11 (fades on the unlock and sim routes): `U`/`S` plus `K:test_fade`, `M:FADE-11`.
- F10 (panel dock during a fade-out): `K:test_sim` (*docks beside a bar that is shown*).

## The span's rows

| # | Row | Retail | Forever | Note |
|---|---|---|---|---|
| N1 | General → Master controls kept across a tab click: **Sim mode** box re-reads after a session starts or stops while the tab is kept hidden | `K` partial: `K:test_kepttabs` (*General: a click back onto a visited tab builds nothing*) asserts no rebuild, not the re-read; `K:test_sim` (*ticking does what /at sim does*) reads the box on a fresh build | same | **gap (depth)**, TS-1 |
| N2 | General → Master controls kept: **Lock frame** box re-reads after `/at lock` / `/at unlock` while the tab is kept hidden | same as N1 | same | **gap (depth)**, TS-1 |
| N3 | Appearance unit picker as a view switch while unlocked (placeholder bars keep painting) | `U` | `U` | the picker changes the panel only; the bars' paint is untouched; `K:test_kepttabs` (*picking a unit visited before re-shows that unit's rows*) |
| N4 | Skin picker show timed (`NS.TimeOpen`) | `P` (eye → unlock preview) | `P` | same handler, wrapped only; `K:test_skin_picker_preview` unchanged |
| N5 | Diagnostics report stepped (`stepReports`), its `sim` section | `n/a` | `n/a` | debug console text, not a display; `K:test_diagnostics` |

## Totals (rows 1–44 carried, N1–N5 new; same on both clients)

| | Retail | Forever |
|---|---|---|
| Rows | 49 | 49 |
| Covered by `U`, `P` or `S` | 37 | 37 |
| `K` only (with or without `M`), accepted | 4 | 4 |
| `K` partial (gap in depth) | 2 (N1, N2) | 2 |
| `—` | 0 | 0 |
| `n/a` | 6 | 6 |

## Event-driven features with no scenario step

None new. The span added no event-driven feature (kept tabs and timing react to clicks in the
settings panel, not to game events).

## Standards check (v2.142.0)

| Rule | Status |
|---|---|
| preview-mode, test-mode Exception (unlock is the preview; no `test` verb; no state on lock verbs, anti-pattern #80) | Compliant, unchanged |
| preview-mode, placement outranks visibility out of combat | Compliant, unchanged (2026-12-09 rows) |
| preview-mode, fade (anti-pattern #134) | Compliant (TS2 TS-1, TS-3) |
| preview-mode, *Where the strip sits* (HUD top edge / beside a shown handle) and one marker per mode | Compliant, unchanged |
| preview-mode, the simulator: Sim major, Compat routing, `seam:Unwrapped()` asserted, refusals, nothing sent, no SavedVariables, clean stop, step panel on every start (anti-pattern #126), three surfaces onto one handler with the Master-controls box (anti-pattern #112), unlocked sessions survive a lock toggle | Compliant; the box's live state under kept tabs is pinned only by the library (TS-1 adds the host case) |
| preview-mode, sample characters rules 1–6 (anti-pattern #128) | n/a: no named person drawn |
| preview-mode, invented-id MUST NOT | Compliant: no id at all |
| preview-mode, *Kept current at every release*: Coverage | Nothing the span adds is drawn by the preview or a scenario; N1/N2 are settings-panel state |
| *Kept current*: Currency | Satisfied (no game content named) |
| *Kept current*: Fidelity | Holds: every field the placeholder and the steps set is still read; no step drives a removed option or control; the four scenarios play to their end headless |
| options-ui-§15 Master controls (*Lock frame*, *Sim mode*, no *Test mode* under the Exception) | Compliant |
| launcher-§2 (*Locked*, *Sim mode* entries through the one handler) | Compliant, unchanged |
| slash-commands (sim verb rows, stood-down refusal) | Compliant, unchanged |
| events-frames-taint-§11, savedvariables, localization | Compliant, unchanged |
| testing (a case that cannot fail) | N1/N2: the General kept-tab case cannot catch a stale Sim mode or Lock frame box (TS-1) |
