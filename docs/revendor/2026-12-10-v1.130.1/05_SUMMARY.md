# Summary: LibKa0s v1.130.0 -> v1.130.1

- **Tag moved** v1.130.0 -> v1.130.1, base taken from the `CLAUDE.md` provenance line (3a), kit revision 73 -> 74. **No LibStub minor moved**: all 113 files in the tag's `LibKa0s.xml` keep their v1.130.0 constants (01_DELTA 3c). No file added or removed, no floor raised, no skew. Under `libs/LibKa0s/` the copy changed no byte; under `tests/_kit/` it changed `README.md`, `framework.lua` and `run-automated-tests.sh`.
- **Span bundle:** none (3h printed nothing). **Base correction:** none (this addon's Step 0 row reads `ok`; the rows for AuraMaster, CombatTrail, DropWatcher, MultiMeters and PanelMaster were in-flight v1.130.1 re-vendors in those repos at the time of the read).
- **Delivered for free (class A):** kit revision 74's perf row reader (KC-AT-1): rows wider than five columns now count. This addon's `tests/perf.lua:369` prints five columns, so its automated-test record is unchanged.
- **Contract blocker:** none.
- **Icons:** the `LibKa0s icons:` line kept unchanged (13 names). The prune (the tag's `tools/prune-icons.lua`) kept 16 icon files and removed 5826 (the 5842 the extract carries, less those 16), and removed all 362 voice-pack files (no `LibKa0s sounds:` line, so none). So the net tree under `media/` is unchanged from v1.130.0. No provenance split. README credits unchanged (the same sets ship). No dead stub mirror. No README provenance line to remove.
- **Refresh file:** none (the tag is pushed and new to this addon).
- **Adopted:** nothing. There was no candidate (02_CANDIDATES: no class B or C).
- **Declined:** nothing. No issue was filed, and this run makes no GitHub writes in any case.
- **Skipped or unreached:** none.
- **Gates** (each through `~/.claude/dev-copilot/bin/ka0s-bounded`, before the commit): `luacheck .` 0 warnings / 0 errors in 93 files (the checked set includes `core/`, `modules/` and `settings/`); `lua tests/run.lua` and `KA0S_KIT_CLIENT=forever lua tests/run.lua` both 1183 passed, 0 failed, 1 skipped (1184 total), the same count as at v1.130.0, so `docs/test-cases.md` and the README badge stay at 1183. Both vendor-sync cases pass (`libs/LibKa0s is the LibKa0s release CLAUDE.md says this addon bundles`, `tests/_kit is the test kit that shipped with that release`). Largest authored Lua file 1109 lines (`tests/test_schema.lua`), under the 1500-line cap.
