Status: closed
Lenses: coverage, layout, words

# Settings review 2026-12-30: plan

## Rulings

The owner answered on 2026-12-31, in `docs/pre-release-checklist/attempt.json`. "Yes, as recommended" is the
recommendation in `03_PROPOSAL.md`, unchanged.

| Decision | Findings | Question id | Ruling | Date |
|---|---|---|---|---|
| D-1 | SC-3 | `SETTINGS:gap:docs/settings-panel.md:fixed-by-design` | fixed, all 11 rows (yes, as recommended) | 2026-12-31 |
| D-2 | SC-1 | `SETTINGS:gap:settings/UnitPanel.lua:linked bar position` | build (yes, as recommended) | 2026-12-31 |
| D-3 | SC-2 | `SETTINGS:gap:modules/Display.lua:amount format` | later (leave): it rests on a Retail check in combat that nobody has made | 2026-12-31 |
| D-4 | SL-1 | `SETTINGS:move:Appearance/Text` | do it (yes, as recommended) | 2026-12-31 |
| D-5 | SR-1, SR-2 | `SETTINGS:words:General/Behavior` | fix (yes, as recommended) | 2026-12-31 |
| D-6 | SR-3 to SR-6 | `SETTINGS:words:Appearance/band` | fix (yes, as recommended) | 2026-12-31 |
| D-7 | SR-7 | `SETTINGS:words:Appearance/Size and position` | fix (yes, as recommended) | 2026-12-31 |
| D-8 | SR-8, SR-9 | `SETTINGS:words:Appearance/Bar` | fix (yes, as recommended) | 2026-12-31 |
| D-9 | SR-8, SR-10 | `SETTINGS:words:Appearance/Text` | fix (yes, as recommended) | 2026-12-31 |
| D-10 | U-1 | `SETTINGS:gap:LibKa0s:number box` | report upstream (yes, as recommended); the main session filed it | 2026-12-31 |
| D-11 | U-2 | `SETTINGS:words:LibKa0s/composed rows` | report upstream (yes, as recommended); the main session filed it | 2026-12-31 |

## Final layout

The pages, the tabs and their order stay. D-3 is not built, so *Placement* keeps its name and its three rows.

| Page > tab | Sections (rows) | Change |
|---|---|---|
| General > Master controls | one, unheaded (8) | none |
| General > Behavior | Performance (1), Simulator (1) | wording only |
| General > Window | one, unheaded (4) | none |
| General > Skin | the library's (7 settings, 5 sections) | none |
| Appearance > Size and position | Size (2), Position (2), Attach (3), Layer (1) | a linked bar draws the hint, then Position and Attach |
| Appearance > Bar | Fill (9), Background (4), Border (7) | wording only |
| Appearance > Text | Font (9), Placement (3) | two headings; no row changes place |

Every section is within 12 rows and every tab within 6 sections.

## Claude's calls

- **D-2, how the rows are filtered.** *Size* and *Layer* carry the library's `shownWhen` on the bar's own link flag,
  so the page draws no list of its own (options-ui-§22). The page draws the hint above the rows.
- **D-2, one hint text.** The new sentence replaces the old one on all three tabs, so a linked bar says one thing.
- **D-4, the three *Placement* rows are written by hand.** The font composer gives every row it returns one section,
  so a second heading needs rows of its own. The stored paths, defaults and ranges are the same. The schema without
  LibKa0s now holds these rows, 81 of the 279 where it held 63.
- **D-4, the budget.** The proposal said two more widgets. A heading brings a spacer above and below it, so the two
  headings make six: the ceiling of `appearanceTabText` moves from 30 to 36 widgets, and its bytes with it.
- **D-6, the bars' own sentences.** Target, Focus and the heal-absorb bars keep their extra sentences, and the default
  sentence comes last.

## Ledger

| Decision | Findings | Ruling | Files | Test | Smoke row | Status | Commit |
|---|---|---|---|---|---|---|---|
| D-4 | SL-1 | do it | `settings/Appearance.lua` | `test_schema`, `test_text_position`, `test_perf` | LOOK-42 | done | `4c7ec5d` |
| D-2 | SC-1 | build | `settings/UnitPanel.lua`, `settings/Appearance.lua` | `test_realpages`, `test_panelmirror`, `test_panelpages`, `test_kepttabs` | LOOK-24 | done | `a829fb8` |
| D-1 | SC-3 | fixed | `docs/settings-panel.md` | none: documentation | none | done | `23ec4dc` |
| D-5 | SR-1, SR-2 | fix | `settings/General.lua` | `test_schema` | PANEL-13 | done | `bc18dbe` |
| D-6 | SR-3 to SR-6 | fix | `settings/General.lua`, `settings/UnitPanel.lua`, `settings/Appearance.lua` | `test_schema`, `test_panelpages` | LOOK-43 | done | `325fe3c` |
| D-7 | SR-7 | fix | `settings/Appearance.lua` | `test_schema` | LOOK-44 | done | `6d951bd` |
| D-8 | SR-8, SR-9 | fix | `settings/Appearance.lua` | `test_schema` | LOOK-45 | done | `1472d9b` |
| D-9 | SR-8, SR-10 | fix | `settings/Appearance.lua` | `test_schema` | LOOK-46 | done | `af61f4a` |
| D-3 | SC-2 | later | none | | | carried to `docs/settings/2026-12-31/` | |
| D-10 | U-1 | upstream | none | | | handed to the main session | `08ddef1` |
| D-11 | U-2 | upstream | none | | | handed to the main session | `08ddef1` |

The gate was green before each commit, on both clients: 1322 passed, 0 failed, 1 skipped at the last one, and
`luacheck` 0 warnings, 0 errors. `lua tests/perf.lua` reads 45 checks, 0 over, on both.
