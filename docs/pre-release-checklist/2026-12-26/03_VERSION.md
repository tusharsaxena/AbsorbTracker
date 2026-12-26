# AbsorbTracker: version proposal, 2026-12-26

Base: 2.1.0 (TOC `## Version:` at 2.1.0-release). Proposed: **2.1.1, patch**, the version the bump 7582b2c wrote. The owner confirmed it (go-ahead of 2026-12-26).

- The helper read ee5c8b2 "README: Usage in feature sub-sections (documentation-§1 item 5)" as minor ("reads as something new a player can use") and proposes 2.2.0. Its diff touches README.md only: a restructure of the Usage section, no feature, setting or verb. Lowered to none (documentation).
- Patch commits (fixes, re-vendors, wording): 15e6dc8 TS3-1 (a suite case for kept tabs), f6d0cfe, 5fe4dc7, dd830be (README wording), 5a26c8d, 7758064, bd24354, 2df89c6, 1569de5, 0fa9202, 12c504f (LibKa0s re-vendors v1.137.0 to v1.142.0), ad117d6 (#154 stepped diagnostics report), a28838d, 9de3568 (font preload and picker warm on the idle queue), c13b4ee (settings open timer), a7a4984 (kept tabs, the unit picker a view switch).
- 7582b2c "Release 2.1.1" (the bump) and d306885 (the 2.1.1 row's wording) set no level of their own.
- The rest touch only paths `.pkgmeta` ignores (docs, tests, quirks stamps).
- `proposal.flags`: none (no default key removed).
- No breaking change: schema unchanged, no verb removed.
