# 05 Summary: LibKa0s v1.133.0 -> v1.134.0

- **Tag:** v1.133.0 -> v1.134.0 (local tag, commit a7d4b3a8; base from the provenance line). Minors: WidgetsFade 1 (new), WidgetsHeader 6, WidgetsCopyWindow 9, OptionsAppearance 9, OptionsSkinPicker 14, DebugLog 25, ExportWindow 2, PerfPanel 15, SimPanelRender 8, IconBrowser 5, WaypointArrow 5. Kit revision 75 -> 76.
- **Delivered free (class A):** the library windows' fade.
- **Contract blockers:** one, the Options stub lacked `FadeRows` (`tests/test_surface_parity.lua` red); the stub now answers no rows.
- **Re-pins:** none (no suite pins `KIT_VERSION` or a moved minor).
- **Icons:** declaration unchanged; the prune kept the 15 declared names and removed the 362 voice-pack files again.
- **Adopted:** the fade (FF-2). **Nothing to adopt:** the fold marker (FF-3).
- **Standard:** v2.133.0 (local tag). The three-place reference (TOC `X-Standard`, README badge, CLAUDE.md compliance section) carries no version and is current; both quirks blocks restamped v2.133.0, content unchanged since v2.127.0.
- **Gate:** `ka0s-bounded lua tests/run.lua` 1262 passed, 0 failed, 1 skipped (1263 total), plain and `KA0S_KIT_CLIENT=forever`; `ka0s-bounded luacheck .` 0 warnings / 0 errors in 100 files.
