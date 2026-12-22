# Summary: LibKa0s v1.139.0 -> v1.139.1

- **Tag:** v1.139.0 -> v1.139.1 (local tag, commit `b3686ebf`), base from the CLAUDE.md provenance line; kit
  revision 81 unchanged. One file moved: WidgetsSearchBox 1 -> 2. No cross-major skew, no span bundle, no base
  correction.
- **Declarations:** `LibKa0s icons:` (15 names), no `LibKa0s sounds:` line, and `LibKa0s forever: no.` kept. The prune removed what the copy brought back (the 362 voice-pack files and the seven Forever data files, undeclared
  icons). No README credit change, no dead stub mirror, no provenance split, no refresh file.
- **Delivered free (class A):** the search box's re-fire loop is gone (FU-LK-SBLOOP). Absorb Tracker draws no search box, so nothing visible changes here; the copy keeps the payload at the tag.
- **Blockers:** none.
- **Adopted / declined:** none; no issue filed.
- **Gate (clients: Retail · Forever):** `lua tests/run.lua` 1295 passed / 0 failed / 1 skipped (1296) on the default client and with `KA0S_KIT_CLIENT=forever`; `luacheck .` 0 warnings / 0 errors in 103 files; `lua tests/perf.lua` exit 0 (42 checks, 0 over); largest non-vendored file 1,184 lines (all through `ka0s-bounded`).
