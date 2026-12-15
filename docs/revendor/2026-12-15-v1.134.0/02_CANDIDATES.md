# 02 Candidates: LibKa0s v1.133.0 -> v1.134.0

Sources: `git -C ../LibKa0s log --oneline v1.133.0..v1.134.0`, the v1.134.0 `CHANGELOG.md` block, `docs/api/Widgets/version-32.4.7.19.3.8.8.9.6.2.3.1.1-docs.md` and `docs/api/Options/version-41.5.48.4.7.2.9.19.3.2.4.22.3.13.7.5.8.9.14.3.1.2.5.2-docs.md` at the tag, and the run's host brief (Ka0sAddonsCommonTasks `docs/2026-12-15-FADE_AND_FOLDED_MARKER/plan-data/api-brief.md`).

## Class A: reached this addon on the re-vendor alone (delivered, not offered)

| Item | What it does here | Evidence |
|---|---|---|
| LK-FADE, library windows | `/at debug`'s console, the copy window, the perf panel and the sim step panel fade in and out with the library defaults (on, 0.2 s, 0.2 s) until FF-2 registers this addon's config. | v1.134.0 `CHANGELOG.md`, *Every library-built window routes through it* |

## Class B: host change required

| Item | What it asks | Decided by |
|---|---|---|
| LK-FADE, the host toggle | `W.RegisterFade(addonName, ...)`, `O.FadeRows{ base = "general" }` on a General > Window tab, the three defaults in `defaults/` | plan calls C1, C2 (FF-2) |
| LK-FADE, the host's displays | the six bars' show and hide through `W.FadeShow` / `W.FadeHide`, the bar opacity stated as the fader's resting alpha | plan calls C3-C5, C8 (FF-2) |
| LK-FOLD, `spec.marker` | replace a hand-built folded mode word | plan call C6: no hand-built word here (no `W.Fold`, no `modeBadge`), so nothing (FF-3) |

## Class C: whole-module adoption

No major is new.
