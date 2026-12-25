# Test and sim mode re-look 2026-12-26: fix list

Phase 2a (propose). Nothing here has been executed; Phase 2b waits for the owner's approval.

## Coverage now

The test data needs no regeneration. Since `2.1.0-release` the addon changed only its settings panel
(kept tabs, timing), its diagnostics report (stepped) and its vendored library; no render path, data
set, scenario or step moved, and the data names no game content. TS2's six fixes hold at `f6d0cfe`,
the gate is green on both clients (1295 passed each, luacheck 0/0), and every test and sim smoke row
is signed off. The one gap is depth: the General page's kept Master controls tab, new in this span,
is pinned for "builds nothing" but not for re-reading the *Sim mode* and *Lock frame* boxes, the two
mode switches it carries. 49 rows: 37 drawn by `U`/`P`/`S`, 4 accepted `K`-only, 2 `K`-partial, 0
`—`, 6 `n/a`, the same on both clients.

## The fix list

| ID | Priority | Gap | Cells | Fix kind | Files | Characterization test (red without the fix) | Smoke row owed | Clients | Effort |
|---|---|---|---|---|---|---|---|---|---|
| TS-1 | P3, depth | The kept Master controls tab re-shows the *Sim mode* and *Lock frame* boxes with values the library re-reads; no host case pins that the mode boxes follow a session started or a lock flipped while the tab was kept hidden (`settings/General.lua` `keep = true`, `a7a4984`). A refresher missing from either row would leave a stale tick and only the library's own suite would notice. | N1, N2 | **suite-only** | `tests/test_kepttabs.lua` (161 lines) | *General: a kept Master controls tab re-reads Sim mode and Lock frame on its return*. Show General on Master controls, click to Behavior (Master controls kept), `/at sim start fight` and `NS.SetByPath("locked", false)`, click back: the Sim mode box reads checked and Lock frame unchecked; stop the session and re-lock while away, click back: unchecked / checked. `-- red under: the Sim mode or locked row built without its refresher (a kept body showing its first values)` | none (the box's live tick is SIM-2 and SIM-3, signed off) | both | S |

## Claude's calls

- **No new data set, state word, scenario or step.** Nothing the span changed is drawn by the
  placeholder or a scenario, and the Exception forbids state words on the lock verbs.
- **TS-1 is a case, not a smoke row.** The box's live tick is already checked in game (SIM-2, SIM-3); the
  kept tab only changes when the box is rebuilt.

## Trade-offs

- **One data set against many states / overflow / determinism:** untouched; no data changes.
- **A scenario against a suite case:** a suite case; a settings-panel refresh has no event to step.
- **Per-client:** none; the panel is the same on both.
- **Test churn:** one new case; the README badge and `docs/test-cases.md` move by one.

## Side findings (reported, left alone)

- **SF-B (carried from 2026-12-09, 2026-12-14, 2026-12-16).** `NS.SimStop` stops a stand-down with the
  reason `"preview"` (`modules/Sim.lua`), where the Sim document's H6 asks for `Stop("standDown")`.
  Behavior right, reason word off.
- **SF-C (carried, now closed in practice).** SIM-15's unlock clause could not pass before TS2's TS-2;
  SIM-17 now covers it and is signed off (2026-12-17).
- **SF-D (carried).** The diagnostics report prints a bar's raw `IsShown`, so a bar mid fade-out reads
  `shown=true`; read-only report.

## Upstream items

None.

## Deferred carry-overs

None. No earlier bundle or release answer deferred a row.
