local T = _G.AT_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse =
  T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- `/at sim` (SG-AT-1): LibKa0s-Sim-1.0's session and step window over a made-up shield fight painted on
-- the bars, like MultiMeters' and KickCD's. The session holds the bars, stores nothing, honors each
-- step's wait, and leaves no hold or timer behind when it ends.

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

local function drain()
  for _ = 1, 60 do
    M.__now = M.__now + 3
    if M.__fireTimers() == 0 then return end
  end
end

-- The mock fires every queued timer whatever its delay, which would run the session's 6 h hold expiry on
-- the first drain; a start that drops that one timer lets the steps play out.
local function start(scenario)
  local addon = NS.addon
  local real = addon.ScheduleTimer
  addon.ScheduleTimer = function(self, fn, delay, ...)
    if delay and delay >= 3600 then return {} end
    return real(self, fn, delay, ...)
  end
  slash("sim start " .. scenario)
  addon.ScheduleTimer = real
end

-- Record what `bar`'s fill and text were last handed: the mock StatusBar and FontString keep no min,
-- max, value or text of their own.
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

local function reset()
  if NS.Sim:IsActive() then NS.Sim:Stop("stop") end
  NS.ClearPreview()
  drain()
end

test("sim: COMMANDS carries a sim row", function()
  local found
  for _, e in ipairs(NS.COMMANDS) do if e[1] == "sim" then found = e end end
  assertTrue(found ~= nil, "a sim verb")
end)

test("sim: the library session is bound and the seam wraps nothing", function()
  assertTrue(NS.Sim ~= nil and NS.Sim.RunVerb ~= nil, "a session")
  assertEqual(#NS.SimSeam:Unwrapped(), 0, "nothing escaped the seam")
end)

test("sim: four scenarios, each a list of shield or heal-absorb steps with a wait", function()
  local sc = NS.SimHost.SCENARIOS
  assertEqual(table.concat(sc.names, ","), "fight,drain,refresh,healabsorb")
  for _, name in ipairs(sc.names) do
    local steps = sc.defs[name].timeline(sc.defs[name], { scenario = name })
    assertTrue(#steps >= 5, name)
    for _, s in ipairs(steps) do
      assertEqual(s.kind, name == "healabsorb" and "healAbsorb" or "shield", name)
      assertTrue(type(s.fraction) == "number" and type(s.wait) == "number", name)
    end
  end
end)

test("sim: the step delay setting paces every step (SG-AT-1)", function()
  -- red under: DelayAfter answered the scripted wait whatever the slider said.
  local steps = NS.SimHost.SCENARIOS.defs.fight.timeline(nil, { scenario = "fight" })
  assertEqual(NS.GetSetting("sim.stepDelay"), 1, "the default")
  assertEqual(NS.SimHost.DelayAfter(steps[1]), 1)
  assertTrue(NS.SetByPath("sim.stepDelay", 4))
  assertEqual(NS.SimHost.DelayAfter(steps[1]), 4)
  assertEqual(NS.SimHost.DelayAfter(steps[#steps]), 4)
  assertFalse(NS.SetByPath("sim.stepDelay", 0.3), "a pace the slider cannot make is refused")
  NS.SetByPath("sim.stepDelay", 1)
end)

test("sim: with no valid setting a step's wait is the gap to the next, the last waits the default", function()
  local steps = NS.SimHost.SCENARIOS.defs.fight.timeline(nil, { scenario = "fight" })
  local was = NS.db.profile.sim.stepDelay
  NS.db.profile.sim.stepDelay = 0.3
  assertEqual(NS.SimHost.DelayAfter(steps[1]), 1.5)
  assertEqual(NS.SimHost.DelayAfter(steps[5]), 1)   -- 6 -> 7
  assertEqual(NS.SimHost.DelayAfter(steps[#steps]), NS.SimHost.DEFAULT_WAIT)
  NS.db.profile.sim.stepDelay = was
end)

test("sim: a bad word prints the usage and holds nothing", function()
  reset()
  slash("sim wibble")
  assertEqual(NS.testHoldUntil, nil, "no hold")
  assertFalse(NS.Sim:IsActive())
end)

test("sim: stop with nothing running says so", function()
  reset()
  assertTrue(slash("sim stop") ~= "", "it said something")
end)

test("sim: a start holds the bars, opens the stepper and plays the steps", function()
  reset()
  start("fight")
  assertTrue(NS.Sim:IsActive(), "active")
  assertTrue(NS.testHoldUntil ~= nil, "the bars are held")
  drain()
  local steps = NS.Sim:Steps()
  assertTrue(#steps > 0 and steps[#steps].ranAt ~= nil, "the run reached the last step")
  reset()
end)

-- TS-4 (docs/test-sim/2026-12-09): read the bar, not PaintHold's argument. The case used to record
-- what NS.PaintHold was handed, so a paint that reached no bar still passed (testing-§12).
-- red under: paintHold returning without painting.
test("sim: the held shield is what the last step painted", function()
  reset()
  local bar = NS.bars.player
  local rec = paintRecorder(bar)
  local ok, err = pcall(function()
    local scale = NS.SimHost.ReadScale()
    local fractions = NS.SimHost.SCENARIO_FRACTIONS.drain
    slash("sim start drain")
    slash("sim step")
    local first = math.floor(fractions[1] * scale + 0.5)
    assertEqual(rec.value, first, "the first step reached the Player bar's fill")
    assertEqual(rec.text, M.AbbreviateNumbers(first), "and its text")
    for _ = 2, #fractions do slash("sim step") end
    local last = math.floor(fractions[#fractions] * scale + 0.5)
    assertEqual(rec.value, last, "the last step is what the fill holds")
    assertEqual(rec.text, M.AbbreviateNumbers(last), "and what the text reads")
  end)
  rec.restore()
  reset()
  if not ok then error(err, 0) end
end)

test("sim: a manual step paints one value and holds the run", function()
  reset()
  slash("sim start fight")
  slash("sim step")
  assertEqual(NS.Sim:Status().active, true)
  reset()
end)

test("sim: stop ends the session and clears the hold", function()
  reset()
  slash("sim start fight")
  slash("sim stop")
  assertFalse(NS.Sim:IsActive())
  assertEqual(NS.testHoldUntil, nil, "hold cleared")
  assertTrue(slash("sim stop") ~= "", "and nothing is left running")
end)

test("sim: clearing the preview mid-sim (a stand-down, a second hold) ends the session", function()
  reset()
  slash("sim start fight")
  NS.ClearPreview()
  assertFalse(NS.Sim:IsActive(), "the session ended with the hold")
  local painted = 0
  local real = NS.PaintHold
  NS.PaintHold = function(...) painted = painted + 1 return real(...) end
  drain()
  NS.PaintHold = real
  assertEqual(painted, 0, "no step paints after the hold was cleared")
end)

-- TS-2 (docs/test-sim/2026-12-16): Host.Refusal lets a session start with the bars unlocked, so a
-- lock toggle during it neither stops nor restarts it (preview-mode, the simulator's refusal bullet,
-- since v2.129.0). The lock row ends only a `/at debug hold`, and the appearance pass leaves the
-- step on the bars rather than painting the placeholder over it.
-- red under: the lock onChange's ClearPreview stopping the session, or the appearance pass
-- painting the placeholder over a running session's step.
test("sim: unlocking and re-locking during a session neither stops it nor restarts it", function()
  local savedLocked, savedVis = NS.GetSetting("locked"), NS.GetSetting("visibility")
  local savedTarget = M.__unitExists.target
  reset()
  NS.SetByPath("locked", true)
  NS.SetByPath("visibility", "always")
  M.__unitExists.target = false
  NS.bus:SendMessage(NS.MSG.VISIBILITY)
  local rec = paintRecorder(NS.bars.player)
  local ok, err = pcall(function()
    start("fight")
    slash("sim step")
    slash("sim step")
    local before = NS.Sim:Status()
    assertEqual(before.pos, 2, "two steps played")
    local value, text = rec.value, rec.text
    assertTrue(type(value) == "number" and value > 1, "a step painted the Player bar: " .. tostring(value))
    local starts = 0
    local realPrepare = NS.SimHost.Prepare
    NS.SimHost.Prepare = function(...) starts = starts + 1 return realPrepare(...) end
    local said = slash("unlock")
    assertTrue(NS.Sim:IsActive(), "unlocking keeps the session")
    assertEqual(NS.Sim:Status().pos, before.pos, "on the same step")
    assertEqual(rec.value, value, "the Player bar keeps the step's value, not the placeholder")
    assertEqual(rec.text, text, "and its text")
    assertTrue(NS.bars.player.simStrip:IsShown(), "and its strip")
    assertTrue(said:find("Simulation stopped", 1, true) == nil, "no stop line: " .. said)
    said = slash("lock")
    assertTrue(NS.Sim:IsActive(), "re-locking keeps the session")
    assertEqual(NS.Sim:Status().pos, before.pos, "still on the same step")
    assertEqual(rec.value, value, "still the step's value")
    assertTrue(NS.bars.target:IsShown(), "the Target bar (no target) stays shown under the sim")
    assertTrue(NS.bars.target.simStrip:IsShown(), "with its strip")
    assertTrue(said:find("Simulation stopped", 1, true) == nil, "no stop line: " .. said)
    NS.SimHost.Prepare = realPrepare
    assertEqual(starts, 0, "neither toggle restarted the session")
    assertEqual(NS.Sim:Status().startedAt, before.startedAt, "the same session throughout")
    slash("debug hold 5000 3")
    assertFalse(NS.Sim:IsActive(), "a debug hold still ends it")
  end)
  rec.restore()
  NS.ClearPreview()
  M.__unitExists.target = savedTarget
  NS.SetByPath("visibility", savedVis)
  NS.SetByPath("locked", savedLocked)
  reset()
  NS.Sim:HidePanel()
  NS.bus:SendMessage(NS.MSG.VISIBILITY)
  if not ok then error(err, 0) end
end)

test("sim: a debug hold mid-sim replaces the sim", function()
  reset()
  slash("sim start fight")
  slash("debug hold 5000 3")
  assertFalse(NS.Sim:IsActive(), "the hold ended the session")
  NS.ClearPreview()
end)

test("sim: stop with the bars unlocked gives them their placeholder back", function()
  reset()
  slash("sim start fight")
  local placeholders = 0
  local real, inPreview = NS.PaintPlaceholder, NS.InPreview
  NS.PaintPlaceholder = function(...) placeholders = placeholders + 1 return real(...) end
  NS.InPreview = function() return true end
  slash("sim stop")
  NS.InPreview, NS.PaintPlaceholder = inPreview, real
  assertTrue(placeholders > 0, "the placeholder is painted before the repaint")
end)

test("sim: a disabled addon refuses and holds nothing", function()
  reset()
  NS.SetByPath("enabled", false)
  local ok, out = pcall(slash, "sim start fight")
  NS.SetByPath("enabled", true)
  drain()
  assertTrue(ok, tostring(out))
  assertFalse(NS.Sim:IsActive())
  assertEqual(NS.testHoldUntil, nil, "no hold")
end)

test("sim: a running perf capture refuses on the collection's perf line", function()
  -- red under: the capture rung re-spelled in Host.Refusal (slash-commands-§7, ABT-5).
  reset()
  local savedOn = NS.Perf.on
  NS.Perf.on = true
  local ok, out = pcall(slash, "sim start fight")
  NS.Perf.on = savedOn
  drain()
  assertTrue(ok, tostring(out))
  assertFalse(NS.Sim:IsActive(), "no session")
  assertTrue(out:find("Not available during a performance capture.", 1, true) ~= nil, out)
end)

-- preview-mode: a simulator MUST refuse to start in combat, in an instance, or in a group, on every
-- surface alike, and the library adds no world rule of its own, so the host's refusal carries them
-- (ABT-2). Each case sets one condition through the kit's world context.
local function refusedWhile(what, set, unset, line)
  reset()
  NS.Sim:HidePanel()
  set()
  local ok, out = pcall(slash, "sim start fight")
  unset()
  drain()
  assertTrue(ok, tostring(out))
  assertFalse(NS.Sim:IsActive(), what .. ": no session")
  assertFalse(NS.IsSimMode(), what .. ": the Sim mode box stays unticked")
  assertTrue(out:find(line, 1, true) ~= nil, what .. ": " .. out)
end

-- red under: no combat rung in Host.Refusal.
test("sim: a start in combat is refused", function()
  local saved = M.__inCombat
  refusedWhile("combat", function() M.__inCombat = true end, function() M.__inCombat = saved end,
    "A simulation cannot start in combat.")
end)

-- red under: no instance rung in Host.Refusal.
test("sim: a start in an instance is refused", function()
  local saved, savedType = M.__context.inInstance, M.__context.instanceType
  refusedWhile("instance", function() M.__context.inInstance, M.__context.instanceType = true, "party" end,
    function() M.__context.inInstance, M.__context.instanceType = saved, savedType end,
    "A simulation cannot start in an instance.")
end)

-- red under: no group rung in Host.Refusal.
test("sim: a start in a group is refused", function()
  local saved = M.__context.inGroup
  refusedWhile("group", function() M.__context.inGroup = true end, function() M.__context.inGroup = saved end,
    "A simulation cannot start in a group.")
end)

test("sim: the launcher's mode row follows the session", function()
  reset()
  assertFalse(NS.IsSimRunning())
  slash("sim start fight")
  assertTrue(NS.IsSimRunning())
  NS.ToggleSim()
  assertFalse(NS.IsSimRunning())
end)

-- R6-SIM (Ka0sAddonsCommonTasks docs/2026-11-03-SMOKE_ROUND6, the owner's "a sim checkbox in settings
-- (next to test)"): Master controls carries the library's Sim mode box (OptionsCompose minor 19), fed
-- the SAME isSimMode / toggleSim pair the launcher descriptor carries, so the box, the launcher's Sim
-- mode entry and `/at sim` are one act. This addon has no Test mode row (the lock is its preview), so
-- the box sits beside Lock frame.

local function slashSource(path)
  local f = assert(io.open(path, "r"))
  local src = f:read("*a")
  f:close()
  return src
end

-- red under: no sim hooks on the MasterControls spec (the library then draws no row).
test("sim box: Master controls draws a session-only Sim mode row beside Lock frame", function()
  local row = NS.FindSchemaRow("state.sim")
  assertTrue(row ~= nil, "a state.sim row")
  assertEqual(row.label, "Sim mode")
  assertEqual(row.group, "Master controls")
  assertEqual(row.sessionOnly, true, "nothing is stored")
  assertEqual(row.default, false)
  local master = {}
  for _, r in ipairs(NS.SchemaForPage("general")) do
    if r.group == "Master controls" then master[#master + 1] = r.path end
  end
  local lockAt
  for i, path in ipairs(master) do if path == "locked" then lockAt = i end end
  assertEqual(master[lockAt + 1], "state.sim", "straight after Lock frame, in its second column")
end)

-- red under: the launcher and the box built their own pairs (launcher-§1's one act).
test("sim box: the box and the launcher take the one NS pair", function()
  for _, path in ipairs({ "core/LauncherSetup.lua", "settings/General.lua" }) do
    local src = slashSource(path)
    assertTrue(src:find("isSimMode%s*=%s*NS%.IsSimMode[%s,]") ~= nil, path .. " passes NS.IsSimMode")
    assertTrue(src:find("toggleSim%s*=%s*NS%.ToggleSimMode[%s,]") ~= nil, path .. " passes NS.ToggleSimMode")
  end
  assertEqual(type(NS.IsSimMode), "function")
  assertEqual(type(NS.ToggleSimMode), "function")
end)

-- What the tick does is what `/at sim` does, because it IS NS.ToggleSim: from off (no window, no
-- session) the bare verb, which opens the step window idle (SIM-1: nothing plays until a scenario
-- starts). R7-SIM (Ka0sAddonsCommonTasks docs/2026-11-04-SMOKE_ROUND7, call 2, the owner's "checked
-- while the sim window is open and/or a sim is running"): the box reads NS.IsSimMode, which is the
-- window shown OR a session running, so the tick stays ticked; the untick, from either, stops a
-- running sim and closes the window.
-- red under: a row with no hooks, a row that stores its value, a second implementation of the act,
-- or an isSimMode that asks the session alone.
test("sim box: ticking does what /at sim does and stays ticked, unticking stops and closes", function()
  reset()
  NS.Sim:HidePanel()
  assertEqual(NS.GetSetting("state.sim"), false, "unticked with no window and no sim")
  NS.SetByPath("state.sim", true)
  assertTrue(NS.Sim:IsPanelShown(), "the tick opened the step window, as the bare verb does")
  assertFalse(NS.Sim:IsActive(), "and, like the verb, started nothing by itself")
  assertEqual(NS.GetSetting("state.sim"), true, "so the box stays ticked while the window is open")
  slash("sim start fight")
  assertEqual(NS.GetSetting("state.sim"), true, "ticked while a sim runs")
  NS.SetByPath("state.sim", true)
  assertTrue(NS.Sim:IsActive(), "a tick while it runs does not toggle it off")
  NS.SetByPath("state.sim", false)
  assertFalse(NS.Sim:IsActive(), "the untick stopped it")
  assertFalse(NS.Sim:IsPanelShown(), "and closed the window")
  assertEqual(NS.testHoldUntil, nil, "and cleared the hold")
  assertEqual(NS.GetSetting("state.sim"), false)
  NS.SetByPath("state.sim", false)
  assertFalse(NS.Sim:IsActive(), "an untick while off starts nothing")
  assertFalse(NS.Sim:IsPanelShown(), "and opens nothing")
  assertEqual(NS.db.profile.state, nil, "never reaches db.profile")
  reset()
end)

-- R7-SIM: the four states of the owner's rule, read through the box's own row and the launcher's pair.
-- red under: NS.IsSimMode asking only whether a session runs.
test("sim box: the window open and idle reads ticked, closing it reads unticked", function()
  reset()
  NS.Sim:HidePanel()
  slash("sim")
  assertTrue(NS.Sim:IsPanelShown(), "bare /at sim opened the window")
  assertFalse(NS.Sim:IsActive(), "idle")
  assertEqual(NS.GetSetting("state.sim"), true, "the box is ticked with the window open")
  assertTrue(NS.IsSimMode(), "and so is the launcher's entry")
  NS.Sim:HidePanel()
  assertEqual(NS.GetSetting("state.sim"), false, "closing the window unticks it")
  assertFalse(NS.IsSimMode())
  reset()
end)

-- red under: NS.IsSimMode asking only whether the window is shown.
test("sim box: a sim running with its window hidden reads ticked", function()
  reset()
  slash("sim start fight")
  NS.Sim:HidePanel()
  assertTrue(NS.Sim:IsActive(), "the run outlives its window")
  assertEqual(NS.GetSetting("state.sim"), true, "the box stays ticked")
  assertTrue(NS.IsSimMode())
  NS.ToggleSimMode()
  assertFalse(NS.Sim:IsActive(), "one click stops it")
  assertFalse(NS.Sim:IsPanelShown(), "and leaves the window closed")
  assertFalse(NS.IsSimMode())
  reset()
end)

-- red under: unticking a window-open, idle box doing nothing (the verb's stop has no session to end).
test("sim box: the untick with the window open and idle closes it", function()
  reset()
  slash("sim")
  NS.SetByPath("state.sim", false)
  assertFalse(NS.Sim:IsPanelShown(), "the window closed")
  assertFalse(NS.Sim:IsActive(), "nothing started")
  assertEqual(NS.GetSetting("state.sim"), false)
  reset()
end)

-- The step window's own show and hide refresh an open page (its close button and Escape hide the frame
-- directly, never through HidePanel, and the session's listener does not fire for a window alone).
-- Since ABT-13 the library tells the host (LibKa0s-Sim-1.0 minor 7, `d.panel.onShown`), so the host
-- neither wraps the instance's ShowPanel nor finds the frame by its global name. The mock's Show and
-- Hide fire no scripts, so the case fires them as the client would.
-- red under: no OnShow / OnHide hook on the step window.
test("sim box: the step window's show and hide refresh the open page", function()
  reset()
  NS.Sim:HidePanel()
  local calls = 0
  local real = NS.Helpers.RefreshScalars
  NS.Helpers.RefreshScalars = function(...) calls = calls + 1 return real(...) end
  slash("sim")
  local frame
  for _, f in ipairs(T.mocks.__shownFrames()) do if f.__name == "AbsorbTrackerSimPanel" then frame = f end end
  assertTrue(frame ~= nil, "the step window is a shown frame")
  -- The close mark or Escape: the frame hides itself, never through HidePanel.
  local before = calls
  frame:Hide()
  frame:__fire("OnHide")
  assertEqual(calls - before, 1, "the window's own hide refreshed the page once")
  assertEqual(NS.GetSetting("state.sim"), false, "and the box reads unticked")
  before = calls
  frame:Show()
  frame:__fire("OnShow")
  assertEqual(calls - before, 1, "the window's own show refreshed the page once")
  NS.Helpers.RefreshScalars = real
  reset()
end)

-- AT-102 (docs/audits/2026-12-30) and TS-1 (docs/test-sim/2026-12-30): with every bar turned off
-- mid-session the step window is the one thing left on screen that says a simulation is running, so
-- the player cannot close it until the session ends (preview-mode, The in-game simulator).
-- red under: a descriptor with no `close`, or `close = false`, which would pin the idle window too.
test("sim box: the step window cannot be closed while a session runs, and can again when idle", function()
  reset()
  NS.Sim:HidePanel()
  local function onEscapeList()
    local n = 0
    for _, name in ipairs(M.UISpecialFrames) do
      if name == "AbsorbTrackerSimPanel" then n = n + 1 end
    end
    return n
  end
  local ok, err = pcall(function()
    slash("sim")
    local frame
    for _, f in ipairs(M.__shownFrames()) do if f.__name == "AbsorbTrackerSimPanel" then frame = f end end
    assertTrue(frame ~= nil and frame.closeButton ~= nil, "precondition: the window has a close mark")
    assertEqual(onEscapeList(), 1, "idle: Escape closes it")
    assertTrue(frame.closeButton:IsShown(), "idle: the close mark is there")
    slash("sim start fight")
    assertTrue(NS.Sim:IsActive(), "precondition: a session runs")
    assertEqual(onEscapeList(), 0, "running: Escape would close it")
    assertFalse(frame.closeButton:IsShown(), "running: the close mark is still there")
    slash("sim stop")
    assertEqual(onEscapeList(), 1, "stopped: Escape closes it again, once")
    assertTrue(frame.closeButton:IsShown(), "stopped: the close mark is back")
  end)
  reset()
  NS.Sim:HidePanel()
  if not ok then error(err, 0) end
end)

-- ABT-13 (preview-mode: no host member written onto the library instance). The show notification is
-- the library's, so the instance's ShowPanel is the library's own function.
-- red under: modules/Sim.lua assigning a wrapper onto NS.Sim.ShowPanel.
test("sim box: the instance's ShowPanel is the library's own member", function()
  local info = debug.getinfo(NS.Sim.ShowPanel, "S")
  assertTrue(info.source:find("SimPanel.lua", 1, true) ~= nil,
    "NS.Sim.ShowPanel is defined in " .. tostring(info.source))
  assertEqual(NS.SimHost.PANEL_NAME, nil, "no host copy of the library's frame name")
  assertEqual(NS.SimHost.HookPanel, nil, "no host hook on the library's frame")
end)

-- ABT-13: one page refresh per show and per hide, through ShowPanel and HidePanel, every time.
-- red under: the old wrapper, which refreshed on the first show only.
test("sim box: every ShowPanel and HidePanel refreshes the page exactly once", function()
  reset()
  NS.Sim:HidePanel()
  local calls = 0
  local real = NS.Helpers.RefreshScalars
  NS.Helpers.RefreshScalars = function(...) calls = calls + 1 return real(...) end
  local ok, err = pcall(function()
    for round = 1, 2 do
      local before = calls
      NS.Sim:ShowPanel()
      assertEqual(calls - before, 1, "show " .. round .. " refreshed the page once")
      before = calls
      NS.Sim:ShowPanel()
      assertEqual(calls - before, 0, "a show of a shown window is no refresh")
      before = calls
      NS.Sim:HidePanel()
      assertEqual(calls - before, 1, "hide " .. round .. " refreshed the page once")
    end
  end)
  NS.Helpers.RefreshScalars = real
  reset()
  if not ok then error(err, 0) end
end)

-- red under: the row's write falling through to the schema's announce (a three-bar restyle).
test("sim box: the row's write publishes no appearance pass", function()
  assertEqual(type(NS.MasterReactions["state.sim"]), "function", "a declared reaction")
  reset()
  local sent = {}
  local real = NS.bus.SendMessage
  NS.bus.SendMessage = function(self, msg, ...) sent[msg] = true return real(self, msg, ...) end
  NS.MasterReactions["state.sim"](true)
  NS.bus.SendMessage = real
  assertEqual(sent[NS.MSG.APPEARANCE], nil)
end)

-- red under: no listener on the session, so a sim started elsewhere leaves an open box stale.
test("sim box: a sim started or stopped elsewhere refreshes the open page", function()
  reset()
  local calls = 0
  local real = NS.Helpers.RefreshScalars
  NS.Helpers.RefreshScalars = function(...) calls = calls + 1 return real(...) end
  slash("sim start fight")
  local onStart = calls
  slash("sim stop")
  NS.Helpers.RefreshScalars = real
  assertTrue(onStart > 0, "the start refreshed the page")
  assertTrue(calls > onStart, "the stop refreshed it again")
  reset()
end)

-- red under: Reset all settings leaving the row out of its session walk.
test("sim box: Reset all settings stops a running sim and never starts one", function()
  reset()
  NS.Helpers.RestoreAllDefaults()
  T.mocks.__fireTimers()
  assertFalse(NS.Sim:IsActive(), "a reset from idle starts nothing")
  slash("sim start fight")
  NS.Helpers.RestoreAllDefaults()
  assertFalse(NS.Sim:IsActive(), "the reset stopped the sim")
  reset()
end)

-- TS-1 (docs/test-sim/2026-12-09): a session running when combat starts stops with it. OnEnterCombat
-- used to re-lock only, and the re-lock is a no-op on locked bars, so a locked sim's 6 h hold kept
-- live repaints off the bars through a real fight (the Sim document's H6 names combat as a host
-- reason to Stop; preview-mode's combat refusal is the same intent).
-- red under: OnEnterCombat only re-locks, so a locked sim survives the pull.
test("sim: combat starting mid-sim stops the session and releases the hold, locked or unlocked", function()
  local savedLocked = NS.GetSetting("locked")
  for _, locked in ipairs({ true, false }) do
    reset()
    NS.SetByPath("locked", locked)
    start("fight")
    assertTrue(NS.Sim:IsActive(), "the session is running")
    local savedCombat = M.__inCombat
    M.__inCombat = true
    local out = {}
    local cf = M.DEFAULT_CHAT_FRAME
    local old = rawget(cf, "AddMessage")
    cf.AddMessage = function(_, msg) out[#out + 1] = msg end
    local ok, err = pcall(function() NS.addon:OnEnterCombat() end)
    cf.AddMessage = old
    M.__inCombat = savedCombat
    assertTrue(ok, tostring(err))
    local which = locked and "locked" or "unlocked"
    assertFalse(NS.Sim:IsActive(), which .. ": the session stopped")
    assertEqual(NS.testHoldUntil, nil, which .. ": the hold went with it")
    for _, unit in ipairs(NS.Units.LIST) do
      assertFalse(NS.bars[unit].simStrip:IsShown(), which .. ": " .. unit .. "'s strip is hidden")
    end
    local said = table.concat(out, "\n")
    assertTrue(said:find("Simulation stopped: combat started.", 1, true) ~= nil, which .. ": " .. said)
    assertTrue(NS.GetSetting("locked"), which .. ": the fight starts locked")
  end
  NS.SetByPath("locked", savedLocked)
  reset()
end)

-- TS-2 (docs/test-sim/2026-12-09): a locked sim shows every enabled bar. NS.PaintHold paints only the
-- bars the show ladder answers true for, so with General visibility at Only in combat or Never the
-- steps played to an empty screen, and with no target or focus only the Player bar moved. A running
-- session now passes the visibility and unit-exists rungs, as unlocking does; the stand-down and
-- per-unit rungs still win, and the stop hides the bars again.
-- red under: the ladder ignores the session, so visibility "inCombat" hides every bar the sim paints.
test("sim: a locked sim shows every enabled bar, whatever the visibility mode or the unit", function()
  local savedVis, savedLocked = NS.GetSetting("visibility"), NS.GetSetting("locked")
  local savedExists = { target = M.__unitExists.target, focus = M.__unitExists.focus }
  local ok, err = pcall(function()
    for _, mode in ipairs({ "inCombat", "never", "always" }) do
      reset()
      NS.SetByPath("locked", true)
      NS.SetByPath("visibility", mode)
      M.__unitExists.target, M.__unitExists.focus = false, false
      NS.bus:SendMessage(NS.MSG.VISIBILITY)
      if mode ~= "always" then
        assertFalse(NS.bars.player:IsShown(), mode .. ": the Player bar is hidden before the sim")
      end
      assertFalse(NS.bars.target:IsShown(), mode .. ": no target, no Target bar before the sim")
      local recs = {}
      for _, unit in ipairs(NS.Units.LIST) do recs[unit] = paintRecorder(NS.bars[unit]) end
      local painted = pcall(function()
        start("drain")
        drain()
      end)
      for _, unit in ipairs(NS.Units.LIST) do recs[unit].restore() end
      assertTrue(painted, mode .. ": the sim played")
      for _, unit in ipairs(NS.Units.LIST) do
        local bar = NS.bars[unit]
        -- Only the enabled bars: the heal-absorb bars (AT-8) ship off, and stay hidden below.
        if NS.Units.IsEnabled(unit) then
          assertTrue(bar:IsShown(), mode .. ": " .. unit .. " shows while the sim runs")
          assertTrue(type(recs[unit].text) == "string" and recs[unit].text ~= NS.PlaceholderText(unit),
            mode .. ": " .. unit .. " carries a step, not the placeholder")
        else
          assertFalse(bar:IsShown(), mode .. ": the disabled " .. unit .. " stays hidden under the sim")
        end
      end
      slash("sim stop")
      assertFalse(NS.bars.target:IsShown(), mode .. ": the stop hides the Target bar again")
      if mode ~= "always" then
        assertFalse(NS.bars.player:IsShown(), mode .. ": and the Player bar")
      end
    end
    -- A disabled bar stays hidden: the per-unit rung still wins.
    reset()
    NS.SetByPath("visibility", "always")
    NS.SetByPath("units.focus.enabled", false)
    start("drain")
    assertFalse(NS.bars.focus:IsShown(), "a disabled bar stays hidden under the sim")
    assertTrue(NS.bars.target:IsShown(), "while an enabled one shows")
    slash("sim stop")
    NS.SetByPath("units.focus.enabled", true)
  end)
  NS.SetByPath("visibility", savedVis)
  NS.SetByPath("locked", savedLocked)
  M.__unitExists.target, M.__unitExists.focus = savedExists.target, savedExists.focus
  NS.bus:SendMessage(NS.MSG.VISIBILITY)
  reset()
  if not ok then error(err, 0) end
end)

-- TS-3 (docs/test-sim/2026-12-09): the sim fills as live does. Live, the fill is the absorb over the
-- unit's max health (NS.UpdateAbsorbBar); the sim used to scale every value against a 100K floor, so
-- 120K, 158K and 200K all drew a full bar, and its Retail-sized numbers were implausible on Forever.
-- Each step is now a fraction of the player's max health, read once at prepare and used as the scale.
-- red under: paintHold's 100K floor scale.
test("sim: each step fills the bar as live would: value over the player's max health, full past it", function()
  local saved = M.__maxHealth.player
  local rec = paintRecorder(NS.bars.player)
  local ok, err = pcall(function()
    for _, hp in ipairs({ 250000, 4200 }) do   -- a Retail-sized and a Forever-sized character
      reset()
      M.__maxHealth.player = hp
      slash("sim start fight")
      local fractions = NS.SimHost.SCENARIO_FRACTIONS.fight
      local sawOver = false
      for i = 1, #fractions do
        rec.lo, rec.hi, rec.value = nil, nil, nil
        slash("sim step")
        local f = fractions[i]
        assertEqual(rec.lo, 0, hp .. ": step " .. i .. " min")
        assertEqual(rec.hi, hp, hp .. ": step " .. i .. " scales against max health")
        assertEqual(rec.value, math.floor(f * hp + 0.5), hp .. ": step " .. i .. " value")
        if f > 1 then sawOver = true end
      end
      assertTrue(sawOver, hp .. ": one step goes past max health, so the bar reads full")
      reset()
    end
    -- A max health that is not a plain positive number falls back to the debug hold's 100K scale.
    reset()
    M.__maxHealth.player = T.secret(250000)
    rec.hi = nil
    slash("sim start drain")
    slash("sim step")
    assertEqual(rec.hi, NS.SimHost.FALLBACK_SCALE, "an unreadable max health falls back")
  end)
  rec.restore()
  M.__maxHealth.player = saved
  reset()
  if not ok then error(err, 0) end
end)

-- TS-3: the step labels name fractions, so the idle window's step list reads no client value. Each
-- story words its own kind (TS-2, docs/test-sim/2026-12-14).
-- TS-4 (docs/test-sim/2026-12-30): NS.PaintHold ran only when a step played, so a bar turned on, or
-- given another Bar maximum, mid-session stood under its SIM strip unpainted until the next step, and
-- for good on a paused run or its last step. The fixture steps once by hand and plays nothing more.
-- red under: an appearance pass that leaves the current step unpainted.
test("sim: a bar turned on mid-session shows the current step at once", function()
  local units = NS.db.profile.units
  local saved = units.target.enabled
  reset()
  units.target.enabled = false
  NS.bus:SendMessage(NS.MSG.APPEARANCE)
  local rec = paintRecorder(NS.bars.target)
  local ok, err = pcall(function()
    slash("sim start fight")
    slash("sim step")
    assertEqual(rec.value, nil, "precondition: the bar is off and nothing painted it")
    NS.SetByPath("units.target.enabled", true)
    local step = NS.SimHost.step
    assertTrue(NS.bars.target:IsShown(), "the bar shows")
    assertTrue(rec.value ~= nil and rec.hi ~= nil, "and is painted before the next step")
    assertEqual(rec.value, math.floor(step.shield * rec.hi + 0.5), "with the current step's share")
    assertEqual(rec.text, M.AbbreviateNumbers(rec.value), "and its number")
  end)
  rec.restore()
  reset()
  units.target.enabled = saved
  NS.bus:SendMessage(NS.MSG.APPEARANCE)
  if not ok then error(err, 0) end
end)

test("sim: a Bar maximum changed mid-session repaints the current step against it at once", function()
  local units = NS.db.profile.units
  local savedMode, savedMax = units.player.barMaxMode, units.player.barMaxValue
  reset()
  local rec = paintRecorder(NS.bars.player)
  local ok, err = pcall(function()
    slash("sim start fight")
    slash("sim step")
    NS.SetByPath("units.player.barMaxValue", 200000)
    NS.SetByPath("units.player.barMaxMode", "custom")
    assertEqual(rec.hi, 200000, "the new maximum is the scale")
    assertEqual(rec.value, math.floor(NS.SimHost.step.shield * 200000 + 0.5), "and the step is its share")
  end)
  rec.restore()
  reset()
  units.player.barMaxMode, units.player.barMaxValue = savedMode, savedMax
  NS.bus:SendMessage(NS.MSG.APPEARANCE)
  if not ok then error(err, 0) end
end)

-- red under: a step kept past the stop, which would paint a made-up shield over live data.
test("sim: an appearance pass after the stop paints no step", function()
  reset()
  slash("sim start fight")
  slash("sim step")
  slash("sim stop")
  local painted, real = 0, NS.PaintHold
  NS.PaintHold = function(...) painted = painted + 1 return real(...) end
  local ok, err = pcall(NS.bus.SendMessage, NS.bus, NS.MSG.APPEARANCE)
  NS.PaintHold = real
  assertTrue(ok, tostring(err))
  assertEqual(painted, 0)
  assertEqual(NS.SimHost.step, nil, "the step went with the session")
  reset()
end)

test("sim: step labels name a share of health, never a number", function()
  local sc = NS.SimHost.SCENARIOS
  for _, name in ipairs(sc.names) do
    local noun, last = "Shield", "Shield breaks"
    if name == "healabsorb" then noun, last = "Heal absorb", "Heal absorb cleared" end
    local steps = sc.defs[name].timeline(sc.defs[name], { scenario = name })
    for _, s in ipairs(steps) do
      if s.fraction == 0 then
        assertEqual(s.label, last, name .. ": the end step")
      else
        assertTrue(s.label:find("^" .. noun .. " at %d+%% of your health$") ~= nil, name .. ": " .. s.label)
      end
    end
  end
end)

-- Turn every bar on (the heal-absorb bars ship off), run `body`, then put each `enabled` back.
local function withAllBars(body)
  local saved = {}
  for _, unit in ipairs(NS.Units.LIST) do
    saved[unit] = NS.db.profile.units[unit].enabled
    NS.db.profile.units[unit].enabled = true
  end
  NS.bus:SendMessage(NS.MSG.VISIBILITY)
  local ok, err = pcall(body)
  for _, unit in ipairs(NS.Units.LIST) do NS.db.profile.units[unit].enabled = saved[unit] end
  NS.bus:SendMessage(NS.MSG.VISIBILITY)
  if not ok then error(err, 0) end
end

-- TS-1 (docs/test-sim/2026-12-14): a heal-absorb bar plays its own kind's track. Live, it reads
-- UnitGetTotalHealAbsorbs, a quantity independent of the shield (core/Units.lua), so under `fight` it
-- reads 0 while the absorb bars play the shield, as live does with no heal absorb up.
-- red under: Host.Play painting step.fraction on every bar.
test("sim: a heal-absorb bar paints its own kind's track, never the shield", function()
  local saved = M.__maxHealth.player
  local recs = {}
  local ok, err = pcall(function()
    withAllBars(function()
      reset()
      M.__maxHealth.player = 200000
      for _, unit in ipairs(NS.Units.LIST) do recs[unit] = paintRecorder(NS.bars[unit]) end
      slash("sim start fight")
      local fractions = NS.SimHost.SCENARIO_FRACTIONS.fight
      for i = 1, #fractions do
        for _, unit in ipairs(NS.Units.LIST) do recs[unit].value = nil end
        slash("sim step")
        for _, unit in ipairs(NS.Units.LIST) do
          local want = NS.Units.Kind(unit) == "healAbsorb" and 0 or math.floor(fractions[i] * 200000 + 0.5)
          assertEqual(recs[unit].value, want, "step " .. i .. ": " .. unit)
        end
      end
    end)
  end)
  for _, rec in pairs(recs) do rec.restore() end
  M.__maxHealth.player = saved
  reset()
  if not ok then error(err, 0) end
end)

-- TS-2 (docs/test-sim/2026-12-14): a fourth scenario plays a heal absorb (E8) and a full heal-absorb
-- bar (H4): it lands, stacks past max health, then is healed away, on the heal-absorb bars only.
-- red under: no healabsorb scenario (Start answers unknown, so no bar moves).
test("sim: healabsorb plays a heal absorb on the heal-absorb bars and leaves the shield bars at 0", function()
  local saved = M.__maxHealth.player
  local recs = {}
  local ok, err = pcall(function()
    withAllBars(function()
      reset()
      M.__maxHealth.player = 200000
      for _, unit in ipairs(NS.Units.LIST) do recs[unit] = paintRecorder(NS.bars[unit]) end
      slash("sim start healabsorb")
      assertTrue(NS.Sim:IsActive(), "healabsorb started")
      local fractions = NS.SimHost.SCENARIO_FRACTIONS.healabsorb
      assertEqual(table.concat(fractions, ","), "0.25,0.5,0.75,1.2,0.6,0.2,0", "the heal track")
      local sawOver = false
      for i = 1, #fractions do
        for _, unit in ipairs(NS.Units.LIST) do recs[unit].value, recs[unit].hi = nil, nil end
        slash("sim step")
        for _, unit in ipairs(NS.Units.LIST) do
          local heal = NS.Units.Kind(unit) == "healAbsorb"
          local want = heal and math.floor(fractions[i] * 200000 + 0.5) or 0
          assertEqual(recs[unit].value, want, "step " .. i .. ": " .. unit)
          assertEqual(recs[unit].hi, 200000, "step " .. i .. ": " .. unit .. " against its maximum")
          if heal and recs[unit].value > recs[unit].hi then sawOver = true end
        end
      end
      assertTrue(sawOver, "one step goes past the bar's maximum, so the bar reads full")
      assertEqual(recs.playerheal.value, 0, "the last step clears the heal absorb")
    end)
  end)
  for _, rec in pairs(recs) do rec.restore() end
  M.__maxHealth.player = saved
  reset()
  if not ok then error(err, 0) end
end)

-- TS-3 (docs/test-sim/2026-12-14): the heal-absorb bars ship off and a mode never overrides Enable,
-- so `healabsorb` on a default profile would play to nothing. It refuses with one line instead (a
-- per-scenario prerequisite, the Sim document's H5); the other scenarios keep the any-bar rule.
-- red under: Host.Refusal ignoring opts.scenario.
test("sim: healabsorb refuses while every heal-absorb bar is off, and starts once one is on", function()
  local saved = {}
  for _, unit in ipairs(NS.Units.LIST) do saved[unit] = NS.db.profile.units[unit].enabled end
  local ok, err = pcall(function()
    for _, unit in ipairs({ "playerheal", "targetheal", "focusheal" }) do
      NS.db.profile.units[unit].enabled = false
    end
    reset()
    NS.Sim:HidePanel()
    local out = slash("sim start healabsorb")
    assertFalse(NS.Sim:IsActive(), "no session")
    assertFalse(NS.IsSimMode(), "the Sim mode box stays unticked")
    assertEqual(NS.testHoldUntil, nil, "no hold")
    assertTrue(out:find(NS.SimHost.HEAL_REFUSAL, 1, true) ~= nil, out)
    assertTrue(NS.SimHost.HEAL_REFUSAL:find("/at toggle playerheal", 1, true) ~= nil, "it names the way on")
    start("fight")
    assertTrue(NS.Sim:IsActive(), "fight still plays with the heal-absorb bars off")
    reset()
    NS.db.profile.units.playerheal.enabled = true
    start("healabsorb")
    assertTrue(NS.Sim:IsActive(), "healabsorb plays once a heal-absorb bar is on")
  end)
  for _, unit in ipairs(NS.Units.LIST) do NS.db.profile.units[unit].enabled = saved[unit] end
  reset()
  NS.Sim:HidePanel()
  if not ok then error(err, 0) end
end)

-- TS-8 (docs/test-sim/2026-12-14): preview-mode's Coverage asks a setting whose state only a
-- scenario draws to name that scenario. The heal-absorb bars ship off and only `healabsorb` draws
-- one without a live heal absorb, so each bar's Enable tooltip names it.
-- red under: an Enable tooltip on a heal-absorb bar that names no scenario.
test("sim: each heal-absorb bar's Enable tooltip names /at sim start healabsorb", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local row = NS.FindSchemaRow("units." .. unit .. ".enabled")
    local names = row.desc:find("/at sim start healabsorb", 1, true) ~= nil
    assertEqual(names, NS.Units.Kind(unit) == "healAbsorb", unit .. ": " .. row.desc)
  end
end)

-- TS-6 (docs/test-sim/2026-12-16): the step panel docks beside the first bar that is shown. A bar
-- fading out is still raw-shown for the fade's length, so `/at sim` inside the fade-out of
-- `/at toggle player` docked the panel beside a bar about to vanish. An open-state read on a routed
-- frame reads W.FadeShown (standalone-windows, *Fading in and out*). The fader runs "live" here.
-- red under: Host.PanelAnchor reading the bar's raw IsShown.
test("sim: the step panel docks beside a bar that is shown, not one fading out", function()
  local W = NS.Widgets
  local savedVis, savedLocked = NS.GetSetting("visibility"), NS.GetSetting("locked")
  local savedTarget = M.__unitExists.target
  local savedPlayer = NS.db.profile.units.player.enabled
  reset()
  NS.SetByPath("locked", true)
  NS.SetByPath("visibility", "always")
  NS.db.profile.units.player.enabled = true
  M.__unitExists.target = true
  NS.bus:SendMessage(NS.MSG.VISIBILITY)
  local ok, err = pcall(function()
    assertEqual(NS.SimHost.PanelAnchor(), NS.bars.player, "the Player bar first while it shows")
    W.FadeMode("live")
    slash("toggle player")
    assertEqual(W.FadeIsFading(NS.bars.player), "out", "the Player bar fades out")
    assertTrue(NS.bars.player:IsShown(), "still raw-shown while it fades")
    assertEqual(NS.SimHost.PanelAnchor(), NS.bars.target, "the panel docks beside the Target bar")
  end)
  W.FadeFinish()
  W.FadeMode(nil)
  NS.db.profile.units.player.enabled = savedPlayer
  M.__unitExists.target = savedTarget
  NS.SetByPath("visibility", savedVis)
  NS.SetByPath("locked", savedLocked)
  NS.bus:SendMessage(NS.MSG.VISIBILITY)
  reset()
  if not ok then error(err, 0) end
end)
