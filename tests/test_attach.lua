-- tests/test_attach.lua -- a bar attached to another frame (AT-6, issue #6).
--
-- The owner's ruling: a bar can sit on another frame, picked with LibKa0s' frame picker
-- (WidgetsFramePick minor 1), with both anchor points and the offsets. modules/Attach.lua owns the
-- name, the resolve, the guarded geometry and the pick; settings/Appearance.lua draws the
-- Size and position > Attach rows; modules/Display.lua anchors the bar; modules/Bar.lua's drop
-- measures an attached bar against its frame.
--
-- The geometry here is the client's GetRect in each frame's own units and GetEffectiveScale, set by
-- rawset on the frames a case uses and put back after.

local T = _G.AT_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local TARGET = "ATTestAttachTarget"

--- A named frame at `left, bottom` (own units), `w` x `h`, scale `s`, published as a global.
local function namedFrame(name, left, bottom, w, h, s)
  local f = M.CreateFrame("Frame", nil, M.UIParent)
  rawset(f, "GetRect", function() return left, bottom, w, h end)
  rawset(f, "GetEffectiveScale", function() return s or 1 end)
  M[name] = f
  rawset(_G, name, f)
  return f
end

local function dropNamed(name)
  M[name] = nil
  rawset(_G, name, nil)
end

--- Record `bar`'s SetPoint calls; answers the log and an undo.
local function recordPoints(bar)
  local log = {}
  rawset(bar, "SetPoint", function(_, p, rel, rp, x, y)
    log[#log + 1] = { point = p, rel = rel, relPoint = rp, x = x, y = y }
  end)
  rawset(bar, "ClearAllPoints", function() end)
  return log, function()
    rawset(bar, "SetPoint", nil)
    rawset(bar, "ClearAllPoints", nil)
  end
end

local saved
local function guarded(fn)
  saved = {}
  for _, unit in ipairs(NS.Units.LIST) do
    saved[unit] = NS.db.profile.units[unit].position
    NS.db.profile.units[unit].position = nil
  end
  local ok, err = pcall(fn)
  for unit, pos in pairs(saved) do NS.db.profile.units[unit].position = pos end
  dropNamed(TARGET)
  local bar = NS.bars.target
  for _, k in ipairs({ "GetRect", "GetEffectiveScale", "SetPoint", "ClearAllPoints",
                       "StopMovingOrSizing" }) do
    rawset(bar, k, nil)
  end
  NS.bus:SendMessage(NS.MSG.POSITION)
  if not ok then error(err, 0) end
end

-- ── names ─────────────────────────────────────────────────────────────────────────────────────

-- red under: a typed name stored with its spaces, an own frame accepted (two bars could attach
-- to each other in a loop), or no length cap.
test("attach: a name is trimmed, and this addon's own frames and over-long names are refused", function()
  assertEqual(NS.Attach.Normalize("  PlayerFrame "), "PlayerFrame")
  assertEqual(NS.Attach.Normalize(nil), "")
  assertTrue(NS.Attach.ValidName(""), "empty is the screen")
  assertTrue(NS.Attach.ValidName("PlayerFrame"))
  local ok, why = NS.Attach.ValidName("AbsorbTrackerTargetFrame")
  assertTrue(not ok and why:find("own frames", 1, true) ~= nil, "an own frame is refused, saying why")
  assertTrue(not NS.Attach.ValidName(("x"):rep(NS.Attach.MAX_NAME + 1)), "too long is refused")
end)

-- ── the rows ──────────────────────────────────────────────────────────────────────────────────

-- red under: rows missing, moved off Size and position > Attach, mirrored, or a point row whose
-- choices are not the library's nine.
test("attach rows: Attach to frame and both anchor points per unit, under Size and position > Attach", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local p = "units." .. unit .. ".position."
    local name = NS.FindSchemaRow(p .. "relativeTo")
    assertTrue(name ~= nil, unit .. " has an Attach to frame row")
    assertEqual(name.label, "Attach to frame")
    assertEqual(name.dialogControl, "EditBox")
    assertEqual(name.subgroup, "Attach")
    assertEqual(name.group, "Size and position")
    assertTrue(name.alwaysPerUnit, "never part of the link")
    for key, label in pairs({ relPoint = "Frame anchor point", point = "Bar anchor point" }) do
      local row = NS.FindSchemaRow(p .. key)
      assertTrue(row ~= nil, unit .. " has a " .. label .. " row")
      assertEqual(row.label, label)
      assertEqual(row.subgroup, "Attach")
      assertTrue(row.alwaysPerUnit, "never part of the link")
      assertEqual(#row.values, 9, "the nine points")
      assertEqual(row.values[1].value, "TOPLEFT")
      assertEqual(row.values[1].text, "Top left", "labeled by the library's ANCHOR_POINT_LABELS")
    end
  end
  assertTrue(NS.AttachPairWith["units.player.position.relativeTo"] ~= nil,
    "Pick a frame is Attach to frame's paired button")
end)

-- red under: a pick that keeps no name, an attach that moves the bar on screen, or a bar that is
-- not anchored to its frame.
test("attach: attaching keeps the bar where it is and anchors it to the frame", function()
  guarded(function()
    namedFrame(TARGET, 100, 200, 50, 40, 1)
    assertEqual(NS.Widgets.ResolveFrame(TARGET), M[TARGET], "the library resolves the test frame")
    local bar = NS.bars.target
    -- The bar's center at (300, 500) on a scale-1 screen.
    rawset(bar, "GetRect", function() return 250, 490, 100, 20 end)
    rawset(bar, "GetEffectiveScale", function() return 1 end)
    NS.Units.SetPosition("target", { point = "CENTER", relPoint = "CENTER", x = 40, y = 50 })
    local log, undo = recordPoints(bar)
    local ok, err = pcall(NS.SetByPath, "units.target.position.relativeTo", "  " .. TARGET .. " ")
    undo()
    if not ok then error(err, 0) end
    local pos = NS.Units.Position("target")
    assertEqual(pos.relativeTo, TARGET, "the trimmed name is stored")
    -- The frame's center is (125, 220): the bar's (300, 500) is 175 right of it and 280 above.
    assertEqual(pos.x, 175, "x is measured from the frame")
    assertEqual(pos.y, 280, "y is measured from the frame")
    local last = log[#log]
    assertTrue(last ~= nil and last.rel == M[TARGET], "the bar is anchored to the frame")
    assertEqual(last.x, 175)
    assertEqual(NS.GetSetting("units.target.position.relativeTo"), TARGET, "the row reads it back")
  end)
end)

-- red under: offsets measured in screen pixels rather than the bar's own units.
test("attach: offsets are in the bar's own units when the two scales differ", function()
  guarded(function()
    namedFrame(TARGET, 0, 0, 100, 100, 2)          -- its center at (100, 100) on the screen
    local bar = NS.bars.target
    rawset(bar, "GetRect", function() return 140, 90, 20, 20 end)   -- center (150, 100) x 0.5
    rawset(bar, "GetEffectiveScale", function() return 0.5 end)    -- = (75, 50) on the screen
    local x, y = NS.Attach.OffsetsTo(bar, "CENTER", M[TARGET], "CENTER")
    assertEqual(x, -50, "(75 - 100) / 0.5")
    assertEqual(y, -100, "(50 - 100) / 0.5")
  end)
end)

-- red under: a secret or failing rect read used in arithmetic (it raises on Retail).
test("attach: an unreadable rect keeps the offsets as they were", function()
  guarded(function()
    namedFrame(TARGET, 0, 0, 100, 100, 1)
    rawset(M[TARGET], "GetRect", function() error("secret") end)
    local bar = NS.bars.target
    rawset(bar, "GetRect", function() return 0, 0, 10, 10 end)
    rawset(bar, "GetEffectiveScale", function() return 1 end)
    assertEqual(NS.Attach.OffsetsTo(bar, "CENTER", M[TARGET], "CENTER"), nil, "nothing guessed")
    NS.Units.SetPosition("target", { point = "TOP", relPoint = "BOTTOM", x = 7, y = -3 })
    NS.SetByPath("units.target.position.relativeTo", TARGET)
    local pos = NS.Units.Position("target")
    assertEqual(pos.relativeTo, TARGET)
    assertEqual(pos.x, 7, "x kept")
    assertEqual(pos.y, -3, "y kept")
    assertEqual(pos.point, "TOP", "the points kept")
    assertEqual(pos.relPoint, "BOTTOM")
  end)
end)

-- red under: a missing target that raises, or a bar left nowhere while it is missing.
test("attach: a frame that is not loaded yet leaves the bar on the screen, then Refresh attaches it", function()
  guarded(function()
    NS.Units.SetPosition("target", { point = "CENTER", relPoint = "CENTER", x = 10, y = 20,
      relativeTo = TARGET })
    local bar = NS.bars.target
    local log, undo = recordPoints(bar)
    local lines = {}
    local savedDebug = NS.State.debug
    NS.State.debug = true
    local before = #NS.DebugLog.buffer
    local ok, err = pcall(function()
      NS.RestoreBarPosition("target")
      assertEqual(log[#log].rel, M.UIParent, "on the screen while the frame is missing")
      assertEqual(log[#log].x, 10, "at its stored offsets")
      namedFrame(TARGET, 0, 0, 10, 10, 1)
      NS.Attach.Refresh()
      for i = before + 1, #NS.DebugLog.buffer do lines[#lines + 1] = NS.DebugLog.buffer[i] end
    end)
    NS.State.debug = savedDebug
    undo()
    if not ok then error(err, 0) end
    assertEqual(log[#log].rel, M[TARGET], "Refresh anchored it once the frame loaded")
    local joined = table.concat(lines, " | ")
    assertTrue(joined:find("not found", 1, true) ~= nil, "one [Bar] line says it is missing: " .. joined)
    assertTrue(joined:find("attached to " .. TARGET, 1, true) ~= nil, "and one says it attached")
  end)
end)

-- red under: a re-resolve that re-anchors mid-fight.
test("attach: Refresh in combat waits for the end of combat", function()
  guarded(function()
    NS.Units.SetPosition("target", { point = "CENTER", relPoint = "CENTER", x = 0, y = 0,
      relativeTo = TARGET })
    NS.RestoreBarPosition("target")
    namedFrame(TARGET, 0, 0, 10, 10, 1)
    local bar = NS.bars.target
    local log, undo = recordPoints(bar)
    local savedCombat = M.InCombatLockdown
    M.InCombatLockdown = function() return true end
    local ok, err = pcall(NS.Attach.Refresh)
    M.InCombatLockdown = savedCombat
    if not ok then undo(); error(err, 0) end
    assertEqual(#log, 0, "nothing moved in combat")
    NS.addon:OnLeaveCombat()
    undo()
    assertTrue(#log > 0 and log[#log].rel == M[TARGET], "attached when combat ended")
  end)
end)

-- red under: an attach written in combat.
test("attach: Attach to frame refuses a write in combat and an own frame", function()
  guarded(function()
    local savedCombat = M.InCombatLockdown
    M.InCombatLockdown = function() return true end
    local ok = NS.SetByPath("units.player.position.relativeTo", "PlayerFrame")
    M.InCombatLockdown = savedCombat
    assertTrue(not ok, "refused in combat")
    assertEqual(NS.Units.Position("player"), nil, "nothing stored")
    assertTrue(not NS.SetByPath("units.player.position.relativeTo", "AbsorbTrackerFrame"),
      "an own frame is refused")
    assertEqual(NS.Units.Position("player"), nil, "nothing stored")
  end)
end)

-- red under: an anchor-point write that drops the attachment or the offsets.
test("attach: an anchor point keeps the frame and the offsets", function()
  guarded(function()
    NS.Units.SetPosition("focus", { point = "CENTER", relPoint = "CENTER", x = 4, y = 5,
      relativeTo = TARGET })
    NS.SetByPath("units.focus.position.relPoint", "TOP")
    NS.SetByPath("units.focus.position.point", "BOTTOM")
    local pos = NS.Units.Position("focus")
    assertEqual(pos.relPoint, "TOP")
    assertEqual(pos.point, "BOTTOM")
    assertEqual(pos.relativeTo, TARGET, "still attached")
    assertEqual(pos.x, 4)
    assertEqual(pos.y, 5)
    assertTrue(not NS.SetByPath("units.focus.position.point", "MIDDLE"), "a point outside the nine is refused")
    -- An offset write keeps the attachment too, even at the screen's stacked default.
    local _, _, sx, sy = NS.DefaultPosition("focus")
    NS.SetByPath("units.focus.position.point", "CENTER")
    NS.SetByPath("units.focus.position.relPoint", "CENTER")
    NS.SetByPath("units.focus.position.x", sx)
    NS.SetByPath("units.focus.position.y", sy)
    assertEqual(NS.Units.Position("focus").relativeTo, TARGET, "an attached bar is never cleared to the stack")
  end)
end)

-- red under: a drop that stores the client's screen anchor for an attached bar (it would detach).
test("attach: dragging an attached bar measures the drop against its frame", function()
  guarded(function()
    namedFrame(TARGET, 100, 100, 100, 100, 1)       -- TOPRIGHT at (200, 200)
    NS.Units.SetPosition("target", { point = "BOTTOMLEFT", relPoint = "TOPRIGHT", x = 0, y = 0,
      relativeTo = TARGET })
    local bar = NS.bars.target
    rawset(bar, "GetRect", function() return 230, 210, 100, 20 end)   -- BOTTOMLEFT at (230, 210)
    rawset(bar, "GetEffectiveScale", function() return 1 end)
    rawset(bar, "StopMovingOrSizing", function() end)
    local log, undo = recordPoints(bar)
    local ok, err = pcall(bar.__fire, bar, "OnDragStop")
    undo()
    if not ok then error(err, 0) end
    local pos = NS.Units.Position("target")
    assertEqual(pos.relativeTo, TARGET, "still attached")
    assertEqual(pos.point, "BOTTOMLEFT", "the stored points kept")
    assertEqual(pos.x, 30)
    assertEqual(pos.y, 10)
    assertTrue(log[#log].rel == M[TARGET], "and put back on the frame")
  end)
end)

-- red under: a reset that leaves a bar attached (it would not return to the stack).
test("attach: Reset unit position detaches the bar", function()
  guarded(function()
    NS.Units.SetPosition("target", { point = "TOP", relPoint = "BOTTOM", x = 3, y = 4,
      relativeTo = TARGET })
    NS.Helpers.ResetUnitPosition("target")
    assertEqual(NS.Units.Position("target"), nil, "back on the stacked default, detached")
  end)
end)

-- red under: a picker started for the wrong owner (it would offer this addon's own bars), or a
-- pick that stores nothing.
test("attach: Pick a frame runs the library's picker for this addon and stores the pick", function()
  guarded(function()
    local W, got = NS.Widgets, nil
    local savedPick = W.FramePick
    W.FramePick = function(spec) got = spec; return true end
    local ok, err = pcall(NS.Attach.Pick, "target")
    W.FramePick = savedPick
    if not ok then error(err, 0) end
    assertEqual(got.owner, "AbsorbTracker", "its own frames are refused by the default prefix")
    namedFrame(TARGET, 0, 0, 10, 10, 1)
    local cf = M.DEFAULT_CHAT_FRAME
    local old = rawget(cf, "AddMessage")
    cf.AddMessage = function() end
    local okPick, errPick = pcall(got.onPick, TARGET, M[TARGET])
    cf.AddMessage = old
    if not okPick then error(errPick, 0) end
    assertEqual(NS.Units.Position("target").relativeTo, TARGET, "the pick is stored")
  end)
end)

-- red under: the pairWith table not handed to the page, so the button is never drawn.
test("attach rows: the Size and position tab draws Attach to frame with Pick a frame beside it", function()
  guarded(function()
    local p = M.__subcategories["Appearance"]
    p:Show(); p:__fire("OnShow")
    -- Unlinked, or the linked notice replaces the tab's rows.
    local c = NS.db.profile.units.target
    local mirror = c.mirror
    c.mirror = false
    local ctx = NS.Helpers.__lastUnitCtx
    ctx.unit, ctx.activeTab = "target", nil
    NS.Helpers.RenderUnitPanel(ctx, "appearance")
    c.mirror = mirror
    local function find(pred)
      local function walk(w)
        for _, child in ipairs(w.children or {}) do
          if pred(child) then return child end
          local hit = walk(child)
          if hit then return hit end
        end
      end
      return walk(ctx.scroll)
    end
    local btn = find(function(w) return w.type == "Button" and w.text == "Pick a frame" end)
    assertTrue(btn ~= nil, "a Pick a frame button on the Size and position tab")
    assertTrue(find(function(w) return w.type == "EditBox" end) ~= nil, "beside the Attach to frame box")
    ctx.unit = "player"
    NS.Helpers.RenderUnitPanel(ctx, "appearance")
    p:Hide()
  end)
end)

-- red under: a detach of a bar that was never attached storing a position (it would stop following
-- the stack).
test("attach: clearing Attach to frame on a bar on the screen stores nothing", function()
  guarded(function()
    NS.SetByPath("units.target.position.relativeTo", "")
    assertEqual(NS.Units.Position("target"), nil, "still on its stacked default")
  end)
end)
