-- tests/test_perf.lua — this addon's side of the perf harness (issue #17).
--
-- The probe itself is LibKa0s-Perf and is tested in that repo: buckets, JSON, the record schema, the
-- report, the ring, the measurement windows and the panel all have suites there. Duplicating them
-- here would mean two places to fix one bug.
--
-- What is ours, and what this file covers: the descriptor is well-formed, every bucket we declare is
-- actually reached by a bracket, and Suspend genuinely makes THIS addon inert.

local T = _G.AT_TEST
local NS, mocks = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse, assertNil =
  T.test, T.assertEqual, T.assertTrue, T.assertFalse, T.assertNil

local P = NS.Perf

-- Drain the repaint queue. Resume() republishes REPAINT, which arms a coalescing timer; left armed,
-- `pending` in modules/Timer.lua stays set for the rest of the PROCESS and every later suite's
-- RequestRepaint quietly coalesces into a pass that never fires. That is invisible here and shows up
-- as unrelated failures three suites away, so every path that resumes drains first.
local function settle()
  NS.CancelPendingRepaint()
  for i = #mocks.__timers, 1, -1 do mocks.__timers[i] = nil end
end

local function resume()
  P.Resume()
  settle()
end

local function reset()
  P.on = false
  P.run = false
  P.armed, P.recording = nil, nil
  -- `P.suspended` is the LATCH's answer since Perf 12 and raises on assignment, which is the point:
  -- there is one place the addon's inert state lives and a test cannot fork it. Release the hold
  -- instead, which is what the probe itself does.
  NS.lifecycle:Release("perf")
  P.label = nil
  P.Reset()
  settle()
  mocks.__profileMs = 0
  _G.AbsorbTrackerPerfDB = nil
end

-- ── the descriptor ──────────────────────────────────────────────────────────────────────────

test("perf: the addon holds a real LibKa0s-Perf instance", function()
  reset()
  assertTrue(type(P.Note) == "function", "Note")
  assertTrue(type(P.Start) == "function", "Start")
  assertTrue(type(P.OnCommand) == "function", "OnCommand")
  assertEqual(P.on, false, "the capture gate is a plain boolean field")
end)

test("perf: the descriptor declares this addon's buckets, with their nesting", function()
  reset()
  assertEqual(table.concat(P.BUCKET_ORDER, ","),
    "absorbEvent,repaintPass,paintBar,appearance,visibility", "order")
  assertEqual(P.BUCKET_WITHIN.paintBar, "repaintPass", "paintBar nests in the pass")
  -- UpdateBarAppearance is an entry point — the APPEARANCE message and a settings row's onChange
  -- reach it, doRepaint never does — so it declares no parent. It used to declare repaintPass,
  -- which no call graph supports.
  assertEqual(P.BUCKET_WITHIN.appearance, nil, "appearance is a root, not a child of the pass")
  -- The one real nesting: UpdateBarAppearance ends by calling ApplyVisibility inside its own
  -- open bracket.
  assertEqual(P.BUCKET_WITHIN.visibility, "appearance", "visibility nests in appearance")
  assertEqual(P.BUCKET_WITHIN.repaintPass, nil, "the pass itself is top level")
end)

test("perf: the capture OBSERVES visibility inside appearance, it does not just declare it", function()
  -- performance-§3: a declared `within` the library never saw is a claim nothing checks. The
  -- brackets in modules/Display.lua supply the parent at the recording call, so the record can
  -- confirm the declaration — or contradict it.
  reset()
  NS.SetByPath("units.player.enabled", true)
  P.on = true
  mocks.__profileMs = 1
  NS.UpdateBarAppearance("player")
  P.on = false
  local b = P.__buckets()
  assertEqual(b.visibility.observedWithin, "appearance",
    "the nested bracket must report the bucket it actually ran inside")
  assertFalse(b.visibility.observedMixed, "one parent, seen once")
  assertNil(b.appearance.observedWithin,
    "nothing was open when UpdateBarAppearance started, so it claims no parent")
  local record = P.BuildRecord("cap")
  assertEqual(record.buckets.visibility.observedWithin, "appearance", "and it reaches the record")
  assertEqual(record.buckets.visibility.within, "appearance", "matching the declaration")
  settle()
end)

test("perf: a standalone ApplyVisibility claims no parent rather than inventing one", function()
  -- The VISIBILITY message reaches ApplyVisibility directly, with no appearance bracket open. A
  -- hard-coded parent at that Note would report containment that did not happen; supplying the
  -- bucket that is actually open reports nothing, which is the honest answer.
  reset()
  NS.SetByPath("units.player.enabled", true)
  P.on = true
  mocks.__profileMs = 1
  NS.ApplyVisibility("player")
  P.on = false
  local b = P.__buckets()
  assertTrue(b.visibility ~= nil, "the bracket still fired")
  assertNil(b.visibility.observedWithin, "and it observed no containment")
  settle()
end)

test("perf: the capture OBSERVES paintBar inside repaintPass, it does not just declare it", function()
  -- The twin of the visibility-inside-appearance case above, for the one nesting the descriptor
  -- declares and the report's totals actually depend on: paintBar's ms really is inside
  -- repaintPass's, so a reader who sums the two double-counts. Before this pass the bracket at
  -- modules/Display.lua passed two arguments, so `observedWithin` was permanently nil and the
  -- library printed the collection's only load-bearing nesting as declared-but-unverified.
  --
  -- red under: drop the third argument from Perf.Note("paintBar", ...) in modules/Display.lua, or
  -- stop passing `parent` down from doRepaint in modules/Timer.lua.
  reset()
  NS.SetByPath("units.player.enabled", true)
  -- Locked, because paintBar is only reachable on the locked path: unlocked bars are in preview
  -- mode and UpdateAbsorbBar stands down (modules/Display.lua).
  NS.SetByPath("locked", true)
  P.on = true
  mocks.__profileMs = 1
  NS.RequestRepaint()
  mocks.__fireTimers()
  P.on = false
  NS.SetByPath("locked", false)
  local b = P.__buckets()
  assertTrue(b.paintBar ~= nil, "the paint bracket fired")
  assertEqual(b.paintBar.observedWithin, "repaintPass",
    "the nested bracket must report the pass it actually ran inside")
  assertFalse(b.paintBar.observedMixed, "one parent, seen once")
  assertNil(b.repaintPass.observedWithin, "the pass itself ran inside nothing")
  local record = P.BuildRecord("cap")
  assertEqual(record.buckets.paintBar.observedWithin, "repaintPass", "and it reaches the record")
  assertEqual(record.buckets.paintBar.within, "repaintPass", "matching the declaration")
  settle()
end)

test("perf: a standalone UpdateAbsorbBar claims no parent rather than inventing one", function()
  -- The negative twin, and the reason the parent is an ARGUMENT rather than a constant at the
  -- Note. Painting one bar outside doRepaint is containment that did not happen; reporting it
  -- would make `observedWithin` as unfalsifiable as the declaration it exists to check.
  --
  -- red under: hard-code "repaintPass" as the third argument in modules/Display.lua.
  reset()
  NS.SetByPath("units.player.enabled", true)
  NS.SetByPath("locked", true)
  P.on = true
  mocks.__profileMs = 1
  NS.UpdateAbsorbBar("player")
  P.on = false
  NS.SetByPath("locked", false)
  local b = P.__buckets()
  assertTrue(b.paintBar ~= nil, "the bracket still fired")
  assertNil(b.paintBar.observedWithin, "and it observed no containment")
  settle()
end)

test("perf: the throttle and console rows publish no restyle, because they have no stake in one", function()
  -- ABSORBTRACKER-R-12. settings/Schema.lua's `announce` publishes APPEARANCE for any row that
  -- declares no onChange of its own -- so a row that only
  -- wants a number stored, or a window shown, used to restyle all three bars. That is 48 WoW API
  -- calls and 384.5 bytes per pass (tests/perf.lua's `appearancePass`) for a timer value, once per
  -- slider STEP while the user drags. Both rows now declare an explicit no-op in
  -- settings/General.lua, and this is what holds them there.
  --
  -- Measured through the perf brackets rather than by spying on the bus, because the bucket is the
  -- thing the finding is about: a pass that ran is a pass that cost something.
  --
  -- red under: delete either no-op `onChange` in settings/General.lua.
  reset()
  P.on = true
  mocks.__profileMs = 1
  local throttleWas = NS.GetSetting("throttleWindow")
  NS.SetByPath("throttleWindow", throttleWas == 0.2 and 0.25 or 0.2)
  NS.SetByPath("state.debugConsole", not NS.GetSetting("state.debugConsole"))
  assertNil(P.__buckets().appearance, "neither row may run a restyle")
  -- The positive control, so this cannot pass merely because the bus is dead in this fixture: a
  -- row that genuinely IS an appearance row still restyles.
  NS.SetByPath("scale", NS.GetSetting("scale"))
  assertTrue(P.__buckets().appearance ~= nil, "an appearance row still publishes one")
  P.on = false
  NS.SetByPath("state.debugConsole", not NS.GetSetting("state.debugConsole"))
  NS.SetByPath("throttleWindow", throttleWas)
  settle()
end)

test("perf: records identify this addon and land in its own global", function()
  reset()
  P.Save(P.BuildRecord("cap"))
  assertEqual(_G.AbsorbTrackerPerfDB.runs[1].addon, "AbsorbTracker", "self-identifying")
  assertEqual(_G.AbsorbTrackerPerfDB.schema, 2, "schema 2")
end)

-- Identity search: is `needle` reachable anywhere under `root`? Cycle-safe, and keys count as much
-- as values — a ring parked as `db.profile[someTable]` would hide from a value-only walk.
local function reaches(root, needle, seen)
  if root == needle then return true end
  if type(root) ~= "table" then return false end
  seen = seen or {}
  if seen[root] then return false end
  seen[root] = true
  for k, v in pairs(root) do
    if reaches(k, needle, seen) or reaches(v, needle, seen) then return true end
  end
  return false
end

test("perf: the ring is reachable through its own global and nowhere in AceDB", function()
  -- Naming one field AceDB might hold (`profile.perf`) tests almost nothing — nothing writes that
  -- name. What actually matters is that no path at all leads from the AceDB tree to the ring or to
  -- a saved run, because anything inside a profile rides copy, reset and profile switch.
  reset()
  P.Save(P.BuildRecord("cap"))
  local ring = _G.AbsorbTrackerPerfDB
  local record = ring.runs[1]
  assertTrue(reaches(ring, record), "sanity: the walk can find a record it is pointed at")
  for _, where in ipairs({ "profile", "global" }) do
    local tree = NS.db and NS.db[where]
    assertFalse(reaches(tree, ring), "the ring is reachable from db." .. where)
    assertFalse(reaches(tree, record), "a saved run is reachable from db." .. where)
  end
end)

-- ── the brackets ────────────────────────────────────────────────────────────────────────────

test("perf: brackets record nothing while capture is off", function()
  reset()
  mocks.__profileMs = 100
  NS.UpdateAbsorbBar("player")
  assertEqual(next(P.__buckets()), nil, "no bucket created when off")
end)

test("perf: paintBar records when capture is on", function()
  reset()
  NS.SetByPath("units.player.enabled", true)
  -- Locked, because live paint is a locked-mode act: unlocked bars are in preview mode and
  -- UpdateAbsorbBar stands down so the placeholder survives (modules/Display.lua).
  NS.SetByPath("locked", true)
  P.on = true
  NS.UpdateAbsorbBar("player")
  P.on = false
  NS.SetByPath("locked", false)
  assertTrue(P.__buckets().paintBar ~= nil, "bucket created")
  assertEqual(P.__buckets().paintBar.calls, 1, "one paint")
end)

test("perf: paintBar does not count a bar that early-outed", function()
  -- ms/call is only meaningful if the call count excludes skipped bars.
  reset()
  NS.SetByPath("units.player.enabled", false)
  P.on = true
  NS.UpdateAbsorbBar("player")
  P.on = false
  NS.SetByPath("units.player.enabled", true)
  assertEqual(P.__buckets().paintBar, nil, "hidden bar is not a paint")
end)

test("perf: repaintPass records one note per coalesced pass", function()
  reset()
  NS.SetByPath("units.player.enabled", true)
  P.on = true
  NS.RequestRepaint()
  NS.RequestRepaint()
  NS.RequestRepaint()
  mocks.__fireTimers()
  P.on = false
  assertEqual(P.__buckets().repaintPass.calls, 1, "three requests coalesce into one pass")
end)

test("perf: every declared bucket is reached by a real bracket", function()
  -- Each bucket is driven through its OWN entry point rather than off one repaint: the pass covers
  -- repaintPass and paintBar only, while appearance and visibility are reached by their own bus
  -- messages and absorbEvent by the event handler. Weakening the assertion to whatever a repaint
  -- happens to touch would be the wrong trade — a declared bucket no bracket reaches is a lie in
  -- every report the addon prints.
  reset()
  NS.SetByPath("units.player.enabled", true)
  -- paintBar is only reachable with the bars locked; unlocked, the pass runs and every bar skips
  -- so the placeholder is left standing (modules/Display.lua).
  NS.SetByPath("locked", true)
  P.on = true
  mocks.__absorbs.player = 1000
  mocks.__profileMs = 1
  NS.bus:SendMessage(NS.MSG.REPAINT)
  mocks.__fireTimers()
  NS.bus:SendMessage(NS.MSG.APPEARANCE)
  NS.bus:SendMessage(NS.MSG.VISIBILITY)
  NS.addon:OnAbsorbChanged("UNIT_ABSORB_AMOUNT_CHANGED", "player")
  P.on = false
  local recorded = P.__buckets()
  for _, key in ipairs(P.BUCKET_ORDER) do
    assertTrue(recorded[key] ~= nil,
      "declared bucket '" .. key .. "' never fired — a bucket nobody reaches is a lie in the report")
  end
  mocks.__absorbs.player = nil
  NS.SetByPath("locked", false)
  settle()
end)

-- ── suspend / resume ────────────────────────────────────────────────────────────────────────

test("perf: suspend hides bars through the visibility ladder", function()
  reset()
  NS.SetByPath("units.player.enabled", true)
  assertTrue(NS.ShouldShowBar("player"), "shown before suspend")
  P.Suspend()
  assertFalse(NS.ShouldShowBar("player"), "hidden while suspended")
  resume()
  assertTrue(NS.ShouldShowBar("player"), "shown again after resume")
end)

test("perf: suspend unregisters every unit event frame", function()
  reset()
  NS.SetByPath("units.player.enabled", true)
  NS.addon:SyncUnitEventFrames()
  local f = NS.addon.__unitEventFrames.player
  assertTrue(f.__unitEvents["UNIT_ABSORB_AMOUNT_CHANGED"] ~= nil, "registered before")
  P.Suspend()
  assertEqual(f.__unitEvents["UNIT_ABSORB_AMOUNT_CHANGED"], nil, "gone while suspended")
  resume()
  assertTrue(f.__unitEvents["UNIT_ABSORB_AMOUNT_CHANGED"] ~= nil, "restored on resume")
end)

test("perf: suspend unregisters the lifecycle events", function()
  reset()
  NS.addon:RegisterLifecycleEvents()
  P.Suspend()
  assertEqual(NS.addon.__events["PLAYER_REGEN_DISABLED"], nil, "combat event dropped")
  resume()
  assertTrue(NS.addon.__events["PLAYER_REGEN_DISABLED"] ~= nil, "restored on resume")
end)

test("perf: resume restores the lifecycle set from one definition", function()
  -- Guards against the descriptor's resume growing a hand-copied event list that drifts from
  -- OnEnable's.
  reset()
  P.Suspend()
  resume()
  for _, event in ipairs({
    "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
  }) do
    assertTrue(NS.addon.__events[event] ~= nil, event .. " restored")
  end
end)

test("perf: RequestRepaint no-ops while suspended", function()
  reset()
  NS.SetByPath("units.player.enabled", true)
  P.Suspend()
  local before = #mocks.__timers
  NS.RequestRepaint()
  assertEqual(#mocks.__timers, before, "no timer armed while inert")
  resume()
end)

test("perf: CancelPendingRepaint drops a queued pass", function()
  reset()
  NS.RequestRepaint()
  assertTrue(NS.CancelPendingRepaint(), "there was one to cancel")
  assertFalse(NS.CancelPendingRepaint(), "and now there is not")
  mocks.__fireTimers()
end)

test("perf: suspend leaves no repaint queued behind it", function()
  -- A pass armed just before suspending would otherwise land inside the suspended measurement arm
  -- and put work into a window that is supposed to contain none.
  reset()
  NS.SetByPath("units.player.enabled", true)
  NS.RequestRepaint()
  P.Suspend()
  assertFalse(NS.CancelPendingRepaint(), "suspend already cleared it")
  resume()
end)

test("perf: the suspended state is session-only, never persisted", function()
  reset()
  P.Suspend()
  assertEqual(NS.db.profile.suspended, nil, "not in the profile")
  assertEqual(NS.db.global.suspended, nil, "not in AceDB global")
  resume()
end)

-- ── output routing ──────────────────────────────────────────────────────────────────────────

test("perf: lifecycle lines appear even with debug logging OFF", function()
  -- Perf output is deliberately ungated. The debug gate exists to keep the addon free when idle,
  -- and a run only happens because someone typed `/at perf start` — gating it meant watching an
  -- empty console while a capture was plainly running.
  reset()
  local wasOn = NS.State.debug
  NS.State.debug = false
  NS.DebugLog:Clear()
  P.Start("quiet")
  P.Suspend()
  P.Resume()
  settle()
  P.Stop()
  NS.State.debug = wasOn
  assertTrue(#NS.DebugLog.buffer > 0, "the run was logged regardless of the debug flag")
end)

test("perf: the slash verb dispatches into the lib", function()
  reset()
  NS.Slash:OnSlash("perf start")
  assertTrue(P.run, "typed command reached the lib")
  P.Cancel()
  settle()
end)

-- ── the degraded install (no LibKa0s) ───────────────────────────────────────────────────────
--
-- LibKa0s is vendored, so it can go missing: a partial unzip, a user pruning libs/, a packager that
-- dropped the folder. core/PerfSetup.lua substitutes a stub for the probe in that case, and the stub
-- has to answer for every member the addon calls — including OnCommand, because `/at perf` is
-- registered unconditionally in settings/Slash.lua.
--
-- Built as a SECOND, self-contained environment rather than by poking at the shared one: the whole
-- point is a load with the library absent, which cannot be simulated after the fact. Nothing here
-- calls InitDB or CreateOptionsPanel, so the shared suite's SavedVariables globals are untouched.
-- Built by tests/degraded_env.lua, which more than one suite now needs (tests/test_optionssetup.lua
-- drives the settings stub through the same load), so the environment is defined once.
local loadDegraded = dofile("tests/degraded_env.lua")

local function chatOf(mocks2, fn)
  local out = {}
  mocks2.DEFAULT_CHAT_FRAME.AddMessage = function(_, msg) out[#out + 1] = msg end
  fn()
  return out
end

-- The degradation stub in core/DebugLogSetup.lua is a second implementation of the debug surface,
-- reached only when the vendored library is missing. Before the extraction there was one
-- implementation of `/at debug` and the suite pinned it; there are two now, and this is what keeps
-- the second one honest. Driven by loading the addon without the library, never by hand-stubbing.

test("debug: the flag still flips and acks with LibKa0s absent", function()
  local NS2, mocks2 = loadDegraded()
  NS2.State.debug = false
  local out = chatOf(mocks2, function() NS2.Slash:OnSlash("debug on") end)
  assertTrue(NS2.State.debug == true, "the flag is ours, so it works with or without the library")
  assertTrue(#out > 0, "and the user is told")
  chatOf(mocks2, function() NS2.Slash:OnSlash("debug off") end)
  assertFalse(NS2.State.debug, "and off again")
end)

test("debug: /at debug names the missing library instead of erroring", function()
  local NS2, mocks2 = loadDegraded()
  local out = chatOf(mocks2, function() NS2.Slash:OnSlash("debug") end)
  assertTrue(table.concat(out, "\n"):find("LibKa0s", 1, true) ~= nil,
    "the bare verb should say why there is no window: " .. table.concat(out, "\n"))
end)

test("debug: every member the addon reaches for answers with LibKa0s absent", function()
  -- settings/General.lua, settings/Slash.lua and core/PerfSetup.lua between them touch all of
  -- these. A member missing from the stub is a Lua error in exactly the install it exists for.
  local NS2 = loadDegraded()
  local D = NS2.DebugLog
  assertTrue(type(D) == "table", "NS.DebugLog exists")
  local spec = D:ConsoleCheckbox()
  assertEqual(type(spec.label), "string")
  assertEqual(type(spec.tooltip), "string")
  assertFalse(spec.get(), "there is no window to be shown")
  local ok, err = pcall(function()
    spec.set(true)
    D:Add("Perf", "a line")
    D:Show(); D:Hide(); D:Toggle()
    D:IsShown(); D:IsEnabled(); D:Clear(); D:ShowCopy(); D:RefreshHeader()
    D:BufferSize(); D:LastLine(); D:FindLine("x")
    D.MakeCloseButton(nil, function() end)
    NS2.Debug("Absorb", "value=%s", 1)
  end)
  assertTrue(ok, "nothing the addon calls may raise: " .. tostring(err))
end)

-- R1. The single highest-value case in the extraction, and it is not about perf at all — it lives
-- here because this is where the library-absent environment is built.
--
-- settings/Appearance.lua evaluates NS.Helpers.LSMValues("...") inside a
-- schema-row literal, at FILE LOAD. With LSMValues nil that is `attempt to call field 'LSMValues'
-- (a nil value)`, so the file never finishes loading, so NS.RegisterSchemaRows never runs for that
-- page, so a third of the schema silently vanishes — taking /at list, /at set, /at reset and the
-- profile defaults with it. The addon does not degrade; it half-loads.
--
-- That is why settings/OptionsSetup.lua's stub is LOAD-COMPLETING rather than member-answering
-- like the other four: it must publish every member a page file touches at load time. That set is
-- SIX -- LSMValues plus the five schema COMPOSERS, which settings/General.lua and
-- settings/Appearance.lua call inside NS.RegisterSchemaRows. The composers are HOLLOW
-- (options-ui-§1, anti-pattern #73): each answers {}, so the degraded schema is the hand-written
-- rows alone and the composed rows are missing from it BY DESIGN.
--
-- So this pins three figures rather than one equality (options-ui-§1: both counts and the delta,
-- as a named figure attributed to the composers). FULL is the live count, DEGRADED the library-
-- absent count, and the GAP is the live path set minus the degraded one, attributed per composed
-- tab: Master controls (H.MasterControls) and the three Appearance tabs whose blocks are composed
-- (H.PositionBlock on Size and position since the settings rework of 2026-12-09, H.BarGroup,
-- H.ColorPair and H.BorderGroup on Bar since item 020, H.FontGroup on Text, once per tracked
-- unit). Measured at the
-- commit that made the composers hollow; a page that grows a row moves FULL and DEGRADED together,
-- and a composer that grows a leaf moves FULL and one GAP entry together.
-- red under: a stub composer emitting rows (the degraded set stops being a subset, or the gap
-- shrinks), or a page file that aborts at load (the degraded count falls).
test("perf: the schema with LibKa0s absent is the full one minus the composed rows, by tab", function()
  local NS2 = loadDegraded()
  -- The nine Skin rows (settings/General.lua, AT-01; skin.outline with LibKa0s v1.82.0;
  -- skin.fullSkinReset with FS-AT-FLIP) are
  -- hand-written, so they move both counts.
  -- The Sim mode box (R6-SIM) is a composed Master controls row: FULL and that GAP entry move.
  -- The Position block (ATF-03, H.PositionBlock) is two composed rows per unit on Size and
  -- position (settings rework 2026-12-09, D1). The Frame strata row (AT-9) is hand-written, one
  -- per unit on Size and position > Layer, so it moves both counts. The Border offset row (AT-3)
  -- is a BorderGroup `extra`, composed, so it moves FULL and the Bar GAP entry. The Fill direction
  -- row (AT-4) is a BarGroup `extra`, composed too, so it moves the same two. The Text position
  -- row and its two offsets (AT-2) were FontGroup `extra`s until the settings review of 2026-12-30
  -- (D-4) gave them a Placement subsection of their own: hand-written since, so they move both counts.
  -- The Bar maximum and its two value rows (AT-15) are BarGroup `extra`s: FULL and the Bar GAP.
  -- The three heal-absorb bars (AT-8) double every per-unit count: six units where there were three.
  -- The three Attach rows (AT-6) are hand-written, three per unit on Size and position > Attach,
  -- so they move both counts. The Window tab's four rows (FF-2, LibKa0s#167) are the library's
  -- O.FadeRows, which the stub answers as none: FULL and a Window GAP entry move.
  local FULL, DEGRADED = 279, 81
  -- Bar: BarGroup 10 + ColorPair 3 + BorderGroup 7 per unit, the Fill, Background and Border
  -- subsections; each composer's fromSkin companion (AT-03) and each color's or shadow's extra
  -- (FS-AT-FLIP) is one composed row per unit. Size and position: PositionBlock 2 per unit.
  local GAP = { ["Master controls"] = 8, ["Size and position"] = 12, Bar = 120, Text = 54, Window = 4 }
  assertEqual(#NS.Schema, FULL, "the full schema's row count")
  assertEqual(#NS2.Schema, DEGRADED,
    "the degraded schema's row count: a page file that aborts at load takes its rows with it")

  local live = {}
  for _, row in ipairs(NS.Schema) do live[row.path] = row end
  for _, row in ipairs(NS2.Schema) do
    assertTrue(live[row.path] ~= nil, row.path .. " exists only in the degraded schema")
    live[row.path] = nil
  end

  local gap, sum, want = {}, 0, 0
  for _, row in pairs(live) do
    local g = row.group or "?"
    gap[g] = (gap[g] or 0) + 1
    sum = sum + 1
  end
  for g, n in pairs(GAP) do
    assertEqual(gap[g], n, "the composed gap on the " .. g .. " tab")
    want = want + n
  end
  for g in pairs(gap) do
    assertTrue(GAP[g] ~= nil, "a live-only row on the " .. g .. " tab, which no composer fills")
  end
  assertEqual(sum, FULL - DEGRADED, "the gap is exactly full minus degraded")
  assertEqual(want, FULL - DEGRADED, "and the per-tab attribution sums to it")
end)

-- The show ladder asks the stand-down latch (NS.IsStoodDown, modules/Display.lua rung 0), not the
-- Perf stub, so the assertion reads the latch. The stub carries no `suspended` field (ABT-18: no
-- host code reads it, tests/test_surface_parity.lua), and reading a literal back could never fail
-- for a ladder reason.
-- red under: a degraded NS.IsStoodDown that answers true (a latch stub left holding), which hides
-- every bar while a read of a stub literal would have stayed green.
test("perf: the addon loads with LibKa0s absent", function()
  local NS2 = loadDegraded()
  assertEqual(NS2.Perf.on, false, "the bracket gate is off and stays off")
  assertEqual(NS2.IsStoodDown(), false, "and the stand-down latch reports a running addon")
  assertEqual(type(NS2.Perf.Note), "function", "Note")
end)

test("perf: /at perf explains itself instead of erroring with LibKa0s absent", function()
  local NS2, mocks2 = loadDegraded()
  for _, line in ipairs({ "perf", "perf start", "perf finish", "perf report" }) do
    local out = chatOf(mocks2, function() NS2.Slash:OnSlash(line) end)
    assertTrue(#out > 0, "/at " .. line .. " said nothing")
    assertTrue(table.concat(out, "\n"):find("LibKa0s", 1, true) ~= nil,
      "/at " .. line .. " should name the missing library: " .. table.concat(out, "\n"))
  end
end)

test("perf: the brackets and the show ladder survive LibKa0s being absent", function()
  -- The degraded env needs its own database to paint anything, and AceDB resolves the SavedVariables
  -- global by name — so the shared suite's is swapped out and put back rather than merged into.
  local NS2 = loadDegraded()
  local saved = _G.AbsorbTrackerDB
  _G.AbsorbTrackerDB = nil
  local ok, err = pcall(function()
    NS2:InitDB()
    NS2.SetByPath("units.player.enabled", true)
    assertTrue(NS2.ShouldShowBar("player"), "the ladder still reaches a decision")
    NS2.UpdateAbsorbBar("player")
    NS2.bus:SendMessage(NS2.MSG.APPEARANCE)
  end)
  _G.AbsorbTrackerDB = saved
  assertTrue(ok, "a bracket site errored without the probe: " .. tostring(err))
end)

-- -- the `L` trap -----------------------------------------------------------------------------

test("every perf step label the library renders is prose, not its own STRINGS key", function()
  -- core/PerfSetup.lua:35's descriptor omits `L`. P.STEPS is built once in lib:New by resolving
  -- each step's STRINGS key, and PerfPanel paints step.label straight onto the row button — so
  -- this is the rendered string, on the live instance, and it is the exact surface KickCD shipped
  -- reading STEP_START / STEP_MEASURE_A / PANEL_TITLE_SUFFIX verbatim.
  -- red under: giving the descriptor an `L` that answers STEP_* with the key.
  assertTrue(#(NS.Perf.STEPS or {}) > 0, "the perf instance must have built its step list")
  for _, step in ipairs(NS.Perf.STEPS) do
    assertTrue(type(step.label) == "string" and step.label ~= "",
      "step " .. tostring(step.key) .. " has no label")
    assertNil(step.label:match("^[A-Z][A-Z0-9_]+$"),
      "step '" .. tostring(step.key) .. "' resolved to prose, not to its own key: " .. step.label)
  end
end)

test("Perf: the descriptor hands the library the FOLDER name, not just the frame name", function()
  -- PerfPanel minor 4 draws the panel's close control from
  -- `core.MakeCloseButton(frame, P.HidePanel, d.addonName or d.name)`. This addon answers both
  -- fields with the same string, so `name` alone would reach the right texture BY LUCK -- which
  -- is the whole reason to pin the explicit field: the two are different questions, and a host
  -- where they diverge hands the library a path into nowhere that draws nothing and raises
  -- nothing. Testing the ARGUMENT, not the appearance.
  -- red under: dropping `addonName` and leaving the panel to infer it from `name`.
  local f = io.open("core/PerfSetup.lua", "r")
  assertTrue(f ~= nil, "cannot open core/PerfSetup.lua (tests run from the repo root)")
  local src = f:read("*a")
  f:close()
  local body = src:gsub("%-%-[^\r\n]*", "")
  assertTrue(body:match("addonName%s*=%s*addonName") ~= nil,
    "the perf descriptor does not pass addonName, so the panel's close falls back to `name`")
  assertNil(body:find("\"AbsorbTracker\"", 1, true),
    "the descriptor must name this addon through `addonName`, the first vararg, never as a literal")
end)
