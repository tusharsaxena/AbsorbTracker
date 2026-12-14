-- tests/prose_waivers.lua — what the kit's US-English gate MUST NOT correct here.
--
-- Read by `tests/_kit/test_prose.lua` (localization-§5). Per FILE and per WORD, never per file
-- alone: a whole-file waiver hides every OTHER British spelling in a file this repository edits
-- often. The two files below are waived for `minimis` and for nothing else, so a `colour` that lands
-- in either still reddens.
--
-- This addon owns no minimize control of its own. What is left below is the library's catalog
-- name for the debug console's minimize mark (LibKa0s v1.133.0, DebugLogWindow minor 6), which
-- this repository does not own.

return {
    waived = {
        -- A LIBRARY'S CATALOG NAME in the `LibKa0s icons:` declaration under the provenance line
        -- (library-stack-§7): LibKa0s-Media-1.0 ships the mark as
        -- `libs/LibKa0s/media/icons/minimise.tga` under the key `minimise`, the kit's parser and
        -- LibKa0s tools/prune-icons.lua match the line against that catalog, so `minimize` there is
        -- an unknown name and the prune refuses it.
        ["CLAUDE.md"] = { minimis = true },
        -- The same catalog name in the draw-set list that pins the declaration.
        ["tests/test_mediasetup.lua"] = { minimis = true },
    },
}
