# 05 Summary: LibKa0s v1.130.1 -> v1.131.0

- **Tag:** v1.130.1 -> v1.131.0 (local tag, commit 1eb4f011; base from the provenance line, Step 0 `ok`). Minors: TooltipBlock 2 -> 3, OptionsSkinPicker 12 -> 13, OptionsSkinPickerQueue 2 -> 3, Perf 17 -> 18; every other file unchanged. Kit revision 74 -> 74.
- **Span bundle / base correction:** none.
- **Delivered free (class A):** PF-LK-01's `(no bucket fired)` report line in `/at perf`; PF-LK-04's close default (already true here because the profile default stores `Skin:DefaultSkin()`; now pinned by a test).
- **Not applicable:** PF-LK-02, no tooltip block in this addon.
- **Contract blockers:** none (3g).
- **Icons:** `LibKa0s icons:` line kept unchanged; the prune restored the declared set (no icon change in git) and removed the 362 voice-pack files (no `LibKa0s sounds:` line). No provenance split; README credits unchanged; no dead stub mirrors.
- **Adopted / declined:** nothing adopted, nothing declined, no issues.
- **Gate:** `ka0s-bounded lua tests/run.lua` 1184 passed, 0 failed, 1 skipped (1185 total), plain and `KA0S_KIT_CLIENT=forever`; `ka0s-bounded luacheck .` 0 warnings / 0 errors in 93 files.
