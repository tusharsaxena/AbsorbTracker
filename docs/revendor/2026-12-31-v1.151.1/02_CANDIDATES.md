# Candidates: LibKa0s v1.150.0 -> v1.151.1

Read from the library's `CHANGELOG.md` blocks v1.151.0 and v1.151.1. The owner approved the save box for the whole
collection before this run, so nothing here was asked.

| Surface | What it is | Here |
|---|---|---|
| A text row as a save box (OptionsWidgets 50) | A Save button, saved and unsaved looks, unsaved text kept through a refresh | Delivered by the copy on **Attach to frame** |
| `O.DropSaveDrafts()` in the profile handler | Forgets unsaved text with its profile | Owed; done in the re-vendor commit |
| `row.draftKey` (OptionsWidgets 50) | What a row's unsaved text was typed for | Needed by **Attach to frame**; done in the re-vendor commit |
| `O.SaveBox` (OptionsSaveBox 1) and `W.SaveBox` (WidgetsSaveBox 1) | The same on a box a host makes itself | No use: this addon makes no text box of its own (`grep -rn EditBox core modules settings`) |
| `row.saveBox = false` (OptionsWidgets 51) | AceGUI's plain box, for a draft editor alone | No use: there is no draft editor |

No new major arrived, and the premise of no earlier decline moved.
