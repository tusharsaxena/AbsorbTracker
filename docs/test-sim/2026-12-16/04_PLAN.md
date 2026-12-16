# Test and sim mode re-look 2026-12-16: plan and ledger (Phase 2b)

Files 01 to 03 are frozen from approval on. Only this file's ledger moves.

- **Branch:** `feat/2026-12-16-pre-release` (the run's branch, already checked out).
- **Checked against:** standard v2.134.0, LibKa0s v1.135.0 (`LibKa0s-Sim-1.0` minor 9,
  `docs/api/Sim/version-9.3.13.8-docs.md`). Clients: `retail+forever`, so every gate runs under both kit
  profiles (`KA0S_KIT_CLIENT=forever` for the second).
- **Baseline gate at `5633b09`:** `ka0s-bounded lua tests/run.lua` 1272 passed, 0 failed, 1 skipped
  (1273) on Retail and on Forever; `ka0s-bounded luacheck .` 0 warnings / 0 errors in 101 files.
  Under `--jobs auto` the same tree reads 1268 passed, 4 failed on both clients: three
  `tests/test_data.lua` class-color cases and one `/at profile reset` log-line case lean on state an
  earlier suite left. That predates this run and is a side finding (SF-E below), not one of its rows;
  every case this run adds is checked to stand alone in its shard.

## The approved rows

TS-1 to TS-6, all six, as `03_FIX_LIST.md` words them. The owner's instruction (2026-12-16): *"update
test/sim mode data (we'll be releasing changes soon) for all addons that support it"*. The run lead's
computed task marked every row APPROVED under it. Commits carry the subject prefix `TS2-<n>:` (TS-1 is
`TS2-1:`), so they stay apart from the 2026-12-14 bundle's `TS-<n>:` commits.

## The owner's answers and Claude's calls

No one was available to answer the open decisions, so `03_FIX_LIST.md`'s *Claude's calls* stand:

1. TS-2 keeps the session across lock toggles; it does not refuse while unlocked.
2. TS-1 keeps the strip on a bar through its fade-out.
3. No new scenario and no new step.
4. No state words.
5. Smoke rows are tuned to 1.00 s fades and put the default back.
6. SIM-15 is left as it is.

Calls made during execution are recorded under the ledger.

## Left for later

None at the plan's start. A row that proves wrong or too costly is marked *Not done* below, with the
reason.

## Side findings added during execution

- **SF-E (tests, low).** Under `lua tests/run.lua --jobs auto` four cases fail on both clients at the
  baseline: *class color on a target bar is the TARGET's class*, *a MIRRORED focus bar reads the
  player's swatch*, *the background palette is per-unit too* (`tests/test_data.lua:45`) and */at profile
  reset logs one [Set] line* (seven lines: the shard's bars log their first `[Bar]` transitions under
  the reset). Serial runs are green. Left alone: the suites, not this run's rows.

## Ledger

An item is done when a commit whose subject starts `TS2-<n>: ` exists on the branch
(`git log --oneline --grep '^TS2-<n>:'`). A row's Commit is filled in by the next commit, so the last
row names its own subject.

| ID | Priority | Status | Commit |
|---|---|---|---|
| TS-1 | P1 | Done (seen red: *and still marked while it fades out*; the Widgets stub gains `FadeShown` here, which TS-6 then reads) | `f960a6b` |
| TS-2 | P1 | Done (seen red: *unlocking keeps the session*; `tests/test_sim.lua`'s *clearing the preview mid-sim* case is retitled, its assertion unchanged) | `710bfb1` |
| TS-3 | P3 | Done (pins, green on arrival; seen red under a planted bare `bar:SetShown(show)` before `FadeSetShown` in `NS.ApplyVisibility`, reverted) | `c49d1e9` |
| TS-4 | P3 | Done (a smoke row only; the Index moves with TS-5) | `3afb8a6` |
| TS-5 | P3 | Done (also carries SIM-16 and SIM-17, the smoke rows TS-1 and TS-2 owe, and `docs/module-map.md`'s `NS.SimStop`, `NS.ShowSimStrips`, `NS.SyncSimStrip` and `tests/test_sim.lua` lines; `docs/ARCHITECTURE.md`'s Documentation map already registers `docs/test-sim/`) | `TS2-5:` (this commit) |
| TS-6 | P3 | Done (seen red: *the panel docks beside the Target bar*; landed before TS-5 so the doc ripple and the regenerated counts land once; the stub's `FadeShown` came with TS-1) | `f184e39` |

Gate at the end of the run: `ka0s-bounded lua tests/run.lua` 1278 passed, 0 failed, 1 skipped (1279) on
Retail and on Forever; `ka0s-bounded luacheck .` 0 warnings / 0 errors in 101 files. Under `--jobs auto`
only SF-E's four baseline cases fail, on both clients; every case this run added passes in its shard.
The README badge and `docs/test-cases.md` read 1278.

### Calls made during execution

- **TS-1's shape.** `NS.ShowSimStrips(false)` runs after the stop's VISIBILITY pass and spares a bar
  that is raw-shown but not `FadeShown` (fading out); `NS.SyncSimStrip`, called from
  `NS.ApplyVisibility`'s show path, sets a strip to `NS.SimShowsBars()`. The Widgets stub's
  `FadeShown` landed with TS-1, the first reader.
- **TS-2's shape.** The `locked` onChange skips `NS.ClearPreview()` while `NS.SimShowsBars()`; the
  appearance pass skips `NS.PaintPlaceholder` under the same flag. `NS.ClearPreview` itself still ends
  a session, so a stand-down and a debug hold are unchanged.
- **Smoke rows by commit.** FADE-11 landed with TS-4; SIM-16 and SIM-17, owed by TS-1 and TS-2, landed
  with TS-5's doc ripple, so the Index and the change-log paragraph moved once.
- **Order.** TS-6 landed before TS-5, so the case count, `docs/test-cases.md` and the badge moved once.
