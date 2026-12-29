local T = _G.AT_TEST
local NS = T.NS
local test, assertTrue, assertFalse, assertEqual, assertNil =
  T.test, T.assertTrue, T.assertFalse, T.assertEqual, T.assertNil

-- The fade (LibKa0s#98, LibKa0s v1.134.0's WidgetsFade; Ka0sAddonsCommonTasks
-- docs/2026-12-15-FADE_AND_FOLDED_MARKER, calls C1-C5 and C8, item FF-2).
--
-- Three things are this addon's: the General > Window tab's rows (the three fade rows and, from
-- LibKa0s v1.148.0, Tool window scale) and their defaults, the
-- config getter that makes the library's own windows (debug console, copy window, perf panel, sim
-- step panel) follow those rows, and the one display family it builds, the six absorb bars, routed
-- through the fader by NS.ApplyVisibility (modules/Display.lua). The fill, the text and the drag
-- strip inside a bar are not displays (C8) and never fade.
--
-- The kit runs every fade instantly (LIBKA0S_FADE_MODE = "instant", kit revision 76), so the rest
-- of the suite asserts end states unchanged. The cases below that watch a ramp switch the fader to
-- "live", step it with W.FadeStep and always put the mode back with W.FadeMode(nil).

local W = T.mocks.LibStub("LibKa0s-Widgets-1.0", true)
local OWNER = "AbsorbTracker"

local function approx(a, b, what)
  assertTrue(type(a) == "number" and math.abs(a - b) < 1e-6,
    ("%s: expected %s, got %s"):format(what, tostring(b), tostring(a)))
end

--- Run `body` with the fade settings and the player bar's state set, then put everything back.
--- The bar is held LOCKED, its visibility "always", so NS.ShouldShowBar answers only `enabled`
--- (tests/test_visibility.lua's withState says why the lock matters). Alpha is not tracked by the
--- kit's frame mock, so the bar's SetAlpha is spied on and its last value kept in `bar.__alpha`.
local function withBar(fade, body)
  local p = NS.db.profile
  local savedGeneral = p.general
  local savedEnabled, savedAlpha = p.units.player.enabled, p.units.player.barAlpha
  local savedVis, savedLocked = NS.GetSetting("visibility"), NS.GetSetting("locked")
  local bar = NS.bars.player
  local savedSetAlpha = rawget(bar, "SetAlpha")
  bar.SetAlpha = function(self, a) self.__alpha = a; return self end
  p.general = { fade = fade.fade, fadeIn = fade.fadeIn, fadeOut = fade.fadeOut }
  T.rawSet("visibility", "always")
  T.rawSet("locked", true)
  -- Start from a hidden bar at rest, built through the fader in instant mode.
  W.FadeMode("instant")
  p.units.player.enabled = false
  NS.ApplyVisibility("player")
  local ok, err = pcall(body, bar)
  W.FadeFinish()
  W.FadeMode(nil)
  p.general = savedGeneral
  p.units.player.enabled, p.units.player.barAlpha = savedEnabled, savedAlpha
  T.rawSet("visibility", savedVis)
  T.rawSet("locked", savedLocked)
  NS.ApplyVisibility("player")
  bar.SetAlpha = savedSetAlpha
  bar.__alpha = nil
  if not ok then error(err, 0) end
end

local function showPlayer(on)
  NS.db.profile.units.player.enabled = on
  NS.ApplyVisibility("player")
end

-- ── the Window tab ───────────────────────────────────────────────────────────────────────────

test("fade: General carries a Window tab with the three fade rows, after Behavior and before Skin", function()
  -- C2: the library's own rows (O.FadeRows), profile-scoped under `general`, in the order and
  -- with the words the library gives them. The tab follows Master controls and Behavior, the
  -- page's schema-drawn tabs, and precedes the Skin host tab (standard v2.133.0 options-ui).
  -- red under: General registering no FadeRows.
  local want = {
    { "general.fade",    "bool",   true, "Fade windows and displays" },
    { "general.fadeIn",  "number", 0.2,  "Fade-in duration (s)" },
    { "general.fadeOut", "number", 0.2,  "Fade-out duration (s)" },
  }
  local rows = {}
  for _, r in ipairs(NS.SchemaForPage("general")) do
    if r.group == "Window" then rows[#rows + 1] = r end
  end
  assertEqual(#rows, 4, "the three fade rows, then Tool window scale (below)")
  for i, w in ipairs(want) do
    local r = rows[i]
    assertEqual(r and r.path, w[1], "Window row " .. i)
    assertEqual(r.type, w[2], w[1] .. " type")
    assertEqual(r.default, w[3], w[1] .. " default")
    assertEqual(r.label, w[4], w[1] .. " label")
    assertTrue(type(r.desc) == "string" and r.desc ~= "", w[1] .. " has a tooltip")
  end
  for i = 2, 3 do
    assertEqual(rows[i].min, 0, rows[i].path .. " min")
    assertEqual(rows[i].max, 1, rows[i].path .. " max")
    assertEqual(rows[i].step, 0.05, rows[i].path .. " step")
  end
  local order, seen = {}, {}
  for _, r in ipairs(NS.SchemaForPage("general")) do
    if r.group and not seen[r.group] then seen[r.group] = true; order[#order + 1] = r.group end
  end
  assertEqual(table.concat(order, ","), "Master controls,Behavior,Window,Appearance",
    "the General strip's schema groups, in order (Appearance is the Skin tab's key)")
end)

-- LK-167 (LibKa0s#167, v1.148.0): FadeRows' opt-in fourth row, the size of the library's own windows.
test("window tab: Tool window scale is the fourth row, 0.5 to 2, default 1", function()
  -- red under: FadeRows without `toolScale` (three rows), or a profile default without the key
  local rows = {}
  for _, r in ipairs(NS.SchemaForPage("general")) do
    if r.group == "Window" then rows[#rows + 1] = r end
  end
  assertEqual(#rows, 4, "the Window tab holds four rows")
  local row = rows[4]
  assertEqual(row.path, "general.toolScale"); assertEqual(row.type, "number")
  assertEqual(row.label, "Tool window scale")
  assertEqual(row.default, 1); assertEqual(row.min, 0.5); assertEqual(row.max, 2); assertEqual(row.step, 0.05)
  assertNil(row.disabledIf, "the fade switch does not dim it")
  assertEqual(NS.db.profile.general.toolScale, 1, "stored in the profile")
  assertEqual(W.ToolScale(OWNER), 1, "the fade source answers it")
  NS.SetByPath("general.toolScale", 1.5)
  assertEqual(W.ToolScale(OWNER), 1.5, "a write reaches the library")
  NS.SetByPath("general.toolScale", 1)
end)

-- LK-179 (LibKa0s#179, v1.149.0): the tooltip is composed from the windows settings/General.lua names. Absorb
-- Tracker opens five of the library's seven, and its Master controls hold a Master scale row.
test("window tab: Tool window scale's tooltip names this addon's own tool windows and Master scale", function()
  -- red under: `toolScale = true` (no window named), a window this addon cannot open named, one it
  -- opens left out, or masterScale left out
  local byPath = {}
  for _, r in ipairs(NS.SchemaForPage("general")) do byPath[r.path] = r end
  local tip = byPath["general.toolScale"].desc
  for word, here in pairs({ ["debug console"] = true, copy = true, simulator = true, performance = true,
    ["skin picker"] = true, export = false, icon = false }) do
    assertEqual(tip:find(word, 1, true) ~= nil, here, word .. ": " .. tip)
  end
  assertEqual(byPath.scale.label, "Master scale", "the row the last sentence speaks of")
  assertEqual(tip, "Scales this addon's debug console, copy, simulator, performance and skin picker windows. " ..
    "Separate from Master scale.")
end)

test("window tab: a new Tool window scale reaches the open debug console at once", function()
  -- red under: a host onChange in place of the library's (the console keeps its size until reopened)
  NS.DebugLog:Show()
  local f = NS.DebugLog._frameForTest
  assertTrue(f ~= nil and f:IsShown(), "the console is open")
  local got, setScale, getScale = {}, rawget(f, "SetScale"), rawget(f, "GetScale")
  f.SetScale = function(_, s) got[#got + 1] = s end
  f.GetScale = function() return got[#got] or 1 end
  NS.SetByPath("general.toolScale", 1.5)
  assertEqual(#got, 1, "resized while open"); assertEqual(got[1], 1.5, "the new scale")
  NS.SetByPath("general.toolScale", 1)
  assertEqual(#got, 2, "and back"); assertEqual(got[2], 1, "the default")
  f.SetScale, f.GetScale = setScale, getScale
  NS.DebugLog:Hide()
end)

test("fade: the profile defaults are on, 0.2 s in, 0.2 s out", function()
  -- C1, under the path the rows write.
  -- red under: defaults/Profile.lua without the `general` block.
  local g = NS.defaults.profile.general
  assertTrue(type(g) == "table", "defaults.profile.general exists")
  assertEqual(g.fade, true, "fade on")
  approx(g.fadeIn, 0.2, "fadeIn")
  approx(g.fadeOut, 0.2, "fadeOut")
end)

test("fade: the library reads this addon's fade from the active profile", function()
  -- The config getter: the library's own windows fade under the owner's name, so a write to the
  -- Window tab reaches them with no other wiring.
  -- red under: no W.RegisterFade for the addon (FadeConfig answers the library defaults).
  local p = NS.db.profile
  local saved = p.general
  p.general = { fade = false, fadeIn = 0.5, fadeOut = 0.75 }
  local on, fin, fout = W.FadeConfig(OWNER)
  p.general = saved
  assertEqual(on, false, "the fade switch is read from the profile")
  approx(fin, 0.5, "fadeIn read from the profile")
  approx(fout, 0.75, "fadeOut read from the profile")
end)

test("fade: the debug console follows the Window tab (fade off opens it at once)", function()
  -- The library's console fades under the descriptor's addonName, the owner registered above.
  -- red under: no W.RegisterFade for the addon (the console fades with the library defaults).
  local D = NS.DebugLog
  local p = NS.db.profile
  local saved = p.general
  W.FadeMode("instant")
  D:Hide()
  W.FadeMode("live")
  p.general = { fade = false, fadeIn = 0.2, fadeOut = 0.2 }
  local ok, err = pcall(function()
    D:Show()
    assertEqual(W.FadeActive(), 0, "with the fade off the console opens at once")
    assertTrue(D:IsShown(), "and is shown")
    D:Hide()
    p.general = { fade = true, fadeIn = 0.2, fadeOut = 0.2 }
    D:Show()
    assertEqual(W.FadeActive(), 1, "with the fade on the console fades in")
  end)
  W.FadeFinish()
  W.FadeMode("instant")
  D:Hide()
  W.FadeMode(nil)
  p.general = saved
  if not ok then error(err, 0) end
end)

-- ── the bars ─────────────────────────────────────────────────────────────────────────────────

test("fade: a bar fades in to its opacity when shown and keeps the ramp through a repaint", function()
  -- red under: NS.ApplyVisibility calling bar:Show() (no fade), or an appearance pass whose
  -- SetAlpha jumps a fading bar to full opacity.
  withBar({ fade = true, fadeIn = 0.2, fadeOut = 0.2 }, function(bar)
    NS.db.profile.units.player.barAlpha = 0.5
    W.FadeMode("live")
    showPlayer(true)
    assertTrue(bar:IsShown(), "the bar is shown at once")
    assertEqual(W.FadeIsFading(bar), "in", "and fades in")
    approx(bar.__alpha, 0, "from alpha 0")
    W.FadeStep(0.1)
    local mid = bar.__alpha
    approx(mid, 0.25, "half-way, half the resting alpha")
    NS.UpdateBarAppearance("player")
    approx(bar.__alpha, mid, "an appearance pass leaves the ramp alone")
    W.FadeStep(0.2)
    assertEqual(W.FadeIsFading(bar), nil, "the fade ended")
    approx(bar.__alpha, NS.GetBarAlpha("player"), "at the bar's own opacity")
  end)
end)

test("fade: a bar fades out when hidden, and is hidden only at the end", function()
  -- red under: NS.ApplyVisibility calling bar:Hide() (no fade).
  withBar({ fade = true, fadeIn = 0.2, fadeOut = 0.2 }, function(bar)
    showPlayer(true)
    W.FadeMode("live")
    showPlayer(false)
    assertEqual(W.FadeIsFading(bar), "out", "the bar fades out")
    assertTrue(bar:IsShown(), "still on screen while it fades")
    assertFalse(W.FadeShown(bar), "but logically hidden")
    W.FadeStep(0.25)
    assertFalse(bar:IsShown(), "hidden at the end of the fade")
    approx(bar.__alpha, NS.GetBarAlpha("player"), "with its resting alpha put back")
  end)
end)

test("fade: a bar shown again during its fade-out reverses and is never hidden", function()
  -- C5: the reversal runs from the alpha now. A double toggle in game.
  -- red under: a plain bar:Show() on the way back (the fade-out still ends in a real Hide).
  withBar({ fade = true, fadeIn = 0.2, fadeOut = 0.2 }, function(bar)
    showPlayer(true)
    W.FadeMode("live")
    showPlayer(false)
    W.FadeStep(0.1)
    showPlayer(true)
    assertEqual(W.FadeIsFading(bar), "in", "the fade-out turned into a fade-in")
    W.FadeStep(0.3)
    assertTrue(bar:IsShown(), "the bar never hid")
    approx(bar.__alpha, NS.GetBarAlpha("player"), "and ends at its opacity")
  end)
end)

test("fade: the fade off, or 0 s, shows and hides a bar at once", function()
  -- red under: the bars ignoring the addon's own fade settings (the library defaults fade).
  withBar({ fade = false, fadeIn = 0.2, fadeOut = 0.2 }, function(bar)
    W.FadeMode("live")
    showPlayer(true)
    assertEqual(W.FadeIsFading(bar), nil, "fade off: no fade-in")
    assertTrue(bar:IsShown(), "shown")
    showPlayer(false)
    assertFalse(bar:IsShown(), "fade off: hidden at once")
  end)
  withBar({ fade = true, fadeIn = 0, fadeOut = 0 }, function(bar)
    W.FadeMode("live")
    showPlayer(true)
    assertEqual(W.FadeIsFading(bar), nil, "0 s in: no fade-in")
    showPlayer(false)
    assertFalse(bar:IsShown(), "0 s out: hidden at once")
  end)
end)

test("fade: each bar's resting alpha is its opacity setting", function()
  -- The bar's Opacity times Master opacity (NS.GetBarAlpha) is what a fade-in ends at, read at
  -- every fade, so a change to either setting is honored by the next show.
  -- red under: a fader with no `alpha` spec (it rests at 1).
  for _, unit in ipairs(NS.Units.LIST) do
    local fd = W.FaderOf(NS.bars[unit])
    assertTrue(fd ~= nil, unit .. " bar has a fader")
    local cfg = NS.db.profile.units[unit]
    local saved = cfg.barAlpha
    cfg.barAlpha = 0.4
    approx(fd:RestingAlpha(), NS.GetBarAlpha(unit), unit .. " rests at its opacity")
    cfg.barAlpha = saved
  end
end)

-- ── the unlock preview and the sim (TS-3, docs/test-sim/2026-12-16) ──────────────────────────
--
-- Both modes reach the bars through the one show route (NS.ApplyVisibility): unlocking and a sim's
-- start fade in a bar the ladder hid (here the Target bar with no target), re-locking and a sim's
-- stop fade it out. These cases watch the ramp on those routes, where every other suite reads end
-- states under the kit's instant fades.

local function slash(line)
  local cf = T.mocks.DEFAULT_CHAT_FRAME
  local old = rawget(cf, "AddMessage")
  cf.AddMessage = function() end
  local ok, err = pcall(NS.Slash.OnSlash, NS.Slash, line)
  cf.AddMessage = old
  if not ok then error(err, 0) end
end

--- Run `body(bar)` on the Target bar with no target, the bars locked and visibility "always", the
--- fade settings as `fade` says and the fader live; then put everything back. The bar's SetAlpha
--- and its fill's SetValue are spied on (the kit's mocks keep neither), into `bar.__alpha` and
--- `bar.__value`.
local function withTarget(fade, body)
  local M = T.mocks
  local p = NS.db.profile
  local savedGeneral = p.general
  local savedVis, savedLocked = NS.GetSetting("visibility"), NS.GetSetting("locked")
  local savedExists = M.__unitExists.target
  local bar = NS.bars.target
  local savedSetAlpha, savedSetValue = rawget(bar, "SetAlpha"), rawget(bar.statusBar, "SetValue")
  bar.SetAlpha = function(self, a) self.__alpha = a; return self end
  bar.statusBar.SetValue = function(self, v) bar.__value = v; return self end
  W.FadeMode("instant")
  if NS.Sim:IsActive() then NS.Sim:Stop("stop") end
  NS.SetByPath("locked", true)
  NS.SetByPath("visibility", "always")
  M.__unitExists.target = false
  p.general = { fade = fade.fade, fadeIn = fade.fadeIn, fadeOut = fade.fadeOut }
  NS.bus:SendMessage(NS.MSG.VISIBILITY)
  W.FadeMode("live")
  local ok, err = pcall(body, bar)
  W.FadeFinish()
  W.FadeMode("instant")
  if NS.Sim:IsActive() then NS.Sim:Stop("stop") end
  NS.Sim:HidePanel()
  NS.ClearPreview()
  p.general = savedGeneral
  M.__unitExists.target = savedExists
  NS.SetByPath("visibility", savedVis)
  NS.SetByPath("locked", savedLocked)
  NS.bus:SendMessage(NS.MSG.VISIBILITY)
  W.FadeFinish()
  W.FadeMode(nil)
  bar.SetAlpha, bar.statusBar.SetValue = savedSetAlpha, savedSetValue
  bar.__alpha, bar.__value = nil, nil
  -- Fire what the toggles queued (the coalesced repaint, the sim's step timers), so no timer this
  -- case left reaches the next suite.
  for _ = 1, 60 do
    M.__now = M.__now + 3
    if M.__fireTimers() == 0 then break end
  end
  if not ok then error(err, 0) end
end

local FADES = { fade = true, fadeIn = 0.2, fadeOut = 0.2 }

-- red under: a bare Show or Hide on the unlock path, or a SetAlpha in NS.PaintPlaceholder that
-- jumps a fading bar to its resting alpha.
test("fade: unlocking fades in a bar the ladder hid, with its placeholder, and re-locking fades it out", function()
  withTarget(FADES, function(bar)
    assertFalse(bar:IsShown(), "no target, no Target bar while locked")
    NS.SetByPath("locked", false)
    assertEqual(W.FadeIsFading(bar), "in", "unlocking fades the bar in")
    approx(bar.__alpha, 0, "from alpha 0")
    approx(bar.__value, 0.6, "carrying the placeholder fill")
    assertTrue(bar.handle:IsShown(), "its drag handle appears at once")
    W.FadeStep(0.1)
    local mid = bar.__alpha
    approx(mid, NS.GetBarAlpha("target") / 2, "half-way, half the resting alpha")
    NS.PaintPlaceholder("target")
    approx(bar.__alpha, mid, "a placeholder painted mid-fade leaves the ramp alone")
    W.FadeStep(0.2)
    assertEqual(W.FadeIsFading(bar), nil, "the fade-in ended")
    approx(bar.__alpha, NS.GetBarAlpha("target"), "at the bar's own opacity")
    NS.SetByPath("locked", true)
    assertEqual(W.FadeIsFading(bar), "out", "re-locking fades it out")
    assertTrue(bar:IsShown(), "still on screen while it fades")
    W.FadeFinish()
    assertFalse(bar:IsShown(), "hidden at the end of the fade")
  end)
end)

-- red under: a bare Show or Hide on the sim's prepare or stop path.
test("fade: a sim's start fades in the bars it alone shows, and its stop fades them out", function()
  withTarget(FADES, function(bar)
    slash("sim start fight")
    assertEqual(W.FadeIsFading(bar), "in", "the start fades the Target bar in")
    approx(bar.__alpha, 0, "from alpha 0")
    W.FadeStep(0.3)
    assertEqual(W.FadeIsFading(bar), nil, "the fade-in ended")
    approx(bar.__alpha, NS.GetBarAlpha("target"), "at the bar's own opacity")
    slash("sim stop")
    assertEqual(W.FadeIsFading(bar), "out", "the stop fades it out")
    assertTrue(bar:IsShown(), "still on screen while it fades")
    W.FadeFinish()
    assertFalse(bar:IsShown(), "hidden at the end of the fade")
  end)
end)

-- red under: the unlock or sim route ignoring the addon's own fade switch (the library defaults fade).
test("fade: the fade off shows and hides them at once on both routes", function()
  withTarget({ fade = false, fadeIn = 0.2, fadeOut = 0.2 }, function(bar)
    NS.SetByPath("locked", false)
    assertEqual(W.FadeIsFading(bar), nil, "unlock: no fade-in")
    assertTrue(bar:IsShown(), "unlock: shown at once")
    NS.SetByPath("locked", true)
    assertEqual(W.FadeIsFading(bar), nil, "re-lock: no fade-out")
    assertFalse(bar:IsShown(), "re-lock: hidden at once")
    slash("sim start fight")
    assertEqual(W.FadeIsFading(bar), nil, "sim start: no fade-in")
    assertTrue(bar:IsShown(), "sim start: shown at once")
    slash("sim stop")
    assertEqual(W.FadeIsFading(bar), nil, "sim stop: no fade-out")
    assertFalse(bar:IsShown(), "sim stop: hidden at once")
  end)
end)
