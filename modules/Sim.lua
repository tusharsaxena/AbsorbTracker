local addonName, NS = ...
-- modules/Sim.lua — the absorb fight simulator, on LibKa0s-Sim-1.0 with its step window (SG-AT-1;
-- the same shape as MultiMeters' and KickCD's `/<slash> sim`).
--
-- THE WORLD. A made-up shield is painted onto the real bars: each timeline step is one shield, a
-- fraction of each bar's maximum, handed to NS.PaintHold with that maximum as the bar's scale, so
-- the sim fills as live does (absorb over the bar's maximum, TS-3) on either client's numbers. A step
-- carries two tracks, one per bar kind (TS-1, docs/test-sim/2026-12-14): `shield` for the absorb bars
-- and `heal` for the heal-absorb bars, which live read a quantity independent of the shield, so each
-- bar plays its own kind's track. The shield stories (`fight`, `drain`, `refresh`) hold the heal
-- track at 0, and `healabsorb` (TS-2) plays a heal absorb with the shield track at 0; it refuses
-- while every heal-absorb bar is off (TS-3), and its labels follow Player heal absorb's Bar maximum
-- (TS-9). The
-- maximum is the player's max health by default, else the bar's Custom maximum or its Share of max
-- health (AT-15), resolved by NS.ResolveBarMax against the health read at prepare. The bars are
-- held (NS.HoldPreview) for the whole session, which is what keeps live repaints off them. The one
-- client read is UnitHealthMax("player"), once at prepare (out of combat, by the refusal); it is a
-- read, not a call the sim replaces, so the seam wraps nothing (an empty compat table). Nothing is
-- stored: the panel's position is session-only and no setting is written.
--
-- STEP DURATION. A step's `wait` is the gap to the next one, so a Run plays the fight on the same
-- clock the retired timer script used; a click on a step in the window jumps there at once.
--
-- THE STOP. Whatever ends the session (the window's Stop, `/at sim stop`, combat starting, a
-- stand-down, a debug hold) ends the hold with it, hands unlocked bars their placeholder back, and
-- repaints live data, so a finished sim leaves no state behind. NS.ClearPreview reaches the session through
-- NS.SimStop, and the session's own stop reaches the hold through ClearPreview; Host.arming and the
-- library's re-entrancy-safe Stop break the loop.
--
-- THE LOCK. Unlocking or re-locking during a session neither stops it nor restarts it (TS-2,
-- docs/test-sim/2026-12-16; preview-mode, the simulator's refusal bullet): Host.Refusal lets a
-- session start unlocked, so the lock row leaves the session's hold alone, the appearance pass keeps
-- the step on the bars, and the show ladder's sim rung keeps every bar the session shows. A bar
-- fading out at the stop keeps its strip until the fade ends (TS-1).

NS.SimHost = NS.SimHost or {}
local Host = NS.SimHost

-- The hold the session paints under: long enough that only a stop ends it.
Host.HOLD_SECONDS = 6 * 3600
Host.DEFAULT_WAIT = 1.5

-- The shield steps, { seconds after the start, shield as a fraction of the bar's maximum }.
-- `fight` is the whole story; `drain` and `refresh` are its two halves, each played alone. The 1.25
-- step is a shield larger than your health: the bar reads full and the text shows the number, as a
-- live over-max shield does (TS-3). A shield story's heal track is 0 throughout (TS-1): a
-- heal-absorb bar reads 0 while the shield plays, as live with no heal absorb up.
local FIGHT = {
    { 0, 0.6 }, { 1.5, 0.48 }, { 3, 0.36 }, { 4.5, 0.22 }, { 6, 0.1 },
    { 7, 1.25 }, { 9, 0.8 }, { 11, 0.45 }, { 13, 0.15 }, { 14.5, 0 },
}

-- The heal-absorb steps (TS-2, docs/test-sim/2026-12-14), { seconds after the start, heal absorb as a
-- fraction of the bar's maximum }, on `fight`'s 1.5 s rhythm: a heal absorb landing, stacking past
-- your health (1.2: the bar reads full and the text shows the number, told apart from `fight`'s 1.25
-- in a screenshot), then healed away. The shield track is 0 throughout. No spell is named: the
-- story is the amount, so no id can be wrong on either client.
local HEAL = {
    { 0, 0.25 }, { 1.5, 0.5 }, { 3, 0.75 }, { 4.5, 1.2 }, { 6, 0.6 }, { 7.5, 0.2 }, { 9, 0 },
}

-- The bar's scale when the player's max health is not a plain positive number: `/at debug hold`'s
-- own 100K floor (settings/Slash.lua). Out of combat the read is plain, so this is a guard, not a path.
Host.FALLBACK_SCALE = 100000
-- Each scenario: its rows, the slice it plays, the track its rows feed (`lead`, the kind of bar the
-- story is about; the other track is 0) and its label.
Host.SCENARIO_STEPS = {
    fight      = { rows = FIGHT, lead = "shield", from = 1, to = #FIGHT,
                   label = "A full fight: a shield drains, is refreshed, then breaks" },
    drain      = { rows = FIGHT, lead = "shield", from = 1, to = 5, label = "One shield draining away" },
    refresh    = { rows = FIGHT, lead = "shield", from = 6, to = #FIGHT,
                   label = "A bigger shield landing, then breaking" },
    healabsorb = { rows = HEAL, lead = "heal", from = 1, to = #HEAL,
                   label = "A heal absorb landing, stacking, then healed away" },
}
Host.SCENARIOS = Host.SCENARIOS or { names = { "fight", "drain", "refresh", "healabsorb" }, defs = {} }

-- Each scenario's fractions in step order, its lead track, for the suite and the smoke rows to read
-- rather than copy.
Host.SCENARIO_FRACTIONS = {}
for key, s in pairs(Host.SCENARIO_STEPS) do
    local list = {}
    for i = s.from, s.to do list[#list + 1] = s.rows[i][2] end
    Host.SCENARIO_FRACTIONS[key] = list
end

-- A step's label names what its share is of (AT-15): the player's health while the Player bar
-- scales by it, else the bar's maximum, which a Custom maximum or a Share of max health has moved.
-- Each lead track words its own story; its last step names the end (`END_LABEL`).
local STEP_LABEL = {
    shield = {
        health = "Shield at %d%% of your health",
        bar    = "Shield at %d%% of the bar's maximum",
    },
    heal = {
        health = "Heal absorb at %d%% of your health",
        bar    = "Heal absorb at %d%% of the bar's maximum",
    },
}
local END_LABEL = { shield = "Shield breaks", heal = "Heal absorb cleared" }
local STEP_KIND = { shield = "shield", heal = "healAbsorb" }

-- The bar whose Bar maximum words each lead track's labels: the Player bar for a shield story, and
-- Player heal absorb for a heal-absorb story (TS-9, docs/test-sim/2026-12-14).
local LABEL_SOURCE = { shield = "player", heal = "playerheal" }

--- "health" while `unit`'s bar (the Player bar by default) has its max health as its maximum, else
--- "bar".
function Host.ShareOf(unit)
    return NS.GetBarMaxMode(unit or "player") == "health" and "health" or "bar"
end

--- The step label of `fraction` on `lead`'s track. It names the share, never a number, so the idle
--- window's list reads no client value.
local function stepLabel(lead, fraction)
    local ended = fraction == 0 and END_LABEL[lead]
    if ended then return ended end
    return (STEP_LABEL[lead][Host.ShareOf(LABEL_SOURCE[lead])]):format(math.floor(fraction * 100 + 0.5))
end

--- `step`'s label in today's words: the descriptor's panel.stepLabel, asked whenever the step window
--- paints a row or a step prints its line, because the Bar maximum can change after a session built
--- its list (TS-1, docs/test-sim/2026-12-31).
function Host.StepWords(step)
    return stepLabel(step.lead, step.fraction)
end

--- The seconds from row `i` of `s` to the next row of the story, or Host.DEFAULT_WAIT on its last.
local function stepWait(s, i)
    local rows = s.rows
    local nextAt = rows[i + 1] and i < s.to and rows[i + 1][1] or nil
    return nextAt and (nextAt - rows[i][1]) or Host.DEFAULT_WAIT
end

--- One step, row `i` of `s`. `fraction` is the story's own track, the one the label words; `shield`
--- and `heal` are what each kind of bar paints (TS-1), the lead's track and 0.
local function buildStep(s, i)
    local lead, fraction = s.lead, s.rows[i][2]
    return {
        kind = STEP_KIND[lead], lead = lead, fraction = fraction,
        shield = lead == "shield" and fraction or 0, heal = lead == "heal" and fraction or 0,
        wait = stepWait(s, i),
        label = stepLabel(lead, fraction),
    }
end

--- The steps of scenario `key`: fresh tables each call (the library previews while idle).
local function timeline(def, opts)
    local key = opts and opts.scenario or def and def.key or "fight"
    local s = Host.SCENARIO_STEPS[key] or Host.SCENARIO_STEPS.fight
    local steps = {}
    for i = s.from, s.to do
        steps[#steps + 1] = buildStep(s, i)
    end
    return steps
end
for key, s in pairs(Host.SCENARIO_STEPS) do
    Host.SCENARIOS.defs[key] = { key = key, label = s.label, timeline = timeline }
end

-- The pace of a playing stepper (SG-AT-1): the seconds between two steps, the `sim.stepDelay`
-- setting, read at each step. The scripted `wait` of a step is only the fallback when the stored
-- value is not one the slider can make.
Host.STEP_DELAY = NS.defaults.profile.sim.stepDelay
Host.STEP_DELAY_MIN, Host.STEP_DELAY_MAX, Host.STEP_DELAY_STEP = 0.5, 10, 0.5

--- Whether `v` is a pace the setting takes.
function Host.ValidStepDelay(v)
    if type(v) ~= "number" or v ~= v or v < Host.STEP_DELAY_MIN or v > Host.STEP_DELAY_MAX then return false end
    local n = v / Host.STEP_DELAY_STEP
    return n == math.floor(n)
end

--- The descriptor's stepDelay: the pause after `step`, the stored setting, else the step's own wait.
function Host.DelayAfter(step)
    local v = NS.GetSetting and NS.GetSetting("sim.stepDelay")
    if Host.ValidStepDelay(v) then return v end
    return step and step.wait or Host.DEFAULT_WAIT
end

--- Why a simulation may not start now, or nil. Runs inside the seam's Live. A hold or a running
--- perf capture answers the collection's line for it, through NS.RefusalLine (slash-commands-§7).
--- Then the world rules preview-mode MUSTs and the library leaves to the host: combat, an instance,
--- a group, each one plain line, read at call time (ABT-2). An unlocked display is not refused:
--- unlocking is this addon's test mode (lockIsPreview), and under preview-mode's unlock-is-preview
--- Exception a session MAY start and keep running while the bars are unlocked (v2.129.0, gap G-48).
--- Last, the bars: every scenario needs one enabled bar, and `healabsorb` one enabled heal-absorb
--- bar (TS-3, docs/test-sim/2026-12-14), a per-scenario prerequisite the Sim document's H5 allows.
--- The heal-absorb bars ship off and a mode never overrides Enable, so without it the scenario
--- would play to bars that never show.
function Host.Refusal(opts)
    local held = NS.RefusalLine(NS.Perf and NS.Perf.on)
    if held then return held end
    if UnitAffectingCombat("player") then return "A simulation cannot start in combat." end
    if IsInInstance() then return "A simulation cannot start in an instance." end
    if IsInGroup() then return "A simulation cannot start in a group." end
    local s = Host.SCENARIO_STEPS[opts and opts.scenario]
    if s and s.lead == "heal" and not Host.AnyKindEnabled("healAbsorb") then return Host.HEAL_REFUSAL end
    if Host.AnyKindEnabled() then return nil end
    return "Every bar is disabled; run /at toggle to turn them on before the sim"
end

-- `healabsorb`'s refusal while every heal-absorb bar is off (TS-3): one line naming the way on.
Host.HEAL_REFUSAL = "Turn on a heal-absorb bar first: /at toggle playerheal, "
    .. "or Appearance > Player heal absorb > Enable this unit."

--- Whether any bar is enabled, or any bar of `kind` ("absorb" or "healAbsorb") when one is given.
function Host.AnyKindEnabled(kind)
    for _, unit in ipairs(NS.Units.LIST) do
        if (kind == nil or NS.Units.Kind(unit) == kind) and NS.Units.IsEnabled(unit) then return true end
    end
    return false
end

--- The bar the step window docks beside: the first one shown, else it floats. Shown is the fader's
--- logical state (NS.Widgets.FadeShown; the degraded stub answers IsShown), so a bar fading out is
--- never the dock (TS-6, docs/test-sim/2026-12-16; standalone-windows, *Fading in and out*).
function Host.PanelAnchor()
    for _, unit in ipairs(NS.Units.LIST) do
        local bar = NS.bars and NS.bars[unit]
        if bar and NS.Widgets.FadeShown(bar) then return bar end
    end
    return nil
end

--- The session's max health: the player's, read once (TS-3), when it is a plain positive number
--- (NS.PlainPositive, core/Data.lua), else the fallback. Each bar's scale is resolved from it.
function Host.ReadScale()
    return NS.PlainPositive(UnitHealthMax("player")) or Host.FALLBACK_SCALE
end

--- The descriptor's prepare: hold the bars for the session. The step window is the library's to
--- open: since LibKa0s v1.113.0 (Sim minor 5) every start shows it after prepare (FB2-AT-01, D2).
function Host.Prepare(_, _, _, ready)
    Host.arming = true
    NS.HoldPreview(Host.HOLD_SECONDS)
    Host.arming = false
    -- The sim's world shows its bars (TS-2): every enabled bar, whatever the visibility mode or the
    -- unit, as unlocking does (NS.ShouldShowBar's sim rung). The stop clears it before its own pass.
    Host.showing = true
    Host.step = nil
    Host.scale = Host.ReadScale()
    if NS.bus then NS.bus:SendMessage(NS.MSG.VISIBILITY) end
    -- Every bar drawing the made-up shield says so: the cyan strip on its top edge (AD-88-AT).
    NS.ShowSimStrips(true)
    ready()
end

--- The fraction of `step` that `unit`'s bar paints: its own kind's track (TS-1), the heal track
--- on a heal-absorb bar and the shield track on an absorb bar.
function Host.TrackFor(step, unit)
    if NS.Units.Kind(unit) == "healAbsorb" then return step.heal or 0 end
    return step.shield or step.fraction or 0
end

--- One step is one shield on the bars: on each bar, its own kind's fraction of that bar's maximum
--- (AT-15, TS-1), painted against that maximum. The maximum resolves from the session's max health,
--- so a bar on the default reads exactly as before and a bar on a Custom maximum reads the share of
--- its value.
function Host.Play(step)
    Host.step = step
    local health = Host.scale or Host.ReadScale()
    NS.PaintHold(function(unit)
        local scale = NS.ResolveBarMax(unit, health)
        return math.floor(Host.TrackFor(step, unit) * scale + 0.5), scale
    end)
    return Host.StepWords(step)
end

--- Paint the step on screen again, on every shown bar (TS-4, docs/test-sim/2026-12-30). The APPEARANCE
--- handler's last act (modules/Display.lua), so a bar turned on, or given another Bar maximum,
--- mid-session reads the current step at once, not from the next one. Outside a session it paints no bar.
--- A shown step window is repainted when the pass changed what a story's shares are of, playing or
--- idle, so its list never names the old maximum (TS-1, docs/test-sim/2026-12-31).
function NS.RepaintSimStep()
    if Host.showing and Host.step then Host.Play(Host.step) end
    local shield, heal = Host.ShareOf(LABEL_SOURCE.shield), Host.ShareOf(LABEL_SOURCE.heal)
    if shield == Host.shieldShare and heal == Host.healShare then return end
    Host.shieldShare, Host.healShare = shield, heal
    if NS.IsSimWindowShown() then NS.Sim:RefreshPanel() end
end

--- Whether a session is painting the bars, so the show ladder passes its visibility and unit-exists
--- rungs (TS-2). True from prepare to the first step of the stop; the session's own IsActive stays
--- true through the stop, which is too late for the stop's VISIBILITY pass.
function NS.SimShowsBars() return Host.showing == true end

--- NS.ClearPreview's hook: a stand-down or a second hold ends the session. A lock toggle does not
--- reach it while a session runs (TS-2, settings/General.lua's `locked` onChange).
function NS.SimStop()
    if Host.arming then return false end
    local sim = NS.Sim
    if sim and sim:IsActive() then return sim:Stop("preview") end
    return false
end

--- The launcher's Sim mode row and the Master controls box (R7-SIM, the owner's rule): on while the
--- step window is shown OR a session runs. From off the act is the bare `/at sim` (the window opens
--- idle, so the box stays ticked); from on it stops a running session and closes the window.
function NS.IsSimRunning() return NS.Sim ~= nil and NS.Sim:IsActive() == true end
function NS.IsSimWindowShown() return NS.Sim ~= nil and NS.Sim:IsPanelShown() == true end
function NS.IsSimOn() return NS.IsSimRunning() or NS.IsSimWindowShown() end
function NS.ToggleSim()
    if not NS.IsSimOn() then return NS.Sim:RunVerb("") end
    if NS.IsSimRunning() then NS.Sim:RunVerb("stop") end
    NS.Sim:HidePanel()
end

--- Refresh an open settings page, so the Sim mode box re-reads. Looked up at call time:
--- settings/OptionsSetup.lua publishes NS.Helpers after this file loads, and its library-less stub
--- has no RefreshScalars.
function Host.RefreshPage()
    local H = NS.Helpers
    if H and H.RefreshScalars then H.RefreshScalars() end
end

local Lib = LibStub and LibStub("LibKa0s-Sim-1.0", true)
if Lib then
    NS.SimSeam = Lib:NewSeam({}, {
        name = addonName,
        debug = function(tag, fmt, ...) if NS.Debug then NS.Debug(tag, fmt, ...) end end,
    })
    NS.Sim = Lib:New({
        name = addonName,
        seam = NS.SimSeam,
        slash = "/at sim",
        deliver = function() return 0 end,
        isStoodDown = function() return NS.IsStoodDown() end,
        scenarios = Host.SCENARIOS,
        prepare = function(...) return Host.Prepare(...) end,
        play = function(step) return Host.Play(step) end,
        refusal = function(opts) return Host.Refusal(opts) end,
        stepDelay = function(step) return Host.DelayAfter(step) end,
        stopText = {
            preview = "Simulation stopped: the bars were released.",
            combat = "Simulation stopped: combat started.",   -- TS-1: OnEnterCombat
        },
        print = function(line) NS.Print(line) end,
        debug = function(_, fmt, ...) if NS.Debug then NS.Debug("Sim", fmt, ...) end end,
        panel = {
            title = function() return "Absorb Tracker - SIM" end,
            stepLabel = function(step) return Host.StepWords(step) end,
            anchorTo = function() return Host.PanelAnchor() end,
            -- No close mark and no Escape while a session runs, both back when it is idle (AT-102, Sim
            -- minor 8): with every bar turned off mid-session the bars' strips go with them, and this
            -- window is the one marker left (preview-mode, *The in-game simulator*).
            close = "session",
            -- Every change of the step window's own shown flag (R7-SIM): ShowPanel from any route,
            -- HidePanel, and the close mark and Escape, which hide the frame directly. The session's
            -- listener below does not fire for a window alone, so this is what re-reads the Sim
            -- mode box (LibKa0s-Sim-1.0 minor 7, ABT-13; Sim 6 refuses the field at New).
            onShown = function() Host.RefreshPage() end,
        },
    })
    -- The Master controls Sim mode box (R6-SIM) re-reads on RefreshScalars, so every start, step and
    -- stop, from any route, refreshes an open page.
    NS.Sim:AddListener(function() Host.RefreshPage() end)
    -- The stop: the hold goes with the session, unlocked bars get their placeholder, live data returns.
    NS.Sim:OnStop(function()
        Host.showing, Host.step = false, nil
        if NS.ClearPreview then NS.ClearPreview() end
        if NS.InPreview and NS.InPreview() then NS.ForEachUnit(NS.PaintPlaceholder) end
        -- VISIBILITY first: the bars the sim showed go back to what the ladder says (TS-2).
        if NS.bus then NS.bus:SendMessage(NS.MSG.VISIBILITY) end
        -- Then the strips (TS-1, docs/test-sim/2026-12-16): after the pass, so a bar now fading out
        -- with the last step's value on it keeps its marker until the fade's end hides both.
        NS.ShowSimStrips(false)
        if NS.bus then NS.bus:SendMessage(NS.MSG.REPAINT) end
    end)
else
    -- Library absent: the inert session, so every caller above still answers.
    local line = "The simulator needs LibKa0s-Sim-1.0."
    NS.Sim = {
        IsActive = function() return false end,
        Status = function() return { active = false } end,
        Stop = function() return false end,
        HidePanel = function() end,
        IsPanelShown = function() return false end,
        RefreshPanel = function() end,
        RunVerb = function() NS.Print(line); return false, "absent" end,
    }
end
