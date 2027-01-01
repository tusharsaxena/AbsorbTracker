# Settings review 2026-12-31: findings

## Coverage now

46 elements and knobs, the same on both clients: 25 reached by a row, 1 by skin tokens alone, 4 by a library row or
spec, 3 not applicable, 12 on the *Fixed by design* register (11 rows, because two insets share one), and 1 with no
control: how the amount is written (SC-2 of 2026-12-30), which the owner ruled *later*.

The last review counted 24 by a row and 14 with a piece no control reached.

## Missing (SC)

None new.

## Misplaced (SL)

None. Every tab that covers more than one subject has headings, and every section is within 12 rows.

## Badly worded (SR)

None. Checked again on every row that changed:

- **Defaults.** Every bar row and both *Behavior* rows name their default, and a test pins each named default against
  the row's own (`tests/test_schema.lua`).
- **Label length.** *Bar update interval (seconds)* is 29 characters. The longest label is still *Simulation step delay
  (seconds)*, 31.
- **Location texts.** *General > Master controls*, *the General page > Skin* and *Appearance > Player heal absorb >
  Enable this unit* still name what the panel draws. Both *Defaults* tooltips still match what they reset.
- **The hint.** It names what the link carries, and the two *Attach* anchor rows, the offsets and the reset under it are
  the settings the link leaves alone.

## Upstream items

Both items of the last review, the number box and the composed rows' wording, are reported on `LibKa0s`. None new.

## Side findings

- **Settings read out of the profile on every repaint**, as the last review recorded. Unchanged.

## Taste notes

The three of 2026-12-30 stand. None new.

## For another part

None: all three parts ran.

## Carried forward

| Item | Question id | Ruling | Reason |
|---|---|---|---|
| D-3 of 2026-12-30: how the amount is written, and the 0 (SC-2) | `SETTINGS:gap:modules/Display.lua:amount format` | later, 2026-12-31 | It needs a check in combat on Retail that `C_StringUtil.TruncateWhenZero` takes a secret amount. Nobody has made it, and the evidence has not changed. |
| Issue #34, both amounts on one bar | none | open, untriaged | A new display with open design questions, not a control for an existing one. |
