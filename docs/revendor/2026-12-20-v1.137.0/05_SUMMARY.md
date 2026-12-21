# Summary: LibKa0s v1.135.0 -> v1.137.0

- Base v1.135.0 from the CLAUDE.md provenance line (payload matched it); tag v1.137.0 (commit 3a37d229, local only). 23 files moved a minor, 7 new, one new major (Stepper); kit 76 -> 78. Minor table in 01_DELTA.md.
- No span bundle (nothing unrecorded); no base correction.
- Delivered for free: skin picker first-open warm, shown-frames-only repaint, stepped font preload, hidden-page refresh semantics, ForeverDB/Verdict fixes.
- Blockers, fixed in the re-vendor commit: kit 78's `test_foreverdb_loads` declared in `tests/run.lua`; DebugLog stub gains six inert members (`core/DebugLogSetup.lua`); Options stub gains `ViewSwitch`/`ForgetTabs` (`settings/OptionsSetup.lua`); `tests/test_disabled.lua` settles the new library PLAYER_ENTERING_WORLD frames (Stepper, ForeverDBLoad) in `bringUp`.
- Icons line kept (15 names); prune removed 362 voice-pack files (sounds none), no icon-set change, README credits unchanged. No dead stub mirror. No refresh file.
- Docs: `docs/test-cases.md` regenerated (1281), README test badge 1278 -> 1281, kit suite lists in `docs/module-map.md` and `docs/scope.md` gain `test_foreverdb_loads`.
- Adopted: none in this commit; candidates 1-5 go to PL-R-AbsorbTracker. Declined: none filed; ForeverDB scheduler and the class C modules deferred, out of scope for this run.
- Gate: `lua tests/run.lua` 1281 passed / 0 failed / 1 skipped under both kit profiles, and again with `--jobs auto` (16 shards) under both; `luacheck .` 0 warnings / 0 errors in 101 files; `lua tests/perf.lua` exit 0 (all through `ka0s-bounded`).
