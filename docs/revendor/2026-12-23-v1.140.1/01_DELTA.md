Delta: LibKa0s v1.140.0 -> v1.140.1

Item LN-RV2-AbsorbTracker of Ka0sAddonsCommonTasks `docs/2026-12-23-LOAD_NOTICES/`: the re-vendor that carries LN-LK-02 (the
load-time notice is the end line alone) into Absorb Tracker. A re-vendor only: no adoption interview, no issue filed. The
announcer is adopted by Item Search, TradeCraft, Loot History and Drop Watcher alone; this addon takes the bytes.

## Step 0: the newest bundle's base

`docs/revendor/2026-12-23-v1.140.0/01_DELTA.md` line 1 states `v1.139.1 -> v1.140.0`; the provenance line at the
parent of the v1.140.0 re-vendor (`bd24354`, `git log -S'v1.140.0 (MIT)' -- CLAUDE.md`) named v1.139.1. Result: `ok`.
No base correction.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.140.0 (MIT).

The last payload commit's CLAUDE.md (`git log -1 -- libs/LibKa0s tests/_kit`) names v1.140.0. Base: **v1.140.0**.

    git -C ../LibKa0s log --oneline v1.140.0..v1.140.1
    -> 7f201247 LN-LK-REC2: v1.140.1's release record (...)
       b5490300 LN-LK-REL2: v1.140.1
       3283712e LN-LK-02: the load-time notice is the end line alone (Stepper 3)

The tag is local only (`v1.140.1`, commit `7f201247`, tag object `23162f9d`; `git ls-remote --tags origin v1.140.1` prints nothing).

## 3b. Actual version

The vendored minors before the copy were v1.140.0's (Stepper 2). Line and bytes agreed.

## 3c. Per-file minor delta

| File | old | new |
|---|---|---|
| `Stepper.lua` | `MINOR = 2` | `MINOR = 3` |

Every other file in `LibKa0s.xml` is byte-identical (`git -C ../LibKa0s diff --stat v1.140.0 v1.140.1 -- LibKa0s testkit`:
`LibKa0s/Stepper.lua` only). No cross-major skew.

## 3d. Diffs

Before the copy, `diff -rq --strip-trailing-cr` against the v1.140.1 extract showed `Stepper.lua differ` and only
what the declarations prune (undeclared icons, the voice-pack files, the Forever data files). After the whole-folder
copy both payloads matched the extract with no difference; the prune then removed exactly what the copy brought back.

## 3e. Consumption

The release changes what `Stepper.Announce` prints (the end line only; `ANNOUNCE_STRINGS.ANNOUNCE_START`, the
next-frame flush timer and the private `__announceFlush`, `armFlush` and `startLine` are deleted). Absorb Tracker
registers no announcer host, so the seam stays inert here: nothing printed before, nothing printed now.

## 3f. Kit revision

81 at both tags (the testkit did not move); the payloads move together.

## 3g. Contract delta

`docs/api/Stepper/version-3-docs.md` and the new *Moving to version 3* section of `version-2-docs.md`: the member
list is unchanged (`members-3.json` lists the members `members-2.json` does); only `ANNOUNCE_STRINGS`'s contents
and the printed lines change. **Blockers: none.** Re-pins: none needed. No suite in this addon pins Stepper 2, its
MODULES set or a `Stepper 2` running-majors header, and none names a start line:

    grep -rnE "Stepper ?[0-9]|Stepper\", *[0-9]|ANNOUNCE_START|Indexing:" . --include='*.lua' --include='*.md' \
      --exclude-dir=libs --exclude-dir=_kit --exclude-dir=revendor --exclude-dir=automated-tests
    -> (nothing)

## 3h. Unrecorded tags

None: every tag the addon vendored has a bundle.

## 3i / 3j. Declarations and whole-folder tests

`LibKa0s icons:` and `LibKa0s forever: no.` kept as they stand. No suite assumes the whole icon folder.
