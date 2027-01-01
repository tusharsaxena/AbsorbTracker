local T = _G.AT_TEST
local NS = T.NS
local test, assertEqual, assertTrue =
  T.test, T.assertEqual, T.assertTrue

-- Appearance > Size and position > Position (ATF-03, owner 2026-11-23: "Add "psoition" settings in
-- appearance > bar just below size sub section - allows faine control of every bar"). The settings
-- rework of 2026-12-09 (D1) moved Size and Position together onto their own first tab; Position
-- still sits directly under Size.
--
-- The rows are H.PositionBlock's (OptionsCompose minor 15): X offset, Y offset and the reset button
-- (worded Reset unit position through its `resetText`, settings rework 2026-12-09),
-- per unit, directly after Size. Each row keeps its path (`units.<unit>.position.x` / `.y`) and
-- reads and writes the bar's real position through its own get and set: the stored offset, or the
-- stacked default's while nothing is stored. A slider moves the bar live, a drag moves the slider,
-- and a reset puts the bar back in the stack.

local function panel() return T.mocks.__subcategories["Appearance"] end

--- Depth-first over the page's scroll: the first widget `pred` accepts.
local function find(ctx, pred)
  local function walk(w)
    for _, child in ipairs(w.children or {}) do
      if pred(child) then return child end
      local hit = walk(child)
      if hit then return hit end
    end
  end
  return walk(ctx.scroll)
end

local function slider(ctx, label)
  return find(ctx, function(w) return w.type == "Slider" and w.labelText == label end)
end

local function button(ctx, text)
  return find(ctx, function(w) return w.type == "Button" and w.text == text end)
end

--- Open Appearance on `unit`, unlinked, on its first tab, Size and position. Answers the ctx.
local function open(unit)
  local p = panel()
  p:Show(); p:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  ctx.unit, ctx.activeTab = unit, nil
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
  return ctx
end

local saved
local function begin()
  saved = {}
  for _, unit in ipairs(NS.Units.LIST) do
    local c = NS.db.profile.units[unit]
    saved[unit] = { position = c.position, mirror = c.mirror }
    c.position = nil
    if unit ~= "player" then c.mirror = false end
  end
end

local function finish()
  for unit, s in pairs(saved) do
    local c = NS.db.profile.units[unit]
    c.position, c.mirror = s.position, s.mirror
  end
  NS.bus:SendMessage(NS.MSG.POSITION)
  -- Park the Appearance page back on the player only when one was built. A case that never
  -- opened it, run with no earlier suite having opened it either (a --jobs shard), has none.
  local ctx = NS.Helpers.__lastUnitCtx
  if ctx then
    ctx.unit, ctx.activeTab = "player", nil
    NS.Helpers.RenderUnitPanel(ctx, "appearance")
  end
  panel():Hide()
end

local function guarded(fn)
  begin()
  local ok, err = pcall(fn)
  finish()
  if not ok then error(err, 0) end
end

-- red under: no Position rows, rows that sit anywhere but straight after Size, or rows of the
-- wrong kind (a stored number with no 1 px step, or one the mirror would answer for).
test("position rows: X and Y offset per unit, under Size and position > Position, on a 1 px step", function()
  for _, unit in ipairs(NS.Units.LIST) do
    for _, axis in ipairs({ "x", "y" }) do
      local row = NS.FindSchemaRow("units." .. unit .. ".position." .. axis)
      assertTrue(row ~= nil, unit .. " has a " .. axis .. " row")
      assertEqual(row.type, "number", axis .. " is a number row")
      assertEqual(row.page, "appearance")
      assertEqual(row.group, "Size and position")
      assertEqual(row.subgroup, "Position")
      assertEqual(row.unit, unit, "tagged with its unit, so the picker filters it")
      assertEqual(row.step, 1, "a 1 px step")
      assertEqual(row.label, axis == "x" and "X offset" or "Y offset")
      assertTrue(row.alwaysPerUnit, "position is never mirrored")
      assertTrue(type(row.get) == "function" and type(row.set) == "function",
        "it reads and writes the bar's position table")
      assertEqual(row.commitOn, "change", "a drag of the slider moves the bar while it drags")
    end
  end
end)

test("position rows: they read the stacked default while nothing is stored", function()
  guarded(function()
    for _, unit in ipairs(NS.Units.LIST) do
      local _, _, x, y = NS.DefaultPosition(unit)
      assertEqual(NS.GetSetting("units." .. unit .. ".position.x"), x, unit .. " x")
      assertEqual(NS.GetSetting("units." .. unit .. ".position.y"), y, unit .. " y")
    end
  end)
end)

-- red under: a set that stores only the one axis (the bar would anchor to nil), or one that
-- publishes no POSITION (the bar would not move until the next reload).
test("position rows: a write stores the whole position and moves the bar live", function()
  guarded(function()
    local moved = {}
    local orig = NS.RestoreBarPosition
    NS.RestoreBarPosition = function(unit) moved[unit] = true; return orig(unit) end
    local ok, err = pcall(NS.SetByPath, "units.target.position.x", 40)
    NS.RestoreBarPosition = orig
    if not ok then error(err, 0) end
    local _, _, _, y = NS.DefaultPosition("target")
    local pos = NS.Units.Position("target")
    assertEqual(pos.point, "CENTER")
    assertEqual(pos.relPoint, "CENTER")
    assertEqual(pos.x, 40, "the axis written")
    assertEqual(pos.y, y, "the other axis kept where the bar was")
    assertTrue(moved.target, "the bar re-anchored")
    assertEqual(NS.Units.Position("focus"), nil, "no other bar's position was written")
  end)
end)

test("position rows: a write keeps the anchor a drag stored", function()
  guarded(function()
    NS.Units.SetPosition("focus", { point = "TOPLEFT", relPoint = "TOPLEFT", x = 100, y = -50 })
    assertEqual(NS.GetSetting("units.focus.position.y"), -50, "reads the stored offset")
    NS.SetByPath("units.focus.position.y", -60)
    local pos = NS.Units.Position("focus")
    assertEqual(pos.point, "TOPLEFT")
    assertEqual(pos.relPoint, "TOPLEFT")
    assertEqual(pos.x, 100)
    assertEqual(pos.y, -60)
  end)
end)

test("position rows: the Size and position tab draws them, and a slider writes the bar's position", function()
  guarded(function()
    local ctx = open("target")
    local sx = slider(ctx, "X offset")
    assertTrue(sx ~= nil, "an X offset slider on the Size and position tab")
    assertTrue(slider(ctx, "Y offset") ~= nil, "and a Y offset slider")
    assertEqual(sx.value, 0, "the slider shows where the bar is")
    sx:__fire("OnMouseUp", -25)
    assertEqual(NS.Units.Position("target").x, -25, "the release committed the offset")
  end)
end)

-- red under: a drag that saves the position and leaves the open panel's sliders where they were.
test("position rows: dragging the bar moves its sliders", function()
  guarded(function()
    local ctx = open("target")
    local bar = NS.bars.target
    rawset(bar, "GetPoint", function() return "CENTER", UIParent, "CENTER", 12, 34 end)
    rawset(bar, "StopMovingOrSizing", function() end)
    local ok, err = pcall(bar.__fire, bar, "OnDragStop")
    rawset(bar, "GetPoint", nil)
    rawset(bar, "StopMovingOrSizing", nil)
    if not ok then error(err, 0) end
    assertEqual(slider(ctx, "X offset").value, 12, "X follows the drop")
    assertEqual(slider(ctx, "Y offset").value, 34, "Y follows the drop")
  end)
end)

test("position rows: Reset unit position puts this bar back in the stack, and only this one", function()
  guarded(function()
    NS.Units.SetPosition("player", { point = "CENTER", relPoint = "CENTER", x = 5, y = 5 })
    NS.Units.SetPosition("target", { point = "CENTER", relPoint = "CENTER", x = 7, y = 7 })
    local ctx = open("target")
    local btn = button(ctx, "Reset unit position")
    assertTrue(btn ~= nil, "a Reset unit position button under the block")
    btn:__fire("OnClick")
    assertEqual(NS.Units.Position("target"), nil, "the target is back on its stacked default")
    assertTrue(NS.Units.Position("player") ~= nil, "the player bar kept its place")
    local _, _, _, y = NS.DefaultPosition("target")
    assertEqual(slider(ctx, "Y offset").value, y, "the slider follows the reset")
  end)
end)

test("position rows: the page's Defaults puts every bar back in the stack", function()
  guarded(function()
    for _, unit in ipairs(NS.Units.LIST) do
      NS.Units.SetPosition(unit, { point = "CENTER", relPoint = "CENTER", x = 9, y = 9 })
    end
    local ctx = open("player")
    panel().defaultsOnClick()
    for _, unit in ipairs(NS.Units.LIST) do
      assertEqual(NS.Units.Position(unit), nil, unit .. " is back on its stacked default")
    end
    assertEqual(slider(ctx, "X offset").value, 0, "the slider follows")
  end)
end)

-- A position is never part of the link, so a linked unit's tab keeps its Position rows and drops the
-- linked ones (D-2 of the settings review of 2026-12-30; until then the hint replaced them all).
-- red under: a linked unit's tab drawing the hint alone, or the Size rows left over it. The unlinked
-- half comes first, so the case cannot pass on a page that draws no Size rows at all.
test("position rows: a linked unit's Size and position tab keeps Position and its reset, without Size", function()
  guarded(function()
    local ctx = open("focus")
    assertTrue(slider(ctx, "X offset") ~= nil, "precondition: an unlinked focus draws them")
    assertTrue(slider(ctx, "Bar width (px)") ~= nil, "precondition: and the Size rows")
    NS.db.profile.units.focus.mirror = true
    ctx = open("focus")
    assertTrue(slider(ctx, "X offset") ~= nil, "the Position rows stay on a linked unit")
    assertTrue(button(ctx, "Reset unit position") ~= nil, "and so does the reset button")
    assertEqual(slider(ctx, "Bar width (px)"), nil, "the Size rows come from the Player bar")
  end)
end)

test("position rows: /at set moves a bar", function()
  guarded(function()
    NS.Slash:OnSlash("set units.player.position.y 120")
    local pos = NS.Units.Position("player")
    assertTrue(pos ~= nil and pos.y == 120, "the CLI wrote the player's Y offset")
  end)
end)

-- red under: a set that stores a position equal to the stacked default (the bar would stop
-- following the stack when the player bar's height changes), or a row with no default for
-- `/at reset` and the Defaults walk to apply.
test("position rows: a write back onto the stacked default clears the position", function()
  guarded(function()
    NS.SetByPath("units.target.position.x", 40)
    assertTrue(NS.Units.Position("target") ~= nil, "precondition: stored")
    NS.Slash:OnSlash("reset units.target.position.x")
    assertEqual(NS.Units.Position("target"), nil, "back on the stack, nothing stored")
    local _, _, _, y = NS.DefaultPosition("target")
    assertEqual(NS.FindSchemaRow("units.target.position.y").default, y,
      "the row's default is the stacked default's axis")
  end)
end)

-- architecture-§5's "A row wins": a drag that writes a field a row addresses is a schema-row write
-- and goes through the helper. Since ATF-03 the Position rows address the offsets, so a drop
-- writes them through NS.SetByPath; only the anchor point, which no row addresses, stays the
-- drag's own geometry (core/Units.lua Units.SetAnchor).
-- red under: a drag-stop that stores the offsets with Units.SetPosition, past the seam.
test("position rows: a drag writes its offsets through the schema seam", function()
  guarded(function()
    local bar = NS.bars.focus
    local seen = {}
    local origSet = NS.SetByPath
    NS.SetByPath = function(path, value, ...)
      seen[#seen + 1] = path
      return origSet(path, value, ...)
    end
    rawset(bar, "GetPoint", function() return "TOPLEFT", UIParent, "TOPLEFT", 300, -200 end)
    rawset(bar, "StopMovingOrSizing", function() end)
    local ok, err = pcall(bar.__fire, bar, "OnDragStop")
    NS.SetByPath = origSet
    rawset(bar, "GetPoint", nil)
    rawset(bar, "StopMovingOrSizing", nil)
    if not ok then error(err, 0) end
    assertEqual(table.concat(seen, ","), "units.focus.position.x,units.focus.position.y",
      "the two offsets, through the seam")
    local pos = NS.Units.Position("focus")
    assertEqual(pos.point, "TOPLEFT", "the drop's anchor")
    assertEqual(pos.relPoint, "TOPLEFT")
    assertEqual(pos.x, 300)
    assertEqual(pos.y, -200)
  end)
end)

test("position rows: Reset unit position writes through the schema seam too", function()
  guarded(function()
    NS.Units.SetPosition("focus", { point = "TOPLEFT", relPoint = "TOPLEFT", x = 300, y = -200 })
    local seen = 0
    local origApply = NS.ApplyDefault
    NS.ApplyDefault = function(row, ...)
      if row.path:find("^units%.focus%.position%.") then seen = seen + 1 end
      return origApply(row, ...)
    end
    local ok, err = pcall(NS.Helpers.ResetUnitPosition, "focus")
    NS.ApplyDefault = origApply
    if not ok then error(err, 0) end
    assertEqual(seen, 2, "both offsets reset to their default through the seam")
    assertEqual(NS.Units.Position("focus"), nil, "and the bar is back on the stack")
  end)
end)
