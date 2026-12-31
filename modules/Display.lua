local addonName, NS = ...

local floor, max = NS.floor, NS.max

-- Perf probe (the LibKa0s-Perf instance built in core/PerfSetup.lua), taken as a load-time upvalue
-- so a bracket costs an upvalue read plus a field read when capture is off. PerfSetup loads before
-- this file (see the TOC), so it is never nil.
local Perf = NS.Perf

-- The bucket whose bracket is currently open in THIS module, or nil. Written only inside an open
-- bracket — so with capture off it is never touched at all — and read by the nested bracket, which
-- is how a Perf.Note here reports the containment the run OBSERVED instead of the one the
-- descriptor merely declares (performance-§3). A plain upvalue rather than a stack: this module
-- nests exactly one level (UpdateBarAppearance -> ApplyVisibility), and the previous value is
-- saved and restored at the one site that nests.
local openBucket

-- Gap between stacked default bar positions, in pixels.
local STACK_GAP = 8

-- The room the unlocked drag handle takes above each bar (modules/Bar.lua): the strip's height plus
-- the gap it keeps off the bar, both read off LibKa0s-Widgets-1.0's published values rather than
-- copied here. The default stack leaves it clear, or the player bar's strip would sit over the
-- bottom of the target bar -- and take its drags -- on the first unlock of a fresh profile. Zero on
-- a build with no widget: the core/WidgetsSetup.lua stub publishes HEIGHT and GAP as 0, because it
-- draws no strip and so needs no room. The place spec (PS-AT) keeps the strip on top and flips it
-- under its bar only while the stack would leave the top of the screen; the default stack sits
-- about the screen's center, so no default bar flips and this room is still what keeps them apart.
local DRAG = NS.Widgets.DRAG_HANDLE
local HANDLE_ROOM = DRAG.HEIGHT + DRAG.GAP

-- The room the cyan sim strip takes beyond the handle (modules/Bar.lua buildSimStrip, docked
-- `dock = "anchor"`): the library stacks it one GAP past the handle and lifts it into the bar's
-- chrome band, where it takes the mouse while the handle shows. Unlocked during `/at sim`, a stack
-- that kept only HANDLE_ROOM left the player bar's strip over the target bar's bottom 12 px, taking
-- its drags and its right-click (the PS-AT review). TEST_STRIP.HEIGHT is the library's published
-- figure; the stub publishes it as 0 with HEIGHT and GAP, so a build with no widget keeps no room.
local SIM_STRIP_ROOM = NS.Widgets.TEST_STRIP.HEIGHT + DRAG.GAP

-- The fade (LibKa0s#98, FF-2). The library reads this addon's three Window-tab settings
-- (`general.fade`, `general.fadeIn`, `general.fadeOut`, settings/General.lua) at every show and
-- hide (and `general.toolScale`, the size of its own windows, LibKa0s#167), for the bars here and for its own windows (debug console, copy window, perf panel, sim
-- step panel), which fade under the same owner name. A function source, so a profile switch or a
-- write needs nothing else, and so it is safe at file load: before InitDB it answers nil and the
-- library reads its own defaults, which are this addon's.
NS.Widgets.RegisterFade(addonName, function()
    return NS.db and NS.db.profile and NS.db.profile.general
end)

--- Put the bar's opacity on it (NS.GetBarAlpha), unless a fade is under way: the fader owns the
--- alpha while it ramps, and its ramp ends at the same NS.GetBarAlpha (modules/Bar.lua's fader
--- spec), so a paint in the middle of a fade must not jump the bar to full strength. The three
--- paint sites below all come through here.
function NS.ApplyBarAlpha(bar, unit)
    local fd = NS.Widgets.FaderOf(bar)
    if fd and fd:IsFading() then return end
    bar:SetAlpha(NS.GetBarAlpha(unit))
end

--- The value text's face, size, flags and shadow, through the library's one call (S.HudFont, Skin
--- doc): a 12.0.7 client draws only a font object's shadow, so it gives the string one of its own.
--- The stored row and its companion go in as they are; the library applies S.HudShadow's answers.
--- Unrecorded, so a skin change reaches it through the appearance pass, with no gate in front.
--- One table, refilled: a fresh one per bar is what tests/perf.lua's byte ceiling caught, and the
--- library reads it and keeps nothing.
local fontOpts = {}

local function applyValueFont(unit, valueText)
    fontOpts.face, fontOpts.size, fontOpts.flags = NS.GetFont(unit), NS.GetFontSize(unit), NS.GetFontFlags(unit)
    fontOpts.shadow = NS.Units.Get(unit, "fontShadow")
    fontOpts.shadowFromSkin = NS.Units.Get(unit, "fontShadowFromSkin") == true
    NS.Skin.HudFont(valueText, fontOpts)
end

-- ── preview mode (preview-mode) ─────────────────────────────────────────────────────────────
--
-- Two things count as a preview here: the timed `/at debug hold <value>` fill, and the UNLOCKED state in
-- which the user is positioning the bars. There were three until the Test mode row was removed
-- (options-ui-§15); the lock is now the only switch, and entering combat re-locks so a fight always
-- starts on live data.
--
-- PLACEHOLDER_FRACTION is how full an unlocked bar reads when nothing live has painted over it.
-- Deliberately not 1.0: a full bar is indistinguishable from a real full-strength absorb, and the
-- placeholder must never be mistaken for data. The scale it paints against is 0..1 rather than the
-- unit's max health, so the fraction IS the fill and no health read is needed.
-- PLACEHOLDER_TEXT names each bar's kind (TS-5, docs/test-sim/2026-12-14), so an unlocked heal-absorb
-- bar beside the Player bar reads as itself; preview-mode's Exception lets the placeholder give each
-- instance its own state. Hardcoded English under the localization-§1 row, as the bar labels are.
local PLACEHOLDER_FRACTION = 0.6
local PLACEHOLDER_TEXT     = { absorb = "Absorb", healAbsorb = "Heal absorb" }

--- The placeholder's word for `unit`'s bar: its kind's, else the absorb bar's.
function NS.PlaceholderText(unit)
    return PLACEHOLDER_TEXT[NS.Units.Kind(unit)] or PLACEHOLDER_TEXT.absorb
end

-- The armed `/at debug hold` expiry timer, or nil. The hold used to be a bare future timestamp that
-- nothing ever revisited: a five-second hold was announced, and the fake value then sat on the
-- bar until the next absorb event or an explicit `/at update`. preview-mode requires the announced
-- duration to be honored, so the hold now arms a one-shot that clears it and repaints.
local previewTimer

--- True while the bars show the placeholder instead of live data — which is exactly while they are
--- UNLOCKED. The one question all three preview sites ask (the appearance pass, the live repaint's
--- stand-down and the `/at debug hold` expiry), so a way into preview that reached two of them could not
--- strand the third.
---
--- There used to be a second way in, `NS.State.testMode`, and `options-ui-§15` now forbids it: an
--- addon whose unlocked view already IS its preview omits the Test mode row, because two switches
--- for one state is the finding (anti-pattern #80). What test mode did that unlocking did not —
--- skip the visibility and unit-exists rungs of ShouldShowBar — unlocking now does, so nothing was
--- lost with it.
function NS.InPreview()
    return not NS.GetSetting("locked")
end

--- Paint the unlocked placeholder fill on one bar. Returns true when it painted.
---
--- Not folded into UpdateAbsorbBar on purpose: choosing between "live value" and "placeholder"
--- there would mean asking whether the absorb is zero, and UnitGetTotalAbsorbs returns a secret in
--- restricted content — comparing it raises. See ShouldShowBar's note and docs/scope.md. The
--- placeholder is therefore painted by the appearance pass, and while the bars are unlocked
--- UpdateAbsorbBar stands down entirely rather than repainting over it — so the placeholder is
--- what the user sees for as long as they are positioning the bars, whatever else publishes a
--- repaint meanwhile.
function NS.PaintPlaceholder(unit)
    unit = unit or "player"
    local bar = NS.bars[unit]
    if not bar then return false end
    -- The unit's configured opacity, not the literal 1 this used to pass. Both paint sites and the
    -- appearance pass now ask NS.GetBarAlpha, so the placeholder, a live repaint and a restyle
    -- cannot disagree about how solid the bar is.
    NS.ApplyBarAlpha(bar, unit)
    -- The bar's Fill direction (AT-4), so the placeholder grows from the edge a live fill would.
    bar.statusBar:SetReverseFill(NS.GetFillDirection(unit) == "RTL")
    bar.statusBar:SetMinMaxValues(0, 1)
    bar.statusBar:SetValue(PLACEHOLDER_FRACTION)
    bar.valueText:SetText(NS.PlaceholderText(unit))
    return true
end

--- End any `/at debug hold` immediately, canceling its expiry timer. Returns true when a hold was
--- actually live, so a caller can tell "cleared something" from "nothing to clear".
---
--- The single seam: the expiry timer, a second `/at debug hold`, and the `locked` toggle's onChange all
--- come through here, so re-locking can never leave a stale preview on screen. Publishing the
--- repaint is the CALLER's job — the lock path already sends one, and a double repaint would be
--- one wasted pass.
function NS.ClearPreview()
    local held = (NS.testHoldUntil or 0) > GetTime()
    NS.testHoldUntil = nil
    if NS.SimStop then NS.SimStop() end   -- a sim runs under the hold (settings/Slash.lua)
    if previewTimer then
        if NS.addon and NS.addon.CancelTimer then NS.addon:CancelTimer(previewTimer) end
        previewTimer = nil
    end
    -- The flush half of debug-logging-§8's deferred work, for a hold ended before its expiry (a
    -- re-lock, a second hold, a stand-down). The expiry's own line is in HoldPreview.
    if held then NS.Debug("Bar", "hold cleared early") end
    return held
end

--- Hold the currently-painted fake value for `seconds`, then clear it and repaint. Returns the
--- absolute expiry time, which is what the tests and `/at debug hold` read back.
function NS.HoldPreview(seconds)
    NS.ClearPreview()                       -- a second /at debug hold replaces the first hold, never stacks
    NS.testHoldUntil = GetTime() + seconds
    -- The hold half of debug-logging-§8's deferred work: live repaints stand down until expiry.
    NS.Debug("Bar", "hold: live repaints held for %s s", seconds)
    if NS.addon and NS.addon.ScheduleTimer then
        previewTimer = NS.addon:ScheduleTimer(function()
            previewTimer = nil
            -- Expired, not cleared early: drop the stamp first so ClearPreview does not call it early.
            NS.testHoldUntil = nil
            NS.ClearPreview()
            NS.Debug("Bar", "hold expired: repaint published")
            -- The previews overlap: `/at debug hold <value>` can be run with the bars unlocked, and a
            -- repaint stands down there too (see NS.UpdateAbsorbBar). Publishing REPAINT alone
            -- would therefore leave the fake value on the bar for good -- past the window this
            -- timer exists to enforce. Hand the bars back to the placeholder first; out of preview,
            -- this arm does not run and the repaint below restores live data as before.
            if NS.InPreview() then NS.ForEachUnit(NS.PaintPlaceholder) end
            if NS.bus then NS.bus:SendMessage(NS.MSG.REPAINT) end
        end, seconds)
    end
    return NS.testHoldUntil
end

--- Run `fn(unit)` for every tracked unit, in NS.Units.LIST order. The bus handlers drive all
--- three bars through this, which is what keeps the bus messages payload-free.
function NS.ForEachUnit(fn)
    for _, unit in ipairs(NS.Units.LIST) do fn(unit) end
end

--- Where a bar sits before the user has ever dragged it. Player is dead center; target and focus
--- stack upward from it, one player-bar-height plus the drag handle's room plus the sim strip's
--- room plus a gap apart, so a newly-enabled bar lands somewhere visible and non-overlapping
--- instead of on top of the player's -- and, unlocked, clear of the strips over the bar below it,
--- the sim strip included.
--- The heal-absorb bars (AT-8) stack DOWNWARD from it the same way, Player heal absorb first, so
--- the absorb bars keep the places they always had.
local HEAL_STACK = { playerheal = -1, targetheal = -2, focusheal = -3 }
function NS.DefaultPosition(unit)
    local index = HEAL_STACK[unit] or 0
    if not HEAL_STACK[unit] then
        for i, u in ipairs(NS.Units.LIST) do
            if u == unit then index = i - 1 break end
        end
    end
    local step = NS.Units.Get("player", "barHeight") + HANDLE_ROOM + SIM_STRIP_ROOM + STACK_GAP
    return "CENTER", "CENTER", 0, index * step
end

-- Restore a bar's position from the saved profile (or its stacked default if unset).
--
-- ATTACHED (AT-6): a stored `relativeTo` names the frame the bar sits on (modules/Attach.lua). It is
-- resolved here, every time, so a target that loaded late is picked up; while it does not resolve,
-- or the client refuses the anchor (SetPoint raises on a frame that accepts anchors only from its
-- own kind), the bar sits on the screen at the same offsets. bar.__anchorFrame records which, for
-- the re-resolve (NS.Attach.Refresh) and a drop (NS.Attach.SaveDrop).
function NS.RestoreBarPosition(unit)
    unit = unit or "player"
    local bar = NS.bars[unit]
    if not bar then return end
    local pos = NS.Units.Position(unit)
    bar:ClearAllPoints()
    if pos then
        local anchor, name, missing = NS.Attach.AnchorFrame(unit)
        local refusal
        if anchor ~= UIParent then
            local ok, err = pcall(bar.SetPoint, bar, pos.point, anchor, pos.relPoint, pos.x, pos.y)
            if not ok then
                bar:ClearAllPoints()
                anchor, refusal = UIParent, err or "no reason given"
            end
        end
        if anchor == UIParent then
            bar:SetPoint(pos.point, UIParent, pos.relPoint, pos.x, pos.y)
        end
        bar.__anchorFrame = anchor
        NS.Attach.NoteResolve(unit, name, missing, refusal)
    else
        -- NS.DefaultPosition returns (point, relPoint, x, y) with no relative FRAME — UIParent is
        -- supplied here, same as the saved-position branch above, since every default anchor is
        -- relative to the screen.
        local point, relPoint, x, y = NS.DefaultPosition(unit)
        bar:SetPoint(point, UIParent, relPoint, x, y)
        bar.__anchorFrame = UIParent
    end
    -- A move fires no script: the handle and its sim strip decide their side again (modules/Bar.lua,
    -- PS-AT). A profile change and a position reset come through here (the POSITION bus).
    NS.PlaceBarHandle(bar)
end

-- Apply appearance: size, texture, colors, border/background, font, lock, visibility.
function NS.UpdateBarAppearance(unit)
    unit = unit or "player"
    local bar = NS.bars[unit]
    if not bar then return end
    local t0 = Perf.on and debugprofilestop()
    -- Publish this bracket as the open one, so ApplyVisibility's note below records the containment
    -- rather than asserting it. Saved and restored rather than cleared, so a future outer bracket
    -- is not lost.
    local prevBucket
    if t0 then prevBucket, openBucket = openBucket, "appearance" end
    local statusBar = bar.statusBar
    local valueText = bar.valueText
    local backdropInfo = bar.backdropInfo

    bar:SetSize(NS.Units.Get(unit, "barWidth"), NS.Units.Get(unit, "barHeight"))
    statusBar:SetStatusBarTexture(NS.GetBarTexture(unit))
    statusBar:SetStatusBarColor(NS.GetBarColor(unit))
    -- The Fill direction (AT-4, issue #4): right to left reverses the fill, so the absorb grows
    -- from the bar's right edge. Every pass, so a change, a link or a profile switch lands live.
    statusBar:SetReverseFill(NS.GetFillDirection(unit) == "RTL")
    -- The skin's gloss (cause A3). It belongs to the skin's texture, so a player's own stays plain.
    NS.Skin.BarGloss(statusBar, NS.Units.Get(unit, "barTextureFromSkin") == true)

    -- The skin's thickness while the border follows the skin, the stored one otherwise
    -- (core/Data.lua); the inset below follows whichever is drawn.
    local borderSize = NS.GetBorderSize(unit)
    local inset = max(1, floor(borderSize / 4))
    -- The background stays on the bar's root; the edge is bar.border's, a frame above the fill
    -- (modules/Bar.lua, frame-layering-§3). The inset is still derived from the border's size, so
    -- the background sits inside the edge exactly as it did when both were one backdrop.
    backdropInfo.bgFile = NS.GetBgTexture(unit)
    backdropInfo.insets.left = inset
    backdropInfo.insets.right = inset
    backdropInfo.insets.top = inset
    backdropInfo.insets.bottom = inset
    -- Clear first to force refresh: WoW's SetBackdrop is a no-op when the table identity is
    -- unchanged, even if its fields changed. Do not optimize this away.
    bar:SetBackdrop(nil)
    bar:SetBackdrop(backdropInfo)
    bar:SetBackdropColor(NS.GetBgColor(unit))
    local border, borderInfo = bar.border, bar.borderInfo
    borderInfo.edgeFile = NS.GetBorder(unit)
    borderInfo.edgeSize = borderSize
    -- The same clear-then-set, for the same reason, on the border's own table.
    border:SetBackdrop(nil)
    border:SetBackdrop(borderInfo)
    border:SetBackdropBorderColor(NS.GetBorderColor(unit))
    -- The border's rect, the bar's grown by the unit's Border offset (AT-3, issue #3), and the
    -- clamp rect with it. Before the drag handle is placed below, which measures the outer frame.
    NS.PlaceBarBorder(bar)
    -- The value text at the unit's Text position and offsets (AT-2, issue #2). After the border,
    -- because a position outside the bar measures the outer frame (NS.BarOuterFrame).
    NS.PlaceValueText(bar)

    -- The size scales with the skin while the bar uses the skin's face, From skin flags follow the
    -- Skin tab's Font outline (core/Data.lua, LibKa0s v1.82.0), and the shadow is the sixth row of
    -- the canonical font block (options-ui-§16), which follows the skin since FS-AT-FLIP.
    applyValueFont(unit, valueText)
    -- The absorb amount had no color of its own until the Text tab gained one; it drew at a bare
    -- FontString's default, opaque white, which is exactly what NS.GetFontColor answers for an
    -- untouched profile. Set on every appearance pass, like every other styled property here, so a
    -- profile switch and a `/at set` land the same way.
    valueText:SetTextColor(NS.GetFontColor(unit))

    -- The frame's overall opacity -- the unit's own value times the addon-wide Master alpha
    -- (options-ui-§15), both resolved by NS.GetBarAlpha. Applied in the appearance pass as well as
    -- at the two paint sites, because a restyle that did not touch it would leave the bar at
    -- whatever alpha the last paint chose until the next absorb event.
    NS.ApplyBarAlpha(bar, unit)

    -- The addon-wide Master scale (options-ui-§15). Applied here rather than once at CreateBar
    -- because it IS a setting: a restyle has to re-apply it, or a change would not land until the
    -- next /reload. It scales the whole frame, so the drag handle and the value text ride with it.
    bar:SetScale(NS.GetMasterScale())

    -- The player's strata for this bar (AT-9; frame-layering-§1), set on the root, which every
    -- child inherits. Every level below is relative to the root, so the strata goes first and the
    -- levels are re-based after it.
    bar:SetFrameStrata(NS.GetBarStrata(unit))

    -- Re-assert every child's level over the bar's current one: the bar is toplevel, so a click
    -- raises it and moves its level (frame-layering-§3, re-assert what moves).
    NS.ApplyBarLayers(bar)

    -- `locked` is global: all three bars lock together.
    local locked = NS.GetSetting("locked")
    bar:SetMovable(not locked)
    bar:EnableMouse(not locked)

    -- The drag handle rides the same flag: it exists to tell the stacked bars apart and give them
    -- a grab point while they can be dragged, so a locked (i.e. finished) layout shows nothing.
    -- Parented to the bar, so it is only ever on screen while the bar is. Nil on a build without
    -- LibKa0s-Widgets-1.0 (modules/Bar.lua), and then there is simply no strip.
    local handle = bar.handle
    if handle then handle:SetShown(not locked) end
    -- Placed and sized by the widget's place spec (PS-AT, LibKa0s#120), measured on the bar: as wide
    -- as the bar, or its own natural width over a narrower one. Placed again on every pass, after
    -- the show or hide, because the scale and the size move the bar's edges on screen and the stack
    -- (handle, sim strip) decides its side and takes the bar's new level again (modules/Bar.lua).
    NS.PlaceBarHandle(bar)

    -- Unlocked means "being positioned", and out of combat the bar the user is trying to grab is
    -- usually empty — a transparent strip with no text. Paint the placeholder fill so there is
    -- something to see and drag (preview-mode). Leaving preview — re-locking, whether by the player
    -- or by combat starting — runs this same pass and
    -- does not repaint the placeholder; the REPAINT published beside it is what restores live
    -- data, and it can only paint because the bars are out of preview again (see UpdateAbsorbBar).
    -- A running sim's step wins over the placeholder (TS-2, docs/test-sim/2026-12-16): unlocking
    -- mid-session keeps the session, so the bars keep the step it painted until the next one.
    if NS.InPreview() and not (NS.SimShowsBars and NS.SimShowsBars()) then NS.PaintPlaceholder(unit) end

    NS.ApplyVisibility(unit)
    -- Closed AFTER ApplyVisibility on purpose: the appearance bucket is meant to answer "what does
    -- one full restyle of a bar cost", and in production a restyle always ends by re-evaluating
    -- visibility. Excluding it would understate the real call. `visibility` still records its own
    -- nested figure, so the two are separable in the report.
    if t0 then
        openBucket = prevBucket
        -- Third argument: the bucket THIS bracket ran inside, which is whatever was open when it
        -- started — nil today, since UpdateBarAppearance is an entry point.
        Perf.Note("appearance", debugprofilestop() - t0, openBucket)
    end
end

-- The `visibility` dropdown's own gate (options-ui-§15). Four states, where there used to be a
-- `showOnlyInCombat` boolean that could only ever answer two of them; the v5 migration
-- (core/Database.lua) carries an existing install across.
--
-- The combat test keys off UnitAffectingCombat("player"), NOT InCombatLockdown(). At
-- PLAYER_REGEN_DISABLED the client fires the event while InCombatLockdown() is still false —
-- secure-frame lockdown lags actual combat by a fraction of a second — so gating on lockdown hid
-- the bar exactly when it should appear. See docs/midnight-quirks.md.
--
-- An unrecognized value reads as "always", which is the honest answer for a hand-edited
-- SavedVariable: the alternative is a hidden addon with no visible cause.
local function visibilityAllows()
    local mode = NS.GetSetting("visibility")
    if mode == "never" then return false end
    if mode == "inCombat" then return not not UnitAffectingCombat("player") end
    if mode == "outOfCombat" then return not UnitAffectingCombat("player") end
    return true
end

-- Effective bar visibility, composed in order — the first false wins:
--   0. the lifecycle latch: is the addon stood down, for ANY reason (`disabled` or `perf`)
--   1. the per-unit `enabled` flag
--      (UNLOCKED answers true here, skipping 2 and 3; so does a RUNNING SIM, TS-2)
--   2. the `visibility` dropdown
--   3. for target/focus only, whether the unit exists
--
-- UNLOCKING skips exactly the two rungs that hide a bar the player has asked for: you unlock to see
-- and place the bars, and out of combat with no target those are the two that hide them. The rungs
-- above it still win, because a stood-down addon or a disabled bar is not something to preview.
--
-- A running sim skips the same two rungs (TS-2, docs/test-sim/2026-12-09), asked through
-- NS.SimShowsBars (modules/Sim.lua, read at call time: Sim loads after this file). The sim paints only
-- the bars this ladder shows (NS.PaintHold), so with visibility at Only in combat or Never its steps
-- played to an empty screen, and with no target only the Player bar moved. The flag is the host's,
-- not the session's IsActive, which stays true through the library's stop: the stop's VISIBILITY
-- pass must already see the bars hidden.
--
-- This rung used to read `NS.State.testMode`, and moving it onto the lock is what let the Test mode
-- row go (options-ui-§15). Unlocking previously made the bars draggable and painted the placeholder
-- on whatever was already visible, which left the player unable to place a target bar with no
-- target — the gap test mode existed to fill. One switch now does both halves.
--
-- STEP 0 IS WHAT THE OLD PERF SUSPENDED FLAG AND THE ADDON-WIDE `enabled` RUNG USED TO BE, and asking the
-- latch rather than the setting is what keeps this from being a draw gate. Reading the stored
-- `enabled` here was the shape slash-commands-§7 is named for: a boolean one rung of a show ladder
-- consults, with every registration still live behind it. Both reasons are now holds on ONE latch
-- (core/Lifecycle.lua), and by the time this rung answers false the registrations are already
-- gone. What the rung still buys is §7's other half — hiding enforced AT THE SOURCE — because a
-- combat transition, a target swap or a settings change would otherwise re-show a bar behind the
-- stand-down's back.
--
-- The addon-wide `enabled` and the three per-unit flags are still DIFFERENT settings, and
-- options-ui-§15 forbids conflating them: the first reaches this ladder only through the latch, the
-- second is which bars exist. This is not the pre-v4 `hidden` global coming back — that key was
-- dropped because nothing in the UI could clear it, which is exactly what a Master controls row is
-- not.
--
-- Step 3 uses UnitExists and nothing else. "Hide when the unit has no absorb" is NOT
-- implementable: UnitGetTotalAbsorbs returns a secret in restricted content and comparing it to
-- zero raises — the same constraint recorded in docs/scope.md for the audio-alert feature.
function NS.ShouldShowBar(unit)
    unit = unit or "player"
    if NS.IsStoodDown() then return false end
    if not NS.Units.IsEnabled(unit) then return false end
    if not NS.GetSetting("locked") then return true end
    if NS.SimShowsBars and NS.SimShowsBars() then return true end
    if not visibilityAllows() then return false end
    local token = NS.Units.Token(unit)
    if token ~= "player" and not UnitExists(token) then return false end
    return true
end

-- Which rung of the ShouldShowBar ladder decided the outcome, as a debug string. Extracted from
-- ApplyVisibility rather than left inline: the and/or chain is one branch per rung, and inlining it
-- put ApplyVisibility over `lizard`'s complexity threshold for what is only ever debug narration.
-- Mirrors the ladder's order exactly — if a rung is added there, add it here.
local function visibilityReason(unit)
    if NS.IsStoodDown() then
        return "stood down (" .. table.concat(NS.lifecycle:Holds(), ", ") .. ")"
    end
    if not NS.Units.IsEnabled(unit) then return "unit disabled" end
    if not NS.GetSetting("locked") then return "unlocked" end
    if NS.SimShowsBars and NS.SimShowsBars() then return "sim" end
    if not visibilityAllows() then
        return "visibility=" .. NS.SafeToString(NS.GetSetting("visibility"))
    end
    local token = NS.Units.Token(unit)
    if token ~= "player" and not UnitExists(token) then return "no unit" end
    return "always"
end

--- Read-only diagnostics seam (debug-logging-§14): the rung that decides `unit`'s bar right now, in
--- the same words the [Bar] transition line uses. Pure: it reads the ladder's inputs and writes
--- nothing, so the diagnostics report can print it without changing what it describes.
function NS.VisibilityReason(unit)
    return visibilityReason(unit or "player")
end

-- Module-local: last applied visibility per unit, the diagnostics record below. The [Bar] debug
-- line no longer reads it: that line is the console's DebugChanged gate, keyed per unit, so a
-- Clear() or a fresh enable re-arms it and the bar's state is restated on its next pass.
local dbgLastShown = {}

--- Read-only diagnostics seam: what ApplyVisibility last applied to `unit`'s bar (true shown,
--- false hidden), or nil before the first pass. Recorded on every pass whatever the debug flag, so
--- the report can set it against ShouldShowBar and against the frame's own IsShown.
function NS.LastAppliedVisibility(unit)
    return dbgLastShown[unit or "player"]
end
function NS.ApplyVisibility(unit)
    unit = unit or "player"
    local bar = NS.bars[unit]
    if not bar then return end
    local t0 = Perf.on and debugprofilestop()
    local show = NS.ShouldShowBar(unit)
    -- Inside the flag guard so neither the key nor the reason is built with logging off. The gate
    -- writes when the line changes, so a new reason for an unchanged state is a line too.
    if NS.State and NS.State.debug then
        NS.DebugLog.DebugChanged("bar:" .. unit, "Bar", "%s: %s (%s)", unit,
            show and "shown" or "hidden", visibilityReason(unit))
    end
    dbgLastShown[unit] = show
    -- Through the fader (LibKa0s#98, FF-2): a bar coming on screen fades in to its opacity and one
    -- leaving fades out before the real Hide; a bar shown again mid fade-out reverses from where it
    -- is. With the fade off, at 0 s or with no library, the plain Show or Hide. The bar is not a
    -- secure frame, so combat changes nothing here (the library ends every fade-out when combat starts).
    NS.Widgets.FadeSetShown(bar, show, addonName)
    -- A bar coming on screen carries the sim strip exactly while a session paints (TS-1,
    -- docs/test-sim/2026-12-16): a strip the stop left on a bar fading out goes when it comes back.
    if show then NS.SyncSimStrip(bar) end
    -- `openBucket` is "appearance" when UpdateBarAppearance called us and nil when the VISIBILITY
    -- message did, so the record reports containment where it happened and claims none where it did
    -- not. A hard-coded "appearance" here would be the same unverified declaration in a new place.
    if t0 then Perf.Note("visibility", debugprofilestop() - t0, openBucket) end
end

-- Repaint one bar's absorb value. Reads the raw (possibly "secret") UnitGetTotalAbsorbs value and
-- hands it straight to the C-side UI functions / AbbreviateNumbers — never through tonumber first.
--
-- Returns true when it actually painted, false on either early-out. modules/Timer.lua uses that to
-- count ONE repaint per coalesced pass rather than one per bar: the `[Combat] left: N events, M
-- repaints` rollup exists to show that the throttle coalesced, and N counts player events only, so
-- an M that scaled with the number of visible bars could exceed N and read as if the throttle were
-- amplifying work. A pass that painted nothing still counts nothing, same as before.
--
-- `parentBucket` is the perf bucket this paint is running inside, SUPPLIED BY THE CALLER rather
-- than named here. doRepaint (modules/Timer.lua) is the only caller that has one, and it hands
-- down "repaintPass" only while its own bracket is open; every other reach -- a test, a future
-- direct call -- passes nothing and the note then claims no containment. Hard-coding
-- "repaintPass" at the Note below would be the same unverified declaration core/PerfSetup.lua
-- already makes, moved one file over, and performance-§3 asks the third argument to CHECK
-- that declaration, not to repeat it.
function NS.UpdateAbsorbBar(unit, parentBucket)
    unit = unit or "player"
    local bar = NS.bars[unit]
    if not bar then return false end

    if not NS.ShouldShowBar(unit) then
        return false
    end

    -- /at debug hold paints a fake value and sets testHoldUntil so this doesn't immediately overwrite it.
    if (NS.testHoldUntil or 0) > GetTime() then
        return false
    end

    -- The other half of preview mode (preview-mode). Unlocked means the user is positioning the
    -- bars, so the appearance pass has painted
    -- the placeholder onto every one of them (NS.InPreview), and a live
    -- paint landing afterwards would replace it with an empty strip reading 0, which is the exact
    -- "nothing to grab" the placeholder exists to prevent.
    --
    -- Every REPAINT fans out over all three bars (modules/Timer.lua), and the panel publishes one
    -- whenever a bar is enabled, the addon-wide switch flips or the visibility mode changes -- so
    -- letting the live paint win made the placeholder depend on which row the user last touched:
    -- unchecking a bar left the other two reading "Absorb", rechecking it turned all three back
    -- into empty strips. Skipping here is the single seam, and it holds for absorb events and
    -- throttle ticks as well as for the panel.
    --
    -- Returns false, like the hold above: a bar that did not paint is not a repaint, so the
    -- [Combat] rollup's count is unaffected.
    if NS.InPreview() then
        return false
    end

    local t0 = Perf.on and debugprofilestop()

    -- Both reads are secret in combat, and a truth test on one (`x or 0`) is contested
    -- (client-quirks-§2, §6): compare with nil until it is probed.
    -- The bar's own kind (AT-8): UnitGetTotalAbsorbs, or UnitGetTotalHealAbsorbs on a heal-absorb
    -- bar, on its client unit (NS.Units.Amount). The same pass-through-only discipline either way.
    local totalAbsorb = NS.Units.Amount(unit)
    if totalAbsorb == nil then totalAbsorb = 0 end
    -- The bar maximum (AT-15, issue #15): the unit's max health by default, else the bar's own
    -- Custom maximum or Share of max health. NS.ResolveBarMax reads UnitHealthMax itself, and not
    -- at all in custom mode; a secret max health comes back untouched, so it only reaches the C side.
    local scale = NS.ResolveBarMax(unit)

    NS.ApplyBarAlpha(bar, unit)
    bar.statusBar:SetMinMaxValues(0, scale)
    bar.statusBar:SetValue(totalAbsorb)
    bar.valueText:SetText(AbbreviateNumbers(totalAbsorb))

    -- Bracket opened AFTER the early-outs, so `paintBar` counts only passes that actually painted.
    -- A bucket whose call count included skipped bars would make ms/call meaningless.
    --
    -- Third argument: the bucket THIS paint ran inside, as the `appearance` and `visibility`
    -- brackets above already report theirs. It is the caller's `parentBucket` and not this
    -- module's `openBucket` upvalue because the containment being recorded crosses a module
    -- boundary -- doRepaint's bracket is opened in modules/Timer.lua, which this file's upvalue
    -- cannot see.
    if t0 then Perf.Note("paintBar", debugprofilestop() - t0, parentBucket) end
    return true
end

--- Repaint one bar's four colors and nothing else (FB-AT-01). A target or focus swap changes whose
--- class the bar takes (options-ui-§17: repaint when the unit changes), and the appearance pass
--- above is the only other place they are set; a swap must not cost a full re-backdrop.
function NS.ApplyBarColors(unit)
    local bar = NS.bars and NS.bars[unit]
    if not bar then return end
    bar.statusBar:SetStatusBarColor(NS.GetBarColor(unit))
    bar:SetBackdropColor(NS.GetBgColor(unit))
    if bar.border then bar.border:SetBackdropBorderColor(NS.GetBorderColor(unit)) end
    if bar.valueText then bar.valueText:SetTextColor(NS.GetFontColor(unit)) end
end

-- Bus subscriptions (architecture-§4). This module owns the SOLE subscription to each of the
-- appearance / visibility / position notifications; the settings, event, and lifecycle layers
-- publish them instead of calling these functions across the module boundary. All three register
-- on Display's own bus target, so no two receivers ever share a table (anti-pattern #32).
-- Handlers look the functions up on NS at dispatch time so a test can stub e.g. NS.ApplyVisibility,
-- and fan out over every unit so the messages stay payload-free.
NS.Display = NS.Display or {}
if NS.NewBusTarget then
    local ev = NS.NewBusTarget()
    NS.Display.__ev = ev
    -- `ev` is a TRACKED target (core/Bus.lua, LibKa0s-Bus-1.0): it is a file-local, so the bus
    -- record is the only thing that can reach these subscriptions to unregister them when the
    -- addon stands down (slash-commands-§7).
    ev:RegisterMessage(NS.MSG.APPEARANCE, function()
        NS.ForEachUnit(function(unit) NS.UpdateBarAppearance(unit) end)
        -- A running sim's step, on a bar this pass showed or whose maximum it changed (TS-4).
        if NS.RepaintSimStep then NS.RepaintSimStep() end
    end)
    ev:RegisterMessage(NS.MSG.VISIBILITY, function()
        NS.ForEachUnit(function(unit) NS.ApplyVisibility(unit) end)
    end)
    ev:RegisterMessage(NS.MSG.POSITION, function()
        NS.ForEachUnit(function(unit) NS.RestoreBarPosition(unit) end)
    end)
end
