# Summary: LibKa0s v1.129.0 -> v1.130.0

- **Tag moved** v1.129.0 -> v1.130.0, base taken from the `CLAUDE.md` provenance line (3a), kit revision 72 -> 73. Minors that moved: Options 40 -> 41, OptionsWidgets 47 -> 48, OptionsFlow 3 -> 4, OptionsHeader 1 -> 2, OptionsCompose 21 -> 22, OptionsComposeMaster 1 -> 2, Sim 7 -> 8, SimPanel 12 -> 13, SimPanelRender 5 -> 6, Callout 7 -> 8, WaypointArrow 3 -> 4 (table in 01_DELTA.md). No file added or removed, no floor raised, no skew.
- **Span bundle:** none (3h printed nothing). **Base correction:** none (Step 0 reads `ok` for every roster addon).
- **Delivered for free (class A):** the skin tooltips naming *the General page > Skin* on Appearance's Fill and Text blocks (LG-05, G-47); the corrected Sim host contract, which this addon already meets (LG-01, G-02); OptionsFlow 4's stray-row report, which no page here trips; G-48's ruling, which allows what `Host.Refusal` already does.
- **Contract blocker:** one. Options 41's new instance member `RefuseInCombat` turned the Options stub parity case red; the library-absent stub in `settings/OptionsSetup.lua` gained it (answering false) in the re-vendor commit `c0bf207`. Evidence: the v1.130.0 Options document's instance-surface row (O41) against v1.129.0's line 2649.
- **Icons:** the `LibKa0s icons:` line kept unchanged (13 names); the prune kept 16 files and removed 5826 icon files, and removed all 362 voice-pack files (no `LibKa0s sounds:` line, so none). No provenance split. README credits unchanged (the same sets ship). No dead stub mirror.
- **Refresh file:** none.
- **Adopted:**
  - `892b6d2` B1, G-37: Reset all settings is refused in combat through `O.RefuseInCombat`, on the press and on the popup's `OnAccept`; smoke PANEL-12 added.
  - `2dbc918` B2, G-11: two cases pin what Reset all settings does to the unlocked preview. It returns `locked` to its shipped default, which is *unlocked*, so the reset starts the preview rather than ending it; filed as side finding S-6 for an owner ruling.
  - `cbcc43c` B3, G-23: the Documentation map names `docs/settings-rework/` among the frozen stores.
  - `68ba5eb` B5, LG-12: `tests/run.lua` no longer threads the kit's secret simulator; `Kit.expose` does.
  - `82a18ea` B4, G-36: the Appearance band draws into `O.PageHeader{ layout = "Flow" }`'s library group; the host's half frames, hand anchors and release ledger go (UnitPanel.lua 534 -> 459 lines). Smoke LOOK-3, LOOK-19 and SKIN-8 are owed: AceGUI's Flow now places the boxes level with the dropdown's control, which only the client shows.
- **Declined:** B6 `panel.close = "session"` (not now: the bars carry the session's strip and the panel is closable today); B7 composer `needs` and B8 `O.Section` `parent` (never: no composed group under a feature switch, no bespoke editor). None worth tracking, so no side-findings row. No GitHub issue was filed: this run makes no GitHub writes.
- **Out of scope:** G-06's note belongs in a frozen settings-rework bundle; side finding S-5.
- **Skipped or unreached:** none.
- **Gates** (each through `~/.claude/dev-copilot/bin/ka0s-bounded`, before every commit): `luacheck .` 0 warnings / 0 errors in 93 files (its checked set includes `settings/`, the files carrying the seams); `lua tests/run.lua` and `KA0S_KIT_CLIENT=forever lua tests/run.lua` green at every commit: 1179 passed and 1 skipped after the re-vendor (the kit's new prose self-test), 1181 after B1, 1183 after B2 and through B4. `docs/test-cases.md` and the README badge moved with each count.
