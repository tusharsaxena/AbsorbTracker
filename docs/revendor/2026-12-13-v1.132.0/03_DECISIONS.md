# 03 Decisions: LibKa0s v1.131.1 -> v1.132.0

Non-interactive (Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/`, item RV-AT): the run's brief has the executor decide adoption, and records declines here. No GitHub issue is filed in this run.

- LK-136 (Perf 19), LK-135 (the Lock frame sentence), kit 75: delivered by the copy (class A). The sentence's byte pin in `tests/test_schema.lua` is re-pinned in the re-vendor commit (01_DELTA, Blockers).
- LK-138 (the sample "you"): **adopt the guard.** The addon draws no player name in test or sim mode, so there is no label to swap; a case in `tests/test_sample_names.lua` runs the unlocked preview and a `/at sim` fight under `T.assertNoRealName`, with a planted-name control proving the check sees the bars' text.
- LK-FP (frame picker): adopted by item AT-6 of this run, not here.
- LK-137 (minimize mark and fold), LK-TABS (muted tab), LK-EUI (EllesmereUI checkbox keys): not applicable, recorded as declined for this release: no titled window, no switchable section behind a tab, no `S.Checkbox` call. Re-check when the addon gains a titled window (LK-137's HUD rollout issue) or a checkbox painted through `S.Checkbox`.
- LibKa0s#135 rows for this addon, fixed in the same run as RV-AT commits: S-1 (General Defaults kept `skin.pickerSeen`), S-3 (the localization-§1 row and `enUS.lua` list every routed key; the sim help key added), S-7 (three test comments stop counting appearance keys).
