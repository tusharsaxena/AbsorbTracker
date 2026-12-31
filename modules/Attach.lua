local addonName, NS = ...

-- modules/Attach.lua -- a bar attached to another frame (AT-6, issue #6).
--
-- A bar sits on the screen (UIParent) at its stored { point, relPoint, x, y }, or, when the player
-- attaches it, on another frame: `units.<unit>.position.relativeTo` holds that frame's GLOBAL NAME,
-- nil meaning the screen. Position is per-unit and never part of the link to the player, so neither
-- is the attachment (core/Units.lua).
--
-- THE FRAME IS PICKED BY THE LIBRARY. "Pick a frame" on Appearance > Size and position > Attach runs
-- LibKa0s-Widgets-1.0's FramePick (WidgetsFramePick minor 1, peeled out of Aura Master for this
-- issue and PanelMaster#13): it outlines the named frame under the cursor and hands back its name.
-- `owner = addonName`, so its default rejectPrefix refuses every frame this addon owns (the bars are
-- all named AbsorbTracker...), which is also what keeps two bars from attaching to each other in a
-- loop. A typed name goes through the same rule (ValidName).
--
-- THE TARGET IS RESOLVED LAZILY. The name is stored, not the frame: a third-party unit frame (ElvUI,
-- Cell, ...) loads after this addon, or under another name next session. Widgets.ResolveFrame
-- answers the frame a name names now, or nil; while it answers nil the bar sits on the SCREEN at
-- its stored offsets, and one [Bar] debug line says so (debug-logging-§9: once per change, through
-- the console's own DebugChanged gate). Refresh re-places a bar whose target appeared or went away,
-- and runs on ADDON_LOADED and PLAYER_ENTERING_WORLD (core/AbsorbTracker.lua).
--
-- COMBAT. Anchoring this addon's plain frame TO a protected frame is allowed, but the issue's risk is
-- a re-anchor mid-fight onto a frame whose geometry the client restricts. So an attach or a detach
-- is refused in combat (the row's validate, and the picker refuses to start), and a Refresh that
-- finds work in combat defers it to PLAYER_REGEN_ENABLED.
--
-- GEOMETRY READS ARE GUARDED. On Retail a frame anchored into a secure or secret-aspect family can
-- answer its rect as secrets. Every read here is pcall'd and checked readable (a number that
-- survives the concat probe, core/CoreSetup.lua's NS.IsConcatSafe); an unreadable read keeps the
-- stored offsets instead of guessing (OffsetsTo answers nil).

local L = NS.L
local Widgets = NS.Widgets

local Attach = {}
NS.Attach = Attach

-- The longest name the Attach to frame row stores, as the settings row's own cap. A frame's global
-- name is an identifier; anything longer is a paste accident.
Attach.MAX_NAME = 120

-- A point name as its x and y fraction of a box: TOPLEFT is (0, 1), CENTER (0.5, 0.5).
local FX = { LEFT = 0, RIGHT = 1 }
local FY = { BOTTOM = 0, TOP = 1 }
local function fractions(point)
    if type(point) ~= "string" then return nil end
    local v = point:match("^TOP") or point:match("^BOTTOM") or ""
    local h = point:sub(#v + 1)
    local fx = (h == "" or h == "CENTER") and 0.5 or FX[h]
    local fy = (v == "") and 0.5 or FY[v]
    if not (fx and fy) then return nil end
    return fx, fy
end

-- The nine points a stored point may be, as a set: the library's list (ANCHOR_POINTS), or the same
-- nine where the library is absent.
local POINTS = Widgets.ANCHOR_POINTS or { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT",
    "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }
local POINT_SET = {}
for _, p in ipairs(POINTS) do POINT_SET[p] = true end
Attach.POINTS = POINTS

--- Whether `p` is one of the nine anchor points.
function Attach.IsPoint(p)
    return POINT_SET[p] == true
end

local function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

--- A typed or picked name as it is stored: trimmed, or "" for none. Non-strings read as "".
function Attach.Normalize(name)
    if type(name) ~= "string" then return "" end
    return trim(name)
end

--- Whether `name` (normalized) may be stored: empty (the screen), or a name of at most MAX_NAME
--- characters that is not one of this addon's own frames. Answers ok, why.
function Attach.ValidName(name)
    name = Attach.Normalize(name)
    if name == "" then return true end
    if #name > Attach.MAX_NAME then
        return false, ("A frame name is at most %d characters."):format(Attach.MAX_NAME)
    end
    if name:sub(1, #addonName) == addonName then
        return false, "A bar can't be attached to Absorb Tracker's own frames."
    end
    return true
end

--- The frame name `unit`'s bar is attached to, or nil when it sits on the screen.
function Attach.Target(unit)
    local pos = NS.Units.Position(unit)
    local name = type(pos) == "table" and pos.relativeTo
    if type(name) ~= "string" then return nil end
    name = trim(name)
    if name == "" then return nil end
    return name
end

--- The frame `unit`'s bar should anchor to: its target while that resolves, else UIParent. The
--- second answer is the target's name (nil on the screen), the third whether it is missing.
function Attach.AnchorFrame(unit)
    local name = Attach.Target(unit)
    if not name then return UIParent, nil, false end
    local frame = Widgets.ResolveFrame and Widgets.ResolveFrame(name) or nil
    if frame then return frame, name, false end
    return UIParent, name, true
end

-- Each bar's change-gate key, joined once at load: this runs on every placing, logging on or off,
-- and builds nothing while it is off (debug-logging-§4).
local NOTE_KEY = {}
for _, unit in ipairs(NS.Units.LIST) do NOTE_KEY[unit] = "attach:" .. unit end

--- Say once, per change, where `unit`'s bar sits (debug-logging-§9): on the screen, on its target,
--- on the screen because the target is missing, or on the screen because the client refused the
--- anchor, in the client's own words (`refusal`).
function Attach.NoteResolve(unit, name, missing, refusal)
    local changed, key = NS.DebugLog.DebugChanged, NOTE_KEY[unit]
    if not name then
        changed(key, "Bar", "%s bar on the screen", unit)
    elseif refusal then
        changed(key, "Bar", "%s bar could not attach to %s: %s", unit, name, refusal)
    elseif missing then
        changed(key, "Bar", "%s bar attach target %s not found: on the screen at its offsets until it loads",
            unit, name)
    else
        changed(key, "Bar", "%s bar attached to %s", unit, name)
    end
end

-- ---------------------------------------------------------------------------
-- Geometry, guarded
-- ---------------------------------------------------------------------------

local function readable(v)
    return type(v) == "number" and NS.IsConcatSafe(v)
end

--- Where `point` of `frame` is on the screen, in screen pixels, or nil when the client will not say.
local function screenPoint(frame, point)
    local fx, fy = fractions(point)
    if not (fx and frame) then return nil end
    local ok, l, b, w, h = pcall(frame.GetRect, frame)
    if not (ok and readable(l) and readable(b) and readable(w) and readable(h)) then return nil end
    local okS, s = pcall(frame.GetEffectiveScale, frame)
    if not (okS and readable(s) and s > 0) then return nil end
    local okM, x, y = pcall(function() return (l + w * fx) * s, (b + h * fy) * s end)
    if not okM then return nil end
    return x, y
end

local function round(v)
    return math.floor(v + 0.5)
end

--- The offsets, in `bar`'s own units, that put `bar`'s `point` where it is now while it is anchored
--- to `anchor`'s `relPoint`. Nil when a read is unreadable. Whole pixels, as the offset sliders step.
function Attach.OffsetsTo(bar, point, anchor, relPoint)
    local bx, by = screenPoint(bar, point)
    local ax, ay = screenPoint(anchor, relPoint)
    if not (bx and ax) then return nil end
    local ok, s = pcall(bar.GetEffectiveScale, bar)
    if not (ok and readable(s) and s > 0) then return nil end
    return round((bx - ax) / s), round((by - ay) / s)
end

-- ---------------------------------------------------------------------------
-- Writes
-- ---------------------------------------------------------------------------

--- `unit`'s stored points and offsets (its stacked default when it has none), the points made
--- valid: a bad point is CENTER, a bad relative point is the point.
local function storedPoints(unit)
    local pos = NS.Units.Position(unit)
    local point, relPoint, x, y
    if type(pos) == "table" then
        point, relPoint, x, y = pos.point, pos.relPoint, pos.x, pos.y
    else
        point, relPoint, x, y = NS.DefaultPosition(unit)
    end
    point = Attach.IsPoint(point) and point or "CENTER"
    relPoint = Attach.IsPoint(relPoint) and relPoint or point
    return point, relPoint, x, y
end

--- The frame `name` names (UIParent for ""), or nil when the client cannot resolve it.
local function resolveAnchor(name)
    if name == "" then return UIParent end
    return Widgets.ResolveFrame and Widgets.ResolveFrame(name) or nil
end

--- Attach `unit`'s bar to `name` ("" or nil: back to the screen), keeping it where it is on the
--- screen: the offsets are worked out again against the new anchor at the stored points. When the
--- client cannot say where either frame is (an unloaded target, a restricted rect), the offsets stay
--- as they were. The settings row's `set` (settings/Appearance.lua); its validate has already
--- refused combat and a bad name, and its onChange re-places the bar.
function Attach.SetTarget(unit, name)
    name = Attach.Normalize(name)
    -- Clearing a bar that is not attached changes nothing: a bar on its stacked default stays one.
    if name == "" and not Attach.Target(unit) then return end
    local point, relPoint, x, y = storedPoints(unit)
    local bar = NS.bars and NS.bars[unit]
    local anchor = resolveAnchor(name)
    if bar and anchor then
        local nx, ny = Attach.OffsetsTo(bar, point, anchor, relPoint)
        if nx then x, y = nx, ny end
    end
    NS.Units.SetPosition(unit, {
        point = point, relPoint = relPoint, x = x or 0, y = y or 0,
        relativeTo = name ~= "" and name or nil,
    })
end

--- A drop while attached (modules/Bar.lua savePosition): StopMovingOrSizing has re-anchored the bar
--- to the screen, so work out the offsets against its anchor at the STORED points, write them as
--- one act through the Position rows, and put the bar back on its anchor. A drop the client will not
--- measure keeps the old offsets, and says so.
function Attach.SaveDrop(bar)
    local unit = bar.unit
    local pos = NS.Units.Position(unit)
    local anchor = Attach.AnchorFrame(unit)
    local x, y
    if type(pos) == "table" then x, y = Attach.OffsetsTo(bar, pos.point, anchor, pos.relPoint) end
    if x then
        local base = "units." .. unit .. ".position."
        NS.Bulk.Run("drag", unit, function()
            NS.SetByPath(base .. "x", x)
            NS.SetByPath(base .. "y", y)
        end)
    else
        NS.Debug("Bar", "%s drop not measured: offsets kept", unit)
        NS.Print(format(L["Couldn't measure where the %s bar was dropped, so it stays where it was."],
            L[NS.Units.LABEL[unit] or unit]))
    end
    NS.RestoreBarPosition(unit)
end

-- ---------------------------------------------------------------------------
-- The pick
-- ---------------------------------------------------------------------------

--- Forget text typed into `unit`'s Attach to frame box and not saved: a pick and a position reset
--- (settings/UnitPanel.lua) each decide what the box holds.
function Attach.DropDraft(unit)
    local H = NS.Helpers
    if not (H and H.DropSaveDrafts) then return end
    H.DropSaveDrafts({ NS.FindSchemaRow("units." .. unit .. ".position.relativeTo") })
end

-- Whether the pick in progress is this addon's: the library's picker is one overlay shared by every
-- addon on the same LibKa0s copy.
local picking = false

--- Start a frame pick for `unit`'s bar: the settings window closes so the frames behind it can be
--- clicked, and the pick's end reopens this bar's settings. Answers whether the pick started; the
--- library refuses in combat and says so on the error line.
function Attach.Pick(unit)
    if not Widgets.FramePick then return false end
    local function reopen()
        picking = false
        if NS.OpenUnitSettings then NS.OpenUnitSettings(unit) end
    end
    local started = Widgets.FramePick({
        owner    = addonName,
        onPick   = function(name)
            picking = false
            local ok, err, why = NS.SetByPath("units." .. unit .. ".position.relativeTo", name)
            if ok then
                Attach.DropDraft(unit)
                NS.Print(format(L["%s bar attached to %s."], L[NS.Units.LABEL[unit] or unit], name))
            else
                NS.Debug("Bar", "%s pick refused: %s", unit, why or err)
                NS.Print(why or err)
            end
            reopen()
        end,
        onCancel = function()
            NS.Debug("Bar", "%s pick canceled", unit)
            reopen()
        end,
        L        = { COMBAT = L["Can't attach a bar in combat."] },
    })
    if started then
        picking = true
    else
        -- The library refuses a start for one reason, combat, and says it on the error line.
        NS.Debug("Bar", "%s pick refused: in combat", unit)
    end
    if started and SettingsPanel and SettingsPanel.Close then
        pcall(SettingsPanel.Close, SettingsPanel, true)
    end
    return started
end

--- Stop this addon's pick, if one is in progress, with nothing written and no settings reopened: the
--- stand-down's call (core/Lifecycle.lua, slash-commands-§7). The overlay's OnUpdate goes with it.
function Attach.CancelPick()
    if not picking then return end
    picking = false
    Widgets.FramePickStop()
end

-- ---------------------------------------------------------------------------
-- The re-resolve
-- ---------------------------------------------------------------------------

local pending = false
local HELD_KEY = "attach:held"   -- the hold's once-gate, re-armed when the hold is let go

--- Re-place every attached bar whose anchor is not what it should be now: a target that loaded
--- since (ADDON_LOADED), or one that went away. Deferred to the end of combat (Attach.LeaveCombat)
--- when it finds work mid-fight, which the log says once per hold (debug-logging-§8). Bars on the
--- screen cost one profile read each. Answers whether it moved a bar.
function Attach.Refresh()
    if NS.lifecycle and NS.lifecycle.IsDown and NS.lifecycle:IsDown() then return false end
    local moved = false
    for _, unit in ipairs(NS.Units.LIST) do
        local bar = NS.bars and NS.bars[unit]
        if bar and Attach.Target(unit) then
            local want = Attach.AnchorFrame(unit)
            if want ~= bar.__anchorFrame then
                if InCombatLockdown() then
                    pending = true
                    NS.DebugLog.DebugOnce(HELD_KEY, "Bar", "re-attach held: in combat")
                else
                    NS.RestoreBarPosition(unit)
                    moved = true
                end
            end
        end
    end
    return moved
end

--- PLAYER_REGEN_ENABLED: run the re-resolve combat put off, and say it was let go. "Not needed":
--- the bar already sits where it should.
function Attach.LeaveCombat()
    if not pending then return end
    pending = false
    NS.DebugLog.DebugForget(HELD_KEY)
    NS.Debug("Bar", "re-attach %s: combat ended", Attach.Refresh() and "done" or "not needed")
end
