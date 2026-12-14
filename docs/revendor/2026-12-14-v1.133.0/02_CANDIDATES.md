# 02 Candidates: LibKa0s v1.132.0 -> v1.133.0

Sources: `git -C ../LibKa0s log --oneline v1.132.0..v1.133.0` (4 commits), the v1.133.0 `CHANGELOG.md` block and `docs/api/DebugLog/version-24.17.2.6-docs.md` at the tag.

## Class A: reached this addon on the re-vendor alone (delivered, not offered)

| Item | What it does here | Evidence |
|---|---|---|
| LK-139, DebugLogWindow 6 | `/at debug`'s console carries the stock minimize mark and folds to its title bar for the session. Its art needs `expand` and `minimise` declared (01_DELTA, blocker). | v1.133.0 `CHANGELOG.md`, *The debug console folds to its title bar* |

## Class B: host change required

None. The minimize rule (WowAddonStandards `standalone-windows`, STD-31) has no adopting surface here: the bars are HUDs with no title band and the copy window is a copy box, both carved out by ruling D7 of `M6_MINIMIZE_ROLLOUT.md`; the console is the library's (D9).

## Class C: whole-module adoption

No major is new.
