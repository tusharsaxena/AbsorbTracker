# Decisions

No owner is present. The run lead's rulings decide (Ka0sAddonsCommonTasks `docs/2026-12-09-ADDON_POLISH/`, P4 re-vendor follow-up): adopt every candidate `GAPS.md` names for AbsorbTracker in a consumer list, plus any whose value clearly beats its cost; decline the rest with a reason here. This run makes no GitHub writes: a decline worth tracking is a row in `plan-data/side-findings/AbsorbTracker.md`, never an issue.

| # | Candidate | Decision | Why | Recorded |
|---|---|---|---|---|
| B1 | `O.RefuseInCombat` on Reset all settings (LG-07, G-37) | **adopt** | Named for AbsorbTracker (G-37 sweep); a live defect: the confirmation can be accepted mid-pull, past the page lock. | `892b6d2` |
| B2 | What Reset all settings does to the preview, pinned (G-11) | **adopt** | Named for AbsorbTracker (G-11); the analog of the Test mode case for an unlock-is-preview host. The reset returns the lock to its shipped default, unlocked, so it starts the preview; pinned as is, the question filed. | `2dbc918`; side-findings row S-6 |
| B3 | `docs/settings-rework/` in the Documentation map (LG-13, G-23) | **adopt** | Named for AbsorbTracker (G-23). | `cbcc43c` |
| B4 | `O.PageHeader{ layout = "Flow" }` for the Unit block (LG-06, G-36) | **adopt** | Named for AbsorbTracker (G-36), and the check found the same hand-built bridge. | `82a18ea` |
| B5 | Drop the runner's secret threading (LG-12) | **adopt** | One redundant line; value beats a near-zero cost. | `68ba5eb` |
| B6 | `d.panel.close = "session"` (LG-02) | **not now** | Not needed: the bars carry the session's docked strip, and the panel is closable today. Not worth tracking. | none |
| B7 | Composer `needs` (LG-04) | **never** (structural) | No composed group sits under a feature switch here. Not worth tracking. | none |
| B8 | `O.Section` `parent` (LG-08) | **never** (structural) | No bespoke editor. Not worth tracking. | none |
| G-06 | Note the §7/§16 tension resolved by v2.129.0 | **out of scope** | Its target, `docs/settings-rework/2026-12-09/02_PROPOSAL.md`, is a frozen bundle. | side-findings row S-5 |
