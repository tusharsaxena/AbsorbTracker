# Settings review 2026-12-31, second run: findings

## Coverage now

46 elements and knobs, the same on both clients and the same as in the last review: 25 reached by a row, 1 by skin
tokens alone, 4 by a library row or spec, 3 not applicable, 12 on the *Fixed by design* register (11 rows, because two
insets share one), and 1 with no control: how the amount is written, which the owner ruled *later*.

## Missing (SC)

None new.

## Misplaced (SL)

None.

## Badly worded (SR)

### Appearance > band, and Appearance > Size and position

- **SR-1.** Three tooltips go on after their default sentence. options-ui-§32 puts what the setting changes and its side
  effects first and the default after them, with only the fixed tails behind it. The last two reviews checked that the
  default is there and missed the order. The rulings on D-6 and D-7 of 2026-12-30 say the default closes the text.
  Kind: wording.

  | Row | Path | `file:line` | Reads now | Fix |
  |---|---|---|---|---|
  | *Frame strata*, all six bars | `units.<u>.strata` | `settings/Appearance.lua:615` | "Each bar has its own; ... Default: Medium. The layer this frame draws in. ..." | The default moves behind the library's sentences. |
  | *Attach to frame*, all six bars | `units.<u>.position.relativeTo` | `settings/Appearance.lua:489` | "... /fstack shows frame names. Default: empty, the screen. Not in combat." | "... /fstack shows frame names. Can't be changed in combat. Default: empty, the screen." |
  | *Enable this unit*, the three heal absorb bars | `units.<u>.enabled` | `settings/General.lua:356` | "... Default: off. Watch one with /at sim start healabsorb." | "... Watch one with /at sim start healabsorb. Default: off." |

### Checks with no hit

- **Every other row this addon writes** ends with its default, or with its default and the *Multiplied by* tail.
- **Defaults agree** with the AceDB defaults on both clients.
- **Text boxes.** *Attach to frame* is the only text row the addon's own tabs draw, and it is AceGUI's box
  (options-ui-§36).
- **Labels, names, glossary, density, location texts, dependent rows:** nothing changed, and nothing found.

## Upstream items

None new. The number box and the composed rows' wording were handed to the main session after the review of 2026-12-30.

## Side findings

- **Settings read out of the profile on every repaint**, as the last two reviews recorded. Unchanged.
- **A name *Attach to frame* refuses is refused without a word** on the page. The owner has already answered this one
  under `DEBUG:missing:settings/Slash.lua:set`, and the `debug` step builds it.

## Taste notes

The three of 2026-12-30 stand. None new.

## For another part

None: all three parts ran.

## Carried forward

| Item | Question id | Ruling | Reason |
|---|---|---|---|
| D-3 of 2026-12-30: how the amount is written, and the 0 | `SETTINGS:gap:modules/Display.lua:amount format` | later, 2026-12-31 | It needs a check in combat on Retail that `C_StringUtil.TruncateWhenZero` takes a secret amount. Nobody has made it, and the evidence has not changed. |
| Issue #34, both amounts on one bar | none | open, untriaged | A new display with open design questions, not a control for an existing one. |
