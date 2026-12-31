local T = _G.AT_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse =
  T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- The bar maximum (AT-15, issue #15): what a full bar means, per unit. units.<unit>.barMaxMode is
-- "health" (the default, the unit's max health, the scale the bars always drew), "custom"
-- (barMaxValue) or "percent" (barMaxPercent of the max health, the owner's ruling of 2026-12-13,
-- falling back to the max health itself while it reads secret). NS.ResolveBarMax (core/Data.lua)
-- answers the scale; the live paint, the debug hold and the sim all draw against it.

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

--- Record what `bar`'s fill and text were last handed: the mock StatusBar and FontString keep no
--- min, max, value or text of their own.
local function paintRecorder(bar)
  local got = {}
  local sb, fs = bar.statusBar, bar.valueText
  local saved = { SetMinMaxValues = rawget(sb, "SetMinMaxValues"), SetValue = rawget(sb, "SetValue") }
  local savedText = rawget(fs, "SetText")
  rawset(sb, "SetMinMaxValues", function(self, lo, hi) got.lo, got.hi = lo, hi return self end)
  rawset(sb, "SetValue", function(self, v) got.value = v return self end)
  rawset(fs, "SetText", function(self, t) got.text = t return self end)
  got.restore = function()
    for k, v in pairs(saved) do rawset(sb, k, v) end
    rawset(fs, "SetText", savedText)
  end
  return got
end

local function slash(line)
  local out = {}
  local cf = M.DEFAULT_CHAT_FRAME
  local old = rawget(cf, "AddMessage")
  cf.AddMessage = function(_, msg) out[#out + 1] = msg end
  local ok, err = pcall(NS.Slash.OnSlash, NS.Slash, line)
  cf.AddMessage = old
  if not ok then error(err, 0) end
  return table.concat(out, "\n")
end

--- End any sim or hold and drain the timers they armed, so the next case starts clean.
local function settle()
  if NS.Sim:IsActive() then NS.Sim:Stop("stop") end
  NS.ClearPreview()
  for _ = 1, 60 do
    M.__now = M.__now + 3
    if M.__fireTimers() == 0 then return end
  end
end

-- ── the getters ──────────────────────────────────────────────────────────────────────────────

test("Bar maximum: the default is max health, so an untouched profile scales as before", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local d = NS.defaults.profile.units[unit]
    assertEqual(d.barMaxMode, "health", unit .. ": the shipped mode")
    assertEqual(d.barMaxValue, 100000, unit .. ": the shipped Custom maximum")
    assertEqual(d.barMaxPercent, 50, unit .. ": the shipped share")
  end
  assertEqual(NS.GetBarMaxMode("player"), "health")
  local saved = M.__maxHealth.player
  M.__maxHealth.player = 250000
  assertEqual(NS.ResolveBarMax("player"), 250000, "health mode is the unit's max health")
  M.__maxHealth.player = saved
end)

test("Bar maximum: the mode getter answers a listed mode and health for anything else", function()
  local cases = { { "health", "health" }, { "custom", "custom" }, { "percent", "percent" },
    { "fixed", "health" }, { "auto", "health" }, { "Custom", "health" }, { 3, "health" } }
  for _, c in ipairs(cases) do
    withStored("focus", { barMaxMode = c[1] }, false, function()
      assertEqual(NS.GetBarMaxMode("focus"), c[2], "stored " .. tostring(c[1]))
    end)
  end
end)

test("Bar maximum: the value and the share are clamped and rounded, a non-number reads the default", function()
  -- red under: a Custom maximum of 0 reaching SetMinMaxValues (the issue's design note).
  local values = { { 174000, 174000 }, { 174000.4, 174000 }, { 0, 1 }, { -5, 1 },
    { 2e7, 10000000 }, { "abc", 100000 }, { 0 / 0, 100000 } }
  for _, c in ipairs(values) do
    withStored("focus", { barMaxValue = c[1] }, false, function()
      assertEqual(NS.GetBarMaxValue("focus"), c[2], "stored value " .. tostring(c[1]))
    end)
  end
  local shares = { { 25, 25 }, { 0, 1 }, { 150, 100 }, { 33.6, 34 }, { "x", 50 } }
  for _, c in ipairs(shares) do
    withStored("focus", { barMaxPercent = c[1] }, false, function()
      assertEqual(NS.GetBarMaxPercent("focus"), c[2], "stored share " .. tostring(c[1]))
    end)
  end
end)

test("Bar maximum: custom is the typed value and never reads max health", function()
  local saved = M.UnitHealthMax
  local reads = 0
  M.UnitHealthMax = function() reads = reads + 1 return 250000 end
  local ok, err = pcall(function()
    withStored("player", { barMaxMode = "custom", barMaxValue = 174000 }, nil, function()
      assertEqual(NS.ResolveBarMax("player"), 174000, "the Custom maximum")
      assertEqual(NS.ResolveBarMax("player", T.secret(250000)), 174000, "a secret health is not read")
    end)
  end)
  M.UnitHealthMax = saved
  if not ok then error(err, 0) end
  assertEqual(reads, 0, "custom mode never asks for max health")
end)

test("Bar maximum: percent is that share of max health, never below 1", function()
  withStored("player", { barMaxMode = "percent", barMaxPercent = 40 }, nil, function()
    assertEqual(NS.ResolveBarMax("player", 250000), 100000, "40% of 250K")
    assertEqual(NS.ResolveBarMax("player", 4201), 1680, "rounded to a whole number")
    assertEqual(NS.ResolveBarMax("player", 1), 1, "never below 1")
  end)
end)

test("Bar maximum: percent falls back to the max health itself while it reads secret", function()
  -- The owner's ruling of 2026-12-13: a secret cannot be multiplied, so the bar uses max health.
  -- red under: any arithmetic or comparison on the secret (the kit's wrapper traps both).
  local secret = T.secret(250000)
  withStored("player", { barMaxMode = "percent", barMaxPercent = 40 }, nil, function()
    assertTrue(rawequal(NS.ResolveBarMax("player", secret), secret), "the secret goes back as handed")
  end)
  assertEqual(NS.PlainPositive(secret), nil, "a secret is not a plain number")
  assertEqual(NS.PlainPositive(0), nil, "nor is zero")
  assertEqual(NS.PlainPositive(5), 5, "a plain positive number is")
end)

test("Bar maximum: a bar linked to Player uses the Player bar's maximum; the keys mirror and copy", function()
  withStored("player", { barMaxMode = "custom", barMaxValue = 174000 }, nil, function()
    withStored("target", { barMaxMode = "health" }, true, function()
      assertEqual(NS.GetBarMaxMode("target"), "custom", "the link mirrors the mode")
      assertEqual(NS.ResolveBarMax("target"), 174000, "and the value")
    end)
    withStored("target", { barMaxMode = "health" }, false, function()
      assertEqual(NS.GetBarMaxMode("target"), "health", "unlinked, the bar's own")
    end)
  end)
  local keys = {}
  for _, k in ipairs(NS.Units.APPEARANCE_KEYS) do keys[k] = true end
  for _, k in ipairs({ "barMaxMode", "barMaxValue", "barMaxPercent" }) do
    assertTrue(keys[k], k .. " is an appearance key, so Copy from Player carries it too")
  end
end)

-- ── the live paint ───────────────────────────────────────────────────────────────────────────

test("Bar maximum: the live paint draws the absorb against the bar's maximum in each mode", function()
  -- red under: NS.UpdateAbsorbBar keeping UnitHealthMax as the scale.
  local savedLocked, savedHold = NS.GetSetting("locked"), NS.testHoldUntil
  local savedAbs, savedMax = M.__absorbs.player, M.__maxHealth.player
  local rec = paintRecorder(NS.bars.player)
  local ok, err = pcall(function()
    T.rawSet("locked", true)
    NS.testHoldUntil = nil
    M.__absorbs.player, M.__maxHealth.player = 174000, 350000
    local cases = {
      { { barMaxMode = "health" }, 350000 },
      { { barMaxMode = "custom", barMaxValue = 174000 }, 174000 },
      { { barMaxMode = "percent", barMaxPercent = 50 }, 175000 },
    }
    for _, c in ipairs(cases) do
      withStored("player", c[1], nil, function()
        rec.hi, rec.value = nil, nil
        assertTrue(NS.UpdateAbsorbBar("player"), c[1].barMaxMode .. ": the bar painted")
        assertEqual(rec.lo, 0, c[1].barMaxMode .. ": the range starts at 0")
        assertEqual(rec.hi, c[2], c[1].barMaxMode .. ": the scale")
        assertEqual(rec.value, 174000, c[1].barMaxMode .. ": the absorb, untouched")
      end)
    end
  end)
  rec.restore()
  M.__absorbs.player, M.__maxHealth.player = savedAbs, savedMax
  T.rawSet("locked", savedLocked)
  NS.testHoldUntil = savedHold
  if not ok then error(err, 0) end
end)

test("Bar maximum: a max-health change does not repaint for a bar on a Custom maximum", function()
  -- Its scale is the typed value, so UNIT_MAXHEALTH for its unit has nothing to change. The other
  -- two modes read max health and still repaint (tests/test_timer.lua pins the default).
  local function timersAfter(unit)
    NS.CancelPendingRepaint()   -- a repaint left queued by an earlier case would swallow this one
    M.__timers = {}
    NS.addon:OnMaxHealthChanged("UNIT_MAXHEALTH", unit)
    local n = #M.__timers
    M.__fireTimers()
    return n
  end
  withStored("focus", { barMaxMode = "custom" }, false, function()
    assertEqual(timersAfter("focus"), 0, "custom: no repaint")
    assertEqual(timersAfter("player"), 1, "another unit on max health still repaints")
  end)
  withStored("focus", { barMaxMode = "percent" }, false, function()
    assertEqual(timersAfter("focus"), 1, "percent reads max health, so it repaints")
  end)
end)

-- ── the debug hold and the sim ───────────────────────────────────────────────────────────────

test("Bar maximum: /at debug hold paints against a chosen maximum, and the 100K floor on max health", function()
  local rec = paintRecorder(NS.bars.player)
  local ok, err = pcall(function()
    settle()
    slash("debug hold 50000 2")
    assertEqual(rec.hi, 100000, "max health: the hold keeps its 100K floor")
    assertEqual(rec.value, 50000)
    settle()
    withStored("player", { barMaxMode = "custom", barMaxValue = 60000 }, nil, function()
      slash("debug hold 50000 2")
      assertEqual(rec.hi, 60000, "custom: the hold fills against the Custom maximum")
      assertEqual(rec.value, 50000)
      settle()
    end)
  end)
  rec.restore()
  settle()
  if not ok then error(err, 0) end
end)

test("Bar maximum: the sim's steps are each bar's share of that bar's maximum", function()
  -- The risk the spec names: the sim's share-of-health steps re-expressed against a custom max, or
  -- a custom-mode sim reads wrong. red under: Host.Play painting every bar against max health.
  local saved = M.__maxHealth.player
  local rec = paintRecorder(NS.bars.player)
  local ok, err = pcall(function()
    M.__maxHealth.player = 250000
    withStored("player", { barMaxMode = "custom", barMaxValue = 174000 }, nil, function()
      settle()
      slash("sim start fight")
      local f = NS.SimHost.SCENARIO_FRACTIONS.fight[1]
      slash("sim step")
      assertEqual(rec.hi, 174000, "the step's scale is the Custom maximum")
      assertEqual(rec.value, math.floor(f * 174000 + 0.5), "the step's value is its share of it")
      settle()
      local sc = NS.SimHost.SCENARIOS
      local steps = sc.defs.drain.timeline(sc.defs.drain, { scenario = "drain" })
      assertTrue(steps[1].label:find("of the bar's maximum", 1, true) ~= nil,
        "the label names the bar's maximum: " .. steps[1].label)
    end)
    withStored("player", { barMaxMode = "percent", barMaxPercent = 40 }, nil, function()
      slash("sim start fight")
      slash("sim step")
      assertEqual(rec.hi, 100000, "percent: 40% of the session's 250K")
      settle()
    end)
  end)
  rec.restore()
  M.__maxHealth.player = saved
  settle()
  if not ok then error(err, 0) end
end)

-- ── the rows ─────────────────────────────────────────────────────────────────────────────────

test("Bar maximum: a mode dropdown and each value mode's own row, last on Bar > Fill", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local p = "units." .. unit .. "."
    local mode = NS.FindSchemaRow(p .. "barMaxMode")
    local value = NS.FindSchemaRow(p .. "barMaxValue")
    local share = NS.FindSchemaRow(p .. "barMaxPercent")
    local dir = NS.FindSchemaRow(p .. "fillDirection")
    assertTrue(mode and value and share, unit .. ": three rows")
    assertEqual(mode.label, "Bar maximum")
    assertEqual(value.label, "Custom maximum")
    assertEqual(share.label, "Share of max health (%)")
    for _, r in ipairs({ mode, value, share }) do
      assertEqual(r.group, "Bar", r.path)
      assertEqual(r.subgroup, "Fill", r.path)
      assertTrue(r.order > dir.order, r.path .. " follows Fill direction")
    end
    assertTrue(mode.order < value.order and value.order < share.order, unit .. ": in that order")
    local vals = {}
    for _, v in ipairs(mode.values) do vals[#vals + 1] = v.value .. "=" .. v.text end
    assertEqual(table.concat(vals, ","),
      "health=Max health,custom=Custom value,percent=Percentage of max health", unit .. ": the choices")
    assertEqual(mode.default, "health")
    -- options-ui-§22: a mode's value row is hidden, not grayed, under another mode.
    assertFalse(mode.shownWhen ~= nil, unit .. ": the dropdown is always drawn")
    assertEqual(value.shownWhen.path, p .. "barMaxMode")
    assertEqual(value.shownWhen.equals, "custom")
    assertEqual(share.shownWhen.path, p .. "barMaxMode")
    assertEqual(share.shownWhen.equals, "percent")
    assertEqual(value.min, 1, unit .. ": 0 can never be stored")
    assertTrue(mode.desc:find("restricted content", 1, true) ~= nil, unit .. ": the fallback is documented")
  end
end)

test("Bar maximum: /at set takes a mode, refuses another, and clamps a value of 0 to 1", function()
  local p = "units.focus."
  local before = { NS.GetSetting(p .. "barMaxMode"), NS.GetSetting(p .. "barMaxValue") }
  slash("set " .. p .. "barMaxMode custom")
  assertEqual(NS.GetSetting(p .. "barMaxMode"), "custom")
  local out = slash("set " .. p .. "barMaxMode fixed")
  assertEqual(NS.GetSetting(p .. "barMaxMode"), "custom", "fixed was refused: " .. out)
  assertTrue(out:find("health, custom, percent", 1, true) ~= nil, "the refusal names the modes: " .. out)
  slash("set " .. p .. "barMaxValue 0")
  assertEqual(NS.GetSetting(p .. "barMaxValue"), 1, "the row's minimum")
  slash("reset " .. p .. "barMaxMode")
  slash("reset " .. p .. "barMaxValue")
  M.__fireTimers()
  assertEqual(NS.GetSetting(p .. "barMaxMode"), before[1])
  assertEqual(NS.GetSetting(p .. "barMaxValue"), before[2])
end)

-- TS-9 (docs/test-sim/2026-12-14): a heal-absorb bar paints its share of its own maximum, and the
-- `healabsorb` labels are worded by Player heal absorb's mode, not the Player bar's.
-- red under: ShareOf reading the Player bar.
test("Bar maximum: the healabsorb steps are each heal-absorb bar's share of its own maximum, worded by Player heal absorb's mode", function()
  local saved = M.__maxHealth.player
  local rec = paintRecorder(NS.bars.playerheal)
  local ok, err = pcall(function()
    M.__maxHealth.player = 250000
    withStored("player", { barMaxMode = "health" }, nil, function()
      withStored("playerheal", { enabled = true, barMaxMode = "custom", barMaxValue = 50000 }, nil, function()
        settle()
        local sc = NS.SimHost.SCENARIOS
        local steps = sc.defs.healabsorb.timeline(sc.defs.healabsorb, { scenario = "healabsorb" })
        assertTrue(steps[1].label:find("of the bar's maximum", 1, true) ~= nil,
          "the label names the bar's maximum: " .. steps[1].label)
        local shield = sc.defs.fight.timeline(sc.defs.fight, { scenario = "fight" })
        assertTrue(shield[1].label:find("of your health", 1, true) ~= nil,
          "the shield story still reads the Player bar's mode: " .. shield[1].label)
        slash("sim start healabsorb")
        slash("sim step")
        local f = NS.SimHost.SCENARIO_FRACTIONS.healabsorb[1]
        assertEqual(rec.hi, 50000, "the step's scale is Player heal absorb's Custom maximum")
        assertEqual(rec.value, math.floor(f * 50000 + 0.5), "the step's value is its share of it")
        settle()
      end)
    end)
  end)
  rec.restore()
  M.__maxHealth.player = saved
  settle()
  if not ok then error(err, 0) end
end)

-- TS-1 (docs/test-sim/2026-12-31): a step's words were fixed when its list was built, so a Bar maximum
-- changed mid-session left the step window naming the old share beside a bar already repainted against
-- the new one. The panel row is asked for its words, and the change repaints a shown window.
-- red under: a panel descriptor with no stepLabel, or an appearance pass that leaves the window alone.
local function stepRowLabels()
  local out = {}
  for _, row in ipairs(NS.Sim:PanelRows()) do
    if tostring(row.label):find("^Shield at") then out[#out + 1] = row.label end
  end
  return out
end

local function assertShares(want, what)
  local labels = stepRowLabels()
  assertTrue(#labels > 0, what .. ": the window lists the steps")
  for _, label in ipairs(labels) do
    assertTrue(label:find(want, 1, true) ~= nil, what .. ": " .. label)
  end
end

test("Bar maximum: changed mid-session, the step window names the new share at once", function()
  local refreshed, real = 0, NS.Sim.RefreshPanel
  local ok, err = pcall(function()
    withStored("player", { barMaxMode = "health" }, nil, function()
      settle()
      slash("sim start fight")
      slash("sim step")
      assertShares("of your health", "before")
      NS.Sim.RefreshPanel = function(...) refreshed = refreshed + 1 return real(...) end
      NS.SetByPath("units.player.barMaxMode", "custom")
      assertShares("of the bar's maximum", "after")
      assertEqual(refreshed, 1, "the shown window is repainted by the change, once")
      NS.bus:SendMessage(NS.MSG.APPEARANCE)
      assertEqual(refreshed, 1, "and not by a pass that changes no share")
    end)
  end)
  NS.Sim.RefreshPanel = real
  settle()
  NS.Sim:HidePanel()
  if not ok then error(err, 0) end
end)

test("Bar maximum: changed with the step window idle, its list names the new share at once", function()
  local refreshed, real = 0, NS.Sim.RefreshPanel
  local ok, err = pcall(function()
    withStored("player", { barMaxMode = "health" }, nil, function()
      settle()
      NS.Sim:ShowPanel()
      NS.bus:SendMessage(NS.MSG.APPEARANCE)
      NS.Sim.RefreshPanel = function(...) refreshed = refreshed + 1 return real(...) end
      NS.SetByPath("units.player.barMaxMode", "percent")
      assertEqual(refreshed, 1, "the shown window is repainted")
      assertShares("of the bar's maximum", "after")
    end)
  end)
  NS.Sim.RefreshPanel = real
  NS.Sim:HidePanel()
  if not ok then error(err, 0) end
end)
