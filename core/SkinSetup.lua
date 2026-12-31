local addonName, NS = ...

-- core/SkinSetup.lua — the LibKa0s-Skin-1.0 seam: which skin this addon wears (skinning-§3).
--
-- ── WHAT IT PUBLISHES ────────────────────────────────────────────────────────────────────────
--
--   NS.Skin                 the owner's facade, `Skin:For("AbsorbTracker")`: the painting
--                           vocabulary and Token / Color / Resolve / OnLooksChanged. Every surface
--                           that draws reads its looks here.
--   NS.SkinChoice()         the stored (source, skin) pair, read through NS.GetSetting; "ka0s" and
--                           NS.DEFAULT_SKIN before NS:InitDB has built the profile store.
--   NS.DEFAULT_SKIN         the client's default skin, Skin:DefaultSkin(): "forever" on WoW Forever,
--                           "ka0s" on Retail and without the library.
--   NS.WriteSkinChoice(s,k,i,m) the write seam: every half through NS.SetByPath, the one seam
--                           `/at set` and the panel already write through (architecture-§5); `i`,
--                           the Scope's `{ panel, fonts }`, writes the two exceptions, and `m`, the
--                           Font and texture section's `{ font, texture }`, writes the two
--                           overrides, "" for false (the skin's own); its `outline`, when not nil,
--                           writes skin.outline. A nil half is not written.
--   NS.ApplySkinOutline(m)  moves the applied Font outline: `Skin:SetOutline`, live; no argument
--                           applies the stored skin.outline (LibKa0s v1.82.0, Skin minor 9, D-06).
--   NS.SKIN_OUTLINE_OPTIONS the outline row's values: "all", "hud", "off", the library's order.
--   NS.ApplySkinIgnore(p,f) moves the applied exceptions: `Skin:SetIgnore`, live; no argument
--                           applies the stored pair, a nil half keeps that half.
--   NS.SkinOverride()       the stored overrides: font, texture, each an LSM key or false for the
--                           skin's own; false, false before NS:InitDB.
--   NS.ApplySkinOverride(f,t) moves the applied overrides: `Skin:SetOverride`, live; no argument
--                           applies the stored pair, a nil half keeps that half, false or "" clears.
--   NS.ApplySkinChoice(s,k) moves the applied skin: `Skin:SetChoice`, which resolves, repaints
--                           every frame recorded for this owner and THEN fires OnLooksChanged. No
--                           argument applies the stored pair (addon:OnInitialize, the profile
--                           events), and with it the stored exceptions and overrides; a nil half
--                           keeps that half (each Skin tab row's onChange).
--   OnLooksChanged          one listener, registered here: it republishes APPEARANCE, so the HUD
--                           bars repaint with the skin's media on every switch (core/Data.lua).
--   NS.SKIN_SOURCE_OPTIONS  the source row's values, and NS.SKIN_OPTIONS the skin row's (every
--   NS.SKIN_OPTIONS         registered skin, in the library's order). settings/General.lua reads
--                           both at file load.
--   NS.SkinPaintAce(w)      an AceGUI widget this addon acquired itself, painted for this owner:
--   NS.SkinPaintAceTree(c)  `Skin:PaintAce` / `Skin:PaintAceTree` with the owner bound (the facade
--                           carries neither). Nothing while the owner ignores its settings panel
--                           (the Scope's Ignore settings panel, on by default); the release puts
--                           the widget back stock (the library chains its restore onto the widget's
--                           own OnRelease, and this addon sets no OnRelease of its own).
--   NS.MaybeShowSkinPicker() the first-run skin picker (LibKa0s OptionsSkinPicker 1): the Options
--                           instance's SkinPicker while the profile's `skin.pickerSeen` is false
--                           and the addon stands up; held to PLAYER_REGEN_ENABLED in combat.
--                           Answers the frame, or nil, "queued" behind another Ka0s addon's picker.
--   NS.HideSkinPicker()     takes a shown picker down (its pending preview put back) or out of the
--                           queue WITHOUT marking it seen: the stand-down, and first on every
--                           profile event; drops a held combat deferral.
--   NS.SkinPickerSpec()     the spec MaybeShowSkinPicker hands the library.
--   NS.RunSkinVerb()        the reserved `/at skin` verb's act (LibKa0s v1.82.0, OptionsSkinPicker
--                           minor 3, ruling D-16): O.SkinVerb with that same spec, so it shows the
--                           picker a new profile shows whatever `skin.pickerSeen` says. Answers the
--                           frame, or nil and the library's reason; prints the library-absent line
--                           on nil, "absent" (the Options stub's).
--
-- ── WHERE IT LOADS ───────────────────────────────────────────────────────────────────────────
--
-- After core/CoreSetup.lua, whose NS.Print the reload line uses (at call time), and before
-- core/WidgetsSetup.lua and every module, so the owner is registered before modules/Bar.lua builds
-- the drag strips at file load with `owner = addonName`, and before settings/General.lua reads the
-- two option lists. Nothing here reads the profile at load: RegisterOwner calls `get` once, before
-- AceDB exists, and it answers Ka0s Default; the profile's pair is applied by NS.ApplySkinChoice
-- right after NS:InitDB (core/AbsorbTracker.lua).
--
-- ── WHERE THE CHOICE LIVES ───────────────────────────────────────────────────────────────────
--
-- `profile.skin` (defaults/Profile.lua): source, skin, ignorePanel, ignoreFonts, font, texture,
-- outline and pickerSeen, eight skip-render rows on General > Skin (settings/General.lua). The tab is the
-- library's O.AppearanceTab, so the rows exist for the defaults, the resets and the CLI.
--
-- ── WHY A ROW'S onChange PASSES ONE HALF ─────────────────────────────────────────────────────
--
-- The Skin tab and another addon's "Copy to every Ka0s addon" both call Skin:SetChoice FIRST and
-- write the store after, one half at a time. A row reaction that re-applied the whole stored pair
-- would apply the half-written one in between: a second repaint, to a skin the player never
-- picked. Applying only the row's own half against the applied choice makes each write a no-op
-- (SetChoice is idempotent), so a pick is ONE effective SetChoice and one repaint, while a bare
-- `/at set skin.skin obsidian` still repaints.

local Skin = LibStub and LibStub("LibKa0s-Skin-1.0", true)

local SOURCE_PATH, SKIN_PATH = "skin.source", "skin.skin"
local PANEL_PATH, FONTS_PATH = "skin.ignorePanel", "skin.ignoreFonts"
local FONT_PATH, TEXTURE_PATH = "skin.font", "skin.texture"
local OUTLINE_PATH = "skin.outline"
local DEFAULT = "ka0s"
-- The client's default skin (LibKa0s v1.94.0, Skin minor 18; skinning-§2): WoW Forever on the Forever
-- client, Ka0s Default on Retail. defaults/Profile.lua stores it, and a profile with no skin reads it.
NS.DEFAULT_SKIN = (Skin and type(Skin.DefaultSkin) == "function") and Skin:DefaultSkin() or DEFAULT

NS.SKIN_SOURCE_OPTIONS = {
    { value = "ka0s", text = "Ka0s skins" },
    { value = "eui",  text = "EllesmereUI" },
}

-- The skin row's values: every registered skin, Ka0s Default first. Without the library the one
-- skin the degraded facade can draw.
NS.SKIN_OPTIONS = {}
if Skin and type(Skin.Skins) == "function" then
    for _, def in ipairs(Skin:Skins()) do
        NS.SKIN_OPTIONS[#NS.SKIN_OPTIONS + 1] = { value = def.key, text = def.label or def.key }
    end
end
if #NS.SKIN_OPTIONS == 0 then NS.SKIN_OPTIONS[1] = { value = DEFAULT, text = "Ka0s Default" } end

-- The Font outline's modes (LibKa0s-Skin-1.0 minor 9's OUTLINE_MODES), with the Skin tab's words.
NS.SKIN_OUTLINE_OPTIONS = {
    { value = "all", text = "All text" },
    { value = "hud", text = "HUD text only" },
    { value = "off", text = "Off" },
}

--- A stored value, read through the settings seam, nil before NS:InitDB.
local function stored(path)
    if not (NS.db and NS.GetSetting) then return nil end
    return NS.GetSetting(path)
end

--- The stored pair, lazily and nil-safely: the client's default skin until the profile store exists.
function NS.SkinChoice()
    return stored(SOURCE_PATH) or DEFAULT, stored(SKIN_PATH) or NS.DEFAULT_SKIN
end

--- A stored override as the profile keeps it: the LSM key, or "" for the skin's own (false, nil, "").
local function storedKey(v)
    if type(v) == "string" and v ~= "" then return v end
    return ""
end

--- The write seam: every half through NS.SetByPath (validate, store, the [Set] line, onChange).
--- `media` is `{ font = key|false, texture = key|false, outline = mode|nil }`: the Skin tab's Font
--- and texture pick, its Font outline and another addon's copy all hand it here, after
--- Skin:SetOverride / Skin:SetOutline moved the applied look, so each row's onChange re-applies its
--- own half as a no-op. A nil `outline` leaves the stored mode.
function NS.WriteSkinChoice(source, skin, ignore, media)
    local set = NS.SetByPath
    if not (NS.db and set) then return end
    if source ~= nil then set(SOURCE_PATH, source) end
    if skin ~= nil then set(SKIN_PATH, skin) end
    if type(ignore) == "table" then
        set(PANEL_PATH, ignore.panel == true)
        set(FONTS_PATH, ignore.fonts == true)
    end
    if type(media) == "table" then
        set(FONT_PATH, storedKey(media.font))
        set(TEXTURE_PATH, storedKey(media.texture))
        if media.outline ~= nil then set(OUTLINE_PATH, media.outline) end
    end
end

--- The stored overrides, nil-safely: each an LSM key, or false for the skin's own; false, false
--- until the profile store exists.
function NS.SkinOverride()
    if not NS.db then return false, false end
    local font, texture = storedKey(stored(FONT_PATH)), storedKey(stored(TEXTURE_PATH))
    return font ~= "" and font or false, texture ~= "" and texture or false
end

--- The stored exceptions, nil-safely: false, false until the profile store exists.
local function storedIgnore()
    if not NS.db then return false, false end
    return stored(PANEL_PATH) == true, stored(FONTS_PATH) == true
end

-- ── the first-run skin picker (LibKa0s OptionsSkinPicker 1) ──────────────────────────────────
--
-- WHEN. Once per session at login (addon:OnEnable, after the options panel is registered, so the
-- gear has a page to open), and again after every profile event (adoptProfile in
-- core/AbsorbTracker.lua), because a new, copied or reset profile carries its own `pickerSeen`.
-- Never while the addon stands down, and never in combat: a start in combat is held for the
-- PLAYER_REGEN_ENABLED edge, one target at most (the library's queue waits out combat only for
-- the NEXT owner's picker; a first call with nothing up shows at once, whatever the lockdown).
--
-- SEEN. The library calls `onClose` once per showing, by any route the player takes (Apply, its
-- close control, the gear, Escape), and once for a picker still queued behind another Ka0s addon's
-- when that addon's "Apply to all Ka0s addons" dismisses it unshown; that is the one write of
-- `skin.pickerSeen`, through NS.SetByPath. A close this addon makes itself (NS.HideSkinPicker: the
-- stand-down, a profile event) is not the player's and writes nothing.
--
-- THE EYE: UNLOCK MODE (R6-PV; LibKa0s OptionsSkinPicker minor 11's spec.preview, the lead's call 2
-- of Ka0sAddonsCommonTasks docs/2026-11-03-SMOKE_ROUND6). This addon has no window and no test
-- mode, so its preview is the unlocked bars: every enabled bar shown with its drag strip and
-- placeholder fill, whatever the visibility setting and whether a target or focus exists. The
-- surface is the unlocked view, so "hidden" is locked and isShown reads the same lock isActive
-- does. A fresh show on locked bars unlocks them; the eye toggles the lock; every player close
-- (Apply, Apply to all, the gear, the close control, Escape, the library's bare HideSkinPicker)
-- puts back the lock the picker opened on (but see THIS ADDON'S OWN CLOSE, below). Every enter and
-- exit runs the `/at unlock` / `/at lock` verb's own handler, the call the launcher's Lock entry
-- makes, so the settings checkbox, the launcher and the chat echo stay in step, and the `locked`
-- row's onChange still refuses an unlock in combat (the library then has nothing to undo). The old
-- rollout decision (X6 / D6: no eye, because unlocking is a stored write) is replaced by the
-- owner's rule: unlock IS stored, so a /reload while the picker is up leaves the bars unlocked
-- until `/at lock`; no new persistence is added.
--
-- THIS ADDON'S OWN CLOSE (NS.HideSkinPicker) is not the player's, as it writes no pickerSeen.
-- - A profile SWITCH takes the picker down after AceDB has switched (adoptProfile), so the
--   library's restore lands while another profile is active. Each spec remembers the profile it was
--   built on, and while another one is active its preview reads and writes that profile's own
--   stored `locked`, raw: the restore puts back the lock of the profile the picker opened on and
--   never moves the new profile's.
--   The raw write is the one setting write outside NS.SetByPath, ratified as the architecture-§5
--   row in docs/ARCHITECTURE.md's Documented deviations: the seam addresses the active profile only.
-- - The STAND-DOWN (`/at disable`, a perf capture) and a profile RESET or COPY move no lock: the
--   bars are gone, a perf capture writes nothing to SavedVariables (test_disabled, disabled 10),
--   and a reset or copy replaced what the picker moved with what the player asked for. The lock is
--   left as the picker left it, as a /reload leaves it, and stays so: a skipped restore the library
--   parks for the end of combat (an `/at disable` mid-fight) moves no lock either.
--
-- PREVIEW. A pick only previews: the Skin major moves and the strips repaint, but `set`
-- (NS.WriteSkinChoice) runs only on Apply, the gear or Apply to all. The close control and Escape
-- put back the stored choice as it reads at the close (the library's revert reads `get`). A
-- profile event takes the picker down FIRST, before the new profile's skin is applied, so the new
-- profile's whole pair is what NS.ApplySkinChoice leaves worn.

local PICKER_PATH = "skin.pickerSeen"
local pickerTarget       -- the one-shot PLAYER_REGEN_ENABLED target, while a start is held
local quietClose = false -- true while NS.HideSkinPicker takes the picker down

--- The Options instance (settings/OptionsSetup.lua's NS.Helpers), read at call time: it loads
--- after this file.
local function options() return NS.Helpers end

--- The player's close: the picker seen, and nothing else. The library's put-back already wears the
--- stored choice, so the skin is not this callback's to move.
local function pickerClosed()
    if quietClose then return end
    if not (NS.db and NS.SetByPath) then return end
    NS.SetByPath(PICKER_PATH, true)
end

local function currentProfile()
    local db = NS.db
    return db and type(db.GetCurrentProfile) == "function" and db:GetCurrentProfile() or nil
end

--- The `/at lock` or `/at unlock` row's own handler (settings/Slash.lua), run as the launcher's
--- toggleLock runs it (core/LauncherSetup.lua): NS.SetByPath("locked", ...), the panel refresh and
--- the stored value's echo. Without the row, the write seam alone.
local function runLockVerb(name)
    for _, command in ipairs(NS.COMMANDS or {}) do
        if command[1] == name then return command[3]("") end
    end
    if NS.SetByPath then NS.SetByPath("locked", name == "lock") end
end

--- spec.preview for a picker opened on profile `home` (THE EYE, above). The mode is on while the
--- bars are unlocked.
local function previewFor(home)
    --- The stored profile table of `home` while another profile is active, else nil.
    local function away()
        local now = currentProfile()
        if home == nil or now == nil or now == home then return nil end
        local sv = NS.db and NS.db.sv
        return sv and sv.profiles and sv.profiles[home] or nil
    end
    local function unlocked()
        local p = away()
        if p then return not p.locked end
        return not (NS.GetSetting and NS.GetSetting("locked"))
    end
    -- Set by this addon's own close: the restore it skipped stays skipped, so one the library parks
    -- for the end of combat (an `/at disable` mid-fight) moves no lock either.
    local dropped = false
    local function move(lock)
        local p = away()
        if p then p.locked = lock; return end
        if quietClose then dropped = true end
        if dropped then return end
        runLockVerb(lock and "lock" or "unlock")
    end
    return {
        mode = "unlock",
        isActive = unlocked,
        isShown = unlocked,
        enter = function() move(false) end,
        exit = function() move(true) end,
    }
end

function NS.SkinPickerSpec()
    return {
        owner = addonName, get = NS.SkinChoice, set = NS.WriteSkinChoice,
        -- The gear's default: O.OpenOptionsPanel("general"), the key settings/General.lua gave
        -- RegisterOptionsPage, then O.SelectTab("general", "Appearance"), the Skin tab's key.
        page = "general", tab = "Appearance",
        preview = previewFor(currentProfile()),
        onClose = pickerClosed,
    }
end

local noticeTarget       -- the one-shot PLAYER_REGEN_ENABLED target, while a notice waits on combat

--- Drop both held combat waits: the picker's start and the notice's ask. NS.HideSkinPicker reaches
--- it, and StandDown reaches that, so a stand-down leaves neither armed (slash-commands-§7).
local function dropPickerDeferral()
    if pickerTarget then pickerTarget:UnregisterAllEvents(); pickerTarget = nil end
    if noticeTarget then noticeTarget:UnregisterAllEvents(); noticeTarget = nil end
end

local function inCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown() == true
end

--- True while this profile has not closed the picker and the addon stands up.
local function pickerDue()
    if not (NS.db and NS.GetSetting) then return false end
    if NS.IsStoodDown and NS.IsStoodDown() then return false end
    return NS.GetSetting(PICKER_PATH) == false
end

--- Take the picker down. `keepNotice`: leave a notice waiting on combat armed (the first-run
--- start's not-due branch, which says nothing about the notice); every other caller drops both.
local function hidePicker(keepNotice)
    if keepNotice then
        if pickerTarget then pickerTarget:UnregisterAllEvents(); pickerTarget = nil end
    else
        dropPickerDeferral()
    end
    local O = options()
    if not (O and type(O.HideSkinPicker) == "function") then return end
    quietClose = true
    local ok, err = pcall(O.HideSkinPicker)
    quietClose = false
    if not ok then error(err, 0) end
end

function NS.HideSkinPicker() hidePicker(false) end

--- Show the picker when this profile has not seen it: answers the library's frame, or nil,
--- "queued" while another Ka0s addon's picker is up (it shows when that one closes), or nil.
function NS.MaybeShowSkinPicker()
    local O = options()
    if not (O and type(O.SkinPicker) == "function") then return nil end
    if not pickerDue() then
        hidePicker(true)
        return nil
    end
    if inCombat() then
        if pickerTarget then return nil end
        pickerTarget = NS.NewBusTarget and NS.NewBusTarget()
        if not pickerTarget then return nil end
        NS.SafeRegisterEvent(pickerTarget, "PLAYER_REGEN_ENABLED", function()
            dropPickerDeferral()
            NS.MaybeShowSkinPicker()
        end, NS.State and NS.State.rejectedEvents)
        NS.Debug("Skin", "picker held: in combat")
        return nil
    end
    -- Timed (NS.TimeOpen): a [TIMING] "Skin picker" line in `/at debug`, an open.
    local frame, why
    NS.TimeOpen("Skin picker", "open", function() frame, why = O.SkinPicker(NS.SkinPickerSpec()) end)
    return frame, why
end

-- ── the one-time skin notice (LibKa0s OptionsSkinPicker minor 9, SG-L3) ────────────────────────
-- A release that wants every account to learn skins exist raises lib.SKIN_NOTICE_VERSION. The first
-- addon to ask in a session claims the notice and shows the picker; every other addon records the
-- version and stays quiet. The record is `db.global.skinNotice`, a number: account-wide, so a profile
-- switch never shows it twice. In combat nothing is claimed; it asks again on PLAYER_REGEN_ENABLED,
-- through one tracked bus target (noticeTarget) that a stand-down drops, the picker's own shape.

local function noticeGlobal()
    local d = NS.db or (NS.addon and NS.addon.db)
    return d and d.global or nil
end

local noticeStore = {
    get = function() local g = noticeGlobal(); return g and g.skinNotice or nil end,
    set = function(v) local g = noticeGlobal(); if g then g.skinNotice = v end end,
}

function NS.MaybeShowSkinNotice()
    local O = options()
    if not (O and type(O.SkinNotice) == "function" and noticeGlobal()) then return nil, "unavailable" end
    if NS.IsStoodDown and NS.IsStoodDown() then
        -- A stood-down addon shows nothing, but a seen record still silences the rest (SG-L3).
        O.SkinNotice(nil, noticeStore, true)
        return nil, "standdown"
    end
    local spec = NS.SkinPickerSpec()
    local frame, why = O.SkinNotice(spec, noticeStore)
    if why == "combat" and not noticeTarget and NS.NewBusTarget then
        local target = NS.NewBusTarget()
        noticeTarget = target
        NS.SafeRegisterEvent(target, "PLAYER_REGEN_ENABLED", function()
            -- A dropped target (a stand-down, a hide) is no longer the one waiting: it does nothing.
            if noticeTarget ~= target then return end
            target:UnregisterAllEvents()
            noticeTarget = nil
            NS.MaybeShowSkinNotice()
        end, NS.State and NS.State.rejectedEvents)
        NS.Debug("Skin", "notice held: in combat")
    end
    return frame, why
end

local pickerFirstRun = NS.MaybeShowSkinPicker
function NS.MaybeShowSkinPicker()
    local frame, why = NS.MaybeShowSkinNotice()
    if frame or why == "queued" then return frame, why end
    return pickerFirstRun()
end

--- `/at skin`: the picker on demand. The dispatcher refuses it while the addon is disabled (`skin`
--- is not a live verb); the library prints its own lines (combat on every call, queued,
--- unavailable); without LibKa0s the Options stub answers nil, "absent" and this says so.
function NS.RunSkinVerb()
    local O = options()
    local win, why
    if O and type(O.SkinVerb) == "function" then
        win, why = O.SkinVerb(NS.SkinPickerSpec())
    else
        why = "absent"
    end
    if win == nil and why == "absent" and NS.Print and NS.L then
        NS.Print(NS.L["%s is unavailable: the LibKa0s library did not load."]:format("/at skin"))
    end
    return win, why
end

-- ── the degraded arm ─────────────────────────────────────────────────────────────────────────

if not Skin then
    local function noop() end
    local S = { owner = addonName, apiVersion = 3, FROM_SKIN = "@skin" }
    -- Every vocabulary name answers, as a no-op that never raises: this addon draws no window
    -- chrome of its own, so there is no pre-library look a primitive would have to repeat. The
    -- list is LibKa0s-Skin-1.0's VOCAB; tests/test_surface_parity.lua holds this table to the live
    -- facade key for key.
    for _, name in ipairs({
        "Shell", "Panel", "Inset", "FadeRegions", "FadeNineSlice", "Button", "WhiteButtonLabel",
        "StateButtonLabel", "EditBox", "Checkbox", "Dropdown", "ScrollBar", "Tab", "SetTabSelection",
        "CloseButton", "PageButton", "SquareIcon", "SortHeaderBar", "Font", "White", "ApplyBarFill",
        "GetAccentColor", "GetPanelColor", "GetFont",
        "TitleBar", "Divider", "Footer", "Card", "Slider", "NavItem", "Drawer", "ListRow", "MenuFrame",
        "Tooltip", "Strip", "Cover", "Text", "ChartStyle", "BarStyle", "IconBorder", "GlowColor",
        "BarTexture", "Mark",
        -- LibKa0s v1.85.0: nil is each getter's degraded answer. The three colors answer nothing,
        -- so the stored color draws; HudShadow's nil is "the stored fontShadow stands". BarGloss
        -- (the re-cut's) draws nothing: no skin, no gloss.
        "HudTextColor", "HudLabelColor", "BarFillColor", "HudShadow", "BarGloss",
        -- The last cut's hover art: this addon draws none, and no skin means no tint.
        "HoverArt",
        -- Round 5's header placement (Skin minor 16): Band answers nil (no skin, no band frame to
        -- anchor to) and Header places nothing. This addon draws no header of its own.
        "Band", "Header",
    }) do S[name] = noop end

    -- No skin to read: every token answers nil ("leave the host's"), so a value resolved against
    -- one is the host's own, the look this addon drew before skins.
    S.Token = function() return nil end
    S.Color = function() return nil end
    -- Skin minor 19 (LibKa0s v1.129.0): a token the skin leaves alone escapes to the text alone.
    S.Escape = function(_, text) return tostring(text) end
    S.Resolve = function(_, value)
        if value == S.FROM_SKIN then return nil end
        return value
    end
    -- The two LibKa0s v1.82.0 sizers (SkinPaintExtras minor 7) answer a real value, never nil,
    -- which SetFont would refuse: a picked flag as stored, else the HUD's old default OUTLINE
    -- ("From skin" with no skin to read); a stored size above 0 as is, else 12.
    S.FontFlags = function(value)
        if type(value) == "string" and value ~= S.FROM_SKIN then return value end
        return "OUTLINE"
    end
    S.HudFontSize = function(size)
        local n = tonumber(size)
        return (n and n > 0) and n or 12
    end
    -- LibKa0s v1.85.0 (SkinPaintExtras minor 9): a string a caller concatenates, so never nil. The
    -- same markup in the art's own color, there being no tint to read.
    S.MarkText = function(path, size)
        size = size or 14
        return ("|T%s:%d:%d|t"):format(path, size, size)
    end
    -- The re-cut v1.85.0 (SkinPaintExtras minor 14): the one member that must draw, or the value
    -- text has no face. Both shadow arms are written, so turning the row off clears it. Size and
    -- flags go through the two sizers above, so "@skin" never reaches SetFont.
    S.HudFont = function(fs, opts)
        opts = type(opts) == "table" and opts or {}
        local face = opts.face
        if type(face) ~= "string" or face == "" then face = STANDARD_TEXT_FONT end
        if type(face) ~= "string" then return nil end
        fs:SetFont(face, S.HudFontSize(opts.size), S.FontFlags(opts.flags))
        local on = opts.shadow and true or false
        fs:SetShadowColor(0, 0, 0, on and 1 or 0)
        fs:SetShadowOffset(on and 1 or 0, on and -1 or 0)
    end
    -- SkinPaintExtras minor 16: no skin to state a border, so the stored three stand.
    S.BarBorder = function(style, show, size) return style, show, size end
    S.OnLooksChanged = function(fn) return fn end   -- the skin never changes without the library
    S.IsEnabled = function() return false end
    S.GetStyle = function() return "ka0s:" .. DEFAULT end

    NS.Skin = S
    function NS.ApplySkinChoice() return false, false end
    function NS.ApplySkinIgnore() return false, false end
    function NS.ApplySkinOverride() return false end
    function NS.ApplySkinOutline() return false end
    -- Nothing to paint an AceGUI row with: stock AceGUI, as the client draws it.
    function NS.SkinPaintAce() return false end
    function NS.SkinPaintAceTree() return 0 end
    return
end

-- ── the live seam ────────────────────────────────────────────────────────────────────────────

NS.Skin = Skin:For(addonName)
Skin:RegisterOwner(addonName, {
    label = NS.Constants and NS.Constants.BRAND or addonName,
    get = NS.SkinChoice,
    set = NS.WriteSkinChoice,
    -- This addon's bars under Ka0s Default, which are not that skin's `bar.fill`, `bar.bg` or
    -- `bar.border`; every other skin answers the library token (FS-T1, core/Data.lua).
    tokens = {
        ["at.barFill"]   = { default = { 0.4, 0.7, 1.0, 0.8 }, follow = "bar.fill" },
        ["at.barBg"]     = { default = { 0.2, 0.2, 0.2, 0.8 }, follow = "bar.bg" },
        ["at.barBorder"] = { default = { 0.5, 0.5, 0.5, 1.0 }, follow = "bar.border" },
    },
})

-- The HUD follows a skin switch, an override and an exception change: the library fires
-- OnLooksChanged after each, and the bars repaint through the one appearance path every other
-- restyle takes (modules/Display.lua resolves the media again, core/Data.lua). Only the gloss on a
-- bar's fill is a recorded paint, so nothing else would repaint them. A stood-down addon's bus
-- reaches nobody.
NS.Skin.OnLooksChanged(function()
    if NS.bus and NS.MSG then NS.bus:SendMessage(NS.MSG.APPEARANCE) end
end)

-- The AceGUI rows (SkinAce.lua). NS.AceGUI is normally the Options instance's owner proxy, which
-- paints on Create already; PaintAce for the same owner repaints in place, so a host call after it
-- is harmless, and it is what paints a widget acquired any other way (AceConfigDialog's, on the
-- Profiles page). Each guards on the member, so a copy whose SkinAce secondary did not attach
-- paints nothing.
function NS.SkinPaintAce(widget)
    if type(Skin.PaintAce) ~= "function" then return false end
    return Skin:PaintAce(addonName, widget)
end

function NS.SkinPaintAceTree(container)
    if type(Skin.PaintAceTree) ~= "function" then return 0 end
    return Skin:PaintAceTree(addonName, container)
end

-- The one line a reload request earns on the path that has no popup of its own (a profile event
-- or a `/at set` leaving an EllesmereUI that painted this session). The Skin tab raises the
-- library's popup for its own picks.
local RELOAD_LINE = "Reload your interface (/reload) to finish changing the skin."

function NS.ApplySkinIgnore(panel, fonts)
    if type(Skin.SetIgnore) ~= "function" then return false, false end
    if panel == nil and fonts == nil then panel, fonts = storedIgnore() end
    local changed, reload = Skin:SetIgnore(addonName, panel, fonts)
    if reload and NS.Print then NS.Print(RELOAD_LINE) end
    return changed, reload
end

--- No argument applies the stored overrides; a nil half keeps that half, false or "" clears it
--- (the skin's own). A copy without SetOverride (a Skin major before minor 6) moves nothing.
function NS.ApplySkinOverride(font, texture)
    if type(Skin.SetOverride) ~= "function" then return false end
    if font == nil and texture == nil then font, texture = NS.SkinOverride() end
    return Skin:SetOverride(addonName, font, texture)
end

--- The applied Font outline: Skin:SetOutline, live. No argument applies the stored mode; the
--- library reads an unknown mode as its default, "hud". A copy without SetOutline (a Skin major before minor 9)
--- moves nothing.
function NS.ApplySkinOutline(mode)
    if type(Skin.SetOutline) ~= "function" then return false end
    if mode == nil then mode = stored(OUTLINE_PATH) end
    return Skin:SetOutline(addonName, mode)
end

--- No argument applies the stored pair AND the stored exceptions, overrides and Font outline
--- (addon:OnInitialize, the profile events); a nil half keeps that half and leaves the rest alone
--- (each Skin tab row).
function NS.ApplySkinChoice(source, skin)
    local whole = source == nil and skin == nil
    if whole then source, skin = NS.SkinChoice() end
    local changed, reload = Skin:SetChoice(addonName, source, skin)
    if reload and NS.Print then NS.Print(RELOAD_LINE) end
    if whole then
        NS.ApplySkinIgnore()
        NS.ApplySkinOverride()
        NS.ApplySkinOutline()
    end
    return changed, reload
end
