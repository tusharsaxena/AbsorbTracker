# Settings review 2026-12-31, third run: findings

## Coverage now

46 elements and knobs, the same on both clients and the same as in the last review: 25 reached by a row, 1 by skin
tokens alone, 4 by a library row or spec, 3 not applicable, 12 on the *Fixed by design* register (11 rows, because two
insets share one), and 1 with no control: how the amount is written, which the owner ruled *later*.

## Missing (SC)

None new.

## Misplaced (SL)

None. No row changed place.

## Badly worded (SR)

None. The three tooltips of the last review's SR-1 now end with their default, and `tests/test_schema.lua` checks that
of every row. Labels, glossary, density, location texts and dependent rows did not change.

## Upstream items

None new.

## Side findings

- **Settings read out of the profile on every repaint**, as the earlier reviews recorded. Unchanged.
- **Closed:** *Attach to frame* now says why it refuses a name (`edf6923`).

## Taste notes

The three of 2026-12-30 stand. None new.

## For another part

None: all three parts ran.

## Carried forward

| Item | Question id | Ruling | Reason |
|---|---|---|---|
| D-3 of 2026-12-30: how the amount is written, and the 0 | `SETTINGS:gap:modules/Display.lua:amount format` | later, 2026-12-31 | It needs a check in combat on Retail that `C_StringUtil.TruncateWhenZero` takes a secret amount. Nobody has made it, and the evidence has not changed. |
| Issue #34, both amounts on one bar | none | open, untriaged | A new display with open design questions, not a control for an existing one. |
