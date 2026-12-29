# Decisions

Decided by Ka0sAddonsCommonTasks `docs/2026-12-29-ISSUE_BATCH_2/` (`03_SPEC.md` section 4), so nothing was asked again and
no decline is filed.

| Candidate | Decision |
|---|---|
| Scale tooltip | Adopted now |
| `debugEnabled` | Not used here: no verdict host |
| Charts `valueW` | Not used here |
| ForeverDB reads | Not used here: `LibKa0s forever: no.` |

## The windows Tool window scale names

The library windows that take the scale are the ones that call `W.ApplyToolScale`. Which of them this addon opens:

| Key | Here | Evidence |
|---|---|---|
| `debugConsole` | yes | `core/DebugLogSetup.lua:163` builds it, `settings/Slash.lua:425` toggles it (`/at debug`) |
| `copy` | yes | The console's own Copy button (`libs/LibKa0s/DebugLog.lua`, `EnsureCopyWindow`) |
| `export` | no | No `LibKa0s-Export-1.0` in `core`, `modules` or `settings` |
| `simulator` | yes | `modules/Sim.lua:318` hands the step panel's fields to `LibKa0s-Sim-1.0`; `settings/Slash.lua:390` shows it (`/at sim`) |
| `performance` | yes | `core/PerfSetup.lua:34` builds it, `settings/Slash.lua:266` opens it (`/at perf`) |
| `icon` | no | No `LibKa0s-IconBrowser-1.0` in `core`, `modules` or `settings` |
| `skinPicker` | yes | `core/SkinSetup.lua:412` (`/at skin`), and the first run (`:353`) |

`masterScale = true`: Master controls compose a row labelled "Master scale" (path `scale`), read from the running schema.
