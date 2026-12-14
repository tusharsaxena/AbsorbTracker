# 05 Summary: LibKa0s v1.132.0 -> v1.133.0

- **Tag:** v1.132.0 -> v1.133.0 (local tag, commit 07813e50; base from the provenance line). Minors: DebugLogWindow 5 -> 6; every other file unchanged. Kit revision 75, unchanged.
- **Delivered free (class A):** LK-139, the debug console's minimize mark and fold to its title bar.
- **Contract blockers:** one, the mark's art. The console draws `minimise` and `expand` from this addon's copy, which the prune would have removed (blank mark); both are now declared, the draw-set test pins them, and `tests/prose_waivers.lua` waives the library's catalog spelling in the two files that name it. `[upstream]`: LibKa0s `docs/releasing.md`'s library-drawn icons table should list `expand, minimise` beside `copy, clear` for a host that wires the console.
- **Re-pins:** none (no suite here pins the console's offsets, order, width or minor).
- **Icons:** the prune kept 18 files for the 15 declared names (two new TGAs, `expand.tga` and `minimise.tga`, both Open Iconic) and removed the undeclared icons and the 362 voice-pack files. README credit names the minimize mark.
- **Adopted / declined:** nothing to adopt; the minimize rule's carve-outs D7 and D9 apply (`docs/recorded-decisions.md`).
- **Smoke:** DIAG-2 rewritten (four marks, pass withdrawn), DIAG-58 added (the fold). Owed: DIAG-2, DIAG-58.
- **Gate:** `ka0s-bounded lua tests/run.lua` 1254 passed, 0 failed, 1 skipped (1255 total), plain and `KA0S_KIT_CLIENT=forever`; `ka0s-bounded luacheck .` 0 warnings / 0 errors in 100 files.
