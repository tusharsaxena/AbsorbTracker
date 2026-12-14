local T = _G.AT_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

-- core/Units.lua — unit identity and the mirror seam. Every appearance read in the addon goes
-- through Units.Get, so these tests pin the mirror resolution that the rest of the addon trusts.

local function withUnits(body)
  -- Snapshot and restore the whole units table so one test's mutation can't leak into the next.
  local saved = {}
  for _, u in ipairs(NS.Units.LIST) do
    local c, copy = NS.db.profile.units[u], {}
    for k, v in pairs(c) do
      if type(v) == "table" then
        local t = {}
        for kk, vv in pairs(v) do t[kk] = vv end
        copy[k] = t
      else
        copy[k] = v
      end
    end
    saved[u] = copy
  end
  local ok, err = pcall(body)
  for _, u in ipairs(NS.Units.LIST) do NS.db.profile.units[u] = saved[u] end
  if not ok then error(err) end
end

test("LIST is player, target, focus, then their heal-absorb bars, in render order", function()
  local want = { "player", "target", "focus", "playerheal", "targetheal", "focusheal" }
  assertEqual(#NS.Units.LIST, #want)
  for i, unit in ipairs(want) do assertEqual(NS.Units.LIST[i], unit) end
end)

-- AT-8 (issue #8): the heal-absorb bars read their own kind on the same three client units, and
-- each links to its own kind's Player bar.
test("AT-8: each heal-absorb bar reads its unit's token, its own kind and links to Player heal absorb", function()
  local U = NS.Units
  for heal, token in pairs({ playerheal = "player", targetheal = "target", focusheal = "focus" }) do
    assertEqual(U.Token(heal), token, heal .. " token")
    assertEqual(U.Kind(heal), "healAbsorb", heal .. " kind")
    assertEqual(U.Kind(token), "absorb", token .. " kind")
    assertEqual(U.Token(token), token, token .. " token")
  end
  assertTrue(U.IsSource("player") and U.IsSource("playerheal"), "the two link sources")
  assertEqual(U.LinkSource("targetheal"), "playerheal")
  assertEqual(U.LinkSource("focusheal"), "playerheal")
  assertEqual(U.LinkSource("target"), "player")
  assertEqual(U.AMOUNT_EVENT.healAbsorb, "UNIT_HEAL_ABSORB_AMOUNT_CHANGED")
  assertEqual(U.LABEL.playerheal, "Player heal absorb")
end)

test("AT-8: a linked heal-absorb bar takes Player heal absorb's look, never the Player bar's", function()
  withUnits(function()
    local u = NS.db.profile.units
    u.player.barWidth, u.playerheal.barWidth, u.targetheal.barWidth = 200, 260, 120
    u.targetheal.mirror = true
    assertEqual(NS.Units.SourceUnit("targetheal"), "playerheal")
    assertEqual(NS.Units.Get("targetheal", "barWidth"), 260)
    u.playerheal.mirror = true
    assertEqual(NS.Units.IsMirrored("playerheal"), false, "a source is never mirrored")
  end)
end)

test("AT-8: Amount reads UnitGetTotalHealAbsorbs on a heal-absorb bar and UnitGetTotalAbsorbs on an absorb bar", function()
  local m = T.mocks
  local savedA, savedH = m.UnitGetTotalAbsorbs, m.UnitGetTotalHealAbsorbs
  local asked = {}
  m.UnitGetTotalAbsorbs = function(u) asked[#asked + 1] = "a:" .. u; return 111 end
  m.UnitGetTotalHealAbsorbs = function(u) asked[#asked + 1] = "h:" .. u; return 222 end
  local a, h = NS.Units.Amount("target"), NS.Units.Amount("targetheal")
  m.UnitGetTotalAbsorbs, m.UnitGetTotalHealAbsorbs = savedA, savedH
  assertEqual(a, 111)
  assertEqual(h, 222)
  assertEqual(table.concat(asked, ","), "a:target,h:target")
end)

test("Get reads the unit's own value when it is not mirrored", function()
  withUnits(function()
    NS.db.profile.units.target.mirror = false
    NS.db.profile.units.target.barWidth = 321
    NS.db.profile.units.player.barWidth = 200
    assertEqual(NS.Units.Get("target", "barWidth"), 321)
  end)
end)

test("Get resolves to the player's value when the unit is mirrored", function()
  withUnits(function()
    NS.db.profile.units.focus.mirror = true
    NS.db.profile.units.focus.barWidth = 321
    NS.db.profile.units.player.barWidth = 200
    assertEqual(NS.Units.Get("focus", "barWidth"), 200,
      "a mirrored unit must ignore its own stored value")
  end)
end)

test("player is never mirrored even if a mirror key is force-written", function()
  withUnits(function()
    NS.db.profile.units.player.mirror = true
    assertEqual(NS.Units.IsMirrored("player"), false)
    assertEqual(NS.Units.SourceUnit("player"), "player")
  end)
end)

test("Position is never mirror-resolved", function()
  withUnits(function()
    NS.db.profile.units.focus.mirror = true
    NS.db.profile.units.player.position = { point = "TOP", relPoint = "TOP", x = 1, y = 2 }
    NS.db.profile.units.focus.position  = { point = "LEFT", relPoint = "LEFT", x = 3, y = 4 }
    assertEqual(NS.Units.Position("focus").point, "LEFT",
      "mirroring styling must not drag the position along")
  end)
end)

test("SetPosition writes the unit's own position while mirrored", function()
  withUnits(function()
    NS.db.profile.units.target.mirror = true
    NS.Units.SetPosition("target", { point = "BOTTOM", relPoint = "BOTTOM", x = 5, y = 6 })
    assertEqual(NS.db.profile.units.target.position.y, 6)
    assertEqual(NS.db.profile.units.player.position, nil)
  end)
end)

test("CopyFromPlayer snapshots every appearance key and clears the mirror", function()
  withUnits(function()
    NS.db.profile.units.player.barWidth = 275
    NS.db.profile.units.player.fontSize = 19
    NS.db.profile.units.focus.mirror = true
    NS.Units.CopyFromPlayer("focus")
    assertEqual(NS.db.profile.units.focus.mirror, false)
    assertEqual(NS.db.profile.units.focus.barWidth, 275)
    assertEqual(NS.db.profile.units.focus.fontSize, 19)
  end)
end)

test("a copied unit does not track later player changes", function()
  withUnits(function()
    NS.db.profile.units.player.barWidth = 275
    NS.db.profile.units.focus.mirror = true
    NS.Units.CopyFromPlayer("focus")
    NS.db.profile.units.player.barWidth = 400
    assertEqual(NS.Units.Get("focus", "barWidth"), 275, "copy is a snapshot, not a link")
  end)
end)

test("CopyFromPlayer deep-copies color tables rather than sharing them", function()
  withUnits(function()
    NS.Units.CopyFromPlayer("target")
    NS.db.profile.units.target.barColor.r = 0.11
    assertTrue(NS.db.profile.units.player.barColor.r ~= 0.11,
      "a shared table would let one unit's color picker repaint another bar")
  end)
end)

test("CopyFromPlayer leaves position and enabled alone", function()
  withUnits(function()
    NS.db.profile.units.target.enabled = true
    NS.db.profile.units.target.position = { point = "TOP", relPoint = "TOP", x = 7, y = 8 }
    NS.db.profile.units.player.position = { point = "LEFT", relPoint = "LEFT", x = 0, y = 0 }
    NS.Units.CopyFromPlayer("target")
    assertEqual(NS.db.profile.units.target.enabled, true)
    assertEqual(NS.db.profile.units.target.position.x, 7)
  end)
end)

test("CopyFromPlayer is a no-op for the player itself", function()
  withUnits(function()
    NS.db.profile.units.player.barWidth = 275
    NS.Units.CopyFromPlayer("player")
    assertEqual(NS.db.profile.units.player.barWidth, 275)
  end)
end)

test("CopyFromPlayer writes every key through the settings seam", function()
  -- ABSORBTRACKER-R-02. The cases above assert the VALUES land, and they passed while
  -- CopyFromPlayer assigned `dst[key]` directly, round the seam that fires each row's onChange.
  -- One write per appearance key (#APPEARANCE_KEYS) and the mirror clear, which goes last.
  -- red under: putting the direct `dst[key] = deepcopy(src[key])` writes back in core/Units.lua.
  withUnits(function()
    NS.db.profile.units.focus.mirror = true
    local seen, orig = {}, NS.SetByPath
    NS.SetByPath = function(path, value)
      seen[#seen + 1] = path
      return orig(path, value)
    end
    local ok, err = pcall(NS.Units.CopyFromPlayer, "focus")
    NS.SetByPath = orig
    assertTrue(ok, "CopyFromPlayer raised: " .. tostring(err))
    assertEqual(#seen, #NS.Units.APPEARANCE_KEYS + 1, "one seam write per key, plus the mirror")
    assertEqual(seen[#seen], "units.focus.mirror", "and the mirror clear goes last")
  end)
end)

test("CopyFromPlayer logs one [Set] copy line with its row count, and no per-row line", function()
  -- debug-logging-§10 (standard v2.44.0): a bulk copy through the settings helper is ONE
  -- `[Set] <act> <scope>: N rows` line, and N is the rows the act actually wrote. This FLIPS the
  -- case it replaces, which logged every row: every appearance key's write still goes through the
  -- seam (the case above), but the log names the act, not each row. N counts only the keys whose stored
  -- value the copy changed, so two player keys are moved off the focus unit's first.
  -- red under: CopyFromPlayer writing outside the NS.Bulk bracket, so each row logs `path = value`.
  withUnits(function()
    local player, focus = NS.db.profile.units.player, NS.db.profile.units.focus
    for _, key in ipairs(NS.Units.APPEARANCE_KEYS) do focus[key] = NS.Units.DeepCopy(player[key]) end
    player.barWidth, player.fontSize = 277, 19
    focus.mirror = true
    local before = #NS.DebugLog.buffer
    NS.State.debug = true
    local ok, err = pcall(NS.Units.CopyFromPlayer, "focus")
    NS.State.debug = false
    assertTrue(ok, "CopyFromPlayer raised: " .. tostring(err))
    local sets = {}
    for i = before + 1, #NS.DebugLog.buffer do
      local line = NS.DebugLog.buffer[i]
      if line:find("[Set]", 1, true) then sets[#sets + 1] = line end
    end
    assertEqual(#sets, 1, "exactly one [Set] line: " .. table.concat(sets, " | "))
    -- barWidth, fontSize and the mirror clear: every other key already matched.
    local want = "[Set] copy player\226\134\146focus: 3 rows"
    assertTrue(sets[1]:find(want, 1, true) ~= nil, "want '" .. want .. "', got " .. sets[1])
    assertEqual(NS.db.profile.units.focus.mirror, false, "the copy still unlinked the unit")
  end)
end)

test("IsEnabled reads the per-unit flag and ignores the global hidden toggle", function()
  withUnits(function()
    local savedHidden = NS.db.profile.hidden
    NS.db.profile.hidden = true
    NS.db.profile.units.target.enabled = true
    assertEqual(NS.Units.IsEnabled("target"), true,
      "the global master toggle is composed in ShouldShowBar, not here")
    NS.db.profile.units.target.enabled = false
    assertEqual(NS.Units.IsEnabled("target"), false)
    NS.db.profile.hidden = savedHidden
  end)
end)

-- ATF-02 (the owner's call of 2026-11-23): a new profile shows all three bars, none linked. An
-- existing profile keeps what it had through ladder step v11 (tests/test_profiledefaults.lua).
test("all three bars ship enabled, so a new profile shows them all", function()
  assertEqual(NS.defaults.profile.units.player.enabled, true)
  assertEqual(NS.defaults.profile.units.target.enabled, true)
  assertEqual(NS.defaults.profile.units.focus.enabled, true)
end)

test("target and focus ship unlinked, each with its own look", function()
  assertEqual(NS.defaults.profile.units.target.mirror, false)
  assertEqual(NS.defaults.profile.units.focus.mirror, false)
  assertEqual(NS.defaults.profile.units.player.mirror, nil, "player is the mirror source")
end)

-- ── APPEARANCE_KEYS vs. the schema ────────────────────────────────────────────────

test("every per-unit appearance row is in APPEARANCE_KEYS, and vice versa", function()
  -- The mirror list is hand-maintained, and a per-unit setting added to the schema and the defaults
  -- but NOT to this list is invisibly broken: it renders, it stores, and it is silently left out of
  -- both the mirror resolution and Units.CopyFromPlayer -- so a mirrored target keeps its own value
  -- for that one key while every other key follows the player. Nothing else in the suite would say
  -- so, because the row works perfectly on the player bar where it is usually tested.
  --
  -- Both directions, because the reverse is a bug too: a key listed here with no row behind it is a
  -- key CopyFromPlayer copies out of nothing.
  -- position.x / position.y are the Position block's rows (ATF-03), and relativeTo, point and
  -- relPoint the Attach rows (AT-6): never mirrored, never copied.
  local exempt = { enabled = true, mirror = true, position = true,
                   ["position.x"] = true, ["position.y"] = true, ["position.relativeTo"] = true,
                   ["position.point"] = true, ["position.relPoint"] = true }

  local listed = {}
  for _, key in ipairs(NS.Units.APPEARANCE_KEYS) do
    assertTrue(not listed[key], key .. " is listed twice")
    listed[key] = true
    assertTrue(NS.defaults.profile.units.player[key] ~= nil,
      key .. " is in APPEARANCE_KEYS but has no default")
  end

  local fromSchema = {}
  for _, row in ipairs(NS.Schema) do
    local key = row.path:match("^units%.player%.(.+)$")
    if key and not exempt[key] then
      fromSchema[key] = true
      assertTrue(listed[key],
        key .. " is a per-unit schema row but is not in Units.APPEARANCE_KEYS")
    end
  end
  for key in pairs(listed) do
    assertTrue(fromSchema[key], key .. " is in APPEARANCE_KEYS but has no schema row")
  end
end)
