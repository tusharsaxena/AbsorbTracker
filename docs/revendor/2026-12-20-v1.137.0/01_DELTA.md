Delta: LibKa0s v1.135.0 -> v1.137.0

Recorded before the commit. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.137.0 LibKa0s testkit tools` (tag object 19be9735, commit 3a37d229). The tag is local only (`git -C ../LibKa0s ls-remote --tags origin v1.137.0` prints nothing) and is pushed at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/` (item PL-RV-AbsorbTracker, `M4_REVENDOR_STEP.md`, branch `feat/2026-12-19-perf-loads-windows`), following `/dev-copilot:wow-revendor-libka0s` 2.31.2 non-interactively: the run's plan decides adoption (steps 2-3, PL-R-AbsorbTracker), with no owner interview and no GitHub writes.

## Step 0. Pre-flight (this addon)

Newest single-tag bundle `2026-12-16-v1.135.0` states base v1.134.0; the provenance line before its re-vendor commit `b9da496` names v1.134.0. ok. (The roster-wide table is out of this worker's scope: one addon per worker.)

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `48:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.135.0 (MIT).` The last payload commit, `git log -1 --format=%h -- libs/LibKa0s tests/_kit` -> `b9da496`, left the line at v1.135.0. `diff -rq <v1.135.0>/testkit tests/_kit` was empty; `diff -rq <v1.135.0>/LibKa0s libs/LibKa0s` listed only the undeclared icons and the pruned voice packs (`media/sounds/callout`). Base **v1.135.0**.

`git -C ../LibKa0s log --oneline v1.135.0..v1.137.0` -> 41 commits (v1.136.0: NS-LK-01 .. NS-FIX-11, the ForeverDB creature lookups for Item Search; v1.137.0: PL-LK-146 .. PL-LK-R2, this run's library half). `git -C ../LibKa0s diff --stat v1.135.0 v1.137.0 -- LibKa0s testkit` -> 33 files changed, 5520 insertions, 417 deletions.

## 3b/3c. Minors

Line and bytes agreed before the copy (3a's payload match). Per-file, by `LibKa0s.xml` at the tag:

| File | old | new |
|---|---|---|
| `Stepper.lua` | (new) | 1 |
| `ForeverDB.lua` | 6 | 8 |
| `ForeverDBCreatures.lua` | (new, v1.136.0) | 2 |
| `ForeverDBLoad.lua` | (new) | 1 |
| `VerdictScore.lua` | 1 | 3 |
| `VerdictGear.lua` | 2 | 4 |
| `FeedPreview.lua` | 3 | 4 |
| `Skin.lua` | 19 | 20 |
| `Widgets.lua` | 33 | 34 |
| `WidgetsSearchBox.lua` | (new) | 1 |
| `WidgetsLoading.lua` | (new) | 1 |
| `WidgetsVirtualList.lua` | (new) | 1 |
| `DebugLog.lua` | 25 | 26 |
| `DebugLogDiagnostics.lua` | 17 | 18 |
| `DebugLogTiming.lua` | (new) | 1 |
| `Options.lua` | 41 | 42 |
| `OptionsTabbed.lua` | 3 | 4 |
| `OptionsScroll.lua` | 13 | 14 |
| `OptionsSkinPicker.lua` | 14 | 15 |
| `OptionsSkinPickerQueue.lua` | 3 | 4 |
| `OptionsMedia.lua` | 5 | 6 |
| `IconBrowserSources.lua` | 1 | 2 |
| `IconBrowser.lua` | 5 | 6 |

Seven payload files added, one major new (`LibKa0s-Stepper-1.0`), none removed, no `NEEDS_*` floor raised past what the payload carries. No cross-major skew: the whole folder moves.

## 3d. Diffs

After the copy, before the prune: `diff -r --strip-trailing-cr` empty for both payloads, `diff -rq` (bytes) empty for both. After the prune the only differences are the undeclared icons and the 362 voice-pack files (`LibKa0s sounds:` absent, read as none).

## 3e. Consumption map

28 majors looked up in addon code (Core 60 sites, Skin 40, Widgets 37, Options 26, Compat 16, Media 15, Tooltip 13, Verdict 10, IconBrowser 4, ...). ForeverDB is not looked up by the addon: the one hit the grep shows is this commit's own `tests/test_disabled.lua` (3g item 4). Moved and consumed: Options, Widgets, Skin, DebugLog, Verdict, Feed, IconBrowser. Stepper is new and not looked up (adoption candidate). No `__Attach*` site in the addon (`grep -rn '__Attach' --include='*.lua' --exclude-dir=libs --exclude-dir=_kit .` empty).

## 3f. Kit revision

76 -> 78, in the same commit as the library (the pairing rule: both payloads move together).

## 3g. Contract delta / Blockers

Read against the tag's CHANGELOG "What a consumer owes" lines for v1.136.0 and v1.137.0, intersected with the consumed majors:

1. **Kit suite inventory (kit 78):** `tests/_kit/test_foreverdb_loads.lua` arrives and the inventory fails until it is declared. Fixed: one line in `tests/run.lua`'s suites list. The suite passes (the addon has no ForeverDB load of its own).
2. **DebugLog stub parity (DebugLog 26, DebugLogDiagnostics 18, DebugLogTiming 1):** the degraded console stub in `core/DebugLogSetup.lua` lacked `CancelReport`, `OpenTimer`, `TimingNote`, `TimingSection`, `Timings`, `WatchLongFrames`; `tests/test_surface_parity.lua` went red. Fixed: inert members (CancelReport answers 0, OpenTimer a timer whose Mark/Done do nothing).
3. **Options stub parity (OptionsTabbed 4):** `ViewSwitch` and `ForgetTabs` missing from `settings/OptionsSetup.lua`'s stub. Fixed: ViewSwitch runs `fn(ctx)`, ForgetTabs is a no-op (the changelog puts both on every degraded stub).
4. **New library event frames (Stepper 1, ForeverDBLoad 1):** `LibKa0s-ForeverDB-1.0`'s load scheduler frame (made at file load) hears PLAYER_ENTERING_WORLD until it first fires; `tests/test_disabled.lua` cases 3 and 6 counted it as a survivor of the stand-down. Not an addon registration. Fixed in the suite's `bringUp`, the same way it already settles the Skin library's login retry frame: deliver the one PLAYER_ENTERING_WORLD a real session has delivered to `Stepper.__idleFrame` and `ForeverDB.__loadFrame`, then drain timers as before.
5. **SearchBox debounce (Widgets 34 / WidgetsSearchBox 1):** no `W.SearchBox` in the addon (`grep -rn SearchBox --include='*.lua' core modules settings` empty). Nothing to do.
6. **Skin:Repaint shown frames only (Skin 20):** no suite reads a hidden frame's paint after a skin change; the skin suites stayed green. Nothing to do.
7. **ForeverDB vendorInfo `limited`, Verdict scorer caching:** the addon reads neither (no ForeverDB lookup in addon code). Nothing to do.

All four blockers fixed in the re-vendor commit.

## 3h. Tags vendored and never recorded

None (the 3h listing printed nothing). v1.136.0 was never vendored here, so it needs no record; this bundle's range covers it.

## 3i/3j. Icons

`LibKa0s icons:` line unchanged (15 names), the next line under the provenance line. The tag's `tools/prune-icons.lua` kept the declared icons and removed the voice packs (`sounds none (no LibKa0s sounds: line); kept 0 file(s), removed 362`). No test assumes the whole icon folder (`tests/test_mediasetup.lua` and `tests/test_optionssetup.lua` read declared names only).
