# AbsorbTracker: release checklist, 2026-12-31

- Moment: check
- Standard: v2.153.1 (sibling checkout at origin master 2a41941, clean)
- HEAD: 450301d on feat/2026-12-30-pre-release (not pushed)
- Last tag: 2.2.0-release (2026-12-26), 17 commits since, plus 8 merges

Verdict: blocked by B4, B7, B8, B13, B15, B16, B17, B18, and by 29 open questions that change files (7 of them block the release)

Open questions that block: `AT-100`; `AT-101`; `DEBUG:unsafe:modules/Attach.lua:NoteResolve`; `DEBUG:unsafe:core/AbsorbTracker.lua:noteRejected`; `DEBUG:missing:core/Database.lua:RunMigrations`; `DEBUG:missing:core/Database.lua:InitDB:OnProfileDeleted`; `SIM:2026-12-30:TS-1`. The other 22 are named in 02_OWED.md.

Proposed version: 2.3.0 (minor). The owner confirms it.

Next: releasing-§4 step 2. The owner answers the questions and runs the in-game rows in 02_OWED.md, then `/dev-copilot:wow-pre-release AbsorbTracker` runs again.

Blockers: 6 passed / 8 blocking / 2 owed / 2 n/a / 0 not evaluated. Warnings raised: 5.
