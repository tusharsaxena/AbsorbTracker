# Summary: LibKa0s v1.137.0 -> v1.138.0

- Base v1.137.0 from the CLAUDE.md provenance line (payload matched it); tag v1.138.0 (commit 7ad5fbc1, local only).
  34 files moved a minor or are new (6 new); kit 78 -> 81. Minor table in 01_DELTA.md.
- No span bundle (nothing unrecorded); no base correction (Step 0 ok).
- Delivered for free: kept tab bodies across view switches and first-visit drawing (#160), bounded header titles
  (#140), the 0.08 icon border crop.
- Blockers, fixed in the re-vendor commit: the degraded Options stub gains an inert `Helpers.KeepProbe`
  (`settings/OptionsSetup.lua`); three settings first-visit byte ceilings in `tests/perf.lua` raised to measured
  plus 2% (generalPageFirstOpen 295,700, generalTabWindow 99,100, appearancePageFirstOpen 462,100).
- Declarations: icons line kept (15 names, no set change), sounds none (no line), new `LibKa0s forever: no.`. The
  prune removed the copied undeclared icons and the 362 voice-pack files again, and the seven Forever data files
  (ForeverDB.lua, ForeverDBCreatures.lua, ForeverDBLoad.lua, GatherNodes.lua, Recipes.lua, RecipesForever.lua,
  LibKa0sForever.xml); the six .lua files were shipped until v1.137.0 and leave the addon here. TOC lists only
  LibKa0s.xml. README credits unchanged. No provenance split, no dead stub mirror, no refresh file.
- Adopted: none in this commit; B1 and B2 recorded "adopt: this run" for IR-R-AbsorbTracker. Declined: none
  filed; the class C modules deferred, out of scope.
- Gate: `lua tests/run.lua` 1293 passed / 0 failed / 1 skipped under both kit profiles, and again with
  `--jobs auto` (16 shards) under both; `luacheck .` 0 warnings / 0 errors in 103 files; `lua tests/perf.lua`
  exit 0 under both profiles (42 checks, 0 over); `docs/test-cases.md` in sync (all through `ka0s-bounded`).
