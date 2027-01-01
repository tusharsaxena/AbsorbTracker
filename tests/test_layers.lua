local T = _G.AT_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse =
  T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- Frame layering (frame-layering-§1..§5): where every frame this addon creates sits, read back
-- through the kit's opt-in frame-layer recorder (tests/_kit/mock_layers.lua).
--
-- The shared bars were built at file load, before any recorder was installed, so their strata and
-- levels answer from the base mock's metatable and cannot be read. Each case therefore installs the
-- recorder and builds a FRESH probe bar through the very constructor the three shared bars came
-- from (NS.CreateBar), then restores the mock. The probe is never put in NS.bars, so no other suite
-- sees it. The layers table itself is core/Constants.lua's NS.Constants.LAYERS.

local LAYERS = NS.Constants.LAYERS

-- Install the recorder, plus a per-frame spy on EnableMouse and CreateFontString (neither is
-- recorded by the base or by mock_layers), run `body`, and put the mock back however it ends.
local function withLayers(body)
  local restore = dofile("tests/_kit/mock_layers.lua")(M)
  local layered = M.CreateFrame
  M.CreateFrame = function(...)
    local f = layered(...)
    if type(f) == "table" then
      rawset(f, "__mouseCalls", {})
      rawset(f, "__fontStrings", 0)
      local fontString = f.CreateFontString
      rawset(f, "EnableMouse", function(self, on)
        local calls = rawget(self, "__mouseCalls")
        calls[#calls + 1] = on and true or false
      end)
      rawset(f, "CreateFontString", function(self, ...)
        rawset(self, "__fontStrings", rawget(self, "__fontStrings") + 1)
        return fontString(self, ...)
      end)
    end
    return f
  end
  local ok, err = pcall(body)
  M.CreateFrame = layered
  restore()
  if not ok then error(err, 0) end
end

local probes = 0
local function probeBar(unit)
  probes = probes + 1
  return NS.CreateBar(unit or "player", "AbsorbTrackerLayersProbe" .. probes)
end

local function lastMouse(frame)
  local calls = rawget(frame, "__mouseCalls") or {}
  return calls[#calls]
end

-- ── the table ────────────────────────────────────────────────────────────────────────────────

test("LAYERS names the HUD strata and an ordered level ladder", function()
  assertEqual(type(LAYERS), "table", "NS.Constants.LAYERS is missing")
  assertEqual(LAYERS.STRATA.HUD, "MEDIUM")
  local L = LAYERS.LEVEL
  for _, k in ipairs({ "FILL", "BORDER", "OVERLAY", "HANDLE" }) do
    assertEqual(type(L[k]), "number", "LAYERS.LEVEL." .. k .. " is not a number")
  end
  -- frame-layering-§3: fill < border < overlay (text) < edit chrome at the top of the display.
  assertTrue(L.FILL < L.BORDER and L.BORDER < L.OVERLAY and L.OVERLAY < L.HANDLE,
    "the ladder must read FILL < BORDER < OVERLAY < HANDLE")
  assertTrue(L.FILL >= 1, "the fill sits above the bar's own backdrop background")
end)

-- ── the bar root ─────────────────────────────────────────────────────────────────────────────

test("a bar root states its HUD strata, is toplevel and is clamped", function()
  withLayers(function()
    for _, unit in ipairs(NS.Units.LIST) do
      local bar = probeBar(unit)
      local s = M.__layers(bar)
      assertEqual(rawget(bar, "__strata"), LAYERS.STRATA.HUD,
        unit .. ": the strata must be set on the root, not inherited from UIParent")
      assertTrue(s.toplevel, unit .. ": peers that overlap stack whole -- the bar is toplevel")
      assertTrue(s.clamped, unit .. ": the bar stays clamped to the screen")
    end
  end)
end)

-- ── the element ladder inside one bar ────────────────────────────────────────────────────────

test("inside a bar: fill, border, text overlay and drag strip sit at their LAYERS offsets", function()
  withLayers(function()
    local bar = probeBar("player")
    local base = bar:GetFrameLevel()
    assertEqual(bar.statusBar:GetFrameLevel(), base + LAYERS.LEVEL.FILL, "fill")
    assertTrue(bar.border ~= nil, "the bar has a border frame of its own")
    assertEqual(bar.border:GetFrameLevel(), base + LAYERS.LEVEL.BORDER, "border")
    assertTrue(bar.overlay ~= nil, "the bar has a text overlay frame")
    assertEqual(bar.overlay:GetFrameLevel(), base + LAYERS.LEVEL.OVERLAY, "text overlay")
    assertTrue(bar.handle ~= nil, "the drag strip is built")
    assertEqual(bar.handle:GetFrameLevel(), base + LAYERS.LEVEL.HANDLE, "drag strip")
    -- Nothing below restates a strata: every child rides the bar's.
    for _, f in ipairs({ bar.statusBar, bar.border, bar.overlay, bar.handle }) do
      assertEqual(f:GetFrameStrata(), LAYERS.STRATA.HUD)
      assertEqual(rawget(f, "__strata"), nil, "a child sets no strata of its own")
    end
  end)
end)

test("the strip's marks sit above the strip", function()
  withLayers(function()
    local handle = probeBar("target").handle
    for _, key in ipairs({ "help", "close", "settings" }) do
      local mark = handle[key]
      assertTrue(mark ~= nil, key .. " mark is built")
      assertTrue(mark:GetFrameLevel() > handle:GetFrameLevel(), key .. " mark is under the strip")
    end
  end)
end)

test("the value text is drawn on the overlay frame, not on the fill", function()
  withLayers(function()
    local bar = probeBar("player")
    assertEqual(rawget(bar.overlay, "__fontStrings"), 1, "the value text lives on bar.overlay")
    assertEqual(rawget(bar.statusBar, "__fontStrings"), 0, "the fill hosts no text")
  end)
end)

test("the border and text overlay frames take no mouse, so a drag still reaches the bar", function()
  withLayers(function()
    local bar = probeBar("focus")
    assertFalse(lastMouse(bar.border), "border frame must be EnableMouse(false)")
    assertFalse(lastMouse(bar.overlay), "overlay frame must be EnableMouse(false)")
  end)
end)

test("the drag strip ignores the bar's alpha", function()
  withLayers(function()
    local s = M.__layers(probeBar("player").handle)
    assertTrue(s.ignoreParentAlpha, "a faded bar must not fade its move affordance")
  end)
end)

-- ── re-asserting what moves (frame-layering-§3) ──────────────────────────────────────────────

test("NS.ApplyBarLayers re-bases every child over the bar's current level", function()
  withLayers(function()
    local bar = probeBar("player")
    -- What a toplevel raise does to the root: its level moves.
    bar:SetFrameLevel(bar:GetFrameLevel() + 7)
    NS.ApplyBarLayers(bar)
    local base = bar:GetFrameLevel()
    assertEqual(bar.statusBar:GetFrameLevel(), base + LAYERS.LEVEL.FILL)
    assertEqual(bar.border:GetFrameLevel(), base + LAYERS.LEVEL.BORDER)
    assertEqual(bar.overlay:GetFrameLevel(), base + LAYERS.LEVEL.OVERLAY)
    assertEqual(bar.handle:GetFrameLevel(), base + LAYERS.LEVEL.HANDLE)
    assertEqual(bar.handle.help:GetFrameLevel(), base + LAYERS.LEVEL.HANDLE + 1)
    assertEqual(bar.handle.close:GetFrameLevel(), base + LAYERS.LEVEL.HANDLE + 1)
    -- AD-86-AT: the settings mark rides with its twins, or a raised strip covers it.
    assertEqual(bar.handle.settings:GetFrameLevel(), base + LAYERS.LEVEL.HANDLE + 1)
  end)
end)

test("the appearance pass re-asserts the bar's layers", function()
  local seen = {}
  local saved = NS.ApplyBarLayers
  NS.ApplyBarLayers = function(bar) seen[#seen + 1] = bar end
  local ok, err = pcall(NS.UpdateBarAppearance, "target")
  NS.ApplyBarLayers = saved
  if not ok then error(err, 0) end
  assertEqual(#seen, 1, "UpdateBarAppearance must call NS.ApplyBarLayers once")
  assertEqual(seen[1], NS.bars.target)
end)

test("ApplyBarLayers survives a level that is not a plain number", function()
  -- The base mock's GetFrameLevel answers the frame itself; a real client never does, but a guard
  -- that computed on it would raise inside the appearance pass. It reads 0 and writes offsets.
  assertTrue(pcall(NS.ApplyBarLayers, NS.bars.player), "ApplyBarLayers raised on a non-number level")
end)

-- ── the player's strata (AT-9, issue #9; frame-layering-§1) ─────────────────────────────────────

test("STRATA_CHOICES is frame-layering-§1's BACKGROUND to HIGH, and holds the HUD default", function()
  local want = { "BACKGROUND", "LOW", "MEDIUM", "HIGH" }
  assertEqual(#LAYERS.STRATA_CHOICES, #want, "the Frame strata row offers four values")
  local hasHud = false
  for i, s in ipairs(want) do
    assertEqual(LAYERS.STRATA_CHOICES[i], s, "choice " .. i)
    if s == LAYERS.STRATA.HUD then hasHud = true end
  end
  assertTrue(hasHud, "the default strata is one of the choices")
  assertEqual(NS.defaults.profile.units.player.strata, LAYERS.STRATA.HUD, "the shipped default")
end)

--- Run `body` with `unit`'s stored strata (and link flag) set, put back however it ends.
local function withStored(unit, strata, mirror, body)
  local cfg = NS.db.profile.units[unit]
  local savedStrata, savedMirror = cfg.strata, cfg.mirror
  cfg.strata = strata
  if mirror ~= nil then cfg.mirror = mirror end
  local ok, err = pcall(body)
  cfg.strata, cfg.mirror = savedStrata, savedMirror
  if not ok then error(err, 0) end
end

--- Record what the appearance pass hands `unit`'s bar: each SetFrameStrata, and whether it came
--- before ApplyBarLayers.
local function recordPass(unit)
  local bar, calls = NS.bars[unit], {}
  local savedSet, savedLayers = rawget(bar, "SetFrameStrata"), NS.ApplyBarLayers
  rawset(bar, "SetFrameStrata", function(_, s) calls[#calls + 1] = "strata:" .. tostring(s) end)
  NS.ApplyBarLayers = function(b) if b == bar then calls[#calls + 1] = "layers" end end
  local ok, err = pcall(NS.UpdateBarAppearance, unit)
  rawset(bar, "SetFrameStrata", savedSet)
  NS.ApplyBarLayers = savedLayers
  if not ok then error(err, 0) end
  return calls
end

test("the appearance pass sets the bar's stored strata, then re-bases its levels", function()
  withStored("target", "HIGH", false, function()
    local calls = recordPass("target")
    assertEqual(table.concat(calls, ","), "strata:HIGH,layers",
      "one SetFrameStrata with the stored pick, before ApplyBarLayers")
  end)
  withStored("player", "BACKGROUND", nil, function()
    assertEqual(table.concat(recordPass("player"), ","), "strata:BACKGROUND,layers")
  end)
end)

test("a stored strata that is not a choice draws at the HUD default", function()
  for _, bad in ipairs({ "DIALOG", "TOOLTIP", "medium", 3 }) do
    withStored("focus", bad, false, function()
      assertEqual(NS.GetBarStrata("focus"), LAYERS.STRATA.HUD, tostring(bad))
      assertEqual(recordPass("focus")[1], "strata:" .. LAYERS.STRATA.HUD, tostring(bad))
    end)
  end
end)

test("a bar linked to Player draws in the Player bar's strata", function()
  withStored("player", "LOW", nil, function()
    withStored("target", "HIGH", true, function()
      assertEqual(NS.GetBarStrata("target"), "LOW", "the link mirrors the strata")
    end)
    withStored("target", "HIGH", false, function()
      assertEqual(NS.GetBarStrata("target"), "HIGH", "unlinked, the bar's own")
    end)
  end)
end)

test("the Frame strata row: per unit, Size and position > Layer, the library's tooltip before the default", function()
  local tip = NS.Helpers.StrataTooltip(LAYERS.STRATA_CHOICES)
  assertTrue(type(tip) == "string" and tip ~= "", "the live library answers the strata tooltip")
  for _, unit in ipairs(NS.Units.LIST) do
    local row = NS.FindSchemaRow("units." .. unit .. ".strata")
    assertTrue(row ~= nil, unit .. ": a Frame strata row")
    assertEqual(row.label, "Frame strata")
    assertEqual(row.group, "Size and position")
    assertEqual(row.subgroup, "Layer")
    assertEqual(row.type, "string")
    assertEqual(row.default, LAYERS.STRATA.HUD)
    local values = {}
    for i, v in ipairs(row.values) do values[i] = v.value end
    assertEqual(table.concat(values, ","), table.concat(LAYERS.STRATA_CHOICES, ","), unit .. " values")
    local desc = row.tooltip or row.desc
    -- Only the default follows the library's text (options-ui-§32).
    local ending = " " .. tip .. " Default: Medium."
    assertEqual(desc:sub(-#ending), ending, unit .. ": the library's tooltip, then the default")
    assertTrue(#desc > #ending, unit .. ": with a host sentence before it")
    -- The host sentence names the bar's own link source (AT-REV): Player heal absorb for the
    -- heal-absorb bars, never Player.
    local source = NS.Units.LABEL[NS.Units.LinkSource(unit) or unit]
    assertTrue(desc:find("linked to " .. source .. " uses the " .. source .. " bar's", 1, true) ~= nil,
      unit .. ": the host sentence names " .. source)
  end
end)

-- ── the static half (frame-layering-§5) ──────────────────────────────────────────────────────

local function readFile(path)
  local fh = assert(io.open(path, "rb"))
  local body = fh:read("*a")
  fh:close()
  return body
end

test("no strata literal and no absolute level at any call site", function()
  for _, path in ipairs(T.loadedAddonFiles) do
    if path:match("^core/") or path:match("^modules/") or path:match("^settings/") then
      local body = readFile(path)
      assertFalse(body:find('SetFrameStrata%(%s*"') ~= nil,
        path .. " passes a strata literal; read NS.Constants.LAYERS.STRATA")
      assertFalse(body:find("SetFrameLevel%(%s*%d") ~= nil,
        path .. " sets an absolute frame level; use base:GetFrameLevel() + LAYERS.LEVEL.<NAME>")
    end
  end
end)

-- ── the border sits on its own frame (ABS-Z02) ───────────────────────────────────────────────

test("the appearance pass draws the edge on the border frame and the background on the bar", function()
  NS.UpdateBarAppearance("player")
  local bar = NS.bars.player
  assertEqual(bar.backdropInfo.edgeFile, nil, "the bar's own backdrop carries no edge")
  assertEqual(bar.backdropInfo.bgFile, NS.GetBgTexture())
  assertEqual(bar.borderInfo.edgeFile, NS.GetBorder())
  assertEqual(bar.borderInfo.edgeSize, NS.GetBorderSize("player"))
  assertEqual(bar.borderInfo.bgFile, nil, "the border frame draws no background over the fill")
end)
