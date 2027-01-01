# Data flow

How values move through the addon at runtime: the two-phase bootstrap (`OnInitialize` → `OnEnable`), the absorb-update path (event → coalescing repaint scheduler → render), the settings-write path, and the profile-change refresh chain.

## Bootstrap (AceAddon lifecycle)

`core/AbsorbTracker.lua` promotes `NS` into an AceAddon (`AceAddon:NewAddon(NS, addonName, "AceEvent-3.0", "AceTimer-3.0", "AceConsole-3.0")`) and stores the object at `NS.addon`. AceAddon then drives two lifecycle callbacks in order — `OnInitialize` at `ADDON_LOADED` timing, `OnEnable` at `PLAYER_LOGIN` timing.

### `addon:OnInitialize` — DB + command registration

```
OnInitialize (ADDON_LOADED)
    │
    ├─▶ NS:InitDB()                     -- core/Database.lua
    │     ├─ AceDB:New("AbsorbTrackerDB", NS.defaults, true) → NS.db
    │     │     └─ RegisterCallback OnProfileChanged / OnProfileCopied /
    │     │        OnProfileReset / OnProfileDeleted → NS.OnProfile<Event> (guarded for headless)
    │     ├─ fallback when AceDB absent:
    │     │     NS.db = { profile = AbsorbTrackerDB, global = {} }
    │     └─ NS:RunMigrations()          -- idempotent; v3 lifts flat appearance
    │                                    --   keys onto profile.units.player,
    │                                    --   backfills missing keys (flat +
    │                                    --   per-unit), v2 drops updateInterval
    │                                    --   from every stored profile ... v6 puts
    │                                    --   every bar's media back on the skin,
    │                                    --   v7 moves a stored OUTLINE flag to
    │                                    --   From skin, v8 puts colors and shadow
    │                                    --   on the skin, per profile, v9 moves a
    │                                    --   stored old default border to None,
    │                                    --   v10 a stored Ka0s Friz pick to Ubuntu,
    │                                    --   v11 keeps old profiles' target and focus
    │                                    --   bars off and linked
    │
    ├─▶ NS.ApplySkinChoice()            -- core/SkinSetup.lua: the profile's skin
    │                                    --   (Skin:SetChoice), before anything paints
    │
    ├─▶ NS.Slash:Register()             -- settings/Slash.lua registers the
    │                                    --   /at + /absorbtracker chat commands
    │
    └─▶ NS.Launcher:Register()          -- core/LauncherSetup.lua: the minimap button
                                        --   and broker entry, last because it needs
                                        --   db.global.minimap
```

The flat→profile migration lives in `NS:RunMigrations` (`core/Database.lua`), not in the bootstrap body, and runs its steps in this order. Steps 1 and 2, the pre-ladder sweep, run under one `pcall` (ABT-20): a malformed stored profile (a `units` that is not a table, a stamp that is not a number) that raises there logs `[Migrate] pre-ladder sweep failed`, prints one chat line (`Settings upgrade stopped at v<stamp>; it will retry on next login`) and returns before the ladder, so the stamp does not move and `OnInitialize` completes:

1. **v3 lift** (`migrateAllProfiles` → `NS.MigrateProfileToV3`, gated per profile on `profile.schemaVersion < 3`): moves the pre-v3 flat appearance keys (`barWidth`, `barColor`, `position`, ...) onto `profile.units.player`, overwriting whatever the backfill step below would otherwise seed there, clears the flat originals, and stamps that profile at 3. It runs over the active profile **and every profile in the raw saved store** (`db.sv.profiles`, guarded — the no-AceDB shim has none), because the lift is a per-profile mutation: migrating only the active profile would strand every other pre-v3 profile's saved layout forever. **Gated on a version stamp, not on `profile.units == nil`** — under real AceDB-3.0, the very act of reading `NS.db.profile` already triggered AceDB's own `copyDefaults` (its `dbmt.__index` lazily fills every missing key, including the whole new `units` table, straight from `NS.defaults`), so on a real upgrading install `profile.units` is *never* nil by the time this runs — a `units == nil` guard would make the whole block permanently dead, silently orphaning the user's pre-v3 values under brand-new factory defaults. The stamp is the only reliable "does this profile predate v3" signal, because `copyDefaults` only ever fills an *absent* key — which is also why the per-profile default is `1`, not `3` (see [profiles.md](./profiles.md)). `NS.OnProfileChanged` re-runs the same per-profile lift for any profile that only appears after this sweep.
2. **Backfill** (unconditional, idempotent): walks `NS.defaults.profile` and copies any key still missing from `db.profile` — both the six flat globals (`enabled`, `visibility`, `scale`, `alpha`, `locked`, `throttleWindow`) plus the per-profile `schemaVersion` stamp and, per unit in `NS.Units.LIST`, any missing per-unit appearance key (deep-copying table defaults so a saved-variable mutation can't reach back into the defaults). Because it only fills absent keys, it is a no-op on the second run — this step absorbs the legacy pre-AceDB flat-SavedVariables shape and the no-AceDB fallback.
3. **The account-wide ladder** — one loop over the file-local `SCHEMA_STEPS` array, which is the ordered list of `{ to = N, apply = function(profile) ... end }` rows. The stored stamp starts from `0` (the shipped default, and what an absent stamp reads as — savedvariables-§1), and the runner's target is `NS.SCHEMA_VERSION`, derived from the last row's `to` rather than written a second time. For each row whose `to` is above the stored `g.schemaVersion`, the loop runs `apply` under `pcall`, then stamps `g.schemaVersion = to`. The runner owns the stamp: a step never writes it, and a step that **raises** leaves it at the last completed step, logs a `[Migrate] step v<to> failed: <reason>` line, prints one chat line (`Settings upgrade stopped at v<old> -> v<to>; it will retry on next login`) and stops the ladder, so the next load retries that step instead of skipping it. The line promises only the retry (ABT-20): a step walks every profile, so the profiles before the one that raised may already be changed. `apply` runs *before* the stamp line, so a step's own output still precedes its version line, and the ladder climbs one version at a time rather than jumping. The rows today, v2 through v11:
   - **v2**: retires the dead `updateInterval` key (the repaint path moved from a poll ticker to the event-driven `throttleWindow` scheduler) from **every** profile in the store. It used to clear the active profile only, which under the account-wide stamp left the key on every other stored profile for good.
   - **v3**: stamp-only. This is the DB-wide marker; the *per-profile* stamps were already written in step 1, so there is nothing account-wide left to do.
   - **v4**: drops the dead `hidden` master toggle from **every** profile in the store via `dropKeyEverywhere` (same all-profiles reasoning as the v3 lift — a key left on an inactive profile returns the moment the user switches to it). The per-unit `enabled` flags replaced it, so a surviving `hidden = true` would suppress every bar with no UI left to clear it.
   - **v5**: maps the `showOnlyInCombat` **boolean** onto the four-value `visibility` **dropdown** (`true` → `"inCombat"`, `false` → `"always"`), on every profile in the store, then deletes the boolean. A stored-value *type* change takes a ladder step in the same change as the row (options-ui-§15); changing the row's type alone would meet a stored `true` where the panel expects one of four strings and lose a setting the player already made, silently. It runs **after** the backfill above, and the old value deliberately wins over the `"always"` the backfill just seeded.
   - **v6**: the one-time reset onto the skin (skinning-§6, the owner's ruling O2). On every profile in the store, each stored *Use the skin's ...* companion (`barTextureFromSkin`, `borderFromSkin`, `fontFromSkin`, under every stored `units.<unit>`) is set back on through `LibKa0s-Skin-1.0`'s `ResetToSkin`, or directly when the library is absent. Only a companion that is stored is named: an absent one already reads its default, `true`, so naming it would only store a redundant value (the filter predates LibKa0s v1.81.0, whose `ResetToSkin` sets a named companion true stored or not, and stays because the step has shipped). The stored picks and every color are left alone, and the account-wide stamp is what makes it once, so a companion the player unticks afterwards stays off. It logs `[Migrate] put the bars back on the skin on N profile(s)` only when a companion actually moved.
   - **v7**: Font flags From skin (LibKa0s v1.82.0, ruling D-07). On every profile in the store, a stored `units.<unit>.fontFlags` equal to the old default, `OUTLINE`, becomes `"@skin"` (From skin, the new default, resolved through the Skin tab's Font outline); any other stored flag is the player's and stays, and an absent one already reads the new default. The account-wide stamp makes it once. It logs `[Migrate] moved the bars' Font flags to From skin on N profile(s)` only when a flag moved.

   - **v8**: the bars' colors and shadow onto the skin (FS-AT-FLIP, the owner's rulings of 2026-11-01). `NS.ResetProfileToSkin` over every profile in the store: the eight `SKIN_COMPANION_KEYS` set on and `fontFlags` to `"@skin"`, every stored color and pick kept. Gated per profile on `skin.fullSkinReset`, so it also runs safely at every init and from `adoptProfile`, and a companion turned off afterwards stays off.

   - **v9**: the shipped border style is `None` (FS-AT-GATE, LibKa0s v1.85.0). A skin's `None` hands the stored style back, so an old default would draw on every bar. On every profile a stored `Blizzard Tooltip` becomes `None`, unless that bar's `borderFromSkin` is off, which draws it. Any other pick stays. Account-wide, once: from here a stored Blizzard Tooltip is a pick.
   - **v10**: LibKa0s v1.85.0 deleted `Ka0s Friz Quadrata TT` (R3-FRIZ; LibKa0s R3-L7) and WoW Default draws `Ka0s Ubuntu`. `NS.RetireFonts` moves every stored string naming the deleted face, at any depth, to `Ka0s Ubuntu` on every profile. Blizzard's own `Friz Quadrata TT` stays.
   - **v11**: a new profile shows all three bars, unlinked (ATF-02, the owner's call of 2026-11-23). On every profile that existed before this load (the snapshot `NS:InitDB` takes before AceDB touches the store), a target or focus bar that stores no `enabled` or no `mirror` gets the old value written in (`NS.LEGACY_UNIT_FLAGS`: off and linked), so it keeps what it showed. A value the player set stays. See [profiles.md](./profiles.md#v11-a-new-profiles-three-bars-and-what-an-existing-one-keeps).

**Adding a schema version is one new row appended to `SCHEMA_STEPS`**, not another `if g.schemaVersion < N` arm — the loop already owns the ordering, the logging and the stamp.

Every ladder step is idempotent and logs one `[Migrate]` line only when it actually fires, and the run ends with one `v<first> → v<last>` line. The upgrade runs at login with logging off, so the lines wait and land when logging is first turned on ([debug.md](./debug.md#coverage)).

### `addon:OnEnable` — the login body

`OnEnable` reproduces the old `PLAYER_LOGIN` sequence exactly (minus the DB init, which moved earlier into `OnInitialize`):

```
OnEnable (PLAYER_LOGIN timing)
    │
    ├─▶ NS.ClearLSMCache()             -- drop cached LSM ref (late-loading libs)
    ├─▶ NS.GetLSM()                    -- re-fetch LibSharedMedia
    │
    ├─▶ NS.bus:SendMessage(NS.MSG.POSITION)    -- ▶ Display: re-apply saved position or center
    ├─▶ NS.bus:SendMessage(NS.MSG.APPEARANCE)  -- ▶ Display: size, textures, colors, border, font
    ├─▶ NS.bus:SendMessage(NS.MSG.REPAINT)     -- ▶ Timer: coalesced initial value paint
    │
    ├─▶ self:SyncUnitEventFrames()          -- re-run on every UNITS message, not just here
    │     for each unit in NS.Units.LIST:
    │       ├─ enabled  ─▶ [that unit's private frame]
    │       │               NS.SafeRegisterUnitEvent(frame, <amount event>, rejected, <token>)
    │       │                 -- UNIT_ABSORB_AMOUNT_CHANGED, or UNIT_HEAL_ABSORB_AMOUNT_CHANGED on a heal-absorb bar
    │       │               NS.SafeRegisterUnitEvent(frame, "UNIT_MAXHEALTH", rejected, <token>)
    │       └─ disabled ─▶ [that unit's private frame]:UnregisterAllEvents()
    │           each frame's OnEvent closure ─▶ OnAbsorbChanged / OnHealAbsorbChanged / OnMaxHealthChanged
    │     ├─ target or targetheal enabled ? NS.SafeRegisterEvent(self, "PLAYER_TARGET_CHANGED", "OnUnitSwap", rejected)
    │     │                                 : UnregisterEvent("PLAYER_TARGET_CHANGED")
    │     └─ focus or focusheal enabled ? NS.SafeRegisterEvent(self, "PLAYER_FOCUS_CHANGED", "OnUnitSwap", rejected)
    │                                   : UnregisterEvent("PLAYER_FOCUS_CHANGED")
    ├─▶ self:RegisterLifecycleEvents()      -- LIFECYCLE_EVENTS, one { event, method } pair each:
    │     NS.SafeRegisterEvent(self, "PLAYER_ENTERING_WORLD", "OnEnterWorld", rejected)
    │     NS.SafeRegisterEvent(self, "PLAYER_REGEN_DISABLED", "OnEnterCombat", rejected)
    │     NS.SafeRegisterEvent(self, "PLAYER_REGEN_ENABLED", "OnLeaveCombat", rejected)
    │     NS.SafeRegisterEvent(self, "ADDON_LOADED", "OnAddonLoaded", rejected)   -- AT-6
    │
    │     (rejected = NS.State.rejectedEvents; a refused name returns false, is appended
    │      to it once and logged under the Events debug tag — the calls after it still run)
    │
    ├─▶ if NS.CreateOptionsPanel then
    │       NS.CreateOptionsPanel()    -- registers parent + sub-pages
    │   end
    │
    └─▶ NS.MaybeShowSkinPicker()       -- the first-run skin picker, while this profile's
                                       --   skin.pickerSeen is false and the latch is up
```

The `UNIT_*` events (each bar's amount event, `UNIT_ABSORB_AMOUNT_CHANGED` or on a heal-absorb bar `UNIT_HEAL_ABSORB_AMOUNT_CHANGED`, and `UNIT_MAXHEALTH`) go through **one private `CreateFrame` frame per unit** with `RegisterUnitEvent`, not AceEvent — the events-frames-taint-§1 unit-filter carve-out ([ARCHITECTURE.md → Event Subscriptions](./ARCHITECTURE.md#the-per-unit-frames-are-the-unit-filter-carve-out)). These events fire for *every* unit the client knows about; AceEvent-3.0 shares one frame and cannot `RegisterUnitEvent`, so a plain `RegisterEvent` would pay a C→Lua dispatch per unit only to discard all but ours. The private frames filter at the C layer instead. **A frame each, rather than packing tokens:** `RegisterUnitEvent` filters at most two unit tokens per registration, so six bars could never share one frame anyway — and with a frame each, enabling or disabling a bar is a registration change on that unit's own frame, leaving a **disabled unit registered for nothing at all**. `PLAYER_TARGET_CHANGED` / `PLAYER_FOCUS_CHANGED` stay on AceEvent but are gated on the same flag by the same function, which is where the saving actually lands (they fire on every swap in ordinary play). `PLAYER_ENTERING_WORLD`, the combat pair and `ADDON_LOADED` (AT-6) are unconditional AceEvent subscriptions. **Every one of those eight registrations is pcalled** (events-frames-taint-§1): the file-local `safeRegister` / `safeRegisterUnit` in `core/AbsorbTracker.lua` call `NS.SafeRegisterEvent` / `NS.SafeRegisterUnitEvent` (`LibKa0s-Core-1.0` minor 8, bound by `core/CoreSetup.lua`), which front-gate on `C_EventUtils.IsEventValid` where present and `pcall` the registration. The client raises on an unknown event name, so without the helper one name a patch retires would take every registration after it down; through it, the refused name costs only itself and lands once in `NS.State.rejectedEvents`, which `/at debug events` prints and the `[Init]` summary counts. The `if NS.CreateOptionsPanel then ... end` guard is the [forward-reference pattern](./module-map.md#forward-references) — in practice the call always succeeds because all files load synchronously before `OnEnable` fires, but the nil-check keeps the load-order coupling soft.

### The latch gate, and what the registrations record

**Everything between `GetLSM` and `CreateOptionsPanel` in the diagram above runs only while the
lifecycle latch is up.** `OnEnable` calls **`NS.SyncEnabledHold()`** straight after `GetLSM`, and an
addon that comes up disabled publishes nothing and registers nothing at all: it does not register
six events and six unit frames only to tear them down in the same turn
([lifecycle.md](./lifecycle.md)). `CreateOptionsPanel` sits outside that gate, because the settings
registration is setup rather than a feature. The three publishes reach `RestoreBarPosition` /
`UpdateBarAppearance` (Display) and `RequestRepaint` (Timer), so the login paint lands one
`throttleWindow` later, not synchronously.

The per-unit frames are built once, while `addon.__unitEventFrames` is nil, and reused: every later
call (the `UNITS` message, `StandUp`) changes only their registrations. Before per-unit gating this
was two frames, `"player", "target"` on one and `"focus"` on the other, packed against
`RegisterUnitEvent`'s two-token cap. `StandUp` inherits all eight pcalled registrations through
`RegisterLifecycleEvents` and `SyncUnitEventFrames`. A refused event name is logged under the
`Events` debug tag, appends `, rejected events: <n>` to the `[Init]` summary when the list is
non-empty, and prints on `/at debug events`. With the library absent, `core/CoreSetup.lua`'s stub
keeps the `pcall` and the list and drops the `IsEventValid` front gate. `tests/test_events.lua`
drives both halves through the kit's `__badEvents`.

## Absorb-update path

```
[a tracked unit gets a shield]       [max health changes]     [target/focus swap]   [zone transition]
        │                                     │                       │                    │
        ▼                                     ▼                       ▼                    ▼
UNIT_ABSORB_AMOUNT_CHANGED           UNIT_MAXHEALTH          PLAYER_TARGET_CHANGED  PLAYER_ENTERING_WORLD
(enabled units only; one private     (enabled units only;    / PLAYER_FOCUS_       (AceEvent →
 unit-event frame each →               one frame each →        CHANGED (AceEvent,     addon:OnEnterWorld)
 addon:OnAbsorbChanged)                 addon:OnMaxHealthChanged) gated on enabled →
                                                                 addon:OnUnitSwap)
        │  (debug line, player-only,          │                       │                    │
        │   gated on NS.State.debug)          │                       │ also VISIBILITY     │
        └─────────────────┬────────────────────────────────────────────┴────────────────────┘
                           ▼
        NS.bus:SendMessage(NS.MSG.REPAINT)   -- producers publish; never call Display directly
                           │
                           ▼
   [Timer's NS.Timer.__ev subscriber] ─▶ NS.RequestRepaint()
                           │
                           ▼
        pending? ──yes──► coalesce (no-op; a repaint is already queued)
           │no
           ▼
   NS.addon:ScheduleTimer(fn, throttleWindow)   -- trailing-edge one-shot AceTimer
                           │
                           ▼ (fires once, ~throttleWindow seconds later)
                NS.UpdateAbsorbBar()             -- direct intra-concern call (Timer → Display),
                           │                        called once per unit, looping NS.Units.LIST
        ┌──────────────────┼──────────────────┐
        ▼                  ▼                  ▼
  NS.Units.Amount(unit)     NS.ResolveBarMax(unit) statusBar:SetValue
                                              valueText:SetText
                                              (AbbreviateNumbers)
```

**One coalesced repaint fans out to every bar — not one schedule per bar.** A single `REPAINT` message (however it was triggered — an absorb or heal-absorb event on any bar, a max-health change, a target/focus swap, or a zone transition) reaches `NS.RequestRepaint()` exactly once; when its one-shot AceTimer fires, `NS.UpdateAbsorbBar` runs once **per unit**, in a plain loop over `NS.Units.LIST` (the same order `NS.ForEachUnit` walks), reading each bar's own amount (`NS.Units.Amount`, on the bar's client unit) against its own bar maximum (`NS.ResolveBarMax`). There is no per-unit throttle bookkeeping — `throttleWindow` and the coalescing pending-flag are both global.

**Repaints are purely event-driven — there is no polling ticker.** Producers never call the display module directly; they publish `NS.MSG.REPAINT` on the bus (architecture-§4, see [message-bus.md](./message-bus.md)). `modules/Timer.lua` owns the sole `REPAINT` subscription (on its own `NS.Timer.__ev` target) and funnels it through `NS.RequestRepaint()`, a coalescing scheduler: if a repaint is already queued, a burst of events (heavy combat stacking absorbs) collapses into that single pending repaint instead of scheduling another. The one-shot AceTimer fires once per `throttleWindow` (default 0.1s) and calls `NS.UpdateAbsorbBar()` for every unit (a direct intra-concern call, Timer → Display), then clears itself so the next event starts a fresh cycle. Idle = zero repaints. Login (`OnEnable`), profile change (`NS.OnProfileChanged`), and the `/at update` verb also publish `REPAINT` — they coalesce through the same throttle rather than painting directly. `/at toggle [player|target|focus|playerheal|targetheal|focusheal]` publishes nothing itself: it writes `units.<unit>.enabled` through `NS.SetByPath`, and that row's `onChange` (`settings/General.lua`) publishes `UNITS` first — so the unit is already listening — then `APPEARANCE`, then, only when the bar is now on, `REPAINT`. The verb and the Appearance page's **Enable this unit** box travel one path.

**Mirror resolution sits between the schema read and the paint, not inside the repaint path itself.** `UpdateAbsorbBar` and `UpdateBarAppearance` never read `db.profile.units` directly — every appearance value comes from `NS.Units.Get(unit, key)` (`core/Units.lua`), which resolves `NS.Units.SourceUnit(unit)` (the player, if `unit` is mirrored; `unit` itself otherwise) *before* reading the config table. So a mirrored target bar's repaint reads the player's texture/color/font settings on every paint — live, not snapshotted — while its absorb value (`UnitGetTotalAbsorbs("target")`) and position stay the target's own, since neither is ever mirrored.

## Settings-write path

```
Slash:  /at set <path> <value>             Panel widget OnValueChanged
            │                                          │
            ▼                                          ▼
cli:CliSet(rest) → lib.ParseValue        local set(row, value)
            │  (LibKa0s-Slash-1.0)     (LibKa0s-Options-1.0 — file-local)
            │                                          │
            └────────────────┬─────────────────────────┘
                             ▼
                  NS.SetByPath(path, value)
                             │
                  ┌──────────┴───────────┐
                  ▼                      ▼
       store (path, v)          onChange / announce   -- publishes, never calls Display directly
       NS.SetPath(db.profile,   default:  bus ▶ APPEARANCE
         path, v)  -- walks dotted
         paths (units.<unit>.<key>)
         same as flat ones
                                enabled:    bus ▶ UNITS + APPEARANCE (+ REPAINT when on)
                                visibility: bus ▶ VISIBILITY (+ REPAINT when shown)
                             │
                             ▼
                   (slash path → NS.RefreshOptionsPanel;
                    panel set() → Helpers.RefreshScalars
                    so paired controls re-sync -- every refresher
                    re-pulls its row's value into its widget, and
                    only the slash path is entitled to redraw)
                             │
                             ▼
                   GetBarColor / GetBgColor / GetBorderColor
                   re-read live values on the next paint
                   (no caching — class color toggles "just work")
```

The slash and panel paths converge on `NS.SetByPath` (`settings/Schema.lua`) — the single write seam (the `LibKa0s-Schema-1.0` instance's `Set`) that stores the value, then runs the row's `onChange` and the announce. A reset to a row's default (`/at reset`, a page's Defaults button) reaches the same seam through `NS.ApplyDefault`, which only builds the copied default and hands it to `SetByPath`, so a single-row reset logs the same `[Set]` line as any other write. A bulk act — a page's Defaults, Reset All, **Copy from Player** — runs inside the `NS.Bulk` bracket instead: every row is still written and still fires its `onChange`, but the log collapses to one `[Set] <act> <scope>: N rows` line, N being the rows whose stored value changed (debug-logging-§10). The seam runs `row.onChange` and then the descriptor's `announce`, which, for a row with no `onChange`, publishes `NS.MSG.APPEARANCE` on the bus (so the write path signals the display module instead of calling `UpdateBarAppearance` across the module boundary). The panel's local `set(row, value)` is library code — `libs/LibKa0s/OptionsWidgets.lua`, file-local to the widget makers — and reaches `SetByPath` through the `set` closure the addon declares in its options descriptor (`settings/OptionsSetup.lua`), then calls `Helpers.RefreshScalars` -- the value tier, which re-runs `ctx.refreshers` in place on a page that is on screen and never rebuilds it, so a checkbox click cannot release the widget whose callback is still on the stack; the slash path (LibKa0s-Slash-1.0's `CliSet`, through the `set` closure in the descriptor `settings/Slash.lua` hands it) calls `SetByPath` then `NS.RefreshOptionsPanel` (which itself routes to `Helpers.RefreshAllPanels`). Color getters resolve `useClassColor*` at call time, so no explicit "switch class color on" wiring is needed — the next paint reads the current toggle state and produces the right color.

The color-picker widget takes a separate throttled route: mid-drag it writes through `SetByPath` on a 50 ms window (the library's `COLOR_THROTTLE`, backed by the descriptor's `scheduleTimer` → `NS.addon:ScheduleTimer`, a one-shot AceTimer) and deliberately skips `RefreshAllPanels` to avoid churning the panel every frame of a drag. The throttle is optional at the library level: a host that supplies no `scheduleTimer` commits every drag frame immediately.

(`AceConfigDialog` is **not** in this path. It's used only inside the Profiles sub-page, where `settings/Profiles.lua` opens the AceDBOptions UI; for every other sub-page the AceGUI widget callbacks call directly into the local `set()` defined in `libs/LibKa0s/OptionsWidgets.lua`.)

## Profile-change refresh

When AceDB fires one of its profile callbacks, the active `db.profile` flips. The callbacks were wired inside `NS:InitDB` (`core/Database.lua`), one handler per event (`core/AbsorbTracker.lua`). Each logs its event's one debug line and then runs the same body, which re-renders the bar and the panel against the new values:

```
OnProfileChanged → NS.OnProfileChanged   [Profile] changed → <name>
OnProfileCopied  → NS.OnProfileCopied    [Set] copied profile '<source>' → '<name>'
OnProfileReset   → NS.OnProfileReset     [Set] reset profile '<name>' to defaults (N rows)
OnProfileDeleted → NS.OnProfileDeleted   [Set] deleted profile '<name>'   (logs only: nothing to adopt)
    │   (a switch inside NS.WithAdoptionDeferred -- `/at profile new` -- logs its line and stops
    │    there: the counted reset straight after adopts the profile, once)
    │
    ▼
adoptProfile()   -- the shared body
    │
    ├─▶ NS.MigrateProfileToV3(db.profile)
    ├─▶ NS.HideSkinPicker()                    -- the picker down quietly, its preview put back
    ├─▶ NS.ApplySkinChoice()                   -- the new profile's skin, Scope, overrides, outline
    ├─▶ NS.SyncEnabledHold()                   -- the latch re-reads the new profile's `enabled`
    ├─▶ NS.bus:SendMessage(NS.MSG.UNITS)       -- ▶ the unit event registrations follow the profile
    ├─▶ NS.MaybeShowSkinPicker()               -- a new or reset profile shows the picker again
    ├─▶ NS.bus:SendMessage(NS.MSG.POSITION)    -- ▶ Display: new profile's saved position
    ├─▶ NS.bus:SendMessage(NS.MSG.APPEARANCE)  -- ▶ Display: size, textures, colors, border, font
    ├─▶ NS.bus:SendMessage(NS.MSG.REPAINT)     -- ▶ Timer: repaint absorb value against new profile
    │
    └─▶ if NS.RefreshOptionsPanel then
            NS.RefreshOptionsPanel()  -- routes to Helpers.RefreshAllPanels
        end
```

`Helpers.RefreshAllPanels` walks every registered panel ctx and runs every refresher closure each widget maker registered. Each refresher re-reads its row's value from `db.profile` and pushes it back into the AceGUI widget via `SetValue` / `SetColor` (which AceGUI does NOT fire `OnValueChanged` for — so no recursion). The Profiles sub-page is driven by `AceConfigDialog:Open(...)` and re-pulls its own state on the next show.

## Visibility composition

`NS.ShouldShowBar(unit)` (`modules/Display.lua`) is the single source of truth for whether a given unit's bar is on screen — a four-step ladder, first `false` wins (ahead of it sits a step 0 that is not part of the schema: `NS.IsStoodDown()`, the lifecycle latch from `core/Lifecycle.lua`, which is down while either the `disabled` hold — the addon-wide `enabled` row — or a perf run's `perf` hold is taken). Step 0 is **not** the stand-down itself: by the time it answers no, `StandDown` has already unregistered every event, bus subscription and timer; the rung only keeps a combat transition, a target swap or a settings change from re-showing a bar behind the latch's back ([lifecycle.md](./lifecycle.md)):

1. the per-unit `NS.Units.IsEnabled(unit)` flag (the three heal-absorb bars ship `false`) — a different setting from the addon-wide `enabled` row, and §15 forbids conflating them: that one is *whether the addon runs at all* and reaches this ladder only through the latch, the six are *which bars exist*. Neither is the pre-v4 `hidden` global returning; that key was dropped because nothing in the UI could clear it. Past this step, being **unlocked** answers *shown* and skips steps 2 and 3, so a bar can be seen and placed with no target and under any `visibility` (this rung was test mode's until options-ui-§15 exempted the addon from that row — the lock is the one preview switch now). A **running sim** answers *shown* here too (`NS.SimShowsBars()`, TS-2), so the made-up fight plays on every enabled bar whatever the visibility mode and with no target or focus; its stop clears the flag and publishes `VISIBILITY`, which hides them again,
2. the `visibility` dropdown — `always` / `inCombat` / `outOfCombat` / `never`, where an unrecognized stored value reads as `always` (a hidden addon with no visible cause is the worse failure). The combat arms key off actual player combat, **not** `InCombatLockdown()`, which lags the `PLAYER_REGEN_DISABLED` transition — see `docs/midnight-quirks.md`,
3. for target/focus only, `UnitExists(unit)` — **not** an absorb comparison (`UnitGetTotalAbsorbs` is a secret in restricted content and comparing it to zero raises; the same constraint recorded in `docs/scope.md` for the declined audio-alert feature),
4. otherwise shown.

A disabled unit is also unregistered from its absorb / max-health events entirely (`addon:SyncUnitEventFrames`, driven by the `UNITS` message), so step 1 rarely even gets the chance to reject a paint — the event that would have triggered it never reaches Lua.

`NS.ApplyVisibility(unit)` calls `NS.ShouldShowBar(unit)` and shows/hides that unit's bar frame accordingly (all six bar frames are plain, non-secure frames, so this is taint-free even mid-combat). `NS.UpdateBarAppearance(unit)` ends with a call to `NS.ApplyVisibility(unit)`, and `NS.UpdateAbsorbBar(unit)` early-returns (skipping the paint) when `NS.ShouldShowBar(unit)` is false — so both the settings-write path and the repaint path stay consistent with the same ladder without each caller re-deriving it. The bus handlers (`APPEARANCE`/`VISIBILITY`/`POSITION`) call these per-unit functions once for each of `NS.Units.LIST` via `NS.ForEachUnit`.

## Other events

| Event | Handler | What it does |
|-------|---------|--------------|
| `ADDON_LOADED` (AT-6) | `addon:OnAddonLoaded` | `NS.Attach.Refresh()`: re-places a bar attached to another frame whose frame has appeared (a unit-frame addon that loads after this one) or gone; one profile read per bar when none is attached; deferred to `PLAYER_REGEN_ENABLED` in combat. |
| `PLAYER_ENTERING_WORLD` | `addon:OnEnterWorld` | Runs `NS.Attach.Refresh()` (AT-6), then publishes `VISIBILITY` + `REPAINT`. Handles zone transitions where the engine may have stale state (and re-evaluates the combat-visibility gate on load/reload). |
| `UNIT_ABSORB_AMOUNT_CHANGED` (enabled units only — one private `RegisterUnitEvent` frame per unit, C-level filter) | `addon:OnAbsorbChanged` | Debug line (player-only, gated on `NS.State.debug`) then publishes `REPAINT`. |
| `UNIT_HEAL_ABSORB_AMOUNT_CHANGED` (enabled heal-absorb bars only — their own frames, on their token, AT-8) | `addon:OnHealAbsorbChanged` | Publishes `REPAINT`, measured in the `absorbEvent` bucket. With logging on, the player's events are counted and its transitions traced (`traceHealAbsorb`); a target's or a focus's are not. |
| `UNIT_MAXHEALTH` (enabled units only — one private `RegisterUnitEvent` frame per unit, C-level filter) | `addon:OnMaxHealthChanged` | Publishes `REPAINT`. A bar on its default maximum shows absorb as a fraction of max health (and a Percentage of max health bar as a fraction of a share of it), so a max-health change (buffs, stamina, level) must repaint even when the absorb value itself is unchanged. The one exception (AT-15): when the event's own unit is on a **Custom maximum**, its scale does not move, so the handler publishes nothing. |
| `PLAYER_TARGET_CHANGED` / `PLAYER_FOCUS_CHANGED` (AceEvent, registered only while that unit's absorb or heal-absorb bar is enabled) | `addon:OnUnitSwap` | Recolors both of that unit's bars, then publishes `VISIBILITY` + `REPAINT`. A swap changes both which bars should be visible (step 3 of the ladder, `UnitExists`) and what they should read. |
| `PLAYER_REGEN_DISABLED` (enter combat) | `addon:OnEnterCombat` | First **stops a running sim** (`NS.Sim:Stop("combat")`, its own line; the session's stop clears the hold and publishes `REPAINT`, TS-1). Then **re-locks** the bars if they are unlocked (`locked` true through `NS.SetByPath`, one chat line, a panel refresh), so the fight starts on live data. Either that OR `VISIBILITY` + `REPAINT`, never both: the `locked` onChange already publishes `APPEARANCE`, whose pass calls `NS.ApplyVisibility` itself, so publishing again would run the ladder over all six bars twice. |
| `PLAYER_REGEN_ENABLED` (leave combat) | `addon:OnLeaveCombat` | Runs an attached bar's re-resolve combat put off (`NS.Attach.LeaveCombat`, AT-6), then publishes `VISIBILITY` + `REPAINT`. Per options-ui-§2 the settings panel **refuses** to open in combat (the `InCombatLockdown()` check and the gray `STRINGS.COMBAT_REFUSED` notice are `libs/LibKa0s/Options.lua`'s, printed through the descriptor's `print` so the line still carries `[AT]`; reached via `NS.OpenOptionsPanel` in `settings/OptionsSetup.lua`) rather than deferring, so there is no combat-deferred `/at config` for `OnLeaveCombat` to replay. It is the sole handler of `PLAYER_REGEN_ENABLED`, and besides that re-resolve its only job is re-evaluating the `visibility` gate and repainting. |

## Performance budget

The hot path is `NS.RequestRepaint()` (`modules/Timer.lua`), reached via the bus — the `UNIT_*` handlers publish `NS.MSG.REPAINT` and Timer's subscriber funnels it into this coalescing repaint scheduler, not a polling loop. The bus hop is a single synchronous CallbackHandler dispatch to one registered target (no allocation), negligible next to the engine reads below. A burst of `UNIT_ABSORB_AMOUNT_CHANGED` events during combat — from any of the three tracked units — collapses into a single pending one-shot AceTimer (`NS.addon:ScheduleTimer(fn, throttleWindow)`, default 0.1s, range 0.05 – 1s); repeat calls while one is already pending are a no-op. Idle = zero repaints. When it fires, `NS.UpdateAbsorbBar()` runs once per unit in a plain loop over `NS.Units.LIST` (no per-pass closure); per unit:

1. `UnitGetTotalAbsorbs(unit)` + `UnitHealthMax(unit)` — engine reads, microseconds each. The second is read through `NS.ResolveBarMax(unit)` (AT-15), and not at all on a Custom maximum.
2. `AbbreviateNumbers(value)` — string format. (`NS.Debug` no longer logs per-repaint — `modules/Timer.lua`'s pass bumps a debug-gated repaint counter via `NS.NoteRepaint()`, once per pass that painted a bar, coalesced into the one `[Combat]` rollup line at `OnLeaveCombat` — player events only, deliberately, so the printed count matches what it reports; any remaining debug work is gated behind `NS.State.debug`, so it costs nothing when debug is off.)
3. `statusBar:SetValue` + `valueText:SetText` — both fire on every repaint. Frame updates with unchanged values are cheap (Blizzard-side no-op for matching state), so the addon doesn't try to dedupe in Lua.

There is no repeating ticker to guard: the one-shot timer self-clears (`pending = nil`) inside its own callback, so there's nothing to cancel between repaints.

`UpdateBarAppearance` is heavier (calls `SetBackdrop(nil)` + `SetBackdrop(info)` + texture / font sets) but only runs on settings change or profile change — never per repaint.

The `/at perf` step panel is **not** on this addon's bus and has no flow of its own to draw here: it
repaints itself directly off `LibKa0s-Perf-1.0`'s own instance state (`RefreshPanel`, called at the
end of every phase transition inside the library, wired up by `core/PerfSetup.lua`). See
[performance.md](./performance.md).

## Saved variables

The TOC declares two: `AbsorbTrackerDB, AbsorbTrackerPerfDB`. Only the first is the addon's own state — the perf ring is a separate global written straight by `LibKa0s-Perf-1.0`, deliberately outside any profile. Its owner and writer are named in [schema.md → Named non-setting state](./schema.md#named-non-setting-state). With AceDB `AbsorbTrackerDB` holds the full profile structure (`profiles`, `profileKeys`, `char` map, etc.); `db.profile` holds the six flat globals (`enabled`, `visibility`, `scale`, `alpha`, `locked`, `throttleWindow`) the `skin`, `general` and `sim` blocks, plus `units.{player,target,focus,playerheal,targetheal,focusheal}` (each bar's own appearance + position table), and the persisted schema-version stamp lives at `db.global.schemaVersion` (account-wide, the DB-wide marker — currently `11`; v3 introduced `profile.units`, v4 dropped the dead `hidden` master toggle, v5 mapped `showOnlyInCombat` onto `visibility`, v6 put every bar's media back on the skin, v7 moved the old `OUTLINE` Font flags to From skin, v8 put the bars' colors and shadow on the skin, v9 moved the old default border to None, v10 retired Ka0s Friz Quadrata TT, and v11 kept target and focus off and linked on every pre-existing profile) with a second, **per-profile** stamp at `db.profile.schemaVersion` gating the per-profile v3 lift (the per-profile route savedvariables-§1 sanctions — see [profiles.md](./profiles.md) and [recorded-decisions.md](./recorded-decisions.md#retired-register-rows)). Without AceDB, `NS:InitDB` builds a minimal `{ profile = AbsorbTrackerDB, global = {} }` shim so `GetSetting` reads and `NS.SetByPath` writes stay consistent across the two modes. Either way, `NS:RunMigrations` runs once at init and backfills any missing profile key (flat or per-unit) from `NS.defaults.profile`.
