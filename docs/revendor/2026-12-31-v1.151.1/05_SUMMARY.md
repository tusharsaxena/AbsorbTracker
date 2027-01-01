# Summary: LibKa0s v1.150.0 -> v1.151.1

- **Base:** v1.150.0, from the provenance line. No span bundle and no base correction. v1.151.0 was skipped over.
- **Moved here:** `Options.lua` 43 to 45 and `OptionsWidgets.lua` 49 to 51; `OptionsSaveBox.lua` 2 and `WidgetsSaveBox.lua` 2
  are new. The test kit stays at revision 84.
- **Delivered by the copy:** **Attach to frame** on the Appearance page is a save box. It stores on Enter or its **Save**
  button, shows whether its text is stored, and keeps unsaved text through a refresh. A refused name stays in the box to be
  corrected, where it used to go back to the stored one.
- **Blockers, fixed in the re-vendor commit:** `adoptProfile` calls `O.DropSaveDrafts()`; the Options stand-in carries the
  three new members; **Attach to frame** has a `draftKey`, because this addon replaces the position table on every write.
  A picked frame and a position reset forget unsaved text (`Attach.DropDraft`).
- **Declarations:** icons (15 names) and `forever: no.` kept. The prune removed what the copy brought back: the undeclared
  icons, the voice-pack files, and the ten Forever files (`ForeverDB.lua`, `ForeverDBCreatures.lua`, `ForeverDBLoad.lua`,
  `ForeverDBSources.lua`, `ForeverDBSpots.lua`, `ForeverDBStore.lua`, `GatherNodes.lua`, `Recipes.lua`,
  `RecipesForever.lua`, `LibKa0sForever.xml`). No tracked file was deleted, and the TOC is unchanged.
- **README credits:** unchanged. **Dead stub mirrors:** none.
- **Declined, unreached:** nothing.
- **Smoke:** LOOK-41 is new, its Result blank. LOOK-38 gains an amendment.
- **Gate:** `lua tests/run.lua` 1306 passed, 0 failed, 1 skipped on Retail and on WoW Forever, and the same with
  `--jobs 4`. `luacheck` 0/0 in 104 files. `tests/perf.lua` 42 checks, 0 over, on both. Each new case was seen red with its
  fix taken out.
