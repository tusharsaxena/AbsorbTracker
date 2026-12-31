# Profiles

AceDB-3.0 integration, the `/at profile` subcommand surface, and the fallback shim used when AceDB-3.0 is missing.

## AceDB integration

AceDB ships in-tree at `libs/AceDB-3.0/` (folder-per-lib, not `libs/Ace3/...`), so in practice it's always present. DB init lives in `NS:InitDB` (`core/Database.lua`), called once from the AceAddon `OnInitialize` (`core/AbsorbTracker.lua`, at `ADDON_LOADED` timing) and also reachable headlessly by the test harness:

```lua
function NS:InitDB()
    local AceDB = LibStub and LibStub("AceDB-3.0", true)
    if AceDB then
        NS.db = AceDB:New("AbsorbTrackerDB", NS.defaults, true)
        if NS.db.RegisterCallback then
            NS.db.RegisterCallback(NS, "OnProfileChanged", NS.OnProfileChanged)
            NS.db.RegisterCallback(NS, "OnProfileCopied", NS.OnProfileCopied)
            NS.db.RegisterCallback(NS, "OnProfileReset", NS.OnProfileReset)
            NS.db.RegisterCallback(NS, "OnProfileDeleted", NS.OnProfileDeleted)
        end
    end
    if not NS.db then
        AbsorbTrackerDB = AbsorbTrackerDB or {}
        NS.db = { profile = AbsorbTrackerDB, global = {} }
    end
    NS:RunMigrations()
end
```

The third arg to `AceDB:New` is `defaultProfile` — `true` means use the WoW-supplied `"Default"` shared across characters. Every character on the account starts on `Default`, so changes carry over to every other character out of the box. Opt into per-character / per-class / per-realm scope from the Profiles panel if a character should diverge.

`RegisterCallback` is guarded (`if NS.db.RegisterCallback`) so the headless AceDB mock — which has no CallbackHandler — doesn't error during tests.

Defaults come from `defaults/Profile.lua`:

- `NS.defaults.profile` — the six flat globals (`enabled`, `visibility`, `scale`, `alpha`, `locked`, `throttleWindow`), a per-profile `schemaVersion` stamp, and `units.<player|target|focus|playerheal|targetheal|focusheal>` (the last three the heal-absorb bars, AT-8, off by default) carrying that unit's thirty-six appearance keys (the three *Use the skin's ...* companions among them) plus `enabled`, `mirror` and `position`, the simulator's pace (`sim.stepDelay`), the fade (`general.fade`, `general.fadeIn`, `general.fadeOut`, General > Window, FF-2), the size of the library's own windows (`general.toolScale`, General > Window, LibKa0s#167), and the `skin` block (the skin this profile wears, its Scope, its font and texture overrides and `pickerSeen`), so every profile carries its own skin.
- `NS.defaults.global.schemaVersion = 0` — the account-wide DB-version stamp. Its default is `0`, the pre-migration floor, and never the current version (savedvariables-§1): AceDB's `removeDefaults` strips a stored value equal to its default at logout, so a current-version default would never persist, and AceDB's defaults merge backfills a declared default onto a legacy account that stored no stamp, so it would read as already migrated. The runner's target is `NS.SCHEMA_VERSION` (**11**), derived in `core/Database.lua` from the ladder's last step.
- `NS.defaults.profile.schemaVersion = 1` — the **per-profile** stamp. Its default is `1` ("legacy — not yet lifted"), *not* the current `3`, and that is load-bearing; see [Migrations](#migrations-and-the-flatprofile-backfill) below.
- `NS.flatDefaults` — a flat alias of `NS.defaults.profile` used by the fallback read path; `NS.unitDefaults` — an alias of `NS.defaults.profile.units.player`, the one canonical default every unit's schema rows share.

## OnProfileChanged refresh chain

Each AceDB callback has its own handler in `core/AbsorbTracker.lua` — `NS.OnProfileChanged`, `NS.OnProfileCopied`, `NS.OnProfileReset`, `NS.OnProfileDeleted` — because debug-logging-§10 logs a profile-wide replacement **once, worded by the event**:

| Event | Debug line |
|---|---|
| `OnProfileChanged` (a switch) | `[Profile] changed → <name>` |
| `OnProfileCopied` | `[Set] copied profile '<source>' → '<name>'` (AceDB passes the source name) |
| `OnProfileReset` | `[Set] reset profile '<name>' to defaults (N rows)`. N is the rows the reset **changed**, never the schema size: every reset the addon drives (Reset All, `/at profile reset` / `new`) goes through `NS.ResetProfileCounted`, which counts the profile rows off their default just before `db:ResetProfile()`, and the handler takes that count once (`NS.ConsumeResetCount`). A reset the addon did not drive (the AceDBOptions Reset Profile button, a `/run`) has no count, so its line ends at `to defaults` |
| `OnProfileDeleted` | `[Set] deleted profile '<name>'` (AceDB passes the name; the line is all it does) |

The reset line is the whole log of **Reset All Settings** (`/at resetall`, the General page's button): the session rows the reset writes first are muted inside the bulk bracket, and the bracket emits nothing when the act reset the profile. After the line, a switch, a copy and a reset run the same body (a delete, which never takes the active profile, only logs):

```
adoptProfile()
    │
    ├─▶ NS.MigrateProfileToV3(db.profile)   -- lift this profile if its own stamp predates v3
    ├─▶ NS.HideSkinPicker()    -- the first-run picker down, unmarked, its preview put back
    ├─▶ Helpers.DropSaveDrafts()  -- text typed in a settings box and not saved is forgotten
    ├─▶ NS.ApplySkinChoice()   -- the new profile's skin, Scope and overrides (Skin:SetChoice)
    ├─▶ NS.SyncEnabledHold()   -- the latch re-reads the new profile's `enabled`
    ├─▶ bus: MSG.UNITS         -- the unit event registrations follow the new enable flags
    ├─▶ NS.MaybeShowSkinPicker()  -- a profile that has not closed the picker shows it
    │
    ├─▶ bus: MSG.POSITION      -- Display: RestoreBarPosition(unit) for every unit
    ├─▶ bus: MSG.APPEARANCE    -- Display: UpdateBarAppearance(unit) for every unit
    ├─▶ bus: MSG.REPAINT       -- Timer:   coalesced RequestRepaint -> UpdateAbsorbBar
    │
    └─▶ RefreshOptionsPanel()  -- push new values into an open settings panel
```

The three messages are payload-free; `modules/Display.lua` owns the sole subscription to each and fans it out over every bar via `NS.ForEachUnit`, and `modules/Timer.lua` owns the sole `REPAINT` subscription. Nothing here calls a Display function across the module boundary — see [data-flow.md](./data-flow.md).

`adoptProfile` then runs `NS.ResetProfileToSkin`, gated on the profile's own `skin.fullSkinReset`, so a profile that appears after v8 moves onto the skin the same way.

The **migration call leads the chain on purpose.** A profile that only appears *after* the upgrade — copied in from another character, restored from a backup SavedVariables file, or reset back to the shipped defaults — never passed through `InitDB`'s sweep, so its own `schemaVersion` still reads pre-v3. Lifting it here, before anything reads its appearance, is what stops it rendering with factory defaults. It cannot double-apply: `MigrateProfileToV3` returns immediately once the profile carries the stamp.

`RefreshOptionsPanel` re-runs each rendered panel's refreshers, which re-read every row's value from the newly active `db.profile` and push it into its AceGUI widget. On the per-unit pages (Appearance) the last refresher is two-tier: it **always** re-syncs the chrome block's mirror checkbox in place, and re-renders the page outright **only when the new profile actually changed that unit's mirror state** — which is the only thing that can invalidate the mirrored/unmirrored row partition. An unconditional re-render would tear down a widget whose callback is still on the stack, so it was deliberately removed. The Profiles sub-page re-`Open()`s its AceConfigDialog tree on next show. See [settings-panel.md](./settings-panel.md).

## `/at profile` subcommands

Handled by `runProfile` in `settings/Slash.lua` (registered via AceConsole as part of the ordered `NS.COMMANDS` table — no `SLASH_*` globals). The switching itself is `LibKa0s-Slash-1.0`'s (minor 17, LibKa0s v1.63.0): the descriptor's `profiles` field hands the library `NS.db`, and `CliProfile` / `ProfileSwitch` do the list, the switch and the refusals, so every Ka0s addon answers `profile <name>` the same way. Bare `/at profile` prints the library's list (the current profile marked `(current)`, then the hint `/at profile <name> switches profile`) and then the subcommand list, which is the file-local `PROFILE_HELP` table in the order it is written.

| Verb | Effect |
|------|--------|
| `/at profile <name>` | Switch to the **existing** profile `<name>` through the library's `CliProfile`. The name keeps its case and inner spaces, and one pair of surrounding quotes is stripped (`/at profile "Raid Night"`). The current profile answers `Already on profile '<name>'.`; a switch in combat is refused (`Can't switch profiles in combat.`); a name that is not stored answers `No profile named '<name>'.`, a did-you-mean when exactly one stored name matches in another case, and the list, and **nothing is created**. Fires `OnProfileChanged` on a switch. Any first word that is not a sub-verb below takes this route. |
| `/at profile list` | Write every profile to the **debug console**, marking the current one with ` (current)`: a report (debug-logging-§15, LibKa0s#79), so it lands whether or not logging is on, under a `[Profile] /at profile list` header, the console opens if it is hidden, and chat gets one line, `profile list: N lines written to the debug console. Use Copy to share it.` The names are the library's `Slash.ProfileNames(db)`: sorted ignoring case, the current profile always listed, the same order bare `/at profile` prints in chat. With the library absent there is no console, so it prints `db:GetProfiles()` as the store returns it in chat, with no pointer. |
| `/at profile current` | Print the active profile name (`db:GetCurrentProfile()`). |
| `/at profile use <name>` | The same switch for an already-split name, through the library's `ProfileSwitch`: an existing profile only, with the same refusals, and nothing created. It is how a profile named like a sub-verb (`list`, `reset`) is reached. Until LibKa0s v1.63.0 it called `db:SetProfile(name)` directly, and AceDB creates a missing profile, so a typo became a profile. |
| `/at profile new <name>` | Create `<name>` with default settings AND switch to it (`db:SetProfile(name)` then `db:ResetProfile()`). The switch runs inside `NS.WithAdoptionDeferred`, so it logs its `[Profile] changed` line but leaves the adoption to the reset's handler: one `adoptProfile` per command, not two over the same fresh profile. Refuses a name that already exists — `Profile '<name>' already exists — /at profile use <name> switches to it, /at profile reset resets it` — and changes nothing, so it can never wipe a profile. |
| `/at profile copy <name>` | Copy `<name>`'s settings into the active profile (`db:CopyProfile`). Fires `OnProfileCopied`. Refuses the active profile (`Cannot copy a profile onto itself`) and a name that is not stored (`Profile '<name>' not found — /at profile list shows them`) before AceDB sees it, since AceDB raises a Lua error on both. |
| `/at profile delete <name>` | `db:DeleteProfile(name, true)`. Refuses if `<name>` is the active profile (`Cannot delete the current profile`), and prints the same `not found` line as `copy` for a name that is not stored instead of reporting a deletion that did not happen. |
| `/at profile reset` | Reset the active profile to defaults (`db:ResetProfile()`). Fires `OnProfileReset`. |

The whole subcommand delegates to AceDB's `SetProfile / CopyProfile / DeleteProfile / ResetProfile / GetProfiles / GetCurrentProfile`. `runProfile` first checks `if not db or not db.SetProfile` and prints `Profile system requires AceDB-3.0` when that method is absent (the fallback path), then dispatches through the file-local `PROFILE_VERBS` table — built once at load, keyed by the lowercased sub-verb, each value a `function(db, name)`. The split is the library's `SlashLib.SplitVerb` (Slash minor 19), the same one `/at debug` and `/at toggle` use: **only the verb is lowercased**; the argument keeps its case, because AceDB profile names are case-sensitive. With the library absent the slash stub carries the file's one splitter, with the same contract. The four name-taking verbs (`use`, `new`, `copy`, `delete`) are wrapped in `needsName(verb, fn)`, which prints that verb's own `Usage:` line and does nothing when the name is empty — so the guard exists once, not four times. `new`, `copy` and `delete` check the name against `db:GetProfiles()` first (the file-local `profileExists`, exact and case-sensitive), so AceDB never sees a name it would raise on or silently ignore; there is no `pcall`. A first word that is no sub-verb is not an error: the whole remainder goes to `CliProfile` as a profile name. Adding a sub-verb is one `PROFILE_VERBS` entry plus one `PROFILE_HELP` row. `profile` answers while the addon is disabled (it is on the descriptor's `liveVerbs`), and the switch's one debug line is the handler's `[Profile] changed → <name>`; the library logs nothing.

The Profiles sub-page (`settings/Profiles.lua`) wraps `AceDBOptions:GetOptionsTable(NS.db)` and renders it into a canvas panel via `AceConfigDialog:Open`, presenting the same create / switch / copy / reset / delete operations plus the scope dropdowns as a UI.

## Fallback shim (no AceDB)

If `LibStub("AceDB-3.0", true)` returns nil — only possible if `libs/AceDB-3.0/` was tampered with — `NS:InitDB` builds a minimal stand-in backed by the raw SavedVariables global:

```lua
AbsorbTrackerDB = AbsorbTrackerDB or {}
NS.db = { profile = AbsorbTrackerDB, global = {} }
```

`NS:RunMigrations` then runs the v3 lift and the flat→profile backfill (see below), so `db.profile` ends up carrying every default key, including a fully-populated `units` table. There is no `db.sv` on this path, so the multi-profile sweep simply finds nothing to walk — the single profile *is* the whole store. In this mode:

- `GetSetting` (`core/Data.lua`) and `NS.SetByPath` (`settings/Schema.lua`) work normally — they read / write `db.profile`, the read falling back to `NS.flatDefaults` for any still-missing key.
- **Profile management is disabled.** `/at profile` short-circuits on the missing `db.SetProfile` and prints `Profile system requires AceDB-3.0`. `settings/Profiles.lua`'s builder returns `nil` (its `LibStub("AceDBOptions-3.0", true)` / AceConfigDialog / AceGUI guards fail) so the Profiles sub-page is skipped at registration.
- `OnProfileChanged` is never fired — no callbacks are registered (the `RegisterCallback` block is inside the AceDB branch).
- The single profile lives directly in `AbsorbTrackerDB`; the AceDB-shaped `sv` / `profiles` / `profileKeys` / `char` keys don't exist. `db.global` is an ephemeral empty table, so the **account-wide** `schemaVersion` isn't persisted across sessions — the **per-profile** stamp, which lives in `AbsorbTrackerDB` itself, is.

The shim isn't exercised in-game (AceDB ships in-tree), but the migration/backfill path it feeds is covered by the headless harness (`tests/test_database.lua`).

## Migrations and the flat→profile backfill

`NS:RunMigrations` (`core/Database.lua`) is the single idempotent schema-upgrade seam, invoked once at the end of `InitDB`. It does three things, in order:

1. **Lift every profile to v3** (`migrateAllProfiles` → `NS.MigrateProfileToV3`). Logs one `[Migrate] lifted N profile(s) to v3` line, and only when a flat key was actually moved — a factory-fresh profile is unstamped and so passes the gate and gets stamped, but has nothing to lift, so a fresh install logs nothing.
2. **Backfill** any key still missing from the active profile — flat globals at the root, and every unit's keys under `units.<unit>` — from the defaults, deep-copying table values so a saved-variable mutation can never reach back into `NS.defaults`.
3. **Walk the account-wide ladder** — the file-local `SCHEMA_STEPS` array in `core/Database.lua`, an ordered list of `{ to = N, apply = fn }` rows the loop climbs one version at a time: the v2 step (retiring the dead `updateInterval` key from every profile in the store, orphaned when the poll ticker became event-driven), the stamp-only v3 step, the v4 step (dropping the dead `hidden` master toggle from every profile in the store, replaced by the per-unit `enabled` flags), the v5 step (mapping the `showOnlyInCombat` boolean onto the `visibility` dropdown on every profile, then deleting the boolean), then the v6 step (setting every stored *Use the skin's ...* companion back on, once, on every profile: the one-time reset onto the skin) the v7 step (a stored Font flags `OUTLINE`, the old default, moved to From skin on every profile), the v8 and v9 steps (colors and shadow onto the skin; a stored old default border to None) the v10 step (a stored `Ka0s Friz Quadrata TT`, deleted by LibKa0s v1.85.0, moved to `Ka0s Ubuntu` on every profile, R3-FRIZ) and the v11 step (target and focus kept off and linked on every profile that existed before the load, ATF-02; see below), landing on `global.schemaVersion = 11`. Each step logs one `[Migrate]` debug line only when it changed something, and the run ends with one `v<first> → v<last>` line. They wait until logging is first turned on, because the upgrade runs at login with logging off. The runner alone moves the stamp, and only past a step that returned: each `apply` runs under `pcall`, and one that raises leaves the stamp at the last completed step, stops the ladder and prints one chat line naming the stop, so the next load retries it. **A new schema version is one new row in `SCHEMA_STEPS`**; `NS.SCHEMA_VERSION` follows it without a second edit.

It is a safe no-op when the DB is absent (no `db.global` to touch).

### The v3 lift, and why the gate is per-profile

v3 moved bar appearance from flat `db.profile.<key>` to `db.profile.units.<unit>.<key>`. `NS.MigrateProfileToV3(profile)` seeds any missing unit table from the defaults, moves the pre-v3 flat appearance keys (and the saved `position`) onto the **player** unit, clears the flat originals, and stamps `profile.schemaVersion = 3`. A user upgrading sees an identical bar in an identical spot.

Three things about that function are deliberate and load-bearing:

- **It is gated on a version stamp, never on `profile.units == nil`.** Under real AceDB-3.0 the mere act of reading `db.profile` triggers the library's own `copyDefaults`, which fills every missing key — including the whole new `units` table — from `NS.defaults` before any migration code runs. `profile.units` is therefore *never* nil on an upgrading install, and a `units == nil` guard would make the lift permanently dead code: the user's saved `barWidth` / `barColor` / `position` would be silently orphaned.
- **The gate is the *per-profile* stamp, `profile.schemaVersion`.** The lift is a per-profile mutation, so the account-wide stamp cannot gate it: a user with "Default" and "Raid" both pre-v3 who upgrades while on Default would migrate Default, flip the account-wide stamp to 3, and strand Raid's flat keys forever. This was once a recorded deviation from Ka0s standard savedvariables-§1. Since standard v2.65.0, §1 sanctions exactly this route (a per-profile stamp, re-run from AceDB's profile callbacks and swept at load), so the register row is retired; [recorded-decisions.md → Retired register rows](./recorded-decisions.md#retired-register-rows) records why, along with the two residual differences (the default of `1` and the lift writing its own stamp). The account-wide stamp still exists and still drives the v2 step.
- **The per-profile default is `1`, not `3`.** `copyDefaults` fills every absent key before `RunMigrations` reads the profile, so a default of `3` would stamp every pre-v3 profile as already-migrated on first touch — the exact failure mode the `units == nil` guard had. A default of `1` makes an unstamped profile read as what it is: pre-v3.

### Where the lift is applied

Two mechanisms, composing on the one stamp so they cannot double-apply:

| When | What it covers |
|------|----------------|
| `NS:InitDB` → `RunMigrations` → `migrateAllProfiles` | The active profile, **plus every profile in the raw saved store** (`db.sv.profiles`, AceDB's name → profile-table map), before the account-wide stamp flips to 3. The `db.sv` lookup is guarded, so the no-AceDB fallback — which has no such store — simply migrates its single profile. |
| `NS.OnProfileChanged` | Any profile that only *appears* after that sweep: copied in from another character, restored from a backup SavedVariables file, or reset back to defaults. Lifted the moment it becomes active. |

`MigrateProfileToV3` returns `false` immediately for a profile that already carries the stamp, so running both is a no-op on the second pass; it also returns `false` when it stamped a profile that had nothing to move, which is what keeps the `[Migrate]` count honest. `tests/test_database.lua` covers all three cases — two pre-v3 profiles both lifted at `InitDB`, a profile appearing after the upgrade lifted on profile change, and proof the two do not double-apply.

### v11: a new profile's three bars, and what an existing one keeps

A new profile shows all three bars, none linked (`defaults/Profile.lua`, ATF-02, the owner's call of 2026-11-23). AceDB stores only what differs from a default and strips a value equal to its default at logout, so an existing profile that never touched target or focus stores no `enabled` and no `mirror` for them, and would read the new defaults at its next login. The v11 step writes the old values (`enabled = false`, `mirror = true`, `NS.LEGACY_UNIT_FLAGS`) into every profile that existed before the load and stored none; a value the player stored is kept. Both written values differ from the new defaults, so AceDB keeps them.

"Existed before the load" is a snapshot: `NS:InitDB` records, before `AceDB:New`, which of the four flags each profile in the raw SavedVariables table stores (`NS.SnapshotLegacyUnitFlags`). The defaults merge fills the active profile in place the moment it is read, after which a stored value and a merged default cannot be told apart, so the snapshot is the only point where the question has an answer. The step reads the snapshot and nothing else; a direct `RunMigrations` call has none and writes nothing. A profile created afterwards (the Profiles page, `/at profile new`) is in no snapshot, and the ladder never runs again for it, so it gets the new defaults; so does a reset profile. A profile restored from an old backup after the stamp moved reads the new defaults too, the accepted gap, unless it is pre-v3: the v3 lift writes the old values whenever it lifts something, since such a profile predates target and focus. `tests/test_profiledefaults.lua` pins each case.

## Bar position is per-profile *and* per-unit

Each bar's saved position lives at `db.profile.units.<unit>.position = { point, relPoint, x, y, relativeTo }` (`relativeTo` the frame an attached bar sits on, AT-6), read and written only through `NS.Units.Position` / `NS.Units.SetPosition` (`core/Units.lua`). It is written by dragging, architecture-§5 named non-setting state whose owner and writers are named in [schema.md → Named non-setting state](./schema.md#named-non-setting-state), and by the Appearance page's **Position** rows (ATF-03), `units.<unit>.position.x` / `.y`, which read and write the whole table through their own `get` and `set` — and it is **never mirrored**: a mirrored position would stack every linked bar on one spot, so `position` (like `enabled`) stays per-unit even while a unit mirrors the player's appearance.

There is no flat `db.profile.position` any more; the v3 lift moves the pre-v3 key to `units.player.position` and deletes it.

Switching profiles re-applies each unit's new `position` — or centers that bar at its stacked default when the new profile has none — via the `MSG.POSITION` fan-out to `RestoreBarPosition(unit)`. That is the entire reason `POSITION` leads the `OnProfileChanged` refresh chain: without it, switching profiles would update colors / sizes / textures but leave every bar at the old position.

Clearing positions goes through **one** implementation, `Helpers.ResetAllPositions` (`settings/UnitPanel.lua`): it calls `NS.Units.SetPosition(unit, nil)` for every unit in `NS.Units.LIST` and republishes `MSG.POSITION`. Three entry points delegate to it — `/at resetposition` (`settings/Slash.lua`), the **Reset Position** button on the General page (`settings/General.lua`) and the Appearance page's **Defaults** (`settings/Appearance.lua`). The Appearance page's per-bar **Reset position** is `Helpers.ResetUnitPosition(unit)`, the same clear for one unit. Since ATF-03 both clear through the Position rows (the anchor back on the center, both offsets to their stacked default, which stores nil) rather than writing the table directly; [schema.md → `units.<unit>.position`](./schema.md#unitsunitposition) lists every writer. Both refresh an open page's values (`NS.RefreshOptionsValues`), and so does a drag. `Helpers.RestoreAllDefaults` used to be a third, through an `afterRestoreAll` hook, because `position` is written by dragging rather than by a schema row and `ApplyDefault` never touches it. It is not any more: options-ui-§12 makes Reset All Settings a **profile reset** (the descriptor's `resetProfile` → `db:ResetProfile()`), and a position lives *in* the profile, so it comes back with everything else. They diverged here once: the panel button used to nil the pre-v3 flat `db.profile.position`, a key the v3 migration deletes, so it cleared an already-nil key and every bar re-anchored from its untouched `units.<unit>.position` — a silent no-op. Do not re-inline the loop at any call site.

## See also

- [data-flow.md](./data-flow.md) — the full bootstrap, absorb-update, and profile-change sequences.
- [settings-panel.md](./settings-panel.md) — the canvas panel shell and how `RefreshOptionsPanel` repaints widgets.
- [schema.md](./schema.md) — the schema registry that drives `/at list/get/set` and the panels.
- [scope.md](./scope.md) — the "position is per-profile" resolved decision.
