local T = _G.AT_TEST
local NS = T.NS
local test, assertEqual, assertTrue, assertFalse = T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- The Text position (AT-2, issue #2): where each bar's absorb value text sits, inside the bar (left,
-- center or right), outside it (left, right, above, below) or hidden, plus an X and a Y offset.
-- units.<unit>.textPosition / textOffsetX / textOffsetY, read through NS.GetTextPosition and
-- NS.GetTextOffset (core/Data.lua) and drawn by NS.PlaceValueText (modules/Bar.lua) at creation and
-- on every appearance pass.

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

--- A stand-in bar for `unit` whose value text records its points, width, justify and wrap, and whose
--- overlay records whether it is shown. `outward` gives it a border that sits outside the bar.
local function probeBar(unit)
  local text = { points = {} }
  function text.ClearAllPoints(self) self.points = {} end
  function text.SetPoint(self, p, rel, relP, x, y)
    self.points[#self.points + 1] = { p = p, rel = rel, relP = relP, x = x, y = y }
  end
  function text.SetWidth(self, w) self.width = w end
  function text.SetJustifyH(self, j) self.justify = j end
  function text.SetWordWrap(self, w) self.wrap = w end
  local overlay = {}
  function overlay.SetShown(self, v) self.shown = v end
  local bar = { unit = unit, valueText = text, overlay = overlay, border = {} }
  return bar
end

--- The point named `p` among `text`'s, or nil.
local function point(text, p)
  for _, pt in ipairs(text.points) do if pt.p == p then return pt end end
end

-- ── the getters ──────────────────────────────────────────────────────────────────────────────

test("Text position: the default is inside, center, where the text always drew, with no offset", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local d = NS.defaults.profile.units[unit]
    assertEqual(d.textPosition, "INSIDE_CENTER", unit .. ": the shipped position")
    assertEqual(d.textOffsetX, 0, unit .. ": no X offset")
    assertEqual(d.textOffsetY, 0, unit .. ": no Y offset")
  end
  assertEqual(NS.GetTextPosition("player"), "INSIDE_CENTER", "an untouched profile draws as before")
  local x, y = NS.GetTextOffset("player")
  assertEqual(x, 0); assertEqual(y, 0)
end)

test("Text position: the getter answers a listed choice and INSIDE_CENTER for anything else", function()
  for _, v in ipairs(C.TEXT_POSITIONS) do
    withStored("focus", { textPosition = v }, false, function()
      assertEqual(NS.GetTextPosition("focus"), v, "stored " .. v)
    end)
  end
  for _, v in ipairs({ "inside_left", "LEFT", 3, false }) do
    withStored("focus", { textPosition = v }, false, function()
      assertEqual(NS.GetTextPosition("focus"), "INSIDE_CENTER", "stored " .. tostring(v))
    end)
  end
end)

test("Text position: the offsets are clamped, rounded and a non-number reads 0", function()
  local cases = { { 7, 7 }, { -12.6, -13 }, { 999, C.MAX_TEXT_OFFSET }, { -999, C.MIN_TEXT_OFFSET },
                  { "x", 0 }, { 0 / 0, 0 } }
  for _, c in ipairs(cases) do
    withStored("focus", { textOffsetX = c[1], textOffsetY = c[1] }, false, function()
      local x, y = NS.GetTextOffset("focus")
      assertEqual(x, c[2], "X stored " .. tostring(c[1]))
      assertEqual(y, c[2], "Y stored " .. tostring(c[1]))
    end)
  end
end)

test("Text position: a bar linked to Player places its text the Player bar's way", function()
  withStored("player", { textPosition = "ABOVE", textOffsetX = 5, textOffsetY = -4 }, nil, function()
    withStored("target", { textPosition = "HIDDEN", textOffsetX = 0, textOffsetY = 0 }, true, function()
      assertEqual(NS.GetTextPosition("target"), "ABOVE", "the link mirrors the position")
      local x, y = NS.GetTextOffset("target")
      assertEqual(x, 5); assertEqual(y, -4)
    end)
    withStored("target", { textPosition = "HIDDEN" }, false, function()
      assertEqual(NS.GetTextPosition("target"), "HIDDEN", "unlinked, the bar's own")
    end)
  end)
  local want = { textPosition = true, textOffsetX = true, textOffsetY = true }
  for _, k in ipairs(NS.Units.APPEARANCE_KEYS) do want[k] = nil end
  assertEqual(next(want), nil, "all three are appearance keys, so Copy from Player carries them too")
end)

-- ── placing it ───────────────────────────────────────────────────────────────────────────────

test("Text position: inside, the text spans the bar and is justified, so a wider face never clips (SF-AT-1)", function()
  local cases = {
    { "INSIDE_LEFT", "LEFT", C.TEXT_INSIDE_PAD, 0 },
    { "INSIDE_CENTER", "CENTER", 0, 0 },
    { "INSIDE_RIGHT", "RIGHT", 0, C.TEXT_INSIDE_PAD },
  }
  for _, c in ipairs(cases) do
    withStored("focus", { textPosition = c[1], textOffsetX = 3, textOffsetY = -2 }, false, function()
      local bar = probeBar("focus")
      NS.PlaceValueText(bar)
      local t = bar.valueText
      assertEqual(#t.points, 2, c[1] .. ": two anchors, a span")
      local l, r = point(t, "LEFT"), point(t, "RIGHT")
      assertTrue(l and r, c[1] .. ": anchored LEFT and RIGHT")
      assertEqual(l.rel, bar); assertEqual(l.relP, "LEFT")
      assertEqual(r.rel, bar); assertEqual(r.relP, "RIGHT")
      assertEqual(l.x, 3 + c[3], c[1] .. ": the left edge, offset and pad")
      assertEqual(r.x, 3 - c[4], c[1] .. ": the right edge, offset and pad")
      assertEqual(l.y, -2); assertEqual(r.y, -2)
      assertEqual(t.justify, c[2], c[1] .. ": justified")
      assertEqual(t.wrap, false, c[1] .. ": never wrapped")
      assertEqual(bar.overlay.shown, true, c[1] .. ": shown")
    end)
  end
end)

test("Text position: left or right outside, a sized box off the bar's side, justified toward it", function()
  local cases = {
    { "OUTSIDE_LEFT", "RIGHT", "LEFT", -C.TEXT_OUTSIDE_GAP, "RIGHT" },
    { "OUTSIDE_RIGHT", "LEFT", "RIGHT", C.TEXT_OUTSIDE_GAP, "LEFT" },
  }
  for _, c in ipairs(cases) do
    withStored("focus", { textPosition = c[1], textOffsetX = 0, textOffsetY = 6, borderOffset = 0 }, false, function()
      local bar = probeBar("focus")
      NS.PlaceValueText(bar)
      local t = bar.valueText
      assertEqual(#t.points, 1, c[1] .. ": one anchor, no span")
      local pt = t.points[1]
      assertEqual(pt.p, c[2]); assertEqual(pt.relP, c[3])
      assertEqual(pt.rel, bar, c[1] .. ": the bar is the outer frame with no outward border")
      assertEqual(pt.x, c[4]); assertEqual(pt.y, 6)
      -- red under: an unsized outside string, which keeps the width it measured under the
      -- previous face and clips a wider one (SF-AT-1).
      assertEqual(t.width, C.TEXT_OUTSIDE_WIDTH, c[1] .. ": a sized box")
      assertEqual(t.justify, c[5], c[1] .. ": justified toward the bar")
      assertEqual(t.wrap, false)
    end)
  end
end)

test("Text position: above and below span the outer frame, clear of its edge", function()
  local cases = {
    { "ABOVE", "BOTTOMLEFT", "TOPLEFT", "BOTTOMRIGHT", "TOPRIGHT", C.TEXT_OUTSIDE_GAP },
    { "BELOW", "TOPLEFT", "BOTTOMLEFT", "TOPRIGHT", "BOTTOMRIGHT", -C.TEXT_OUTSIDE_GAP },
  }
  for _, c in ipairs(cases) do
    withStored("focus", { textPosition = c[1], textOffsetX = 1, textOffsetY = 0, borderOffset = 0 }, false, function()
      local bar = probeBar("focus")
      NS.PlaceValueText(bar)
      local t = bar.valueText
      local a, b = point(t, c[2]), point(t, c[4])
      assertTrue(a and b, c[1] .. ": two anchors, a span")
      assertEqual(a.relP, c[3]); assertEqual(b.relP, c[5])
      assertEqual(a.x, 1); assertEqual(b.x, 1)
      assertEqual(a.y, c[6]); assertEqual(b.y, c[6])
      assertEqual(t.justify, "CENTER")
    end)
  end
end)

test("Text position: outside text clears an outward border (AT-3), inside text keeps the bar", function()
  withStored("focus", { textPosition = "OUTSIDE_RIGHT", borderOffset = 5 }, false, function()
    local bar = probeBar("focus")
    NS.PlaceValueText(bar)
    assertEqual(bar.valueText.points[1].rel, bar.border, "anchored to the border while it sits outside")
  end)
  withStored("focus", { textPosition = "INSIDE_RIGHT", borderOffset = 5 }, false, function()
    local bar = probeBar("focus")
    NS.PlaceValueText(bar)
    assertEqual(point(bar.valueText, "RIGHT").rel, bar, "inside stays on the bar")
  end)
end)

test("Text position: Hidden hides the overlay and leaves the text's anchors alone", function()
  withStored("focus", { textPosition = "HIDDEN" }, false, function()
    local bar = probeBar("focus")
    bar.valueText.points = { { p = "KEEP" } }
    NS.PlaceValueText(bar)
    assertFalse(bar.overlay.shown, "the overlay is hidden")
    assertEqual(bar.valueText.points[1].p, "KEEP", "nothing re-anchored")
  end)
  withStored("focus", { textPosition = "BELOW" }, false, function()
    local bar = probeBar("focus")
    NS.PlaceValueText(bar)
    assertEqual(bar.overlay.shown, true, "any other choice shows it again")
  end)
end)

test("Text position: the appearance pass places the text", function()
  -- red under: the pass never calling NS.PlaceValueText, so a change waits for a /reload.
  local saved, seen = NS.PlaceValueText, {}
  NS.PlaceValueText = function(bar) seen[#seen + 1] = bar end
  local ok, err = pcall(NS.UpdateBarAppearance, "target")
  NS.PlaceValueText = saved
  if not ok then error(err, 0) end
  assertEqual(#seen, 1, "placed once per pass")
  assertEqual(seen[1], NS.bars.target)
  NS.UpdateBarAppearance("target")
end)

-- ── the rows ─────────────────────────────────────────────────────────────────────────────────

test("Text position: three rows per unit, last on Text, after the font block", function()
  local labels = {}
  for i, v in ipairs(C.TEXT_POSITIONS) do labels[i] = v end
  for _, unit in ipairs(NS.Units.LIST) do
    local p = "units." .. unit .. "."
    local pos = NS.FindSchemaRow(p .. "textPosition")
    assertTrue(pos ~= nil, unit .. ": a Text position row")
    assertEqual(pos.label, "Text position")
    assertEqual(pos.type, "string")
    assertEqual(pos.group, "Text")
    -- red under: the three rows riding in the font block's own section again (D-4, 2026-12-30).
    assertEqual(pos.subgroup, "Placement")
    assertEqual(pos.default, "INSIDE_CENTER")
    local vals = {}
    for i, v in ipairs(pos.values) do
      vals[i] = v.value
      assertTrue(type(v.text) == "string" and v.text ~= "", v.value .. ": a label")
    end
    assertEqual(table.concat(vals, ","), table.concat(labels, ","), unit .. ": every choice, in order")
    for _, key in ipairs({ "textOffsetX", "textOffsetY" }) do
      local row = NS.FindSchemaRow(p .. key)
      assertTrue(row ~= nil, unit .. ": a " .. key .. " row")
      assertEqual(row.type, "number")
      assertEqual(row.group, "Text")
      assertEqual(row.subgroup, "Placement")
      assertEqual(row.min, C.MIN_TEXT_OFFSET); assertEqual(row.max, C.MAX_TEXT_OFFSET)
      assertEqual(row.step, 1)
      assertEqual(type(row.disabledIf), "function", key .. ": grayed while Hidden")
    end
    -- options-ui-§16: rows after the block come after the composer's mandated rows and companions.
    local tail = {}
    for _, r in ipairs(NS.Schema) do
      if r.page == pos.page and r.group == "Text" and r.path:find("^units%." .. unit .. "%.") then
        tail[#tail + 1] = r.path
      end
    end
    assertEqual(tail[#tail - 2], p .. "textPosition", unit .. ": Text position follows the block")
    assertEqual(tail[#tail - 1], p .. "textOffsetX")
    assertEqual(tail[#tail], p .. "textOffsetY")
  end
end)

test("Text position: the offset rows gray only while the position is Hidden", function()
  local row = NS.FindSchemaRow("units.focus.textOffsetX")
  withStored("focus", { textPosition = "HIDDEN" }, false, function()
    assertTrue(row.disabledIf(row), "Hidden: nothing to move")
  end)
  withStored("focus", { textPosition = "ABOVE" }, false, function()
    assertFalse(row.disabledIf(row), "any drawn position: live")
  end)
end)
