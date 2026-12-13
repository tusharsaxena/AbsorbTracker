local T = _G.AT_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

-- The Border offset (AT-3, issue #3): how far each bar's border sits from the bar's edge, positive
-- outward and negative inward. units.<unit>.borderOffset, read through NS.GetBorderOffset
-- (core/Data.lua), placed by NS.PlaceBarBorder (modules/Bar.lua) at creation and on every
-- appearance pass, and measured by the drag handle through NS.BarOuterFrame.

local C = NS.Constants

--- Run `body` with `unit`'s stored keys set from `vals` (and its link flag from `mirror`), put
--- back however it ends.
local function withStored(unit, vals, mirror, body)
  local cfg = NS.db.profile.units[unit]
  local saved = {}
  for k, v in pairs(vals) do saved[k] = cfg[k]; cfg[k] = v end
  local savedMirror = cfg.mirror
  if mirror ~= nil then cfg.mirror = mirror end
  local ok, err = pcall(body)
  for k in pairs(vals) do cfg[k] = saved[k] end
  cfg.mirror = savedMirror
  if not ok then error(err, 0) end
end

--- A stand-in bar for `unit` that records its border's points and its own clamp insets.
local function probeBar(unit)
  local border = { points = {} }
  function border.ClearAllPoints(self) self.points = {} end
  function border.SetPoint(self, p, rel, relP, x, y)
    self.points[#self.points + 1] = { p = p, rel = rel, relP = relP, x = x, y = y }
  end
  local bar = { unit = unit, border = border }
  function bar.SetClampRectInsets(self, l, r, t, b) self.insets = { l, r, t, b } end
  return bar
end

-- ── the getter ───────────────────────────────────────────────────────────────────────────────

test("Border offset: the default is 0, the bar's own edge, and the range is named", function()
  assertEqual(NS.defaults.profile.units.player.borderOffset, 0, "the shipped default")
  assertEqual(C.MIN_BORDER_OFFSET, -10)
  assertEqual(C.MAX_BORDER_OFFSET, 20)
  assertEqual(NS.GetBorderOffset("player"), 0, "an untouched profile draws where it always did")
end)

test("Border offset: the getter clamps, rounds and refuses a non-number", function()
  local cases = {
    { 5, 5 }, { -3, -3 }, { 99, C.MAX_BORDER_OFFSET }, { -99, C.MIN_BORDER_OFFSET },
    { 2.4, 2 }, { 2.6, 3 }, { "7", 7 }, { "wide", 0 }, { 0 / 0, 0 },
  }
  for _, c in ipairs(cases) do
    withStored("focus", { borderOffset = c[1], barWidth = 200, barHeight = 40 }, false, function()
      assertEqual(NS.GetBorderOffset("focus"), c[2], "stored " .. tostring(c[1]))
    end)
  end
end)

test("Border offset: inward, it never crosses the bar's middle on a short bar", function()
  -- A 10 px bar (Bar height's minimum) takes at most 4 px inward: the border's two corners keep
  -- one pixel between them, where -10 would invert the rect.
  withStored("focus", { borderOffset = -10, barWidth = 200, barHeight = 10 }, false, function()
    assertEqual(NS.GetBorderOffset("focus"), -4, "a 10 px bar")
  end)
  withStored("focus", { borderOffset = -10, barWidth = 200, barHeight = 40 }, false, function()
    assertEqual(NS.GetBorderOffset("focus"), -10, "a tall bar takes the full inward range")
  end)
  withStored("focus", { borderOffset = 20, barWidth = 200, barHeight = 10 }, false, function()
    assertEqual(NS.GetBorderOffset("focus"), 20, "outward is never limited by the bar's size")
  end)
end)

test("Border offset: a bar linked to Player draws at the Player bar's offset", function()
  withStored("player", { borderOffset = 6 }, nil, function()
    withStored("target", { borderOffset = -2 }, true, function()
      assertEqual(NS.GetBorderOffset("target"), 6, "the link mirrors the offset")
    end)
    withStored("target", { borderOffset = -2 }, false, function()
      assertEqual(NS.GetBorderOffset("target"), -2, "unlinked, the bar's own")
    end)
  end)
  local inKeys = false
  for _, k in ipairs(NS.Units.APPEARANCE_KEYS) do if k == "borderOffset" then inKeys = true end end
  assertTrue(inKeys, "borderOffset is an appearance key, so Copy from Player carries it too")
end)

-- ── the placement ────────────────────────────────────────────────────────────────────────────

test("Border offset: the border is the bar's rect grown by the offset on every side", function()
  for _, o in ipairs({ 0, 5, -3 }) do
    withStored("focus", { borderOffset = o, barWidth = 200, barHeight = 40 }, false, function()
      local bar = probeBar("focus")
      NS.PlaceBarBorder(bar)
      local pts = bar.border.points
      assertEqual(#pts, 2, o .. ": two corners, after ClearAllPoints")
      assertEqual(pts[1].p, "TOPLEFT"); assertEqual(pts[1].rel, bar); assertEqual(pts[1].relP, "TOPLEFT")
      assertEqual(pts[1].x, -o, o .. ": left"); assertEqual(pts[1].y, o, o .. ": top")
      assertEqual(pts[2].p, "BOTTOMRIGHT"); assertEqual(pts[2].rel, bar); assertEqual(pts[2].relP, "BOTTOMRIGHT")
      assertEqual(pts[2].x, o, o .. ": right"); assertEqual(pts[2].y, -o, o .. ": bottom")
    end)
  end
end)

test("Border offset: the clamp rect grows with an outward border, and only outward", function()
  withStored("focus", { borderOffset = 8, barWidth = 200, barHeight = 40 }, false, function()
    local bar = probeBar("focus")
    NS.PlaceBarBorder(bar)
    assertEqual(table.concat(bar.insets, ","), "-8,8,8,-8", "the whole border stays on screen")
  end)
  withStored("focus", { borderOffset = -4, barWidth = 200, barHeight = 40 }, false, function()
    local bar = probeBar("focus")
    NS.PlaceBarBorder(bar)
    assertEqual(table.concat(bar.insets, ","), "0,0,0,0", "an inward border is inside the bar")
  end)
end)

test("Border offset: the drag handle measures the border only while it sits outside the bar", function()
  for _, c in ipairs({ { 6, "border" }, { 0, "bar" }, { -4, "bar" } }) do
    withStored("focus", { borderOffset = c[1], barWidth = 200, barHeight = 40 }, false, function()
      local bar = probeBar("focus")
      local want = c[2] == "border" and bar.border or bar
      assertEqual(NS.BarOuterFrame(bar), want, "offset " .. c[1])
    end)
  end
  local bar = NS.bars.player
  assertEqual(bar.handle:Extent(), bar, "the live handle measures the bar at the default offset")
end)

test("Border offset: the appearance pass places the border", function()
  local bar = NS.bars.target
  local placed = 0
  local real = NS.PlaceBarBorder
  NS.PlaceBarBorder = function(b) if b == bar then placed = placed + 1 end end
  local ok, err = pcall(NS.UpdateBarAppearance, "target")
  NS.PlaceBarBorder = real
  if not ok then error(err, 0) end
  assertEqual(placed, 1, "one placement per pass, so a change applies without a /reload")
  NS.UpdateBarAppearance("target")
end)

-- ── the row ──────────────────────────────────────────────────────────────────────────────────

test("Border offset: one row per unit, last on Bar > Border, the named range", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local row = NS.FindSchemaRow("units." .. unit .. ".borderOffset")
    assertTrue(row ~= nil, unit .. ": a Border offset row")
    assertEqual(row.label, "Border offset (px)")
    assertEqual(row.type, "number")
    assertEqual(row.group, "Bar")
    assertEqual(row.subgroup, "Border")
    assertEqual(row.min, C.MIN_BORDER_OFFSET)
    assertEqual(row.max, C.MAX_BORDER_OFFSET)
    assertEqual(row.step, 1)
    assertEqual(row.default, 0)
    -- options-ui-§16: an extra comes after the composer's mandated rows, so it is the last row
    -- of the Border subsection.
    local last
    for _, r in ipairs(NS.Schema) do
      if r.page == row.page and r.group == "Bar" and r.subgroup == "Border"
        and r.path:find("^units%." .. unit .. "%.") then
        if not last or (r.order or 0) >= (last.order or 0) then last = r end
      end
    end
    assertEqual(last and last.path, row.path, unit .. ": the last row under Border")
  end
end)
