-- tests/test_skin_notice.lua — the one-time skin notice on this addon's seam (core/SkinSetup.lua,
-- LibKa0s OptionsSkinPicker minor 9, SG-L3; ABT-1, slash-commands-§7).
--
-- What this addon owes the notice, and nothing the library pins itself: a notice refused for combat
-- waits on ONE tracked PLAYER_REGEN_ENABLED bus target, the shape the picker beside it uses, and
-- never on a C_Timer poll; a stand-down drops that target, so nothing armed survives it and no
-- write to db.global.skinNotice happens while the addon is off; out of combat the notice is claimed
-- once, whatever the profile's picker has seen. The picker itself is spied (test_skin_picker drives the real window).
--
-- After test_skin_tools; leaves the claim and db.global.skinNotice as it found them, the picker
-- down and unseen, and the addon enabled.

local T = _G.AT_TEST
local NS, mocks = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local O = NS.Helpers
local lib = mocks.LibStub("LibKa0s-Options-1.0")
local VERSION = lib.SKIN_NOTICE_VERSION

local function quietly(fn)
  local cf = mocks.DEFAULT_CHAT_FRAME
  local old = rawget(cf, "AddMessage")
  cf.AddMessage = function() end
  local ok, err = pcall(fn)
  cf.AddMessage = old
  if not ok then error(err, 0) end
end

--- Count the event registrations `target` holds right now.
local function registrationsOf(target)
  local n = 0
  for _, r in ipairs(mocks.__registrations()) do
    if r.target == target then n = n + 1 end
  end
  return n
end

--- Run `fn(state)` on an unseen, unclaimed notice, with the picker spied (`state.picks`), every bus
--- target the seam makes recorded (`state.targets`), and combat answered by `state.combat`; the
--- claim, the record, combat, the picker and the switch go back whatever `fn` raised.
local function fresh(fn)
  return function()
    local g = NS.db.global
    local savedSeen, savedClaim = g.skinNotice, lib.__noticeClaimed
    local realPicker, realNew, realCombat = O.SkinPicker, NS.NewBusTarget, mocks.InCombatLockdown
    local state = { picks = 0, targets = {}, combat = false }
    g.skinNotice, lib.__noticeClaimed = nil, nil
    O.SkinPicker = function() state.picks = state.picks + 1; return { spy = true } end
    NS.NewBusTarget = function()
      local t = realNew()
      state.targets[#state.targets + 1] = t
      return t
    end
    mocks.InCombatLockdown = function() return state.combat end
    local ok, err = pcall(fn, state)
    mocks.InCombatLockdown = function() return false end
    quietly(function() NS.SetByPath("enabled", true); NS.SetByPath("skin.pickerSeen", false) end)
    mocks.__fireEvent("PLAYER_REGEN_ENABLED")
    NS.HideSkinPicker()
    O.SkinPicker, NS.NewBusTarget, mocks.InCombatLockdown = realPicker, realNew, realCombat
    g.skinNotice, lib.__noticeClaimed = savedSeen, savedClaim
    if not ok then error(err, 0) end
  end
end

test("Skin notice: refused for combat, it waits on one PLAYER_REGEN_ENABLED target and arms no timer", fresh(function(s)
  -- red under: the C_Timer.After poll back (a queued timer, no bus target), or a second target per ask.
  s.combat = true
  local before = #mocks.__timers
  local _, why = NS.MaybeShowSkinNotice()
  assertEqual(why, "combat", "the library refuses the claim in combat")
  NS.MaybeShowSkinNotice()
  assertEqual(#mocks.__timers, before, "no timer is armed for the retry")
  assertEqual(#s.targets, 1, "two refused asks hold one target")
  assertEqual(registrationsOf(s.targets[1]), 1, "the target waits on PLAYER_REGEN_ENABLED")
  assertEqual(s.picks, 0, "nothing shows in combat")
  s.combat = false
  mocks.__fireEvent("PLAYER_REGEN_ENABLED")
  assertEqual(s.picks, 1, "the combat edge claims the notice")
  assertEqual(NS.db.global.skinNotice, VERSION, "and records it")
  assertEqual(registrationsOf(s.targets[1]), 0, "the one-shot target let go")
end))

test("Skin notice: a stand-down in combat drops the waiting target, and its handler writes nothing", fresh(function(s)
  -- red under: dropPickerDeferral not dropping the notice target (the handler would run the
  -- stood-down branch and record the claim another addon made while this one is off).
  s.combat = true
  NS.MaybeShowSkinNotice()
  local target = s.targets[1]
  assertTrue(target ~= nil, "the refused ask made a target")
  lib.__noticeClaimed = VERSION   -- another addon claims it while this one waits
  quietly(function() NS.SetByPath("enabled", false) end)
  assertTrue(NS.IsStoodDown(), "the switch stood the addon down")
  NS.db.global.skinNotice = nil
  assertEqual(registrationsOf(target), 0, "the stand-down unregistered the target")
  s.combat = false
  local reach = mocks.__fireUnconditional(target, "PLAYER_REGEN_ENABLED")
  assertTrue(reach >= 1, "the handler was reached, so the silence below is earned")
  assertEqual(NS.db.global.skinNotice, nil, "a dropped target writes nothing while the addon is off")
  assertEqual(s.picks, 0, "and shows nothing")
end))

test("Skin notice: a profile that has seen the picker still keeps the notice's combat wait", fresh(function(s)
  -- red under: the picker's not-due branch dropping the notice target with its own (the notice
  -- would be lost for the session on a profile whose picker is already closed).
  quietly(function() NS.SetByPath("skin.pickerSeen", true) end)
  s.combat = true
  NS.MaybeShowSkinPicker()
  assertEqual(#s.targets, 1, "the refused notice made a target")
  assertEqual(registrationsOf(s.targets[1]), 1, "the picker's not-due branch left it waiting")
  s.combat = false
  mocks.__fireEvent("PLAYER_REGEN_ENABLED")
  assertEqual(NS.db.global.skinNotice, VERSION, "the combat edge claims the notice")
end))

test("Skin notice: out of combat it is claimed once", fresh(function(s)
  local frame = NS.MaybeShowSkinNotice()
  assertTrue(frame ~= nil, "the first ask shows the picker")
  assertEqual(NS.db.global.skinNotice, VERSION, "the claim is recorded")
  local again, why = NS.MaybeShowSkinNotice()
  assertEqual(again, nil)
  assertEqual(why, "seen", "a recorded notice is not shown again")
  assertEqual(s.picks, 1, "one show")
  assertEqual(#s.targets, 0, "no target out of combat")
end))
