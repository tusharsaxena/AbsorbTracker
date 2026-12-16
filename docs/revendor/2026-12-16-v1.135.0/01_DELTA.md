Delta: LibKa0s v1.134.0 -> v1.135.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.135.0 LibKa0s testkit tools` (tag object 9a7e646f, commit ec4c6d03). The tag is local only and is pushed at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-15-OWNER_FEEDBACK_ROUND8/` (round 8b, item R8B-RV1, branch `feat/2026-12-16-owner-feedback-r8b`), following `/dev-copilot:wow-revendor-libka0s` 2.31.2 non-interactively: the run's grip brief (`plan-data/grip-brief.md`) decides adoption, with no owner interview and no GitHub writes.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `47:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.134.0 (MIT).` Before the copy, `diff -rq --strip-trailing-cr <v1.135.0>/testkit tests/_kit` was empty and the library diff listed only the four moved files, the undeclared icons and the pruned voice packs. Base **v1.134.0**.

`git -C ../LibKa0s log --oneline v1.134.0..v1.135.0` -> `c6f27cd2` R8B-LK1 (a locked window hides its resize grip), `07386942` R8B-LK2 v1.135.0, `ec4c6d03` the release record (plus the fade/fold merge `a4124ae9`).

## 3b/3c. Minors

| File | old | new |
|---|---|---|
| `Core.lua` | 21 | 22 |
| `Widgets.lua` | 32 | 33 |
| `WidgetsHeader.lua` | 6 | 7 |
| `OptionsComposeMaster.lua` | 3 | 4 |

Keys: Core 22.3, Widgets 33.4.7.19.3.8.8.9.7.2.3.1.1, Options 41.5.48.4.7.2.9.19.3.2.4.22.4.13.7.5.8.9.14.3.1.2.5.2. No file added or removed, no major new, no `NEEDS_*` floor rises.

## 3d. Diffs

Payload: the four files above (4 files, 103 insertions, 41 deletions). Kit: unchanged (revision 76).

## 3e. Consumption map

Core (`core/CoreSetup.lua`), Widgets (`core/WidgetsSetup.lua`) and Options (`settings/OptionsSetup.lua`) are consumed and moved. The addon calls no `MakeResizable`, `W.Fold` or `W.Footer` grip of its own; the grips it shows are the library windows' (debug console, perf panel, copy window, sim panel), built inside the library.

## 3f. Kit revision

Unchanged at 76. No suite pins `KIT_VERSION` or a moved minor.

## 3g. Contract delta (releasing.md step 8 duties for v1.135.0)

- **Re-pinned minors:** none. `grep -rnE 'MINOR|Core.*21|Widgets.*32|WidgetsHeader|OptionsComposeMaster' tests/*.lua` finds no pin on Core 21, Widgets 32, WidgetsHeader 6 or OptionsComposeMaster 3.
- **The tooltip sentence:** the plain *Lock frame* sentence moved to "Stop the frame being dragged or resized." This addon sets `lockIsPreview = true`, so its row carries the preview sentence, which did not move; `tests/test_schema.lua:903` still pins it and stays green.
- **CoreSetup stubs:** `core/CoreSetup.lua`'s fallback fills `NS` members, not a stub of the Core library table, and `tests/test_surface_parity.lua` compares it with the live `NS` publications only, so it gains no `SyncResizeGrips`.
- **Footer inset:** the addon builds no `W.Footer` with a grip, so the "grip's corner given back while hidden" change does not reach it.

No blocker.

## 3h. Tags vendored and never recorded

None: v1.134.0 has its bundle (`../2026-12-15-v1.134.0/`).

## 3i/3j. Icons

Declaration unchanged; the prune removed the 362 voice-pack files again (sounds none). No test assumes the whole icon folder.
