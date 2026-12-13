local _, NS = ...

-- Bar data + media access layer: the settings read seam (GetSetting), the cached
-- LibSharedMedia fetchers (texture/border/font with fallbacks), and the class-color-aware color
-- resolvers.
--
-- Color getters re-read the useClassColor* toggles on every call so a class change / respec /
-- profile switch "just works" without explicit refresh wiring — do NOT cache the resolved color
-- on a frame.

local C = NS.Constants

-- AceDB instance, set by core/Database.lua at init.
NS.db = nil

-- Cached LibSharedMedia reference.
local LSM

function NS.GetLSM()
    if LSM then return LSM end
    if LibStub then
        LSM = LibStub("LibSharedMedia-3.0", true)
    end
    return LSM
end

-- Clear the LSM cache (called on enable to pick up late-loading libs).
function NS.ClearLSMCache()
    LSM = nil
end

-- ── the two rows whose value is not in the profile ─────────────────────────────────────────
--
-- Every other schema row is stored in the active profile at its own path, and LibKa0s-Schema-1.0
-- (settings/Schema.lua) reads and writes it there. Two rows keep their value somewhere else, and
-- each CARRIES ITS OWN get/set, which the library consults before it ever walks a path. They are
-- stamped onto the two composed rows by settings/General.lua, so the panel widget, `/at set` and
-- `/at get` reach them down the SAME seam every other row takes.
--
--   * `state.debugConsole`, the console WINDOW's visibility (options-ui-§15). Session state, not a
--     setting: reset by a /reload, and not something the next character inherits. Its get/set is
--     the `{ get, set }` pair LibKa0s-DebugLog's ConsoleCheckbox answers, which both arms of
--     core/DebugLogSetup.lua publish. The row is `sessionOnly`, so neither a profile reset nor the
--     reset count nor the validator's defaults check treats it as profile data.
--   * C.MINIMAP_PATH (`global.minimap.shown`), below: STORED, but in the global store, under
--     LibDBIcon's own key, and inverted.

-- ── the minimap button's one boolean (launcher-§3) ───────────────────────────────────────
--
-- C.MINIMAP_PATH, `global.minimap.shown`, is the ONE path in this addon whose stored value is not in
-- the profile and is not session state. The path reads in the row's sense (SHOWN); the value is
-- LibDBIcon's own `hide` key, in the GLOBAL store, and LibDBIcon writes it too (core/Constants.lua
-- says why it lives there and why the sense is inverted). So the row's own get/set below resolve
-- it before any path is ever walked: nothing is stored at `global.minimap.shown`, and a `shown` key
-- must never be (anti-pattern #81).
--
-- NOT `sessionOnly`, which is the shape it most resembles. That flag means "this value's home is
-- not the db and a /reload ends it", and both halves are wrong here: the value IS stored, and the
-- validator, the reset count and settings/OptionsSetup.lua's reset veto all read `row.sessionOnly`
-- to decide what a reset may touch. A stored row wearing that flag would be reset by
-- `/at resetall`, which is a profile reset and must not reach an installation-scoped button.
local function minimapTable()
    local g = NS.db and NS.db.global
    return type(g) == "table" and g.minimap or nil
end

--- The minimap row's `get`. The row's sense is SHOWN and the stored key says HIDDEN, so it inverts
--- here. An absent table reads as shown, which is the declared default (defaults/Profile.lua).
function NS.MinimapShown()
    local t = minimapTable()
    return not (t and t.hide)
end

--- The minimap row's `set`: the other half of the inversion, plus the button itself. launcher-§3
--- wants the minimap button to follow the checkbox immediately rather than at the next reload, and
--- every writer of that row reaches this -- the panel widget, `/at set`, `/at reset` -- through
--- NS.SetByPath.
---
--- The store is written HERE and again inside Lb:SetShown, with the same value, which is the
--- library's stated bargain (libs/LibKa0s/Launcher.lua): a writer that is not this seam gets the
--- store updated without having to remember the inversion a second time. Writing it here anyway is
--- what keeps a build with no launcher at all -- no LibKa0s, no LibDBIcon -- still storing what the
--- player chose.
function NS.SetMinimapShown(value)
    local g = NS.db and NS.db.global
    if type(g) == "table" then
        g.minimap = g.minimap or {}
        g.minimap.hide = not value
    end
    if NS.Launcher then NS.Launcher:SetShown(value and true or false) end
end

--- Generic setting getter: the schema runtime's read, with the shipped defaults behind it. Accepts
--- both a flat global key ("locked") and a dotted per-unit path ("units.target.barWidth").
---
--- The fallback is for the one moment the runtime has nowhere to read: before OnInitialize has
--- built the db, where the answer the addon wants is the shipped default rather than nil. There is
--- no setter beside this: every write goes through NS.SetByPath (architecture-§5).
function NS.GetSetting(path)
    local S = NS.SchemaRuntime
    if S then
        local v = S.Get(path)
        if v ~= nil then return v end
    end
    return NS.ResolvePath(NS.flatDefaults, path)
end

-- Media getters. `unit` defaults to "player" so existing single-bar call sites keep working;
-- every read routes through Units.Get, which applies the mirror.
local function unitSetting(unit, key)
    return NS.Units.Get(unit or "player", key)
end

-- ── following the skin (skinning-§6) ──────────────────────────────────────────────────────
--
-- Each media pick has a "Use the skin's ..." companion beside it (defaults/Profile.lua). While it
-- is on, the owner's facade answers the skin's token in place of the stored pick, through
-- S.Resolve, which is override-aware: the Skin tab's own font or texture wins over the skin's. The
-- stored pick is never rewritten, so turning the companion off brings the player's pick back.
--
-- The companion is read through unitSetting like the pick it governs, so a mirrored bar follows
-- the player's. Without the library, or for a token a skin leaves unset, the facade answers the
-- stored pick: the look this addon drew before skins.
--
-- NOT S.BarTexture: that primitive always paints the skin's texture and replays it on every skin
-- switch, so a player who unticked the companion would lose the pick at the next switch. A skin
-- switch reaches the bars through OnLooksChanged instead (core/SkinSetup.lua), which republishes
-- APPEARANCE, and the appearance pass reads these getters again. Never on the absorb hot path.
--
-- The colors and the shadow have their own companions and getters, further down.
--
-- Each stored media key, the skin token it follows and the companion that says so. The fill and
-- the background share `bar.texture` and one companion (DECISIONS D3): the skin has no
-- background-texture token, and the player's background color still tints it.
local FOLLOWS = {
    barTexture = { "bar.texture", "barTextureFromSkin" },
    bgTexture  = { "bar.texture", "barTextureFromSkin" },
    border     = { "bar.borderStyle", "borderFromSkin", edge = true },
    borderSize = { "bar.borderSize", "borderFromSkin", edge = true },
    font       = { "hud.font", "fontFromSkin" },
}

--- The value `unit`'s bar draws for media key `key`, and true when it is the skin's (the companion
--- is on and the skin answers the token). Also the diagnostics report's source
--- (modules/Diagnostics.lua). "Ignore fonts" (the Skin tab's Scope) wins for the face: the stored
--- pick draws, over the skin's `hud.font` and over a font override. The library enforces it
--- (LibKa0s v1.81.0, Skin minor 8): while the owner ignores fonts, Resolve answers the stored value
--- for `hud.font` and Token answers nil, so the face is the stored pick and is reported as not the
--- skin's. SetIgnore fires OnLooksChanged, which repaints the bars. A skin's None is no border of
--- its own, so S.Resolve hands the stored style and thickness back under it (`edge`), and those are
--- the player's whatever the companion says; a real style in a skin wins.
function NS.MediaKey(unit, key)
    local stored = unitSetting(unit, key)
    local f, S = FOLLOWS[key], NS.Skin
    if f and S and type(S.Resolve) == "function" then
        local on = unitSetting(unit, f[2]) == true
        local v = S.Resolve(f[1], stored, on)
        if v ~= nil then
            local deferred = f.edge and S.Token("bar.borderStyle") == "None"
            return v, on and not deferred and S.Token(f[1]) ~= nil
        end
    end
    return stored, false
end

local function resolved(unit, key)
    return (NS.MediaKey(unit, key))
end

--- One media path out of LibSharedMedia, or the fallback when LSM is absent or the key resolves
--- to nothing (a media pack uninstalled since the pick).
local function fetch(mediaType, key, fallback)
    local lsm = NS.GetLSM()
    if lsm and key ~= nil then
        local path = lsm:Fetch(mediaType, key)
        if path then return path end
    end
    return fallback
end

function NS.GetBarTexture(unit)
    return fetch("statusbar", resolved(unit, "barTexture"), C.FALLBACK_TEXTURE)
end

function NS.GetBgTexture(unit)
    return fetch("statusbar", resolved(unit, "bgTexture"), C.FALLBACK_TEXTURE)
end

--- nil for None with no LibSharedMedia to answer it: no edge file draws no edge, where the
--- fallback would put the tooltip's edge on a bar that asked for none.
function NS.GetBorder(unit)
    local key = resolved(unit, "border")
    if key == "None" and not NS.GetLSM() then return nil end
    return fetch("border", key, C.FALLBACK_BORDER)
end

--- The border's thickness: the skin's `bar.borderSize` while borderFromSkin is on (DECISIONS
--- D4), so a skin's thin edge is never drawn at the stored 12 px; the stored size otherwise, a
--- skin's None handing it back. A following bar with no edge at all is not read at the stored 12,
--- which would move the background's inset: it takes the skin's size too. Also the backdrop inset's
--- source (modules/Display.lua).
function NS.GetBorderSize(unit)
    local size = resolved(unit, "borderSize")
    if unitSetting(unit, "borderFromSkin") == true and resolved(unit, "border") == "None" then
        size = NS.Skin.Token("bar.borderSize") or size
    end
    return tonumber(size) or unitSetting(unit, "borderSize")
end

--- The face only; the size and the flags are the two getters below.
function NS.GetFont(unit)
    return fetch("font", resolved(unit, "font"), C.FALLBACK_FONT)
end

--- The value text's size (LibKa0s v1.82.0, S.HudFontSize, ruling D-09): while the unit's *Use the
--- skin's font* is on, the stored size times the skin's HUD size over Ka0s Default's, so the number
--- is as wide in every skin; with it off, or under Ignore fonts, the stored size. The stored value
--- is never rewritten. Never nil, never a height SetFont refuses.
function NS.GetFontSize(unit)
    local size, S = unitSetting(unit, "fontSize"), NS.Skin
    if S and type(S.HudFontSize) == "function" then
        return S.HudFontSize(size, unitSetting(unit, "fontFromSkin") == true)
    end
    return tonumber(size) or 12
end

--- The value text's flags (LibKa0s v1.82.0, S.FontFlags, ruling D-07): a picked flag as stored;
--- From skin ("@skin", the default) resolved through the Skin tab's Font outline (the bars are HUD
--- text: OUTLINE under All text and HUD text only, none under Off). Never nil.
function NS.GetFontFlags(unit)
    local flags, S = unitSetting(unit, "fontFlags"), NS.Skin
    if S and type(S.FontFlags) == "function" then return S.FontFlags(flags) end
    if type(flags) == "string" and flags ~= "@skin" then return flags end
    return "OUTLINE"
end

-- ── colors ─────────────────────────────────────────────────────────────────────────────────
--
-- THE SHARED RESOLVER OWNS THREE OF THE FOUR SURFACES. This file used to carry a private
-- `GetPlayerClassColor` reading `C_ClassColor.GetClassColor`; it is gone, and bar, border and text
-- go through NS.ResolveColor (core/CoreSetup.lua -> LibKa0s-Core-1.0) instead. The three rules it
-- enforces are the three this file already stated: the stored alpha survives the mode, an
-- unresolvable class falls through to the stored swatch rather than to a hue nobody chose, and the
-- swatch is read under BOTH modes -- which is why no color row carries `disabledIf`
-- (settings/Appearance.lua states that reversal in full).
--
-- WHICH CLASS, AND IT IS NOT THE PLAYER'S ANY MORE. options-ui-§17: the color resolves to the class
-- of the unit the surface DESCRIBES, and these four surfaces describe the bar's own unit — so a
-- target bar with Use class color on now paints in the TARGET's class where it used to paint in
-- the player's. That is a visible change for existing users and it is the intended one.
--
-- THE CLASS UNIT IS THE RENDERING UNIT, NEVER THE APPEARANCE SOURCE. `unitSetting` above resolves
-- the mirror (NS.Units.Get), so a mirrored focus bar reads the PLAYER's stored swatch — and still
-- takes the FOCUS's class. The mirror copies styling; "use the class color" is a rule about whose
-- class, not a color to copy. Every getter below therefore passes its own `unit`, not
-- NS.Units.SourceUnit(unit).

local backgroundMultiplier = 0.2

local bgClassColors = {
    DEATHKNIGHT = { r = 0.77, g = 0.12, b = 0.23 },  -- #C41E3A
    DEMONHUNTER = { r = 0.64, g = 0.19, b = 0.79 },  -- #A330C9
    DRUID       = { r = 1.00, g = 0.49, b = 0.04 },  -- #FF7C0A
    EVOKER      = { r = 0.20, g = 0.58, b = 0.50 },  -- #33937F
    HUNTER      = { r = 0.67, g = 0.83, b = 0.45 },  -- #AAD372
    MAGE        = { r = 0.25, g = 0.78, b = 0.92 },  -- #3FC7EB
    MONK        = { r = 0.00, g = 1.00, b = 0.60 },  -- #00FF98
    PALADIN     = { r = 0.96, g = 0.55, b = 0.73 },  -- #F48CBA
    PRIEST      = { r = 1.00, g = 1.00, b = 1.00 },  -- #FFFFFF
    ROGUE       = { r = 1.00, g = 0.96, b = 0.41 },  -- #FFF468
    SHAMAN      = { r = 0.00, g = 0.44, b = 0.87 },  -- #0070DD
    WARLOCK     = { r = 0.53, g = 0.53, b = 0.93 },  -- #8788EE
    WARRIOR     = { r = 0.78, g = 0.61, b = 0.43 },  -- #C69B6D
}

-- THE BACKGROUND KEEPS ITS OWN PALETTE, and options-ui-§17 says so in as many words: a darkened
-- per-class background set is a different set of hues, not the class color times a constant, and
-- the two must not be substituted for each other. So this one surface does NOT go through
-- NS.ResolveColor -- it is the exemption the rule names, not an addon that missed the memo.
--
-- What it does share is the scope: the palette is read for the RENDERING unit, so a target bar's
-- backdrop takes the target's class. Same nil-on-unknown contract as the shared resolver's.
--
-- The answer is memoized PER CLASS, not per unit (ABT-19): the dimmed color is a constant of the
-- class token, so a target swap -- PLAYER_TARGET_CHANGED repaints the swapped bar's colors through
-- addon:OnUnitSwap -- reads a table built once rather than building one per swap. A per-unit cache
-- would need invalidating on two events; a per-class one never goes stale, because the palette and
-- backgroundMultiplier are file constants. The tables are shared: callers read r, g and b and never
-- write them. tests/perf.lua's bgClassSwap scenario holds a swap at no allocation.
local dimmedBgClassColors = {}
local function GetBgClassColor(unit)
    unit = unit or "player"
    -- pcall'd like the library's: the token is the caller's, and one the client rejects raises.
    local ok, _, classFilename = pcall(UnitClass, unit)
    if not (ok and type(classFilename) == "string") then return nil end
    local c = dimmedBgClassColors[classFilename]
    if c then return c end
    local base = bgClassColors[classFilename]
    if not base then return nil end
    c = {
        r = base.r * backgroundMultiplier,
        g = base.g * backgroundMultiplier,
        b = base.b * backgroundMultiplier,
    }
    dimmedBgClassColors[classFilename] = c
    return c
end

--- Forget the per-class dimmed colors. Suite seam only, and the twin of the library's own
--- `__ResetClassColor` -- a live session never needs it, because the palette is constant.
function NS.__ResetBgClassColor() dimmedBgClassColors = {} end

--- The background's stored swatch, the ladder's last rung (NS.GetBgColor below).
local function storedBgColor(c)
    if type(c) ~= "table" then c = {} end
    return c.r or 1, c.g or 1, c.b or 1, c.a or 1
end

--- The stand-in a preview resolves a class for (options-ui-§17, "A preview shows a class"): the
--- player, while the bars are unlocked or the sim is on. The library uses it only while `unit` does
--- not exist, so a real target keeps its own class.
local function previewStandIn(unit)
    -- Before OnInitialize there is no profile and no preview: the build-time paint asks too.
    if unit == "player" or not (NS.db and NS.db.profile) then return nil end
    if NS.GetSetting("locked") ~= true then return "player" end
    if type(NS.IsSimOn) == "function" and NS.IsSimOn() then return "player" end
    return nil
end

--- The unit whose class a surface takes: its own, or the preview's stand-in while it is absent.
local function classUnit(unit)
    local standIn = previewStandIn(unit)
    if standIn and not UnitExists(unit) then return standIn end
    return unit
end

--- The skin's reader for one surface: a facade member, or nil where a degraded facade has none.
local function skinReader(read)
    local S = NS.Skin
    if not (S and type(S[read]) == "function") then return nil end
    return S[read]
end

--- One color through the ladder (options-ui-§17, LibKa0s Core minor 20 FollowColor): a class color
--- that resolves, else the skin's while the companion is on, else the stored swatch. An unresolved
--- class (no target, an NPC) follows the skin; until FB-AT-01 it skipped it for the swatch.
local function follow(unit, swatch, classToggle, companion, read, token)
    -- The class is the bar's CLIENT unit's (AT-8): a heal-absorb bar's key is not a unit token.
    local classOf = NS.Units.Token(unit)
    local r, g, b, a = NS.FollowColor(unitSetting(unit, swatch), unitSetting(unit, classToggle) == true,
        classOf, unitSetting(unit, companion) == true, skinReader(read), token, previewStandIn(classOf))
    return r, g, b, a
end

function NS.GetBarColor(unit)
    unit = unit or "player"
    return follow(unit, "barColor", "useClassColorBar", "barColorFromSkin", "Color", "at.barFill")
end

--- The background's ladder: the same order, with this addon's own dimmed palette on the class rung.
function NS.GetBgColor(unit)
    unit = unit or "player"
    local stored = unitSetting(unit, "bgColor")
    if unitSetting(unit, "useClassColorBg") == true then
        local cc = GetBgClassColor(classUnit(NS.Units.Token(unit)))
        if cc then return cc.r, cc.g, cc.b, type(stored) == "table" and stored.a or 1 end
    end
    local read = unitSetting(unit, "bgColorFromSkin") == true and skinReader("Color")
    if read then
        local r, g, b, a = read("at.barBg")
        if r then return r, g, b, a end
    end
    return storedBgColor(stored)
end

function NS.GetBorderColor(unit)
    unit = unit or "player"
    return follow(unit, "borderColor", "useClassColorBorder", "borderColorFromSkin", "Color", "at.barBorder")
end

--- The absorb amount's color. Same ladder, same scope, as the two above it.
function NS.GetFontColor(unit)
    unit = unit or "player"
    return follow(unit, "fontColor", "useClassColorText", "fontColorFromSkin", "HudTextColor")
end

-- ── the master multipliers ─────────────────────────────────────────────────────────────────
--
-- Master scale and Master alpha are the ADDON-WIDE controls options-ui-§15 mandates on the Master
-- controls tab, and they are a different question from the per-unit `barAlpha` on the Appearance
-- page: one governs all three bars at once, the other one bar. §15 forbids conflating them, so
-- neither replaces the other -- the master alpha MULTIPLIES the per-unit value below.
--
-- Both clamp for the same reason the per-unit alpha does: the number comes out of SavedVariables,
-- which a player can hand-edit, and a bad one must read as the nearest legal setting rather than
-- as the addon having stopped working. A non-number reads as the default.

--- The addon-wide opacity multiplier, clamped to the row's own 0 .. 1.
function NS.GetMasterAlpha()
    local v = tonumber(NS.GetSetting("alpha"))
    if not v then return NS.flatDefaults.alpha end
    if v < 0 then return 0 end
    if v > 1 then return 1 end
    return v
end

--- The addon-wide scale, clamped to the row's own 0.5 .. 2.
function NS.GetMasterScale()
    local v = tonumber(NS.GetSetting("scale"))
    if not v then return NS.flatDefaults.scale end
    if v < 0.5 then return 0.5 end
    if v > 2 then return 2 end
    return v
end

--- The whole frame's opacity: the unit's own value TIMES the addon-wide one.
---
--- The clamp is not belt and braces. This value comes out of SavedVariables, which a player can
--- hand-edit and an older profile can be holding anything in; `bar:SetAlpha(0)` is an invisible bar
--- with no error and no way to tell it from the addon having stopped working. Clamping to the same
--- 0 .. 1 the row advertises means the worst a bad value can do is look like the nearest legal
--- setting. A non-number reads as the default rather than raising inside a paint pass.
---
--- The floor moved from 0.1 to 0 with the composer (options-ui-§16 fixes the bar block's opacity
--- range), so a fully transparent bar is now reachable -- deliberately, and from two rows. It is a
--- choice the player made twice over rather than a value they can only land on by hand-editing.
function NS.GetBarAlpha(unit)
    local v = tonumber(unitSetting(unit, "barAlpha"))
    if not v then v = NS.unitDefaults.barAlpha end
    v = v * NS.GetMasterAlpha()
    if v < 0 then return 0 end
    if v > 1 then return 1 end
    return v
end

--- The bar's frame strata (AT-9, issue #9; frame-layering-§1): the stored `strata` when it is one
--- of LAYERS.STRATA_CHOICES, else LAYERS.STRATA.HUD, so a hand-edited or retired value never
--- reaches SetFrameStrata. Mirrors like every appearance key (core/Units.lua).
function NS.GetBarStrata(unit)
    local v = unitSetting(unit, "strata")
    for _, s in ipairs(C.LAYERS.STRATA_CHOICES) do
        if v == s then return v end
    end
    return C.LAYERS.STRATA.HUD
end

--- The border's offset from the bar's edge, in whole pixels (AT-3, issue #3): positive pushes the
--- border outward past the bar, negative pulls it inward over the bar, 0 (the default) is the edge
--- it always drew on. Mirrors like every appearance key (core/Units.lua).
---
--- Clamped to the row's C.MIN_BORDER_OFFSET .. C.MAX_BORDER_OFFSET and rounded, so a hand-edited or
--- CLI value never reaches SetPoint unchecked; a non-number reads 0. Inward it also stops one pixel
--- short of the bar's middle, so on a bar shorter or narrower than twice the offset the border's
--- two corners never cross (an inverted rect draws nothing, or garbage).
function NS.GetBorderOffset(unit)
    local v = tonumber(unitSetting(unit, "borderOffset"))
    if not v or v ~= v then return 0 end
    v = math.floor(v + 0.5)
    if v > C.MAX_BORDER_OFFSET then v = C.MAX_BORDER_OFFSET end
    if v < C.MIN_BORDER_OFFSET then v = C.MIN_BORDER_OFFSET end
    if v < 0 then
        local w = tonumber(unitSetting(unit, "barWidth")) or NS.unitDefaults.barWidth
        local h = tonumber(unitSetting(unit, "barHeight")) or NS.unitDefaults.barHeight
        local floorIn = -(math.floor(math.min(w, h) / 2) - 1)
        if v < floorIn then v = math.min(0, floorIn) end
    end
    return v
end

--- Which edge the absorb fill grows from (AT-4, issue #4): "RTL" when the stored value is exactly
--- that, else "LTR", the fill the bars always drew, so a hand-edited or retired value never reaches
--- SetReverseFill as anything but left to right. Mirrors like every appearance key (core/Units.lua).
function NS.GetFillDirection(unit)
    if unitSetting(unit, "fillDirection") == "RTL" then return "RTL" end
    return "LTR"
end

-- ── the bar maximum (AT-15, issue #15) ───────────────────────────────────────────────────────

local BAR_MAX_MODE_SET = {}
for _, v in ipairs(C.BAR_MAX_MODES) do BAR_MAX_MODE_SET[v] = true end

--- What a full bar means for `unit`: "health" (the default, the scale the bars always drew),
--- "custom" or "percent". Anything else, a hand-edited or retired value, reads "health", so an
--- untouched or damaged profile scales as before. Mirrors like every appearance key.
function NS.GetBarMaxMode(unit)
    local v = unitSetting(unit, "barMaxMode")
    if BAR_MAX_MODE_SET[v] then return v end
    return "health"
end

--- A stored number clamped to lo .. hi and rounded to a whole number; `fallback` for a non-number.
local function clampWhole(v, lo, hi, fallback)
    v = tonumber(v)
    if not v or v ~= v then return fallback end
    v = math.floor(v + 0.5)
    if v > hi then return hi end
    if v < lo then return lo end
    return v
end

--- The Custom maximum, a whole number in C.MIN_BAR_MAX_VALUE .. C.MAX_BAR_MAX_VALUE, so 0 or a
--- negative never reaches SetMinMaxValues. A non-number reads the shipped default.
function NS.GetBarMaxValue(unit)
    return clampWhole(unitSetting(unit, "barMaxValue"), C.MIN_BAR_MAX_VALUE, C.MAX_BAR_MAX_VALUE,
        NS.unitDefaults.barMaxValue)
end

--- The Share of max health, whole percent in C.MIN_BAR_MAX_PERCENT .. C.MAX_BAR_MAX_PERCENT. A
--- non-number reads the shipped default.
function NS.GetBarMaxPercent(unit)
    return clampWhole(unitSetting(unit, "barMaxPercent"), C.MIN_BAR_MAX_PERCENT, C.MAX_BAR_MAX_PERCENT,
        NS.unitDefaults.barMaxPercent)
end

--- `v` when it is a plain positive number, else nil. The comparison runs under pcall: a secret
--- raises on it in the client (client-quirks), and the kit's stand-in for one is a table. Nothing
--- else touches `v`, so a secret is never compared, multiplied or concatenated here.
function NS.PlainPositive(v)
    if type(v) ~= "number" then return nil end
    local ok, positive = pcall(function() return v == v and v > 0 end)
    if ok and positive then return v end
    return nil
end

--- The scale `unit`'s fill is drawn against: the value handed to SetMinMaxValues as its max.
---
--- `maxHealth` is the max health to scale by, nil to read UnitHealthMax(unit) (the live paint and
--- the debug hold); the sim passes the player's, read once at prepare. Custom never reads it. In
--- health mode, and in percent mode while the max health is not a plain positive number (a secret
--- in Retail restricted content, the owner's ruling of 2026-12-13), the max health goes back
--- untouched, so a secret only ever reaches the C side, never a compare or a multiply here.
function NS.ResolveBarMax(unit, maxHealth)
    local mode = NS.GetBarMaxMode(unit)
    if mode == "custom" then return NS.GetBarMaxValue(unit) end
    if maxHealth == nil then maxHealth = UnitHealthMax(NS.Units.Token(unit)) end
    if maxHealth == nil then maxHealth = 1 end
    if mode == "percent" then
        local plain = NS.PlainPositive(maxHealth)
        if plain then
            local v = math.floor(plain * NS.GetBarMaxPercent(unit) / 100 + 0.5)
            if v < 1 then v = 1 end
            return v
        end
    end
    return maxHealth
end

-- The Text position choices as a set, for the getter's membership check.
local TEXT_POSITION_SET = {}
for _, v in ipairs(C.TEXT_POSITIONS) do TEXT_POSITION_SET[v] = true end

--- Where the bar's absorb value text sits (AT-2, issue #2): one of C.TEXT_POSITIONS, else
--- "INSIDE_CENTER", the place the text always drew, so a hand-edited or retired value never reaches
--- NS.PlaceValueText. Mirrors like every appearance key (core/Units.lua).
function NS.GetTextPosition(unit)
    local v = unitSetting(unit, "textPosition")
    if TEXT_POSITION_SET[v] then return v end
    return "INSIDE_CENTER"
end

local function textOffsetAxis(unit, key)
    local v = tonumber(unitSetting(unit, key))
    if not v or v ~= v then return 0 end
    v = math.floor(v + 0.5)
    if v > C.MAX_TEXT_OFFSET then return C.MAX_TEXT_OFFSET end
    if v < C.MIN_TEXT_OFFSET then return C.MIN_TEXT_OFFSET end
    return v
end

--- The value text's nudge from its position, x then y, in whole pixels (AT-2): right and up are
--- positive. Each axis is clamped to the rows' C.MIN_TEXT_OFFSET .. C.MAX_TEXT_OFFSET and rounded;
--- a non-number reads 0.
function NS.GetTextOffset(unit)
    return textOffsetAxis(unit, "textOffsetX"), textOffsetAxis(unit, "textOffsetY")
end

-- ── the coalescing window ────────────────────────────────────────────────────────────────────

--- The repaint throttle, clamped to the row's own 0.05 .. 1 (the `throttleWindow` row in
--- settings/General.lua declares that min and max).
---
--- Here for the same reason the three getters above clamp, and with a sharper edge. This value
--- does not reach a paint call, it reaches AceTimer: `new()` opens with `if delay < 0.01 then`
--- (libs/AceTimer-3.0/AceTimer-3.0.lua:33), which is a COMPARISON — so a hand-edited SavedVariables
--- string raises "attempt to compare string with number" inside `ScheduleTimer`. modules/Timer.lua
--- clears `pending` inside the callback, so a raise on the way IN leaves `pending` nil: the next
--- absorb event re-arms, raises again, and every repaint for the rest of the session is lost with
--- an error frame apiece.
---
--- The other end matters too. A stored 0 compares fine and AceTimer floors it at its own 0.01,
--- which is a repaint every frame — the storm the throttle exists to prevent, reached by editing
--- the file that configures it.
---
--- The bounds are the slider's own rather than AceTimer's, for the same reason the alpha getters
--- use the slider's: a bad value should read as the nearest setting the row would have let the
--- player pick. A non-number reads as the default.
function NS.GetThrottleWindow()
    local v = tonumber(NS.GetSetting("throttleWindow"))
    if not v then return NS.flatDefaults.throttleWindow end
    if v < 0.05 then return 0.05 end
    if v > 1 then return 1 end
    return v
end
