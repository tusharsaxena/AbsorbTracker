# Test and sim mode re-look 2026-12-14: plan and ledger (Phase 2b)

Files 01 to 03 are frozen from approval on. Only this file's ledger moves.

- **Branch:** `feat/2026-12-14-test-sim` (the run's branch, already checked out).
- **Checked against:** standard v2.132.0, LibKa0s v1.133.0 (`LibKa0s-Sim-1.0` minor 9,
  `docs/api/Sim/version-9.3.13.7-docs.md`). Clients: `retail+forever`, so every gate runs under both kit
  profiles (`KA0S_KIT_CLIENT=forever` for the second).
- **Baseline gate at `8f81dd8`:** 1254 passed, 0 failed, 1 skipped (1255) on Retail and on Forever;
  `ka0s-bounded luacheck .` 0 warnings / 0 errors in 100 files.

## The approved rows

TS-1 to TS-9, all nine, as `03_FIX_LIST.md` words them. The owner's instruction (2026-12-14): *"add
test mode/sim mode data for all the new features you added - e.g. in Abosbrtracker, should add sim mode
data for the new heal absorbs"*. The run lead's computed task marked every row APPROVED under it.

## The owner's answers and Claude's calls

No one was available to answer the open decisions, so `03_FIX_LIST.md`'s *Claude's calls* stand:

1. The new scenario is `healabsorb`.
2. No state words: preview-mode's Exception forbids a state argument on the lock verbs.
3. The heal-absorb track is 0 throughout `fight`, `drain` and `refresh`, so the two stories stay apart.
4. `healabsorb` refuses while every heal-absorb bar is off, rather than showing a disabled bar.
5. Its over-max step is 1.2.
6. The unlocked heal-absorb placeholder reads *Heal absorb*.
7. `/at debug hold` stays kind-agnostic.

Calls made during execution:

- **The step's shape.** Each step carries `shield` and `heal`, one fraction per kind, and `lead`, the
  kind its story is about. `fraction` stays as the lead track's value, the one the label words, so
  `Host.SCENARIO_FRACTIONS` and its readers are unchanged. `Host.Play` paints a bar by
  `NS.Units.Kind(unit)`. `kind` names the story: `shield` for `fight`, `drain` and `refresh`, and
  `healAbsorb` for `healabsorb`.
- **Labels stay hardcoded English.** The scenario and step labels already in `modules/Sim.lua` are not
  routed through `NS.L`, under the ratified `localization-§1` row in `docs/ARCHITECTURE.md`. The new
  ones follow them. Only the strip's new line (TS-4) is routed, because the existing strip line is one
  of that row's routed keys.

## Left for later

None at the plan's start. A row that proves wrong or too costly is marked *Not done* below, with the
reason.

## Ledger

An item is done when a commit whose subject starts `TS-<n>: ` exists on the branch
(`git log --oneline --grep '^TS-<n>:'`). A row's Commit is filled in by the next commit, so the last
row names its own subject.

| ID | Priority | Status | Commit |
|---|---|---|---|
| TS-1 | P1 | Done | `6251a2f` |
| TS-2 | P2 | Done | `de78d9e` |
| TS-3 | P2 | Done | `06993ce` |
| TS-4 | P2 | Done | `8f15962` |
| TS-5 | P2 | Done | `16f1c44` |
| TS-6 | P3 | Done (a pin: green on arrival, seen red under a planted compare on the read in `core/Units.lua`, reverted) | `938fa78` |
| TS-7 | P3 | Done (a smoke row only: an in-game overlap no headless case can see) | `0a9a250` |
| TS-8 | P3 | Done (`docs/testing.md` unchanged: it carries no per-suite rows and quotes no count; `docs/debug.md` lists no scenarios; `docs/ARCHITECTURE.md`'s Documentation map already registers `docs/test-sim/`) | `TS-8:` (this commit) |
| TS-9 | P3 | Done | `195934a` |

Gate at the end of the run: 1262 passed, 0 failed, 1 skipped (1263) on Retail and on Forever; `ka0s-bounded luacheck .` 0 warnings / 0 errors in 100 files. The README badge and `docs/test-cases.md` read 1262.
