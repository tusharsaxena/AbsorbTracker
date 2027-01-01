# Settings review 2026-12-31, second run: proposal

## The target panel

The panel as it stands. No row is new or moved. Three tooltips change the order of their sentences.

## Decisions

### D-1: put the default last in three tooltips (SR-1)

- **Question id:** `SETTINGS:words:Appearance/default last`
- **Now:** *Frame strata*, *Attach to frame* and *Enable this unit* on the heal absorb bars go on after "Default: ...".
  *Frame strata* names its default before it says what the setting does.
- **Proposed:** the texts under SR-1. The default closes each tooltip.
- **Consequences:** wording only. No label, path, default or saved value changes. `tests/test_schema.lua` gains the check
  that no text follows the default except the *Multiplied by* tail. LOOK-43 and LOOK-44 in `docs/smoke-tests.md` still
  describe the page.
- **Recommendation:** fix. It is small and it does not hold the release.

## The standards check

| Rule | Result |
|---|---|
| options-ui-§25, §27 (coverage, the register) | met, apart from the one element ruled *later* |
| options-ui-§3, §14 (pages, band) | met |
| options-ui-§7, §13 (headings) | met |
| options-ui-§15 (*Master controls*) | met; *Lock frame* is the test mode |
| options-ui-§16, §17 (composed blocks, class color) | met |
| options-ui-§20 (*Keybindings*) | does not apply: no bindings |
| options-ui-§21, §33 (words, glossary) | met by this addon's rows; the library's are reported |
| options-ui-§32 (a complete row) | SR-1 |
| options-ui-§22 (hidden controls) | met |
| options-ui-§24 (*Window*, with *Tool window scale*) | met |
| options-ui-§28 (a complete setting) | met |
| options-ui-§29 (hot path) | met; the older reads are a side finding |
| options-ui-§31 (names, orphans) | met |
| options-ui-§34, §35 (density, label length) | met |
| options-ui-§36 (no save box on a settings page) | met |

## Trade-offs

None: the texts keep their sentences.

## Mockups

None: no tab gains or loses rows.

## Fixed-by-design draft

None. The 11 rows are on the register in `docs/settings-panel.md`, and no *Re-open when* has happened.
