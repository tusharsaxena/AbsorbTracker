local T = _G.AT_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

-- The Fill direction (AT-4, issue #4): which edge each bar's absorb fill grows from.
-- units.<unit>.fillDirection, "LTR" (the default, the fill the bars always drew) or "RTL", read
-- through NS.GetFillDirection (core/Data.lua) and applied with SetReverseFill at creation, on
-- every appearance pass and by the unlocked placeholder paint (modules/Bar.lua, modules/Display.lua).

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

--- Record every SetReverseFill on `bar`'s fill while `body` runs; answers the calls in order.
local function spyReverse(bar, body)
  local calls = {}
  local sb = bar.statusBar
  local had = rawget(sb, "SetReverseFill")
  rawset(sb, "SetReverseFill", function(_, on) calls[#calls + 1] = on end)
  local ok, err = pcall(body)
  rawset(sb, "SetReverseFill", had)
  if not ok then error(err, 0) end
  return calls
end

-- ── the getter ───────────────────────────────────────────────────────────────────────────────

test("Fill direction: the default is left to right, the fill the bars always drew", function()
  for _, unit in ipairs(NS.Units.LIST) do
    assertEqual(NS.defaults.profile.units[unit].fillDirection, "LTR", unit .. ": the shipped default")
  end
  assertEqual(NS.GetFillDirection("player"), "LTR", "an untouched profile fills as before")
end)

test("Fill direction: the getter answers RTL only for RTL, LTR for anything else", function()
  local cases = { { "RTL", "RTL" }, { "LTR", "LTR" }, { "rtl", "LTR" }, { "LEFT", "LTR" }, { 1, "LTR" } }
  for _, c in ipairs(cases) do
    withStored("focus", { fillDirection = c[1] }, false, function()
      assertEqual(NS.GetFillDirection("focus"), c[2], "stored " .. tostring(c[1]))
    end)
  end
end)

test("Fill direction: a bar linked to Player fills the Player bar's way", function()
  withStored("player", { fillDirection = "RTL" }, nil, function()
    withStored("target", { fillDirection = "LTR" }, true, function()
      assertEqual(NS.GetFillDirection("target"), "RTL", "the link mirrors the direction")
    end)
    withStored("target", { fillDirection = "LTR" }, false, function()
      assertEqual(NS.GetFillDirection("target"), "LTR", "unlinked, the bar's own")
    end)
  end)
  local inKeys = false
  for _, k in ipairs(NS.Units.APPEARANCE_KEYS) do if k == "fillDirection" then inKeys = true end end
  assertTrue(inKeys, "fillDirection is an appearance key, so Copy from Player carries it too")
end)

-- ── applying it ──────────────────────────────────────────────────────────────────────────────

test("Fill direction: the appearance pass reverses the fill for RTL and only for RTL", function()
  -- red under: the pass never calling SetReverseFill, so a change waits for a /reload.
  local bar = NS.bars.target
  for _, c in ipairs({ { "RTL", true }, { "LTR", false } }) do
    withStored("target", { fillDirection = c[1] }, false, function()
      local calls = spyReverse(bar, function() NS.UpdateBarAppearance("target") end)
      assertTrue(#calls >= 1, c[1] .. ": the pass sets the direction")
      assertEqual(calls[#calls], c[2], c[1] .. ": the last word is the stored direction")
    end)
  end
  NS.UpdateBarAppearance("target")
end)

test("Fill direction: the unlocked placeholder fills the bar's way too", function()
  -- The placeholder must read like a live bar would, so the preview matches what combat shows.
  local bar = NS.bars.focus
  withStored("focus", { fillDirection = "RTL" }, false, function()
    local calls = spyReverse(bar, function() NS.PaintPlaceholder("focus") end)
    assertEqual(#calls, 1, "the placeholder paint sets the direction once")
    assertEqual(calls[1], true, "RTL reverses the placeholder fill")
  end)
  NS.UpdateBarAppearance("focus")
end)

-- ── the row ──────────────────────────────────────────────────────────────────────────────────

test("Fill direction: one dropdown per unit, last on Bar > Fill, two choices", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local row = NS.FindSchemaRow("units." .. unit .. ".fillDirection")
    assertTrue(row ~= nil, unit .. ": a Fill direction row")
    assertEqual(row.label, "Fill direction")
    assertEqual(row.type, "string")
    assertEqual(row.group, "Bar")
    assertEqual(row.subgroup, "Fill")
    assertEqual(row.default, "LTR")
    local vals = {}
    for _, v in ipairs(row.values) do vals[#vals + 1] = v.value .. "=" .. v.text end
    assertEqual(table.concat(vals, ","), "LTR=Left to right,RTL=Right to left", unit .. ": the choices")
    -- options-ui-§16: an extra comes after the composer's mandated rows, so under Fill it follows
    -- every composed row and leads only the Bar maximum rows (AT-15), the extras declared after it.
    local p = "units." .. unit .. "."
    local after = { [p .. "barMaxMode"] = true, [p .. "barMaxValue"] = true, [p .. "barMaxPercent"] = true }
    for _, r in ipairs(NS.Schema) do
      if r.page == row.page and r.group == "Bar" and r.subgroup == "Fill"
        and r.path:find("^units%." .. unit .. "%.") and r.path ~= row.path then
        if after[r.path] then
          assertTrue((r.order or 0) > (row.order or 0), unit .. ": " .. r.path .. " follows Fill direction")
        else
          assertTrue((r.order or 0) < (row.order or 0), unit .. ": " .. r.path .. " precedes Fill direction")
        end
      end
    end
  end
end)
