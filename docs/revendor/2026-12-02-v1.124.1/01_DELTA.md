Delta: LibKa0s v1.124.0 -> v1.124.1

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.124.1 LibKa0s testkit tools` (tag commit 2189d2e0, pushed: `git -C ../LibKa0s ls-remote --tags origin v1.124.1` prints it). Run under item RV1241-AT of Ka0sAddonsCommonTasks `docs/2026-12-02-LIBKA0S_V1_124_1_HOTFIX/` (Steps 0-4 and 8 of `/dev-copilot:wow-revendor-libka0s` 2.13.0, non-interactive). The release changes only private number readers, so there is nothing to adopt and no interview.

## Step 0. Pre-flight

The newest single-tag bundle, `2026-12-01-v1.124.0`, states base v1.113.0; `git show 90a56b8^:CLAUDE.md` (the commit before its re-vendor, RV124-AT) names v1.113.0. ok.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `47:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.124.0 (MIT).` The last commit touching either payload, `git log -1 --format=%H -- libs/LibKa0s tests/_kit` -> `90a56b8` (RV124-AT), leaves the line at v1.124.0. `diff -rq` of the v1.124.0 extract against `libs/LibKa0s` is clean apart from the undeclared icons and the voice pack (no sounds line), and against `tests/_kit` it is clean. Base v1.124.0. Base correction: none.

`git -C ../LibKa0s log --oneline v1.124.0..v1.124.1` -> 6 commits (the SD124-LK doc sync, the WidgetsDragPlace 2 fix, the payload-wide reader fix, its review follow-up and two merges). `git -C ../LibKa0s diff --stat v1.124.0 v1.124.1` -> 29 files changed, 4699 insertions(+), 101 deletions(-); most of it is the three new API documents under `docs/api/`, which do not ship.

## 3b/3c. Minors

The vendored minors match v1.124.0 file for file (3b). Files whose constant moves, from the tag's `LibKa0s.xml` (3c loop); every other file is unchanged:

| File | Old | New |
|---|---|---|
| WidgetsDragPlace.lua | PLACE_MINOR 1 | PLACE_MINOR 2 |
| Feed.lua | MINOR 3 | MINOR 4 |
| FeedModel.lua | MODEL_MINOR 5 | MODEL_MINOR 6 |
| FeedRow.lua | ROW_MINOR 4 | ROW_MINOR 5 |
| FeedRowFit.lua | FIT_MINOR 1 | FIT_MINOR 2 |
| FeedInput.lua | INPUT_MINOR 2 | INPUT_MINOR 3 |
| FeedPreview.lua | PREVIEW_MINOR 1 | PREVIEW_MINOR 2 |
| Callout.lua | MINOR 6 | MINOR 7 |

Version keys: Widgets `31.4.7.18.3.8.8.7.3.2.1` -> `31.4.7.18.3.8.8.7.3.2.2`, Feed `3.5.4.1.2.1` -> `4.6.5.2.3.2`, Callout `6.1.1.6` -> `7.1.1.6`. No file is added or removed, no consumer file is behind (no skew), and no `NEEDS_*` floor rises.

## 3d. Diffs

Before the copy, `diff -rq --strip-trailing-cr` of the v1.124.1 extract against `libs/LibKa0s` differs in exactly the eight files above (plus the undeclared `media/icons` and `media/sounds` lines); against `tests/_kit` it is empty. Both sides are CRLF on disk (`git check-attr eol` -> crlf). The after-copy result is in `05_SUMMARY.md`.

## 3e. Consumption

`grep -rnoE 'LibStub\("LibKa0s-(Widgets|Feed|Callout)-1\.0", true\)' . --include='*.lua' | grep -v /libs/ | grep -v /tests/` -> `core/WidgetsSetup.lua:29` only. This addon consumes Widgets, and through the place spec it adopted at PS-AT it runs the WidgetsDragPlace reader on all three bars. Feed and Callout are not consumed.

## 3f. Kit

`Kit.VERSION` 68 -> 68 (`grep -n 'Kit.VERSION' <extract>/testkit/framework.lua tests/_kit/framework.lua`). The kit is byte-identical at both tags. Both payloads still move together by construction (the v1.9.0 pairing rule).

## 3g. Contract delta

Read for Widgets, the one moved major this addon consumes (3c x 3e): `diff` of `docs/api/Widgets/version-31.4.7.18.3.8.8.7.3.2.1-docs.md` (v1.124.0) against `version-31.4.7.18.3.8.8.7.3.2.2-docs.md` (v1.124.1). Only the header table and a new "What changed at this version" section move. The section states, at v1.124.1 `docs/api/Widgets/version-31.4.7.18.3.8.8.7.3.2.2-docs.md:21`, "No member, field or default changes", and at `:27` "What a consumer owes at its re-vendor: nothing in code". It names AbsorbTracker among the six place-spec hosts that re-run their unlock smoke checks. `members-31.4.7.18.3.8.8.7.3.2.2.json` differs from the previous members file only in the version key and the WidgetsDragPlace minor.

A secret extent or screen edge now reads as "does not read" (the natural width, no flip, no recorded drop) instead of raising. Minor 1 intended that behaviour, so for this addon's bars it is a fix that arrives for free.

`grep -rn '__Attach' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` -> nothing. No host-supplied member's call site moves.

### Blockers

None.

### Pins

`grep -rnE 'PLACE_MINOR|DragPlace|31\.4\.7|4\.6\.5|7\.1\.1\.6|Feed|Callout|MODULES\.' tests --include='*.lua' | grep -v '^tests/_kit/'` -> nothing, so no suite pins a moved minor or version key. `grep -rnE 'v?1\.124\.[0-9]'` over the non-frozen docs finds the CLAUDE.md provenance line, which rolls in the copy commit. It also finds `docs/smoke-tests.md:157`, `:299` and `:459`, which record the release each check was added in (PS-AT, v1.124.0), not the bundled version. Those stay.

## 3h. Unrecorded tags

The 3h listing (vendored since the store's horizon `2026-08-25`, minus recorded) prints nothing. No span bundle.

## 3i. Icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> line 48, directly under the provenance line: `chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, settings, volume-high.` Kept as written. The icon catalog does not move in this range. No sounds line, so no voice pack ships. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop for a name the host forgot to declare.

## 3j. Whole-folder icon tests

Unchanged since the v1.124.0 bundle: `tests/test_mediasetup.lua` builds a name set from `lib.ICONS` and opens only declared names, and `tests/test_optionssetup.lua` opens `info.tga`, which is declared. Nothing assumes the whole folder.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit`: nothing.
