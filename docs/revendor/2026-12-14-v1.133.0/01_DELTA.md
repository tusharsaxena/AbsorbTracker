Delta: LibKa0s v1.132.0 -> v1.133.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.133.0 LibKa0s testkit tools` (tag object 3607ab4c, commit 07813e50). The tag is local only and is pushed at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/M6_MINIMIZE_ROLLOUT.md`, item RV133-AT (branch `feat/2026-12-13-issue-batch`), following `/dev-copilot:wow-revendor-libka0s` 2.30.0 non-interactively: the run's brief decides adoption (none here) with no owner interview, and this run makes no GitHub writes.

## Step 0. Pre-flight (this addon's row)

```
AbsorbTracker  2026-12-13-v1.132.0  base v1.131.1  ok
```

Base correction: none. The other roster rows are each sibling's own RV133 item.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `47:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.132.0 (MIT).` Before the copy, `diff -rq --strip-trailing-cr <v1.133.0>/testkit tests/_kit` was empty and `diff -rq --strip-trailing-cr <v1.133.0>/LibKa0s libs/LibKa0s` listed only `DebugLogWindow.lua` and the undeclared icons and voice packs (`media/`). Base **v1.132.0**.

`git -C ../LibKa0s log --oneline v1.132.0..v1.133.0` -> 4 commits: `183b1cdf` LK-139 characterization, `cd765532` LK-139 the fold (DebugLogWindow minor 6), `39231f1e` LK-139 v1.133.0, `07813e50` the release record.

## 3b/3c. Minors

| File | old | new |
|---|---|---|
| `DebugLogWindow.lua` | `WINDOW_MINOR = 5` | `WINDOW_MINOR = 6` |

`LibKa0s-DebugLog-1.0` key 24.17.2.6. No file added or removed, no major new, no `NEEDS_*` floor rises, no cross-major skew.

## 3d. Diffs

Payload: one file, `LibKa0s/DebugLogWindow.lua` (93 insertions, 10 deletions). Kit: no change (revision 75 both sides). After the copy, `git diff --stat` shows only that file under `libs/`, so no line-ending drift.

## 3e. Consumption map

DebugLog is consumed (`core/DebugLogSetup.lua:14`). Every other major is unchanged from the v1.132.0 bundle's map.

## 3f. Kit revision

`Kit.VERSION = 75` on both sides; nothing re-pins. No suite here pins `MODULES.DebugLogWindow`, `titleBarOffsets`, the console's title-bar order or its minimum width (`grep -rnE 'MODULES\.DebugLog|WINDOW_MINOR|titleBarOffsets|KIT_VERSION' tests | grep -v /_kit/` finds nothing), so none of the re-pins the v1.133.0 `CHANGELOG.md` names for Bank Ledger, Panel Master or Loot History applies here.

## 3g. Contract delta

**DebugLogWindow 5 -> 6 (LK-139):** the console's title bar passes `HeaderButtons` the stock `spec.minimize`, so it reads Copy, Clear, minimize, (settings,) close, and one `W.Fold` folds the window to its title bar for the session. Two new frame fields, `f.fold` and `f.minimizeButton`. Nothing to adopt; every console carries it from the copy on.

### Blocker: the mark's art is drawn from this addon's pruned copy

`WidgetsHeader.lua`'s `setMinimized` sets the art `minimise` (expanded) or `expand` (folded) through `Media.Icon(owner, ...)`, out of the host's copy. The tag's `docs/releasing.md` table *Library-drawn icons are the host's to declare* does not list the pair yet, and a pruned icon still answers a path, so the mark would draw blank. Fixed in the re-vendor commit: the `LibKa0s icons:` line gains `expand` and `minimise`, `tests/test_mediasetup.lua`'s draw-set list (which pins the line both ways and went red on the change) gains both with a comment naming the console, and a new `tests/prose_waivers.lua` waives `minimis` in `CLAUDE.md` and `tests/test_mediasetup.lua` only, since `minimise` is the library's catalog key (localization-§5). The table gap is an `[upstream]` note for LibKa0s.

## 3h. Tags vendored and never recorded

None: v1.132.0 has its bundle (`../2026-12-13-v1.132.0/`).

## 3i. The icon declaration

Updated (see the blocker): `LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, expand, eye, info, minimise, move, ph:question, reset, settings, volume-high.` Both new names are Open Iconic marks (`media/icons/CREDITS.txt` lists only `dash.tga` among the non-Open-Iconic marks), so no new license file and no new credit set; the README's Open Iconic credit now names the console's minimize mark.

## 3j. Tests that assume the whole icon folder

Unchanged from the v1.132.0 bundle: none.
