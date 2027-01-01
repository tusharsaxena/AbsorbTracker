local _, NS = ...

-- AceDB init + schema migration. Called from the AceAddon OnInitialize (core/AbsorbTracker.lua)
-- and available headlessly for the test harness.
function NS:InitDB()
    local AceDB = LibStub and LibStub("AceDB-3.0", true)
    -- BEFORE AceDB:New, which may merge the defaults into the active profile (the client does it on
    -- the first read, the kit's fake at once): what each stored profile holds, for ladder step v11.
    NS.__legacyUnitFlags = NS.SnapshotLegacyUnitFlags(_G.AbsorbTrackerDB, not AceDB)
    if AceDB then
        NS.db = AceDB:New("AbsorbTrackerDB", NS.defaults, true)
        -- Profile changes repaint the bar and refresh an open panel. Guard RegisterCallback so
        -- the headless AceDB mock (no CallbackHandler) doesn't error. One handler per event,
        -- because debug-logging-§10 words each event's one line by the event
        -- (core/AbsorbTracker.lua); the first three share the same repaint, a delete only logs.
        if NS.db.RegisterCallback then
            NS.db.RegisterCallback(NS, "OnProfileChanged", NS.OnProfileChanged)
            NS.db.RegisterCallback(NS, "OnProfileCopied", NS.OnProfileCopied)
            NS.db.RegisterCallback(NS, "OnProfileReset", NS.OnProfileReset)
            NS.db.RegisterCallback(NS, "OnProfileDeleted", NS.OnProfileDeleted)
        end
    end
    -- Fallback when AceDB is unavailable: a minimal db-like table backed by the raw SV global.
    if not NS.db then
        AbsorbTrackerDB = AbsorbTrackerDB or {}
        NS.db = { profile = AbsorbTrackerDB, global = {} }
    end
    NS:RunMigrations()
end

-- Deep-copy so an in-place mutation of a saved variable can never reach back into the defaults.
-- There is exactly ONE implementation, `core/Units.lua`'s, which the TOC loads immediately before
-- this file (and the headless harness derives its load list from that same TOC). This file used to
-- carry a byte-identical private copy; two copies of a recursive copier can drift, and the drift
-- would surface only as two profiles silently sharing a nested table.
local deepcopy = NS.Units.DeepCopy

-- What target and focus shipped as until ATF-02 (2026-11-23): off, and linked to the player. A
-- new profile shows all three bars unlinked now; every profile that existed before keeps these,
-- by ladder step v11 below and by the v3 lift for a pre-v3 profile.
NS.LEGACY_UNIT_FLAGS = {
    target = { enabled = false, mirror = true },
    focus  = { enabled = false, mirror = true },
}

--- Which of the legacy flags each stored profile STORES, keyed by the profile table: for each
--- unit in NS.LEGACY_UNIT_FLAGS, `{ enabled = <stored?>, mirror = <stored?> }`. Read off the raw
--- SavedVariables table, before AceDB merges the defaults into the active profile, after which a
--- stored value and a merged default cannot be told apart. `flat` reads `sv` itself as the one
--- profile (the no-AceDB fallback); otherwise `sv.profiles`. An empty table is no profile: a
--- profile AceDB has kept always stores at least its stamp. Answers {} for anything else.
function NS.SnapshotLegacyUnitFlags(sv, flat)
    local snap = {}
    if type(sv) ~= "table" then return snap end
    local function take(p)
        if type(p) ~= "table" or next(p) == nil then return end
        local units = type(p.units) == "table" and p.units or {}
        local stored = {}
        for unit, flags in pairs(NS.LEGACY_UNIT_FLAGS) do
            local u = type(units[unit]) == "table" and units[unit] or {}
            stored[unit] = {}
            for key in pairs(flags) do stored[unit][key] = u[key] ~= nil end
        end
        snap[p] = stored
    end
    if flat then
        take(sv)
    elseif type(sv.profiles) == "table" then
        for _, p in pairs(sv.profiles) do take(p) end
    end
    return snap
end

-- The snapshot the v11 step reads, set by NS:RunMigrations for the length of one ladder run.
local legacySnapshot

-- v3 (toc-file-§2/savedvariables-§1): bar appearance moved from flat profile keys to profile.units.<unit>.
--
-- Gated on a schemaVersion stamp, NOT on `profile.units == nil`. Under REAL AceDB-3.0, the very
-- act of reading `NS.db.profile` already triggers the library's own copyDefaults: AceDB's
-- dbmt.__index lazily initializes a section on first access and fills every missing key —
-- including the whole new `units` table — straight from NS.defaults before any migration code
-- runs. So on a real upgrading install `profile.units` is NEVER nil by the time we get here, and
-- a `units == nil` guard makes this entire block permanently dead: the user's pre-v3 flat values
-- (barWidth, barColor, position, ...) would be silently orphaned and the bar would render with
-- brand-new factory defaults instead of their saved configuration.
--
-- The gate is the PER-PROFILE stamp (`profile.schemaVersion`, defaults/Profile.lua), not the
-- account-wide `db.global.schemaVersion`. The lift is a per-profile mutation, so an account-wide
-- flag cannot gate it correctly: a user on "Default" with a second pre-v3 "Raid" profile would
-- migrate Default, flip the account-wide stamp to 3, and strand Raid's flat keys forever. The
-- per-profile default is deliberately 1, so an unstamped (= pre-v3) profile reads as pre-v3 even
-- after copyDefaults has been over it — see the comment in defaults/Profile.lua.
--
-- Idempotent by construction: it clears each flat original as it lifts, and stamps the profile at
-- the end, so a second call (from InitDB's sweep AND from OnProfileChanged) is a no-op.
--
-- Returns true only when a flat key was ACTUALLY moved — not merely when the stamp was written.
-- A factory-fresh profile is unstamped (the per-profile default is 1) and so passes the gate and
-- gets stamped, but has no flat keys to lift; reporting that as a migration made a fresh install
-- log "[Migrate] lifted 1 profile(s) to v3" for work that never happened.
function NS.MigrateProfileToV3(profile)
    if type(profile) ~= "table" then return false end
    if (profile.schemaVersion or 1) >= 3 then return false end

    local lifted = false
    local defaults = NS.defaults.profile
    -- profile.units usually already exists here (AceDB / the backfill on a prior run seeded it) —
    -- the no-AceDB fallback and a raw, never-activated profile out of db.sv.profiles can reach
    -- this with no `units` table at all, so create it (and any missing unit row) rather than
    -- assuming it is absent.
    profile.units = profile.units or {}
    for _, unit in ipairs(NS.Units.LIST) do
        profile.units[unit] = profile.units[unit] or deepcopy(defaults.units[unit])
    end
    -- Lift the pre-v3 flat appearance keys (and the saved position) onto the player unit —
    -- OVERWRITING whatever copyDefaults may already have seeded there from the NEW defaults —
    -- then clear the flat originals. A user upgrading sees an identical bar in an identical spot.
    for _, key in ipairs(NS.Units.APPEARANCE_KEYS) do
        if profile[key] ~= nil then
            profile.units.player[key] = profile[key]
            profile[key] = nil
            lifted = true
        end
    end
    if profile.position ~= nil then
        profile.units.player.position = profile.position
        profile.position = nil
        lifted = true
    end
    -- A profile from before target and focus existed starts them as they always started: off and
    -- linked. Written outright, not read off the defaults, which since v11 turn both on for a new
    -- profile (ATF-02); a pre-v3 profile stores nothing per unit, so nothing of the player's is
    -- overwritten. Only when something was lifted: a brand-new profile is unstamped too (its
    -- per-profile default is 1), and it has nothing to lift and must keep the new defaults.
    if lifted then
        for unit, flags in pairs(NS.LEGACY_UNIT_FLAGS) do
            for key, value in pairs(flags) do profile.units[unit][key] = value end
        end
    end

    profile.schemaVersion = 3
    return lifted
end

-- Run `fn(profile)` over EVERY profile in the store, not just the active one: a change made only
-- to the profile that happens to be loaded is a change an inactive profile silently undoes the
-- moment the user switches to it. `fn` returns true when it actually changed that profile; the
-- count of those is what a [Migrate] line may report.
local function forEachProfile(fn)
    local n = 0
    if fn(NS.db.profile) then n = n + 1 end

    -- AceDB-3.0 keeps the raw name -> profile-table map at db.sv.profiles. Guarded rather than
    -- assumed: the no-AceDB fallback (NS.db = { profile = AbsorbTrackerDB, global = {} }) has no
    -- `sv` at all, and there the single profile handled above IS the whole store.
    local sv = NS.db.sv
    local store = (type(sv) == "table") and sv.profiles or nil
    if type(store) == "table" then
        for _, p in pairs(store) do
            if p ~= NS.db.profile then
                if fn(p) then n = n + 1 end
            end
        end
    end
    return n
end

-- Lift EVERY profile in the saved store, not just whichever one happens to be active at InitDB.
-- Without this, a user with "Default" and "Raid" who upgrades while on Default migrates Default,
-- flips the account-wide stamp, and Raid's flat barWidth / barColor / position become unreachable
-- forever — their raid layout silently reverts to factory defaults. The active profile needs no
-- guard against a second pass: MigrateProfileToV3 stamps what it lifts, so a repeat is a no-op.
local function migrateAllProfiles()
    return forEachProfile(NS.MigrateProfileToV3)
end

-- Delete one dead profile key from every profile. Returns how many actually carried it.
local function dropKeyEverywhere(key)
    return forEachProfile(function(p)
        if type(p) ~= "table" or p[key] == nil then return false end
        p[key] = nil
        return true
    end)
end

-- Backfill any missing FLAT profile key from the defaults. `units` is skipped: it is the per-unit
-- section, handled by backfillUnitKeys below. Keys already present are left untouched, so running
-- it twice is a no-op.
local function backfillFlatKeys(profile, defaults)
    for key, defaultVal in pairs(defaults) do
        if key ~= "units" and profile[key] == nil then
            profile[key] = deepcopy(defaultVal)
        end
    end
end

-- Backfill any missing key on each per-unit row. Seeds the `units` table and each unit's row when
-- absent, so the no-AceDB fallback and a raw profile out of db.sv.profiles both land on the full
-- shape. Same idempotence: present keys are left alone.
local function backfillUnitKeys(profile, defaults)
    profile.units = profile.units or {}
    for _, unit in ipairs(NS.Units.LIST) do
        profile.units[unit] = profile.units[unit] or {}
        for key, defaultVal in pairs(defaults.units[unit]) do
            if profile.units[unit][key] == nil then
                profile.units[unit][key] = deepcopy(defaultVal)
            end
        end
    end
end

--- The one step onto the skin (FS-AT-FLIP; the owner's rulings of 2026-11-01): existing profiles
--- follow the skin, colors and shadow included. Per profile, recorded per profile in
--- `skin.fullSkinReset`, because the account-wide stamp cannot say which profiles have been through
--- it and following the skin leaves no shape to read: run from the ladder's v8, at every init and on
--- every profile event (core/AbsorbTracker.lua), so a companion a player turns off afterwards stays
--- off. A reset profile runs it again against defaults, which changes nothing a player sees.
---
--- It names companions and the From skin flags (NS.Units.SKIN_RESET_PATHS), never a stored color or
--- pick, so turning a companion off brings the player's own back; a class color and its toggle are
--- not named. The record's gate is the library's, Skin.FollowOnce, and without the library the same
--- write by hand. A path through a missing table is skipped, and the record's own table is the one
--- table it may create. Answers true when it ran.
function NS.ResetProfileToSkin(p)
    if type(p) ~= "table" then return false end
    local Skin = LibStub and LibStub("LibKa0s-Skin-1.0", true)
    if Skin and type(Skin.FollowOnce) == "function" then
        return Skin.FollowOnce(p, NS.Units.SKIN_RESET_PATHS)
    end
    if type(p.skin) == "table" and p.skin.fullSkinReset == true then return false end
    local units = type(p.units) == "table" and p.units or {}
    for _, unit in ipairs(NS.Units.LIST) do
        local c = units[unit]
        if type(c) == "table" then
            for _, key in ipairs(NS.Units.SKIN_COMPANION_KEYS) do
                -- A heal-absorb bar keeps its own fill color (AT-8, core/Units.lua OWN_COLOR_KEYS).
                if not NS.Units.KeepsOwn(unit, key) then c[key] = true end
            end
            c.fontFlags = "@skin"
        end
    end
    if type(p.skin) ~= "table" then p.skin = {} end
    p.skin.fullSkinReset = true
    return true
end

-- The shipped faces LibKa0s retired, each to its successor (R3-FRIZ; LibKa0s R3-L7).
local RETIRED_FONTS = { ["Ka0s Friz Quadrata TT"] = "Ka0s Ubuntu" }

--- Moves every string naming a retired face, at any depth of `t`, to its successor. Returns how many moved.
function NS.RetireFonts(t)
    local n = 0
    for k, v in pairs(t) do
        if type(v) == "table" then
            n = n + NS.RetireFonts(v)
        elseif RETIRED_FONTS[v] then
            t[k], n = RETIRED_FONTS[v], n + 1
        end
    end
    return n
end

-- Every [Migrate] line. The upgrade runs at login, when logging is always off, so a line through the
-- plain sink could never land: these wait in the console's at-enable queue and are written, once,
-- when logging is turned on (debug-logging-§8). It builds the line whatever the flag says, so it is
-- called only for work that was done or that failed; a store already current holds nothing.
local function note(fmt, ...)
    NS.DebugLog.DebugAtEnable("Migrate", fmt, ...)
end

-- The account-wide schema ladder, in order. Each step's own [Migrate] line comes first and the run's
-- one "vX -> vY" line last. Built once at file load — the ladder has grown three times now, and a new
-- version should be one row here, not another arm.
--
-- A step never writes `schemaVersion`: the runner owns the stamp (savedvariables-§1) and advances
-- it only past a step that returned. A PROFILE-scoped step walks every stored profile through
-- forEachProfile, because the account-wide stamp alone would run it for the active profile only.
local SCHEMA_STEPS = {
    { to = 2, apply = function()
        -- v2: the poll ticker became event-driven; the old poll-interval key is dead. Swept from
        -- every profile: this step used to clear the ACTIVE profile only, under the account-wide
        -- stamp, so every other stored profile kept the dead key.
        local cleared = forEachProfile(function(p)
            if type(p) ~= "table" or p.updateInterval == nil then return false end
            p.updateInterval = nil
            return true
        end)
        if cleared > 0 then
            note("cleared `updateInterval` from %s profile(s)", cleared)
        end
    end },
    -- v3 is stamp-only: the per-unit lift is gated on the PER-PROFILE stamp and already ran
    -- unconditionally above, so there is nothing account-wide left to do here.
    { to = 3, apply = function() end },
    { to = 4, apply = function()
        -- v4: the global `hidden` master toggle is gone. The three per-unit `enabled` flags are
        -- now the only visibility switch, so a stale `hidden = true` would be an unreachable
        -- setting that silently suppressed every bar with no UI left to clear it. Swept from
        -- every profile.
        local dropped = dropKeyEverywhere("hidden")
        if dropped > 0 then
            note("dropped `hidden` from %s profile(s)", dropped)
        end
    end },
    { to = 5, apply = function()
        -- v5: the `showOnlyInCombat` BOOLEAN became the `visibility` DROPDOWN (options-ui-§15).
        -- A boolean can only ever answer two of Always / Only in combat / Only out of combat /
        -- Never, so the row's stored TYPE changed -- and a stored-value type change takes the full
        -- savedvariables-§1 treatment, a ladder step in the same change as the row, rather than an
        -- edit to the defaults table. Changing the type alone would meet a stored `true` where the
        -- panel expects one of four strings and lose a setting the player already made, silently.
        --
        -- The old value WINS over what the backfill above just seeded, and that ordering is the
        -- whole point: backfillFlatKeys runs BEFORE the ladder and has already written the
        -- "always" default into every profile that lacked the new key.
        local mapped = forEachProfile(function(p)
            if type(p) ~= "table" or p.showOnlyInCombat == nil then return false end
            p.visibility = p.showOnlyInCombat and "inCombat" or "always"
            p.showOnlyInCombat = nil
            return true
        end)
        if mapped > 0 then
            note("mapped `showOnlyInCombat` onto `visibility` on %s profile(s)", mapped)
        end
    end },
    { to = 6, apply = function()
        -- v6: the one-time reset onto the skin (skinning-§6, the owner's ruling O2). Every bar's
        -- texture, border and font follow the skin again, once, for every player: each stored
        -- "Use the skin's ..." companion is set back on, through LibKa0s-Skin-1.0's ResetToSkin.
        -- The stored picks are kept (a companion off brings them back) and the colors are never
        -- touched (X4). The account-wide stamp is what makes it once: a player who unticks a
        -- companion afterwards keeps that pick, because this step never runs again.
        --
        -- WHAT ACTUALLY MOVES THE BARS ON AN UPGRADE is the defaults (rollout X3: the companions
        -- default on). The companions first exist in this release, so no pre-v6 profile stores
        -- one and this step changes nothing on a real upgrade; it is the explicit, idempotent
        -- record of O2, a no-op unless a companion is stored.
        --
        -- ONLY A STORED COMPANION IS NAMED. A raw profile out of db.sv.profiles holds only what
        -- differs from the defaults, and an absent companion already reads its default, true, so
        -- naming it would only store a redundant value. (LibKa0s v1.81.0's ResetToSkin sets a
        -- named `...FromSkin` key true whether stored or not; the filter predates that and stays,
        -- because this step has shipped and must give a late-migrating profile the same result,
        -- and because it drives `moved` and the debug line.) Without the library the companions
        -- are set directly: they mean nothing until it loads, and then they must already say
        -- "follow".
        local Skin = LibStub and LibStub("LibKa0s-Skin-1.0", true)
        local resetToSkin = Skin and type(Skin.ResetToSkin) == "function" and Skin.ResetToSkin
        local reset = forEachProfile(function(p)
            if type(p) ~= "table" or type(p.units) ~= "table" then return false end
            local keys, moved = {}, false
            for _, unit in ipairs(NS.Units.LIST) do
                local u = p.units[unit]
                if type(u) == "table" then
                    for _, key in ipairs(NS.Units.FROM_SKIN_KEYS) do
                        if type(u[key]) == "boolean" then
                            if u[key] ~= true then moved = true end
                            keys[#keys + 1] = "units." .. unit .. "." .. key
                            if not resetToSkin then u[key] = true end
                        end
                    end
                end
            end
            if resetToSkin and #keys > 0 then resetToSkin(p, keys) end
            return moved
        end)
        if reset > 0 then
            note("put the bars back on the skin on %s profile(s)", reset)
        end
    end },
    { to = 7, apply = function()
        -- v7: Font flags From skin (LibKa0s v1.82.0, ruling D-07, the run's Addendum 01). Every
        -- bar's flags default to "@skin", which the Skin tab's Font outline resolves. A stored flag
        -- equal to the old default, OUTLINE, was never the player's choice, so it moves to From
        -- skin on every profile, once (the account-wide stamp); any other stored flag ("" None,
        -- THICKOUTLINE, ...) is the player's and stays. An absent flag already reads the new
        -- default. AceDB strips a stored OUTLINE equal to the old default at logout, so on a real
        -- upgrade this is mostly a no-op; it is the explicit record of the move.
        local moved = forEachProfile(function(p)
            if type(p) ~= "table" or type(p.units) ~= "table" then return false end
            local any = false
            for _, unit in ipairs(NS.Units.LIST) do
                local u = p.units[unit]
                if type(u) == "table" and u.fontFlags == "OUTLINE" then
                    u.fontFlags = "@skin"
                    any = true
                end
            end
            return any
        end)
        if moved > 0 then
            note("moved the bars' Font flags to From skin on %s profile(s)", moved)
        end
    end },
    { to = 8, apply = function()
        -- v8: the bars' colors and shadow follow the skin, on every stored profile.
        local moved = forEachProfile(NS.ResetProfileToSkin)
        if moved > 0 then
            note("put the bars' colors on the skin on %s profile(s)", moved)
        end
    end },
    { to = 9, apply = function()
        -- v9: the shipped border style is None. Under a skin's None the stored style is the
        -- player's and draws, so the old default would have put a tooltip edge on every Ka0s Default
        -- bar. AceDB strips a stored value equal to its default at logout, so an untouched profile
        -- stores nothing and the default moves it; this takes what a backfill or an old lift stored.
        -- Once, by the account-wide stamp: from here a stored Blizzard Tooltip is a pick. A real pick
        -- stays, and so does the old default on a bar whose companion is off, which draws it.
        local moved = forEachProfile(function(p)
            if type(p) ~= "table" or type(p.units) ~= "table" then return false end
            local any = false
            for _, unit in ipairs(NS.Units.LIST) do
                local u = p.units[unit]
                if type(u) == "table" and u.border == "Blizzard Tooltip" and u.borderFromSkin ~= false then
                    u.border = "None"
                    any = true
                end
            end
            return any
        end)
        if moved > 0 then
            note("moved the old default border to None on %s profile(s)", moved)
        end
    end },
    { to = 10, apply = function()
        -- v10 (R3-FRIZ): LibKa0s v1.85.0 deleted Ka0s Friz Quadrata TT (R3-L7) and WoW Default draws
        -- Ka0s Ubuntu in its place (R3-L6). A stored font pick naming the deleted face, a bar's font
        -- or any other at any depth, moves to its successor on every profile. Blizzard's own
        -- "Friz Quadrata TT" is another key and stays.
        local moved = forEachProfile(function(p)
            return type(p) == "table" and NS.RetireFonts(p) > 0
        end)
        if moved > 0 then
            note("moved Ka0s Friz Quadrata TT to Ka0s Ubuntu on %s profile(s)", moved)
        end
    end },
    { to = 11, apply = function()
        -- v11 (ATF-02, the owner's call of 2026-11-23): a NEW profile shows all three bars,
        -- unlinked. AceDB stores only what differs from a default, so every profile that existed
        -- before this load and never touched target or focus stores no `enabled` and no `mirror`
        -- for them, and would read the new defaults: both bars on, both unlinked. This writes the
        -- old values into each such profile, and only where it stored none (a bar the player
        -- turned on, or unlinked, keeps that). "Existed" is the snapshot NS:InitDB took before
        -- AceDB touched the profiles; a profile created later is in no snapshot and the ladder
        -- never runs again for it. Both values differ from the new defaults, so AceDB keeps them.
        local snap = legacySnapshot or {}
        local kept = forEachProfile(function(p)
            local stored = type(p) == "table" and snap[p]
            if not stored then return false end
            if type(p.units) ~= "table" then p.units = {} end
            local any = false
            for unit, flags in pairs(NS.LEGACY_UNIT_FLAGS) do
                if type(p.units[unit]) ~= "table" then p.units[unit] = {} end
                local u = p.units[unit]
                for key, value in pairs(flags) do
                    if not stored[unit][key] and u[key] ~= value then
                        u[key] = value
                        any = true
                    end
                end
            end
            return any
        end)
        if kept > 0 then
            note("kept target and focus off and linked on %s profile(s)", kept)
        end
    end },
}

-- The runner's target, derived from the ladder and never a second literal (savedvariables-§1).
-- `__migrationSteps` is the suite seam: tests/test_database.lua appends a raising step to prove
-- the stamp does not move past it.
NS.SCHEMA_VERSION = SCHEMA_STEPS[#SCHEMA_STEPS].to
NS.__migrationSteps = SCHEMA_STEPS

-- Walk the ladder from the stored stamp. Each step runs under pcall; the runner stamps `step.to`
-- only when the step returned. A step that raises leaves the stamp at the last completed step (so
-- the next load retries it), stops the ladder there, and says so once in chat. The line promises
-- the retry and nothing more (ABT-20): a step walks every profile, so the profiles before the one
-- that raised are already changed, and "left as they were" would be untrue.
local function runLadder(g, profile)
    local first = g.schemaVersion
    local function noteReached()
        if g.schemaVersion == first then return end
        note("v%s \226\134\146 v%s", first, g.schemaVersion) -- glyph: mono (a debug-console line)
    end
    for _, step in ipairs(SCHEMA_STEPS) do
        if g.schemaVersion < step.to then
            local from = g.schemaVersion
            local ok, err = pcall(step.apply, profile)
            if not ok then
                noteReached()
                note("step v%s failed: %s", step.to, tostring(err))
                NS.Format("Settings upgrade stopped at v%s -> v%s; it will retry on next login",
                    from, step.to)
                return false
            end
            g.schemaVersion = step.to
        end
    end
    noteReached()
    return true
end

function NS:RunMigrations()
    -- The v11 step's record of what each profile stored, which only NS:InitDB can take: before
    -- AceDB:New, while every profile is still the raw table the SavedVariables file holds. A
    -- direct call (a suite re-running the ladder over a live db) has none, and v11 then writes
    -- nothing: a merged profile cannot say what it stored. Taken up first, so no early return
    -- leaves it for a later run.
    local snapshot = NS.__legacyUnitFlags or {}
    NS.__legacyUnitFlags = nil
    local g = NS.db and NS.db.global
    if not g then return end
    -- 0 is the pre-migration floor (the shipped default, defaults/Profile.lua); an absent stamp
    -- reads the same way, so every step runs.
    g.schemaVersion = g.schemaVersion or 0

    legacySnapshot = snapshot

    local profile = NS.db.profile
    local defaults = NS.defaults.profile

    -- The pre-ladder sweep runs under the ladder's own shape (ABT-20): one malformed stored profile
    -- (a `units` that is not a table, a stamp that is not a number) used to raise straight out of
    -- OnInitialize. A raise here stops the upgrade before the ladder, so the stamp does not move and
    -- the next login retries, and says so once in chat.
    local swept, err = pcall(function()
        local lifted = migrateAllProfiles()
        if lifted > 0 then
            note("lifted %s profile(s) to v3", lifted)
        end

        -- Backfill absorbs the legacy pre-AceDB flat SavedVariables shape and the no-AceDB fallback
        -- into one versioned, idempotent step. It runs AFTER the v3 lift (or a pre-v3 profile's
        -- flat appearance keys get shadowed by freshly copied defaults) and BEFORE the ladder (so v2
        -- still clears `updateInterval` after any backfill pass).
        if profile then
            backfillFlatKeys(profile, defaults)
            backfillUnitKeys(profile, defaults)
        end
    end)
    if not swept then
        legacySnapshot = nil
        note("pre-ladder sweep failed: %s", tostring(err))
        NS.Format("Settings upgrade stopped at v%s; it will retry on next login", g.schemaVersion)
        return
    end

    -- Past the ladder the v8 step's own gate still answers for the active profile, one that arrived
    -- with no record: restored from a backup, or new since the stamp moved.
    local done = runLadder(g, profile)
    legacySnapshot = nil
    if done then NS.ResetProfileToSkin(profile) end
end
