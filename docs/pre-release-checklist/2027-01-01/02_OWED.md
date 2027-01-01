# AbsorbTracker: owed before the release, 2027-01-01

## A command

- B4: the commit gate of CLAUDE.md, run at HEAD on both clients with `luacheck`, then `/dev-copilot:wow-release-checklist commit` with its result. This run was told to run no suite. The battery itself holds.
- W3: `/dev-copilot:wow-screenshot-showcase`, if the owner wants new captures.

## The owner, a decision

- The version, 2.3.0, and its notes (03_VERSION.md).
- Warnings to read:
  - W1: 37 older smoke checks still have a blank Result in docs/smoke-tests.md (ids and lines in 01_CHECKLIST.md). They do not block. 1333073 recorded the owner's word on the checks since the tag and on REL-LOAD-1 only; if it covers these too, they are still to be recorded.
  - W2: one open enhancement, #34.
  - W3: the settings pages changed since the screenshots.

No question in the attempt file is open. B11 is waived by the owner (2027-01-01).

## The bump

- B12: `/dev-copilot:bump-version 2.3.0`, when the record reads ready.

## After the bump is merged and pushed

- B14: `/dev-copilot:wow-update-curseforge-project apply` (releasing-§4), then this checklist again with `after-bump`.
