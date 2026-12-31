-- AbsorbTracker: settings/Appearance.lua
--
-- The one per-unit appearance page. It replaces the three that used to stand beside each other --
-- settings/Bar.lua, settings/Border.lua and settings/Font.lua -- and the reason is the Unit picker,
-- not the row count: each of those pages carried its OWN copy of it, `ctx.unit` is per-panel state,
-- and so styling the target bar meant picking "Target" three times. options-ui-§14 says the picker
-- belongs in the page banner and that there must be exactly ONE of it; one banner over one page is
-- the shape that rule describes.
--
-- The page draws (settings/UnitPanel.lua does the drawing):
--
--     [ Unit v ] [x] Enable this unit [x] Link to Player [ Copy from Player ]
--                                     ^ the band (chrome), options-ui-§14: ONE row, four cells;
--                                       the last two are target / focus only, empty for player
--     ------------------------------------------
--     [ Size and position ][ Bar ][ Text ]                   <- the tab strip (chrome), options-ui-§13
--
--     Size and position
--            -- Size --
--            [Bar width (px)]         [Bar height (px)]
--            -- Position --
--            [X offset]               [Y offset]
--            [Reset unit position]     <- H.PositionBlock's resetText
--            -- Attach --
--            [Attach to frame]        [Pick a frame]   <- AT-6; the button is the row's pairWith
--            [Frame anchor point]     [Bar anchor point]
--            -- Layer --
--            [Frame strata]            <- AT-9, the one row of its subsection (options-ui-§16)
--     Bar    -- Fill --
--            [Bar texture]            [Bar opacity]
--            [Bar color]              [Use class color]
--            [Use the skin's texture] [Use the skin's color]
--            [Fill direction]          <- AT-4, BarGroup's `extra`
--            [Bar maximum]            [Custom maximum | Share of max health (%)]
--                                      <- AT-15, the last of the `extra`; the value row is the
--                                         mode's own, shown only under it (options-ui-§22)
--            -- Background --
--            [Background texture]
--            [Background color]       [Use class color]
--            [Use the skin's color]
--            -- Border --
--            [Border style]           [Border thickness (px)]
--            [Border color]           [Use class color]
--            [Use the skin's border]  [Use the skin's color]
--            [Border offset (px)]      <- AT-3, the last of BorderGroup's `extra`
--     Text   -- Font --
--            [Font]                   [Font size]
--            [Font color]             [Use class color]
--            [Font flags]             [Font shadow]
--            [Use the skin's font]    [Use the skin's color]
--            [Use the skin's shadow]
--            -- Placement --           <- AT-2, the addon's own rows after the font block
--            [Text position]
--            [Text X offset (px)]     [Text Y offset (px)]
--
-- FOLLOWING THE SKIN (skinning-§6). Each composer takes `fromSkin = true` and appends its
-- "Use the skin's ..." companion on a line of its own, default ON (defaults/Profile.lua). While a
-- companion is on, the picker it governs is disabled and shows the skin's value; the stored pick
-- waits for the player to turn it off. Two rows the composers do not govern follow it too, by the
-- composer's own two fields (`disabledIf`, `skinValue`): the background texture under the bar
-- texture's companion (the skin has no background-texture token, DECISIONS D3). `fromSkin = "bar"`
-- on the border puts the thickness under the border's companion the same way.
--
-- THE COLORS AND THE SHADOW FOLLOW IT TOO, by a bool row of their own in each block's `extra`
-- (colorFromSkin below; the owner's ruling of 2026-11-01). Those swatches keep no `disabledIf`
-- (options-ui-§17): each stays live and keeps its stored value for when the companion goes off. A
-- class color comes first and has no companion.
--
-- THE BLOCKS ARE COMPOSED, NOT TYPED OUT (options-ui-§16). H.BarGroup, H.BorderGroup and
-- H.FontGroup emit the canonical block from one declaration each, and H.ColorPair emits the
-- Background subsection's swatch and its companion. A hand-written copy of any of them is anti-pattern #73:
-- the composer is what makes the order, the labels, the ranges and the class-color companion
-- identical in nine addons without nine people agreeing to be careful.
--
-- NOTHING STORED MOVED. `keys` and `defaults` carry this addon's own paths and starting values into
-- the composer, so `units.<unit>.border` is still `border` (not `borderStyle`) and
-- `useClassColorText` is still `useClassColorText` (not `useClassColorFont`). What changed is what
-- is DECLARED and how it is laid out -- labels, tooltips, ranges and line breaks.
--
-- WHAT THE COMPOSERS ADDED. `fontShadow` is a new stored key: the canonical font block has six rows
-- and this addon had five. It is honored in modules/Display.lua's appearance pass, beside SetFont,
-- because a setting that is declared and not honored is worse than one that is absent.
--
-- WHAT WENT. `barTexture` carried `solo = true` purely to keep the Bar tab's pairs from splitting
-- across lines -- a parity count done by hand, which any added row would have broken silently. The
-- composer's `startsLine` does that job properly and by construction, so the flag is gone. So are
-- this file's private `fontFlagOptions` / `fontFlagSorting` tables: the flag set is H.FONT_FLAGS
-- now, which is the whole point of having one.
--
-- ONE TAB PER STYLED SURFACE, AND ONE FOR SIZE AND PLACE (item 020, ABS-L03, L04, L-new2; XC-19;
-- settings rework 2026-12-09 D1). The bar's paint is one surface, so it is one tab, Bar, with a
-- subsection heading per part of it -- Fill (the composed bar block), Background, Border -- in
-- options-ui-§16's "One tab per styled surface" order. Where the bar sits and how big it is are a
-- different subject, so they lead on their own tab, Size and position, with Size then Position:
-- options-ui-§16's "Size and position" shape, verbatim. Position stays directly under Size, as
-- the owner's ATF-03 ask put it. A drag strip's settings mark lands on that first tab, on the size
-- and place the player was just changing. Size and Position are the two subjects the tab label
-- joins with "and", named as the label names them and in its order: the two-subject case
-- options-ui-§7 allows, so neither restates the tab (standard v2.129.0 settled the §7/§16 clash
-- this rework logged upstream, gap G-06).
--
-- THE BACKGROUND SUBSECTION IS NOT A BAR GROUP, and options-ui-§16 says so: a group over a background
-- takes the swatch and its companion and nothing else. Its texture row survives because this addon's
-- backdrop genuinely HAS a fill texture (modules/Display.lua sets `backdropInfo.bgFile` from it) --
-- it is a control wired to something, not a texture picker invented to fill a heading out.
--
-- TAB ORDER IS DECLARATION ORDER; SUBSECTION ORDER IS `order`. H.RenderTabbedSchema partitions a
-- page's rows by `group` in the order the rows were registered, so the array below IS the strip.
-- (The per-unit enables, stamped here as the skipRender `Unit` group by settings/General.lua,
-- register first, and `untabbedSkipRender` keeps them off the strip, as it keeps `Link`.)
-- Inside a group SchemaForPage sorts by `order`, so each subsection takes its own run (Size
-- 10-20 and Position 50+ on Size and position; Fill 100+, Background 200+, Border 300+ on Bar) and
-- the runs cannot interleave -- an interleaved subsection prints its heading twice.
-- tests/test_schema.lua pins the runs.
--
-- Size and position leads because dimensions and place are what a player opens this page for;
-- Fill, Background and Border follow front to back; Text is last because it is set once. The three
-- colored surfaces plus Text all run the SAME two lines -- `[<surface> color] [Use class color]` --
-- so a reader who has learned one has learned four, and the headings tell the three "Use class
-- color" rows on Bar apart.
--
-- Every row is generated once per unit in NS.Units.LIST: the path is prefixed with `units.<unit>.`
-- and tagged `unit = unit`, so Helpers.RenderUnitPanel can filter the page to the selected unit
-- (settings/Schema.lua: SchemaForPage). The `default =` values come from NS.unitDefaults so all
-- three units share one canonical default.

local _, NS = ...

local unitDefaults = NS.unitDefaults

local H = NS.Helpers

local PAGE = "appearance"

-- The Frame strata row's choices (AT-9): LAYERS.STRATA_CHOICES, lowest first, each with its label.
local STRATA_CHOICES = NS.Constants.LAYERS.STRATA_CHOICES
local STRATA_TEXT = { BACKGROUND = "Background", LOW = "Low", MEDIUM = "Medium", HIGH = "High" }
local STRATA_VALUES = {}
for i, s in ipairs(STRATA_CHOICES) do STRATA_VALUES[i] = { value = s, text = STRATA_TEXT[s] } end

-- The Fill direction row's choices (AT-4): where the fill starts, as the player sees it.
local FILL_DIRECTION_VALUES = {
    { value = "LTR", text = "Left to right" },
    { value = "RTL", text = "Right to left" },
}

-- The Bar maximum row's choices (AT-15, issue #15), in C.BAR_MAX_MODES order.
local BAR_MAX_TEXT = {
    health = "Max health", custom = "Custom value", percent = "Percentage of max health",
}
local BAR_MAX_VALUES = {}
for i, v in ipairs(NS.Constants.BAR_MAX_MODES) do BAR_MAX_VALUES[i] = { value = v, text = BAR_MAX_TEXT[v] } end

--- The Bar maximum rows (AT-15, issue #15): the mode dropdown, then each value mode's own row,
--- shown only while the dropdown picks it (options-ui-§22: a mode's rows are hidden, not grayed,
--- under another mode). Max health has no value row, so under it the dropdown stands alone.
local function barMaxRows(p, unit)
    local C = NS.Constants
    local modePath = p .. "barMaxMode"
    return {
        {
            path       = modePath,
            unit       = unit,
            type       = "string",
            label      = "Bar maximum",
            desc       = "What a full bar means. Max health fills the bar when the absorb equals "
                .. "this unit's max health. Custom value fills it at a number you set, so a small "
                .. "shield can read as a full bar. Percentage of max health fills it at that share "
                .. "of max health; while the game hides max health (restricted content on Retail), "
                .. "the bar uses max health. A larger absorb pins the bar full. Default: Max health.",
            default    = unitDefaults.barMaxMode,
            values     = BAR_MAX_VALUES,
            startsLine = true,
        },
        {
            path      = p .. "barMaxValue",
            unit      = unit,
            type      = "number",
            label     = "Custom maximum",
            desc      = "The absorb amount that fills this bar. Type the number in the box for "
                .. "an exact value. Default: 100000.",
            default   = unitDefaults.barMaxValue,
            min = C.MIN_BAR_MAX_VALUE, max = C.MAX_BAR_MAX_VALUE, step = 1, fmt = "%d",
            shownWhen = { path = modePath, equals = "custom" },
        },
        {
            path      = p .. "barMaxPercent",
            unit      = unit,
            type      = "number",
            label     = "Share of max health (%)",
            desc      = "The share of this unit's max health that fills the bar. While the game "
                .. "hides max health (restricted content on Retail), the bar uses max health. Default: 50%.",
            default   = unitDefaults.barMaxPercent,
            min = C.MIN_BAR_MAX_PERCENT, max = C.MAX_BAR_MAX_PERCENT, step = 1, fmt = "%d%%",
            shownWhen = { path = modePath, equals = "percent" },
        },
    }
end

-- The Text position row's choices (AT-2), in C.TEXT_POSITIONS order, as the player reads them.
local TEXT_POSITION_TEXT = {
    INSIDE_LEFT = "Inside, left", INSIDE_CENTER = "Inside, center", INSIDE_RIGHT = "Inside, right",
    OUTSIDE_LEFT = "Outside, left", OUTSIDE_RIGHT = "Outside, right",
    ABOVE = "Above the bar", BELOW = "Below the bar", HIDDEN = "Hidden",
}
local TEXT_POSITION_VALUES = {}
for i, v in ipairs(NS.Constants.TEXT_POSITIONS) do
    TEXT_POSITION_VALUES[i] = { value = v, text = TEXT_POSITION_TEXT[v] }
end

--- One of the value text's two offset rows (AT-2): whole pixels in the C.MIN_TEXT_OFFSET ..
--- C.MAX_TEXT_OFFSET range, on Text > Placement, the first of the pair opening its line. Grayed while Text position is
--- Hidden, the one choice that draws no text to move (options-ui-§22: disabledIf, not hidden).
local function textOffsetRow(p, unit, key, order, label, desc)
    return {
        path       = p .. key,
        page       = PAGE,
        unit       = unit,
        group      = "Text",
        subgroup   = "Placement",
        order      = order,
        type       = "number",
        label      = label,
        desc       = desc .. " Not read while Text position is Hidden.",
        default    = unitDefaults[key],
        min = NS.Constants.MIN_TEXT_OFFSET, max = NS.Constants.MAX_TEXT_OFFSET,
        step = 1, fmt = "%d px",
        startsLine = key == "textOffsetX" or nil,
        disabledIf = function() return NS.GetTextPosition(unit) == "HIDDEN" end,
    }
end

-- The page's ctx, kept by `build` below, so NS.OpenUnitSettings can pick the unit it shows. Nil on
-- a build with no Settings API or no Options library, where `build` never runs.
local pageCtx

--- Open the Appearance page on one bar's unit (AF-STRIP-AT): what a drag strip's settings mark
--- opens, so the gear over the Target bar lands on Target's settings, not on the landing page.
--- The open goes first, through NS.OpenOptionsPanel and so through the library's combat refusal;
--- only an open that was not refused moves the page's Unit picker. The move is the picker's own:
--- `ctx.unit`, then a structural refresh, which re-renders a page on screen now and marks a hidden
--- one dirty for its next show. Nothing is written to the profile.
function NS.OpenUnitSettings(unit)
    local opened = NS.OpenOptionsPanel(PAGE)
    if opened == false then return false end
    if pageCtx and unit and pageCtx.unit ~= unit then
        pageCtx.unit = unit
        if H.RefreshPanel then H.RefreshPanel(pageCtx, true) end
    end
    return opened
end

-- NO `disabledIf` ON ANY COLOR ROW, and that is a reversal worth stating.
--
-- Each of these four swatches used to gray itself out while its "Use class color" partner was on,
-- and each toggle's own desc advertised that it would. The argument was that a control the code is
-- not currently reading should say so. What it cost is the ordinary order of operations: setting a
-- color BEFORE deciding you want the class one is normal, and a grayed swatch makes that a
-- two-visit job -- turn the toggle off, set the color, turn the toggle back on.
--
-- The half of the old argument that survives is that the row IS unread under the other mode, and
-- that is what the tooltip says now instead of graying the widget. The alpha channel was always live
-- (core/Data.lua's color getters take the class RGB and keep the swatch's `a`), so the swatch was
-- never fully dead even under the old design -- which is the clearest evidence the graying was
-- overstating the case. The composers carry that sentence for us now (H.CLASS_COLOR_NOTE), and
-- options-ui-§17 forbids `disabledIf` on a color row outright. `disabledIf` itself is untouched, and
-- is a LibKa0s-Options-1.0 feature this addon simply no longer asks for; tests/test_widgets.lua
-- still pins it against a synthetic row.

-- WHICH CLASS, declared rather than inferred (options-ui-§17). All four surfaces on this page paint
-- one tracked unit's bar, so all four resolve to THAT unit's class -- not the player's, which is
-- what all four did before this pass. The path prefix is not what decides it and could not be: a
-- control stored under `units.<unit>.` that drew the player's own spells would be player-scoped.
-- This declaration is what an audit reads, and core/Data.lua's getters pass the same unit token.
local function classColorFor(unit)
    return { source = "unit", unit = unit }
end

-- The composers return plain arrays of ordinary schema rows and stamp nothing of ours on them.
-- `unit` is this addon's own field -- settings/Schema.lua's SchemaForPage filters the page on it --
-- so it is added here, once, rather than wished for upstream.
local function appendBlock(rows, unit, block)
    for _, row in ipairs(block) do
        row.unit = unit
        rows[#rows + 1] = row
    end
end

--- Put `row` under the composer companion at `companion`, as the composer governs its own picker:
--- disabled while the companion is on, showing the skin's `token` meanwhile. The stored value is
--- untouched; core/Data.lua draws the token while the companion is on.
local function followsSkin(row, companion, token)
    row.disabledIf = companion
    row.skinValue = function()
        if NS.GetSetting(companion) ~= true then return nil end
        local S = NS.Skin
        return S and type(S.Resolve) == "function" and S.Resolve(token, nil, true) or nil
    end
    return row
end

--- The companion of a swatch or a shadow row, for a block's `extra`.
local function fromSkinRow(path, unitName, label, desc, default)
    if default == nil then default = true end
    return {
        path = path, unit = unitName, type = "bool", label = label, default = default,
        desc = ("%s Default: %s."):format(desc, default and "on" or "off"),
    }
end

--- A swatch's companion: `what` is the surface it paints, `governs` the swatch's label. It names the
--- class color box because that one wins (core/Data.lua reads it first; options-ui-§32, D-8 of the
--- settings review of 2026-12-30).
local function colorFromSkin(path, unitName, what, governs, default)
    return fromSkinRow(path, unitName, "Use the skin's color",
        ("Draw the %s in the skin's color. %s is not read while this is on. Use class color wins over it.")
            :format(what, governs), default)
end

-- ── Size and position > Position (ATF-03) ───────────────────────────────────────
--
-- The owner's ask of 2026-11-23: "Add "psoition" settings in appearance > bar just below size sub
-- section - allows faine control of every bar". H.PositionBlock (OptionsCompose minor 15) composes
-- the canonical block: [X offset] [Y offset], then the reset button from its afterSubgroup hook.
-- The settings rework of 2026-12-09 (D1) moved Size and Position together onto their own first tab;
-- Position still sits directly under Size, and the hook follows, keyed by the subgroup name.
--
-- THE ROWS ARE THE BAR'S POSITION TABLE, NOT TWO LEAVES OF IT. A drag stores
-- `units.<unit>.position = { point, relPoint, x, y }` (modules/Bar.lua), and nil means the stacked
-- default (modules/Display.lua NS.DefaultPosition), plus `relativeTo` while the bar is attached to
-- another frame (AT-6, the Attach rows below). Two plain number leaves would read 0 for a bar
-- that has never moved and store `{ x = 40 }` with no anchor on the first write. So each row keeps
-- its path, for `/at get` and `/at set`, and carries its own get and set: get answers the stored
-- offset or the stacked default's, set writes the whole table, keeping the anchor and the other
-- axis where the bar is. The offsets are relative to the bar's own anchor, the screen's center
-- until a drag stores another; there is no anchor row, which would move the bar on every pick.
--
-- THE DEFAULT IS THE STACK. Each row's `default` is its axis of the bar's stacked default, read
-- when asked (the step follows the player bar's height), and a write that lands the bar exactly
-- there, on the screen's center, clears the position instead of storing it (never for an attached
-- bar, whose offsets are relative to its frame): so a reset leaves the
-- bar following the stack, as a bar never moved does. The page's Defaults and the block's Reset
-- position clear the whole position themselves as well (settings/UnitPanel.lua). `alwaysPerUnit`,
-- because a position is never part of the link to the player (core/Units.lua).

--- Where `unit`'s bar is anchored now: the stored position, or the stacked default.
local function currentPosition(unit)
    local pos = NS.Units.Position(unit)
    if type(pos) == "table" then
        return pos.point or "CENTER", pos.relPoint or pos.point or "CENTER", pos.x or 0, pos.y or 0
    end
    return NS.DefaultPosition(unit)
end

--- Store `unit`'s position, keeping the frame it is attached to. A bar on the screen at its stacked
--- default (the screen's center, the stack's offsets) stores none, so it follows the stack.
local function storePosition(unit, point, relPoint, x, y)
    local attached = NS.Attach.Target(unit)
    if not attached and point == "CENTER" and relPoint == "CENTER" then
        local _, _, sx, sy = NS.DefaultPosition(unit)
        if x == sx and y == sy then
            NS.Units.SetPosition(unit, nil)
            return
        end
    end
    NS.Units.SetPosition(unit, { point = point, relPoint = relPoint, x = x, y = y, relativeTo = attached })
end

--- A position row's onChange: one move per act. Inside a bracket (a drop, a reset, the Defaults
--- walk) the act's owner re-anchors once at its end, or a drop that is already in place needs none.
local function positionChanged()
    local S = NS.SchemaRuntime
    if S and S.InBulk and S.InBulk() then return end
    NS.bus:SendMessage(NS.MSG.POSITION)
end

--- The two rows of `unit`'s Position block, and the hook that draws its Reset unit position button.
local function positionBlock(unit, p)
    local rows, hook = H.PositionBlock({
        prefix   = p,
        page     = PAGE,
        group    = "Size and position",
        order    = 50,
        keys     = { x = "position.x", y = "position.y" },
        tooltips = {
            x = "How far this bar sits right of its anchor, in pixels (left is negative). The anchor "
                .. "is the screen's center until the bar is dragged, or the frame it is attached to "
                .. "(Attach, below). Dragging the bar sets it too.",
            y = "How far this bar sits above its anchor, in pixels (below is negative). The anchor "
                .. "is the screen's center until the bar is dragged, or the frame it is attached to "
                .. "(Attach, below). Dragging the bar sets it too.",
        },
        onReset      = function() NS.Helpers.ResetUnitPosition(unit) end,
        -- The picker's noun with no article (options-ui-§21, Acts on an instance), so it does not
        -- read the same as Master controls' addon-wide Reset position (settings rework
        -- 2026-12-09). The tooltip names the stack with the band picker's labels, the casing
        -- Master controls' resetPositionTooltip uses too (amendment 3).
        resetText    = "Reset unit position",
        resetTooltip = "Put this bar back in the default stack: the Player bar at the screen's "
            .. "center, Target above it, Focus above that. An attached bar is detached.",
    })
    local function stacked(axis)
        local _, _, x, y = NS.DefaultPosition(unit)
        if axis == "x" then return x end
        return y
    end
    for _, row in ipairs(rows) do
        local axis = row.path:match("%.position%.(%a)$")
        row.unit, row.alwaysPerUnit, row.default = unit, true, nil
        setmetatable(row, { __index = function(_, key)
            if key == "default" then return stacked(axis) end
        end })
        -- Live while the slider drags (OptionsWidgets' throttled commit), so the bar follows it.
        row.commitOn = "change"
        row.get = function()
            local _, _, x, y = currentPosition(unit)
            if axis == "x" then return x end
            return y
        end
        row.set = function(value)
            local point, relPoint, x, y = currentPosition(unit)
            if axis == "x" then x = value else y = value end
            storePosition(unit, point, relPoint, x, y)
        end
        row.onChange = positionChanged
    end
    return rows, hook
end

-- ── Size and position > Attach (AT-6, issue #6) ─────────────────────────────────
--
-- The owner's ruling: a bar can sit on another frame (a unit frame, say), picked with LibKa0s'
-- frame picker, with both anchor points and the offsets above. The rows are the position table's
-- other three leaves, carried like X and Y: each keeps its path for `/at get` and `/at set` and has
-- its own get and set, so a bar that has never moved reads its stacked default.
--
--   * Attach to frame (`position.relativeTo`): a frame's global name, empty for the screen. Its set
--     is modules/Attach.lua's SetTarget, which keeps the bar where it is on the screen by working
--     the offsets out again against the new anchor. Refused in combat, and refused for this
--     addon's own frames (so two bars cannot attach to each other). "Pick a frame" sits beside it
--     (the flow engine's pairWith seam, settings/UnitPanel.lua) and runs the library's picker.
--   * Frame anchor point (`position.relPoint`) and Bar anchor point (`position.point`): the nine
--     points (LibKa0s ANCHOR_POINTS, labeled by ANCHOR_POINT_LABELS). A change keeps the offsets, so
--     the bar moves to the new point. Live for a bar on the screen too, whose anchor they always
--     were: there a drag picks them as it always did.
--
-- Orders 70+, after Position's 50 and 60 and before Layer's 80. `alwaysPerUnit`: never part of the link.

local POINT_LABELS = NS.Widgets.ANCHOR_POINT_LABELS or {}
local POINT_VALUES = {}
for i, point in ipairs(NS.Attach.POINTS) do
    POINT_VALUES[i] = { value = point, text = POINT_LABELS[point] or point }
end

--- One of the two anchor-point rows: `key` is "relPoint" (the frame's) or "point" (the bar's).
local function anchorPointRow(unit, p, key, order, label, desc)
    return {
        path = p .. "position." .. key, page = PAGE, unit = unit, alwaysPerUnit = true,
        group = "Size and position", subgroup = "Attach", order = order,
        type = "string", label = label, desc = desc, default = "CENTER", values = POINT_VALUES,
        startsLine = key == "relPoint" or nil,
        validate = function(v)
            if NS.Attach.IsPoint(v) then return true end
            return false, "Use one of the nine points, such as TOPLEFT or CENTER."
        end,
        get = function()
            local point, relPoint = currentPosition(unit)
            if key == "point" then return point end
            return relPoint
        end,
        set = function(v)
            local point, relPoint, x, y = currentPosition(unit)
            if key == "point" then point = v else relPoint = v end
            storePosition(unit, point, relPoint, x, y)
        end,
        onChange = positionChanged,
    }
end

--- The Attach subsection's three rows for `unit`.
local function attachRows(unit, p)
    return {
        {
            path = p .. "position.relativeTo", page = PAGE, unit = unit, alwaysPerUnit = true,
            group = "Size and position", subgroup = "Attach", order = 70, startsLine = true,
            type = "string", widget = "EditBox", dialogControl = "EditBox",
            maxLetters = NS.Attach.MAX_NAME, default = "",
            -- What unsaved text was typed for (LibKa0s's save box): this bar, on this profile. Without
            -- it the library takes the position table, which every move and every save replaces.
            draftKey = function() return NS.Units.Config(unit) end,
            label = "Attach to frame",
            desc = "The name of the frame this bar sits on, such as PlayerFrame, or use Pick a frame "
                .. "beside it. Empty puts the bar back on the screen. The bar stays where it is, and "
                .. "the offsets above become relative to the frame. A frame that is not loaded yet "
                .. "is used once it loads; until then the bar sits on the screen. /fstack shows "
                .. "frame names. Default: empty, the screen. Not in combat.",
            validate = function(v)
                if InCombatLockdown() then return false, "Can't attach a bar in combat." end
                return NS.Attach.ValidName(v)
            end,
            get = function() return NS.Attach.Target(unit) or "" end,
            set = function(v) NS.Attach.SetTarget(unit, v) end,
            -- The rebased offsets reach the X and Y sliders through the write's own panel refresh.
            onChange = positionChanged,
        },
        anchorPointRow(unit, p, "relPoint", 71, "Frame anchor point",
            "The point of the frame this bar is attached to (the screen, when it is not) that the "
                .. "bar is anchored to. The offsets above are measured from it. Default: Center."),
        anchorPointRow(unit, p, "point", 72, "Bar anchor point",
            "The point of this bar that sits on the frame anchor point, moved by the offsets "
                .. "above. Dragging a bar that is not attached sets both points too. Default: Center."),
    }
end

--- "Pick a frame", as Attach to frame's right half (the flow engine's pairWith seam,
--- options-ui-§6). A cell-filling button, so it takes the library's inset width.
local function pickButton(unit)
    return function(_, line)
        local btn = NS.AceGUI:Create("Button")
        if NS.SkinPaintAce then NS.SkinPaintAce(btn) end
        btn:SetText("Pick a frame")
        btn:SetRelativeWidth(H.BUTTON_PAIR_REL or 0.5)
        btn:SetCallback("OnClick", function() NS.Attach.Pick(unit) end)
        H.AttachTooltip(btn, "Pick a frame",
            "Close the settings, then left-click any named frame on screen to attach this bar to "
                .. "it. Right-click or Escape cancels. Not in combat.")
        line:AddChild(btn)
        return btn
    end
end

-- The page's paired widgets, keyed by row path: settings/UnitPanel.lua hands them to
-- RenderTabbedSchema, which draws the one for the picked unit's row.
NS.AttachPairWith = {}

-- Each unit's Reset unit position hook, keyed by unit: settings/UnitPanel.lua hands the picked unit's
-- to RenderTabbedSchema's `afterSubgroup`, so the button resets the bar the page is editing.
NS.PositionResetHooks = {}

local function addUnitRows(unit)
    local p = "units." .. unit .. "."
    -- Size and Layer come with the link, so a linked unit's Size and position tab leaves them out and
    -- draws its own Position and Attach alone, under the hint settings/UnitPanel.lua puts there (D-2
    -- of the settings review of 2026-12-30; options-ui-§22). Nil for the two sources, which have no link.
    local whenUnlinked = NS.Units.LinkSource(unit) and { path = p .. "mirror", equals = false } or nil
    -- The unit's own shipped defaults, for the two a heal-absorb bar ships differently (AT-8): its
    -- fill color and that color's skin companion, off. Every other default is every unit's.
    local own = NS.defaults.profile.units[unit] or unitDefaults
    local classColor = classColorFor(unit)

    -- ── Size and position > Size ──────────────────────────────────────────────
    --
    -- Declared FIRST, so Size and position is the strip's first tab (the strip is declaration
    -- order, OptionsTabbed), with Bar and Text after it.
    --
    -- Hand-written, and legitimately so: options-ui-§16 names three canonical blocks and a
    -- width/height pair is none of them, so there is no composer to reach for. The tooltips name
    -- the addon-wide multiplier (options-ui-§21, XC-11).
    local rows = {
        {
            path     = p .. "barWidth",
            page     = PAGE,
            unit     = unit,
            group    = "Size and position",
            subgroup = "Size",
            order    = 10,
            type    = "number",
            label   = "Bar width (px)",
            desc    = "Width of this bar, in pixels. Default: 200 px. "
                .. "Multiplied by Master scale on General > Master controls.",
            default = unitDefaults.barWidth,
            shownWhen = whenUnlinked,
            min = 50, max = 500, step = 1, fmt = "%d px",
        },
        {
            path     = p .. "barHeight",
            page     = PAGE,
            unit     = unit,
            group    = "Size and position",
            subgroup = "Size",
            order    = 20,
            type    = "number",
            label   = "Bar height (px)",
            desc    = "Height of this bar, in pixels. Default: 20 px. "
                .. "Multiplied by Master scale on General > Master controls.",
            default = unitDefaults.barHeight,
            shownWhen = whenUnlinked,
            min = 10, max = 100, step = 1, fmt = "%d px",
        },
    }

    local posRows, posHook = positionBlock(unit, p)
    for _, row in ipairs(posRows) do rows[#rows + 1] = row end
    NS.PositionResetHooks[unit] = posHook
    for _, row in ipairs(attachRows(unit, p)) do rows[#rows + 1] = row end
    NS.AttachPairWith[p .. "position.relativeTo"] = pickButton(unit)

    -- ── Size and position > Layer (AT-9, issue #9) ───────────────────────────
    --
    -- options-ui-§16's strata row: labeled Frame strata, frame-layering-§1's BACKGROUND to HIGH,
    -- and the library's one strata tooltip over the row's own values, with only a host sentence
    -- before it. On a Size and position tab it sits under Layer, which stays even with this one
    -- row (the standing exception to options-ui-§7's one-row merge). There is no Frame level row:
    -- the bars are toplevel peers, so their order inside a strata is the last one grabbed.
    -- Orders 80+, after Position's 50-60 and Attach's 70-72, so the four subsections stay runs.
    local strataTip = H.StrataTooltip and H.StrataTooltip(STRATA_CHOICES) or ""
    -- The link's own source (AT-8): a heal-absorb bar links to Player heal absorb, not to Player.
    local strataSource = NS.Units.LABEL[NS.Units.LinkSource(unit) or unit] or "Player"
    rows[#rows + 1] = {
        path     = p .. "strata",
        page     = PAGE,
        unit     = unit,
        group    = "Size and position",
        subgroup = "Layer",
        order    = 80,
        type    = "string",
        label   = "Frame strata",
        desc    = ("Each bar has its own; a bar linked to %s uses the %s bar's. Default: Medium."):format(
            strataSource, strataSource)
            .. (strataTip ~= "" and (" " .. strataTip) or ""),
        default = unitDefaults.strata,
        shownWhen = whenUnlinked,
        values  = STRATA_VALUES,
    }

    -- ── Bar > Fill ────────────────────────────────────────────────────────────
    --
    -- The canonical bar block: [Bar texture][Bar opacity] / [Bar color][Use class color]. Every leaf
    -- name the composer derives already IS this addon's stored path, so no `keys` is needed.
    --
    -- `barAlpha` is the PER-UNIT opacity and stays here. It is not Master opacity, which is the
    -- addon-wide row on the General page's Master controls tab (options-ui-§15 forbids conflating
    -- the two); NS.GetBarAlpha multiplies them.
    --
    -- ITS TOOLTIP IS OURS (compose minor 10, `tooltips`, ABS-L12). The canonical words describe the
    -- fill's opacity, but modules/Display.lua applies `barAlpha` through SetAlpha on the whole bar
    -- frame -- fill, background, border and text. The label stays canonical.
    -- The Fill direction (AT-4, issue #4) is the addon's own extra, appended after the
    -- composer's mandated rows (options-ui-§16: "a fill direction" is named there). It is not
    -- governed by Use the skin's texture: no skin states a direction. The Bar maximum (AT-15)
    -- follows it: what a full bar means is part of how the fill reads, so its rows are extras of
    -- the same block, after Fill direction.
    local fillExtra = {
        colorFromSkin(p .. "barColorFromSkin", unit, "fill", "Bar color",
            own.barColorFromSkin),
        {
            path    = p .. "fillDirection",
            unit    = unit,
            type    = "string",
            label   = "Fill direction",
            desc    = "Which edge the absorb fill grows from. Left to right starts at the "
                .. "bar's left edge; right to left starts at its right edge. Default: Left to right.",
            default = unitDefaults.fillDirection,
            values  = FILL_DIRECTION_VALUES,
        },
    }
    for _, row in ipairs(barMaxRows(p, unit)) do fillExtra[#fillExtra + 1] = row end
    appendBlock(rows, unit, H.BarGroup({
        prefix     = p,
        page       = PAGE,
        group      = "Bar",
        subgroup   = "Fill",
        order      = 100,
        classColor = classColor,
        fromSkin   = true,
        extra      = fillExtra,
        tooltips   = {
            barAlpha = "Opacity of this whole bar (fill, background, border, text). "
                .. "Multiplied by Master opacity on General > Master controls.",
            barTextureFromSkin = "Draw this bar's fill and background in the skin's texture. "
                .. "The two texture pickers are not read while this is on.",
        },
        defaults   = {
            barAlpha           = unitDefaults.barAlpha,
            barColor           = own.barColor,
            useClassColorBar   = unitDefaults.useClassColorBar,
            barTextureFromSkin = unitDefaults.barTextureFromSkin,
        },
    }))

    -- ── Bar > Background ──────────────────────────────────────────────────────
    --
    -- The texture is this addon's own row, declared ahead of the pair rather than handed over as the
    -- composer's `extra`: an extra is appended AFTER the mandated rows, and the texture reads first
    -- here for the same reason it does in Fill. The swatch carries `startsLine`, so the pair
    -- lands on its own line whatever precedes it.
    rows[#rows + 1] = followsSkin({
        path     = p .. "bgTexture",
        page     = PAGE,
        unit     = unit,
        group    = "Bar",
        subgroup = "Background",
        order    = 200,
        type    = "string",
        label   = "Background texture",
        desc    = "Texture drawn behind the fill, across the whole bar. Not read while "
            .. "Use the skin's texture (Fill) is on. Default: the skin's texture.",
        default = unitDefaults.bgTexture,
        dialogControl = "Ka0sMedia_Statusbar",
        values = H.LSMValues("statusbar"),
    }, p .. "barTextureFromSkin", "bar.texture")
    appendBlock(rows, unit, H.ColorPair({
        prefix       = p,
        page         = PAGE,
        group        = "Bar",
        subgroup     = "Background",
        order        = 210,
        key          = "bgColor",
        companionKey = "useClassColorBg",
        label        = "Background color",
        classColor   = classColor,
        extra        = { colorFromSkin(p .. "bgColorFromSkin", unit, "background", "Background color") },
        defaults     = {
            bgColor         = unitDefaults.bgColor,
            useClassColorBg = unitDefaults.useClassColorBg,
        },
    }))

    -- ── Bar > Border ──────────────────────────────────────────────────────────
    --
    -- No `show = true`: this addon has no "Show border" toggle, and §16 only permits the composer to
    -- prepend one where the addon already has it. Inventing one would be a second control over a
    -- surface the border style's own "None" entry already turns off.
    --
    -- `keys` keeps the stored path `units.<unit>.border`, which is what every profile on disk holds
    -- and what `/at set units.player.border` names.
    --
    -- `fromSkin = "bar"`: the companion is stored beside the picker, `units.<unit>.borderFromSkin`,
    -- defaulted through its canonical leaf, `borderStyleFromSkin`, and governs the thickness too.
    appendBlock(rows, unit, H.BorderGroup({
        prefix     = p,
        page       = PAGE,
        group      = "Bar",
        subgroup   = "Border",
        order      = 300,
        classColor = classColor,
        fromSkin   = "bar",
        -- The Border offset (AT-3, issue #3) is the addon's own extra, which the composer appends
        -- after its mandated rows (options-ui-§16: "a border offset goes in spec.extra"). It is not
        -- governed by Use the skin's border: no skin states an offset, so it is the player's always.
        extra      = {
            colorFromSkin(p .. "borderColorFromSkin", unit, "border", "Border color"),
            {
                path    = p .. "borderOffset",
                unit    = unit,
                type    = "number",
                label   = "Border offset (px)",
                desc    = "How far the border sits from the bar's edge, in pixels. Positive pushes "
                    .. "it outward, past the bar; negative pulls it inward, over the bar. 0 draws it "
                    .. "on the edge. Default: 0 px.",
                default = unitDefaults.borderOffset,
                min = NS.Constants.MIN_BORDER_OFFSET, max = NS.Constants.MAX_BORDER_OFFSET,
                step = 1, fmt = "%d px",
            },
        },
        keys       = { borderStyle = "border" },
        tooltips   = {
            borderSize = "Border edge width, in pixels. While Use the skin's border is on, a skin "
                .. "with a border of its own draws its thickness in place of this.",
            borderStyleFromSkin = "Draw the skin's border style and thickness where the skin has "
                .. "a border of its own. Under a skin with none, your style and thickness draw.",
        },
        defaults   = {
            borderStyle         = unitDefaults.border,
            borderSize          = unitDefaults.borderSize,
            borderColor         = unitDefaults.borderColor,
            useClassColorBorder = unitDefaults.useClassColorBorder,
            borderStyleFromSkin = unitDefaults.borderFromSkin,
        },
    }))

    -- ── Text > Font ───────────────────────────────────────────────────────────
    --
    -- The canonical font block, six rows over three lines. `keys` keeps `useClassColorText`, the path
    -- this addon has always stored the companion under; `fontShadow` is the one leaf that had no
    -- stored key at all before this pass.
    appendBlock(rows, unit, H.FontGroup({
        prefix     = p,
        page       = PAGE,
        group      = "Text",
        subgroup   = "Font",
        order      = 10,
        classColor = classColor,
        fromSkin   = true,
        -- "From skin" leads Font flags and is its default (OptionsCompose minor 14, ruling D-07):
        -- with fromSkin, the minimum font setting every element carries.
        flagsFromSkin = true,
        extra      = {
            fromSkinRow(p .. "fontColorFromSkin", unit, "Use the skin's color",
                "Draw this in the skin's look. Font color is not read while this is on."),
            fromSkinRow(p .. "fontShadowFromSkin", unit, "Use the skin's shadow",
                "Draw this in the skin's look. Font shadow is not read while this is on."),
        },
        keys       = { useClassColorFont = "useClassColorText" },
        defaults   = {
            fontSize          = unitDefaults.fontSize,
            fontColor         = unitDefaults.fontColor,
            useClassColorFont = unitDefaults.useClassColorText,
            fontShadow        = unitDefaults.fontShadow,
            fontFromSkin      = unitDefaults.fontFromSkin,
        },
    }))

    -- ── Text > Placement ──────────────────────────────────────────────────────
    --
    -- Where the text sits, and its nudge (AT-2, issue #2): the addon's own rows, after the font
    -- block and its companions (options-ui-§16: "More rows MAY follow, after the block"), under a
    -- heading of their own since the settings review of 2026-12-30 (D-4): the tab covers two
    -- subjects (options-ui-§7, §13). Each opens its line, so the position reads alone and the
    -- offsets pair. Orders 200+, clear of the font block's 10-90.
    rows[#rows + 1] = {
        path       = p .. "textPosition",
        page       = PAGE,
        unit       = unit,
        group      = "Text",
        subgroup   = "Placement",
        order      = 200,
        type       = "string",
        label      = "Text position",
        desc       = "Where the absorb amount sits: inside the bar (left, center or right), "
            .. "outside it (left or right of the bar, or above or below it), or hidden.",
        default    = unitDefaults.textPosition,
        values     = TEXT_POSITION_VALUES,
        startsLine = true,
    }
    rows[#rows + 1] = textOffsetRow(p, unit, "textOffsetX", 210, "Text X offset (px)",
        "How far the absorb amount moves right of its Text position, in pixels (left is negative).")
    rows[#rows + 1] = textOffsetRow(p, unit, "textOffsetY", 220, "Text Y offset (px)",
        "How far the absorb amount moves up from its Text position, in pixels (down is negative).")

    -- The mirror flag ("Link to Player"). Not rendered in the page body — Helpers.RenderUnitPanel
    -- draws it as a band checkbox above the tab strip — but kept in the schema so
    -- `/at set units.focus.mirror false` works. The player is the mirror SOURCE and gets no row.
    -- One word for the state, "link" (ABS-L10, XC-15), and the band checkbox reads this row's
    -- label and desc, so `/at list` and the panel say the same thing.
    --
    -- IT CARRIES A GROUP AND STILL DRAWS NO TAB. options-ui-§13 wants every row attributable to a
    -- section, and a group-less row is the authoring defect the library now reports; but this row's
    -- widget is the bespoke mirror header, not a tab's content, so settings/UnitPanel.lua hands
    -- RenderTabbedSchema `untabbedSkipRender` (OptionsTabs minor 8), which keeps an all-skipRender
    -- group off the strip. Naming the subject and drawing no
    -- tab for it is the honest pair — the alternative was a whole tab holding one invisible row.
    -- A heal-absorb bar links to its own kind's source, the Player heal absorb bar (AT-8).
    local source = NS.Units.LinkSource(unit)
    if source then
        local sourceLabel = NS.Units.LABEL[source]
        rows[#rows + 1] = {
            path       = p .. "mirror",
            page       = PAGE,
            unit       = unit,
            alwaysPerUnit = true,
            skipRender = true,
            group      = "Link",
            order      = 20,
            type       = "bool",
            label      = "Link to " .. sourceLabel,
            desc       = "Use the " .. sourceLabel .. " bar's size, layer, bar and text settings for this bar. "
                .. "Position, the attached frame and Enable this unit stay this bar's own. Default: off.",
            -- Off the shipped defaults: unlinked for a new profile since ATF-02.
            default    = NS.defaults.profile.units[unit].mirror,
        }
    end

    NS.RegisterSchemaRows(rows)
end

for _, unit in ipairs(NS.Units.LIST) do addUnitRows(unit) end

local function build(mainCategory)
    if not (Settings and Settings.RegisterCanvasLayoutSubcategory) then
        return nil
    end

    local ctx = H.CreatePanel("AbsorbTrackerAppearancePanel", "Appearance", {
        pageKey         = PAGE,
        defaultsButton  = true,
        -- Lists every band control and tab it resets (options-ui-§13): the per-unit enables are
        -- stamped to this page since the settings rework of 2026-12-09 (D2, options-ui-§14), and
        -- the link flag is reset too (amendment 2). The positions are cleared by the click below.
        defaultsTooltip = "Restore every Appearance setting on this profile to its addon default, "
            .. "on every unit: which bars are shown, Link to Player, size and position, bar and "
            .. "text. Every bar goes back in the default stack.",
    })
    -- Parked, not wired: the Defaults button does not exist yet — it is built
    -- on first OnShow (see Helpers.EnsureDefaultsButton).
    -- The positions too (ATF-03): the Position rows carry no default for the walk to apply, since
    -- a bar with no stored position is the stacked default, so the page clears them itself.
    ctx.panel.defaultsOnClick = function()
        H.RestoreDefaults(PAGE, ctx)
        H.ResetAllPositions()
    end

    -- Declared THROUGH SetRenderer rather than a hand-wired OnShow (options-ui-§11). The library
    -- owns that script now: it builds the Defaults button and, in combat, covers the page and draws
    -- nothing until PLAYER_REGEN_ENABLED, refusing writes, Defaults and tab switches meanwhile; the
    -- Settings window is never closed (the library's combat lock, options-ui-§2). That lock is the
    -- point -- the Blizzard AddOns sidebar opens a canvas without going anywhere near
    -- OpenOptionsPanel, so this page was reachable mid-pull while docs/settings-panel.md described
    -- a gate that could not see it.
    --
    -- RenderUnitPanel is safe to be the renderer because it was always written to be re-run: the
    -- picker and the tab strip both call it, and it opens with Helpers.ClearScroll and drains the
    -- chrome ledger, so nothing stacks. SetRenderer simply narrows WHEN it runs unprompted --
    -- first show, and again on the next show after a refresh marked the page dirty while hidden.
    -- Timed (NS.TimeOpen): the first draw and a dirty re-show write a [TIMING] "Appearance page" line.
    H.SetRenderer(ctx, function(c)
        NS.TimeOpen("Appearance page", "open", H.RenderUnitPanel, c, PAGE)
    end)
    pageCtx = ctx

    return Settings.RegisterCanvasLayoutSubcategory(
        mainCategory, ctx.panel, "Appearance")
end

if NS.RegisterOptionsPage then
    NS.RegisterOptionsPage(PAGE, "Appearance", build)
end
