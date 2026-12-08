# Execution plan — AbsorbTracker (2026-12-08)

The finding and change IDs are those of `01_FINDINGS.md` and `02_PROPOSED_CHANGES.md`. Every commit must pass the green gate (`lua tests/run.lua`, `KA0S_KIT_CLIENT=forever lua tests/run.lua`, `ka0s-bounded luacheck .` at 0/0). Any commit that moves the pass count moves `docs/test-cases.md` and the README badge in the same commit. No task edits `libs/` or `tests/_kit/`.

## Milestone M0 — Owner decisions (no code)

- **D-1 (F-003 / T3):** pick option 1, 2 or 3. If the owner declines adopting the v2.127.0 callback bullet, record the decline in the documentation with the collection's other adoption declines for later review. Do not file a GitHub issue for it.
- **D-2 (F-007 / T6):** implement the perf-hold refusal through C-7 and U-2, or decline §2's feature-verb SHOULD under `perf` (in which case `runHold` stops refusing under perf alone).
- **Done when:** both answers are written into this plan's checkpoint notes, or wherever the owner keeps run notes.

## Milestone M1 — Runtime correctness (F-001, F-002)

| Task | Role | Implements | Files |
|---|---|---|---|
| M1-T1 | wow-secret-safety | F-001 / C-1 | `modules/Display.lua`, `core/AbsorbTracker.lua`, `tests/test_display.lua`, `docs/test-cases.md`, `README.md` |
| M1-T2 | lifecycle-fixer | F-002 / C-2 | `core/SkinSetup.lua`, `tests/test_skin_notice.lua` (new), `tests/run.lua`, `docs/test-cases.md`, `README.md`, `docs/module-map.md` (new suite row) |

- **Concurrency:** both tasks touch `docs/test-cases.md` and `README.md`, so they **must serialize**. The rest of their file sets are disjoint, so the code can be written in parallel and committed in order.
- **Checkpoint C1:** owner runs S-01 and S-02 in client. S-01's pre-C-1 arm has to be run **before** M1-T1 is installed, so do that first.
- **Done when:** the gate is green on both clients, S-01 and S-02 pass, and S-01's outcome is noted for U-3.

## Milestone M2 — Lifecycle design (F-003), after D-1

| Task | Role | Implements | Files |
|---|---|---|---|
| M2-T1 | lifecycle-fixer | F-003 / C-3, option 1 | `core/Database.lua`, `core/Lifecycle.lua`, `settings/Slash.lua`, `settings/Profiles.lua`, `tests/test_disabled.lua`, `docs/test-cases.md`, `README.md`, `docs/lifecycle.md` |
| M2-T1′ | docs | F-003 / C-3, option 2 | `docs/ARCHITECTURE.md` (deviation row) |

- **Concurrency:** M2-T1 touches `settings/Slash.lua`, which M3-T2 also touches, so they serialize.
- **Checkpoint C2:** S-03 in client.
- **Done when:** the chosen shape has landed and S-03 passes.

## Milestone M3 — Release gate and UX consistency (F-004, F-007)

| Task | Role | Implements | Files |
|---|---|---|---|
| M3-T1 | test-refactorer | F-004 / C-4 | `tests/test_surface_parity.lua` |
| M3-T2 | ux-cleanup | F-007 / C-7 (per D-2) | `settings/Slash.lua`, `locales/enUS.lua`, `tests/test_disabled.lua` |

- **Parallelizable:** M3-T1's files are disjoint from everything else.
- **Must serialize:** M3-T2 after M2-T1 (`settings/Slash.lua`, `tests/test_disabled.lua`).
- **Done when:** the gate is green and S-07 passes. The CCN-warning count of 0 is confirmed at the next release run, not regenerated here.

## Milestone M4 — Docs and cleanups (F-005, F-006, F-008, F-009, F-010, F-012)

| Task | Role | Implements | Files |
|---|---|---|---|
| M4-T1 | docs | F-005 / C-5 | `docs/performance.md` |
| M4-T2 | docs (after S-06) | F-006 / C-6 | `docs/smoke-tests.md`, `docs/ARCHITECTURE.md` |
| M4-T3 | lua-cleanup | F-008 / C-8 | `core/PerfSetup.lua` |
| M4-T4 | perf | F-009 / C-9 | `core/Data.lua`, `tests/perf.lua`, `docs/performance.md` |
| M4-T5 | lua-cleanup | F-010 / C-10 | `core/Database.lua`, `tests/test_database.lua`, `docs/test-cases.md`, `README.md` |
| M4-T6 | lua-cleanup | F-012 / C-12 | `settings/Slash.lua`, `tests/test_slashprofile.lua`, `docs/test-cases.md`, `README.md` |

- **Must serialize:**
  - M4-T1 with M4-T4 (`docs/performance.md`).
  - M4-T5 with M4-T6, M1 and M2 (`docs/test-cases.md`, `README.md`).
  - M4-T5 with M2-T1 (`core/Database.lua`).
  - M4-T6 with M2-T1 and M3-T2 (`settings/Slash.lua`).
  - M4-T2 with M2-T1′ (`docs/ARCHITECTURE.md`).
- **Parallelizable:** M4-T3 with everything.
- **Checkpoint C4:** S-06, S-09, S-10 and S-12.

## Milestone M5 — Upstream handoffs (cross-repo; nothing here edits `libs/`)

| Task | Repo | Implements | Exit |
|---|---|---|---|
| M5-T1 | LibKa0s | U-1 (Sim panel listener) | LibKa0s release, then **a re-vendor commit here** replacing the whole `libs/LibKa0s/` folder, then C-11 (`modules/Sim.lua`) and S-11 |
| M5-T2 | LibKa0s | U-2 (Slash perf-hold refusal) | LibKa0s release, then **a re-vendor commit here**, then the `isPerfHeld` descriptor field and a step-7 case |
| M5-T3 | WowAddonStandards | U-3 (client-quirks-§6 probe result from S-01) | Standards-process input, no commit here |
| M5-T4 | WowAddonStandards | U-4 (callback carve-out question, per D-1) | Standards-process input, then conform per T3 |

- **Done when:** each re-vendor has landed here as its own commit, `CLAUDE.md`'s provenance line names the new tag, and the gate is green on both clients.

## Commit strategy (one commit per task)

Suggested messages, using the repo's `<CODE>-AT:` convention:

- `RV1208-AT: nil-compare the absorb and max-health reads (F-001)`
- `RV1208-AT: notice retry on the combat-end edge, not C_Timer.After (F-002)`
- `RV1208-AT: profile callbacks under the stand-down (F-003)`
- `RV1208-AT: split the Widgets parity case under CCN 15 (F-004)`
- `RV1208-AT: one refusal helper, chosen by hold (F-007)`
- `RV1208-AT: docs: appearancePass figures, BAR-18 outcome (F-005, F-006)`
- `RV1208-AT: drop the unread Perf stub field; memoize class bg colors; honest migration line; one adoption for profile new (F-008, F-009, F-010, F-012)`

The owner commits. This plan stages nothing.
