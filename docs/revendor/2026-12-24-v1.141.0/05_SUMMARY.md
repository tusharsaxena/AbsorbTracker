# Summary: LibKa0s v1.140.1 -> v1.141.0

- **Tag:** v1.140.1 -> v1.141.0 (pushed tag, commit `93ce128f`), base from the CLAUDE.md provenance line; kit
  revision 81 unchanged. Moved upstream: ForeverDB 10 -> 11 and the new ForeverDBSpots 1, both Forever-only and
  pruned here. Every file `LibKa0s.xml` loads is unchanged. No cross-major skew, no span bundle, no base correction.
- **Diffs:** after the whole copy, content diffs of both payloads against the tag were empty; the prune then removed
  362 undeclared icon and sound files and the 8 Forever files (ForeverDB.lua, ForeverDBCreatures.lua,
  ForeverDBLoad.lua, ForeverDBSpots.lua, GatherNodes.lua, LibKa0sForever.xml, Recipes.lua, RecipesForever.lua). The
  working tree under `libs/` and `tests/_kit/` ends byte-identical to the previous commit.
- **Declarations:** `LibKa0s icons:` and `LibKa0s forever: no.` kept as they stand; `AbsorbTracker.toc` names no
  `LibKa0sForever.xml` (kept). No README credit change, no dead stub mirror, no provenance split, no refresh file.
- **Delivered free (class A):** nothing. **Blockers:** none.
- **Adopted / declined:** none. ForeverDB `IsToy` is settled by `forever: no`; no issue filed.
- **Gate (all through `ka0s-bounded`):** `lua tests/run.lua` 1295 passed / 0 failed / 1 skipped (1296) on the
  default client and with `KA0S_KIT_CLIENT=forever`, and the same with `--jobs auto` (16 shards) under both;
  `luacheck .` 0 warnings / 0 errors in 103 files; `lua tests/perf.lua` exit 0, 42 budget checks, 0 over; largest
  non-vendored Lua file 1,184 lines. Test count unchanged, so `docs/test-cases.md` and the README badge stay in step.
