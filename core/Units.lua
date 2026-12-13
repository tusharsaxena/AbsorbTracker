local _, NS = ...

-- Single source of unit identity + per-unit config resolution for the player/target/focus
-- tracking feature. modules/Bar.lua, modules/Display.lua and core/Data.lua never reach
-- db.profile.units directly for appearance — they call NS.Units.Get(unit, key), so the "mirror
-- the player bar" behavior lives in exactly one place.
--
-- Mirror semantics (spec §2/§3): when units.<unit>.mirror == true, that unit renders with the
-- player's appearance values. `enabled` and `position` stay per-unit even while mirrored — a
-- mirrored position would stack every bar on one spot, and a mirrored enable would make the
-- per-unit toggle meaningless. Player is never mirrored; it is the source.

local Units = {}
NS.Units = Units

-- Six bars (AT-8, issue #8): the three absorb bars, then the three heal-absorb bars, which track
-- UnitGetTotalHealAbsorbs on the same three units. A heal-absorb bar is a peer of the absorb bars,
-- off by default, built by the same per-unit machinery; its key is the unit's plus "heal", all
-- lowercase so `/at toggle playerheal` (the slash lowercases its verb) and the path agree.
Units.LIST  = { "player", "target", "focus", "playerheal", "targetheal", "focusheal" }
Units.LABEL = {
    player = "Player", target = "Target", focus = "Focus",
    playerheal = "Player heal absorb", targetheal = "Target heal absorb", focusheal = "Focus heal absorb",
}

-- The client unit token each bar reads. Every API call that takes a unit (UnitExists, UnitClass,
-- UnitHealthMax, the absorb reads, RegisterUnitEvent) goes through Units.Token, never the bar key.
Units.TOKEN = {
    player = "player", target = "target", focus = "focus",
    playerheal = "player", targetheal = "target", focusheal = "focus",
}

-- What each bar tracks: "absorb" (UnitGetTotalAbsorbs) or "healAbsorb" (UnitGetTotalHealAbsorbs).
Units.KIND = {
    player = "absorb", target = "absorb", focus = "absorb",
    playerheal = "healAbsorb", targetheal = "healAbsorb", focusheal = "healAbsorb",
}

-- The event that says a kind's amount moved, registered per bar on its token.
Units.AMOUNT_EVENT = {
    absorb     = "UNIT_ABSORB_AMOUNT_CHANGED",
    healAbsorb = "UNIT_HEAL_ABSORB_AMOUNT_CHANGED",
}

-- Each linkable bar's link source: its own kind's player bar. The two sources (player and
-- playerheal) have no entry, so they can never be linked.
Units.LINK_SOURCE = {
    target = "player", focus = "player",
    targetheal = "playerheal", focusheal = "playerheal",
}

-- Companions a kind keeps OFF the skin, so its own default swatch draws: the heal-absorb fill is a
-- distinct color (AT-8), and every skin has one fill color, the absorb bars'. The one step onto the
-- skin and its fallback (core/Database.lua) leave these alone.
Units.OWN_COLOR_KEYS = { healAbsorb = { barColorFromSkin = true } }

-- The thirty-six appearance keys, in profile order. Mirror resolution and CopyFromPlayer both walk
-- this list, so adding a per-unit setting means adding its key here as well as to the defaults.
--
-- The v3 migration (core/Database.lua) walks it too, to lift the pre-v3 FLAT keys onto the player
-- unit. A key added here after v3 shipped never existed as a flat key, so that loop finds nothing
-- for it and lifts nothing -- which is why growing this list is safe for the ladder.
Units.APPEARANCE_KEYS = {
    "barTexture", "bgTexture", "border", "borderSize", "borderColor",
    "font", "fontSize", "fontFlags", "fontShadow", "fontColor",
    "barWidth", "barHeight", "barAlpha",
    "barColor", "bgColor",
    "useClassColorBar", "useClassColorBg", "useClassColorBorder", "useClassColorText",
    "barTextureFromSkin", "borderFromSkin", "fontFromSkin",
    "barColorFromSkin", "bgColorFromSkin", "borderColorFromSkin", "fontColorFromSkin",
    "fontShadowFromSkin",
    -- The bar's frame strata (AT-9): part of the look, so a linked bar draws in the Player bar's.
    "strata",
    -- The border's offset from the bar's edge (AT-3): part of the look, mirrored and copied too.
    "borderOffset",
    -- Which edge the fill grows from (AT-4): part of the look, mirrored and copied too.
    "fillDirection",
    -- Where the value text sits and its nudge (AT-2): part of the look, mirrored and copied too.
    "textPosition", "textOffsetX", "textOffsetY",
    -- What a full bar means (AT-15): mirrored and copied with the rest, per the issue's design.
    "barMaxMode", "barMaxValue", "barMaxPercent",
}

-- The three "Use the skin's ..." companions among them (LibKa0s OptionsCompose `fromSkin`), each
-- stored beside the pick it governs: the picker's own key plus `FromSkin`, so BorderGroup's
-- `border` gives `borderFromSkin`. core/Data.lua resolves the media through them and the v6 step
-- (core/Database.lua) puts them back on the skin.
Units.FROM_SKIN_KEYS = { "barTextureFromSkin", "borderFromSkin", "fontFromSkin" }

-- Every companion the v8 step sets (core/Database.lua), by name: those three and the four colors'
-- and the shadow's. The suite reads this list.
Units.SKIN_COMPANION_KEYS = {
    "barTextureFromSkin", "borderFromSkin", "fontFromSkin",
    "barColorFromSkin", "bgColorFromSkin", "borderColorFromSkin", "fontColorFromSkin",
    "fontShadowFromSkin",
}

-- What the v8 step hands ResetToSkin per unit: the companions, then the one pick it may write,
-- `fontFlags`, whose reader is on S.FontFlags. Never a color, a pick, a size or a class toggle.
Units.SKIN_RESET_KEYS = { "fontFlags" }
for i, key in ipairs(Units.SKIN_COMPANION_KEYS) do Units.SKIN_RESET_KEYS[i + 1] = key end

-- The same list as Skin.FollowOnce takes it, one call per profile: dotted from the profile's root.
Units.SKIN_RESET_PATHS = {}
for _, unit in ipairs(Units.LIST) do
    local own = Units.OWN_COLOR_KEYS[Units.KIND[unit]] or {}
    for _, key in ipairs(Units.SKIN_RESET_KEYS) do
        if not own[key] then
            Units.SKIN_RESET_PATHS[#Units.SKIN_RESET_PATHS + 1] = "units." .. unit .. "." .. key
        end
    end
end

--- Whether `unit`'s bar keeps `key` (a skin companion) off the skin: see OWN_COLOR_KEYS.
function Units.KeepsOwn(unit, key)
    local own = Units.OWN_COLOR_KEYS[Units.KIND[unit]]
    return own ~= nil and own[key] == true
end

--- The client unit token `unit`'s bar reads; an unknown key reads as itself.
function Units.Token(unit)
    return Units.TOKEN[unit] or unit
end

--- "absorb" or "healAbsorb"; an unknown key reads as an absorb bar.
function Units.Kind(unit)
    return Units.KIND[unit] or "absorb"
end

--- Whether `unit` is a link source (player, playerheal): it has no Link row and no Copy button.
function Units.IsSource(unit)
    return Units.LINK_SOURCE[unit] == nil
end

--- The bar `unit` links to and copies from, or nil for a source.
function Units.LinkSource(unit)
    return Units.LINK_SOURCE[unit]
end

--- The bar's amount, raw: UnitGetTotalAbsorbs or UnitGetTotalHealAbsorbs on its token. Possibly a
--- secret in restricted content, so callers only pass it through (client-quirks-§2). Nil where the
--- client lacks the read, which every caller already treats as nothing.
function Units.Amount(unit)
    local token = Units.Token(unit)
    if Units.Kind(unit) == "healAbsorb" then
        if not UnitGetTotalHealAbsorbs then return nil end
        return UnitGetTotalHealAbsorbs(token)
    end
    return UnitGetTotalAbsorbs(token)
end

local function profile()
    return NS.db and NS.db.profile
end

local function defaultsFor(unit)
    local d = NS.defaults and NS.defaults.profile and NS.defaults.profile.units
    return (d and d[unit]) or (d and d.player) or {}
end

local function deepcopy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, vv in pairs(v) do out[k] = deepcopy(vv) end
    return out
end
Units.DeepCopy = deepcopy

function Units.Config(unit)
    local p = profile()
    if not (p and p.units) then return nil end
    return p.units[unit]
end

function Units.IsEnabled(unit)
    local c = Units.Config(unit)
    if c == nil then return defaultsFor(unit).enabled == true end
    return c.enabled == true
end

-- A link source (player, playerheal) can never itself be mirrored, regardless of what a
-- hand-edited SavedVariables might contain.
function Units.IsMirrored(unit)
    if Units.IsSource(unit) then return false end
    local c = Units.Config(unit)
    return c ~= nil and c.mirror == true
end

function Units.SourceUnit(unit)
    return Units.IsMirrored(unit) and Units.LinkSource(unit) or unit
end

--- Mirror-resolved appearance read. THE read path for all twenty-seven appearance keys.
function Units.Get(unit, key)
    local src = Units.SourceUnit(unit)
    local c = Units.Config(src)
    if c ~= nil and c[key] ~= nil then return c[key] end
    local d = defaultsFor(src)
    if d[key] ~= nil then return d[key] end
    return defaultsFor("player")[key]
end

function Units.Position(unit)
    local c = Units.Config(unit)
    return c and c.position
end

function Units.SetPosition(unit, pos)
    local c = Units.Config(unit)
    if c then c.position = pos end
end

--- Set the anchor of `unit`'s position in place: the point and the relative point, the one part of
--- a position no schema row addresses (ATF-03). The offsets are the Appearance page's Position
--- rows', written through NS.SetByPath; a drop and a position reset set the anchor here first and
--- the offsets there after. Creates the table when the bar has none.
function Units.SetAnchor(unit, point, relPoint)
    local c = Units.Config(unit)
    if not c then return end
    if type(c.position) ~= "table" then c.position = {} end
    c.position.point, c.position.relPoint = point, relPoint
end

--- Set (or with nil clear) the frame `unit`'s position is attached to, in place (AT-6): the reset's
--- detach (settings/UnitPanel.lua), before it puts the offsets back on the stack. The Attach to
--- frame row writes through modules/Attach.lua instead, which keeps the bar where it is.
function Units.SetRelativeTo(unit, name)
    local c = Units.Config(unit)
    if not (c and type(c.position) == "table") then return end
    c.position.relativeTo = name
end

--- One-shot snapshot: deep-copy the player's twenty-seven appearance keys onto `unit`, then clear
--- the mirror so the unit becomes independently editable. `position` and `enabled` are
--- deliberately NOT copied — both stay per-unit by design.
---
--- Through NS.SetByPath, one call per key, rather than `dst[key] = …` onto the config table, so
--- each row's onChange fires. It is a BULK COPY, so debug-logging-§10 logs it as one line, not
--- twenty-eight: the writes run inside NS.Bulk.Run (settings/Schema.lua), which mutes the per-row line
--- and emits `[Set] copy player→<unit>: N rows`, N being the keys whose stored value changed.
---
--- `deepcopy` has NOT become optional. SetByPath stores the value it is handed, so passing
--- `src[key]` bare would leave the two units sharing one color table and one unit's color picker
--- repainting the other unit's bar.
---
--- The mirror clear goes LAST, deliberately. Every write fires its row's onChange, and the
--- appearance rows declare none, so each falls through to the schema's default APPEARANCE
--- broadcast. Clearing the flag first would publish twenty-seven restyles of an already-unlinked unit
--- reading a half-copied config; clearing it last makes the final broadcast the one that shows the
--- finished snapshot. Nothing flickers either way — the values being written are the player's,
--- which is what a mirrored unit was already drawing.
--- A heal-absorb bar copies from its own kind's source, the Player heal absorb bar (AT-8).
function Units.CopyFromPlayer(unit)
    local from = Units.LinkSource(unit)
    if not from then return end
    local src = Units.Config(from)
    if not (src and Units.Config(unit)) then return end
    local base = "units." .. unit .. "."
    NS.Bulk.Run("copy", from .. "\226\134\146" .. unit, function() -- glyph: mono (the bracket's scope, drawn only in the debug console's [Set] line)
        for _, key in ipairs(Units.APPEARANCE_KEYS) do
            NS.SetByPath(base .. key, deepcopy(src[key]))
        end
        NS.SetByPath(base .. "mirror", false)
    end)
end
