local T = _G.AT_TEST
local NS = T.NS
local test, assertEqual, assertTrue =
  T.test, T.assertEqual, T.assertTrue

-- Kept tabs (LibKa0s OptionsTabbed minor 4, `opts.keep` and `O.ViewSwitch`; the perf run's X-1,
-- Ka0sAddonsCommonTasks docs/2026-12-19-PERF_LOADS_WINDOWS/). A tab click, and the Appearance
-- page's unit picker, used to release the whole tab and build the next one from nothing: 38-57
-- AceGUI widgets and up to 0.6 MB a click offline, estimated 10-30 ms in the client (the audit's
-- rows 1 and 2). With `keep`, the body a click leaves is kept hidden, and a click back re-shows the
-- same widgets with their values re-read. These cases pin that, and that a re-shown body is not
-- stale.

local Helpers = NS.Helpers
local AceGUI = T.mocks.LibStub("AceGUI-3.0")

local function show(panel) panel:Show(); panel:__fire("OnShow") end
local function hide(panel) panel:Hide(); panel:__fire("OnHide") end

local function tabButtons(ctx)
  local out = {}
  for _, f in ipairs(ctx.__tabKids or {}) do
    if f.__frameType == "Button" then out[#out + 1] = f end
  end
  return out
end

local function generalCtx()
  for _, c in ipairs(Helpers.__panels()) do
    if c.pageKey == "general" and c.scroll then return c end
  end
end

-- How many AceGUI widgets `fn` made.
local function made(fn)
  local n0 = #AceGUI.__created
  fn()
  return #AceGUI.__created - n0
end

-- Every "Use class color" checkbox on the scroll, in order (the Bar tab draws three).
local function classColorBoxes(ctx)
  local out = {}
  local function walk(w)
    for _, child in ipairs(w.children or {}) do
      if child.type == "CheckBox" and child.labelText == "Use class color" then out[#out + 1] = child end
      walk(child)
    end
  end
  walk(ctx.scroll)
  return out
end

-- The Appearance page for the player, unmirrored, on its first tab; `body(ctx)` then puts it back.
local function withAppearance(body)
  local panel = T.mocks.__subcategories["Appearance"]
  show(panel)
  local ctx = Helpers.__lastUnitCtx
  if ctx.unit ~= "player" then
    local dd = ctx.__bannerWidget
    dd.callbacks.OnValueChanged(dd, "OnValueChanged", "player")
    ctx = Helpers.__lastUnitCtx
  end
  tabButtons(ctx)[1]:__fire("OnClick")
  local ok, err = pcall(body, ctx)
  tabButtons(ctx)[1]:__fire("OnClick")
  hide(panel)
  if not ok then error(err, 0) end
end

test("Appearance: a click back onto a visited tab re-shows its rows and builds only the unit block", function()
  -- red under: RenderUnitPanel's RenderTabbedSchema without `keep = true` (every click back builds
  -- the Bar tab's rows again).
  withAppearance(function(ctx)
    local first = made(function() tabButtons(ctx)[2]:__fire("OnClick") end)
    local bars = classColorBoxes(ctx)
    assertTrue(#bars >= 1, "the Bar tab draws its class-color boxes")
    tabButtons(ctx)[1]:__fire("OnClick")
    local again = made(function() tabButtons(ctx)[2]:__fire("OnClick") end)
    -- The unit block: its cells plus the SimpleGroup PageHeader draws them into.
    local chrome = #(ctx.__chromeWidgets or {}) + 1
    assertTrue(chrome > 1, "the unit block is redrawn above the strip on every click")
    assertTrue(again <= chrome,
      ("the click back made %d widgets, no more than the unit block's %d (the first visit made %d)")
        :format(again, chrome, first))
    assertTrue(classColorBoxes(ctx)[1] == bars[1], "the Bar tab's own widgets are back on screen")
  end)
end)

test("Appearance: a kept tab re-reads its values when it is shown again", function()
  -- red under: a re-show that puts the widgets back without running their refreshers.
  withAppearance(function(ctx)
    tabButtons(ctx)[2]:__fire("OnClick")
    tabButtons(ctx)[1]:__fire("OnClick")
    local path = "units.player.useClassColorBar"
    local saved = NS.GetSetting(path)
    NS.SetByPath(path, not saved)
    tabButtons(ctx)[2]:__fire("OnClick")
    local box = classColorBoxes(ctx)[1]
    NS.SetByPath(path, saved)
    assertEqual(box:GetValue() and true or false, (not saved) and true or false,
      "the Bar color's class-color box reads the value written while the tab was away")
  end)
end)

test("Appearance: picking a unit visited before re-shows that unit's rows", function()
  -- red under: the unit picker calling RenderUnitPanel outside Helpers.ViewSwitch (a unit switch is
  -- then a plain ClearScroll, which lets every kept body go).
  withAppearance(function(ctx)
    local cfg = NS.db.profile.units.target
    local savedMirror = cfg.mirror
    cfg.mirror = false
    local function pick(unit)
      local dd = ctx.__bannerWidget
      dd.callbacks.OnValueChanged(dd, "OnValueChanged", unit)
    end
    local ok, err = pcall(function()
      local first = made(function() pick("target") end)
      assertEqual(ctx.unit, "target")
      pick("player")
      local again = made(function() pick("target") end)
      local chrome = #(ctx.__chromeWidgets or {}) + 1   -- its cells and their SimpleGroup
      assertTrue(again <= chrome,
        ("picking target again made %d widgets, no more than the unit block's %d (the first pick made %d)")
          :format(again, chrome, first))
      pick("player")
    end)
    cfg.mirror = savedMirror
    if not ok then error(err, 0) end
  end)
end)

test("Appearance: a tab kept while a unit was linked is not re-shown once it is unlinked", function()
  -- D-2 of the settings review of 2026-12-30. Size and position draws rows for a linked unit too, so
  -- the library's own key (page, unit, tab, disabled) no longer tells the two bodies apart.
  -- red under: dropping `keepKey` from settings/UnitPanel.lua.
  withAppearance(function(ctx)
    local cfg = NS.db.profile.units.target
    local savedMirror = cfg.mirror
    cfg.mirror = true
    local function pick(unit)
      local dd = ctx.__bannerWidget
      dd.callbacks.OnValueChanged(dd, "OnValueChanged", unit)
    end
    local function drawsWidth()
      local found = false
      local function walk(w)
        for _, child in ipairs(w.children or {}) do
          if child.labelText == "Bar width (px)" then found = true end
          walk(child)
        end
      end
      walk(ctx.scroll)
      return found
    end
    local ok, err = pcall(function()
      pick("target")
      assertTrue(not drawsWidth(), "linked: the width is the Player bar's")
      pick("player")
      cfg.mirror = false   -- what the page's Defaults does while Player is on screen: refreshers alone
      pick("target")
      assertTrue(drawsWidth(), "unlinked: its own width is drawn, not the kept linked body")
      pick("player")
    end)
    cfg.mirror = savedMirror
    if not ok then error(err, 0) end
  end)
end)

test("Appearance: a structural refresh lets the kept tabs go", function()
  -- red under: the page keeping a body across RefreshPanel(ctx, true) (a profile switch, a skin
  -- change), which would re-show rows a structural change has redrawn.
  withAppearance(function(ctx)
    tabButtons(ctx)[2]:__fire("OnClick")
    tabButtons(ctx)[1]:__fire("OnClick")
    assertTrue(ctx.__kept ~= nil and next(ctx.__kept) ~= nil, "the Bar tab is kept")
    Helpers.RefreshPanel(ctx, true)
    assertTrue(ctx.__kept == nil or next(ctx.__kept) == nil, "the refresh let it go")
  end)
end)

test("General: a click back onto a visited tab builds nothing", function()
  -- red under: General's RenderTabbedSchema without `keep = true`.
  local panel = T.mocks.__subcategories["General"]
  show(panel)
  local ctx = generalCtx()
  local ok, err = pcall(function()
    tabButtons(ctx)[1]:__fire("OnClick")
    local first = made(function() tabButtons(ctx)[2]:__fire("OnClick") end)
    assertTrue(first > 0, "the first visit to Behavior builds its rows")
    tabButtons(ctx)[1]:__fire("OnClick")
    local again = made(function() tabButtons(ctx)[2]:__fire("OnClick") end)
    assertEqual(again, 0, "the click back onto Behavior made no widget")
    tabButtons(ctx)[1]:__fire("OnClick")
  end)
  hide(panel)
  if not ok then error(err, 0) end
end)

-- The checkbox labeled `label` on the scroll (General's Master controls draws one each).
local function boxLabeled(ctx, label)
  local found
  local function walk(w)
    for _, child in ipairs(w.children or {}) do
      if not found and child.type == "CheckBox" and child.labelText == label then found = child end
      walk(child)
    end
  end
  walk(ctx.scroll)
  return found
end

local function ticked(box) return box:GetValue() and true or false end

test("General: a kept Master controls tab re-reads Sim mode and Lock frame on its return", function()
  -- red under: the Sim mode or locked row built without its refresher (a kept body showing its first
  -- values). docs/test-sim/2026-12-26 TS-1: the mode boxes follow a session started, or a lock flipped,
  -- while the tab was kept hidden.
  local panel = T.mocks.__subcategories["General"]
  local savedLocked = NS.GetSetting("locked")
  local addon = NS.addon
  local realSchedule = addon.ScheduleTimer
  -- the mock fires every queued timer whatever its delay: drop the session's 6 h hold expiry, as
  -- tests/test_sim.lua does
  addon.ScheduleTimer = function(self, fn, delay, ...)
    if delay and delay >= 3600 then return {} end
    return realSchedule(self, fn, delay, ...)
  end
  NS.SetByPath("locked", true)
  show(panel)
  local ctx = generalCtx()
  local ok, err = pcall(function()
    tabButtons(ctx)[1]:__fire("OnClick")
    local sim, lock = boxLabeled(ctx, "Sim mode"), boxLabeled(ctx, "Lock frame")
    assertTrue(sim ~= nil and lock ~= nil, "Master controls draws Sim mode and Lock frame")
    assertEqual(ticked(sim), false, "no session yet")
    assertEqual(ticked(lock), true, "locked")
    tabButtons(ctx)[2]:__fire("OnClick")   -- Behavior; Master controls kept hidden
    NS.Slash:OnSlash("sim start fight")
    assertTrue(NS.Sim:IsActive(), "the session started")
    NS.SetByPath("locked", false)
    tabButtons(ctx)[1]:__fire("OnClick")
    assertTrue(boxLabeled(ctx, "Sim mode") == sim, "the same kept widget is back")
    assertEqual(ticked(sim), true, "Sim mode reads the session started while away")
    assertEqual(ticked(lock), false, "Lock frame reads the unlock made while away")
    tabButtons(ctx)[2]:__fire("OnClick")
    -- Sim mode is on while a session runs or its step window shows (NS.IsSimOn): stop and close both
    NS.Slash:OnSlash("sim stop")
    NS.Sim.HidePanel()
    assertTrue(not NS.IsSimMode(), "sim mode off")
    NS.SetByPath("locked", true)
    tabButtons(ctx)[1]:__fire("OnClick")
    assertEqual(ticked(sim), false, "Sim mode reads the stop made while away")
    assertEqual(ticked(lock), true, "Lock frame reads the re-lock made while away")
  end)
  hide(panel)
  addon.ScheduleTimer = realSchedule
  if NS.Sim:IsActive() then NS.Sim:Stop("stop") end
  NS.ClearPreview()
  NS.Sim.HidePanel()
  NS.SetByPath("locked", savedLocked)
  if not ok then error(err, 0) end
end)
