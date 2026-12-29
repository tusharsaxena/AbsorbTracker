local T = _G.AT_TEST
local NS = T.NS
-- The client's default skin under the active kit profile (LibKa0s v1.94.0, skinning-§2): WoW Forever
-- on forever, Ka0s Default on retail. Pinned from the profile, never read back from the addon.
local CLIENT_SKIN = dofile("tests/_kit/mock_client.lua").current() == "forever" and "forever" or "ka0s"
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

-- THE SETTINGS-LAYOUT GUARD (item 020, AT-LY). The layout pass moves, regroups and relabels rows;
-- it never changes what is stored. This table is every schema row's stored path, its type, the
-- page whose Defaults resets it, its default and its range, captured from the schema at the
-- commit BEFORE the pass's first edit and written out literally. Nothing here is derived from the
-- live schema, so a pass that renames a key, moves a default, narrows a range, adds a setting or
-- drops one goes red on the line that names it.
--
-- `page` is pinned too, and that is deliberate: a re-stamp is a visible change to two Defaults
-- buttons' reach. The three per-unit enables are drawn in the Appearance band and, since the
-- settings rework of 2026-12-09 (D2, options-ui-§14's SHOULD), stamped to `appearance` too, so
-- Appearance's Defaults resets them and `/at list` prints them under [appearance / <unit>]. Until then they
-- were stamped to `general`; this table moved with that ruling, in the same commit.
--
-- If a later change MEANS to add or alter a setting, it edits this table in the same commit, and
-- the diff of this file is then the review of exactly that.
-- red under: any key rename, default, type, range or page change, and any added or dropped row.
local PINNED = {
  ["alpha"] = { type = "number", page = "general", default = 1, min = 0, max = 1, step = 0.05 },
  ["enabled"] = { type = "bool", page = "general", default = true },
  -- The fade's three (FF-2, LibKa0s#98): General > Window, the library's O.FadeRows (call C1).
  ["general.fade"] = { type = "bool", page = "general", default = true },
  ["general.fadeIn"] = { type = "number", page = "general", default = 0.2, min = 0, max = 1, step = 0.05 },
  ["general.fadeOut"] = { type = "number", page = "general", default = 0.2, min = 0, max = 1, step = 0.05 },
  ["general.toolScale"] = { type = "number", page = "general", default = 1, min = 0.5, max = 2, step = 0.05 },
  ["global.minimap.shown"] = { type = "bool", page = "general", default = true },
  ["locked"] = { type = "bool", page = "general", default = false },
  ["scale"] = { type = "number", page = "general", default = 1, min = 0.5, max = 2, step = 0.05 },
  -- The Skin tab's seven rows (the skinning rollout's AT-01), added after the layout pass.
  ["skin.font"] = { type = "string", page = "general", default = "" },
  -- The one step onto the skin's record (FS-AT-FLIP).
  ["skin.fullSkinReset"] = { type = "bool", page = "general", default = false },
  ["skin.ignoreFonts"] = { type = "bool", page = "general", default = false },
  ["skin.ignorePanel"] = { type = "bool", page = "general", default = true },
  -- The Font outline (LibKa0s v1.82.0, the 2026-10-30 skin fonts run's AT-01).
  ["skin.outline"] = { type = "string", page = "general", default = "hud" },
  ["skin.pickerSeen"] = { type = "bool", page = "general", default = false },
  ["sim.stepDelay"] = { type = "number", page = "general", default = 1, min = 0.5, max = 10, step = 0.5 },
  ["skin.skin"] = { type = "string", page = "general", default = CLIENT_SKIN },
  ["skin.source"] = { type = "string", page = "general", default = "ka0s" },
  ["skin.texture"] = { type = "string", page = "general", default = "" },
  ["state.debugConsole"] = { type = "bool", page = "general", default = nil },
  -- The Master controls Sim mode box (R6-SIM, OptionsCompose minor 19): session-only, stores nothing.
  ["state.sim"] = { type = "bool", page = "general", default = false },
  ["throttleWindow"] = { type = "number", page = "general", default = 0.1, min = 0.05, max = 1, step = 0.05 },
  -- The three "Use the skin's ..." companions per unit (the skinning rollout's AT-03), default on.
  ["units.focus.barTextureFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.focus.borderFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.focus.fontFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.player.barTextureFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.player.borderFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.player.fontFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.target.barTextureFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.target.borderFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.target.fontFromSkin"] = { type = "bool", page = "appearance", default = true },
  -- The colors' and the shadow's companions (FS-AT-FLIP), default on.
  ["units.focus.barColorFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.focus.bgColorFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.focus.borderColorFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.focus.fontColorFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.focus.fontShadowFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.player.barColorFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.player.bgColorFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.player.borderColorFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.player.fontColorFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.player.fontShadowFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.target.barColorFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.target.bgColorFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.target.borderColorFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.target.fontColorFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.target.fontShadowFromSkin"] = { type = "bool", page = "appearance", default = true },
  ["units.focus.barAlpha"] = { type = "number", page = "appearance", default = 1, min = 0, max = 1, step = 0.05 },
  ["units.focus.barColor"] = { type = "color", page = "appearance", default = { a = 0.8, b = 1, g = 0.7, r = 0.4 } },
  ["units.focus.barHeight"] = { type = "number", page = "appearance", default = 20, min = 10, max = 100, step = 1 },
  ["units.focus.barTexture"] = { type = "string", page = "appearance", default = "Ka0s Default" },
  ["units.focus.barWidth"] = { type = "number", page = "appearance", default = 200, min = 50, max = 500, step = 1 },
  ["units.focus.bgColor"] = { type = "color", page = "appearance", default = { a = 0.8, b = 0.2, g = 0.2, r = 0.2 } },
  ["units.focus.bgTexture"] = { type = "string", page = "appearance", default = "Ka0s Default" },
  ["units.focus.border"] = { type = "string", page = "appearance", default = "None" },
  ["units.focus.borderColor"] = { type = "color", page = "appearance", default = { a = 1, b = 0.5, g = 0.5, r = 0.5 } },
  ["units.focus.borderSize"] = { type = "number", page = "appearance", default = 12, min = 0, max = 16, step = 1 },
  ["units.focus.enabled"] = { type = "bool", page = "appearance", default = true },
  ["units.focus.font"] = { type = "string", page = "appearance", default = "Ka0s Prototype" },
  ["units.focus.fontColor"] = { type = "color", page = "appearance", default = { a = 1, b = 1, g = 1, r = 1 } },
  ["units.focus.fontFlags"] = { type = "string", page = "appearance", default = "@skin" },
  ["units.focus.fontShadow"] = { type = "bool", page = "appearance", default = false },
  ["units.focus.fontSize"] = { type = "number", page = "appearance", default = 12, min = 6, max = 32, step = 1 },
  ["units.focus.mirror"] = { type = "bool", page = "appearance", default = false },
  ["units.focus.position.x"] = { type = "number", page = "appearance", default = 0, min = -2000, max = 2000, step = 1 },
  ["units.focus.position.y"] = { type = "number", page = "appearance", default = 136, min = -2000, max = 2000, step = 1 },
  ["units.focus.useClassColorBar"] = { type = "bool", page = "appearance", default = false },
  ["units.focus.useClassColorBg"] = { type = "bool", page = "appearance", default = false },
  ["units.focus.useClassColorBorder"] = { type = "bool", page = "appearance", default = false },
  ["units.focus.useClassColorText"] = { type = "bool", page = "appearance", default = false },
  ["units.player.barAlpha"] = { type = "number", page = "appearance", default = 1, min = 0, max = 1, step = 0.05 },
  ["units.player.barColor"] = { type = "color", page = "appearance", default = { a = 0.8, b = 1, g = 0.7, r = 0.4 } },
  ["units.player.barHeight"] = { type = "number", page = "appearance", default = 20, min = 10, max = 100, step = 1 },
  ["units.player.barTexture"] = { type = "string", page = "appearance", default = "Ka0s Default" },
  ["units.player.barWidth"] = { type = "number", page = "appearance", default = 200, min = 50, max = 500, step = 1 },
  ["units.player.bgColor"] = { type = "color", page = "appearance", default = { a = 0.8, b = 0.2, g = 0.2, r = 0.2 } },
  ["units.player.bgTexture"] = { type = "string", page = "appearance", default = "Ka0s Default" },
  ["units.player.border"] = { type = "string", page = "appearance", default = "None" },
  ["units.player.borderColor"] = { type = "color", page = "appearance", default = { a = 1, b = 0.5, g = 0.5, r = 0.5 } },
  ["units.player.borderSize"] = { type = "number", page = "appearance", default = 12, min = 0, max = 16, step = 1 },
  ["units.player.enabled"] = { type = "bool", page = "appearance", default = true },
  ["units.player.font"] = { type = "string", page = "appearance", default = "Ka0s Prototype" },
  ["units.player.fontColor"] = { type = "color", page = "appearance", default = { a = 1, b = 1, g = 1, r = 1 } },
  ["units.player.fontFlags"] = { type = "string", page = "appearance", default = "@skin" },
  ["units.player.fontShadow"] = { type = "bool", page = "appearance", default = false },
  ["units.player.fontSize"] = { type = "number", page = "appearance", default = 12, min = 6, max = 32, step = 1 },
  ["units.player.position.x"] = { type = "number", page = "appearance", default = 0, min = -2000, max = 2000, step = 1 },
  ["units.player.position.y"] = { type = "number", page = "appearance", default = 0, min = -2000, max = 2000, step = 1 },
  ["units.player.useClassColorBar"] = { type = "bool", page = "appearance", default = false },
  ["units.player.useClassColorBg"] = { type = "bool", page = "appearance", default = false },
  ["units.player.useClassColorBorder"] = { type = "bool", page = "appearance", default = false },
  ["units.player.useClassColorText"] = { type = "bool", page = "appearance", default = false },
  ["units.target.barAlpha"] = { type = "number", page = "appearance", default = 1, min = 0, max = 1, step = 0.05 },
  ["units.target.barColor"] = { type = "color", page = "appearance", default = { a = 0.8, b = 1, g = 0.7, r = 0.4 } },
  ["units.target.barHeight"] = { type = "number", page = "appearance", default = 20, min = 10, max = 100, step = 1 },
  ["units.target.barTexture"] = { type = "string", page = "appearance", default = "Ka0s Default" },
  ["units.target.barWidth"] = { type = "number", page = "appearance", default = 200, min = 50, max = 500, step = 1 },
  ["units.target.bgColor"] = { type = "color", page = "appearance", default = { a = 0.8, b = 0.2, g = 0.2, r = 0.2 } },
  ["units.target.bgTexture"] = { type = "string", page = "appearance", default = "Ka0s Default" },
  ["units.target.border"] = { type = "string", page = "appearance", default = "None" },
  ["units.target.borderColor"] = { type = "color", page = "appearance", default = { a = 1, b = 0.5, g = 0.5, r = 0.5 } },
  ["units.target.borderSize"] = { type = "number", page = "appearance", default = 12, min = 0, max = 16, step = 1 },
  ["units.target.enabled"] = { type = "bool", page = "appearance", default = true },
  ["units.target.font"] = { type = "string", page = "appearance", default = "Ka0s Prototype" },
  ["units.target.fontColor"] = { type = "color", page = "appearance", default = { a = 1, b = 1, g = 1, r = 1 } },
  ["units.target.fontFlags"] = { type = "string", page = "appearance", default = "@skin" },
  ["units.target.fontShadow"] = { type = "bool", page = "appearance", default = false },
  ["units.target.fontSize"] = { type = "number", page = "appearance", default = 12, min = 6, max = 32, step = 1 },
  ["units.target.mirror"] = { type = "bool", page = "appearance", default = false },
  ["units.target.position.x"] = { type = "number", page = "appearance", default = 0, min = -2000, max = 2000, step = 1 },
  ["units.target.position.y"] = { type = "number", page = "appearance", default = 68, min = -2000, max = 2000, step = 1 },
  ["units.target.useClassColorBar"] = { type = "bool", page = "appearance", default = false },
  ["units.target.useClassColorBg"] = { type = "bool", page = "appearance", default = false },
  ["units.target.useClassColorBorder"] = { type = "bool", page = "appearance", default = false },
  ["units.target.useClassColorText"] = { type = "bool", page = "appearance", default = false },
  ["visibility"] = { type = "string", page = "general", default = "always" },
  -- The Frame strata row per unit (AT-9, issue #9), Size and position > Layer, default the HUD tier.
  ["units.player.strata"] = { type = "string", page = "appearance", default = "MEDIUM" },
  ["units.target.strata"] = { type = "string", page = "appearance", default = "MEDIUM" },
  ["units.focus.strata"] = { type = "string", page = "appearance", default = "MEDIUM" },
  -- The Border offset row per unit (AT-3, issue #3), Bar > Border, 0 = the bar's own edge.
  ["units.player.borderOffset"] = { type = "number", page = "appearance", default = 0, min = -10, max = 20, step = 1 },
  ["units.target.borderOffset"] = { type = "number", page = "appearance", default = 0, min = -10, max = 20, step = 1 },
  ["units.focus.borderOffset"] = { type = "number", page = "appearance", default = 0, min = -10, max = 20, step = 1 },
  -- The Fill direction row per unit (AT-4, issue #4), Bar > Fill, LTR = the fill the bars always drew.
  ["units.player.fillDirection"] = { type = "string", page = "appearance", default = "LTR" },
  ["units.target.fillDirection"] = { type = "string", page = "appearance", default = "LTR" },
  ["units.focus.fillDirection"] = { type = "string", page = "appearance", default = "LTR" },
  -- The Text position row and its two offsets per unit (AT-2, issue #2), Text, INSIDE_CENTER = where
  -- the text always drew.
  ["units.player.textPosition"] = { type = "string", page = "appearance", default = "INSIDE_CENTER" },
  ["units.target.textPosition"] = { type = "string", page = "appearance", default = "INSIDE_CENTER" },
  ["units.focus.textPosition"] = { type = "string", page = "appearance", default = "INSIDE_CENTER" },
  ["units.player.textOffsetX"] = { type = "number", page = "appearance", default = 0, min = -100, max = 100, step = 1 },
  ["units.target.textOffsetX"] = { type = "number", page = "appearance", default = 0, min = -100, max = 100, step = 1 },
  ["units.focus.textOffsetX"] = { type = "number", page = "appearance", default = 0, min = -100, max = 100, step = 1 },
  ["units.player.textOffsetY"] = { type = "number", page = "appearance", default = 0, min = -100, max = 100, step = 1 },
  ["units.target.textOffsetY"] = { type = "number", page = "appearance", default = 0, min = -100, max = 100, step = 1 },
  ["units.focus.textOffsetY"] = { type = "number", page = "appearance", default = 0, min = -100, max = 100, step = 1 },
  -- The Bar maximum and its two value rows per unit (AT-15, issue #15), Bar > Fill; health = the
  -- scale the bars always drew.
  ["units.player.barMaxMode"] = { type = "string", page = "appearance", default = "health" },
  ["units.target.barMaxMode"] = { type = "string", page = "appearance", default = "health" },
  ["units.focus.barMaxMode"] = { type = "string", page = "appearance", default = "health" },
  ["units.player.barMaxValue"] = { type = "number", page = "appearance", default = 100000, min = 1, max = 10000000, step = 1 },
  ["units.target.barMaxValue"] = { type = "number", page = "appearance", default = 100000, min = 1, max = 10000000, step = 1 },
  ["units.focus.barMaxValue"] = { type = "number", page = "appearance", default = 100000, min = 1, max = 10000000, step = 1 },
  ["units.player.barMaxPercent"] = { type = "number", page = "appearance", default = 50, min = 1, max = 100, step = 1 },
  ["units.target.barMaxPercent"] = { type = "number", page = "appearance", default = 50, min = 1, max = 100, step = 1 },
  ["units.focus.barMaxPercent"] = { type = "number", page = "appearance", default = 50, min = 1, max = 100, step = 1 },
  -- The Attach rows per unit (AT-6, issue #6), Size and position > Attach: "" = on the screen, and
  -- both anchor points at the center, which is what a bar with no stored position uses.
  ["units.player.position.relativeTo"] = { type = "string", page = "appearance", default = "" },
  ["units.target.position.relativeTo"] = { type = "string", page = "appearance", default = "" },
  ["units.focus.position.relativeTo"] = { type = "string", page = "appearance", default = "" },
  ["units.player.position.relPoint"] = { type = "string", page = "appearance", default = "CENTER" },
  ["units.target.position.relPoint"] = { type = "string", page = "appearance", default = "CENTER" },
  ["units.focus.position.relPoint"] = { type = "string", page = "appearance", default = "CENTER" },
  ["units.player.position.point"] = { type = "string", page = "appearance", default = "CENTER" },
  ["units.target.position.point"] = { type = "string", page = "appearance", default = "CENTER" },
  ["units.focus.position.point"] = { type = "string", page = "appearance", default = "CENTER" },
}

-- The heal-absorb bars (AT-8, issue #8) pin every row their absorb peer pins (player -> playerheal,
-- target -> targetheal, focus -> focusheal), with the defaults below in place of the peer's: off, a
-- red-purple fill whose skin companion starts off, and the stack downward from the Player bar.
local HEAL_PEERS = { playerheal = "player", targetheal = "target", focusheal = "focus" }
local HEAL_DEFAULTS = {
  enabled = false,
  barColor = { r = 0.6, g = 0.1, b = 0.45, a = 0.8 },
  barColorFromSkin = false,
}
local HEAL_Y = { playerheal = -68, targetheal = -136, focusheal = -204 }
do
  local added = {}
  for heal, peer in pairs(HEAL_PEERS) do
    local prefix = "units." .. peer .. "."
    for path, want in pairs(PINNED) do
      if path:sub(1, #prefix) == prefix then
        local key = path:sub(#prefix + 1)
        local copy = {}
        for k, v in pairs(want) do copy[k] = v end
        if HEAL_DEFAULTS[key] ~= nil then copy.default = HEAL_DEFAULTS[key] end
        if key == "position.y" then copy.default = HEAL_Y[heal] end
        added["units." .. heal .. "." .. key] = copy
      end
    end
  end
  for path, want in pairs(added) do PINNED[path] = want end
end

local function same(a, b)
  if type(a) ~= type(b) then return false end
  if type(a) ~= "table" then return a == b end
  for k, v in pairs(a) do if not same(v, b[k]) then return false end end
  for k in pairs(b) do if a[k] == nil then return false end end
  return true
end

local function show(v)
  if type(v) ~= "table" then return tostring(v) end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = tostring(k) end
  table.sort(keys)
  local parts = {}
  for _, k in ipairs(keys) do parts[#parts + 1] = k .. "=" .. tostring(v[k]) end
  return "{" .. table.concat(parts, ",") .. "}"
end

test("layout guard: every stored path keeps its type, page, default and range", function()
  local seen, n = {}, 0
  for _, row in ipairs(NS.Schema) do
    local want = PINNED[row.path]
    assertTrue(want ~= nil, "a schema row that was not there before the layout pass: " .. row.path)
    assertTrue(not seen[row.path], "a stored path declared twice: " .. row.path)
    seen[row.path] = true
    n = n + 1
    assertEqual(row.type, want.type, row.path .. " type")
    assertEqual(row.page, want.page, row.path .. " page")
    assertTrue(same(row.default, want.default),
      row.path .. " default is " .. show(row.default) .. ", was " .. show(want.default))
    assertEqual(row.min, want.min, row.path .. " min")
    assertEqual(row.max, want.max, row.path .. " max")
    assertEqual(row.step, want.step, row.path .. " step")
  end
  for path in pairs(PINNED) do
    assertTrue(seen[path], "a setting the layout pass lost: " .. path)
  end
  -- 70 from the layout pass, plus the Skin tab's eight (AT-01, skin.outline with LibKa0s v1.82.0)
  -- and the nine skin companions (AT-03), and the Sim mode box (R6-SIM), and the Position block's
  -- six (ATF-03: X and Y offset per unit, each defaulting to its axis of the stacked default
  -- position at the shipped 20 px player bar height), and the Frame strata row per unit (AT-9),
  -- and the Border offset row per unit (AT-3), and the Fill direction row per unit (AT-4), and the
  -- Text position row and its two offsets per unit (AT-2), and the Bar maximum and its two value
  -- rows per unit (AT-15). Then the heal-absorb bars' (AT-8): the absorb rows three times over.
  -- Then the three Attach rows per bar (AT-6), eighteen. Then the Window tab's three (FF-2)
  -- and its Tool window scale (LibKa0s#167).
  assertEqual(n, 279, "the schema row count")
end)
