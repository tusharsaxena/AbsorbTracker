# 05 Summary: LibKa0s v1.131.1 -> v1.132.0

- **Tag:** v1.131.1 -> v1.132.0 (local tag, commit 0c70eaf4; base from the provenance line, Step 0 `ok`). Minors: SkinEUI 4 -> 5, WidgetsHeader 4 -> 5, WidgetsFramePick new at 1, OptionsTabs 18 -> 19, OptionsComposeMaster 2 -> 3, Perf 18 -> 19, Sim 8 -> 9; every other file unchanged. Kit revision 74 -> 75.
- **Span bundle:** `../2026-12-13-v1.131.1-v1.131.1/`, one tag (v1.131.1, vendored by `243db4e` with no bundle). Base correction: none.
- **Delivered free (class A):** the perf record's `client` and its `client:` report line (LK-136); the new Lock frame preview sentence (LK-135); the kit's real-name check (revision 75).
- **Contract blockers:** one, the byte pin on the Lock frame sentence in `tests/test_schema.lua`; re-pinned in the re-vendor commit.
- **Icons:** `LibKa0s icons:` line kept unchanged; the prune kept 16 files for the 13 declared names (no icon change in git) and removed 5826 undeclared icon files and the 362 voice-pack files (no `LibKa0s sounds:` line). No provenance split; README credits unchanged (Open Iconic and Phosphor still ship); no dead stub mirrors.
- **Adopted:** LK-138's guard: `tests/test_sample_names.lua` runs the unlocked preview and a `/at sim` fight under `T.assertNoRealName`. Nothing in this addon draws the player's real name in test or sim mode (no `UnitName("player")`, `UnitFullName`, `GetRealmName`, `CharacterKey` or `RealmKey` read outside `libs/`; the strips label the unit's kind), so no label is swapped to `Sim.SampleYouAs`.
- **Left to another item:** LK-FP (the frame picker), built by AT-6 of this run.
- **Declined (not applicable, no issue filed in this run):** LK-137 (no titled window), LK-TABS (no switchable section behind a tab), LK-EUI (no `S.Checkbox` call).
- **LibKa0s#135 rows:** S-1, S-3 and S-7 fixed in the second RV-AT commit; smoke SKIN-50 added.
- **Gate:** `ka0s-bounded lua tests/run.lua` 1186 passed, 0 failed, 1 skipped (1187 total), plain and `KA0S_KIT_CLIENT=forever`; `ka0s-bounded luacheck .` 0 warnings / 0 errors in 93 files.
