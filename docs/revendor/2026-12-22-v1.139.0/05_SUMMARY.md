# Summary: LibKa0s v1.138.0 -> v1.139.0

- Base v1.138.0 from the CLAUDE.md provenance line (payload matched it); tag v1.139.0 (commit d4f23162, local only).
  8 files moved a minor or are new (1 new, ExportChat.lua); kit 81 -> 81. Minor table in 01_DELTA.md.
- No span bundle (nothing unrecorded); no base correction (Step 0 ok).
- Delivered for free: the band re-entrancy fix (FU-LK-VB); every other change is opt-in and inert here.
- Blockers, fixed in the re-vendor commit: the degraded Options stub gains `Helpers.KeepOwn` and
  `Helpers.KeepDefer`, answering as the live ones do with no recorded body (`settings/OptionsSetup.lua`); one
  settings byte ceiling in `tests/perf.lua` raised to measured plus 2% (generalTabBehavior 140,900 -> 143,800,
  measured 140,932 on both kit profiles).
- Declarations: icons line kept (15 names, no set change), sounds none (no line), `LibKa0s forever: no.` kept. The
  prune removed the copied undeclared icons (5,824 files, 18 kept), the 362 voice-pack files and the seven Forever
  data files again. TOC lists only LibKa0s.xml. README credits unchanged. No provenance split, no dead stub mirror,
  no refresh file.
- Adopted: none. Declined: none filed; B1, B2 and C deferred, out of scope.
- Gate: `lua tests/run.lua` 1295 passed / 0 failed / 1 skipped under both kit profiles, serial and with
  `--jobs auto` (16 shards); `luacheck .` 0 warnings / 0 errors in 103 files; `lua tests/perf.lua` exit 0 under
  both profiles (42 checks, 0 over); largest non-vendored file 1,184 lines; test count unchanged, README badge and
  `docs/test-cases.md` (1295) in step (all through `ka0s-bounded`).
