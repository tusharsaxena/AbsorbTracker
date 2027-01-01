Delta: LibKa0s v1.150.0 -> v1.151.1

Step `libka0s` of the 2026-12-31 pre-release chain. The payload was extracted from the tag (`9c695040`, a local tag in
`../LibKa0s` that is not pushed yet) with `git -C ../LibKa0s archive v1.151.1 LibKa0s testkit tools`.

## Base

- `grep -n '[Bb]undles' CLAUDE.md`: v1.150.0.
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` gives `8ccd0e7`, and `git show 8ccd0e7:CLAUDE.md` names v1.150.0. The
  two agree.
- The newest earlier bundle (`2026-12-30-v1.150.0`) states base v1.149.0, and `git show 8ccd0e7^:CLAUDE.md` names v1.149.0.
  Nothing to correct.
- Every tag this addon vendored since its first bundle is recorded, so no span bundle is owed. v1.151.0 was never vendored
  here.

## Payload before the copy

`diff -rq` of the v1.150.0 tag against `libs/LibKa0s/` and `tests/_kit/`: only the undeclared icons and sounds and the ten
Forever files are missing here, and no file differs by bytes. Nothing had forked.

## Per-file minors

`diff -rq` of the two tags' payloads names every file that moved. The other files are at the same minor.

| File | v1.150.0 | v1.151.1 |
|---|---|---|
| `Options.lua` | 43 | 45 |
| `OptionsWidgets.lua` | 49 | 51 |
| `OptionsSaveBox.lua` | not there | 2 |
| `WidgetsSaveBox.lua` | not there | 2 |

`LibKa0s.xml` loads the two new files.

## Test kit

Revision 84 in both, byte for byte (`Kit.VERSION` in `testkit/framework.lua`).

## Contract changes under the majors this addon looks up

Of the majors it looks up (Bus, Core, DebugLog, Env, Launcher, Lifecycle, Media, Options, Perf, Schema, Sim, Skin, Slash and
Widgets), Options and Widgets moved. No file calls an `__Attach*` entry point. From the Options document,
`docs/api/Options/version-45.5.51.5.7.3.10.19.6.2.4.23.5.15.8.5.8.10.16.4.1.2.6.3.1.2.2-docs.md`:

- Every `dialogControl = "EditBox"` row a page draws becomes a save box. Here that is one row per bar, **Attach to frame**
  (`settings/Appearance.lua`). `skin.font` and `skin.texture` (`settings/General.lua`) carry the same `dialogControl` but are
  `skipRender`: the Skin tab draws them as dropdowns.
- `set` is read for `true` (stored) or `false` (refused). The descriptor returns `NS.SetByPath`'s answer, which is the Schema
  major's own. Nothing to change.
- `applyDefault` answers `false` for a row it left alone. The descriptor returns `NS.ApplyDefault`'s answer, which is `false`
  for an exempt row and for one with no default. Nothing to change.

## Blockers

Three, each with one right fix, all made in the re-vendor commit:

1. **A profile handler calls `O.DropSaveDrafts()`** on a switch, copy and reset (the v1.151.0 CHANGELOG, *What a consumer
   owes*). `adoptProfile` in `core/AbsorbTracker.lua` runs for all three.
2. **The Options stand-in carries `SaveBox`, `SaveBoxState` and `DropSaveDrafts`**, or `tests/test_surface_parity.lua` is red.
3. **Attach to frame needs a `draftKey`.** Without one, unsaved text and the green look are kept by the table the row's path
   sits in, `units.<unit>.position`. This addon replaces that whole table on every write to it
   (`modules/Attach.lua` `SetTarget`, `settings/Appearance.lua` `storePosition`, `modules/Bar.lua`'s drop), and a bar in the
   default stack has none. So a save would lose its own green, and moving the bar would lose the typed name. The key is the
   bar's own settings table, `units.<unit>`.

With the text kept that way, two acts that decide what the box holds have to forget it: a picked frame, and a position reset.

No suite pins one of the moved minors, and none assumes the whole icon folder.

## Declarations

- **Icons:** kept, 15 names. The save box draws `confirm`, which is declared.
- **Forever:** `no.` kept. No addon file reads a Forever-only member, and the TOC does not name `LibKa0sForever.xml`.
