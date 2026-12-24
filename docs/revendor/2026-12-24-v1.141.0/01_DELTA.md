Delta: LibKa0s v1.140.1 -> v1.141.0

Item PRR-LK (AbsorbTracker) of the Ka0sAddonsCommonTasks pre-release remediation run, branch
`feat/2026-12-24-pre-release-remediation`. Payload taken from the pushed tag v1.141.0 (commit `93ce128f`):
`git -C ../LibKa0s archive v1.141.0 LibKa0s testkit tools | tar -x -C <scratch>/new`.

## Pre-flight (Step 0, this addon)

Newest single-tag bundle `2026-12-23-v1.140.1` states base v1.140.0; the provenance line at `7758064^` (the
parent of its re-vendor commit) names v1.140.0 (`git show 7758064^:CLAUDE.md | grep 'Bundles'`). ok, no base
correction.

## 3a. Claimed version, and the base

- `grep -n '[Bb]undles' CLAUDE.md` -> `Bundles [LibKa0s](...) v1.140.1 (MIT).`
- Last payload commit: `git log -1 --format=%H -- libs/LibKa0s tests/_kit` -> `7758064 LN-RV2-AbsorbTracker: re-vendor
  LibKa0s v1.140.1`, whose CLAUDE.md names v1.140.1. No provenance roll since (`git log 7758064..HEAD -- CLAUDE.md` empty).
- Base: **v1.140.1**. `git -C ../LibKa0s log --oneline v1.140.1..v1.141.0`: `df4c0da9` (merge of the v1.140.x branch),
  `efb3c099 LK-TOY-1`, `e26471e9 LK-TOY-REL`, `93ce128f LK-TOY-REC`.
- `git -C ../LibKa0s diff --stat v1.140.1 v1.141.0`: payload files `LibKa0s/ForeverDB.lua`, new
  `LibKa0s/ForeverDBSpots.lua`, `LibKa0s/LibKa0sForever.xml`; no `testkit/` change.

## 3b. Actual version

Every `[A-Z_]*MINOR` constant in `libs/LibKa0s/*.lua` equals the v1.140.1 tag's (`diff -rq` of the v1.140.1 extract
against the vendored copies shows only the Forever-pruned files and the undeclared icons). Claim and bytes agree.

## 3c. Per-file minor delta

Every file `LibKa0s.xml` (v1.141.0) lists: old == new (the loop over the tag's XML printed no difference). The only
moves are in `LibKa0sForever.xml` files, which this addon prunes (`forever: no`):

| File | v1.140.1 | v1.141.0 |
|---|---|---|
| ForeverDB.lua | `LibKa0s-ForeverDB-1.0`, 10 | 11 |
| ForeverDBSpots.lua | (new) | `SPOTS_MINOR = 1` |

No cross-major skew.

## 3d. Diffs

Before the copy, content and bytes against the vendored tree differ only by `Only in <scratch>` lines for the
undeclared icons and the seven `LibKa0sForever.xml` files (the declarations working). After the copy and prune,
see `05_SUMMARY.md`.

## 3e. Consumption map

Non-vendored lookups: Bus, Core, Skin, DebugLog, Env, Launcher, Lifecycle, Media, Perf, Widgets (core/), Sim
(modules/), Options, Schema, Slash (settings/). No lookup of `LibKa0s-ForeverDB-1.0` outside tests that only list
its idle-frame name (`tests/test_disabled.lua:76`).

## 3f. Kit revision

`Kit.VERSION = 81` in both the tag's `testkit/framework.lua:20` and `tests/_kit/framework.lua:20`; `diff -rq` of the
kit is empty. The pairing rule is satisfied by the whole-folder copy.

## 3g. Contract delta

No consumed major moved a minor, so there is no contract to read. The v1.141.0 *What a consumer owes* list concerns a
host that loads ForeverDB files by name, pins ForeverDB 10 or stubs the ForeverDB table; this addon does none of
these (`grep -rn ForeverDB tests/*.lua`: only `tests/run.lua:411` comment and `tests/test_disabled.lua:71,76`, the
idle-frame name, unpinned). **Blockers:** none.

## 3h. Unrecorded vendored tags

Horizon 2026-08-25; the vendored-minus-recorded listing is empty. No span bundle.

## 3i. Icon declaration

`LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, expand, eye, info, minimise, move,
ph:question, reset, settings, volume-high.` is the next line under the provenance line: kept as it stands (the tag
adds or removes no icon).

## 3j. Tests assuming the whole icon folder

`tests/test_optionssetup.lua:611` opens `info.tga` (declared); `tests/test_mediasetup.lua:158` iterates the
declaration, not `lib.ICONS`. No blocker.

## 3k. Forever declaration

`forever: no` (one line). The tag's `LibKa0sForever.xml` lists ForeverDB.lua, ForeverDBCreatures.lua,
ForeverDBLoad.lua, ForeverDBSpots.lua, Recipes.lua, RecipesForever.lua, GatherNodes.lua; none is also in
`LibKa0s.xml`. Code check (`grep -rnE 'ForeverDB|Recipes|GatherNodes' --include='*.lua' --exclude-dir=libs
--exclude-dir=_kit`): comments and a frame-name table only, so `no` is right. TOC: `AbsorbTracker.toc:29` loads
`libs\LibKa0s\LibKa0s.xml` and names no `LibKa0sForever.xml`; nothing to change. The tag's
`tools/prune-icons.lua` reads the forever line, so its run prunes the seven files.
