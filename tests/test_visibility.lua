local T = _G.AT_TEST
local NS = T.NS
local test, assertTrue, assertFalse = T.test, T.assertTrue, T.assertFalse

--- Drain the coalescing repaint scheduler. A write to `enabled` through NS.SetByPath crosses a
--- lifecycle edge (slash-commands-§7), and a stand-up ends by publishing REPAINT -- which arms the
--- one-shot in modules/Timer.lua. Headlessly nothing fires a timer unless a case says so, so a
--- `pending` left armed here would make the first repaint a LATER suite asks for coalesce into a
--- timer it never armed.
local function settle()
  NS.CancelPendingRepaint()
  for i = #T.mocks.__timers, 1, -1 do T.mocks.__timers[i] = nil end
end

-- Run `body` with a specific per-unit enabled / `visibility` / in-combat state, then restore
-- everything. The loader binds WoW globals live through the mock table, so swapping the combat mocks
-- is seen by addon code (same pattern as tests/test_slash.lua). `inCombat` drives both combat
-- predicates so steady-state combat is modeled faithfully; the transition-timing gap between them is
-- exercised by the dedicated regression test below.
--
-- The first argument used to be the global `hidden` master toggle; schema v4 dropped it, so it is
-- now the PLAYER's own `enabled` flag — a step of the ladder in either case. The second used to be
-- the `showOnlyInCombat` BOOLEAN; schema v5 replaced it with the four-value `visibility` dropdown
-- (options-ui-§15), so it is a MODE STRING now and the two states it could express are two of four.
-- LOCKED throughout, and that is load-bearing rather than incidental. The `visibility` dropdown and
-- the unit-exists check are rungs 3 and 4 of the ladder, and UNLOCKING now short-circuits both
-- (modules/Display.lua) -- that is what let the Test mode row go under options-ui-§15. So a case
-- about what `visibility` decides has to hold the lock still, or it is measuring the bypass instead.
-- The bypass has its own case at the bottom of this file.
local function withState(enabled, visibility, inCombat, body)
  local savedEnabled    = NS.db.profile.units.player.enabled
  local savedVisibility = NS.GetSetting("visibility")
  local savedLocked     = NS.GetSetting("locked")
  local savedICL        = T.mocks.InCombatLockdown
  local savedUAC        = T.mocks.UnitAffectingCombat
  NS.db.profile.units.player.enabled = enabled
  T.rawSet("visibility", visibility)
  T.rawSet("locked", true)
  T.mocks.InCombatLockdown    = function() return inCombat end
  T.mocks.UnitAffectingCombat = function() return inCombat end
  local ok, err = pcall(body)
  NS.db.profile.units.player.enabled = savedEnabled
  T.rawSet("visibility", savedVisibility)
  T.rawSet("locked", savedLocked)
  T.mocks.InCombatLockdown    = savedICL
  T.mocks.UnitAffectingCombat = savedUAC
  if not ok then error(err) end
end

test("ShouldShowBar: a disabled unit wins even in combat", function()
  withState(false, "always", true, function()
    assertFalse(NS.ShouldShowBar(), "enabled=false is never shown")
  end)
end)

test("ShouldShowBar: default (enabled, visibility=always) is shown", function()
  withState(true, "always", false, function()
    assertTrue(NS.ShouldShowBar(), "default visibility is shown")
  end)
end)

test("ShouldShowBar: combat-only + in combat is shown", function()
  withState(true, "inCombat", true, function()
    assertTrue(NS.ShouldShowBar(), "visibility=inCombat + in combat -> shown")
  end)
end)

test("ShouldShowBar: combat-only + out of combat is hidden", function()
  withState(true, "inCombat", false, function()
    assertFalse(NS.ShouldShowBar(), "visibility=inCombat + out of combat -> hidden")
  end)
end)

-- The two states the old boolean could not express. They are the reason options-ui-§15 makes this
-- a dropdown rather than a checkbox, so they are pinned rather than assumed from the arm above.
-- red under: an `outOfCombat` arm that answers the combat test the wrong way round, or a `never`
-- that falls through to the "unrecognized value reads as always" tail.
test("ShouldShowBar: out-of-combat-only is the mirror of combat-only", function()
  withState(true, "outOfCombat", false, function()
    assertTrue(NS.ShouldShowBar(), "visibility=outOfCombat + out of combat -> shown")
  end)
  withState(true, "outOfCombat", true, function()
    assertFalse(NS.ShouldShowBar(), "visibility=outOfCombat + in combat -> hidden")
  end)
end)

test("ShouldShowBar: never hides the bar in either combat state", function()
  withState(true, "never", false, function()
    assertFalse(NS.ShouldShowBar(), "visibility=never out of combat")
  end)
  withState(true, "never", true, function()
    assertFalse(NS.ShouldShowBar(), "visibility=never in combat")
  end)
end)

-- A hand-edited SavedVariable can hold anything, and the honest answer for a mode nobody wrote is
-- the one that leaves the addon visible: a hidden addon with no cause the player can see is the
-- worse failure. red under: a strict lookup that treats an unknown mode as "never".
test("ShouldShowBar: an unrecognized visibility mode reads as always", function()
  withState(true, "not-a-mode", false, function()
    assertTrue(NS.ShouldShowBar(), "an unknown mode must not hide the addon")
  end)
end)

-- The ADDON-WIDE enable (options-ui-§15's first row), which is a different setting from the
-- per-unit flags above it and gates all three at once. red under: a ladder that drops this rung, or
-- one that conflates it with `units.player.enabled`.
--
-- WRITTEN THROUGH NS.SetByPath, not a raw store write, and the difference is the whole of
-- slash-commands-§7. The raw store write skips the row's onChange, so it moves the stored value
-- without taking the `disabled` hold -- and the ladder's rung 0 is that hold, not a second read of
-- the setting. A case that still used the raw write would be asserting that a draw gate exists.
test("ShouldShowBar: the addon-wide enable gates every unit, whatever the per-unit flag says",
  function()
  local savedEnabled = NS.GetSetting("enabled")
  local savedUnit    = NS.db.profile.units.player.enabled
  NS.db.profile.units.player.enabled = true
  NS.SetByPath("enabled", false)
  local ok, err = pcall(function()
    assertFalse(NS.ShouldShowBar("player"), "the addon is off, so nothing draws")
    NS.SetByPath("enabled", true)
    assertTrue(NS.ShouldShowBar("player"), "and back on again with nothing else changed")
  end)
  NS.SetByPath("enabled", savedEnabled)
  NS.db.profile.units.player.enabled = savedUnit
  settle()
  if not ok then error(err) end
end)

-- Regression: at PLAYER_REGEN_DISABLED the client fires OnEnterCombat while InCombatLockdown() is
-- still false (secure lockdown lags actual combat by a fraction of a second), yet the player IS in
-- combat. The gate must key off UnitAffectingCombat("player"), not the secure-lockdown flag — else
-- the transition-time ApplyVisibility hides the bar and no later repaint ever re-shows it.
test("ShouldShowBar: combat-only shows when lockdown lags actual combat", function()
  local savedCombatOnly = NS.GetSetting("visibility")
  local savedICL        = T.mocks.InCombatLockdown
  local savedUAC        = T.mocks.UnitAffectingCombat
  T.rawSet("visibility", "inCombat")
  T.mocks.InCombatLockdown    = function() return false end          -- lockdown not yet flipped
  T.mocks.UnitAffectingCombat = function(unit) return unit == "player" end  -- but in combat
  local ok, err = pcall(function()
    assertTrue(NS.ShouldShowBar(), "in combat with lockdown still false -> shown")
  end)
  T.rawSet("visibility", savedCombatOnly)
  T.mocks.InCombatLockdown    = savedICL
  T.mocks.UnitAffectingCombat = savedUAC
  if not ok then error(err) end
end)

local assertEqual = T.assertEqual

-- ── Event wiring (core/AbsorbTracker.lua) — the per-unit RegisterUnitEvent frames ──

-- This is the ONLY coverage that events for units we do not track — or do not currently have a
-- bar for — never reach the handlers at all: RegisterUnitEvent filters at the C level and
-- tests/wow_mock.lua's stub cannot simulate that dispatch, so the guarantee is pinned as "these
-- are the exact tokens registered, and no others" instead. A widened filter, a dropped one, or a
-- disabled unit left registered all fail here even though none can fail via a direct
-- OnAbsorbChanged / OnMaxHealthChanged call.

-- Run `body` with an exact enabled-set applied and the registrations re-synced, then restore.
local function withEnabled(enabledByUnit, body)
  local saved = {}
  for _, unit in ipairs(NS.Units.LIST) do
    saved[unit] = NS.db.profile.units[unit].enabled
    NS.db.profile.units[unit].enabled = enabledByUnit[unit] and true or false
  end
  NS.addon:SyncUnitEventFrames()
  local ok, err = pcall(body)
  for _, unit in ipairs(NS.Units.LIST) do
    NS.db.profile.units[unit].enabled = saved[unit]
  end
  NS.addon:SyncUnitEventFrames()
  if not ok then error(err) end
end

local function tokensFor(unit, event)
  local frame = NS.addon.__unitEventFrames[unit]
  return frame and frame.__unitEvents[event]
end

test("SyncUnitEventFrames registers each enabled unit on its own frame, one token each", function()
  local all = {}
  for _, unit in ipairs(NS.Units.LIST) do all[unit] = true end
  withEnabled(all, function()
    for _, unit in ipairs(NS.Units.LIST) do
      -- The bar's own kind's amount event (AT-8): a heal-absorb bar's is the heal-absorb one, on its
      -- client unit's token.
      local amount = NS.Units.AMOUNT_EVENT[NS.Units.Kind(unit)]
      local token = NS.Units.Token(unit)
      for _, event in ipairs({ amount, "UNIT_MAXHEALTH" }) do
        local tokens = tokensFor(unit, event)
        assertTrue(tokens ~= nil, unit .. " is enabled but not registered for " .. event)
        assertEqual(#tokens, 1, unit .. "'s frame registers exactly one unit token for " .. event)
        assertEqual(tokens[1], token, unit .. "'s frame must filter on " .. token .. " alone")
      end
    end
    assertEqual(tokensFor("playerheal", "UNIT_ABSORB_AMOUNT_CHANGED"), nil,
      "a heal-absorb bar does not listen for damage absorbs")
    assertEqual(tokensFor("player", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED"), nil,
      "an absorb bar does not listen for heal absorbs")
  end)
end)

-- AT-8: a heal-absorb bar alone is reason enough to watch its unit's swaps, and its amount event
-- and its own max health each publish a repaint.
test("AT-8: a heal-absorb bar alone registers its unit's swap event, and its events repaint", function()
  withEnabled({ player = true, targetheal = true }, function()
    assertTrue(NS.addon.__events.PLAYER_TARGET_CHANGED ~= nil, "the Target heal absorb bar watches target swaps")
    assertEqual(NS.addon.__events.PLAYER_FOCUS_CHANGED, nil, "no focus bar of either kind")
    local sent, orig = {}, NS.bus.SendMessage
    NS.bus.SendMessage = function(b, msg, ...) sent[#sent + 1] = msg; return orig(b, msg, ...) end
    local ok, err = pcall(function()
      NS.addon.__unitEventFrames.targetheal:GetScript("OnEvent")(nil, "UNIT_HEAL_ABSORB_AMOUNT_CHANGED", "target")
    end)
    NS.bus.SendMessage = orig
    NS.CancelPendingRepaint()
    for i = #T.mocks.__timers, 1, -1 do T.mocks.__timers[i] = nil end
    if not ok then error(err) end
    assertEqual(sent[1], NS.MSG.REPAINT, "a heal-absorb change publishes REPAINT")
  end)
end)

-- The point of the whole exercise: a bar you have turned off costs no event dispatch whatsoever.
test("a disabled unit is registered for nothing at all", function()
  withEnabled({ player = true, target = false, focus = false }, function()
    assertTrue(tokensFor("player", "UNIT_ABSORB_AMOUNT_CHANGED") ~= nil, "player stays registered")
    for _, unit in ipairs({ "target", "focus" }) do
      assertEqual(tokensFor(unit, "UNIT_ABSORB_AMOUNT_CHANGED"), nil,
        "a disabled " .. unit .. " must not be registered for absorb events")
      assertEqual(tokensFor(unit, "UNIT_MAXHEALTH"), nil,
        "a disabled " .. unit .. " must not be registered for max-health events")
    end
  end)
end)

test("enabling a unit registers it and disabling it again unregisters", function()
  withEnabled({ player = true, target = false, focus = false }, function()
    assertEqual(tokensFor("target", "UNIT_MAXHEALTH"), nil, "starts unregistered")
  end)
  withEnabled({ player = true, target = true, focus = false }, function()
    assertTrue(tokensFor("target", "UNIT_MAXHEALTH") ~= nil, "enabling registers it")
  end)
  withEnabled({ player = true, target = false, focus = false }, function()
    assertEqual(tokensFor("target", "UNIT_MAXHEALTH"), nil, "and disabling clears it again")
  end)
end)

-- PLAYER_TARGET_CHANGED fires constantly in ordinary play, so this is the registration whose
-- gating actually saves work — the absorb events were already C-filtered to units we asked for.
test("the target/focus swap events are registered only while that bar is enabled", function()
  withEnabled({ player = true, target = false, focus = false }, function()
    assertEqual(NS.addon.__events.PLAYER_TARGET_CHANGED, nil,
      "no target bar means no reason to watch target swaps")
    assertEqual(NS.addon.__events.PLAYER_FOCUS_CHANGED, nil)
  end)
  withEnabled({ player = true, target = true, focus = false }, function()
    assertTrue(NS.addon.__events.PLAYER_TARGET_CHANGED ~= nil, "enabling the target bar registers")
    assertEqual(NS.addon.__events.PLAYER_FOCUS_CHANGED, nil, "focus is still off, still unwatched")
  end)
  withEnabled({ player = true, target = true, focus = true }, function()
    assertTrue(NS.addon.__events.PLAYER_FOCUS_CHANGED ~= nil)
  end)
end)

test("SyncUnitEventFrames reuses its frames — a re-sync must not leak a new set", function()
  NS.addon:SyncUnitEventFrames()
  local first = NS.addon.__unitEventFrames
  local firstPlayer = first.player
  NS.addon:SyncUnitEventFrames()
  assertTrue(NS.addon.__unitEventFrames == first, "the frame table is reused")
  assertTrue(NS.addon.__unitEventFrames.player == firstPlayer, "and so is each unit's frame")
end)

-- The bus seam: the enable toggles and `/at toggle` publish UNITS rather than calling across the
-- module boundary, so the registrations follow the enabled set however it was changed.
test("the UNITS message re-syncs the registrations", function()
  local saved = NS.db.profile.units.focus.enabled
  NS.db.profile.units.focus.enabled = false
  NS.bus:SendMessage(NS.MSG.UNITS)
  assertEqual(tokensFor("focus", "UNIT_MAXHEALTH"), nil, "disabled focus is unregistered")

  NS.db.profile.units.focus.enabled = true
  NS.bus:SendMessage(NS.MSG.UNITS)
  assertTrue(tokensFor("focus", "UNIT_MAXHEALTH") ~= nil, "and re-registered when enabled")

  NS.db.profile.units.focus.enabled = saved
  NS.bus:SendMessage(NS.MSG.UNITS)
end)

-- ── Combat wiring (core/AbsorbTracker.lua) ──────────────────────────────────────────
test("OnEnterCombat applies visibility and requests a repaint", function()
  local mocks = T.mocks
  mocks.__timers = {}
  local applied = 0
  local origApply = NS.ApplyVisibility
  NS.ApplyVisibility = function() applied = applied + 1 end
  NS.addon:OnEnterCombat()
  NS.ApplyVisibility = origApply
  -- Task 4: the VISIBILITY message fans out over every tracked unit (NS.ForEachUnit), so one
  -- combat transition re-evaluates the gate once per bar, the heal-absorb bars (AT-8) included.
  assertEqual(applied, #NS.Units.LIST, "visibility is re-evaluated for every bar")
  assertEqual(#mocks.__timers, 1)   -- a repaint was requested
  mocks.__fireTimers()
end)

test("OnLeaveCombat applies visibility and requests a repaint", function()
  local mocks = T.mocks
  mocks.__timers = {}
  local applied = 0
  local origApply = NS.ApplyVisibility
  NS.ApplyVisibility = function() applied = applied + 1 end
  NS.addon:OnLeaveCombat()
  NS.ApplyVisibility = origApply
  -- Task 4: same every-bar fan-out as OnEnterCombat above.
  assertEqual(applied, #NS.Units.LIST, "visibility is re-evaluated for every bar")
  assertEqual(#mocks.__timers, 1)   -- a repaint was requested
  mocks.__fireTimers()
end)

-- options-ui-§2: the panel REFUSES to open in combat instead of deferring, so OnLeaveCombat must
-- never auto-open the config — even if a stale panelOpenPending flag is somehow present.
test("OnLeaveCombat never opens config, even with a stale panelOpenPending (options-ui-§2)", function()
  local mocks = T.mocks
  mocks.__timers = {}
  local opened = 0
  local origOpen, origApply = NS.OpenOptionsPanel, NS.ApplyVisibility
  NS.OpenOptionsPanel = function() opened = opened + 1 end
  NS.ApplyVisibility = function() end
  NS.State.panelOpenPending = true
  NS.addon:OnLeaveCombat()
  assertEqual(opened, 0)
  NS.OpenOptionsPanel, NS.ApplyVisibility = origOpen, origApply
  mocks.__fireTimers()
  NS.State.panelOpenPending = nil
end)

-- ── Debug coalescing (debug-logging-§9): [Combat] rollup + [Absorb] transitions ────
test("combat rollup: OnLeaveCombat logs one [Combat] left summary with counts", function()
  local mocks = T.mocks
  NS.State.debug = true
  NS.addon:OnEnterCombat()                 -- resets counters
  NS.addon:OnAbsorbChanged(nil, "player")  -- +1 event
  NS.addon:OnAbsorbChanged(nil, "player")  -- +1 event
  NS.NoteRepaint()                         -- +1 repaint
  local before = #NS.DebugLog.buffer
  NS.addon:OnLeaveCombat()
  NS.State.debug = false
  local line
  for i = #NS.DebugLog.buffer, before, -1 do
    local l = NS.DebugLog.buffer[i]
    if l and l:find("[Combat]", 1, true) and l:find("left", 1, true) then line = l break end
  end
  assertTrue(line ~= nil, "a [Combat] left summary is logged")
  assertTrue(line:find("2 events", 1, true) ~= nil, "counts absorb events")
  assertTrue(line:find("1 repaints", 1, true) ~= nil, "counts repaints")
  mocks.__fireTimers()
end)

test("OnAbsorbChanged is silent on an unchanged value (no per-event spam)", function()
  local mocks = T.mocks
  local savedAbs = mocks.UnitGetTotalAbsorbs
  NS.State.debug = true
  mocks.UnitGetTotalAbsorbs = function() return 5000 end
  NS.addon:OnEnterCombat()
  NS.addon:OnAbsorbChanged(nil, "player")   -- establishes last=5000 (may log one transition)
  local before = #NS.DebugLog.buffer
  NS.addon:OnAbsorbChanged(nil, "player")   -- 5000 -> 5000: no transition, no line
  assertEqual(#NS.DebugLog.buffer, before)  -- silent when the value is unchanged
  mocks.UnitGetTotalAbsorbs = savedAbs
  NS.State.debug = false
  mocks.__fireTimers()
end)

test("[Absorb] transition logs on a non-secret 0->nonzero change", function()
  local mocks = T.mocks
  local savedAbs = mocks.UnitGetTotalAbsorbs
  NS.State.debug = true
  NS.addon:OnEnterCombat()
  mocks.UnitGetTotalAbsorbs = function() return 0 end
  NS.addon:OnAbsorbChanged(nil, "player")   -- establishes last = 0
  mocks.UnitGetTotalAbsorbs = function() return 5000 end
  local before = #NS.DebugLog.buffer
  NS.addon:OnAbsorbChanged(nil, "player")   -- 0 -> 5000 transition
  local last = NS.DebugLog.buffer[#NS.DebugLog.buffer]
  assertTrue(#NS.DebugLog.buffer > before and last:find("[Absorb]", 1, true) ~= nil
    and last:find("shield up", 1, true) ~= nil, "logs shield-up transition")
  mocks.UnitGetTotalAbsorbs = savedAbs
  NS.State.debug = false
  mocks.__fireTimers()
end)

-- The other side of every case above: unlocking short-circuits rungs 3 and 4, so a `visibility` that
-- hides the bar stops mattering the moment the player unlocks to position it. This is the capability
-- the removed Test mode row used to provide, and the reason removing it cost nothing.
test("ShouldShowBar: unlocking bypasses visibility entirely", function()
  withState(true, "never", false, function()
    assertFalse(NS.ShouldShowBar(), "locked, visibility=never hides it")
    local savedLocked = NS.GetSetting("locked")
    T.rawSet("locked", false)
    assertTrue(NS.ShouldShowBar(), "unlocked, the same setting is bypassed so the bar can be placed")
    T.rawSet("locked", savedLocked)
  end)
end)

-- ── Read-only diagnostics seams (DR-AT-02) ──────────────────────────────────────────
-- The diagnostics report (/at debug diagnostics) prints which rung of the ladder decided each bar,
-- what ApplyVisibility last applied, and the since-combat-start counters. All three lived in
-- file-local state, so these accessors publish them read-only. Nothing here writes: the report
-- must never change what it describes.
test("seam: VisibilityReason names the rung ShouldShowBar decided on", function()
  withState(false, "always", false, function()
    assertEqual(NS.VisibilityReason("player"), "unit disabled")
  end)
  withState(true, "always", false, function()
    assertEqual(NS.VisibilityReason("player"), "always")
    assertEqual(NS.VisibilityReason(), "always", "defaults to the player, like ShouldShowBar")
  end)
  withState(true, "inCombat", false, function()
    assertEqual(NS.VisibilityReason("player"), "visibility=inCombat")
    T.rawSet("locked", false)
    assertEqual(NS.VisibilityReason("player"), "unlocked")
  end)
end)

test("seam: LastAppliedVisibility reports what ApplyVisibility applied, debug on or off", function()
  assertEqual(NS.State.debug and true or false, false, "debug is off, so this is not the log gate")
  withState(true, "always", false, function()
    NS.ApplyVisibility("player")
    assertEqual(NS.LastAppliedVisibility("player"), true)
  end)
  withState(false, "always", false, function()
    NS.ApplyVisibility("player")
    assertEqual(NS.LastAppliedVisibility("player"), false)
  end)
  withState(true, "always", false, function() NS.ApplyVisibility("player") end)
  assertEqual(NS.LastAppliedVisibility("nosuchunit"), nil, "a unit never applied answers nil")
end)

test("seam: SessionCounters returns a copy of the since-combat-start counters", function()
  local mocks = T.mocks
  local savedAbs = mocks.UnitGetTotalAbsorbs
  mocks.UnitGetTotalAbsorbs = function() return 5000 end
  NS.State.debug = true
  NS.addon:OnEnterCombat()                 -- resets the counters
  NS.addon:OnAbsorbChanged(nil, "player")
  NS.addon:OnAbsorbChanged(nil, "player")
  NS.NoteRepaint()
  NS.State.debug = false
  mocks.UnitGetTotalAbsorbs = savedAbs
  local c = NS.SessionCounters()
  assertEqual(c.absorbEvents, 2)
  assertEqual(c.repaints, 1)
  assertEqual(c.lastAbsorb, 5000, "the last NON-secret absorb value read")
  c.absorbEvents, c.repaints = 99, 99
  local again = NS.SessionCounters()
  assertEqual(again.absorbEvents, 2, "a copy: writing the result changes nothing")
  assertTrue(again ~= c, "a fresh table on every call")
  NS.addon:OnLeaveCombat()
  mocks.__fireTimers()
end)

test("seam: the diagnostics accessors answer on a library-less load too", function()
  local NS2 = dofile("tests/degraded_env.lua")()
  for _, name in ipairs({ "VisibilityReason", "LastAppliedVisibility", "IsRepaintPending",
                          "SessionCounters" }) do
    assertEqual(type(NS2[name]), "function", name .. " is published without LibKa0s")
  end
  assertFalse(NS2.IsRepaintPending(), "nothing armed on a fresh load")
  assertEqual(NS2.LastAppliedVisibility("player"), nil, "nothing applied yet")
  local c = NS2.SessionCounters()
  assertEqual(c.absorbEvents, 0)
  assertEqual(c.repaints, 0)
  assertEqual(c.lastAbsorb, nil)
end)
