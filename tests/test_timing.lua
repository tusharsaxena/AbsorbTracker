local T = _G.AT_TEST
local NS = T.NS
local test, assertEqual, assertTrue =
  T.test, T.assertEqual, T.assertTrue

-- The in-game open timer (LibKa0s DebugLogTiming 1, `D:OpenTimer`; LibKa0s#149, the perf run's
-- PL-LK-149). The offline perf scenarios count widgets; only the client says how long a settings
-- draw or a tab click really takes, so each open and transition the audit named writes one
-- [TIMING] line to `/at debug` and is counted in the diagnostics report's timing section. These
-- cases pin the labels, the section and the long-frame watch.

local Helpers = NS.Helpers
local D = NS.DebugLog

local function show(panel) panel:Show(); panel:__fire("OnShow") end
local function hide(panel) panel:Hide(); panel:__fire("OnHide") end

local function tabButtons(ctx)
  local out = {}
  for _, f in ipairs(ctx.__tabKids or {}) do
    if f.__frameType == "Button" then out[#out + 1] = f end
  end
  return out
end

--- How many times `label` was timed this session.
local function timed(label)
  for _, k in ipairs(D:Timings()) do
    if k.label == label then return k.count end
  end
  return 0
end

test("timing: the Appearance page's draw, a tab click and a unit pick are each timed", function()
  -- red under: the page's renderer, its `rerender` or the unit picker without NS.TimeOpen.
  local panel = T.mocks.__subcategories["Appearance"]
  Helpers.RefreshPanel(Helpers.__lastUnitCtx or {}, true)   -- dirty: the next show draws
  local page0, tab0, unit0 = timed("Appearance page"), timed("Appearance tab"), timed("Appearance unit")
  show(panel)
  local ctx = Helpers.__lastUnitCtx
  local ok, err = pcall(function()
    assertTrue(timed("Appearance page") > page0, "the page's draw is timed")
    tabButtons(ctx)[2]:__fire("OnClick")
    assertEqual(timed("Appearance tab"), tab0 + 1, "a tab click is timed once")
    tabButtons(ctx)[1]:__fire("OnClick")
    local dd = ctx.__bannerWidget
    local back = ctx.unit
    dd.callbacks.OnValueChanged(dd, "OnValueChanged", back == "target" and "focus" or "target")
    assertEqual(timed("Appearance unit"), unit0 + 1, "a unit pick is timed once")
    dd = ctx.__bannerWidget
    dd.callbacks.OnValueChanged(dd, "OnValueChanged", back)
  end)
  hide(panel)
  if not ok then error(err, 0) end
end)

test("timing: the General page's draw and a tab click are each timed", function()
  local panel = T.mocks.__subcategories["General"]
  local ctx
  for _, c in ipairs(Helpers.__panels()) do
    if c.pageKey == "general" and c.scroll then ctx = c end
  end
  if ctx then Helpers.RefreshPanel(ctx, true) end
  local page0, tab0 = timed("General page"), timed("General tab")
  show(panel)
  for _, c in ipairs(Helpers.__panels()) do
    if c.pageKey == "general" and c.scroll then ctx = c end
  end
  local ok, err = pcall(function()
    assertTrue(timed("General page") > page0, "the page's draw is timed")
    tabButtons(ctx)[2]:__fire("OnClick")
    assertEqual(timed("General tab"), tab0 + 1, "a tab click is timed once")
    tabButtons(ctx)[1]:__fire("OnClick")
  end)
  hide(panel)
  if not ok then error(err, 0) end
end)

test("timing: the skin picker's show is timed", function()
  -- The one-time notice down for the call: a suite run on its own (--jobs) has it still due, and a
  -- due notice is shown in the picker's place.
  local seen, notice = NS.db.profile.skin.pickerSeen, NS.MaybeShowSkinNotice
  local n0 = timed("Skin picker")
  NS.db.profile.skin.pickerSeen = false
  NS.MaybeShowSkinNotice = function() return nil end
  local ok, err = pcall(NS.MaybeShowSkinPicker)
  NS.MaybeShowSkinNotice = notice
  NS.db.profile.skin.pickerSeen = seen
  NS.HideSkinPicker()
  assertTrue(ok, tostring(err))
  assertEqual(timed("Skin picker"), n0 + 1, "one show, one timing")
end)

test("timing: the diagnostics report carries the timing section", function()
  -- red under: NS.Diagnostics.Sections without { "timing", ... }.
  local r = D:BuildDiagnostics()
  local hit
  for _, l in ipairs(r.lines) do
    if l[1] == "TIMING" then hit = l[2] end
  end
  assertTrue(hit ~= nil, "a [TIMING] line in the report")
end)

test("timing: the long-frame watch runs while logging is on, and only then", function()
  -- red under: no D:WatchLongFrames(true) at setup (core/DebugLogSetup.lua).
  local was = D:IsEnabled()
  D:SetEnabled(true)
  local f = D:__longFrameWatcher()
  local on = f ~= nil and f:GetScript("OnUpdate") ~= nil
  D:SetEnabled(false)
  local off = f == nil or f:GetScript("OnUpdate") == nil
  D:SetEnabled(was)
  assertTrue(on, "logging on: the watch's OnUpdate is set")
  assertTrue(off, "logging off: no OnUpdate")
end)
