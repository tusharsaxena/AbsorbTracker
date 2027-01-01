local T = _G.AT_TEST
local NS = T.NS
local test, assertEqual, assertTrue, assertFalse =
  T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- modules/Display.lua's two previews and the lock that switches them, peeled out of
-- tests/test_display.lua when that file sat in the 1000-1500 line band for a third release run
-- (AT-103). The paint path itself, position, appearance and the absorb repaint, stays there.

-- Record every call to `method` made while `body` runs, then put back WHATEVER WAS THERE: Show, Hide
-- and IsShown are real raw fields on a kit frame (tests/test_display.lua has the long version).
local function spy(frame, method)
  local calls = {}
  local previous = rawget(frame, method)
  rawset(frame, method, function(_, ...) calls[#calls + 1] = { ... } return frame end)
  return calls, function() rawset(frame, method, previous) end
end

local function record(frame, method, body)
  local calls, restore = spy(frame, method)
  local ok, err = pcall(body)
  restore()
  if not ok then error(err) end
  return calls
end

local function withSetting(key, value, body)
  local saved = NS.GetSetting(key)
  T.rawSet(key, value)
  local ok, err = pcall(body)
  T.rawSet(key, saved)
  if not ok then error(err) end
end

--- The same, but through the WRITE SEAM so the row's onChange runs. `enabled` needs it: that
--- onChange is what takes the `disabled` hold on the lifecycle latch (slash-commands-§7), and the
--- raw store write above would move the stored value while leaving the addon standing.
local function withSeamSetting(key, value, body)
  local saved = NS.GetSetting(key)
  NS.SetByPath(key, value)
  local ok, err = pcall(body)
  NS.SetByPath(key, saved)
  -- The stand-up the restore just triggered ends by publishing REPAINT, which arms the coalescing
  -- one-shot. Drain it, or the next case to count scheduled timers counts this one.
  NS.CancelPendingRepaint()
  for i = #T.mocks.__timers, 1, -1 do T.mocks.__timers[i] = nil end
  if not ok then error(err) end
end

local function withLocked(body) return withSetting("locked", true, body) end

-- Same shape as withSetting, but targets a per-unit config table directly (units.<unit>.<key>)
-- rather than a flat/dotted NS.GetSetting path.
local function withUnitSetting(unit, key, value, body)
  local c = NS.db.profile.units[unit]
  local saved = c[key]
  c[key] = value
  local ok, err = pcall(body)
  c[key] = saved
  if not ok then error(err) end
end

local function withoutVisibility(body)
  local saved = NS.ApplyVisibility
  NS.ApplyVisibility = function() end
  local ok, err = pcall(body)
  NS.ApplyVisibility = saved
  if not ok then error(err) end
end

-- ── preview mode ───────────────────────────────────────────────────────────────────
-- Two previews: the unlocked placeholder fill, and the timed `/at debug hold`. Both must END —
-- the placeholder when the bars are re-locked, the hold when its announced duration expires.

test("an unlocked bar paints a placeholder fill against a 0..1 scale", function()
  local minmax, value
  withSetting("locked", false, function()
    withoutVisibility(function()
      minmax = record(NS.bars.player.statusBar, "SetMinMaxValues", function()
        value = record(NS.bars.player.statusBar, "SetValue", function()
          NS.UpdateBarAppearance("player")
        end)
      end)
    end)
  end)
  assertEqual(#value, 1, "an unlocked bar the user is dragging must not be an empty strip")
  assertEqual(minmax[#minmax][1], 0)
  assertEqual(minmax[#minmax][2], 1, "the placeholder scale is a fraction, not the unit's health")
  assertTrue(value[1][1] > 0 and value[1][1] < 1,
    "a full placeholder would be indistinguishable from a real absorb")
end)

test("a locked bar paints no placeholder", function()
  local value
  withSetting("locked", true, function()
    withoutVisibility(function()
      value = record(NS.bars.player.statusBar, "SetValue", function()
        NS.UpdateBarAppearance("player")
      end)
    end)
  end)
  assertEqual(#value, 0, "a locked bar shows live data only")
end)

-- The placeholder must SURVIVE a repaint, not merely be painted once. Every REPAINT publish fans
-- out over all three bars (modules/Timer.lua), and the panel publishes one whenever a bar is
-- enabled, the addon-wide switch flips or the visibility mode changes -- so a live paint that won
-- over the placeholder made unlocked mode depend on which settings row the user last touched:
-- unchecking a bar left the others reading "Absorb", rechecking it turned all three back into
-- empty strips reading 0.
test("a live repaint leaves the unlocked placeholder alone", function()
  local savedHold = NS.testHoldUntil
  NS.testHoldUntil = nil
  local calls
  withSetting("locked", false, function()
    withUnitSetting("player", "enabled", true, function()
      calls = record(NS.bars.player.statusBar, "SetValue", function() NS.UpdateAbsorbBar("player") end)
    end)
  end)
  NS.testHoldUntil = savedHold
  assertEqual(#calls, 0, "the bar the user is dragging must keep its placeholder fill")
end)

test("UpdateAbsorbBar reports false while the bars are unlocked", function()
  local savedHold = NS.testHoldUntil
  NS.testHoldUntil = nil
  local painted
  local ok, err = pcall(function()
    withSetting("locked", false, function()
      withUnitSetting("player", "enabled", true, function()
        painted = NS.UpdateAbsorbBar("player")
      end)
    end)
  end)
  NS.testHoldUntil = savedHold
  if not ok then error(err) end
  assertEqual(painted, false, "a skipped bar is not a repaint, same as the /at debug hold")
end)

test("HoldPreview arms an expiry timer for exactly the announced duration", function()
  local savedHold = NS.testHoldUntil
  local before = #T.mocks.__timers
  local expiry = NS.HoldPreview(7)
  local armed = T.mocks.__timers[#T.mocks.__timers]
  assertEqual(#T.mocks.__timers, before + 1, "the announced duration must be scheduled, not assumed")
  assertEqual(armed.delay, 7, "the timer fires when the announced window ends")
  assertEqual(expiry, T.mocks.GetTime() + 7)
  NS.ClearPreview()
  NS.testHoldUntil = savedHold
end)

test("the expiry timer clears the hold and republishes REPAINT", function()
  local savedHold = NS.testHoldUntil
  local repaints = 0
  local ev = NS.NewBusTarget()
  ev:RegisterMessage(NS.MSG.REPAINT, function() repaints = repaints + 1 end)
  NS.HoldPreview(5)
  local armed = T.mocks.__timers[#T.mocks.__timers]
  armed.fn()
  ev:UnregisterMessage(NS.MSG.REPAINT)
  assertEqual(NS.testHoldUntil, nil, "the fake value must not outlive the window it announced")
  assertEqual(repaints, 1, "live data has to be repainted, or the bar keeps the fake number")
  NS.testHoldUntil = savedHold
end)

-- The two previews overlap: `/at debug hold` can be run while the bars are unlocked. The expiry timer
-- publishes REPAINT, and a repaint stands down in preview mode -- so without this the fake value
-- would sit on an unlocked bar forever, past the window `/at debug hold` announced.
test("a hold that expires while unlocked falls back to the placeholder", function()
  local savedHold = NS.testHoldUntil
  local value
  withSetting("locked", false, function()
    NS.HoldPreview(5)
    local armed = T.mocks.__timers[#T.mocks.__timers]
    value = record(NS.bars.player.statusBar, "SetValue", armed.fn)
  end)
  NS.testHoldUntil = savedHold
  assertTrue(#value >= 1, "the announced window must end in something the user can see")
  assertTrue(value[#value][1] > 0 and value[#value][1] < 1,
    "unlocked, the fake value gives way to the placeholder fraction, not to live data")
end)

test("ClearPreview reports whether a hold was actually live", function()
  local savedHold = NS.testHoldUntil
  NS.testHoldUntil = nil
  assertFalse(NS.ClearPreview(), "nothing to clear")
  NS.HoldPreview(5)
  assertTrue(NS.ClearPreview(), "a live hold is reported as cleared")
  assertEqual(NS.testHoldUntil, nil)
  NS.testHoldUntil = savedHold
end)

-- ── preview is the lock, and nothing else (preview-mode, options-ui-§15) ───────────
-- This addon ships NO Test mode row. options-ui-§15 exempts an addon whose unlocked view already is
-- its preview, and anti-pattern #80 makes the duplicate switch the finding. What test mode used to
-- do that unlocking did not -- skip the visibility and unit-exists rungs of ShouldShowBar -- the
-- lock now does, so the capability survived the row.

-- Straight to the store, so no onChange fires: these cases pin what the paint path does while
-- unlocked, not what switching publishes (the cases after them do that through NS.SetByPath).
local function withUnlocked(body) return withSetting("locked", false, body) end

-- Chat output, through the sink every NS.Print ends in (same seam as tests/test_slashcmds.lua).
local function capture(fn)
  local out = {}
  local cf = T.mocks.DEFAULT_CHAT_FRAME
  local old = rawget(cf, "AddMessage")
  cf.AddMessage = function(_, msg) out[#out + 1] = msg end
  local ok, err = pcall(fn)
  cf.AddMessage = old
  if not ok then error(err) end
  return table.concat(out, "\n")
end

test("there is no test-mode flag left behind the lock", function()
  -- GetSetting answers `false` for any unregistered session path, so it cannot tell "removed" from
  -- "off". NS.State is where the flag actually lived, and it is the honest thing to assert on.
  assertEqual(NS.State.testMode, nil,
    "the row is gone (options-ui-§15); a lingering flag would mean a half-removed switch")
  assertEqual(NS.InPreview(), not NS.GetSetting("locked"),
    "preview is the lock and nothing else")
end)

test("a LOCKED bar does not preview", function()
  local value
  withLocked(function()
    withoutVisibility(function()
      value = record(NS.bars.player.statusBar, "SetValue", function() NS.UpdateBarAppearance("player") end)
    end)
  end)
  assertEqual(#value, 0,
    "locked is live data; the placeholder belonged to test mode here and test mode is gone")
end)

test("a live repaint stands down while unlocked", function()
  local savedHold = NS.testHoldUntil
  NS.testHoldUntil = nil
  local calls, painted
  withUnlocked(function()
    withUnitSetting("player", "enabled", true, function()
      calls = record(NS.bars.player.statusBar, "SetValue", function() painted = NS.UpdateAbsorbBar("player") end)
    end)
  end)
  NS.testHoldUntil = savedHold
  assertEqual(#calls, 0, "an absorb event must not paint over the placeholder being dragged")
  assertEqual(painted, false, "and a skipped bar is not a repaint")
end)

test("re-locking ends any /at debug hold and restores live data", function()
  local appearance, repaint = 0, 0
  local ev = NS.NewBusTarget()
  ev:RegisterMessage(NS.MSG.APPEARANCE, function() appearance = appearance + 1 end)
  ev:RegisterMessage(NS.MSG.REPAINT, function() repaint = repaint + 1 end)
  local painted
  withUnitSetting("player", "enabled", true, function()
    NS.SetByPath("locked", false)
    NS.HoldPreview(30)
    appearance, repaint = 0, 0
    NS.SetByPath("locked", true)
    painted = NS.UpdateAbsorbBar("player")
  end)
  ev:UnregisterMessage(NS.MSG.APPEARANCE)
  ev:UnregisterMessage(NS.MSG.REPAINT)
  T.mocks.__fireTimers()
  assertEqual(NS.testHoldUntil, nil, "the fake value must not outlive the preview")
  assertTrue(appearance >= 1, "the appearance pass is what stops painting the placeholder")
  assertTrue(repaint >= 1, "and the repaint is what puts live data back")
  assertEqual(painted, true, "locked again, a repaint paints again")
end)

-- THE CASE THE MERGE EXISTS FOR. You unlock to SEE the bars, so unlocking has to reach the two a
-- player cannot otherwise see out of combat: a target or focus bar with nothing targeted, and every
-- bar under a `visibility` that hides it right now. This rung used to be test mode's; without it,
-- removing the row would have cost the only way to place a target bar with no target.
test("unlocking shows a bar the visibility dropdown or a missing unit would hide", function()
  local savedExists = T.mocks.__unitExists.target
  T.mocks.__unitExists.target = nil
  local before, during
  withUnitSetting("target", "enabled", true, function()
    withSetting("visibility", "never", function()
      withLocked(function()
        before = { NS.ShouldShowBar("target"), NS.ShouldShowBar("player") }
      end)
      withUnlocked(function()
        during = { NS.ShouldShowBar("target"), NS.ShouldShowBar("player") }
      end)
    end)
  end)
  T.mocks.__unitExists.target = savedExists
  assertEqual(before[1], false, "locked, a target bar with no target is hidden")
  assertEqual(before[2], false, "locked, visibility=never hides the player bar")
  assertEqual(during[1], true, "no target, but the target bar is what the player came to place")
  assertEqual(during[2], true, "visibility=never, but unlocking is how the bar is seen at all")
end)

test("unlocking does not override the addon-wide or per-unit switch", function()
  local addonOff, unitOff
  withUnlocked(function()
    withSeamSetting("enabled", false, function() addonOff = NS.ShouldShowBar("player") end)
    withUnitSetting("focus", "enabled", false, function() unitOff = NS.ShouldShowBar("focus") end)
  end)
  assertEqual(addonOff, false, "Enable Absorb Tracker off means nothing draws")
  assertEqual(unitOff, false, "a bar that is turned off does not exist to preview")
end)

test("a hold that expires while unlocked falls back to the placeholder", function()
  local savedHold = NS.testHoldUntil
  local value
  withUnlocked(function()
    NS.HoldPreview(5)
    local armed = T.mocks.__timers[#T.mocks.__timers]
    value = record(NS.bars.player.statusBar, "SetValue", armed.fn)
  end)
  NS.testHoldUntil = savedHold
  T.mocks.__fireTimers()
  assertTrue(#value >= 1, "the announced window must end in something the user can see")
  assertTrue(value[#value][1] > 0 and value[#value][1] < 1,
    "still unlocked, the fake value gives way to the placeholder, not to live data")
end)

-- PLAYER_REGEN_DISABLED RE-LOCKS, says so in one line, and redraws an open panel so the box ticks.
-- This is where "combat ends test mode" went: ending preview and locking are now the same act, so
-- the guarantee the old line carried -- a fight starts on live data -- is unchanged.
test("combat re-locks the bars, says so, and refreshes the panel", function()
  local savedRefresh = NS.RefreshOptionsPanel
  local refreshed = 0
  NS.RefreshOptionsPanel = function() refreshed = refreshed + 1 end
  T.rawSet("locked", false)
  local ok, out = pcall(capture, function() NS.addon:OnEnterCombat() end)
  NS.RefreshOptionsPanel = savedRefresh
  T.mocks.__fireTimers()
  if not ok then error(out) end
  assertEqual(NS.GetSetting("locked"), true, "combat must re-lock, so the fight starts on live data")
  assertTrue(out:find("locked", 1, true) ~= nil, "one line saying why: " .. out)
  assertTrue(out:find("combat", 1, true) ~= nil, out)
  assertEqual(refreshed, 1, "the Lock frame box must tick in an open panel")
end)

test("combat with the bars already locked says nothing and leaves the panel alone", function()
  local savedRefresh = NS.RefreshOptionsPanel
  local refreshed = 0
  NS.RefreshOptionsPanel = function() refreshed = refreshed + 1 end
  T.rawSet("locked", true)
  local ok, out = pcall(capture, function() NS.addon:OnEnterCombat() end)
  NS.RefreshOptionsPanel = savedRefresh
  T.mocks.__fireTimers()
  if not ok then error(out) end
  assertEqual(out, "")
  assertEqual(refreshed, 0)
end)

-- The refusal the removed Test mode row used to carry, now on the lock. Re-LOCKING stays allowed in
-- combat, or the refusal could strand a player unlocked for the whole fight.
test("unlocking will not happen in combat, and says why", function()
  local savedUAC = T.mocks.UnitAffectingCombat
  T.mocks.UnitAffectingCombat = function() return true end
  T.rawSet("locked", true)
  local ok, out = pcall(capture, function() NS.SetByPath("locked", false) end)
  T.mocks.UnitAffectingCombat = savedUAC
  local locked = NS.GetSetting("locked")
  T.mocks.__fireTimers()
  if not ok then error(out) end
  assertEqual(locked, true, "a refused unlock leaves the bars locked and the box ticked")
  assertTrue(out:find("combat", 1, true) ~= nil, "the refusal says why: " .. out)
end)

test("re-locking in combat is always allowed", function()
  local savedUAC = T.mocks.UnitAffectingCombat
  T.mocks.UnitAffectingCombat = function() return true end
  T.rawSet("locked", false)
  local ok, err = pcall(function() NS.SetByPath("locked", true) end)
  T.mocks.UnitAffectingCombat = savedUAC
  T.mocks.__fireTimers()
  if not ok then error(err) end
  assertEqual(NS.GetSetting("locked"), true,
    "the combat refusal is one-directional; locking mid-fight must never be blocked")
end)
