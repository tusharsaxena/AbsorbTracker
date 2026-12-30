# Absorb Tracker: debug coverage, plan (2026-12-30)

Status: awaiting rulings

Ten rows and two library reports wait for the owner. They are saved for the pre-release check in
`docs/pre-release-checklist/attempt.json`, under the same ids. Nothing in the addon's code has changed.

## The ledger

| Row | Id | Ruling | Test | Smoke row | Commit |
|---|---|---|---|---|---|
| DC-1 | `DEBUG:unsafe:modules/Attach.lua:NoteResolve` | | | | |
| DC-2 | `DEBUG:unsafe:core/AbsorbTracker.lua:noteRejected` | | | | |
| DC-3 | `DEBUG:missing:core/Database.lua:RunMigrations` | | | | |
| DC-4 | `DEBUG:missing:core/Database.lua:InitDB:OnProfileDeleted` | | | | |
| DC-5 | `DEBUG:missing:settings/Slash.lua:PROFILE_VERBS` | | | | |
| DC-6 | `DEBUG:missing:modules/Attach.lua:Refresh` | | | | |
| DC-7 | `DEBUG:missing:modules/Display.lua:RestoreBarPosition` | | | | |
| DC-8 | `DEBUG:missing:modules/Attach.lua:SaveDrop` | | | | |
| DC-9 | `DEBUG:missing:core/AbsorbTracker.lua:OnHealAbsorbChanged` | | | | |
| DC-10 | `DEBUG:missing:core/SkinSetup.lua:MaybeShowSkinPicker` | | | | |
| L-1 | `DEBUG:unsafe:LibKa0s/DebugLogTiming.lua:OpenTimer` | | | | |
| L-2 | `DEBUG:noise:LibKa0s/OptionsWidgets.lua:throttledCommit` | | | | |
