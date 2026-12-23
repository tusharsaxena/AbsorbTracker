Delta: LibKa0s v1.139.1 -> v1.140.0

Item LN-RV-AbsorbTracker of Ka0sAddonsCommonTasks `docs/2026-12-23-LOAD_NOTICES/`: the re-vendor that carries LN-LK-01
(the load-time announcer) into Absorb Tracker. A re-vendor only: no adoption interview, no issue filed. The announcer is
adopted by Item Search, TradeCraft, Loot History and Drop Watcher alone; this addon takes the bytes.

## Step 0: the newest bundle's base

`docs/revendor/2026-12-22-v1.139.1/01_DELTA.md` line 1 states `v1.139.0 -> v1.139.1`; the provenance line
at the parent of the v1.139.1 re-vendor named v1.139.0. Result: `ok`. No base correction.

## 3a. Claimed version, and the base

    grep -n '[Bb]undles' CLAUDE.md
    -> Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.139.1 (MIT).

The last payload commit's CLAUDE.md (`git log -1 -- libs/LibKa0s tests/_kit`) names v1.139.1. Base: **v1.139.1**.

    git -C ../LibKa0s log --oneline v1.139.1..v1.140.0
    -> 2aebed8f LN-LK-REC: v1.140.0's release record (...)
       afe69995 LN-LK-REL: v1.140.0
       2025ef26 LN-LK-01: the load-time announcer (Stepper 2, ForeverDBLoad 3, ForeverDBCreatures 4, Recipes 4)
       (plus the v1.139.1 merge and its docs sync)

The tag is local only (`v1.140.0`, commit `2aebed8f`; not pushed).

## 3b. Actual version

The vendored minors before the copy were v1.139.1's (Stepper 1). Line and bytes agreed.

## 3c. Per-file minor delta

| File | old | new |
|---|---|---|
| `Stepper.lua` | `MINOR = 1` | `MINOR = 2` |
| `ForeverDBLoad.lua` | `LOAD_MINOR = 2` (not shipped here) | `LOAD_MINOR = 3` |
| `ForeverDBCreatures.lua` | `CREATURES_MINOR = 3` (not shipped here) | `CREATURES_MINOR = 4` |
| `Recipes.lua` | `MINOR = 3` (not shipped here) | `MINOR = 4` |

Every other file in `LibKa0s.xml` and `LibKa0sForever.xml` is byte-identical. The three Forever data files
are listed in `LibKa0sForever.xml` and removed by the prune under `LibKa0s forever: no.`. No cross-major skew.

## 3d. Diffs

Before the copy, `diff -rq --strip-trailing-cr` against the v1.140.0 extract showed `Stepper.lua differ` and
only what the declarations prune (undeclared icons, the voice-pack files, the Forever data files). After the
copy both payloads match the extract; the prune then removed exactly what the copy brought back.

## 3e. Consumption

Absorb Tracker looks up no LibKa0s-Stepper-1.0 directly (`grep -rn Stepper --include=*.lua` outside `libs/` and `tests/`: nothing); the library's own idle queue (Options font preload, picker warm) runs on it, and with no announcer host the new seam is inert. ForeverDB and Recipes are not shipped (`LibKa0s forever: no.`).

## 3f. Kit revision

81 at both tags (the testkit did not move); the payloads move together.

## 3g. Contract delta

`docs/api/Stepper/version-2-docs.md`: `Stepper.Announce` and the descriptor's `announce` / `host` fields are
additive; with no host registered every call returns at once and allocates nothing, and `st:Stats()` gains
`paused`. No existing member changes what it does. **Blockers: none.** The library's *What a consumer owes*
names re-pins (Stepper 1, ForeverDBCreatures 3, ForeverDBLoad 2, Recipes 3, and a Stepper stub under
`Kit.assertSurfaceParity` adding `Announce`, `ANNOUNCE_LINGER`, `ANNOUNCE_JOBS`, `ANNOUNCE_STRINGS`).

## 3h. Unrecorded tags

None: every tag the addon vendored has a bundle.

## 3i / 3j. Declarations and whole-folder tests

`LibKa0s icons:` (15 names) and `LibKa0s forever: no.` kept as they stand. No suite assumes the whole icon folder.
