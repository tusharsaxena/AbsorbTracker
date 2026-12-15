Delta: LibKa0s v1.133.0 -> v1.134.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.134.0 LibKa0s testkit tools` (tag object e977ef52, commit a7d4b3a8). The tag is local only (`git ls-remote --tags origin v1.134.0` prints nothing) and is pushed at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-15-FADE_AND_FOLDED_MARKER/` (milestone M2, item FF-1, branch `feat/2026-12-15-fade-fold-marker`), following `/dev-copilot:wow-revendor-libka0s` 2.30.0 non-interactively: the run's plan (calls C1-C8) and host brief (`plan-data/api-brief.md`) decide adoption, with no owner interview and no GitHub writes.

## Step 0. Pre-flight (this addon's row)

```
AbsorbTracker  2026-12-14-v1.133.0  base v1.132.0  ok
```

Base correction: none. The other roster rows are each sibling's own FF-1.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `47:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.133.0 (MIT).` Before the copy, `diff -rq --strip-trailing-cr <v1.133.0>/testkit tests/_kit` was empty and `diff -rq --strip-trailing-cr <v1.133.0>/LibKa0s libs/LibKa0s` listed only the undeclared icons and the pruned voice packs. Base **v1.133.0**.

`git -C ../LibKa0s log --oneline v1.133.0..v1.134.0` -> 7 commits: `dae90103` LK-139 releasing.md icon row, `c0f12ea0` the issue-batch merge, `dad7f028` LK-FOLD, `0605e005` LK-FADE, `c3d7a6a8` LK-REV, `fda63234` LK-REL v1.134.0, `c80e28ef` the release gate splits, `a7d4b3a8` the release record.

## 3b/3c. Minors

| File | old | new |
|---|---|---|
| `WidgetsFade.lua` | (absent) | `FADE_MINOR = 1` |
| `WidgetsHeader.lua` | 5 | 6 |
| `WidgetsCopyWindow.lua` | 8 | 9 |
| `OptionsAppearance.lua` | 8 | 9 |
| `OptionsSkinPicker.lua` | 13 | 14 |
| `DebugLog.lua` | 24 | 25 |
| `ExportWindow.lua` | 1 | 2 |
| `PerfPanel.lua` | 14 | 15 |
| `SimPanelRender.lua` | 7 | 8 |
| `IconBrowser.lua` | 4 | 5 |
| `WaypointArrow.lua` | 4 | 5 |

Keys: Widgets 32.4.7.19.3.8.8.9.6.2.3.1.1, Options 41.5.48.4.7.2.9.19.3.2.4.22.3.13.7.5.8.9.14.3.1.2.5.2, DebugLog 25.17.2.6, Export 1.2, Perf 19.1.1.15, Sim 9.3.13.8, IconBrowser 1.3.5.1, WaypointArrow 5.3. One file added (`WidgetsFade.lua`, `LibKa0s.xml` loads it after `WidgetsFramePick.lua`); no major new, no `NEEDS_*` floor rises, no cross-major skew.

## 3d. Diffs

Payload: 12 library files and `LibKa0s.xml` (the `git diff --stat v1.133.0 v1.134.0 -- LibKa0s testkit` total is 15 files, 932 insertions, 44 deletions). Kit: `framework.lua` (revision 75 -> 76), `mock_base.lua` (`LIBKA0S_FADE_MODE = "instant"`), `README.md`.

## 3e. Consumption map

Widgets (`core/WidgetsSetup.lua`), Options (`settings/OptionsSetup.lua`), DebugLog (`core/DebugLogSetup.lua`), Perf (`core/PerfSetup.lua`) and Sim (`modules/Sim.lua`) are consumed and each moved. Export, IconBrowser and WaypointArrow are not reached by this addon. The harness loads the library from `LibKa0s.xml` (`tests/run.lua:23`), so the new file needs no runner line.

## 3f. Kit revision

`Kit.VERSION` 75 -> 76. No suite here pins `KIT_VERSION` or a `MODULES.*` minor (`grep -rnE 'MODULES\.|KIT_VERSION' tests/*.lua` finds nothing), so nothing re-pins.

## 3g. Contract delta

- **Library windows fade (DebugLog 25, WidgetsCopyWindow 9, PerfPanel 15, SimPanelRender 8):** `/at debug`'s console, the copy window, the perf panel and the sim step panel fade with the defaults from the copy on, and their `IsShown` answers are logical (false from the start of a fade-out). Host sites that read them: `core/PerfSetup.lua:107` (shows the console when it is not shown: a show during a fade-out now reverses it, which is the intent) and `modules/Diagnostics.lua:126` / `:345` (report lines, read-only). None hides and re-reads, so no blocker. Under the kit's instant mode every fade ends inside its call, so no suite moves.
- **WidgetsHeader 6:** `W.Fold`'s `spec.marker`. This addon calls no `W.Fold` (the bars are HUDs; the console's fold is the library's), so nothing to re-pin.
- **OptionsAppearance 9:** `O.FadeRows`, `lib.FadeRows`, `lib.FadeDefaults`, `lib.WINDOW_STRINGS`. Additive; adopted by FF-2.

No blocker.

## 3h. Tags vendored and never recorded

None: v1.133.0 has its bundle (`../2026-12-14-v1.133.0/`).

## 3i. The icon declaration

Unchanged: `LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, expand, eye, info, minimise, move, ph:question, reset, settings, volume-high.` v1.134.0's `docs/releasing.md` adds the `minimise`, `expand` row to *Library-drawn icons are the host's to declare* (the `[upstream]` note of the v1.133.0 bundle, now closed); both are already declared. The fade and the fold marker draw no icon.

## 3j. Tests that assume the whole icon folder

Unchanged from the v1.133.0 bundle: none.
