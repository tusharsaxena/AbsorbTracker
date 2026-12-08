# Final summary — AbsorbTracker review cycle (2026-12-08)

*Written as if every change in `02_PROPOSED_CHANGES.md` has landed and every check in `03_SMOKE_TESTS.md` has passed. Fill in the sign-off table and the commit range before using this as a PR description.*

## Headline

This cycle brought Absorb Tracker up to two rules standard v2.127.0 sharpened the day before the review, and removed the open question on its hottest path. The repaint code now reads absorb and max-health values with a `nil` comparison instead of a truth test, which the standard prescribes until the secret-value behavior is probed. The in-client probe was run, and its result was handed to the standard. The skin notice no longer polls with an uncancelable timer during combat. It waits for the combat-end edge, and a stand-down tears that wait down like everything else. The profile callbacks now follow the owner's decision on the new callback rule. A test function over the release gate's complexity limit was split. Several docs were brought back into line with the code: the perf write-up's figures, the Master-scale smoke outcome and the Perf stub.

## Counts

`Critical fixed: 0, High fixed: 0, Medium fixed: 4, Low fixed: 7`

**Deferred:** F-011 waits on U-1 (a LibKa0s Sim release and re-vendor), and F-007's feature-verb half waits on U-2. If the owner declines F-003 or F-007 instead, those declines are recorded with the collection's other adoption declines, not as issues.

## Changes by theme

### T1. Secret-safe reads on the repaint path

- **What changed:** The bar's absorb and max-health reads, and the two debug reads, default through `== nil` instead of `or`.
- **Why it mattered:** In restricted content, a raise there freezes the bars on every repaint. The standard rates that behavior as contested.
- **Covers:** F-001 / C-1.
- **Files:** `modules/Display.lua`, `core/AbsorbTracker.lua`, `tests/test_display.lua`.

### T2. Nothing armed survives a stand-down

- **What changed:** The skin notice defers on `PLAYER_REGEN_ENABLED` through a tracked target, which the stand-down drops.
- **Why it mattered:** The old 5-second `C_Timer.After` poll could not be canceled. It could also write `db.global.skinNotice` after the player had disabled the addon.
- **Covers:** F-002 / C-2.
- **Files:** `core/SkinSetup.lua`, `tests/test_skin_notice.lua`, `tests/run.lua`.

### T3. Profile callbacks under the callback rule

- **What changed:** The change follows the option the owner chose in D-1.
- **Why it mattered:** The callback that has to go at stand-down is also the one that wakes the addon on a profile switch.
- **Covers:** F-003 / C-3.
- **Files:** per option (`core/Database.lua`, `core/Lifecycle.lua`, `settings/Slash.lua`, `settings/Profiles.lua`, `tests/test_disabled.lua`, or one `docs/ARCHITECTURE.md` row).

### T4. Release-gate hygiene

- **What changed:** The Widgets parity case was split into named helpers.
- **Why it mattered:** One function at CCN 18 blocked the tag.
- **Covers:** F-004 / C-4.
- **Files:** `tests/test_surface_parity.lua`.

### T5. Docs that agree with the code

- **What changed:** The perf write-up figures (87 calls), BAR-18 recorded as words, and the Perf stub trimmed.
- **Covers:** F-005, F-006, F-008 / C-5, C-6, C-8.
- **Files:** `docs/performance.md`, `docs/smoke-tests.md`, `docs/ARCHITECTURE.md`, `core/PerfSetup.lua`.

### T6. One refusal helper

- **What changed:** `NS.RefusalLine()` picks the line by hold. `/at debug hold` uses the collection's exact perf-capture line.
- **Covers:** F-007 / C-7.
- **Files:** `settings/Slash.lua`, `locales/enUS.lua`, `tests/test_disabled.lua`.

### T7. Small cleanups

- **What changed:** Class-background colors are memoized per class, the migration failure line is honest and the pre-ladder sweep is guarded, and `/at profile new` adopts once.
- **Covers:** F-009, F-010, F-012 / C-9, C-10, C-12.
- **Files:** `core/Data.lua`, `tests/perf.lua`, `core/Database.lua`, `tests/test_database.lua`, `settings/Slash.lua`, `tests/test_slashprofile.lua`.

## API / behavior changes

- `/at debug hold` under a perf capture now prints `Not available during a performance capture.`
- A new enUS locale key: `Not available during a performance capture.`
- The skin notice shows at combat end rather than up to 5 s after it.
- `/at profile new` prints one adoption line in the debug console.
- There are no new slash verbs, settings rows or defaults.

## Saved-variable / migration notes

No schema change, so `NS.SCHEMA_VERSION` stays at 11. The migration failure line is re-worded, and a malformed stored profile no longer aborts `OnInitialize`.

## Deprecated-API migrations

None.

## Performance impact

- F-009: the offline `targetSwap` scenario (new) measures 0 bytes/iter with class-background on. Record the before figure from the scenario's first run on the pre-C-9 code, in the same run.
- `paintBars` and `repaintPass` stay at 12 API calls per pass in the offline runner.
- No other perf-tagged change.

## Test and complexity movement

- The pass count was 1150 passed / 1 skipped / 1151 before (both profiles, 2026-12-08).
- After: +1 (C-1), about +3 (C-2), +1 (C-10), +1 (C-12), plus C-3's and C-7's cases per the decisions. Fill in the actual figure. `docs/test-cases.md` and the README `[tests]` badge moved in the same commits.
- Complexity: the next release run should show CCN warnings 1 → 0 and max CCN ≤ 15 (F-004). It is to be confirmed by `/dev-copilot:bump-version`, not regenerated here.

## Known follow-ups

- **U-1 / C-11:** drop the Sim `ShowPanel` patch once LibKa0s ships a panel listener.
- **U-2:** library-side perf-hold refusal for the feature verbs.
- **U-3 / U-4:** standards-process inputs (the probe result, the callback carve-out question).
- **Re-vendor:** LibKa0s v1.128.0 is out, and this addon vendors v1.124.1. That is a `/dev-copilot:wow-revendor-libka0s` question, not part of this cycle.

## Verification evidence

- `03_SMOKE_TESTS.md`, with its sign-off table filled.
- Commit range: `<fill in>`.

## Suggested PR description

```
Review 2026-12-08 remediation (standard v2.127.0)

- F-001: nil-compare UnitGetTotalAbsorbs/UnitHealthMax on the repaint path (client-quirks-§2)
- F-002: skin notice waits on PLAYER_REGEN_ENABLED via a tracked target; no C_Timer.After (slash-commands-§7)
- F-003: AceDB profile callbacks under the stand-down, per owner decision
- F-004: split the Widgets parity case under CCN 15 (automated-tests-§3 release gate)
- F-005/F-006/F-008: perf write-up, BAR-18 outcome, Perf stub tidy
- F-007: one refusal helper; exact perf-capture line
- F-009/F-010/F-012: per-class bg color memo, honest migration line, one adoption for /at profile new

Tests: 1150 -> <N> on Retail and Forever; docs/test-cases.md and README badge updated.
```
