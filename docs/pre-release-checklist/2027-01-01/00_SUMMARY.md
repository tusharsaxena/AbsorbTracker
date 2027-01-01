# AbsorbTracker: release checklist, 2027-01-01

- Moment: check. Second run of the day; it replaces the first.
- Standard: v2.154.0 (sibling checkout at origin master e0d5927, clean)
- HEAD: 1333073 on feat/2026-12-30-pre-release (not pushed)
- Last tag: 2.2.0-release (2026-12-26), 69 commits since, plus 8 merges

Verdict: blocked by B4 alone. Its battery holds, but the commit gate was not run at this HEAD: this run was told to run no suite. No question in the attempt file is open.

Proposed version: 2.3.0 (minor). The owner confirms it.

Next: releasing-§4. Run the commit gate of CLAUDE.md at HEAD, then this checklist again with it. If it is green, nothing else found here blocks.

Blockers: 13 passed / 1 blocking (B4, not evaluated) / 1 waived (B11) / 2 owed / 1 n/a. Warnings raised: 3.
