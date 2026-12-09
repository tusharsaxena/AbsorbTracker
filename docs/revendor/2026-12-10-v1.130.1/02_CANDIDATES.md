# Candidates: LibKa0s v1.130.0 -> v1.130.1

Sources, in order: `git -C ../LibKa0s log --oneline v1.130.0..v1.130.1` (3 commits: `67f4cb8f`, `8fbfb952`, `0fb3ee3e`), the v1.130.1 `CHANGELOG.md` block (`CHANGELOG.md:13-29` at the tag), and the `Since` markers of every major whose minor moved. No minor moved (01_DELTA 3c), so no `docs/api/<Major>/` document changes in this range. The only API document added is `docs/api/testkit/version-74-docs.md`, and it states "no public member moves" (`docs/api/testkit/version-74-docs.md:19-21`).

No 3g blocker (01_DELTA 3g: none).

## Class A: delivered on the copy, not offered

| Item | What reached the addon | Evidence |
|---|---|---|
| KC-AT-1, kit revision 74 | `run-automated-tests.sh`'s perf suite counts and tables a scenario row wider than five columns when every field after the iteration count is a number; a five-column table renders byte for byte as before. This addon prints five columns (`tests/perf.lua:369`), so its next automated-tests record reads as the last one did. Nothing to change, nothing to re-pin (no suite pins `KIT_VERSION`). | `CHANGELOG.md:19-23` at the tag; `docs/api/testkit/version-74-docs.md:23-30` |

## Class B: host change required

None. v1.130.1 adds no descriptor field, public surface, row type or seam (`CHANGELOG.md:17` at the tag: "No payload file changes, no major is new").

## Class C: whole-module adoption

None new. No major is added in this range, and no major's premise moved: the unconsumed majors (Callout, Charts, Compat, Export, Feed, ForeverDB, Glow, IconBrowser, Item, Pool, Recipes, Role, Toast, Tooltip, Verdict, WaypointArrow and the rest absent from 01_DELTA 3e) carry exactly the bytes they carried at v1.130.0. Settled, not re-offered.
