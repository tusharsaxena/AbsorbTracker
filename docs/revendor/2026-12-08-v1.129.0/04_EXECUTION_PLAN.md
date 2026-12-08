# 04 Execution plan

Each adoption: characterization test first and seen red, then the code, then `ka0s-bounded luacheck .` 0/0 and `ka0s-bounded lua tests/run.lua` green under the Retail and `KA0S_KIT_CLIENT=forever` profiles, then its own commit.

## B1, ABT-6: Slash `isPerfHeld`

- Files: `settings/Slash.lua` (descriptor field `isPerfHeld = function() return NS.lifecycle:IsHeld(NS.HOLD_PERF) end`), `tests/test_disabled.lua`.
- Test first: *disabled 7: under the perf hold alone a feature verb answers the perf line and writes nothing*. Takes the perf hold alone (`NS.Perf.Suspend`), dispatches `/at lock`, asserts one line whose body is `PERF_HELD_LINE` (`T.assertLibraryConstant`), no SavedVariables write and the bars still unlocked; then both holds, the disabled line. Seen red: `/at lock` ran and printed `locked = true`.
- Docs: `docs/slash-dispatch.md` descriptor table, `docs/ARCHITECTURE.md` refusal paragraph, `docs/module-map.md`; smoke DIAG-56; `docs/test-cases.md` and the badge.

## B2, ABT-13: Sim `panel.onShown`

- Files: `modules/Sim.lua` (add `onShown`, delete `Host.PANEL_NAME`, `Host.HookPanel`, the `ShowPanel` wrapper and the degraded stub's now-unreached `ShowPanel`), `tests/test_sim.lua`, `tests/test_disabled.lua`, `tests/test_surface_parity.lua`, `tests/run.lua`, `tests/test_sim_start_panel.lua`.
- Tests first: the instance's `ShowPanel` is defined in the library's `SimPanel.lua` and the host publishes no `PANEL_NAME` or `HookPanel`; every `ShowPanel` and `HidePanel` refreshes the page exactly once, a show of a shown window none; the window's own hide and show (the close mark, Escape) refresh once each. Seen red under the wrapper (it refreshed on the first show only and was defined in `modules/Sim.lua`).
- Docs: `docs/module-map.md`, `docs/settings-panel.md`; smoke re-run of SIM-2 and SIM-3; `docs/test-cases.md` and the badge.
