local addonName, NS = ...

-- Perf probe (the LibKa0s-Perf instance built in core/PerfSetup.lua), taken as a load-time upvalue
-- for the same reason modules/Display.lua and modules/Timer.lua do: OnAbsorbChanged is the addon's
-- highest-frequency entry point, and a dormant bracket should cost an upvalue read rather than a
-- table lookup through NS. PerfSetup loads earlier in the TOC, so this is never nil.
local Perf = NS.Perf

-- AceAddon promotion (Ka0s standard architecture-§2). Pass NS as the first arg so the bootstrap table and
-- the AceAddon object are one and the same; the AceEvent/AceTimer/AceConsole mixins are stamped
-- onto NS.addon.
local AceAddon = LibStub("AceAddon-3.0")
local addon = AceAddon:NewAddon(NS, addonName, "AceEvent-3.0", "AceTimer-3.0", "AceConsole-3.0")
NS.addon = addon

-- Reclaim NS.Print from AceConsole. NewAddon(NS, …) embeds the AceConsole-3.0 mixins directly onto
-- NS, and its :Print method OVERWRITES the secret-safe, cyan-[AT]-prefixed NS.Print that
-- core/CoreSetup.lua built from LibKa0s-Core (CoreSetup loads before this file). Left clobbered,
-- every `local print = NS.Print` call site would render AceConsole's "|cff33ff99<msg>|r:" form —
-- green text, a trailing colon, and NO [AT] tag — violating slash-commands-§4. core/CoreSetup.lua
-- stashed the real printer at NS.Util.print (which the embed does not touch), so restore NS.Print
-- from it — and the two are the SAME function object, which is the only reason restoring one
-- restores what every settings file already captured.
-- (KickCD sidesteps this entirely by only ever calling NS.Util.print; we keep the NS.Print name.)
if NS.Util and NS.Util.print then NS.Print = NS.Util.print end

-- Debug coalescing (debug-logging-§9): per-combat counters + last non-secret absorb, all maintained only when
-- debug is on. Reset at combat start, flushed as one [Combat] rollup at combat end.
local dbgAbsorbEvents, dbgHealEvents, dbgRepaints = 0, 0, 0
local dbgLastAbsorb   -- last NON-secret absorb value seen (nil until a non-secret read)
local dbgLastHeal     -- the same for the player's heal absorb

-- Called by modules/Display.lua on each actual repaint. Gated: counts nothing when debug is off.
function NS.NoteRepaint()
    if NS.State and NS.State.debug then dbgRepaints = dbgRepaints + 1 end
end

--- Read-only diagnostics seam (debug-logging-§14): the coalescing counters, as a fresh copy. They
--- count since the last combat start and only while debug was on, which is how the report labels
--- them. `lastAbsorb` is the last NON-secret player absorb read (nil until one), so printing it
--- can never touch a secret.
function NS.SessionCounters()
    return { absorbEvents = dbgAbsorbEvents, healEvents = dbgHealEvents, repaints = dbgRepaints,
        lastAbsorb = dbgLastAbsorb }
end

function addon:OnInitialize()
    -- No LSM font registration here any more. It used to register "JetBrains Mono" against this
    -- addon's own media/fonts/ copy; the face now ships in the LibKa0s payload and core/MediaSetup.lua
    -- registers it at FILE LOAD through Media.RegisterLSM — earlier than this, which is the point, and
    -- under one key pointing at one set of bytes for the whole collection rather than one per addon.
    NS:InitDB()
    -- The skin the active profile names (core/SkinSetup.lua), right after the store exists: the
    -- owner registered at file load, before AceDB, and has worn Ka0s Default since. Before any
    -- page is built and before OnEnable's first appearance pass, so the first paint is already the
    -- profile's skin.
    NS.ApplySkinChoice()

    if NS.Slash and NS.Slash.Register then NS.Slash:Register() end

    -- AFTER InitDB, and that is the whole reason it is here rather than at file load: the launcher
    -- hands LibDBIcon `db.global.minimap` itself, and until InitDB has run there is no such table
    -- (core/LauncherSetup.lua). Idempotent by the library's own design, so a second call from a
    -- login handler would not build a second button over the first.
    if NS.Launcher then NS.Launcher:Register() end
end

-- OnEnable fires at PLAYER_LOGIN timing, so this reproduces the old Events.lua PLAYER_LOGIN
-- sequence exactly — minus the DB init, which has moved earlier into OnInitialize.
function addon:OnEnable()
    NS.ClearLSMCache()
    NS.GetLSM()

    -- THE LATCH DECIDES WHETHER THIS ADDON COMES UP RUNNING, and it is read here rather than in
    -- OnInitialize because there has to be something to stand down: the bus subscriptions and the
    -- three bars exist by file-load time, and the per-unit frames do not exist until the line
    -- below. `enabled` is persisted, so a player who switched the addon off before a /reload gets
    -- an addon that is off after it -- inert, not merely invisible.
    --
    -- One read of the store, through the one seam (core/Lifecycle.lua). If it takes the `disabled`
    -- hold, StandDown runs here and the block below is skipped: registering six events and six
    -- unit frames only to tear them down in the same turn is work a disabled addon should never do,
    -- and the day one of them is missed from the teardown it would be a survivor with a login-time
    -- head start.
    NS.SyncEnabledHold()

    if not NS.lifecycle:IsDown() then
        NS.bus:SendMessage(NS.MSG.POSITION)
        NS.bus:SendMessage(NS.MSG.APPEARANCE)
        NS.bus:SendMessage(NS.MSG.REPAINT)
        -- A /reload mid-fight lands here after the one PLAYER_REGEN_DISABLED that would have
        -- re-locked, so an unlocked profile would spend the fight on the placeholder (review C-5).
        -- After the bars are placed, so the re-lock's own APPEARANCE/REPAINT finds them in place.
        if UnitAffectingCombat("player") then NS.RelockForCombat("in combat") end
    end

    -- UNIT_ABSORB_AMOUNT_CHANGED and UNIT_MAXHEALTH fire for EVERY unit the client knows about (all
    -- raid members, their pets, nameplates, target/focus) — a flood of events per second in combat,
    -- of which we care about exactly three units. The vendored AceEvent-3.0 (MINOR 4) registers on a
    -- shared frame with plain RegisterEvent and has no unit filtering, so routing these two through
    -- AceEvent would pay a full C→Lua dispatch for every unit only to discard all but ours.
    --
    -- The events-frames-taint-§1 unit-filter carve-out (see docs/ARCHITECTURE.md): register them on
    -- private frames via RegisterUnitEvent instead, so the client filters at the C level and OnEvent never fires for
    -- other units. (The rest are global, payload-free events and stay on AceEvent.)
    --
    -- Extracted to its own method (rather than inlined here, as the original brief had it) purely
    -- so a test can call it directly without paying for the rest of OnEnable's side effects --
    -- CreateOptionsPanel builds every page and registers a Blizzard category, which a unit-event
    -- case has no use for. Test isolation is the whole reason; re-entrancy is NOT, because
    -- LibKa0s-Options owns that guard now: its O.CreateOptionsPanel opens with
    -- `if mainCategory then return end`, so a second call is a no-op. Behavior is identical
    -- either way.
    -- Also registers PLAYER_TARGET_CHANGED / PLAYER_FOCUS_CHANGED, but only for units whose bar
    -- is enabled — which is why those two are not registered unconditionally alongside the three
    -- below. Re-runs on every UNITS message (subscribed at the bottom of this file).
    if not NS.lifecycle:IsDown() then
        self:SyncUnitEventFrames()
        self:RegisterLifecycleEvents()
    end

    -- OUTSIDE THE GATE, DELIBERATELY. The settings-category registration and the panel body are
    -- SETUP, not features (slash-commands-§7): the addon stays listed in Blizzard's Options ->
    -- AddOns tree while disabled, and its `Enable Absorb Tracker` checkbox is live there. It is one
    -- of the two routes a player has back, the other being `/at enable`.
    -- Create the options panel (defined in settings/OptionsSetup.lua).
    if NS.CreateOptionsPanel then NS.CreateOptionsPanel() end
    -- The first-run skin picker (core/SkinSetup.lua), once per session, on a profile that has not
    -- closed it. After the panel is registered, so its gear has the General page to open; the
    -- stored skin was applied in OnInitialize. It shows nothing while the latch is down (a
    -- disabled addon brings up no window), and in combat it holds for PLAYER_REGEN_ENABLED.
    -- Shown here and not two seconds later, as LootHistory does with NS.After: this addon has no
    -- cancelable deferral seam (no NS.After / NS.CancelDeferrals for the stand-down to sweep), and
    -- a bare timer would outlive a stand-down, which must leave nothing armed. The picker is one
    -- small window, so the login spike is not worth inventing that seam for it.
    if NS.MaybeShowSkinPicker then NS.MaybeShowSkinPicker() end
    -- No [Init] boot summary here: the debug flag is session-only and off at login, so a
    -- login-time NS.Debug line would always be gated off. Per debug-logging-§5 the session summary
    -- is emitted from DebugLog:SetEnabled on enable, the only point where it is current and visible.
end

-- EVERY REGISTRATION BELOW GOES THROUGH LibKa0s-Core's SafeRegister helpers (events-frames-taint-§1),
-- published as NS.SafeRegisterEvent / NS.SafeRegisterUnitEvent by core/CoreSetup.lua. The client
-- raises on a name it does not know, and a block of bare RegisterEvent calls loses every line after
-- the one that raised: one event retired by a patch would take the whole enable path down. Through
-- the helpers a refused name costs only itself, lands once in the session list
-- NS.State.rejectedEvents (read back by `/at debug events` and the [Init] summary), and says so on
-- the Events debug tag. StandUp inherits all seven call sites through the two methods below.
-- Once per distinct name (debug-logging-§8's caught-error rule): SyncUnitEventFrames re-registers on
-- every UNITS message and every stand-up, and a retired name is refused again each time. The gate is
-- the console's (DebugLogGates 1), not a table of this file's: it is gated like NS.Debug, remembers
-- nothing while logging is off, and is re-armed by the console's Clear and by turning logging on,
-- which a hand-rolled table never was. Looked up at call time, like every NS.DebugLog member. The
-- key is the event's own name, so nothing is joined while logging is off (debug-logging-§4).
local function noteRejected(ok, event)
    if not ok then NS.DebugLog.DebugOnce(event, "Events", "rejected %s", event) end
    return ok
end

local function safeRegister(target, event, handler)
    return noteRejected(NS.SafeRegisterEvent(target, event, handler, NS.State.rejectedEvents), event)
end

local function safeRegisterUnit(frame, event, unit)
    return noteRejected(NS.SafeRegisterUnitEvent(frame, event, NS.State.rejectedEvents, unit), event)
end

-- The bars each swap event re-reads (AT-8: a unit's heal-absorb bar swaps with its absorb bar).
local SWAP_BARS = {
    PLAYER_TARGET_CHANGED = { "target", "targetheal" },
    PLAYER_FOCUS_CHANGED  = { "focus", "focusheal" },
}

-- The four always-on, unit-agnostic registrations, as { event, method } pairs.
local LIFECYCLE_EVENTS = {
    { "PLAYER_ENTERING_WORLD", "OnEnterWorld" },
    { "PLAYER_REGEN_DISABLED", "OnEnterCombat" },
    { "PLAYER_REGEN_ENABLED",  "OnLeaveCombat" },
    -- An attached bar's target may load after this addon (AT-6, modules/Attach.lua).
    { "ADDON_LOADED",          "OnAddonLoaded" },
}

-- Extracted from OnEnable so the latch's StandUp restores exactly what StandDown tore down
-- (core/Lifecycle.lua), rather than a hand-maintained copy of the set that could drift the moment
-- a fourth event is added here. The per-unit and swap registrations are NOT part of this set —
-- SyncUnitEventFrames owns those, because they depend on which units are currently enabled.
function addon:RegisterLifecycleEvents()
    for _, pair in ipairs(LIFECYCLE_EVENTS) do
        safeRegister(self, pair[1], pair[2])
    end
end

-- One private RegisterUnitEvent frame PER UNIT, registered only while that unit's bar is enabled.
--
-- Per-unit frames rather than the old two (RegisterUnitEvent accepts at most two unit tokens, so
-- three units used to mean one frame for player+target and a second for focus): with a frame each,
-- enabling or disabling one unit is a registration change on that unit's frame alone, with no
-- token-packing to redo. The frames are created once and reused; only their registrations change.
--
-- Called from OnEnable and from the UNITS message (settings/Slash.lua and the General page's
-- enable toggles publish it), so the registration set always matches the enabled set.
--
-- Honest note on the win: RegisterUnitEvent already filters at the C level, so the disabled-unit
-- events were never reaching Lua for OTHER units anyway — this saves the dispatch for the two or
-- three tokens we ourselves asked for. The material saving is PLAYER_TARGET_CHANGED /
-- PLAYER_FOCUS_CHANGED below, which fire on every target and focus swap regardless of absorbs.
function addon:SyncUnitEventFrames()
    local frames = self.__unitEventFrames
    if not frames then
        -- One closure per frame, so each knows its BAR (AT-8): two bars share a token (player and
        -- playerheal both read "player"), and the max-health handler asks the bar's own maximum.
        -- The absorb handler still takes the token, which its player-only debug rollup reads.
        local function onEventFor(bar)
            return function(_, event, unit)
                if event == "UNIT_ABSORB_AMOUNT_CHANGED" then
                    self:OnAbsorbChanged(event, unit)
                elseif event == "UNIT_HEAL_ABSORB_AMOUNT_CHANGED" then
                    self:OnHealAbsorbChanged(event, unit)
                elseif event == "UNIT_MAXHEALTH" then
                    self:OnMaxHealthChanged(event, bar)
                end
            end
        end

        frames = {}
        for _, unit in ipairs(NS.Units.LIST) do
            local f = CreateFrame("Frame")
            f:SetScript("OnEvent", onEventFor(unit))
            frames[unit] = f
        end
        self.__unitEventFrames = frames
    end

    for _, unit in ipairs(NS.Units.LIST) do
        local f = frames[unit]
        if NS.Units.IsEnabled(unit) then
            -- RegisterUnitEvent replaces any prior registration for the same event on this frame,
            -- so re-registering an already-registered unit is a harmless no-op. The bar's own
            -- kind's event (AT-8): a heal-absorb bar listens for UNIT_HEAL_ABSORB_AMOUNT_CHANGED.
            local token = NS.Units.Token(unit)
            safeRegisterUnit(f, NS.Units.AMOUNT_EVENT[NS.Units.Kind(unit)], token)
            safeRegisterUnit(f, "UNIT_MAXHEALTH", token)
        else
            f:UnregisterAllEvents()
        end
    end

    -- The swap events only matter while a bar on that unit is enabled (its absorb or its heal-absorb
    -- bar): they exist to re-evaluate the UnitExists step of the visibility ladder and repaint the
    -- new unit's amount. With both bars off there is nothing to re-evaluate, and
    -- PLAYER_TARGET_CHANGED in particular fires constantly in ordinary play. AceEvent's Unregister
    -- is safe to call when not registered.
    for event, bars in pairs(SWAP_BARS) do
        local any = false
        for _, bar in ipairs(bars) do
            if NS.Units.IsEnabled(bar) then any = true break end
        end
        if any then
            safeRegister(self, event, "OnUnitSwap")
        else
            self:UnregisterEvent(event)
        end
    end
end

-- The absorb event drives a coalesced repaint (modules/Timer.lua) for EVERY tracked unit (the
-- RegisterUnitEvent frames above already filter dispatch to player/target/focus), so the repaint
-- itself never branches on `unit`. The debug rollup below is deliberately narrower: it counts and
-- reports only the PLAYER's own absorb events (dbgAbsorbEvents / the "[Combat] left: N events"
-- line / the [Absorb] shield-up/shield-gone transitions all read UnitGetTotalAbsorbs("player")),
-- so it stays gated on unit == "player" — counting target/focus events here would make the rollup
-- report a number that doesn't match what it prints. Gate the debug read so it costs nothing when
-- debug is off (debug-logging-§4).
-- The player's absorb, traced by transition only. Called behind the debug gate. Only compares when
-- the value is NOT a combat secret (IsConcatSafe == readable). The readable/secret EDGE is one
-- [Absorb] line each way, never one per event (debug-logging-§9's quiet steady state), and it is
-- what explains a restricted-content log with no shield transitions in it. It goes through the
-- console's own DebugChanged gate rather than a memo of ours, so a Clear() or a fresh enable
-- re-arms it and the state is restated on the next read; the cost is that the first readable
-- observation of an armed gate writes one "reads readable" line too.
local function traceAbsorb()
    local v = UnitGetTotalAbsorbs("player")
    if v == nil then v = 0 end   -- nil, never a truth test: the read is secret in combat
    local secret = not NS.IsConcatSafe(v)
    NS.DebugLog.DebugChanged("absorb:secret", "Absorb", secret
        and "reads secret: shield transitions not traced until readable" or "reads readable")
    if secret then return end
    local prev = dbgLastAbsorb
    if prev ~= nil and prev == 0 and v ~= 0 then
        NS.Debug("Absorb", "shield up: %s \226\134\146 %s", prev, AbbreviateNumbers(v))
    elseif prev ~= nil and prev ~= 0 and v == 0 then
        NS.Debug("Absorb", "shield gone: %s \226\134\146 0", AbbreviateNumbers(prev))
    end
    dbgLastAbsorb = v
end

function addon:OnAbsorbChanged(_, unit)
    local t0 = Perf.on and debugprofilestop()
    if unit == "player" and NS.State and NS.State.debug then
        dbgAbsorbEvents = dbgAbsorbEvents + 1
        traceAbsorb()
    end
    NS.bus:SendMessage(NS.MSG.REPAINT)
    -- Measures the handler only — bus publish included, the repaint itself NOT (that is deferred
    -- into `repaintPass` by the throttle). This bucket is what answers "does the addon cost
    -- anything per absorb event", which at a training dummy is the highest-frequency path it has.
    if t0 then Perf.Note("absorbEvent", debugprofilestop() - t0) end
end

-- The player's heal absorb, traced by transition as the shield is, behind the same gate. The amount
-- is compared only when it is readable; a secret stretch is one line, with no number in it. A first
-- read that finds one already up has no earlier amount to name.
local HEAL_SECRET_KEY = "heal:secret"
local function traceHealAbsorb()
    local v = NS.Units.Amount("playerheal")
    if v == nil then v = 0 end   -- nil, never a truth test: the read is secret in combat
    if not NS.IsConcatSafe(v) then
        NS.DebugLog.DebugOnce(HEAL_SECRET_KEY, "Absorb",
            "heal absorb reads secret: transitions not traced until readable")
        return
    end
    NS.DebugLog.DebugForget(HEAL_SECRET_KEY)
    local prev = dbgLastHeal
    if v ~= 0 and (prev == nil or prev == 0) then
        NS.Debug("Absorb", "heal absorb up: %s \226\134\146 %s", prev or "not read yet", AbbreviateNumbers(v))
    elseif v == 0 and prev ~= nil and prev ~= 0 then
        NS.Debug("Absorb", "heal absorb gone: %s \226\134\146 0", AbbreviateNumbers(prev))
    end
    dbgLastHeal = v
end

-- A heal-absorb amount moved (AT-8): the same coalesced repaint, measured in the same bucket. Its
-- events count apart from the shield's, the player's only: a target's or a focus's amount changes
-- with every swap (docs/debug.md, Not traced on purpose).
function addon:OnHealAbsorbChanged(_, unit)
    local t0 = Perf.on and debugprofilestop()
    if unit == "player" and NS.State and NS.State.debug then
        dbgHealEvents = dbgHealEvents + 1
        traceHealAbsorb()
    end
    NS.bus:SendMessage(NS.MSG.REPAINT)
    if t0 then Perf.Note("absorbEvent", debugprofilestop() - t0) end
end

-- The bar shows absorb as a fraction of max health, so a max-health change (buffs, stamina,
-- level) must repaint too even when the absorb value itself is unchanged. Fires for player,
-- target, or focus; the repaint stays a single coalesced all-bars pass regardless of which, so
-- (unlike OnAbsorbChanged) there is no per-unit debug rollup here to keep in sync.
--
-- The one use of the unit (AT-15): a bar on a Custom maximum does not scale by max health, so its
-- own unit's change has nothing to repaint. The other two modes read the max health and repaint.
function addon:OnMaxHealthChanged(_, unit)
    if unit and NS.Units.LABEL[unit] and NS.GetBarMaxMode(unit) == "custom" then return end
    NS.bus:SendMessage(NS.MSG.REPAINT)
end

-- AceEvent hands PLAYER_ENTERING_WORLD's two flags through, so the line says which of the three a
-- loading screen was: the first login, a /reload, or a zone or instance change.
function addon:OnEnterWorld(_, isLogin, isReload)
    NS.Debug("World", "entering world (%s)",
        isLogin and "login" or isReload and "reload" or "zone change")
    -- An attached bar whose target loaded, or went, since it was placed (AT-6).
    NS.Attach.Refresh()
    NS.bus:SendMessage(NS.MSG.VISIBILITY)
    NS.bus:SendMessage(NS.MSG.REPAINT)
end

-- Target / focus swaps change both which bars should be visible (UnitExists gate) and what they
-- should read, so re-evaluate visibility and repaint together — the same pair every other
-- transition handler in this file sends.
-- The swapped unit's colors repaint too (FB-AT-01): a class color resolves to the new occupant.
function addon:OnUnitSwap(event)
    local bars = SWAP_BARS[event]
    if bars and NS.ApplyBarColors then
        for _, bar in ipairs(bars) do NS.ApplyBarColors(bar) end
    end
    NS.bus:SendMessage(NS.MSG.VISIBILITY)
    NS.bus:SendMessage(NS.MSG.REPAINT)
end

-- Combat transitions re-evaluate bar visibility (the `visibility` dropdown) and repaint so the
-- bar is fresh if it just appeared. That is all these handlers do: per Ka0s standard options-ui-§2
-- the settings panel REFUSES to open in combat (LibKa0s-Options-1.0, wired in
-- settings/OptionsSetup.lua) rather than deferring, so there
-- is no combat-deferred /at config for OnLeaveCombat to replay — it only handles visibility now.
-- The chat line per reason, one literal each, so a search for either finds the path that prints it.
local RELOCK_LINES = {
    ["combat started"] = "Bars locked \226\128\148 combat started",
    ["in combat"]      = "Bars locked \226\128\148 in combat",
}

--- Re-lock unlocked bars because a fight is on, and answer whether it did. Combat RE-LOCKS the bars
--- (preview-mode) so the fight starts on live data. This used to end a separate test mode; since
--- options-ui-§15 made the lock the only preview switch, ending preview and locking are the same
--- act. Through the seam, so the row's onChange restores the bars exactly as the checkbox does; then
--- one line saying why, and a panel refresh so an open Lock frame box ticks.
---
--- THREE CALLERS (review C-5): OnEnterCombat below at PLAYER_REGEN_DISABLED ("combat started"), and
--- the two paths that come up AFTER that edge has passed -- core/Lifecycle.lua's StandUp (an
--- `/at enable` mid-fight) and OnEnable's running path (a /reload mid-fight), both "in combat" and
--- both only when UnitAffectingCombat("player") says so. A no-op on a locked profile, so a nested
--- stand-up inside OnEnable cannot print twice.
function NS.RelockForCombat(reason)
    if NS.GetSetting("locked") then return false end
    NS.SetByPath("locked", true)
    NS.Print(RELOCK_LINES[reason] or RELOCK_LINES["in combat"])
    if NS.RefreshOptionsPanel then NS.RefreshOptionsPanel() end
    return true
end

function addon:OnEnterCombat()
    -- EITHER/OR, not both. The re-lock goes through NS.SetByPath, whose `locked` onChange already
    -- publishes APPEARANCE and REPAINT -- and the appearance pass calls NS.ApplyVisibility itself
    -- (NS.UpdateBarAppearance), so visibility is re-evaluated on that path too. Publishing again
    -- here would run the whole ladder over all three bars a second time on every pull that started
    -- unlocked: six ApplyVisibility calls where three is the answer.
    --
    -- A running sim stops FIRST (TS-1, docs/test-sim/2026-12-09; the Sim document's H6 names combat as
    -- a host reason to Stop). The re-lock is a no-op on locked bars, so without this a locked sim's
    -- 6 h hold kept live repaints off the bars through a real fight. Before the re-lock, so an
    -- unlocked sim stops on the combat line rather than the re-lock's released-bars line; the
    -- session's OnStop clears the hold and publishes the repaint (modules/Sim.lua).
    if NS.Sim and NS.Sim:IsActive() then NS.Sim:Stop("combat") end
    local relocked = NS.RelockForCombat("combat started")
    if not relocked then
        NS.bus:SendMessage(NS.MSG.VISIBILITY)
        NS.bus:SendMessage(NS.MSG.REPAINT)
    end
    -- Reset the coalescing counters unconditionally (two assignments, harmless when debug is off)
    -- so a fight that began before `/at debug on` still yields an accurate leave-rollup instead of
    -- carrying stale residue from the previous debug-on combat.
    dbgAbsorbEvents, dbgHealEvents, dbgRepaints = 0, 0, 0
    if NS.State and NS.State.debug then
        NS.Debug("Combat", relocked and "entered: bars re-locked" or "entered")
    end
end

--- Another addon loaded: an attached bar's target may be one of its frames (AT-6). Cheap when no
--- bar is attached (one profile read per bar).
function addon:OnAddonLoaded()
    NS.Attach.Refresh()
end

function addon:OnLeaveCombat()
    -- A re-resolve combat put off (AT-6).
    NS.Attach.LeaveCombat()
    NS.bus:SendMessage(NS.MSG.VISIBILITY)
    NS.bus:SendMessage(NS.MSG.REPAINT)
    if NS.State and NS.State.debug then
        local v = UnitGetTotalAbsorbs("player")
        if v == nil then v = 0 end   -- nil, never a truth test: the read is secret in combat
        if NS.IsConcatSafe(v) then
            NS.Debug("Combat", "left: %s events, %s heal absorb events, %s repaints, final=%s",
                dbgAbsorbEvents, dbgHealEvents, dbgRepaints, AbbreviateNumbers(v))
        else
            NS.Debug("Combat", "left: %s events, %s heal absorb events, %s repaints",
                dbgAbsorbEvents, dbgHealEvents, dbgRepaints)
        end
    end
end

local function currentProfile()
    return (NS.db and NS.db.GetCurrentProfile and NS.db:GetCurrentProfile()) or "?"
end

-- The body the three AceDB profile callbacks share (registered in core/Database.lua): lift, log
-- the event's ONE line, then repaint the bar from the new profile and refresh an open panel.
-- debug-logging-§10: AceDB replacing the profile whole is not a batch through the settings seam,
-- so it is logged once, here, worded by the event — never per row, and never a second time by a
-- bulk bracket (NS.Bulk stays silent when the act reset the profile).
local function adoptProfile(tag, fmt, ...)
    -- Belt and braces for the per-profile v3 lift. NS:InitDB sweeps every profile in the saved
    -- store, but a profile that only APPEARS afterwards — copied in from another character,
    -- restored from a backup SavedVariables file, or reset back to the shipped defaults — never
    -- passed through that sweep. Its own `schemaVersion` stamp still reads pre-v3, so lift it the
    -- moment it becomes active. Composes with the InitDB sweep without double-applying: the stamp,
    -- not the account-wide one, is the authority for "has THIS profile been lifted", and
    -- MigrateProfileToV3 returns immediately once it is set (core/Database.lua).
    if NS.MigrateProfileToV3 and NS.db then
        NS.MigrateProfileToV3(NS.db.profile)
    end
    -- The same belt for the one step onto the skin: its own per-profile record gates it.
    if NS.ResetProfileToSkin and NS.db then NS.ResetProfileToSkin(NS.db.profile) end
    NS.Debug(tag, fmt, ...)
    -- FIRST, the first-run skin picker down, quietly (core/SkinSetup.lua): a showing belongs to the
    -- profile it opened on, and taking it down puts back a pending preview (the stored skin, through
    -- the library's revert), so it lands before NS.ApplySkinChoice below and the new profile's whole
    -- pair, exceptions and overrides with it, is the last skin written. A new or reset profile still
    -- shows it, fresh, further down.
    if NS.HideSkinPicker then NS.HideSkinPicker() end
    -- Text typed into a settings box and never saved belonged to the profile it was typed on: the
    -- library keeps it through a redraw and leaves forgetting it here to the host (O.DropSaveDrafts,
    -- LibKa0s v1.151.0). Before the page refresh below, which then shows the new profile's own text.
    if NS.Helpers and NS.Helpers.DropSaveDrafts then NS.Helpers.DropSaveDrafts() end
    -- The new profile's skin (core/SkinSetup.lua), before anything repaints from it: a switch, a
    -- copy and a reset each hand over a profile with its own `skin` block, and AceDB replaced it
    -- with no row's onChange firing. Skin:SetChoice repaints every frame recorded for this owner
    -- (the drag strips, the tool windows, the settings chrome) and is idempotent, so a profile
    -- that agrees with the old one repaints nothing.
    NS.ApplySkinChoice()
    -- THE NEW PROFILE CARRIES ITS OWN `enabled`, and AceDB replaced the whole table without any
    -- verb or checkbox being touched -- so the row's onChange never fired and the latch has not
    -- heard about it. Re-read the store into the `disabled` hold: a player switching to a profile
    -- where the addon is on expects it to come up, and one switching the other way expects it to go
    -- inert. The latch's Set already re-evaluates and fires a callback only on an actual edge, so a
    -- profile that agrees with the old one costs nothing and no second Reevaluate is needed. Before
    -- the publishes below, so a stand-up has resubscribed the bus by the time they land -- and so a
    -- stand-down leaves them reaching nobody, which is correct.
    local wasDown = NS.lifecycle:IsDown()
    NS.SyncEnabledHold()
    -- The new profile carries its own enable flags, so the event registrations have to follow it.
    NS.bus:SendMessage(NS.MSG.UNITS)
    -- The first-run skin picker (core/SkinSetup.lua): a new or reset profile starts from the
    -- defaults, `pickerSeen` false, so it shows, a fresh showing over the new profile's skin; one
    -- that has seen it stays down. After the latch re-read the new profile's switch, so a profile
    -- with the addon switched off shows nothing.
    if NS.MaybeShowSkinPicker then NS.MaybeShowSkinPicker() end
    -- The bar passes, unless the latch just stood up: StandUp (core/Lifecycle.lua) has already
    -- published POSITION, APPEARANCE and REPAINT from the new profile, and a second round would run
    -- every three-bar appearance pass twice.
    if not (wasDown and not NS.lifecycle:IsDown()) then
        NS.bus:SendMessage(NS.MSG.POSITION)
        NS.bus:SendMessage(NS.MSG.APPEARANCE)
        NS.bus:SendMessage(NS.MSG.REPAINT)
    end
    if NS.RefreshOptionsPanel then NS.RefreshOptionsPanel() end
end

-- Set while a caller that adopts the profile itself straight afterwards switches to it: `/at
-- profile new` (settings/Slash.lua) switches, then runs a counted reset whose OnProfileReset adopts
-- the same fresh profile, so the switch's adoption would be the whole pass run twice. The switch
-- still logs its `[Profile]` line; only the adoption waits for the reset.
local adoptionDeferred = false

--- Run `fn` (a profile switch) with the switch's adoption deferred to a reset the caller runs next.
--- The flag is cleared whether `fn` returns or raises.
function NS.WithAdoptionDeferred(fn)
    adoptionDeferred = true
    local ok, err = pcall(fn)
    adoptionDeferred = false
    if not ok then error(err, 0) end
end

-- A switch rewrites no rows, so it keeps this addon's `[Profile]` trace.
function NS.OnProfileChanged()
    if adoptionDeferred then
        return NS.Debug("Profile", "changed \226\134\146 %s", currentProfile()) -- glyph: mono (a debug-console line)
    end
    adoptProfile("Profile", "changed \226\134\146 %s", currentProfile()) -- glyph: mono (a debug-console line: adoptProfile hands fmt to NS.Debug only)
end

-- `db:ResetProfile()` — the Profiles page, `/at profile reset` / `new`, and Reset All Settings on
-- both the live and degraded paths. debug-logging-§10: N is the rows the reset CHANGED, never every
-- row the profile stores. The resets this addon drives count the rows off their default just before
-- (NS.ResetProfileCounted, settings/Schema.lua) and the count is taken here, once. A reset the addon
-- did not drive (the Profiles page's AceDBOptions button, a /run) has none, so the line omits it.
function NS.OnProfileReset()
    local n = NS.ConsumeResetCount and NS.ConsumeResetCount()
    if n then
        adoptProfile("Set", "reset profile '%s' to defaults (%d rows)", currentProfile(), n)
    else
        adoptProfile("Set", "reset profile '%s' to defaults", currentProfile())
    end
end

-- AceDB hands a copy's callback the SOURCE profile's name as its third argument.
function NS.OnProfileCopied(_, _, source)
    adoptProfile("Set", "copied profile '%s' \226\134\146 '%s'", tostring(source or "?"), -- glyph: mono (a debug-console line: adoptProfile hands fmt to NS.Debug only)
        currentProfile())
end

-- A deleted profile, from `/at profile delete` or the Profiles page: AceDB hands its name third. It is
-- never the active one, so there is nothing to adopt, only the one line (debug-logging-§8).
function NS.OnProfileDeleted(_, _, name)
    NS.Debug("Set", "deleted profile '%s'", name)
end

-- Bus subscription (architecture-§4). This module owns the SOLE subscription to UNITS, on its own
-- target so no two receivers share a table (anti-pattern #32). Publishers are the General page's
-- enable toggles, `/at toggle`, and the reset helpers — anything that can change which units are
-- enabled. Looks the method up at dispatch time so a test can stub it.
NS.Events = NS.Events or {}
if NS.NewBusTarget then
    NS.Events.__ev = NS.NewBusTarget()
    -- A TRACKED target (core/Bus.lua, LibKa0s-Bus-1.0), so core/Lifecycle.lua's StandDown can
    -- actually unregister it (slash-commands-§7 names RegisterMessage among the registrations a
    -- disabled addon has given up, not gated).
    NS.Events.__ev:RegisterMessage(NS.MSG.UNITS, function()
        -- A REGISTRATION guard, not a draw gate. On the live build this subscription is down while
        -- the latch is, so the line is never reached there. With LibKa0s missing, core/Bus.lua's
        -- untracked-target stub records nothing, so the subscription stays live on a disabled addon,
        -- and a UNITS publish would put the per-unit frames and the swap events back on it
        -- (slash-commands-§7 has them unregistered). StandUp re-syncs from current state, so
        -- declining here loses nothing. tests/test_bus.lua pins it on the degraded load.
        if NS.IsStoodDown() then return end
        if NS.addon and NS.addon.SyncUnitEventFrames then
            NS.addon:SyncUnitEventFrames()
        end
    end)
end
