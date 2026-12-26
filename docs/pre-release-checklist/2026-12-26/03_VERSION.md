# AbsorbTracker: version proposal, 2026-12-26

Base: 2.1.0 (TOC `## Version:` at 2.1.0-release). Proposed: **2.2.0, minor**, the version the bump 59c5a0e "Release 2.2.0" wrote.

## The owner's ruling

The owner ruled 2.2.0 for every addon on 2026-12-26, after the first bumps were pushed and synced: "for all of the addons, make them a minor version increase - so they should all be on 2.2.0 now" (Ka0sAddonsCommonTasks/docs/2026-12-26-RELEASE/00_PLAN.md, *Later rulings*). AbsorbTracker had been bumped to 2.1.1 (7582b2c) and was re-versioned to 2.2.0 (59c5a0e: the TOC, `NS.version`, the two docs that quote it, and the same Version History row retitled). No `2.1.1-release` tag was ever created. The owner confirmed 2.2.0.

## releasing-§3 read from the diffs

- The helper proposes minor 2.2.0, set by ee5c8b2 "README: Usage in feature sub-sections (documentation-§1 item 5)" ("reads as something new a player can use"). Its diff touches README.md only: a restructure of the Usage section, no feature, setting or verb. Read from the diff it sets no level.
- Patch commits (fixes, re-vendors, wording): 15e6dc8 TS3-1 (a suite case for kept tabs), f6d0cfe, 5fe4dc7, dd830be (README wording), 5a26c8d, 7758064, bd24354, 2df89c6, 1569de5, 0fa9202, 12c504f (LibKa0s re-vendors v1.137.0 to v1.142.0), ad117d6 (#154 stepped diagnostics report), a28838d, 9de3568 (font preload and picker warm on the idle queue), c13b4ee (settings open timer), a7a4984 (kept tabs, the unit picker a view switch).
- 7582b2c "Release 2.1.1", d306885 (the row's wording), 7709353 (the earlier record) and 59c5a0e "Release 2.2.0" set no level of their own.
- The rest touch only paths `.pkgmeta` ignores (docs, tests, quirks stamps).
- `proposal.flags`: none (no default key removed).
- No breaking change: schema unchanged, no verb removed.

So the diffs alone give patch (2.1.1). The release takes the owner's 2.2.0, the level the helper's own heuristic also proposes.
