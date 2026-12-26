# AbsorbTracker: owed before the release, 2026-12-26

## The owner, a decision

- Version 2.1.1 (patch), confirmed by the owner's go-ahead of 2026-12-26.
- W1: 39 older smoke checks not cleared (01_CHECKLIST.md lists them).
- W2: enhancement #34 open.

## The bump

- releasing-§2.B4 (the battery half), B12 and B15: `/dev-copilot:bump-version 2.1.1`.

## After the bump is merged and pushed

- releasing-§2.B14: `/dev-copilot:wow-update-curseforge-project apply` once the bump commit is on master and pushed (releasing-§4 step 6), then a re-run of `/dev-copilot:wow-pre-release-check commit`.
