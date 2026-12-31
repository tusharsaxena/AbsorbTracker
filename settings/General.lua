-- AbsorbTracker: settings/General.lua
--
-- General sub-page — what `/at config` opens by default. The addon-wide controls and how the bars
-- behave. Which bars exist is drawn, stamped and reset on the Appearance page (see below).

local _, NS = ...

local print = NS.Print

local flatDefaults = NS.flatDefaults

local H = NS.Helpers

-- FOUR TABS (options-ui-§13), and the strip is the schema array's own order:
--
--     [ Master controls ][ Behavior ][ Window ][ Skin ]
--
--     Master controls  [Enable Absorb Tracker]  [General visibility]
--                      [Master scale]           [Master opacity]
--                      [Lock frame]             [Sim mode]             <- no Test mode row: Sim
--                      [Debug console]          [Minimap button]          pairs with the lock
--                      [Reset position]         [Reset all settings]   <- button pair, afterGroup
--     Behavior         -- Performance --
--                      [Bar update interval (seconds)]
--                      -- Simulator --
--                      [Simulation step delay (seconds)]
--     Window           [Fade windows and displays]
--                      [Fade-in duration (s)]   [Fade-out duration (s)]
--     Skin             the library's O.AppearanceTab (see General > Skin below)
--
-- BEHAVIOR DRAWS TWO SLIDERS (item 020, ABS-L-new1, XC-22/XC-23; SG-AT-1). The tab used to be
-- "Bars": the three per-unit enables under a "Tracked units" heading and the throttle under
-- "Updates". The enables now draw in the Appearance band beside the Unit picker (ABS-L01), where
-- the bar they switch on is styled, which leaves the throttle. XC-23 sends an addon-wide
-- performance knob to a General tab named Behavior -- the name MultiMeters and QuickComms ship --
-- rather than into Master controls' `extra` slot. The throttle sits under a Performance heading
-- (settings rework 2026-12-09): options-ui-§7 lets only a leading governing row sit unheaded, and
-- the throttle is not one; it cannot join Simulator, a different subject whose name options-ui-§21
-- fixes. The simulator's step delay, the tab's second drawn row, sits under its own Simulator
-- heading. The one-line tab was a ratified options-ui-§13 deviation until that second row arrived;
-- the row is retired in docs/recorded-decisions.md (ABT-8).
--
-- THE ENABLES ARE STAMPED TO THE APPEARANCE PAGE (settings rework 2026-12-09, D2). They are
-- declared in this file, but as skipRender rows with `page = "appearance"` and `group = "Unit"`, so
-- the page that draws them is the page that resets them (options-ui-§14's SHOULD): Appearance's
-- Defaults brings hidden bars back, General's no longer reaches them, and `/at list` prints them
-- under [appearance / <unit>]. Until 2026-12-09 they rode in General's Behavior group under the §14 MAY,
-- with both Defaults tooltips disclosing the cross-page reach. The Appearance page hands
-- RenderTabbedSchema `untabbedSkipRender`, so the all-skipRender `Unit` group draws no tab, exactly
-- as `Link` draws none. They carry no `subgroup`: the flow engine opens a subgroup heading even for
-- skipRender rows, and a heading over nothing is a defect.
--
-- MASTER CONTROLS LEADS, AND IS NOT OPTIONAL (options-ui-§15). The one thing every player looks for
-- first -- how do I turn this off, how do I make it smaller, how do I put it back -- is in the same
-- place, under the same words, in every Ka0s addon. The set is canonical rather than a menu: it may
-- not be reordered, renamed or split, and this addon draws eight rows plus the button pair. It HAS
-- a movable frame (modules/Bar.lua calls SetMovable(true) on every bar), so none of the frame rows
-- is omitted. What it does not draw is Test mode: it declares no `testModePath`, because unlocking
-- is its preview (see the `locked` onChange below), so Sim mode pairs with Lock frame (R6-SIM).
--
-- IT IS COMPOSED, NEVER TYPED OUT. H.MasterControls emits the block from one declaration, so the
-- collection's addons cannot drift into as many orders; hand-writing the block is anti-pattern #73.
-- What this file supplies is the part that is genuinely ours -- the defaults each row starts from and the
-- `onChange` each one fires.
--
-- WHAT MOVED HERE, AND IS THEREFORE GONE FROM WHERE IT WAS. Two controls over one setting is the
-- failure this pass exists to remove, so each of these has exactly ONE declaration now:
--
--   * `locked`             was the first Behavior tab's "Lock Position"
--   * `state.debugConsole` was a bespoke SessionCheckbox hung off the throttle row through the
--                          `pairWith` seam. The console itself is untouched -- only how the toggle
--                          is DECLARED changed, and it is a schema row now, so `/at get` and
--                          `/at set` can reach it where before no CLI verb could.
--   * Reset position       were the old Bars tab's afterGroup button pair
--   * Reset all settings
--
-- WHAT IS NEW. `enabled`, `visibility`, `scale` and `alpha` did not exist. `visibility` REPLACES the
-- old `showOnlyInCombat` boolean, which could only ever answer two of the dropdown's four states;
-- that is a stored-value type change and so takes a migration (core/Database.lua's v5) in the same
-- change as the row.
--
-- WHAT DID NOT MOVE. The per-unit `barAlpha` on the Appearance page is NOT Master opacity (stored
-- leaf `alpha`; options-ui-§15 forbids conflating an addon-wide row with a per-instance one): one
-- dims all three bars, the other dims one, and NS.GetBarAlpha multiplies them. Nor are the three
-- per-unit `enabled` toggles the addon-wide `Enable` row -- they are which bars exist, drawn in the
-- Appearance band and stamped to that page.
--
-- Schema rows below double as the source for `/at list/get/set` on these paths.

-- Re-entrancy guard for the in-combat unlock refusal in the `locked` onChange below: the corrective
-- NS.SetByPath fires that same onChange, which would test the combat condition again and recurse.
local unlockGuard = false

-- The console toggle's stored path, VERBATIM and unprefixed: session state lives outside the
-- block's own prefix, and this is the literal the composer defaults to. Named once because the
-- registration below has to spell the same string.
local DEBUG_CONSOLE_PATH = "state.debugConsole"

-- The Sim mode box's path, the composer's default `state.sim` (OptionsCompose minor 19), named so
-- the declared no-op reaction below spells the same string.
local SIM_PATH = "state.sim"

-- The console row is bound to the console WINDOW's own show/hide state rather than to the profile
-- (options-ui-§15: the row is session-only, and a console left open is not a setting the next
-- character inherits). `ConsoleCheckbox` is the `{ label, tooltip, get, set }` pair
-- LibKa0s-DebugLog already answers for exactly this, and BOTH arms of core/DebugLogSetup.lua
-- publish it -- so a library-less build gets an honest toggle rather than a row wired to nothing.
-- Stamped onto the composed row below, as the row's own get/set.
local consoleCheckbox = NS.DebugLog and NS.DebugLog.ConsoleCheckbox and NS.DebugLog:ConsoleCheckbox()

-- REFUSED IN COMBAT, ON THE PRESS AND ON THE ACCEPT (options-ui-§2, LibKa0s v1.130.0 Options minor 41,
-- G-37). The Reset all settings confirmation is a StaticPopup at DIALOG, above the page's combat
-- cover, so it can be opened before a pull and accepted during it, past the library's write seam.
-- Both ends ask the library's own refusal, which prints its gray notice once per combat and writes
-- the one [Cfg] line, so this file adds no combat sentence of its own. Read at call time: on a
-- library-absent load NS.Helpers is the stub, whose RefuseInCombat answers false.
local function resetAllRefused()
    local h = NS.Helpers
    return h ~= nil and h.RefuseInCombat ~= nil and h.RefuseInCombat("defaults", "all settings") == true
end

-- The canonical block. `defaults` names this addon's own starting values without changing any
-- stored path: every leaf here already IS the path the composer derives, so `keys` is unnecessary
-- and nothing about what is stored moves.
local masterRows, masterTail = H.MasterControls({
    prefix           = "",
    page             = "general",
    addonName        = "Absorb Tracker",
    -- Not frameless: the bars are movable, so master scale, master alpha, lock frame and reset
    -- position all apply. Stated rather than left to the default, because `frameless` is the one
    -- field that silently REMOVES four mandated rows.
    frameless        = false,
    debugConsolePath = DEBUG_CONSOLE_PATH,
    -- The minimap button's row (launcher-§3, compose minor 7). Parallel to the console path and
    -- taken just as VERBATIM, and for a related but distinct reason: the console's value is session
    -- state and this one is stored, but BOTH live outside the block's own profile prefix -- this one
    -- in the GLOBAL store, because a button is furniture the player arranged once and a profile
    -- switch must not move it (core/Constants.lua).
    --
    -- The row is unconditional and carries `default = true`, its own SHOWN sense; the composer
    -- emits it wherever this key is present. This addon declares no `testModePath` (the lock is its
    -- preview), so Sim mode pairs with Lock frame and [Minimap button] sits beside Debug console.
    minimapPath      = NS.Constants.MINIMAP_PATH,
    -- Unlocking IS this addon's preview (no Test mode row), so Lock frame takes the composer's one
    -- sentence for that (compose minor 9, options-ui-§15, ABS-L-new3) rather than host words. The
    -- canonical sentence has no combat clause, and the combat behavior is real here: the `locked`
    -- onChange below refuses an unlock in combat, and core/AbsorbTracker.lua's RelockForCombat
    -- re-locks on PLAYER_REGEN_DISABLED. `notes.locked` is the composer's only way to add it.
    lockIsPreview    = true,
    -- THE SIM MODE BOX (R6-SIM, OptionsCompose minor 19): the launcher descriptor's own pair
    -- (core/LauncherSetup.lua), so ticking is `/at sim` and unticking is `/at sim stop`. A session
    -- row at the composer's default `state.sim`; nothing is stored. With no Test mode row it sits
    -- beside Lock frame, and Debug console opens the next line with Minimap button beside it.
    -- modules/Sim.lua refreshes the open page from the session's listener, so a sim started from the
    -- verb, the launcher or the step window ticks the box at once.
    isSimMode        = NS.IsSimMode,
    toggleSim        = NS.ToggleSimMode,
    notes            = {
        locked = "Unlocking is refused in combat, and entering combat locks the bars again.",
    },
    defaults         = {
        enabled    = flatDefaults.enabled,
        visibility = flatDefaults.visibility,
        scale      = flatDefaults.scale,
        alpha      = flatDefaults.alpha,
        locked     = flatDefaults.locked,
    },
    -- The same shared helper `/at resetposition` calls, so the button and the slash verb can never
    -- diverge. They did once: the old body nil'd `db.profile.position`, the pre-v3 flat key the v3
    -- migration deletes, which made the button a silent no-op (see Helpers.ResetAllPositions).
    -- Resolved at CLICK time, not captured: settings/UnitPanel.lua decorates the helper onto the
    -- instance AFTER this file loads, and tests/test_panelpages.lua swaps it out to spy on it.
    onResetPosition  = function() NS.Helpers.ResetAllPositions() end,
    -- The one canonical text the composer lets a host replace (compose minor 9, options-ui-§15): the
    -- generic "Move the frame back to where it started." does not say there are three bars or where
    -- they go. The unit names are the band picker's labels, the same casing as the per-unit reset's
    -- tooltip on Appearance > Size and position (settings rework 2026-12-09, amendment 3).
    resetPositionTooltip = "Move every bar back into the default stack: the Player bar at the "
        .. "screen's center, Target above it, Focus above that. Attached bars are detached.",
    -- options-ui-§12's global reset, through the confirmation the act has always carried.
    onResetAll       = function()
        if resetAllRefused() then return end
        StaticPopup_Show("ABSORBTRACKER_RESET_ALL")
    end,
})

-- The composer emits DATA; `onChange` is the host's half and is attached here. Keyed by PATH rather
-- than by index, so a change to the canonical order upstream cannot silently move a handler onto
-- the wrong row -- it would simply stop firing, which is visible.
local masterOnChange = {
    -- THE ADDON-WIDE SWITCH, AND IT IS NOT A DRAW GATE. It used to be exactly that: publish
    -- VISIBILITY, let ShouldShowBar's second rung answer no, and leave every registration live on
    -- an addon the player had switched off. slash-commands-§7 calls that shape what it is -- the
    -- addon did not stop watching, it stopped reacting, and it still paid the dispatch on every
    -- UNIT_ABSORB_AMOUNT_CHANGED the client sent it.
    --
    -- ONE LINE NOW, and it is the same line the two verbs, `/at set enabled`, a Defaults press and
    -- a profile switch all reach, because they all land in this seam. NS.SyncEnabledHold re-reads
    -- the STORE and moves the `disabled` hold on the one latch (core/Lifecycle.lua); the latch
    -- calls StandDown or StandUp on the edge, and the stand-down publishes VISIBILITY itself before
    -- it takes the bus down. Publishing here as well would be a second pass, and on the way UP it
    -- would fire onto a bus that has not been resubscribed yet.
    ["enabled"] = function() NS.SyncEnabledHold() end,

    ["visibility"] = function()
        NS.bus:SendMessage(NS.MSG.VISIBILITY)
        -- Evaluated per enabled unit, not once for the player. NS.ShouldShowBar defaults its
        -- argument to "player" and returns false as soon as the PLAYER bar is disabled
        -- (modules/Display.lua), so a bare NS.ShouldShowBar() answered a question about one bar and
        -- gated all three: with only the target bar on, changing this setting published VISIBILITY
        -- -- the bar appeared -- and then skipped the repaint that fills it, leaving whatever it
        -- last painted on screen until the next absorb event.
        local anyVisible = false
        NS.ForEachUnit(function(unit)
            if NS.ShouldShowBar(unit) then anyVisible = true end
        end)
        if anyVisible then NS.bus:SendMessage(NS.MSG.REPAINT) end
    end,

    -- Both multipliers are read inside the appearance pass (modules/Display.lua), so the ordinary
    -- restyle broadcast is all either needs.
    ["scale"] = function() NS.bus:SendMessage(NS.MSG.APPEARANCE) end,
    ["alpha"] = function() NS.bus:SendMessage(NS.MSG.APPEARANCE) end,

    ["locked"] = function()
        -- THE ONE PREVIEW SWITCH (options-ui-§15). This addon ships no Test mode row: unlocking
        -- already paints the placeholder, and since the visibility and unit-exists rungs of
        -- NS.ShouldShowBar moved onto the lock, unlocking also shows a target or focus bar with
        -- nothing targeted — which is the whole of what the removed row did. Two switches for one
        -- state was the finding (anti-pattern #80).
        --
        -- UNLOCKING IS REFUSED IN COMBAT. That refusal came off the removed row, which would not
        -- start in a fight because combat ended it the moment it began; combat now re-locks
        -- (core/AbsorbTracker.lua), so the same reasoning lands here. Re-LOCKING is always allowed,
        -- so this can never strand a player unlocked mid-fight. Enforced at the onChange rather
        -- than in the verbs because this is the single seam every writer goes through, and
        -- `unlockGuard` stops the corrective write re-entering it.
        if not NS.GetSetting("locked") and not unlockGuard
           and (UnitAffectingCombat("player") or InCombatLockdown()) then
            unlockGuard = true
            NS.SetByPath("locked", true)
            unlockGuard = false
            print("Cannot unlock the bars during combat")
            -- The refusal names its guard (debug-logging-§8): the two [Set] lines above it read
            -- as an unlock and a re-lock, and this says why.
            NS.Debug("Set", "locked: unlock refused (in combat)")
            if NS.RefreshOptionsPanel then NS.RefreshOptionsPanel() end
            return
        end

        -- Both directions of the lock end preview mode (preview-mode): re-locking drops any live
        -- `/at debug hold <value>` hold so the bar returns to live data instead of keeping the fake
        -- value, and unlocking drops it too so what the user drags is the placeholder fill. The
        -- APPEARANCE pass is what paints, or stops painting, that placeholder — and it re-runs the
        -- visibility ladder itself (NS.UpdateBarAppearance calls NS.ApplyVisibility), which is why
        -- no separate VISIBILITY publish is needed even though the lock now decides which bars show.
        --
        -- Wired here rather than in the lock/unlock verbs because this is the single seam every
        -- writer goes through — the checkbox, `/at lock`, `/at unlock`, `/at set locked`,
        -- `/at reset locked` and the Defaults button all land in NS.SetByPath (the two resets by
        -- way of NS.ApplyDefault), which fires this. A profile switch or reset does not write the
        -- row, so it does not fire this; NS.OnProfileChanged repaints.
        --
        -- A running sim is the exception (TS-2, docs/test-sim/2026-12-16): Host.Refusal lets a
        -- session start unlocked, so under preview-mode a lock toggle neither stops nor restarts it.
        -- The session's hold is its own, so the toggle leaves it alone; the appearance pass leaves
        -- the step on the bars rather than the placeholder, and the show ladder's sim rung keeps every
        -- bar the session shows. A stand-down, combat, a debug hold and the session's own stop still
        -- end it.
        if not (NS.SimShowsBars and NS.SimShowsBars()) then NS.ClearPreview() end
        NS.bus:SendMessage(NS.MSG.APPEARANCE)
        NS.bus:SendMessage(NS.MSG.REPAINT)
    end,

    -- EXPLICITLY NOTHING, and that is the whole content of this entry. Without it the row falls
    -- through to settings/Schema.lua's `announce`, which publishes APPEARANCE -- a full
    -- three-bar restyle, whose cost tests/perf.lua's `appearancePass` scenario measures on every run,
    -- for a checkbox that only shows and hides a window.
    -- The console's own visibility is the ConsoleCheckbox's `set`, stamped below as the row's own
    -- `set`; nothing about a bar depends on it.
    --
    -- Written as a declared no-op rather than by changing `announce`: APPEARANCE is the
    -- right default for the appearance rows, which are the overwhelming majority. A row that
    -- deliberately publishes nothing has to SAY so, or the next reader reads the absence as an
    -- oversight and "fixes" it back.
    [DEBUG_CONSOLE_PATH] = function() end,

    -- EXPLICITLY NOTHING, for the same reason and with the same cost avoided: a checkbox that shows
    -- and hides a minimap button has no business restyling three bars. The button itself is moved
    -- by the row's own `set` (NS.SetMinimapShown, core/Data.lua), which calls NS.Launcher:SetShown -- so this is not
    -- a handler that was forgotten, it is one that would have nothing left to do.
    [NS.Constants.MINIMAP_PATH] = function() end,

    -- EXPLICITLY NOTHING, the same again: the Sim mode box's own `set` (the composer's, over
    -- NS.ToggleSimMode) starts or stops the session, and the session paints the bars itself.
    [SIM_PATH] = function() end,

}

-- Published for the write-through path (settings/Schema.lua's WRITE_THROUGH and its announce). On
-- a load where H.MasterControls is the Options stub's hollow composer, `enabled` and `locked` have
-- no row to carry these handlers, yet /at enable, /at disable, /at lock, /at unlock and the combat
-- re-lock still write them. The announce looks the reaction up here by path, so the latch still
-- moves and the in-combat unlock is still refused on exactly the install that lost the library.
-- The same functions the rows carry on a full load: one reaction per path, never a second copy.
NS.MasterReactions = masterOnChange

-- The two rows whose storage is not the profile carry their own get/set, which LibKa0s-Schema-1.0
-- consults before it walks a path (core/Data.lua says where each value lives, and why).
local rowStorage = {
    [NS.Constants.MINIMAP_PATH] = { get = NS.MinimapShown, set = NS.SetMinimapShown },
    [DEBUG_CONSOLE_PATH]        = consoleCheckbox,
}

for _, row in ipairs(masterRows) do
    local fn = masterOnChange[row.path]
    if fn then row.onChange = fn end
    local storage = rowStorage[row.path]
    if storage then row.get, row.set = storage.get, storage.set end
end

NS.RegisterSchemaRows(masterRows)

-- Per-unit enable toggles, one per NS.Units.LIST entry, generated so adding a fourth tracked unit
-- needs no edit here. Each row keeps its `unit` tag: the General page renders with ctx.unit nil, and
-- SchemaForPage(page, nil) returns every unit's rows, so the tag is inert here — it is kept so the
-- row is still identifiable as per-unit by anything walking the schema.
--
-- DRAWN AND STAMPED ON THE APPEARANCE PAGE (item 020, ABS-L01; settings rework 2026-12-09, D2).
-- settings/UnitPanel.lua draws the picked unit's as "Enable this unit" in the band, beside the
-- Unit picker, reading this row's label and desc and writing through NS.SetByPath so the onChange
-- below fires. `skipRender` keeps it out of every tab body. Declared here, not in
-- settings/Appearance.lua, because this file loads first and the rows need nothing of that one's;
-- the `Unit` group they open is therefore the first group the Appearance page sees, and it draws no
-- tab (see the head of this file), so the strip order does not move.
--
-- One tooltip per unit (ABS-L13): the player's reads "on you", and only target and focus carry the
-- sentence about the unit having to exist. enableDesc below adds what stops while the bar is off and
-- the bar's own default (options-ui-§32, §33; D-6 of the settings review of 2026-12-30).
local ENABLE_WHAT = {
    player = "it shows the absorbs on you.",
    target = "it shows the absorbs on your target. It appears only while you have a target.",
    focus  = "it shows the absorbs on your focus. It appears only while you have a focus.",
    -- The heal-absorb peers (AT-8): what they track is the heal absorb, the damage absorb's opposite.
    -- Each names the scenario that draws it (preview-mode's Coverage, TS-8 of docs/test-sim/2026-12-14):
    -- no live state is needed to see one, and the bars ship off.
    playerheal = "it shows the healing absorbs on you (effects that soak up the healing you receive).",
    targetheal = "it shows the healing absorbs on your target. It appears only while you have a target.",
    focusheal  = "it shows the healing absorbs on your focus. It appears only while you have a focus.",
}

local function enableDesc(unit, default)
    return ("Turn the %s bar on: %s While it is off, the bar is hidden and nothing is tracked for it. Default: %s.%s")
        :format(NS.Units.LABEL[unit], ENABLE_WHAT[unit] or "it shows the absorbs on that unit.",
            default and "on" or "off",
            NS.Units.Kind(unit) == "healAbsorb" and " Watch one with /at sim start healabsorb." or "")
end
--
-- These are the per-BAR visibility switch, a different setting from the Master controls tab's
-- addon-wide `enabled`; `onChange` therefore also re-syncs the per-unit event registrations
-- (core/AbsorbTracker.lua), so a disabled unit costs no event dispatch at all.
for i, unit in ipairs(NS.Units.LIST) do
    NS.RegisterSchemaRows({
        {
            path    = "units." .. unit .. ".enabled",
            page    = "appearance",
            unit    = unit,
            -- Honored per-unit even while that unit mirrors the player, so settings/Slash.lua
            -- must not tag `/at get units.focus.enabled` with the "(mirrored)" note. Still load
            -- bearing after the move off the Bar page — that note is keyed off this flag.
            alwaysPerUnit = true,
            skipRender = true,
            group    = "Unit",
            order   = i * 10,
            type    = "bool",
            -- options-ui-§21 (XC-16): a checkbox on the picked instance names the picker's noun.
            label   = "Enable this unit",
            desc    = enableDesc(unit, NS.defaults.profile.units[unit].enabled),
            -- Off the shipped defaults (ATF-02: all three on for a new profile).
            default = NS.defaults.profile.units[unit].enabled,
            onChange = function()
                -- UNITS first: it re-syncs the event registrations, so a unit that was just
                -- enabled is already listening by the time the repaint below lands.
                NS.bus:SendMessage(NS.MSG.UNITS)
                NS.bus:SendMessage(NS.MSG.APPEARANCE)
                -- Only when the bar is now ON. A bar being turned off needs no paint work, and
                -- one that was just turned on is still holding whatever value it had when it went
                -- away — the repaint is what makes it current. Reads live state rather than the
                -- onChange argument so `/at set`, the checkbox and ApplyDefault all behave alike.
                if NS.Units.IsEnabled(unit) then
                    NS.bus:SendMessage(NS.MSG.REPAINT)
                end
            end,
        },
    })
end

NS.RegisterSchemaRows({
    {
        -- The first of the two rows the Behavior tab draws, under its Performance heading. See the
        -- note at the head of this file.
        --
        -- `solo` went with the bespoke debug-console checkbox it existed for: this row HOSTED that
        -- checkbox through the `pairWith` seam, which needs its host to be alone on its line.
        -- Nothing pairs with it now, so declaring the layout by hand would state a fact the flow
        -- engine produces.
        path     = "throttleWindow",
        page     = "general",
        group    = "Behavior",
        subgroup = "Performance",
        order    = 40,
        type    = "number",
        -- options-ui-§21 units: "(seconds)" in the label; the `fmt` readout is not a label.
        label   = "Bar update interval (seconds)",
        desc    = "The shortest time between two repaints of the bars during a burst of changes. "
            .. "Applies to every bar. A lower value follows changes faster and uses more CPU. "
            .. "Default: 0.1 seconds.",
        default = flatDefaults.throttleWindow,
        min = 0.05, max = 1, step = 0.05, fmt = "%.2f sec",
        -- Same declared no-op, same reason, and here the cost is per SLIDER STEP: a drag from 0.05
        -- to 1 is nineteen restyles of three bars. Nothing needs republishing either -- the next
        -- arm reads the value fresh (`NS.GetThrottleWindow()` at modules/Timer.lua's
        -- ScheduleTimer call), so a window already in flight finishes on the old value and every
        -- window after it uses the new one, which is what a throttle change should do.
        onChange = function() end,
    },
    {
        -- The simulator's pace (SG-AT-1): the Behavior tab's second heading. The validator is
        -- modules/Sim.lua's, which loads before this file; the stepper reads the stored value at
        -- each step, so a change lands on the next.
        path     = "sim.stepDelay",
        page     = "general",
        group    = "Behavior",
        subgroup = "Simulator",
        order    = 50,
        type     = "number",
        label    = "Simulation step delay (seconds)",
        desc     = "Paces /at sim: how many seconds the simulator waits between steps as it plays. "
            .. "A change takes effect from the next step. Default: 1 second.",
        default  = NS.defaults.profile.sim.stepDelay,
        min = NS.SimHost.STEP_DELAY_MIN, max = NS.SimHost.STEP_DELAY_MAX, step = NS.SimHost.STEP_DELAY_STEP,
        validate = function(v) return NS.SimHost.ValidStepDelay(v) end,
        onChange = function() end,
    },
})

-- ── General > Window ────────────────────────────────────────────────────────────────────────
--
-- The fade (LibKa0s#98, FF-2): the library's three rows, O.FadeRows, under `general` (the profile
-- block defaults/Profile.lua seeds), and its fourth, Tool window scale (LibKa0s#167): Fade windows and displays, Fade-in duration (s) and Fade-out
-- duration (s), the two sliders disabled while the fade is off. Registered after Behavior, so the
-- strip reads Master controls, Behavior, Window, then the Skin host tab (standard v2.133.0
-- options-ui: Window after the schema-drawn General tabs, before Skin and Keybindings). Each row's
-- onChange is a declared no-op: the library reads the three values at every show and hide
-- (modules/Display.lua registers the getter), so a write needs no repaint. Tool window scale's own onChange
-- resizes the library's open windows first, then calls the no-op. The `order`s are stamped
-- here because NS.SchemaForPage sorts a group by order and the library's rows carry none.
--
-- The scale row's tooltip names what TOOL_SCALE lists (LibKa0s#179): the library windows this addon opens and
-- no others, so an export window or an icon browser added here one day joins the list. masterScale because
-- Master controls hold a Master scale row.
do
    local TOOL_SCALE = {
        windows = { "debugConsole", "copy", "simulator", "performance", "skinPicker" },
        masterScale = true,
    }
    local windowRows = H.FadeRows({ base = "general", toolScale = TOOL_SCALE, onChange = function() end })
    for i, row in ipairs(windowRows) do row.order = i * 10 end
    NS.RegisterSchemaRows(windowRows)
end

-- ── General > Skin ──────────────────────────────────────────────────────────────────────────
--
-- The skin this addon wears (skinning-§2: per addon, per profile). The tab is the library's
-- O.AppearanceTab (below, in build()), keyed "Appearance" and labeled "Skin", which draws every
-- one of these as its own controls, so all seven carry `skipRender`; they stay schema rows so the
-- defaults resolve, every reset reaches them, and `/at get|set skin.skin` validates against
-- `values`. The group is the tab's key, so the host tab takes this group's place in the strip:
-- Master controls, Behavior, then Skin, last on a page with no Keybindings tab (skinning-§3).
--
-- Each onChange applies ONLY its own half (core/SkinSetup.lua says why): the tab and another
-- addon's "Copy to every Ka0s addon" call Skin:SetChoice before they write, so the write is a
-- no-op, and a bare `/at set` still repaints. None of them sends APPEARANCE: a skin change
-- reaches what it repaints through the library.
local SKIN_GROUP = "Appearance"
local skinDefaults = NS.defaults.profile.skin
NS.RegisterSchemaRows({
    { path = "skin.source", page = "general", group = SKIN_GROUP, order = 10, skipRender = true,
      type = "string", widget = "Dropdown", values = NS.SKIN_SOURCE_OPTIONS,
      default = skinDefaults.source, label = "Skin source",
      desc = "Where this addon's look comes from: the Ka0s skin chosen below, or EllesmereUI.",
      onChange = function(v) NS.ApplySkinChoice(v, nil) end },
    { path = "skin.skin", page = "general", group = SKIN_GROUP, order = 20, skipRender = true,
      type = "string", widget = "Dropdown", values = NS.SKIN_OPTIONS,
      default = skinDefaults.skin, label = "Skin",
      desc = "The Ka0s skin this addon wears. Changes the bars' strips, the tool windows and the "
          .. "settings pages right away.",
      onChange = function(v) NS.ApplySkinChoice(nil, v) end },
    -- The Scope's two exceptions (LibKa0s-Skin-1.0 minor 5), drawn by the same tab as check boxes.
    { path = "skin.ignorePanel", page = "general", group = SKIN_GROUP, order = 30, skipRender = true,
      type = "bool", default = skinDefaults.ignorePanel, label = "Ignore settings panel",
      desc = "Keep this addon's settings panel in the game's own look. Its other surfaces still "
          .. "wear the skin.",
      onChange = function(v) NS.ApplySkinIgnore(v, nil) end },
    { path = "skin.ignoreFonts", page = "general", group = SKIN_GROUP, order = 40, skipRender = true,
      type = "bool", default = skinDefaults.ignoreFonts, label = "Ignore fonts",
      desc = "Keep every font in this addon as the game draws it. The skin still colors the text.",
      onChange = function(v) NS.ApplySkinIgnore(nil, v) end },
    -- The Font and texture section's two overrides (LibKa0s-Skin-1.0 minor 6), drawn by the same
    -- tab as dropdowns of LibSharedMedia keys; "" is the skin's own. Free text, not a Dropdown with
    -- `values`: a media pack may register its keys after this file loads, and `/at set` takes any
    -- key (LibKa0s-Slash's parser leaves a free-text EditBox row unconstrained).
    { path = "skin.font", page = "general", group = SKIN_GROUP, order = 50, skipRender = true,
      type = "string", widget = "EditBox", dialogControl = "EditBox",
      default = skinDefaults.font, label = "Font",
      desc = "The font this addon's text uses, over the skin's own. Empty keeps the skin's.",
      onChange = function(v) NS.ApplySkinOverride(v, nil) end },
    { path = "skin.texture", page = "general", group = SKIN_GROUP, order = 60, skipRender = true,
      type = "string", widget = "EditBox", dialogControl = "EditBox",
      default = skinDefaults.texture, label = "Texture",
      desc = "The texture this addon's bars use, over the skin's own. Empty keeps the skin's.",
      onChange = function(v) NS.ApplySkinOverride(nil, v) end },
    -- The Font outline (LibKa0s-Skin-1.0 minor 9, ruling D-06), drawn by the same tab as its "Font
    -- outline" dropdown: where the skin outlines this addon's text. The library's three modes, in
    -- its order; `/at set skin.outline` validates against them.
    { path = "skin.outline", page = "general", group = SKIN_GROUP, order = 65, skipRender = true,
      type = "string", widget = "Dropdown", values = NS.SKIN_OUTLINE_OPTIONS,
      default = skinDefaults.outline, label = "Font outline",
      desc = "Where the skin outlines this addon's text: all of it, its HUD text only, or nowhere.",
      onChange = function(v) NS.ApplySkinOutline(v) end },
    -- The first-run skin picker's memory: set when the picker closes, so it shows once per
    -- profile. Drawn by nothing. A General Defaults press leaves it alone (`resetExempt`,
    -- settings/Schema.lua), or the picker would come back at the next login; a profile reset puts it
    -- back to false. A declared no-op, so a write does not fall through to the APPEARANCE broadcast
    -- a row with no onChange earns.
    { path = "skin.pickerSeen", page = "general", group = SKIN_GROUP, order = 70, skipRender = true,
      type = "bool", default = skinDefaults.pickerSeen, label = "Skin picker seen",
      desc = "Whether the first-run skin picker was closed on this profile.",
      onChange = function() end },
    -- The one step onto the skin's record (core/Database.lua): set by the step, per profile. Drawn
    -- by nothing, and a declared no-op for the same reason as the row above. A General Defaults
    -- press leaves it alone (`resetExempt`, settings/Schema.lua), or the step would run again.
    { path = "skin.fullSkinReset", page = "general", group = SKIN_GROUP, order = 75, skipRender = true,
      type = "bool", default = skinDefaults.fullSkinReset, label = "Moved onto the skin",
      desc = "Whether this profile's bars have been moved onto the skin once.",
      onChange = function() end },
})

-- skinning-§3: the Skin tab, the library's own entry. `get` and `set` are core/SkinSetup.lua's
-- read and write seams, so a pick lands through NS.SetByPath like every other setting; the tab
-- calls Skin:SetChoice first, so the live repaint is the library's and the rows' onChange finds
-- nothing left to apply. Built once: the entry's render reads the store on every draw. On the
-- degraded path the stub's entry draws nothing.
local SKIN_TAB = H.AppearanceTab({ get = NS.SkinChoice, set = NS.WriteSkinChoice })

-- StaticPopup for "Reset all settings" — irreversible, so confirm
-- before wiping. The OnAccept body calls NS.Helpers.RestoreAllDefaults,
-- the same helper /at resetall calls, so the popup and the slash never
-- diverge (they historically differed on whether position was cleared).
StaticPopupDialogs["ABSORBTRACKER_RESET_ALL"] = {
    -- THE COLLECTION'S ONE WORDING (options-ui-§12), verbatim. It is deliberately addon-agnostic --
    -- no addon enumerates its own nouns -- and deliberately explicit about the destruction: "reset
    -- settings" does not sound like "throw away what I set up", and an OnAccept that does something
    -- the text did not warn about is how a player loses an evening's work. Eight phrasings of one
    -- act is how a collection reads as eight addons.
    text         = "Reset this profile to the addon's defaults? Everything you have configured or added in it is discarded \226\128\148 your other profiles are not affected.",
    button1      = "Yes",
    button2      = "No",
    timeout      = 0,
    whileDead    = true,
    hideOnEscape = true,
    OnAccept     = function()
        -- The acknowledgment lives INSIDE the guard, for the reason settings/Slash.lua's
        -- runResetAll spells out: on a load where settings/OptionsSetup.lua never ran there is
        -- nothing to delegate to, and printing the ack anyway claims success for work that did not
        -- happen. Same two branches as the slash verb; the wording keeps this popup's trailing
        -- period, which docs/smoke-tests.md PANEL-7 checks for. A combat refusal comes first and
        -- says nothing here: the library's notice is the one line (resetAllRefused, above).
        if resetAllRefused() then return end
        if NS.Helpers and NS.Helpers.RestoreAllDefaults then
            NS.Helpers.RestoreAllDefaults()
            print("All settings reset to defaults.")
        else
            print("Cannot reset settings \226\128\148 the settings helpers failed to load.")
        end
    end,
}

local function build(mainCategory)
    if not (Settings and Settings.RegisterCanvasLayoutSubcategory) then
        return nil
    end

    local ctx = H.CreatePanel("AbsorbTrackerGeneralPanel", "General", {
        pageKey         = "general",
        defaultsButton  = true,
        -- Says what it resets, tab by tab (options-ui-§13), and the one row on those tabs it does
        -- not: `global.minimap.shown` is `resetExempt` (settings/Schema.lua, launcher-§3). The
        -- per-unit enables are Appearance's since the settings rework of 2026-12-09 (D2), so this
        -- tooltip no longer names them. It names Skin whole and promises nothing about the
        -- first-run picker (side finding S-1 of that rework).
        defaultsTooltip = "Restore Master controls, Behavior, Window and Skin on this profile to their "
            .. "addon defaults. The Minimap button is left as it is.",
    })
    -- Parked, not wired: the Defaults button does not exist yet — it is built
    -- on first OnShow (see Helpers.EnsureDefaultsButton).
    ctx.panel.defaultsOnClick = function()
        H.RestoreDefaults("general", ctx)
    end

    -- Declared THROUGH SetRenderer rather than a hand-wired OnShow, and the combat refusal is the
    -- whole reason (options-ui-§11). The Blizzard AddOns sidebar reaches a canvas directly, never
    -- through OpenOptionsPanel, so the gate docs/settings-panel.md describes covered `/at config`
    -- and a `/run` caller and missed the one path a player is most likely to take mid-pull.
    -- SetRenderer's OnShow builds the Defaults button and, in combat, covers the page and draws
    -- nothing until PLAYER_REGEN_ENABLED (the library's combat lock, options-ui-§2) -- so the lock
    -- arrives by adopting the library rather than by this file growing a second copy of it.
    --
    -- The deferral the old comment here explained is still why the body is not drawn in the
    -- builder: ctx.body has zero width at PLAYER_LOGIN and AceGUI lays children out against the
    -- container's current width. SetRenderer defers to first show for exactly that reason, and for
    -- the skinning race EnsureDefaultsButton documents.
    --
    -- The `rendered` one-shot flag that used to guard this is gone because SetRenderer owns WHEN:
    -- first show draws, and a page marked dirty while hidden draws again on its next show. That
    -- second draw is newly reachable, so ClearScroll leads the body -- RenderTabbedSchema appends
    -- to the scroll, and appending twice is how a page grows two of every control.
    -- The body, drawn by the renderer (timed "General page", an open) and by a tab click, which
    -- `rerender` routes through here so it is timed too ("General tab", a transition). The click runs
    -- under the library's ViewSwitch, so the ClearScroll below keeps the body it leaves.
    local tabOpts
    local function renderBody(c)
        H.ClearScroll(c)
        -- RenderTabbedSchema, not RenderSchema: the page's two groups become the strip
        -- (options-ui-§13). THE GROUP NAME IS THE HOOK KEY -- H.MASTER_GROUP is both the literal
        -- the composer filed its rows under and the tab's label, so it is read off the instance
        -- rather than spelled again here. A rename reaching only one of the two would detach the
        -- button pair, and nothing would error.
        --
        -- `keep` (LibKa0s OptionsTabbed 4, X-1 of the 2026-12-19 perf run): a tab click keeps the
        -- body it leaves and a click back re-shows it with its values re-read, instead of building
        -- it again (the Skin tab, 49 widgets). Every row has its refresher and the Skin tab its
        -- view.sync; a structural refresh (a profile or skin change) lets the kept bodies go.
        --
        -- No `pairWith` any more: its one user was the bespoke debug-console checkbox, which is a
        -- schema row on the Master controls tab now.
        H.RenderTabbedSchema(c, "general", { [H.MASTER_GROUP] = masterTail }, nil, tabOpts)
    end
    tabOpts = { tabs = { SKIN_TAB }, keep = true, rerender = function(c)
        NS.TimeOpen("General tab", "transition", renderBody, c)
    end }
    H.SetRenderer(ctx, function(c) NS.TimeOpen("General page", "open", renderBody, c) end)

    return Settings.RegisterCanvasLayoutSubcategory(
        mainCategory, ctx.panel, "General")
end

if NS.RegisterOptionsPage then
    NS.RegisterOptionsPage("general", "General", build)
end
