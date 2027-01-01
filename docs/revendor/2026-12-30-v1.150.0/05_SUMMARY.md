# Summary: LibKa0s v1.149.0 -> v1.150.0

- **Base:** v1.149.0, from the provenance line. No span bundle and no base correction.
- **Moved here:** the test kit, revision 83 to 84. No library file this addon ships changed.
- **Blockers:** none.
- **Declarations:** icons (15 names) and `forever: no.` kept. The prune removed what the copy brought back: the undeclared
  icons, the 362 voice-pack files, and the ten Forever files (`ForeverDB.lua`, `ForeverDBCreatures.lua`,
  `ForeverDBLoad.lua`, `ForeverDBSources.lua`, `ForeverDBSpots.lua`, `ForeverDBStore.lua`, `GatherNodes.lua`,
  `Recipes.lua`, `RecipesForever.lua`, `LibKa0sForever.xml`). No tracked file was deleted, and the TOC is unchanged.
- **README credits:** unchanged. **Dead stub mirrors:** none.
- **Adopted, declined, unreached:** nothing.
- **Gate:** `lua tests/run.lua` 1301 passed, 0 failed, 1 skipped on Retail and on WoW Forever, and the same with
  `--jobs auto`. `luacheck` 0/0 in 103 files.
