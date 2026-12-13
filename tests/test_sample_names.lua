local T = _G.AT_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

-- FB2-AT-01 (Ka0sAddonsCommonTasks docs/2026-11-24-FEEDBACK_BATCH, decision D1, LibKa0s#104): every
-- named sample person an addon draws (test mode, the sim, a preview, an unlock stand-in, a sample
-- chat line or toast) comes from LibKa0s-Sim-1.0, its five protagonists (Sim.Sample) or its seeded
-- crowd (Sim.SampleCrowd), never from a list or literal the addon keeps. Absorb Tracker draws no
-- named person today (its bars show shield values and its strips the unit's label), so this guard
-- holds it there: no "Sample..." or "Mock..." name literal lives outside tests/, libs/ and the frozen
-- bundles.

local FROZEN = { "docs/audits/", "docs/reviews/", "docs/automated-tests/", "docs/perf-analysis/",
                 "docs/revendor/", "docs/superpowers/" }
local SKIP = { "libs/", "tests/", "media/" }
local TEXT = { lua = true, toc = true, xml = true, md = true, txt = true }
-- English words the two prefixes start, which are not names.
local WORDS = { Sampled = true, Sampler = true, Samplers = true, Sampling = true, Mockup = true,
                Mockups = true, Mocked = true, Mocking = true }

--- The repo's tracked files (git), else every file under the root.
local function files()
  local out = {}
  local function collect(cmd)
    local p = io.popen and io.popen(cmd)
    if not p then return end
    for line in p:lines() do
      local path = line:gsub("[\r\n]+$", ""):gsub("^%./", "")
      if path ~= "" then out[#out + 1] = path end
    end
    p:close()
  end
  collect("git ls-files 2>/dev/null")
  if #out == 0 then collect("find . -type f -not -path './.git/*' 2>/dev/null") end
  return out
end

local function startsWithAny(path, list)
  for _, prefix in ipairs(list) do
    if path:sub(1, #prefix) == prefix then return true end
  end
  return false
end

--- The paths this guard reads.
local function scanned()
  local out = {}
  for _, path in ipairs(files()) do
    local ext = path:match("%.(%w+)$")
    if ext and TEXT[ext:lower()] and not startsWithAny(path, SKIP) and not startsWithAny(path, FROZEN) then
      out[#out + 1] = path
    end
  end
  return out
end

--- Each sample-name literal in `body`, as "line: word".
local function hits(body)
  local out, n = {}, 0
  for line in (body .. "\n"):gmatch("([^\n]*)\n") do
    n = n + 1
    for _, prefix in ipairs({ "Sample", "Mock" }) do
      for word in line:gmatch("%f[%w]" .. prefix .. "%l%l+%f[%W]") do
        if not WORDS[word] then out[#out + 1] = n .. ": " .. word end
      end
    end
  end
  return out
end

test("sample names: the guard reads the addon's own source and docs", function()
  local seen = {}
  for _, path in ipairs(scanned()) do seen[path] = true end
  assertTrue(seen["modules/Sim.lua"], "the sim's source is read")
  assertTrue(seen["core/Data.lua"], "the preview stand-in's source is read")
  assertTrue(seen["docs/smoke-tests.md"], "the living docs are read")
  assertTrue(not seen["libs/LibKa0s/Sim.lua"], "the library's own data is not")
end)

test("sample names: the guard flags a planted name and passes words and the prefixes alone", function()
  assertEqual(#hits('local who = "Samplehunter-Samplerealm"'), 2)
  assertEqual(#hits("pet = 'Mockfang'"), 1)
  assertEqual(#hits("Sampled once, a Mockup, Samples and Mock data"), 0)
end)

test("sample names: no sample-name literal outside tests/, libs/ and the frozen bundles", function()
  local bad = {}
  for _, path in ipairs(scanned()) do
    local f = io.open(path, "r")
    if f then
      local body = f:read("*a")
      f:close()
      for _, h in ipairs(hits(body)) do bad[#bad + 1] = path .. ":" .. h end
    end
  end
  assertEqual(#bad, 0, "take named sample people from LibKa0s-Sim-1.0 (Sample, SampleCrowd): "
    .. table.concat(bad, ", "))
end)

-- LibKa0s#138 (v1.132.0, kit revision 75): test and sim modes stage screenshots, so neither may put
-- the player's real name or realm on screen. Absorb Tracker never reads one (no UnitName("player"),
-- UnitFullName, GetRealmName or CharacterKey outside libs/), and its strips name the unit's kind
-- (Player, Target, Focus), so there is no stand-in to draw. This case holds it there: the unlocked
-- preview and a whole simulated fight run under the kit's sentinel identity, and no string the bars,
-- their strips or the chat were handed carries it. Library-drawn text (the step window, the perf
-- context line) is the library's own to guard.
-- red under: any test- or sim-mode label that draws the player's name or realm.
test("sample names: the unlocked preview and the sim draw no real name or realm (LibKa0s#138)", function()
  local NS, M = T.NS, T.mocks
  local savedLocked = NS.GetSetting("locked")
  local function drain()
    for _ = 1, 60 do
      M.__now = M.__now + 3
      if M.__fireTimers() == 0 then return end
    end
  end
  -- The check sees these frames: a name planted on a bar built before the guard is a leak.
  local probe = T.guardRealName(M, { chat = false })
  local fs = NS.bars.player.valueText
  local was = fs.GetText and fs:GetText()
  probe:watch(fs)
  fs:SetText((M.UnitName("player")))
  local planted = #probe:leaks()
  probe:restore()
  fs:SetText(was or "")
  assertEqual(planted, 1, "a planted real name on a bar is caught")

  T.assertNoRealName(M, function(guard)
    for _, unit in ipairs(NS.Units.LIST) do
      local bar = NS.bars[unit]
      guard:watch(bar)
      if bar.valueText then guard:watch(bar.valueText) end
      if bar.handle then guard:watch(bar.handle) end
      if bar.simStrip then guard:watch(bar.simStrip) end
    end
    NS.SetByPath("locked", false)
    NS.SetByPath("locked", true)
    -- The mock fires every queued timer whatever its delay, so the session's 6 h hold expiry is
    -- dropped at the start, as tests/test_sim.lua does, to let the steps play out.
    local addon = NS.addon
    local real = addon.ScheduleTimer
    addon.ScheduleTimer = function(self, fn, delay, ...)
      if delay and delay >= 3600 then return {} end
      return real(self, fn, delay, ...)
    end
    local ok, err = pcall(NS.Slash.OnSlash, NS.Slash, "sim start fight")
    addon.ScheduleTimer = real
    assertTrue(ok, tostring(err))
    drain()
    NS.Slash:OnSlash("sim stop")
  end)
  if NS.Sim:IsActive() then NS.Sim:Stop("stop") end
  NS.ClearPreview()
  drain()
  NS.SetByPath("locked", savedLocked)
end)
