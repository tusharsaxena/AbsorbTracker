local T = _G.AT_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse, assertNil =
  T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local loadDegraded = dofile("tests/degraded_env.lua")

-- AD-88-AT: the simulation's strip on each bar (WowAddonStandards v2.113.0, preview-mode, *Where the
-- strip sits*: "On a HUD display, on its top edge and outside it"). Each bar is a HUD display the
-- player positions on its own, so each carries its own cyan strip while `/at sim` runs. Since PS-AT
-- (LibKa0s#120, Widgets minor 31) the library docks it `dock = "anchor"` on the bar's drag handle:
-- beyond the handle on its side, in the handle's slot while the bar is locked, flipped under the
-- bar with the handle near the screen's top. The host only builds it, shows it, hides it and calls
-- handle:Place() after it moves a bar (NS.PlaceBarHandle). The step panel stays.
-- The library's docking itself is tested in LibKa0s; these cases pin what this addon hands it.

local function slash(line)
  local cf = M.DEFAULT_CHAT_FRAME
  local old = rawget(cf, "AddMessage")
  cf.AddMessage = function() end
  local ok, err = pcall(NS.Slash.OnSlash, NS.Slash, line)
  cf.AddMessage = old
  if not ok then error(err, 0) end
end

local function reset()
  if NS.Sim:IsActive() then NS.Sim:Stop("stop") end
  NS.ClearPreview()
  for _ = 1, 60 do
    M.__now = M.__now + 3
    if M.__fireTimers() == 0 then break end
  end
end

-- Rawset `fields` on `frame` while `body` runs, then put back whatever was there.
local function with(frame, fields, body)
  local saved = {}
  for k, v in pairs(fields) do saved[k] = rawget(frame, k); rawset(frame, k, v) end
  local ok, err = pcall(body)
  for k in pairs(fields) do rawset(frame, k, saved[k]) end
  if not ok then error(err, 0) end
end

-- Every SetPoint the strip takes while `body` runs.
local function points(strip, body)
  local got = {}
  with(strip, { SetPoint = function(_, p, rel, relP, x, y)
    got[#got + 1] = { p = p, rel = rel, relP = relP, x = x, y = y }
  end }, body)
  return got
end

local function edges(top, bottom)
  return {
    GetTop = function() return top end,
    GetBottom = function() return bottom end,
    GetEffectiveScale = function() return 1 end,
  }
end

-- red under: no strip built, an amber one, or one the library did not dock (no Place, no IsFlipped).
test("sim strip: every bar carries its own cyan strip, docked by the library, born hidden", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local strip = NS.bars[unit].simStrip
    assertTrue(strip ~= nil, unit .. " has a sim strip")
    assertEqual(strip.kind, "sim", unit .. ": the simulation's cyan")
    assertEqual(type(strip.Place), "function", unit .. ": docked (the library's Place)")
    assertEqual(type(strip.IsFlipped), "function", unit .. ": docked (the library's IsFlipped)")
    assertEqual(strip:BodyOffset(), 0, unit .. ": a HUD strip moves no body")
    assertTrue(strip.text ~= nil and strip.text:GetText() ~= "", unit .. ": it says what it marks")
  end
  reset()
  for _, unit in ipairs(NS.Units.LIST) do
    assertFalse(NS.bars[unit].simStrip:IsShown(), unit .. ": hidden while no sim runs")
  end
end)

-- Run `body` with `bar` at `top`/`bottom` on the kit's 1920x1080 screen, its handle shown or hidden
-- as `handleShown` says and its strip shown or hidden as `stripShown` says (the kit's frames do not
-- fire OnShow, so the case places by hand), then put every one back.
local function onScreen(bar, top, bottom, handleShown, stripShown, body)
  local scr = dofile("tests/_kit/mock_screen.lua")(M, { width = 1920, height = 1080 })
  local h, s = bar.handle, bar.simStrip
  local wasH, wasS = h:IsShown(), s:IsShown()
  h:SetShown(handleShown); s:SetShown(stripShown)
  local ok, err = pcall(with, bar, edges(top, bottom), function()
    with(s, { GetHeight = function() return 18 end }, body)
  end)
  h:SetShown(wasH); s:SetShown(wasS)
  scr.restore()
  if not ok then error(err, 0) end
end

local D = M.LibStub("LibKa0s-Widgets-1.0").DRAG_HANDLE

-- red under: the retired `dock = "hud"` (target = bar, clear = handle), or a strip docked on no handle.
test("sim strip: docked on its own bar's drag handle (dock = \"anchor\", PS-AT)", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local bar = NS.bars[unit]
    local d = bar.simStrip.__dock
    assertEqual(d and d.dock, "anchor", unit .. ": the anchor dock")
    assertEqual(d.handle, bar.handle, unit .. ": on this bar's own handle")
  end
end)

-- RE-PINNED by PS-AT. Under `dock = "hud"` a locked bar's strip sat ON the bar's top edge (y 0) by
-- two points spanning the bar; docked on the handle it takes the handle's slot, one centered point
-- the handle's gap clear, as wide as the handle.
-- red under: a hand anchor, or a strip that does not take the hidden handle's slot.
test("sim strip: on a locked bar it takes the hidden handle's slot on the top edge", function()
  local bar = NS.bars.player
  local got
  onScreen(bar, 520, 500, false, true, function()
    got = points(bar.simStrip, function() bar.handle:Place() end)
  end)
  assertEqual(#got, 1, "one centered point")
  assertEqual(got[1].p, "BOTTOM"); assertEqual(got[1].relP, "TOP")
  assertEqual(got[1].rel, bar, "anchored to the bar itself")
  assertEqual(got[1].y, D.GAP, "the handle's slot, its gap clear of the bar")
  assertFalse(bar.simStrip:IsFlipped())
end)

-- RE-PINNED by PS-AT: the same 22 px (gap, handle, gap), now one centered point on the bar.
-- red under: a strip that overlaps the drag handle.
test("sim strip: while the drag handle shows, the strip stacks beyond it", function()
  local bar = NS.bars.player
  local got
  onScreen(bar, 520, 500, true, true, function()
    got = points(bar.simStrip, function() bar.handle:Place() end)
  end)
  assertEqual(got[1].p, "BOTTOM"); assertEqual(got[1].relP, "TOP")
  assertEqual(got[1].y, D.GAP + D.HEIGHT + D.GAP, "lifted past the handle's top")
end)

-- red under: a strip as wide as the bar while the handle is wider (a bar narrower than its label).
test("sim strip: it is as wide as its handle", function()
  local bar = NS.bars.player
  local widths = {}
  onScreen(bar, 520, 500, true, true, function()
    with(bar.handle, { GetWidth = function() return 173 end }, function()
      with(bar.simStrip, { SetWidth = function(_, w) widths[#widths + 1] = w end }, function()
        bar.simStrip:Place()
      end)
    end)
  end)
  assertEqual(widths[#widths], 173)
end)

-- RE-PINNED by PS-AT: the strip flips WITH the handle (both IsFlipped), one centered point under
-- the bar beyond the handle, where `dock = "hud"` flipped the strip alone.
-- red under: no flip, or a strip that flips without its handle.
test("sim strip: near the screen's top it flips under the bar with its handle", function()
  local bar = NS.bars.player
  local got, hgot
  onScreen(bar, 1078, 1058, true, true, function()
    hgot = points(bar.handle, function()
      got = points(bar.simStrip, function() bar.handle:Place() end)
    end)
  end)
  local flipped, hflipped = bar.simStrip:IsFlipped(), bar.handle:IsFlipped()
  bar.handle:Place()
  assertEqual(got[1].p, "TOP"); assertEqual(got[1].relP, "BOTTOM")
  assertEqual(got[1].y, -(D.GAP + D.HEIGHT + D.GAP), "beyond the handle, under the bar")
  assertEqual(hgot[1].p, "TOP"); assertEqual(hgot[1].relP, "BOTTOM")
  assertTrue(flipped, "the strip's IsFlipped answers true")
  assertTrue(hflipped, "the handle flipped with it")
end)

-- red under: a strip docked "hud" (no mouse), or an anchor strip that takes the mouse while locked.
test("sim strip: a right-click on it opens this bar's settings while the handle shows, none locked", function()
  local realOpen, opened = NS.OpenOptionsPanel, {}
  NS.OpenOptionsPanel = function(page) opened[#opened + 1] = page or "landing" return true end
  local bar = NS.bars.focus
  local wasH = bar.handle:IsShown()
  local ok, err = pcall(function()
    bar.handle:Show()
    bar.simStrip:__fire("OnMouseUp", "RightButton")
    bar.handle:Hide()
    bar.simStrip:__fire("OnMouseUp", "RightButton")
  end)
  bar.handle:SetShown(wasH)
  NS.OpenOptionsPanel = realOpen
  if not ok then error(err, 0) end
  assertEqual(#opened, 1, "one open, while the handle showed")
  assertEqual(opened[1], "appearance", "the gear's page")
end)

-- red under: the strip never shown, shown only on one bar, or left up after the stop.
test("sim strip: a sim shows it on every bar and every stop hides it", function()
  reset()
  slash("sim start fight")
  for _, unit in ipairs(NS.Units.LIST) do
    assertTrue(NS.bars[unit].simStrip:IsShown(), unit .. ": shown while the sim runs")
  end
  assertTrue(NS.Sim:IsPanelShown(), "the step panel stays")
  slash("sim stop")
  for _, unit in ipairs(NS.Units.LIST) do
    assertFalse(NS.bars[unit].simStrip:IsShown(), unit .. ": hidden by the stop")
  end
  slash("sim start drain")
  NS.ClearPreview()                       -- a lock toggle or a stand-down ends the session
  for _, unit in ipairs(NS.Units.LIST) do
    assertFalse(NS.bars[unit].simStrip:IsShown(), unit .. ": hidden when the preview clears")
  end
  reset()
end)

-- TS-1 (docs/test-sim/2026-12-16): a bar the sim alone showed (here the Target bar with no target)
-- fades out at the stop still holding the last step's value, so it keeps its cyan strip until the
-- fade's real hide takes the strip with it (preview-mode, the simulator's marker; anti-pattern #97).
-- A bar that stays shown loses its strip at the stop, and a bar the fade-out left with a strip shows
-- none when it comes back for live data. The fader runs "live" here (the kit's default is instant).
-- red under: ShowSimStrips(false) on every bar before the VISIBILITY pass, or a show path that leaves
-- a stale strip up.
test("sim strip: a bar the sim alone showed keeps its strip until its fade-out ends, and shows none when it comes back live", function()
  local W = NS.Widgets
  local savedVis, savedLocked = NS.GetSetting("visibility"), NS.GetSetting("locked")
  local savedTarget = M.__unitExists.target
  reset()
  NS.SetByPath("locked", true)
  NS.SetByPath("visibility", "always")
  M.__unitExists.target = false
  NS.bus:SendMessage(NS.MSG.VISIBILITY)
  local ok, err = pcall(function()
    local target, player = NS.bars.target, NS.bars.player
    assertFalse(target:IsShown(), "no target, no Target bar before the sim")
    W.FadeMode("live")
    slash("sim start fight")
    W.FadeFinish()
    assertTrue(W.FadeShown(target), "the sim shows the Target bar")
    assertTrue(target.simStrip:IsShown(), "with its strip")
    slash("sim stop")
    assertEqual(W.FadeIsFading(target), "out", "the stop fades the Target bar out")
    assertTrue(target:IsShown(), "it is still on screen")
    assertTrue(target.simStrip:IsShown(), "and still marked while it fades out")
    assertTrue(W.FadeShown(player), "the Player bar stays shown")
    assertFalse(player.simStrip:IsShown(), "and loses its strip at the stop")
    W.FadeFinish()
    assertFalse(target:IsShown(), "the fade's end hides the bar, and its strip with it")
    M.__unitExists.target = true
    NS.bus:SendMessage(NS.MSG.VISIBILITY)
    assertTrue(W.FadeShown(target), "a target brings the bar back for live data")
    assertFalse(target.simStrip:IsShown(), "with no strip")
  end)
  W.FadeFinish()
  W.FadeMode(nil)
  M.__unitExists.target = savedTarget
  NS.SetByPath("visibility", savedVis)
  NS.SetByPath("locked", savedLocked)
  reset()
  NS.Sim:HidePanel()
  NS.bus:SendMessage(NS.MSG.VISIBILITY)
  if not ok then error(err, 0) end
end)

-- RE-PINNED by PS-AT: each move path places the HANDLE (which places its docked strip), where it
-- placed the strip alone, and a shown handle is placed with no strip showing.
-- red under: a move path that does not call handle:Place() (a move fires no script, and with no
-- place.onDrop the library does not re-place after a drop).
test("sim strip: moving a bar places its handle and strip again", function()
  reset()
  slash("sim start fight")
  local bar = NS.bars.player
  local calls = 0
  with(bar.handle, { Place = function() calls = calls + 1 end }, function()
    NS.RestoreBarPosition("player")
    assertEqual(calls, 1, "a restored position (a profile change, a reset) re-places it")
    with(bar, { GetPoint = function() return "CENTER", UIParent, "CENTER", 0, 0 end }, function()
      bar:__fire("OnDragStop")
      assertEqual(calls, 2, "a drop re-places it (the handle's drop saves through the same writer)")
    end)
    NS.UpdateBarAppearance("player")
    assertEqual(calls, 3, "an appearance pass (the Master scale) re-places it")
    NS.ShowSimStrips(true)
    assertEqual(calls, 4, "showing the strips places them, through the handle")
  end)
  reset()
  local wasH = bar.handle:IsShown()
  bar.handle:Hide()
  calls = 0
  with(bar.handle, { Place = function() calls = calls + 1 end }, function()
    NS.RestoreBarPosition("player")
  end)
  bar.handle:SetShown(wasH)
  assertEqual(calls, 0, "nothing shown, nothing placed (each places itself on show)")
end)

-- red under: a degraded build that raises, or one that fakes a strip.
test("sim strip: a build with no LibKa0s draws no strip and the sim still answers", function()
  local NS2 = loadDegraded()
  for _, unit in ipairs(NS2.Units.LIST) do
    assertNil(NS2.bars[unit].simStrip, unit .. ": no strip without the library")
  end
  NS2.ShowSimStrips(true)
  NS2.ShowSimStrips(false)
end)

-- TS-4 (docs/test-sim/2026-12-14): a heal-absorb bar under the sim draws a simulated heal absorb
-- (TS-1, TS-2), so its marker names that, not a shield. Both lines are routed through NS.L.
-- red under: one strip text for every kind.

-- TS-4 (docs/test-sim/2026-12-14): a heal-absorb bar under the sim draws a simulated heal absorb
-- (TS-1, TS-2), so its marker names that, not a shield. Both lines are routed through NS.L. The kit's
-- strip keeps no readable text, so the case records what NS.CreateBar hands TestStrip for a probe
-- bar of each unit.
-- red under: one strip text for every kind.
local probes = 0
test("sim strip: each heal-absorb bar's strip names a heal absorb, each absorb bar's a shield", function()
  local W = NS.Widgets
  local real = W.TestStrip
  local handed
  W.TestStrip = function(parent, opts) handed = opts.text return real(parent, opts) end
  local ok, err = pcall(function()
    for _, unit in ipairs(NS.Units.LIST) do
      handed = nil
      probes = probes + 1
      NS.CreateBar(unit, "AbsorbTrackerStripTextProbe" .. probes)
      local want = NS.Units.Kind(unit) == "healAbsorb" and NS.L["SIM: a simulated heal absorb, not live data."]
        or NS.L["SIM: a simulated shield, not live data."]
      assertEqual(handed, want, unit)
    end
  end)
  W.TestStrip = real
  if not ok then error(err, 0) end
end)
