# AbsorbTracker: pre-release check, 2026-12-26

- Standard: v2.142.0 (sibling checkout at origin master 10ff37b, clean; `curl` not needed)
- HEAD: 334c030 on master (1 ahead of origin/master: the B13 doc-drift commit; 0 behind)
- Last tag: 2.1.0-release (2026-12-17), 37 commits since
- Run as `/dev-copilot:bump-version` Step 0b with `interface=120107` (owner-confirmed); B4 owed to Step 2, B12 to Step 4, B15 to Step 1b, B14 after the bump

Verdict: ready (B4 bump half, B12, B14, B15 owed)

Proposed version: 2.1.1 (patch, set by 15e6dc8 "TS3-1: a kept Master controls tab re-reads Sim mode and Lock frame on its return", ad117d6 "IR-R-AbsorbTracker: #154: the diagnostics report fills the console a step a frame", a7a4984 "PL-R-AbsorbTracker: X-1 (rows 1-3): kept tabs on General and Appearance, the unit picker a view switch"); the helper's minor (ee5c8b2, a README restructure) lowered to patch, see 03_VERSION.md. The owner confirms it (go-ahead given, 2026-12-26).

Next: releasing-§4 step 4: `/dev-copilot:bump-version 2.1.1`

Blockers: 10 passed / 0 blocking / 4 owed / 2 n/a / 0 not evaluated. Warnings raised: 2.
