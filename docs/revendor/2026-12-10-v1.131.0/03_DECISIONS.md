# 03 Decisions: LibKa0s v1.130.1 -> v1.131.0

Non-interactive (Ka0sAddonsCommonTasks `docs/2026-12-10-PERF_FINDINGS_REMEDIATION/`, item PF-RV-AT): the run's brief adopts only PF-LK-01, -02 and -04 and records every other candidate as declined here. No GitHub issue is filed in this run.

- PF-LK-01 (Perf 18): delivered by the copy (class A). Nothing to adopt.
- PF-LK-04 (skin picker close default): delivered by the copy (class A); a characterization case was added to `tests/test_skin_picker.lua` to pin that a new profile closed with no choice keeps `Skin:DefaultSkin()` worn and stored, under both kit profiles.
- PF-LK-02 (TooltipBlock `perfParent`): not applicable, no tooltip block.
- Other candidates: none in this range, so nothing is declined.
