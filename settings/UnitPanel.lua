-- AbsorbTracker: settings/UnitPanel.lua
--
-- The two pieces of the old settings/Helpers.lua that are genuinely this addon's and did not go
-- upstream: the Appearance page (the chrome block holding the Unit picker, the unit's enable box
-- and the link controls,
-- the tab strip over the unit's own groups, and the two-tier refresher that keeps them honest) and
-- the single reset-position implementation.
--
-- Neither generalizes. RenderUnitPanel reads NS.Units and the mirror partition, which no other Ka0s
-- addon has; ResetAllPositions clears a per-unit saved frame position, which is this addon's data
-- model. Everything they stand on — ClearScroll, EnsureScroll, PageHeader, RenderTabbedSchema,
-- AttachTooltip — is LibKa0s-Options-1.0's, reached through the same NS.Helpers table, which IS the library instance
-- (settings/OptionsSetup.lua). Decorating it rather than sitting beside it is what lets a page file
-- call H.RenderUnitPanel and H.RenderSchema without knowing or caring which is which.

local _, NS = ...

local Helpers = NS.Helpers

-- ---------------------------------------------------------------------
-- Reset position
-- ---------------------------------------------------------------------

-- Clear EVERY unit's saved position and republish POSITION so all three bars re-anchor to their
-- stacked defaults. This is the single "reset position" implementation: `/at resetposition`
-- (settings/Slash.lua) and the General page's "Reset Position" button (settings/General.lua) both
-- call it, so the CLI and the panel can never diverge. Reset All no longer does: it is a profile
-- reset (settings/OptionsSetup.lua), and the positions come back with the profile. This is one of
-- the two writers of units.<unit>.position that docs/ARCHITECTURE.md -> Settings Schema names.
--
-- They diverged here once already: the panel button nil'd `db.profile.position`, the pre-v3 FLAT
-- key that the v3 migration DELETES, so the assignment cleared an already-nil key and the POSITION
-- publish re-anchored every bar from its untouched NS.Units.Position. The button was a silent
-- no-op. Do not re-inline the loop at any call site.
--
-- THROUGH THE SCHEMA SEAM since ATF-03 (architecture-§5, "a row wins"): the Appearance page's
-- Position rows address the offsets, so a reset puts the anchor back on the screen's center and
-- then applies both rows' defaults, the bar's stacked default, which their `set` turns into no
-- stored position at all. Without the rows (no LibKa0s) the position is cleared outright.
local function clearPosition(unit)
    local base = "units." .. unit .. ".position."
    local rx = NS.FindSchemaRow and NS.FindSchemaRow(base .. "x")
    local ry = NS.FindSchemaRow and NS.FindSchemaRow(base .. "y")
    if not (rx and ry) then return NS.Units.SetPosition(unit, nil) end
    -- A reset puts the bar back in the stack, so it detaches it too (AT-6), in place and first: the
    -- rows' set below clears the position only for a bar on the screen.
    NS.Units.SetRelativeTo(unit, nil)
    NS.Units.SetAnchor(unit, "CENTER", "CENTER")
    NS.ApplyDefault(rx)
    NS.ApplyDefault(ry)
    NS.Attach.DropDraft(unit)   -- and a name typed but not saved is no longer waiting to attach it
end

--- Clear the saved position of `units` (every unit in NS.Units.LIST when nil), as one act, then
--- re-anchor the bars and put an open Appearance page's Position sliders where the bars are.
local function clearPositions(units)
    NS.Bulk.Run("reset", "position", function()
        for _, unit in ipairs(units or NS.Units.LIST) do clearPosition(unit) end
    end)
    NS.bus:SendMessage(NS.MSG.POSITION)
    if NS.RefreshOptionsValues then NS.RefreshOptionsValues() end
end

function Helpers.ResetAllPositions()
    clearPositions(nil)
end

--- Clear ONE unit's saved position: the Appearance page's Reset unit position button (ATF-03), which
--- resets the bar the page is editing and leaves the other two where they are. The same clear
--- as ResetAllPositions, for one unit.
function Helpers.ResetUnitPosition(unit)
    clearPositions({ unit })
end

-- ---------------------------------------------------------------------
-- Appearance page rendering — the chrome block, the tab strip, the rows
-- ---------------------------------------------------------------------

--- Render the per-unit Appearance page: the page's one chrome block, the tab strip, then the
--- selected tab's rows.
---
--- TWO BANDS, top to bottom, and both are drawn on EVERY render:
---
---   1. THE CHROME BLOCK (chrome, options-ui-§14) -- always, and there is exactly ONE of it. It
---      holds everything that applies to the page AS A WHOLE, on ONE row of four quarter cells
---      (ABS-L11): the Unit picker, the picked unit's "Enable this unit" box, and -- for target
---      and focus -- the "Link to Player" checkbox and the "Copy from Player" button. The player
---      leaves the last two cells empty, so the band is the same height for every unit.
---
---      THE ENABLE BOX IS DRAWN AND STAMPED ON THIS PAGE (item 020, ABS-L01; settings rework
---      2026-12-09, D2). `units.<unit>.enabled` is `page = "appearance"`, `group = "Unit"`, with
---      `skipRender` (settings/General.lua declares it), so this page's Defaults resets it and
---      General's does not: options-ui-§14's SHOULD. It is drawn here because §14 makes *enable* on
---      the edited instance a band act and §15 keeps per-instance settings on the instance's page,
---      and it has to be the band rather than a tab: a linked unit's Bar and Text are replaced by
---      the hint (disabledReplaces), and its enable is not part of the link. Its label and tooltip
---      are the row's own; it writes through NS.SetByPath so the row's onChange fires.
---
---      H.PageHeader, not H.PageBanner, and that is the RULE rather than a preference. §14 puts
---      page-wide controls in this band, "above the strip -- never in the scroll below it", and
---      names copy among the acts it covers. Both link controls govern every tab: linking
---      replaces every tab's linked rows with the hint below, and CopyFromPlayer copies every appearance
---      key on every one of them. Drawn in the SCROLL they read as belonging to whichever tab
---      happens to be selected and vanish on the next click -- which is the exact failure §14
---      describes, and what this page did while the mirror header went through RenderGrid.
---
---      A page draws AT MOST ONE such block: PageHeader and PageBanner release the same ledger and
---      write the same ctx.__bannerHeight, so a second call replaces the first rather than stacking
---      a second band. So the picker is built INSIDE this frame and PageBanner is not called at all
---      -- §14's own instruction for a page that needs a picker and other page-wide controls.
---
---      The copy button is not a schema row and cannot be: it has no path. The link and enable boxes
---      draw rows that carry `skipRender` for exactly this reason: their widget is here. That is the case options-ui-§13 exempts from
---      its two-controls-per-tab rule -- and it says nothing about which BAND they are drawn in,
---      which is §14's question and was answered wrongly here once already.
---
---      The picker is the panel's ONLY unit picker: the three pages this one replaced each drew
---      their own into their own scroll, so styling one bar meant picking the same unit three times
---      over three copies of one piece of state.
---
---   2. THE TAB STRIP (chrome, options-ui-§13) plus the active tab's content -- ALWAYS, including
---      for a mirrored unit. It used to be skipped there, on the argument that a mirrored unit has
---      five tabs of nothing to click through. That argument was answered the wrong way round:
---      options-ui-§13 makes the strip a property of the page rather than of its state, so a page
---      that loses its chrome for one state is the page that looks broken, and there is no exemption
---      for it to claim -- the two exemptions are pages this engine never renders at all. So the
---      strip is drawn under the block and unconditionally, and the mirrored state is CONTENT
---      INSIDE the page: a hint under the strip, where the linked rows would be. A bar's place is
---      never linked, so Size and position draws its Position and Attach rows under the hint, live
---      (D-2 of the settings review of 2026-12-30); Bar and Text hold nothing else.
---
---      Drawn by H.RenderTabbedSchema with three opts OptionsTabs minor 8 added for this page
---      (LibKa0s v1.66.0, issue #32). Each replaces a piece the page used to compose itself:
---
---        untabbedSkipRender -- the link row is the Link group's only row and the enable row the
---                              Unit group's (settings rework 2026-12-09), each carrying skipRender
---                              (their widgets are the boxes in the block above), so neither Link
---                              nor Unit is a tab.
---                              The strip is one tab per remaining group, in declaration order.
---        disabledReplaces   -- on Bar and Text a mirrored unit draws the hint INSTEAD of its rows,
---                              never the rows disabled under it. disabledFor answers the mirror
---                              state this render captured, the same value the refresher below
---                              compares against, and false on Size and position.
---        chrome             -- on Size and position it draws that same hint above the tab's rows.
---                              The linked rows of the tab hide themselves (`shownWhen` on the mirror
---                              flag, settings/Appearance.lua), so what is left is the bar's own.
---        rerender           -- a tab click re-runs this whole render rather than ClearScroll plus a
---                              rows-only redraw, so the block above and the refresher registered
---                              after the body survive it. It is the path the Unit picker and the
---                              mirror checkbox already take.
---
---      The hint keeps the library's notice font, GameFontHighlightSmall, which is also AceGUI's
---      own Label font, so it reads exactly as the Label this page drew itself before.
---
--- Full rebuild on every call rather than a persistent header widget: AceGUI's widget pool exists
--- exactly to make release-and-recreate cheap, so each call clears ctx.scroll and rebuilds.
---
--- The body is a private local so the public entry point below can pcall it — see the re-entrancy
--- guard there. Call Helpers.RenderUnitPanel, never this.

-- The chrome block's own arithmetic. BANNER_H is the LIBRARY's number, read off the instance rather
-- than restated here (a host copy of a library constant is the copy that goes stale). The block is
-- one Flow row of four quarter cells, so each control takes a quarter of the band's width, and
-- AceGUI's Flow layout lines the checkboxes and the button up with the dropdown's control, not its
-- label (each widget's `alignoffset`).
local CELL = 0.25

-- The Unit picker's mark in its AceGUI `userdata` (NS.UnitPickerState).
local PICKER_MARK = "absorbTrackerUnitPicker"

-- The ctx the last render drew, for NS.UnitPickerState. Nil until the page is first rendered.
local lastCtx

--- How tall the page's one chrome block is, before the library widens it by the divider band.
--- ONE ROW for every unit (options-ui-§14, ABS-L11): the band's height must not depend on which
--- unit the picker shows, or the strip and everything under it jumps when the player picks another.
--- @return number
local function chromeBlockHeight()
    return Helpers.BANNER_H
end

--- Put one widget in the next quarter cell of the band's group. The group is the library's
--- (H.PageHeader's `layout = "Flow"`, OptionsHeader minor 2, G-36): parented to the band frame,
--- shown (AceGUI's pool can hand one back hidden), sized and re-flowed by the library, which also
--- releases it with every widget in it one render late (see the render body). The widget is also
--- recorded on ctx.__chromeWidgets, the suites' only handle on a widget a click would reach.
local function addCell(ctx, group, widget)
    widget:SetRelativeWidth(CELL)
    group:AddChild(widget)
    local kids = ctx.__chromeWidgets
    kids[#kids + 1] = widget
end

--- One chrome-block widget, painted for this addon's skin (skinning-§3). NS.AceGUI is normally the
--- Options instance's owner proxy, which paints on Create already; the explicit NS.SkinPaintAce
--- repaints in place for the same owner, so the block does not depend on which handle it was
--- given. Nothing is painted while the Scope's Ignore settings panel is on, and the library's
--- release of the band's group puts the widget back in the shared pool stock (the library chains
--- its restore onto the widget's own OnRelease; this file sets none).
local function acquire(AceGUI, wtype)
    local w = AceGUI:Create(wtype)
    if NS.SkinPaintAce then NS.SkinPaintAce(w) end
    return w
end

--- Build the page's one chrome block into the Flow group H.PageHeader hands the builder: one row
--- of four quarter cells, [Unit picker][enable box][Link to Player][Copy from Player]. The player
--- leaves the last two empty, so every control sits at the same x whichever unit is picked. The
--- checkboxes and the button sit level with the dropdown's control, which Flow does by itself.
---
--- Returns the link checkbox (nil for the player) and the enable box, so the refresher at the
--- bottom of the render can re-sync both. Every widget it creates is recorded on
--- ctx.__chromeWidgets (addCell), the test seam: the library keeps its own chrome private.
---
--- PageHeader pcalls this and reports a raise, so a failure here costs the block rather than the
--- strip and every row under it.
local function buildChromeBlock(ctx, pageKey, group, mirrored)
    local AceGUI = NS.AceGUI

    local list, order = {}, {}
    for i, u in ipairs(NS.Units.LIST) do
        list[u]  = NS.Units.LABEL[u]
        order[i] = u
    end

    local dd = acquire(AceGUI, "Dropdown")
    dd:SetLabel("Unit")
    dd:SetList(list, order)
    dd:SetValue(ctx.unit)
    dd:SetCallback("OnValueChanged", function(_, _, value)
        if value == ctx.unit then return end
        ctx.unit = value
        -- A change of view, not of structure (O.ViewSwitch): the tab on screen is kept under the
        -- unit it showed, and a unit picked before re-shows its kept tab rather than building it.
        -- Timed (NS.TimeOpen): a [TIMING] "Appearance unit" line in `/at debug`, a transition.
        NS.TimeOpen("Appearance unit", "transition", Helpers.ViewSwitch, ctx, function(c)
            Helpers.RenderUnitPanel(c, pageKey)
        end)
    end)
    Helpers.AttachTooltip(dd, "Unit",
        "Which bar the settings on this page apply to. Each bar has its own look unless it is linked to another.")
    addCell(ctx, group, dd)
    ctx.__bannerWidget = dd
    -- The ownership mark NS.UnitPickerState reads: AceGUI's Release wipes `userdata`, so a picker
    -- that lost the mark was taken back (and maybe handed out again) while this page still drew it.
    if type(dd.userdata) == "table" then dd.userdata[PICKER_MARK] = true end

    -- The picked unit's enable box, cell 2, level with the dropdown's control (whose
    -- label sits above it). Every unit has one, the player included. Its words are the schema row's,
    -- so the panel and `/at list` cannot disagree.
    local enablePath = "units." .. ctx.unit .. ".enabled"
    local enableRow  = NS.FindSchemaRow and NS.FindSchemaRow(enablePath)
    local enableLabel = enableRow and enableRow.label or "Enable this unit"
    local en = acquire(AceGUI, "CheckBox")
    en:SetLabel(enableLabel)
    en:SetValue(NS.Units.IsEnabled(ctx.unit) and true or false)
    en:SetCallback("OnValueChanged", function(_, _, value)
        NS.SetByPath(enablePath, value and true or false)
    end)
    Helpers.AttachTooltip(en, enableLabel, enableRow and enableRow.desc)
    addCell(ctx, group, en)

    -- The player IS the link source, so it gets the picker and its enable box and nothing else:
    -- cells 3 and 4 stay empty, and the band keeps the height it has for target and focus.
    -- A heal-absorb bar's source is the Player heal absorb bar (AT-8), named in both controls.
    if NS.Units.IsSource(ctx.unit) then return nil, en end
    local sourceLabel = NS.Units.LABEL[NS.Units.LinkSource(ctx.unit)]

    local linkRow   = NS.FindSchemaRow and NS.FindSchemaRow("units." .. ctx.unit .. ".mirror")
    local linkLabel = linkRow and linkRow.label or ("Link to " .. sourceLabel)
    local cb = acquire(AceGUI, "CheckBox")
    cb:SetLabel(linkLabel)
    cb:SetValue(mirrored)
    cb:SetCallback("OnValueChanged", function(_, _, value)
        NS.SetByPath("units." .. ctx.unit .. ".mirror", value and true or false)
        Helpers.RenderUnitPanel(ctx, pageKey)
    end)
    Helpers.AttachTooltip(cb, linkLabel, linkRow and linkRow.desc)
    addCell(ctx, group, cb)

    local btn = acquire(AceGUI, "Button")
    local copyLabel = "Copy from " .. sourceLabel
    btn:SetText(copyLabel)
    btn:SetCallback("OnClick", function()
        -- No APPEARANCE publish of our own any more. CopyFromPlayer writes through NS.SetByPath,
        -- and the schema's default onChange broadcasts APPEARANCE per row, so a publish here was a
        -- twenty-first restyle after twenty that had already run.
        NS.Units.CopyFromPlayer(ctx.unit)
        Helpers.RenderUnitPanel(ctx, pageKey)
    end)
    Helpers.AttachTooltip(btn, copyLabel,
        ("Copy the %s bar's size, layer, bar and text settings to this bar once, and turn Link to %s off. "
            .. "Position, the attached frame and Enable this unit are not copied."):format(sourceLabel, sourceLabel))
    addCell(ctx, group, btn)

    return cb, en
end

--- The Position block's Reset unit position button, for the unit the page is editing: the hook
--- settings/Appearance.lua composed for that unit (H.PositionBlock), or nothing.
local function positionHook(ctx, group)
    local hook = NS.PositionResetHooks and NS.PositionResetHooks[ctx.unit]
    if hook then return hook(ctx, group) end
end

-- The one tab that still draws rows for a linked unit: its `alwaysPerUnit` ones (D-2).
local OWN_PLACE_TAB = "Size and position"

--- The hint a linked unit's tabs show, naming its own link source (AT-8: Player heal absorb for a
--- heal-absorb bar) and what comes from it.
local function linkedNotice(unit)
    local source = NS.Units.LABEL[NS.Units.LinkSource(unit) or "player"] or "Player"
    return ("Linked to %s. Size, layer, bar and text come from the %s bar. "
        .. "Untick Link to %s above to give this unit its own look."):format(source, source, source)
end

--- The hint as the first line of the tab, spaced as the library spaces its own notice
--- (OptionsTabbed's drawDisabledNotice), so it does not move between a linked unit's tabs.
local function drawLinkedNotice(ctx)
    Helpers.TextRow(ctx, linkedNotice(ctx.unit), { fontObject = "GameFontHighlightSmall" })
    Helpers.AddSpacer(ctx.scroll, Helpers.ROW_VSPACER)
end

local function renderUnitPanelBody(ctx, pageKey)
    ctx.unit = ctx.unit or "player"
    Helpers.ClearScroll(ctx)
    local scroll = Helpers.EnsureScroll(ctx)
    Helpers.__lastUnitCtx = ctx   -- test seam: the harness has no other handle on a live ctx
    lastCtx = ctx

    local mirrored = NS.Units.IsMirrored(ctx.unit)
    local cb, en                               -- hoisted: the refresher at the bottom re-syncs them

    -- 1. The block, always, and BEFORE the strip: PageHeader records its own share of the chrome
    --    band in ctx.__bannerHeight, which the strip then adds to the rows it reserves for itself.
    --    Called the other way round, the strip's reservation would not know about it and the tabs
    --    would draw on top of the picker.
    --
    --    RELEASED ONE RENDER LATE, BY THE LIBRARY. `layout = "Flow"` (OptionsHeader minor 2, G-36)
    --    makes the band's AceGUI container the library's: this render's PageHeader hides the group
    --    the last render drew and holds it, and the next one releases it with its widgets. This
    --    render is usually running inside one of those widgets' callbacks (the Unit picker, the
    --    link box), so a group released on the way in would hand that widget back out while its
    --    callback is still on the stack. Until LibKa0s v1.130.0 this file kept that ledger itself.
    ctx.__chromeWidgets = {}
    -- Cleared with them, not left pointing at a widget this render is about to release: PageHeader
    -- answers nil and draws nothing when it has no chrome to draw into, and a seam still naming the
    -- last render's picker would be a handle on a released widget.
    ctx.__bannerWidget = nil
    Helpers.PageHeader(ctx, {
        height = chromeBlockHeight(),
        layout = "Flow",
        -- No group (no AceGUI) means nothing to draw into; the band is still reserved.
        build  = function(_, _, group)
            if group then cb, en = buildChromeBlock(ctx, pageKey, group, mirrored) end
        end,
    })

    -- 2. The strip, ALWAYS (options-ui-§13), and then either the active tab's rows or -- for a
    --    mirrored unit -- the hint in place of the linked ones. See the doc block above for the opts.
    --    The library heals a stale ctx.activeTab to the first tab, and its RenderRows leaves the
    --    skipRender mirror row to the block above.
    -- The pairWith table is the Attach to frame row's Pick a frame button (AT-6, settings/Appearance.lua).
    Helpers.RenderTabbedSchema(ctx, pageKey, nil, NS.AttachPairWith, {
        untabbedSkipRender = true,
        disabledReplaces   = true,
        -- Kept tabs (LibKa0s OptionsTabbed 4, X-1 of the 2026-12-19 perf run): a click keeps the
        -- body it leaves and a click back re-shows it, values re-read, instead of building 38-57
        -- widgets again. Faithful here: every row has its refresher, and the two hooks (the Pick a
        -- frame pair, the Reset unit position button) are per unit and hold no state. The body is
        -- keyed by unit, disabled state and link state (keepKey), and any structural refresh lets it go.
        keep               = true,
        disabledFor        = function() return mirrored and ctx.activeTab ~= OWN_PLACE_TAB end,
        chrome             = function(c)
            if mirrored and c.activeTab == OWN_PLACE_TAB then drawLinkedNotice(c) end
        end,
        -- The library keys a kept body by its disabled state, which no longer tells a linked unit's
        -- Size and position from an unlinked one's.
        keepKey            = mirrored and "linked" or "own",
        -- Says which control undoes it and where it is (ABS-L10, XC-15).
        disabledNotice     = linkedNotice(ctx.unit),
        -- A tab click, timed: a [TIMING] "Appearance tab" line in `/at debug`.
        rerender           = function(c)
            NS.TimeOpen("Appearance tab", "transition", Helpers.RenderUnitPanel, c, pageKey)
        end,
        -- The picked unit's Reset unit position button, under its Position block (ATF-03).
        afterSubgroup      = { Position = positionHook },
    })

    if scroll and scroll.DoLayout then scroll:DoLayout() end

    -- Register the BLOCK's refresher. The link and enable boxes and the "Copy from Player"
    -- button above are built inline here, not through RenderField, so none appends a refresher
    -- of its own — RefreshAllPanels structurally could not update them, and nothing re-ran the
    -- mirrored/unmirrored row partition. Concretely: RestoreDefaults("appearance", ctx) resets
    -- units.focus.mirror to its default `true`, then runs only the refreshers, so the checkbox
    -- still read unchecked and the appearance rows stayed on screen over a now-mirrored unit
    -- (same stale state after `/at set units.focus.mirror true` and after a profile switch).
    --
    -- TWO-TIER, and the split matters. Every schema widget's write calls RefreshAllPanels, so this
    -- closure runs on EVERY checkbox click, slider drag and LSM pick on this page:
    --
    --   * Always — re-sync the link and enable boxes in place. Cheap, tears nothing down; the
    --     enable box follows `/at toggle`, `/at set` and General's Defaults this way.
    --   * Only when the mirror state actually CHANGED since this render — re-render, because that
    --     is the only thing that can invalidate the mirrored/unmirrored partition.
    --
    -- An unconditional re-render here would rebuild the whole page on every ordinary appearance
    -- write, and the mechanism (not the waste) is the problem: ClearScroll releases the very
    -- widget whose OnValueChanged is still on the stack — a Ka0sMedia_* dropdown with an open pullout,
    -- a slider mid-drag — and destroys scroll position and tooltips with it. The library's color
    -- picker already declines to call RefreshAllPanels for exactly this class of reason.
    --
    -- Registered LAST so the row refreshers above have already run; RefreshAllPanels iterates the
    -- pre-render table, so a closure registered by a re-render is not re-invoked in the same pass.
    --
    -- It runs only while the page is SHOWN. The page declares its body through SetRenderer
    -- (settings/Appearance.lua), so the library's refresh gate marks a hidden page dirty without
    -- running its refreshers, and the next OnShow rebuilds it (options-ui-§11, anti-pattern #39).
    -- tests/test_panelmirror.lua pins it (AbsorbTracker#20).
    local renderedUnit, renderedMirrored = ctx.unit, mirrored
    ctx.refreshers[#ctx.refreshers + 1] = function()
        local nowMirrored = NS.Units.IsMirrored(renderedUnit)
        if cb then cb:SetValue(nowMirrored) end
        if en then en:SetValue(NS.Units.IsEnabled(renderedUnit) and true or false) end
        if nowMirrored ~= renderedMirrored then
            Helpers.RenderUnitPanel(ctx, pageKey)
        end
    end
end

--- The public entry point. Every caller — the page files' OnShow, the Unit dropdown, the mirror
--- checkbox, the block's refresher — goes through here.
---
--- Re-entrancy guard. The last thing a render does is register a refresher that re-renders the
--- whole panel, and a render registers a fresh refresher of its own. Without this flag, any
--- refresher pass fired from INSIDE a render — a widget's onChange reaching RefreshAllPanels while
--- the page is being built — would recurse. The flag makes the inner call a no-op; the outer render
--- finishes and leaves the panel correct.
---
--- The flag is cleared on BOTH paths, which is why the body is pcall'd. Cleared only on the normal
--- exit, a single raise anywhere inside the render — an AceGUI widget error, a malformed schema
--- row, a nil NS.Units.LABEL entry — latches it, and every later render returns silently at the
--- guard: the page looks frozen for the rest of the session and only /reload recovers it. The
--- library pcalls each refresher for the same reason. The failure is reported rather than
--- swallowed, because a page that silently declines to draw is the same bug wearing a hat.
-- A panel that raises on every refresh is one [Cfg] line, not one per render (debug-logging-§8:
-- once per distinct error). The gate is the console's DebugChanged (DebugLogGates 1), keyed here,
-- so the console's Clear and turning logging on re-arm it; nothing is remembered with logging off.
local RENDER_ERROR_KEY = "unitPanelRender"

function Helpers.RenderUnitPanel(ctx, pageKey)
    if not NS.AceGUI then return end
    if ctx.__rendering then return end

    ctx.__rendering = true
    local ok, err = pcall(renderUnitPanelBody, ctx, pageKey)
    ctx.__rendering = false

    if not ok then
        NS.Print("Unit panel render failed:", err)
        NS.DebugLog.DebugChanged(RENDER_ERROR_KEY, "Cfg", "unit panel render failed (%s): %s",
            pageKey, err)
    end
end

-- ---------------------------------------------------------------------
-- The Unit picker's state, for the diagnostics report
-- ---------------------------------------------------------------------

--- A client read that may be missing or raise: the value, or nil.
local function read(obj, method)
    local fn = type(obj) == "table" and obj[method]
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, obj)
    if ok then return v end
    return nil
end

--- The control's stock art: the template's Middle texture, by its global name.
local function stockArt(control)
    local name = read(control, "GetName")
    if type(name) ~= "string" then return nil end
    return _G[name .. "Middle"]
end

--- What the Appearance page's Unit picker is doing now, for the [UI] line of the diagnostics
--- report (ATF-01: a picker seen drawing its label and not its control, which the harness cannot
--- reproduce). Nil before the page's first render. Reads only; every client call is pcall'd.
---
--- `live` is false when the picker lost the mark this file put in its userdata, which only
--- AceGUI's Release does. `controlVisible` and `artAlpha` are the dropdown's control (AceGUI's
--- `dropdown` frame) and its stock art; the label is the widget frame's own.
function NS.UnitPickerState()
    local ctx = lastCtx
    if not ctx then return nil end
    local dd = ctx.__bannerWidget
    if type(dd) ~= "table" then return { drawn = false } end
    local f, control = dd.frame, rawget(dd, "dropdown")
    local art = stockArt(control)
    return {
        drawn          = true,
        live           = type(dd.userdata) == "table" and dd.userdata[PICKER_MARK] == true,
        shown          = read(f, "IsShown") and true or false,
        visible        = read(f, "IsVisible") and true or false,
        controlVisible = control and (read(control, "IsVisible") and true or false),
        width          = read(f, "GetWidth"),
        height         = read(f, "GetHeight"),
        artAlpha       = read(art, "GetAlpha"),
        value          = dd.value,
    }
end
