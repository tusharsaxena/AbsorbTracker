# Absorb Tracker: debug coverage, plan (2026-12-30)

Status: closed

The owner answered every row on 2026-12-31: yes, as recommended. The ten rows of the addon are built, in one commit because
they share the test file and `docs/debug.md`. The two library rows are reported on LibKa0s, as issues 184 and 185.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:modules/Attach.lua:NoteResolve` | yes, 2026-12-31 | `tests/test_debugcoverage.lua` | none needed | 422d75b3 |
| DC-2 | `DEBUG:unsafe:core/AbsorbTracker.lua:noteRejected` | yes, 2026-12-31 | `tests/test_debugcoverage.lua` | none needed | 422d75b3 |
| DC-3 | `DEBUG:missing:core/Database.lua:RunMigrations` | yes, 2026-12-31 | `tests/test_debugcoverage.lua` | MIGRATE-9 | 422d75b3 |
| DC-4 | `DEBUG:missing:core/Database.lua:InitDB:OnProfileDeleted` | yes, 2026-12-31 | `tests/test_debugcoverage.lua` | PROFILE-19 | 422d75b3 |
| DC-5 | `DEBUG:missing:settings/Slash.lua:PROFILE_VERBS` | yes, 2026-12-31 | `tests/test_debugcoverage.lua` | PROFILE-19 | 422d75b3 |
| DC-6 | `DEBUG:missing:modules/Attach.lua:Refresh` | yes, 2026-12-31 | `tests/test_debugcoverage.lua` | DIAG-60 | 422d75b3 |
| DC-7 | `DEBUG:missing:modules/Display.lua:RestoreBarPosition` | yes, 2026-12-31 | `tests/test_debugcoverage.lua` | DIAG-61 | 422d75b3 |
| DC-8 | `DEBUG:missing:modules/Attach.lua:SaveDrop` | yes, 2026-12-31 | `tests/test_debugcoverage.lua` | DIAG-61 | 422d75b3 |
| DC-9 | `DEBUG:missing:core/AbsorbTracker.lua:OnHealAbsorbChanged` | yes, 2026-12-31 | `tests/test_debugcoverage.lua` | DIAG-59, DIAG-62 | 422d75b3 |
| DC-10 | `DEBUG:missing:core/SkinSetup.lua:MaybeShowSkinPicker` | yes, 2026-12-31 | `tests/test_debugcoverage.lua` | none: not reachable on purpose in the game | 422d75b3 |
| L-1 | `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer` | yes, 2026-12-31 | | | reported: LibKa0s issue 184 |
| L-2 | `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit` | yes, 2026-12-31 | | | reported: LibKa0s issue 185 |

## How the rows were built

- DC-3 writes one version line for the whole upgrade, `v7 → v11`, and not one per version as before.
- DC-6 has a third line, `re-attach not needed: combat ended`, for a bar that is already where it should be.
- DC-9 has a line for a stretch where the client hides the amount, and `not read yet` for a heal absorb that was already up
  at the first read.

## The counts

| | Before (2026-12-30) | After |
|---|---|---|
| Lines in a normal session | 101 | 112 |
| Lines in a steady state of 100 passes | 2 | 2 |
| Lines in the diagnostics report | 132 | 133 |
| Texts formatted with logging off | 104 | 0 |

The eleven new lines: four for the upgrade, two for a heal absorb, two for a re-attach held and let go, three for refused
profile verbs. The report already read 133 lines before these rows were built. After counts
are in `docs/debug-coverage/2026-12-31/02_COVERAGE.md`.
