local T = _G.AT_TEST
local NS = T.NS
local test, assertEqual, assertTrue, assertFalse =
  T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- ── RunMigrations: the schema-migration seam (Ka0s standard toc-file-§2/savedvariables-§1) ─────────────
-- The current schema version is 7, so a full migration run leaves the DB stamped at 7.
test("RunMigrations migrates a fresh DB to the current version (7)", function()
  NS.db.global.schemaVersion = nil
  NS:RunMigrations()
  assertEqual(NS.db.global.schemaVersion, 11)
end)

-- The account-wide DEFAULT is what decides whether the ladder is reachable at all. AceDB-3.0's
-- copyDefaults fills db.global from NS.defaults.global BEFORE RunMigrations reads it, so a default
-- of 4 stamped every freshly-materialized global as already-migrated and made `g.schemaVersion <
-- step.to` false for every step — the whole ladder dead, including for a DB whose global was wiped
-- while its profiles still held pre-v4 data. So the global here is materialized the way AceDB does
-- it — copyDefaults out of the SHIPPED defaults, never a hand-set stamp — and what is asserted is
-- that the ladder reached the profile. The nil'd-stamp case above passes either way, which is why
-- it never caught this. The default's literal VALUE is deliberately not asserted: omitting the key
-- entirely would also reach every step (RunMigrations reads an absent stamp as 0); the value itself
-- is pinned by the savedvariables-§1 test below, which requires the declared 0.
test("a freshly-materialized global runs the ladder, because its default is pre-ladder", function()
  local savedDB = NS.db
  local profile = { updateInterval = 1.0, hidden = true, showOnlyInCombat = true,
                    schemaVersion = 3 }
  local fresh = {}
  for k, v in pairs(NS.defaults.global) do fresh[k] = v end   -- what copyDefaults leaves behind
  NS.db = {
    profile = profile,
    global  = fresh,
    sv      = { profiles = { Default = profile } },
  }
  local ok, err = pcall(NS.RunMigrations, NS)
  NS.db = savedDB
  if not ok then error(err) end

  assertEqual(fresh.schemaVersion, 11, "the ladder must run all the way to the current version")
  assertEqual(profile.updateInterval, nil, "v2 actually applied, not just the stamp")
  assertEqual(profile.hidden, nil, "v4 actually applied, not just the stamp")
  assertEqual(profile.showOnlyInCombat, nil, "v5 actually applied, not just the stamp")
  assertEqual(profile.visibility, "inCombat", "v5 carried the old TRUE across, not the default")
end)

test("RunMigrations leaves an already-current (v7) DB unchanged", function()
  NS.db.global.schemaVersion = 7
  NS:RunMigrations()
  assertEqual(NS.db.global.schemaVersion, 11)
end)

test("RunMigrations is idempotent across repeated runs", function()
  NS.db.global.schemaVersion = nil
  NS:RunMigrations(); NS:RunMigrations(); NS:RunMigrations()
  assertEqual(NS.db.global.schemaVersion, 11)
end)

test("RunMigrations v2 retires the legacy updateInterval profile key", function()
  NS.db.global.schemaVersion = 1
  NS.db.profile.updateInterval = 1.0
  NS:RunMigrations()
  assertEqual(NS.db.profile.updateInterval, nil)
  assertEqual(NS.db.global.schemaVersion, 11)
end)

-- savedvariables-§1 (v2.65.0): the account-wide default is 0, never a later floor. AceDB's
-- removeDefaults strips a stored value equal to its default, and AceDB backfills a declared
-- default onto a legacy account that stored no stamp; 0 has neither problem.
test("the account-wide schemaVersion default is 0 (savedvariables-\194\1671)", function()
  assertEqual(NS.defaults.global.schemaVersion, 0)
end)

test("NS.SCHEMA_VERSION is the highest ladder step's `to`", function()
  local steps = NS.__migrationSteps
  assertTrue(type(steps) == "table", "NS.__migrationSteps is the suite seam onto the ladder")
  assertEqual(NS.SCHEMA_VERSION, steps[#steps].to)
  assertEqual(NS.SCHEMA_VERSION, 11)
end)

-- The v2 step is PROFILE-scoped (it clears a profile key), so the account-wide stamp alone cannot
-- gate it: before this, only the profile active at the first post-upgrade login lost the dead key,
-- and every other stored profile carried it forever.
test("v2 clears updateInterval from every stored profile, not only the active one", function()
  local savedDB = NS.db
  local default = { updateInterval = 0.1, schemaVersion = 3 }
  local raid    = { updateInterval = 0.2, schemaVersion = 3 }
  NS.db = {
    profile = default,
    global  = { schemaVersion = 1 },
    sv      = { profiles = { Default = default, Raid = raid } },
  }
  local ok, err = pcall(NS.RunMigrations, NS)
  NS.db = savedDB
  if not ok then error(err) end
  assertEqual(default.updateInterval, nil, "the active profile")
  assertEqual(raid.updateInterval, nil, "an inactive stored profile")
end)

-- The runner owns the stamp and advances it only past a step that RETURNED. A step that raises
-- leaves the stamp where it was, stops the ladder, and tells the player once.
-- red under: stamping before apply, or no pcall around apply.
test("a step that raises leaves the stamp unmoved and says so once in chat", function()
  local savedDB = NS.db
  local steps = assert(NS.__migrationSteps, "NS.__migrationSteps is missing")
  local target = assert(NS.SCHEMA_VERSION, "NS.SCHEMA_VERSION is missing")
  steps[#steps + 1] = { to = target + 1, apply = function() error("boom") end }
  NS.db = { profile = { schemaVersion = 3 }, global = { schemaVersion = target } }
  T.mocks.__resetPrinted()
  local ok, err = pcall(NS.RunMigrations, NS)
  local stamp = NS.db.global.schemaVersion
  local printed = T.mocks.__printed()
  steps[#steps] = nil
  NS.db = savedDB
  assertTrue(ok, "RunMigrations must not raise: " .. tostring(err))
  assertEqual(stamp, target, "the stamp stays at the last completed step")
  assertEqual(#printed, 1, "one chat line: " .. table.concat(printed, " / "))
  -- The whole line, byte for byte: AT-08 moved it from a hand-joined string to the printer's
  -- format seam, and the player must not see the difference.
  assertEqual(printed[1], NS.PREFIX .. " Settings upgrade stopped at v" .. target .. " -> v"
    .. (target + 1) .. "; it will retry on next login", "the line names the stop")
end)

-- The pre-ladder sweep (the v3 lift over every profile, then the two backfills) runs before the
-- ladder and used to run outside any pcall, so one malformed stored profile raised out of
-- OnInitialize. It now takes the ladder's shape: the raise is caught, the stamp stays, the ladder
-- does not run, and one chat line says the upgrade stopped and will retry (ABT-20). The line does
-- not claim the settings were left alone: profiles earlier in the sweep may already be changed.
-- red under: no pcall around migrateAllProfiles / the backfills, or a ladder that runs after a
-- failed sweep and moves the stamp.
local function runMalformed(bad)
  local savedDB = NS.db
  local good = { schemaVersion = 3 }
  NS.db = {
    profile = good,
    global  = { schemaVersion = 2 },
    sv      = { profiles = { Default = good, Broken = bad } },
  }
  T.mocks.__resetPrinted()
  local ok, err = pcall(NS.RunMigrations, NS)
  local stamp = NS.db.global.schemaVersion
  local printed = T.mocks.__printed()
  NS.db = savedDB
  return ok, err, stamp, printed
end

test("a malformed profile in the pre-ladder sweep stops the upgrade with one line, stamp unmoved", function()
  for label, bad in pairs({
    ["units as a string"]         = { schemaVersion = 1, units = "broken", barWidth = 200 },
    ["schemaVersion as a string"] = { schemaVersion = "2" },
  }) do
    local ok, err, stamp, printed = runMalformed(bad)
    assertTrue(ok, label .. ": RunMigrations must not raise: " .. tostring(err))
    assertEqual(stamp, 2, label .. ": the stamp is not advanced")
    assertEqual(#printed, 1, label .. ": one chat line: " .. table.concat(printed, " / "))
    assertEqual(printed[1], NS.PREFIX .. " Settings upgrade stopped at v2; it will retry on next login",
      label .. ": the line names the stop")
  end
end)

test("RunMigrations backfills throttleWindow from flatDefaults", function()
  NS.db.profile.throttleWindow = nil
  NS:RunMigrations()
  assertEqual(NS.db.profile.throttleWindow, NS.flatDefaults.throttleWindow)
end)

-- barWidth moved under profile.units.player in the v3 migration, so the scalar backfill is
-- exercised on that per-unit key rather than on the (now appearance-less) flat root.
test("RunMigrations backfills a missing scalar per-unit key from the defaults", function()
  NS.db.profile.units.player.barWidth = nil
  NS:RunMigrations()
  assertEqual(NS.db.profile.units.player.barWidth, NS.defaults.profile.units.player.barWidth)
end)

-- barColor moved under profile.units.player in the v3 migration (defaults/Profile.lua), so the
-- backfill deep-copy for a per-unit table is exercised here rather than on the flat root.
test("RunMigrations deep-copies per-unit table defaults (no shared reference to defaults)", function()
  NS.db.profile.units.player.barColor = nil
  NS:RunMigrations()
  local d = NS.defaults.profile.units.player
  assertTrue(NS.db.profile.units.player.barColor ~= d.barColor,
    "backfilled color table must be a copy, not the defaults reference")
  assertEqual(NS.db.profile.units.player.barColor.r, d.barColor.r)
end)

test("RunMigrations does not overwrite an existing user value", function()
  NS.db.profile.units.player.barWidth = 321
  NS:RunMigrations()
  assertEqual(NS.db.profile.units.player.barWidth, 321)
  NS.db.profile.units.player.barWidth = NS.defaults.profile.units.player.barWidth  -- restore
end)

test("RunMigrations is a safe no-op when the DB is absent", function()
  local saved = NS.db
  NS.db = nil
  NS:RunMigrations()   -- must not error with no db.global to touch
  NS.db = saved
end)

test("RunMigrations logs [Migrate] only when a version bump happens", function()
  NS.State.debug = true
  NS.db.global.schemaVersion = 1               -- force a v1->v2 migration
  local before = #NS.DebugLog.buffer
  NS:RunMigrations()
  local afterMigrate = #NS.DebugLog.buffer
  assertTrue(afterMigrate > before, "a [Migrate] line is logged when migrating")
  assertTrue(NS.DebugLog.buffer[afterMigrate]:find("[Migrate]", 1, true) ~= nil, "tag is Migrate")
  -- Idempotent: running again at v2 logs nothing new.
  NS:RunMigrations()
  assertEqual(#NS.DebugLog.buffer, afterMigrate)
  NS.State.debug = false
end)

-- Characterization: the ORDER of the [Migrate] lines across a full v1 -> v7 upgrade, not just
-- their presence. A step's own message must precede its own "vX -> vY" stamp, and the ladder must
-- climb one version at a time -- so the v4 `hidden` sweep is reported before "v3 -> v4", never
-- after it and never folded into a single v1 -> v7 jump. v2 reports its own profile count, like
-- v4 and v5, since it became a sweep over every stored profile.
test("RunMigrations emits the [Migrate] lines for a v1->v8 upgrade in order", function()
  local savedSV, savedDB, savedDebug = _G.AbsorbTrackerDB, NS.db, NS.State.debug
  -- `showOnlyInCombat` is seeded TRUE so the v5 step has real work to report, the same way
  -- `hidden` seeds v4's. A fixture with nothing for a step to do reports nothing and the step's
  -- position in the order goes unpinned.
  _G.AbsorbTrackerDB = {
    profiles = { Default = { updateInterval = 1.0, hidden = true, showOnlyInCombat = true } },
    global   = { schemaVersion = 1 },
  }
  NS.State.debug = true
  local before = #NS.DebugLog.buffer
  NS:InitDB()
  local lines = {}
  for i = before + 1, #NS.DebugLog.buffer do
    lines[#lines + 1] = NS.DebugLog.buffer[i]
  end
  NS.db, _G.AbsorbTrackerDB, NS.State.debug = savedDB, savedSV, savedDebug

  local expected = {
    "cleared `updateInterval` from 1 profile(s)",
    "v1 \226\134\146 v2",
    "v2 \226\134\146 v3",
    "dropped `hidden` from 1 profile(s)",
    "v3 \226\134\146 v4",
    "mapped `showOnlyInCombat` onto `visibility` on 1 profile(s)",
    "v4 \226\134\146 v5",
    "v5 \226\134\146 v6",
    "v6 \226\134\146 v7",
    "put the bars' colors on the skin on 1 profile(s)",
    "v7 \226\134\146 v8",
    "v8 \226\134\146 v9",
    "v9 \226\134\146 v10",
    "kept target and focus off and linked on 1 profile(s)",
    "v10 \226\134\146 v11",
  }
  local logged = table.concat(lines, "\n")
  assertEqual(#lines, #expected, "exactly fifteen [Migrate] lines: " .. logged)
  for i, want in ipairs(expected) do
    assertTrue(lines[i]:find(want, 1, true) ~= nil,
      ("line %d must be %q, got %q"):format(i, want, lines[i]))
  end
end)

test("InitDB produced a profile carrying every default key", function()
  for k in pairs(NS.flatDefaults) do
    -- `position` defaults to nil, so it is legitimately absent.
    if k ~= "position" then
      assertTrue(NS.db.profile[k] ~= nil, "profile missing default key: " .. k)
    end
  end
end)

test("v3 migration lifts flat appearance keys onto the player unit", function()
  local profile = { barWidth = 275, fontSize = 17, position = { point = "TOP", relPoint = "TOP", x = 1, y = 2 } }
  local savedDB = NS.db
  NS.db = { profile = profile, global = { schemaVersion = 2 } }
  NS:RunMigrations()
  NS.db = savedDB
  assertEqual(profile.units.player.barWidth, 275)
  assertEqual(profile.units.player.fontSize, 17)
  assertEqual(profile.units.player.position.x, 1)
  assertEqual(profile.barWidth, nil, "the flat original must be cleared, not duplicated")
  assertEqual(profile.position, nil)
end)

test("v3 migration seeds target and focus disabled and mirrored", function()
  local profile = { barWidth = 275 }
  local savedDB = NS.db
  NS.db = { profile = profile, global = { schemaVersion = 2 } }
  NS:RunMigrations()
  NS.db = savedDB
  assertEqual(profile.units.target.enabled, false)
  assertEqual(profile.units.target.mirror, true)
  assertEqual(profile.units.focus.enabled, false)
  assertEqual(profile.units.focus.mirror, true)
end)

test("v3 migration leaves the remaining global keys flat", function()
  local profile = { locked = true, showOnlyInCombat = true, throttleWindow = 0.25 }
  local savedDB = NS.db
  NS.db = { profile = profile, global = { schemaVersion = 2 } }
  NS:RunMigrations()
  NS.db = savedDB
  assertEqual(profile.locked, true)
  assertEqual(profile.throttleWindow, 0.25)
  assertEqual(profile.units.player.locked, nil, "globals must not be duplicated per unit")
end)

-- v4 drops the `hidden` master toggle: the per-unit `enabled` flags are the only visibility
-- switch now, so a surviving `hidden = true` would suppress every bar with no UI left to clear it.
test("v4 drops the dead `hidden` key from every profile, not just the active one", function()
  local active = { hidden = true, schemaVersion = 3 }
  local raid   = { hidden = true, schemaVersion = 3 }
  local savedDB = NS.db
  NS.db = {
    profile = active,
    global  = { schemaVersion = 3 },
    sv      = { profiles = { Default = active, Raid = raid } },
  }
  NS:RunMigrations()
  local version = NS.db.global.schemaVersion
  NS.db = savedDB

  assertEqual(active.hidden, nil, "the active profile's dead key is dropped")
  assertEqual(raid.hidden, nil, "and so is an inactive profile's -- it would return on a switch")
  assertEqual(version, 11)
end)

-- v5 is the same shape as v4 and gets the same every-profile case, because it is the same failure:
-- a `showOnlyInCombat` left on an inactive profile is a combat gate that silently reverts to Always
-- the day its owner switches to it. The MAP is what makes v5 different from v4's plain sweep --
-- the old value has to survive, not just the key disappear.
-- red under: a step that walks only NS.db.profile, or one that drops the key without writing
-- `visibility` first (the backfill's "always" would then stand).
test("v5 maps showOnlyInCombat onto visibility on every profile, not just the active one",
  function()
  local active = { showOnlyInCombat = true,  schemaVersion = 3 }
  local raid   = { showOnlyInCombat = false, schemaVersion = 3 }
  local savedDB = NS.db
  NS.db = {
    profile = active,
    global  = { schemaVersion = 4 },
    sv      = { profiles = { Default = active, Raid = raid } },
  }
  NS:RunMigrations()
  local version = NS.db.global.schemaVersion
  NS.db = savedDB

  assertEqual(active.visibility, "inCombat", "an old TRUE reads back as inCombat")
  assertEqual(raid.visibility, "always", "an old FALSE reads back as always")
  assertEqual(active.showOnlyInCombat, nil, "the boolean is gone, not left beside its replacement")
  assertEqual(raid.showOnlyInCombat, nil)
  assertEqual(version, 11)
end)

test("v5 leaves a profile that never had the boolean on the shipped default", function()
  -- A fresh install, and the case that catches a migration writing "inCombat" for a nil. The
  -- backfill seeds `visibility` from the defaults before the ladder runs, and v5 must leave that
  -- alone rather than reading a nil boolean as false and re-writing it.
  local profile = {}
  local savedDB = NS.db
  NS.db = { profile = profile, global = { schemaVersion = 4 } }
  NS:RunMigrations()
  NS.db = savedDB
  assertEqual(profile.visibility, NS.defaults.profile.visibility)
  assertEqual(profile.showOnlyInCombat, nil, "the key is gone from defaults, so nothing backfills it")
end)

test("v4 does not resurrect `hidden` via the defaults backfill", function()
  local profile = {}
  local savedDB = NS.db
  NS.db = { profile = profile, global = { schemaVersion = 1 } }
  NS:RunMigrations()
  NS.db = savedDB
  assertEqual(profile.hidden, nil, "`hidden` is gone from defaults, so nothing can backfill it")
end)

test("v3 migration is idempotent", function()
  local profile = { barWidth = 275 }
  local savedDB = NS.db
  NS.db = { profile = profile, global = { schemaVersion = 2 } }
  NS:RunMigrations()
  profile.units.player.barWidth = 400
  NS:RunMigrations()
  NS.db = savedDB
  assertEqual(profile.units.player.barWidth, 400, "a second run must not re-lift or reset")
  assertEqual(profile.barWidth, nil, "a second run must not resurrect the flat key")
end)

test("v3 migration does not share nested tables between units", function()
  local profile = {}
  local savedDB = NS.db
  NS.db = { profile = profile, global = { schemaVersion = 2 } }
  NS:RunMigrations()
  NS.db = savedDB
  profile.units.target.barColor.r = 0.11
  assertTrue(profile.units.player.barColor.r ~= 0.11)
  assertTrue(profile.units.focus.barColor.r ~= 0.11)
end)

test("the schema version lands on 8", function()
  local savedDB = NS.db
  NS.db = { profile = {}, global = { schemaVersion = 1 } }
  NS:RunMigrations()
  local v = NS.db.global.schemaVersion
  NS.db = savedDB
  assertEqual(v, 11)
end)

-- ── Regression coverage: the v3 lift must fire under REAL AceDB, not just a bespoke table ──
-- The tests above build `NS.db` as a bare `{ profile = plainTable, global = {...} }`, which
-- never triggers AceDB's own copyDefaults and so could not have caught the bug where reading
-- `NS.db.profile` under the real library silently pre-populates `profile.units` from the NEW
-- defaults before the migration's guard ever ran. These two drive the actual production path —
-- NS:InitDB() -> AceDB:New() (tests/wow_mock.lua's mock, which now merges defaults into
-- pre-existing saved data the way real copyDefaults does) -> NS:RunMigrations() — against a
-- seeded SavedVariables global.
test("real AceDB init: a legacy flat profile is lifted onto the player unit, not overwritten by fresh defaults", function()
  local savedSV, savedDB = _G.AbsorbTrackerDB, NS.db
  _G.AbsorbTrackerDB = {
    profiles = {
      Default = {
        barWidth = 275,
        fontSize = 17,
        borderColor = { r = 0.9, g = 0.1, b = 0.1, a = 1.0 },
        position = { point = "TOP", relPoint = "TOP", x = 1, y = 2 },
      },
    },
    global = { schemaVersion = 2 },
  }
  NS:InitDB()
  local profile = NS.db.profile
  assertEqual(profile.units.player.barWidth, 275,
    "the user's saved barWidth must survive the upgrade, not revert to the factory default")
  assertEqual(profile.units.player.fontSize, 17)
  assertEqual(profile.units.player.borderColor.r, 0.9)
  assertEqual(profile.units.player.position.x, 1)
  assertEqual(profile.barWidth, nil, "the flat original must be cleared, not duplicated")
  assertEqual(profile.position, nil)
  assertEqual(NS.db.global.schemaVersion, 11)
  NS.db, _G.AbsorbTrackerDB = savedDB, savedSV
end)

test("real AceDB init: a fresh install (no saved data) converges on factory defaults at v11", function()
  local savedSV, savedDB = _G.AbsorbTrackerDB, NS.db
  _G.AbsorbTrackerDB = nil
  NS:InitDB()
  local profile = NS.db.profile
  assertEqual(profile.units.player.barWidth, NS.defaults.profile.units.player.barWidth)
  assertEqual(profile.units.player.enabled, true)
  -- A new profile shows all three bars, unlinked (ATF-02).
  assertEqual(profile.units.target.enabled, true)
  assertEqual(profile.units.target.mirror, false)
  assertEqual(profile.barWidth, nil, "a fresh install has no flat key to lift in the first place")
  assertEqual(NS.db.global.schemaVersion, 11)
  NS.db, _G.AbsorbTrackerDB = savedDB, savedSV
end)

-- ── Per-profile v3 lift: every profile, not just the active one ───────────────────
-- The account-wide `db.global.schemaVersion` cannot gate a PER-PROFILE mutation. A user on
-- "Default" with a second pre-v3 "Raid" profile used to migrate Default, flip the account-wide
-- stamp to 3, and strand Raid's flat barWidth / barColor / position forever — no later login
-- re-ran the lift, so their raid layout silently reverted to factory defaults.

test("InitDB lifts EVERY saved profile, not only the active one", function()
  local savedSV, savedDB = _G.AbsorbTrackerDB, NS.db
  _G.AbsorbTrackerDB = {
    profiles = {
      Default = { barWidth = 275 },
      Raid    = { barWidth = 411, position = { point = "TOP", relPoint = "TOP", x = 3, y = 4 } },
    },
    global = { schemaVersion = 2 },
  }
  NS:InitDB()
  local raid = _G.AbsorbTrackerDB.profiles.Raid
  assertEqual(NS.db.profile.units.player.barWidth, 275, "the active profile is lifted")
  assertEqual(raid.units.player.barWidth, 411,
    "an inactive pre-v3 profile must be lifted too, or its layout is unreachable forever")
  assertEqual(raid.units.player.position.x, 3, "including its saved position")
  assertEqual(raid.barWidth, nil, "the inactive profile's flat original must be cleared")
  assertEqual(raid.schemaVersion, 3, "and it carries its own stamp afterwards")
  NS.db, _G.AbsorbTrackerDB = savedDB, savedSV
end)

test("a profile that appears AFTER the upgrade is lifted when it becomes active", function()
  -- Copied in from another character, or restored from a backup SavedVariables file: it never
  -- passed through InitDB's sweep, and the account-wide stamp already reads 3.
  local savedSV, savedDB = _G.AbsorbTrackerDB, NS.db
  _G.AbsorbTrackerDB = { profiles = { Default = {} }, global = { schemaVersion = 3 } }
  NS:InitDB()
  NS.db.sv.profiles.Restored = { barWidth = 333, fontSize = 19 }
  NS.db:SetProfile("Restored")   -- fires OnProfileChanged, which re-runs the per-profile lift
  local p = NS.db.profile
  assertEqual(p.units.player.barWidth, 333,
    "a restored pre-v3 profile must still be lifted on activation")
  assertEqual(p.units.player.fontSize, 19)
  assertEqual(p.barWidth, nil, "and its flat originals cleared")
  assertEqual(p.schemaVersion, 3, "and stamped so it is never lifted twice")
  NS.db, _G.AbsorbTrackerDB = savedDB, savedSV
  T.mocks.__fireTimers()   -- OnProfileChanged published REPAINT; drain so `pending` resets
end)

test("the InitDB sweep and the profile-change lift compose without double-applying", function()
  local savedSV, savedDB = _G.AbsorbTrackerDB, NS.db
  _G.AbsorbTrackerDB = {
    profiles = { Default = { barWidth = 275 } },
    global   = { schemaVersion = 2 },
  }
  NS:InitDB()                                  -- mechanism (a): the sweep lifts Default
  assertEqual(NS.db.profile.units.player.barWidth, 275)
  NS.db.profile.units.player.barWidth = 500    -- the user then edits the migrated value
  NS.db.profile.barWidth = 999                 -- and a stale flat key is planted at the root
  NS.OnProfileChanged()                        -- mechanism (b) fires on the same profile
  assertEqual(NS.db.profile.units.player.barWidth, 500,
    "a second lift must not re-run and clobber the already-migrated value")
  assertEqual(NS.db.profile.barWidth, 999,
    "nor touch the profile root at all once the profile carries its own stamp")
  assertFalse(NS.MigrateProfileToV3(NS.db.profile),
    "the per-profile stamp \226\128\148 not the account-wide one \226\128\148 is the authority")
  NS.db, _G.AbsorbTrackerDB = savedDB, savedSV
  T.mocks.__fireTimers()   -- ditto
end)

test("the per-profile stamp defaults to 1 so copyDefaults cannot mark a pre-v3 profile migrated",
  function()
  -- Load-bearing: AceDB fills every absent key from the defaults BEFORE RunMigrations reads the
  -- profile. A default of 3 here would stamp every upgrading profile as already-migrated on first
  -- touch and make the whole gate dead code.
  assertEqual(NS.defaults.profile.schemaVersion, 1)
end)

test("a fresh install logs no [Migrate] lift line -- nothing was actually lifted", function()
  -- The per-profile stamp defaults to 1, so a factory-fresh profile passes the gate and gets
  -- stamped -- but it has no flat keys to move. Reporting that as a migration made a brand-new
  -- install log "lifted 1 profile(s) to v3" for work that never happened, contradicting
  -- docs/profiles.md's claim that the line appears only when the bump actually happens.
  local savedSV, savedDB, savedDebug = _G.AbsorbTrackerDB, NS.db, NS.State.debug
  _G.AbsorbTrackerDB = nil
  NS.State.debug = true
  local before = #NS.DebugLog.buffer
  NS:InitDB()
  local logged = table.concat(NS.DebugLog.buffer, "\n", before + 1, #NS.DebugLog.buffer)
  NS.db, _G.AbsorbTrackerDB, NS.State.debug = savedDB, savedSV, savedDebug
  assertTrue(logged:find("lifted", 1, true) == nil,
    "a fresh install lifted nothing and must say nothing: " .. logged)
end)

test("a real upgrade still logs the lift, with an accurate count", function()
  local savedSV, savedDB, savedDebug = _G.AbsorbTrackerDB, NS.db, NS.State.debug
  _G.AbsorbTrackerDB = {
    profiles = { Default = { barWidth = 275 }, Raid = { fontSize = 19 }, Fresh = {} },
    global   = { schemaVersion = 2 },
  }
  NS.State.debug = true
  local before = #NS.DebugLog.buffer
  NS:InitDB()
  local logged = table.concat(NS.DebugLog.buffer, "\n", before + 1, #NS.DebugLog.buffer)
  NS.db, _G.AbsorbTrackerDB, NS.State.debug = savedDB, savedSV, savedDebug
  assertTrue(logged:find("lifted 2 profile(s) to v3", 1, true) ~= nil,
    "two profiles carried flat keys; the third was empty and must not be counted: " .. logged)
end)

-- ── A profile adopt publishes each bar pass once (review F-010) ──────────────────────────────
--
-- core/AbsorbTracker.lua's adoptProfile re-reads the new profile's `enabled` into the latch and
-- then publishes the bar passes. On an off-to-on switch the latch's StandUp (core/Lifecycle.lua)
-- has already published POSITION, APPEARANCE and REPAINT, so adoptProfile publishing them again
-- ran every three-bar appearance pass twice. Counted at the send, through a wrapper on the shared
-- publish target, so a StandUp publish and an adoptProfile publish both show.

--- Run `fn` and answer how many times it SENT `msg` on NS.bus, and how many times the Display
--- module's APPEARANCE consumer actually ran (the deliveries that reached a subscriber).
local function countAppearance(fn)
  local sends, delivered = 0, 0
  local realSend, realUpdate = NS.bus.SendMessage, NS.UpdateBarAppearance
  NS.bus.SendMessage = function(self, msg, ...)
    if msg == NS.MSG.APPEARANCE then sends = sends + 1 end
    return realSend(self, msg, ...)
  end
  NS.UpdateBarAppearance = function() delivered = delivered + 1 end
  local ok, err = pcall(fn)
  NS.bus.SendMessage, NS.UpdateBarAppearance = realSend, realUpdate
  if not ok then error(err, 0) end
  return sends, delivered
end

--- Put the suite's DB back on Default with the addon enabled and the two scratch profiles gone.
local function dropScratchProfiles()
  NS.db:SetProfile("Default")
  NS.SetByPath("enabled", true)
  NS.db.sv.profiles.ATAdoptOff, NS.db.sv.profiles.ATAdoptOn = nil, nil
  T.mocks.__fireTimers()
end

test("profile adopt: a same-state switch publishes APPEARANCE once", function()
  assertFalse(NS.lifecycle:IsDown(), "precondition: the addon is up on Default")
  local sends = countAppearance(function() NS.db:SetProfile("ATAdoptOn") end)
  assertFalse(NS.lifecycle:IsDown(), "a profile with the default `enabled` keeps the addon up")
  dropScratchProfiles()
  assertEqual(sends, 1, "both profiles enabled: no stand-up, one appearance pass")
end)

test("profile adopt: an off-to-on switch publishes APPEARANCE once, not twice", function()
  -- red under: restoring the unconditional POSITION/APPEARANCE/REPAINT publishes in adoptProfile.
  NS.db.sv.profiles.ATAdoptOff = { enabled = false }
  NS.db:SetProfile("ATAdoptOff")
  assertTrue(NS.lifecycle:IsDown(), "precondition: the stored `enabled = false` stood it down")
  local sends = countAppearance(function() NS.db:SetProfile("ATAdoptOn") end)
  local up = not NS.lifecycle:IsDown()
  dropScratchProfiles()
  assertTrue(up, "the default-enabled profile stood the addon up")
  assertEqual(sends, 1, "StandUp's appearance pass is the only one")
end)

test("profile adopt: an on-to-off switch stands down and delivers nothing", function()
  NS.db.sv.profiles.ATAdoptOff = { enabled = false }
  local _, delivered = countAppearance(function() NS.db:SetProfile("ATAdoptOff") end)
  local down = NS.lifecycle:IsDown()
  dropScratchProfiles()
  assertTrue(down, "the stored `enabled = false` left the latch down")
  assertEqual(delivered, 0, "no appearance pass reaches a stood-down addon")
  assertFalse(NS.lifecycle:IsDown(), "cleanup put the addon back up")
end)

-- R3-FRIZ: LibKa0s v1.85.0 deleted Ka0s Friz Quadrata TT; a stored pick of it moves to Ka0s Ubuntu.
-- red under: no v10 step, one that walks only the active profile, or one that rewrites Blizzard's
-- own "Friz Quadrata TT".
test("v10 moves a stored Ka0s Friz Quadrata TT to Ka0s Ubuntu on every profile, Blizzard's Friz kept", function()
  local active = { schemaVersion = 3, units = { player = { font = "Ka0s Friz Quadrata TT" },
    target = { font = "Friz Quadrata TT" } } }
  local raid   = { schemaVersion = 3, units = { focus = { font = "Ka0s Friz Quadrata TT" } } }
  local savedDB = NS.db
  NS.db = {
    profile = active,
    global  = { schemaVersion = 9 },
    sv      = { profiles = { Default = active, Raid = raid } },
  }
  NS:RunMigrations()
  local version = NS.db.global.schemaVersion
  NS.db = savedDB

  assertEqual(active.units.player.font, "Ka0s Ubuntu", "the active profile's pick moves")
  assertEqual(raid.units.focus.font, "Ka0s Ubuntu", "and an inactive profile's")
  assertEqual(active.units.target.font, "Friz Quadrata TT", "Blizzard's own Friz stays")
  assertEqual(version, 11)
end)
