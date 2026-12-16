# 02 Candidates: LibKa0s v1.134.0 -> v1.135.0

Sources: the v1.135.0 `CHANGELOG.md` block, `docs/releasing.md` step 8 at the tag, and the run's grip brief (Ka0sAddonsCommonTasks `docs/2026-12-15-OWNER_FEEDBACK_ROUND8/plan-data/grip-brief.md`).

## Class A: reached this addon on the re-vendor alone

| Item | What it does here |
|---|---|
| Core 22 / WidgetsHeader 7 / Widgets 33 | Nothing visible: the library windows' grips pass no `isLocked` (they have no lock), so they behave as before. |
| OptionsComposeMaster 4 | The plain *Lock frame* sentence; this addon uses the preview sentence, unchanged. |

## Class B: host change required

| Item | What it asks | Decided by |
|---|---|---|
| `MakeResizable`'s `isLocked` + `SyncResizeGrips` | pass the lock, sync on lock change, delete hand-rolled grip lock plumbing | brief: "all others: no grip of their own, re-vendor only". Verified: no host `MakeResizable`, `resizeGrip`, `StartSizing`, `SetResizable`, `gripShown`, `SetGrip` or `opts.resize` outside `libs/` and `tests/_kit/`. Nothing to adopt (R8B-GRIP skipped). |

## Class C: whole-module adoption

No major is new.
