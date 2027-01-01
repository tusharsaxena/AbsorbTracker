# Execution plan

One commit: both payloads whole, the provenance line, the prunes by the tag's `tools/prune-icons.lua`, and the three blockers
of `01_DELTA.md`.

| Change | File | Case in `tests/test_savebox.lua` |
|---|---|---|
| `O.DropSaveDrafts()` on a profile switch, copy and reset | `core/AbsorbTracker.lua` | a profile switched, copied or reset forgets unsaved text |
| The stand-in's three members | `settings/OptionsSetup.lua` | `tests/test_surface_parity.lua`, the Options case |
| `draftKey` on Attach to frame | `settings/Appearance.lua` | stores on Enter alone, and says so; survives a redraw and a moved bar |
| `Attach.DropDraft`, called by a pick and a position reset | `modules/Attach.lua`, `settings/UnitPanel.lua` | a picked frame and a position reset replace unsaved text |

Smoke row LOOK-41, with a blank Result.
