-- tests/perf.lua — the offline performance runner (issue #17).
--
--   lua tests/perf.lua [--out <path>] [--label <text>]
--
-- DELIBERATELY OUTSIDE THE GREEN GATE. `lua tests/run.lua` does not invoke this, and nothing about
-- a commit depends on it. Wall-clock numbers on a developer machine are not stable enough to fail
-- a build on, and a perf suite that fails spuriously gets disabled within a week.
--
-- What it DOES assert is the deterministic half — repaint counts, WoW API call counts, and bytes
-- allocated per pass. Those are machine-independent, so a real regression (someone breaks the
-- coalescing throttle, or adds an allocation to the repaint path) fails here loudly while a busy
-- CPU never does. Exit code is non-zero on an assertion failure, so this is CI-usable later even
-- though nothing gates on it today.
--
-- Timings are printed for orientation only. Read them as ratios between scenarios in one run, never
-- as absolute numbers to compare across machines.
--
-- Output is the shared record schema documented in the LibKa0s repo, encoded by the SAME
-- NS.Perf.EncodeJSON the in-game probe uses — the instance mirrors the library's encoder and schema
-- number, so an offline record and an in-game record are guaranteed to be the same shape.

local Loader     = dofile("tests/_kit/loader.lua")
local buildMocks = dofile("tests/wow_mock.lua")

-- Each dofile of the kit loader returns a FRESH table, so this runner sets its own addonName rather
-- than inheriting one from tests/run.lua. Addon chunks are called as ("AbsorbTracker", NS) to match
-- the client's `local addonName, NS = ...` header — core/PerfSetup.lua reads that first argument.
Loader.addonName = "AbsorbTracker"

-- ── arguments ───────────────────────────────────────────────────────────────────────────────

local opts = { out = nil, label = "offline" }
do
  local i = 1
  while arg and arg[i] do
    local a = arg[i]
    if a == "--out" then opts.out = arg[i + 1]; i = i + 2
    elseif a == "--label" then opts.label = arg[i + 1] or opts.label; i = i + 2
    else
      io.stderr:write("unknown argument: " .. tostring(a) .. "\n")
      io.stderr:write("usage: lua tests/perf.lua [--out <path>] [--label <text>]\n")
      os.exit(2)
    end
  end
end

-- ── environment ─────────────────────────────────────────────────────────────────────────────

local mocks = buildMocks()
local NS = {}

-- Frames created, for the frame-budget checks at the bottom: CreateFrame wrapped before the files
-- load, so a file that captures it at load time captures the counting one. The wrapper allocates
-- nothing per call, and no scenario above the budget section creates a frame.
local framesMade = 0
do
  local real = mocks.CreateFrame
  mocks.CreateFrame = function(...) framesMade = framesMade + 1; return real(...) end
end

-- Derived from the TOC, not copied from it. This runner is NOT executed by `lua tests/run.lua`, so
-- a hand-maintained list here rots silently while the allocation figures it produces are still
-- treated as the extraction's parity gate. tests/test_loadorder.lua asserts this file still derives.
--
-- The library half is derived from libs/LibKa0s/LibKa0s.xml, which is the file the TOC actually
-- reaches. It used to be hand-maintained here, and it had already rotted once: omitting Core.lua
-- does not fail — Perf simply refuses to register, NS.Perf becomes the degradation stub, and
-- probeOverheadOn quietly measures a stub with no probe in it.
Loader.loadAll(Loader.xmlFiles("libs/LibKa0s/LibKa0s.xml"), NS, mocks)
Loader.loadAll(Loader.tocFiles("AbsorbTracker.toc"), NS, mocks)

NS:InitDB()

-- Every unit enabled: the worst realistic case, and the one the user is running.
for _, unit in ipairs(NS.Units.LIST) do
  NS.db.profile.units[unit].enabled = true
end
-- Locked, which is the state the repaint path costs anything in: unlocked, the bars are in preview
-- mode and NS.UpdateAbsorbBar stands down so the placeholder survives (modules/Display.lua). The
-- stored default is `locked = false`, so leaving it would measure a pass in which every bar
-- early-outs -- zero API calls, and a paintBars figure that meant nothing.
NS.db.profile.locked = true
mocks.__unitExists.target = true
mocks.__unitExists.focus  = true

-- ── the API counting layer ──────────────────────────────────────────────────────────────────
--
-- Wrapped HERE rather than inside tests/wow_mock.lua on purpose: the unit harness must keep
-- measuring the addon, not a counting shim, and a mock that counted for everyone would be one more
-- thing every future test has to reason about. The cost of that choice is that this layer has to
-- know the shape of a bar, which is a fair trade for leaving the gated suite untouched.

local apiCalls = 0

-- One proxy per underlying frame, memoized. The memo is not an optimization — it is required for
-- correctness under the mock, where `statusBar:CreateFontString(...)` returns the PARENT frame, so
-- `bar.valueText` and `bar.statusBar` are the same table. Wrapping them independently would hand
-- one of them the raw frame and silently drop every call made through it, which is exactly the bug
-- that made this scenario first report 6 calls per pass instead of 9.
local proxies = {}

local function countCalls(frame)
  if not frame then return frame end
  if proxies[frame] then return proxies[frame] end

  local methods = {}
  local proxy = setmetatable({}, {
    __index = function(_, k)
      if methods[k] ~= nil then return methods[k] end
      local v = frame[k]
      if type(v) == "function" then
        local wrapped = function(_, ...) apiCalls = apiCalls + 1; return v(frame, ...) end
        methods[k] = wrapped
        return wrapped
      end
      return v
    end,
    __newindex = function(_, k, v) frame[k] = v end,
  })
  proxies[frame] = proxy
  return proxy
end

-- The drag strip and its marks are reached as `self` inside the library's handle:ApplyLevel, so a
-- proxy never sees them. The kit's frame answers a method it does not define with a FRESH closure on
-- every lookup (mock_base.lua's __index), which is 40-odd bytes of garbage a client's method lookup
-- never makes. So this memoizes and counts at that __index instead: the counted calls are real, and
-- the mock's own closures stop being booked as the addon's allocation.
local function countLookups(frame)
  local mt = frame and getmetatable(frame)
  if not (mt and mt.__index) then return end
  local fallback, methods = mt.__index, {}
  mt.__index = function(t, k)
    if methods[k] ~= nil then return methods[k] end
    local v = fallback(t, k)
    if type(v) == "function" then
      local wrapped = function(...) apiCalls = apiCalls + 1; return v(...) end
      methods[k] = wrapped
      return wrapped
    end
    return v
  end
end

-- Wrap the children first, then re-point them through the proxy, then wrap the bar itself — so
-- every frame the repaint and appearance paths touch (bar:SetAlpha, the StatusBar and FontString
-- calls, and the border and overlay frames frame-layering added) is counted. NS.bars is what
-- modules/Display.lua reads, so the proxy has to be installed there.
for _, unit in ipairs(NS.Units.LIST) do
  local bar = NS.bars[unit]
  if bar then
    local statusBar = countCalls(bar.statusBar)
    bar.statusBar = statusBar
    bar.valueText = countCalls(bar.valueText)
    bar.border = countCalls(bar.border)
    bar.overlay = countCalls(bar.overlay)
    local handle = bar.handle
    if handle then
      countLookups(handle)
      countLookups(handle.help)
      countLookups(handle.close)
      -- The gear mark, standard on every strip since LibKa0s v1.107.0 (WidgetsDragHandle minor 15).
      -- Unwrapped, its two SetFrameLevel lookups per ApplyLevel booked 288 bytes of mock closures as
      -- the addon's allocation and hid its 3 calls (S-8, 2026-12-10). A new mark needs a line here.
      countLookups(handle.settings)
    end
    local proxy = countCalls(bar)
    -- The bar's fader (FF-2, LibKa0s#98) is keyed by the raw frame, so the proxy would get a second,
    -- spec-less fader built inside the first measured pass, one the client never has. Give the proxy
    -- the bar's own spec here, outside every measurement, so its Show/Hide/alpha calls are counted.
    local fd = NS.Widgets.FaderOf(bar)
    if fd then NS.Widgets.Fader(proxy, fd.spec) end
    NS.bars[unit] = proxy
  end
end

-- ── measurement helpers ─────────────────────────────────────────────────────────────────────

local results = {}
local failures = {}

local function assert_(cond, msg)
  if not cond then failures[#failures + 1] = msg end
  return cond
end

--- Run `fn` `iterations` times, reporting wall time, API calls and bytes allocated PER ITERATION.
---
--- The allocation figure is the load-bearing one. A full collect before and after isolates the
--- garbage this path actually produces, and garbage per repaint is what turns a cheap-looking
--- function into a frame-rate problem once it runs at 10 Hz in combat.
local function measure(name, iterations, fn)
  collectgarbage("collect")
  collectgarbage("collect")
  apiCalls = 0
  local kbBefore = collectgarbage("count")
  local t0 = os.clock()
  for i = 1, iterations do fn(i) end
  local elapsed = os.clock() - t0
  local kbAfter = collectgarbage("count")

  local r = {
    name        = name,
    iterations  = iterations,
    totalMs     = elapsed * 1000,
    msPerIter   = (elapsed * 1000) / iterations,
    apiCalls    = apiCalls,
    apiPerIter  = apiCalls / iterations,
    bytesPerIter = ((kbAfter - kbBefore) * 1024) / iterations,
  }
  results[#results + 1] = r
  return r
end

-- ── scenarios ───────────────────────────────────────────────────────────────────────────────

local BURST = 1000

-- 1. Coalescing. The single most important invariant the addon has: a burst of absorb events in
--    combat must collapse into ONE repaint per throttle window, not one per event. If this ever
--    regresses the addon goes from ~10 repaints/s to hundreds.
local coalesced
do
  for _ = 1, BURST do
    NS.addon:OnAbsorbChanged("UNIT_ABSORB_AMOUNT_CHANGED", "player")
  end
  coalesced = #mocks.__timers
  mocks.__fireTimers()
  assert_(coalesced == 1,
    ("coalescing: %d absorb events armed %d repaints, expected exactly 1"):format(BURST, coalesced))
end

-- 2. The absorb event handler itself, with the throttle already armed — the steady-state cost of an
--    event arriving mid-combat. This is the highest-frequency path the addon has at a dummy.
NS.addon:OnAbsorbChanged("UNIT_ABSORB_AMOUNT_CHANGED", "player")   -- arm, so none of the below arm
local absorbEvent = measure("absorbEvent", BURST, function()
  NS.addon:OnAbsorbChanged("UNIT_ABSORB_AMOUNT_CHANGED", "player")
end)
assert_(absorbEvent.bytesPerIter < 64,
  ("absorbEvent allocates %.1f bytes/event; a coalesced event must be near-free")
    :format(absorbEvent.bytesPerIter))
NS.CancelPendingRepaint()

-- 3. The bar-level work alone: NS.UpdateAbsorbBar over all six bars (the three heal-absorb bars,
--    AT-8, enabled above with the rest), driven by a test closure. It
--    is NOT the shipped pass (3b is) -- it isolates the per-bar paint from the scheduler's own
--    bracket and fan-out, so a change in either one shows up as a gap between the two rows.
local paintBars = measure("paintBars", BURST, function()
  NS.ForEachUnit(function(unit) NS.UpdateAbsorbBar(unit) end)
end)
assert_(paintBars.apiPerIter > 0, "paintBars made no API calls — the counting layer is not attached")
assert_(paintBars.apiPerIter == 24,
  ("paintBars makes %.1f API calls/pass, expected 24 (4 per bar x 6 bars)")
    :format(paintBars.apiPerIter))

-- 3b. The SHIPPED coalesced pass: modules/Timer.lua's doRepaint, reached through its test seam
--     NS.Timer.__doRepaint. This is what the throttle runs when it fires -- the outer repaintPass
--     bracket, the `parent` derivation and doRepaint's own fan-out over every unit. Nothing is
--     re-armed between iterations: doRepaint clears `pending` itself and never schedules.
local repaintPass = measure("repaintPass", BURST, function()
  NS.Timer.__doRepaint()
end)
assert_(repaintPass.apiPerIter == 24,
  ("repaintPass makes %.1f API calls/pass, expected 24 (4 per bar x 6 bars)")
    :format(repaintPass.apiPerIter))

-- 4. A full restyle. Heaviest known path: four SetBackdrop calls and the LibSharedMedia fetches per
--    bar, the border and overlay frames, and the drag strip's re-level. It only runs on settings
--    changes, so its cost matters far less than its frequency does.
--
--    PINNED 2026-10-31 (FX-AT-PERF). It carried no ceiling, and it went from 97.8 to 2552.1
--    bytes/iter unasserted. Bisected to 59147e7 (the frame-layering commit), not the skin getters:
--    that commit added bar.border, bar.overlay and handle:ApplyLevel, which this runner's counting
--    layer did not wrap, so every call on them was a fresh mock closure and no api/iter at all
--    (51 calls were counted of 81). Wrapping them is the fix above. The same method as the dormant
--    ceiling further down:
--
--   measured   81 calls and 418.0 bytes/pass, three consecutive runs, identical to the decimal.
--   real rise  288 of the 418 bytes are the library's handle:ApplyLevel, a two-mark table per bar
--              (96 x 3) in LibKa0s WidgetsDragHandle. Justified: it is the re-assertion
--              frame-layering-§3 requires, on a settings path, and the payload is not ours to edit.
--   ceiling    442 = 418.0 + 24.
--   margin     Derived, not guessed: one empty table per pass adds 64 bytes here too, and 24 < 64.
--
-- RE-DERIVED 2026-11-01 (FS-AT-FIX). The call count went 81 -> 87 on the move onto S.BarGloss and
-- S.HudFont: each asks its target's GetObjectType before it touches it (LibKa0s P.kind), 2 x 3 bars,
-- and the payload is not ours to edit. Nearly all of the move's 1166 bytes were a fresh opts table per bar, which
-- modules/Display.lua now refills; the byte ceiling did not move.
--
-- RE-PINNED 2026-12-10 (S-8). The 418 -> ~146 drop came when LibKa0s DragHandle minor 9 named its
-- two marks instead of building a table per ApplyLevel, and the ceiling stayed at 442. Then 146.3
-- rose to 436.2 at run 20261209-184144. Bisected (each commit's tree run in isolation) to 73e4d5e,
-- the LibKa0s v1.107.0 re-vendor: DragHandle minor 15 made the gear mark standard, ApplyLevel
-- re-levels it, and the counting layer above did not wrap handle.settings -- the 2552.1 bug again.
--
--   measured   90 calls; 150.2 bytes/pass Retail, 151.3 Forever, three runs each, identical.
--   real rise  +3 calls (one SetFrameLevel per gear mark, frame-layering-§3) and ~3 bytes, the
--              wrapper's one-off memo amortized over 200 passes; 0 bytes per pass in steady state
--              (49.0/pass at 20000 iterations, the ForEachUnit closure). Nothing to remove.
--   ceiling    175 = 151.3 + 24 (the Forever figure, the higher one).
--   margin     unchanged: 24 < 64, the cost of one empty table per pass.
--
-- RE-PINNED 2026-12-14 (AT-2, the 2026-12-13 issue batch). Four per-bar settings each added calls
-- to the pass, measured commit by commit (each tree run in isolation, 200 passes):
--
--   measured   126 calls; 180.2 bytes/pass Retail, 181.3 Forever, two runs each, identical.
--   real rise  +36 calls, all placement the new settings require, x 3 bars: AT-9's SetFrameStrata
--              (90 -> 93), AT-3's PlaceBarBorder, ClearAllPoints + two SetPoint + SetClampRectInsets
--              (-> 105), AT-4's SetReverseFill (-> 108), AT-2's PlaceValueText, the overlay's
--              SetShown, ClearAllPoints, two SetPoint, SetJustifyH, SetWordWrap (-> 126). The bytes
--              rose 150.9 -> 180.2 with them, and none of it is per pass: at 20000 passes the
--              figure is 49.2 before AT-2 and 49.3 after, the ForEachUnit closure as before, so
--              the rise is the counting wrapper's one-off memo of each new method, amortized.
--   ceiling    205 = 181.3 + 24 (the Forever figure, the higher one).
--   margin     unchanged: 24 < 64, the cost of one empty table per pass.
--
-- RE-PINNED 2026-12-14 (AT-8, the 2026-12-13 issue batch). The three heal-absorb bars are three
-- more bars, and this runner enables every bar (the worst case above), so the pass walks six:
--
--   measured   252 calls; 293.1 bytes/pass Retail, 294.2 Forever, at 200 passes.
--   real rise  exactly x2 calls, 126 per three bars, the same per-bar work and nothing else. The
--              bytes rose 181.3 -> 294.2, and none of it is per pass: at 20000 passes the figure is
--              50.5 (49.3 before), the ForEachUnit closure as before, so the rise is the counting
--              wrapper's one-off memo of three more bars' methods, amortized. A default profile
--              ships the heal-absorb bars off, and an off bar early-outs before any of this.
--   ceiling    318 = 294.2 + 24 (the Forever figure, the higher one).
--   margin     unchanged: 24 < 64, the cost of one empty table per pass.
--
-- RE-PINNED 2026-12-17 (REL-FIX, the 2.1.0 release gate). The fade (FF-2, 88eb84e, LibKa0s#98)
-- shows and hides each bar through its fader (NS.ApplyVisibility -> Widgets.FadeSetShown):
--
--   measured   258 calls; 62.6 bytes/pass Retail, 63.7 Forever, at 200 passes after the warm-up.
--   real rise  +6 calls, one per bar: the fader's Show asks IsProtected (a bar attached to a
--              protected frame must not Show in combat) and IsShown where the pass used to make one
--              plain Show. The library's, in libs/, and the combat guard is the point of it.
--   runner     two fixes, neither the addon's cost. (1) The bar's fader is keyed by the raw frame,
--              so the proxy above got a second, spec-less fader built inside the first measured
--              pass (+35 bytes/pass amortized, 328.0 before the fix); the proxy now takes the
--              bar's own spec at setup. (2) CreateBar leaves each bar hidden, so the first pass
--              really shows it (SetAlpha + Show, 12 calls once, the .1 in 258.1); one warm-up pass
--              before the measurement takes that state change out, as a client's bar is shown
--              long before any appearance pass that matters. The warm-up also takes the counting
--              wrapper's one-off memo out, which is why the bytes fell from ~300 to ~63.
--   ceiling    88 = 63.7 + 24 (the Forever figure, the higher one).
--   margin     unchanged: 24 < 64, the cost of one empty table per pass.
--
-- Raise it only by filling in those lines again -- a rise IS the finding.
local APPEARANCE_API_CALLS, APPEARANCE_BYTES_CEILING = 258, 88
local function appearanceOnce()
  NS.ForEachUnit(function(unit) NS.UpdateBarAppearance(unit) end)
end
appearanceOnce()   -- warm-up: the bars come on screen here, outside the measurement (see above)
local appearancePass = measure("appearancePass", 200, appearanceOnce)
assert_(appearancePass.apiPerIter == APPEARANCE_API_CALLS,
  ("appearancePass makes %.1f API calls/pass, expected %d")
    :format(appearancePass.apiPerIter, APPEARANCE_API_CALLS))
assert_(appearancePass.bytesPerIter <= APPEARANCE_BYTES_CEILING,
  ("appearancePass allocated %.1f bytes/pass, over the %d-byte ceiling")
    :format(appearancePass.bytesPerIter, APPEARANCE_BYTES_CEILING))

-- 5. The settings read path. Every appearance read routes through Units.Get, so a regression here
--    multiplies across every other scenario.
local settingsRead = measure("settingsRead", BURST * 10, function()
  NS.Units.Get("target", "barWidth")
end)
assert_(settingsRead.bytesPerIter < 16,
  ("settingsRead allocates %.1f bytes/read; the hot read path must not allocate")
    :format(settingsRead.bytesPerIter))

-- 5b. The class-color background on a target swap (ABT-19). addon:OnUnitSwap repaints the swapped
--     bar's colors on every PLAYER_TARGET_CHANGED, and with useClassColorBg on the background asks
--     core/Data.lua's dimmed palette for the new unit's class. That answer is a per-class constant,
--     so a swap must not allocate a fresh color table for it. Each iteration swaps the target's
--     class (WARRIOR / MAGE) so a per-unit memo could not pass by accident. The ceiling is the
--     settingsRead one: a hot read must not allocate, and one {r,g,b} table costs more than 16.
local savedBgToggle = NS.db.profile.units.target.useClassColorBg
local savedTargetClass = mocks.__classByUnit.target
NS.db.profile.units.target.useClassColorBg = true
local SWAP_CLASSES = { "WARRIOR", "MAGE" }
local bgClassSwap = measure("bgClassSwap", BURST, function(i)
  mocks.__classByUnit.target = SWAP_CLASSES[i % 2 + 1]
  NS.GetBgColor("target")
end)
NS.db.profile.units.target.useClassColorBg = savedBgToggle
mocks.__classByUnit.target = savedTargetClass
assert_(bgClassSwap.bytesPerIter < 16,
  ("bgClassSwap allocates %.1f bytes/swap; the class-color background must not build a table per swap")
    :format(bgClassSwap.bytesPerIter))

-- 6. Probe overhead. The instrumentation must be free when capture is off, or the measurement tool
--    is itself the regression. This compares the same pass with the brackets dormant vs. armed --
--    and the pass is the SHIPPED one (NS.Timer.__doRepaint), so both the outer repaintPass bracket
--    and every per-bar paintBar bracket inside it are on the measured path. Until 2026-10-07 both
--    arms wrapped NS.UpdateAbsorbBar in a test closure, which never reached the outer bracket.
local probeOff = measure("probeOverheadOff", BURST, function()
  NS.Timer.__doRepaint()
end)
NS.Perf.on = true
local probeOn = measure("probeOverheadOn", BURST, function()
  NS.Timer.__doRepaint()
end)
NS.Perf.on = false
-- The relation alone cannot go red the way it matters: if a regression adds allocation to the
-- repaint path itself, BOTH arms rise together and `off <= on + 1` still holds. The dormant arm
-- therefore also carries an ABSOLUTE ceiling.
--
-- RE-BASELINED 2026-10-07 (twice, both on the shipped doRepaint, NS.Timer.__doRepaint).
--
-- First (AT-01): both arms moved off a test closure over NS.UpdateAbsorbBar -- 48.0 bytes/pass
-- under a 72 ceiling, set 2026-09-08, which never reached the outer repaintPass bracket, the
-- `parent` derivation or doRepaint's own fan-out -- and onto the seam. That gate went red at 144.0,
-- and the ceiling was re-derived to 168 = 144.0 + 24. The whole 144.0 was doRepaint's per-pass
-- `function(unit)` closure handed to NS.ForEachUnit, plus the two upvalues it closed over
-- (`painted`, `parent`).
--
-- Second (AT-05): doRepaint now walks NS.Units.LIST with a plain loop, so a coalesced pass
-- allocates no closure. The ceiling came down with the measurement, by the same method:
--
--   measured   0.0 bytes/pass (was 144.0), three consecutive runs of the dormant arm, identical
--              to the decimal in all three. This is allocation ACCOUNTING, not a sampled timing --
--              it does not jitter, which is why a margin here can be small. paintBars (48.0) is
--              now the HEAVIER row: its 48 bytes are its own test closure, not the bars.
--   ceiling    24 = 0.0 + 24.
--   margin     DERIVED, not guessed. The cheapest regression this line exists to catch is one
--              extra table per pass, and that cost was re-measured on this commit rather than
--              assumed: adding a single `{}` to this scenario's body moves the figure
--              0.0 -> 64.0, so one empty table costs 64 bytes/pass under this interpreter.
--              24 < 64, so the smallest allocation anyone can add still trips the ceiling.
--
-- Raise it only by filling in those three lines again -- a rise IS the finding.
local PROBE_OFF_BYTES_CEILING = 24

assert_(probeOff.bytesPerIter <= PROBE_OFF_BYTES_CEILING,
  ("a dormant pass allocated %.1f bytes/iter, over the %d-byte ceiling — the repaint path grew")
    :format(probeOff.bytesPerIter, PROBE_OFF_BYTES_CEILING))
assert_(probeOff.bytesPerIter <= probeOn.bytesPerIter + 1,
  "a dormant bracket allocated more than an armed one — the gating idiom is wrong")
assert_(probeOff.apiPerIter == probeOn.apiPerIter,
  "the probe changed how many API calls a pass makes")

-- ── report ──────────────────────────────────────────────────────────────────────────────────

print(("Ka0s Absorb Tracker \226\128\148 offline perf  (v%s, label '%s')")
  :format(NS.version, opts.label))
print(("%d absorb events coalesced into %d repaint%s")
  :format(BURST, coalesced, coalesced == 1 and "" or "s"))
print()
print(("%-18s %10s %12s %12s %12s"):format("scenario", "iters", "ms/iter", "api/iter", "bytes/iter"))
for _, r in ipairs(results) do
  print(("%-18s %10d %12.5f %12.1f %12.1f")
    :format(r.name, r.iterations, r.msPerIter, r.apiPerIter, r.bytesPerIter))
end
print()
print("timings are for orientation only \226\128\148 compare scenarios within a run, never across machines")

if #failures > 0 then
  print()
  print(("%d assertion%s FAILED:"):format(#failures, #failures == 1 and "" or "s"))
  for _, f in ipairs(failures) do print("  - " .. f) end
end

-- ── frame budgets (performance-§13, LibKa0s#149) ────────────────────────────────────────────
--
-- Every check below goes through the kit's tests/_kit/perf_budget.lua and prints one `budget:` line.
-- Wall clock (`ms`, the largest iteration) is held to the owner's budgets times the kit's machine
-- factor: first open 50 ms, a transition or repaint 16 ms, any other frame 16 ms. The deterministic
-- figures are held strictly to BUDGET_CEIL: bytes allocated (gross, the collector stopped), client
-- API calls, AceGUI widgets acquired, frames created, and per report the lines it wrote. The AceGUI
-- is the kit's MOCK, so the ms is the Lua logic alone; the widget counts carry the in-client cost
-- (the audit's 10-30x estimates rest on them), and a count that grows is the regression this
-- section exists to catch.
--
-- WHAT IS COVERED. The addon opens no standalone window of its own: its HUD is the bars above. The
-- windows it configures are the library's, opened through its own seams: the debug console, the
-- perf panel, the sim step panel and the first-run skin picker (first open and re-open each). Its
-- settings pages are its own building: General (first draw, re-show, each tab), Appearance (first
-- draw, re-show, each tab, the unit picker to each unit) and the main About page. The report verbs
-- that walk SavedVariables or the schema: `/at diagnostics`, `/at list` and `/at profile list`. The
-- two modes, on and off: `/at unlock` (this addon's preview, preview-mode's unlock exception) and
-- `/at lock`, `/at sim start fight` and `/at sim stop`. Not here: the Profiles page (AceDBOptions' rows, not mocked, so it
-- self-skips offline) and the FramePick overlay (the library's hover OnUpdate, nothing built per
-- open). Nothing in the addon is stepped, so there is no B:stepped check.
--
-- THE CEILINGS: measured 2026-12-20 on both kit profiles, the larger of the two, plus about 2%,
-- rounded up (a byte ceiling never below 200, so a 0-byte re-show is not a hair trigger). A count
-- that has to grow moves its row in the same commit, and the commit says why.
--
-- KEPT TABS (2026-12-20, X-1). Both pages keep their tabs now, so each tab and each unit pick has a
-- first-visit row and a `<name>Back` row (a click back, re-shown from the kept body). Six first-visit
-- byte ceilings moved up 1-24% in that commit: a first visit now records the body it builds (the
-- library's figure for the same record: 4.09 -> 4.27 MB on its 190-row tab). No widget, frame or
-- API ceiling moved.
--
-- TIMED (2026-12-20, PL-LK-149). Each settings draw, tab click, unit pick and picker show now runs
-- under NS.TimeOpen, the library's open timer: 3 more API calls (its clock reads) and about 1.1 KB
-- each, so those rows' api and byte ceilings moved with it. reportDiagnostics gained the timing
-- section's lines and, on its first run, the long-frame watch's one frame (made the first time
-- logging goes on in a session).
--
-- IDLE WARM (2026-12-20, X-8). The descriptor's `skinPickerWarm = "idle"`: the picker's first show
-- spends the queued warm and loads no skin face in its own frame, so skinPickerFirstOpen's byte
-- ceiling came DOWN, 452,700 -> 287,400 (measured 443,773 -> 281,893).
--
-- RE-MEASURED (2026-12-20, review). Three first-visit rows had been left loose, far above the
-- larger profile's figure plus 2%: appearanceTabBar 632,600 -> 574,300 (measured 563,024),
-- appearanceTabSizeandposition 539,000 -> 417,400 (409,138) and unitPickTarget 557,500 -> 395,400
-- (387,596). The figures are identical on both kit profiles and from run to run.
--
-- LIBKA0S v1.138.0 (2026-12-22, IR-RV-AbsorbTracker). The re-vendored library (Options 43 and
-- OptionsTabbed 5 among the files a settings page draws through) costs a first visit a little more
-- memory: generalPageFirstOpen 289,100 -> 295,700 (measured 289,820),
-- generalTabWindow 95,400 -> 99,100 (97,110) and appearancePageFirstOpen 452,400 -> 462,100
-- (452,995), each the measured figure plus 2%, identical on both kit profiles. No widget, frame or
-- API ceiling moved.
--
-- STEPPED DIAGNOSTICS (2026-12-22, IR-R-AbsorbTracker, LibKa0s#154). The console opts into
-- `stepReports`, so `/at diagnostics` writes its begin marker in the verb's frame and the other
-- 130 lines a step a frame after it (each iteration's Clear drops the fill). reportDiagnostics'
-- frame came DOWN: bytes 246,900 -> 187,000 (measured 239,673 -> 183,248) and api 399 -> 274
-- (397 -> 268), the larger profile's figure plus 2%. `lines` is the report's whole count, which
-- RunDiagnostics still returns, so it stays.
--
-- LIBKA0S v1.139.0 (2026-12-22, FU-RV-AbsorbTracker). The re-vendored library (OptionsTabbed 6
-- among the files a tab switch draws through) costs the General tab's Behavior switch 32 bytes more:
-- generalTabBehavior 140,900 -> 143,800 (measured 140,932), the measured figure plus 2%, identical
-- on both kit profiles. No widget, frame or API ceiling moved.
--
-- LIBKA0S v1.148.0 (2026-12-28, RV-AT). Two causes, told apart by a run without the new row. The
-- library: each composed row's tooltip works out its default at the hover (160 bytes a row) and its
-- windows read the tool window scale as they show, which moved debugConsoleReopen, simPanelReopen,
-- generalTabMastercontrols, unitPickFocus, reportDiagnostics (4,349 bytes) and reportProfileList. The
-- Window tab's fourth row, Tool window scale: generalTabWindow (97,886 -> 108,726), and it moves a
-- growth of a mock table onto three checks it has nothing to do with, appearancePageFirstOpen
-- (449,579 -> 471,563), appearanceTabTextBack (58,260 -> 91,028) and unitPickTargetheal (390,474 ->
-- 456,336); without the row those three read 449,579 + 2 KB, 58,260 and 390,954. Each ceiling is the
-- measured figure plus 2%, identical on both kit profiles but reportDiagnostics (the larger). No
-- widget, frame or API ceiling moved.
--
-- MODE ENDS (2026-12-31, AT-104, performance-§13). previewStop (measured 16,730 bytes, 250 API calls)
-- and simStop (59,323 and 19) join the two starts, each at the larger profile's figure plus 2%. simStart's api ceiling moved 22 -> 24 (measured 21 -> 23): AT-102's
-- `close = "session"` takes the step window's close mark away as a session starts and gives it back
-- at the stop. Its bytes ceiling came DOWN, 69,200 -> 63,100 (measured 68,213 -> 61,625): the pin
-- added about 1 KB, and a growth of a mock table that fell on simStart now falls on a mode end.
--
-- TEXT'S TWO HEADINGS (2026-12-31, settings review 2026-12-30, D-4). The Text tab draws Font and Placement over
-- its twelve rows: two headings, each with the spacer above and below it, so its first visit makes six more
-- widgets. appearanceTabText's widgets ceiling moved 30 -> 36 (measured 29 -> 35) and its bytes 388,600 -> 449,400
-- (387,586 -> 440,587). A growth of a mock table that used to fall on the click back now falls on that first
-- visit, so appearanceTabTextBack's bytes came DOWN, 92,900 -> 59,700 (91,028 -> 58,516).
--
-- A LINKED UNIT'S PLACE (2026-12-31, settings review 2026-12-30, D-2). unitPickTargetLinked is new: a linked unit
-- draws the notice, Position and Attach (measured 292,088 bytes, 28 widgets), the larger figure plus 2%. The
-- page hands the library two more options (`chrome`, `keepKey`), about 600 bytes a render on every row here, which
-- took four re-shows over: unitPickTargetBack and unitPickFocusBack 78,600 -> 80,500 (78,307 -> 78,902),
-- unitPickTargethealBack and unitPickFocushealBack 78,700 -> 80,700 (78,445 -> 79,092).
local BUDGET_CEIL = {
  debugConsoleFirstOpen            = { bytes = 148800, api = 56, widgets = 0, frames = 18 },
  debugConsoleReopen               = { bytes = 400, api = 0, widgets = 0, frames = 0 },
  perfPanelFirstOpen               = { bytes = 110200, api = 63, widgets = 0, frames = 14 },
  perfPanelReopen                  = { bytes = 7300, api = 0, widgets = 0, frames = 0 },
  simPanelFirstOpen                = { bytes = 347800, api = 150, widgets = 0, frames = 42 },
  simPanelReopen                   = { bytes = 17200, api = 0, widgets = 0, frames = 0 },
  skinPickerFirstOpen              = { bytes = 287400, api = 302, widgets = 6, frames = 22 },
  skinPickerReopen                 = { bytes = 79100, api = 25, widgets = 6, frames = 0 },
  aboutPageFirstOpen               = { bytes = 271100, api = 4, widgets = 27, frames = 0 },
  generalPageFirstOpen             = { bytes = 295700, api = 12, widgets = 23, frames = 7 },
  generalPageReshow                = { bytes = 1900, api = 2, widgets = 0, frames = 0 },
  generalTabBehavior               = { bytes = 143800, api = 5, widgets = 13, frames = 0 },
  generalTabBehaviorBack           = { bytes = 23800, api = 5, widgets = 0, frames = 0 },
  generalTabWindow                 = { bytes = 111000, api = 5, widgets = 8, frames = 0 },
  generalTabWindowBack             = { bytes = 23600, api = 5, widgets = 0, frames = 0 },
  generalTabSkin                   = { bytes = 531500, api = 5, widgets = 49, frames = 0 },
  generalTabSkinBack               = { bytes = 26000, api = 5, widgets = 0, frames = 0 },
  generalTabMastercontrols         = { bytes = 263600, api = 5, widgets = 21, frames = 0 },
  generalTabMastercontrolsBack     = { bytes = 25100, api = 5, widgets = 0, frames = 0 },
  appearancePageFirstOpen          = { bytes = 481000, api = 11, widgets = 40, frames = 6 },
  appearancePageReshow             = { bytes = 200, api = 2, widgets = 0, frames = 0 },
  appearanceTabBar                 = { bytes = 574300, api = 19, widgets = 57, frames = 0 },
  appearanceTabBarBack             = { bytes = 60100, api = 17, widgets = 4, frames = 0 },
  appearanceTabText                = { bytes = 449400, api = 9, widgets = 36, frames = 0 },
  appearanceTabTextBack            = { bytes = 59700, api = 9, widgets = 4, frames = 0 },
  appearanceTabSizeandposition     = { bytes = 417400, api = 5, widgets = 38, frames = 0 },
  appearanceTabSizeandpositionBack = { bytes = 60600, api = 5, widgets = 4, frames = 0 },
  unitPickTarget                   = { bytes = 395400, api = 4, widgets = 40, frames = 0 },
  unitPickTargetBack               = { bytes = 80500, api = 4, widgets = 6, frames = 0 },
  unitPickFocus                    = { bytes = 398500, api = 4, widgets = 40, frames = 0 },
  unitPickFocusBack                = { bytes = 80500, api = 4, widgets = 6, frames = 0 },
  unitPickPlayerheal               = { bytes = 540800, api = 4, widgets = 38, frames = 0 },
  unitPickPlayerhealBack           = { bytes = 60000, api = 4, widgets = 4, frames = 0 },
  unitPickTargetheal               = { bytes = 465500, api = 4, widgets = 40, frames = 0 },
  unitPickTargethealBack           = { bytes = 80700, api = 4, widgets = 6, frames = 0 },
  unitPickFocusheal                = { bytes = 477200, api = 4, widgets = 40, frames = 0 },
  unitPickFocushealBack            = { bytes = 80700, api = 4, widgets = 6, frames = 0 },
  unitPickTargetLinked             = { bytes = 298000, api = 4, widgets = 29, frames = 0 },
  reportDiagnostics                = { bytes = 191900, api = 274, widgets = 0, frames = 2, lines = 135 },
  reportList                       = { bytes = 191400, api = 0, widgets = 0, frames = 0, lines = 292 },
  reportProfileList                = { bytes = 3900, api = 3, widgets = 0, frames = 0, lines = 2 },
  previewStart                     = { bytes = 15400, api = 249, widgets = 0, frames = 0 },
  previewStop                      = { bytes = 17100, api = 255, widgets = 0, frames = 0 },
  simStart                         = { bytes = 63100, api = 24, widgets = 0, frames = 0 },
  simStop                          = { bytes = 60600, api = 20, widgets = 0, frames = 0 },
}

local PB = dofile("tests/_kit/perf_budget.lua")
local budgetOver
do
  -- As tests/run.lua does: the profile's skin, then the settings panel (stashes NS.AceGUI and runs
  -- every settings/<page>.lua builder; Profiles self-skips without AceDBOptions).
  NS.ApplySkinChoice()
  NS.CreateOptionsPanel()

  local AceGUI = mocks.LibStub("AceGUI-3.0", true)
  local H = NS.Helpers

  -- Report lines: every line a `D:Report` body writes (`/at profile list`), counted on the way.
  local reportLines = 0
  do
    local D = NS.DebugLog
    local real = D.Report
    D.Report = function(self, cat, title, fn, ...)
      return real(self, cat, title, function(out, ...)
        return fn(function(line, ...) reportLines = reportLines + 1; return out(line, ...) end, ...)
      end, ...)
    end
  end
  -- Chat lines, for `/at list` (the schema CLI prints to chat) and to keep the slash verbs quiet.
  local chatLines = 0
  local cf = mocks.DEFAULT_CHAT_FRAME
  local savedAdd = rawget(cf, "AddMessage")
  cf.AddMessage = function() chatLines = chatLines + 1 end

  local api = PB.countCalls(mocks)
  local B = PB.new{ counters = {
    api     = api.count,
    widgets = function() return #AceGUI.__created end,
    frames  = function() return framesMade end,
  } }
  local function spec(name, t)
    t = t or {}
    t.ceilings = BUDGET_CEIL[name]
    return t
  end
  local function slash(line) NS.Slash:OnSlash(line) end

  -- ── the library windows this addon configures ──
  B:open("debugConsoleFirstOpen", function() NS.DebugLog:Show() end, spec("debugConsoleFirstOpen"))
  NS.DebugLog:Hide()
  B:frame("debugConsoleReopen", function() NS.DebugLog:Show() end,
    spec("debugConsoleReopen", { iters = 10, setup = function() NS.DebugLog:Hide() end }))
  NS.DebugLog:Hide()

  B:open("perfPanelFirstOpen", function() NS.Perf.ShowPanel() end, spec("perfPanelFirstOpen"))
  NS.Perf.HidePanel()
  B:frame("perfPanelReopen", function() NS.Perf.ShowPanel() end,
    spec("perfPanelReopen", { iters = 10, setup = function() NS.Perf.HidePanel() end }))
  NS.Perf.HidePanel()

  B:open("simPanelFirstOpen", function() NS.Sim.ShowPanel() end, spec("simPanelFirstOpen"))
  NS.Sim.HidePanel()
  B:frame("simPanelReopen", function() NS.Sim.ShowPanel() end,
    spec("simPanelReopen", { iters = 10, setup = function() NS.Sim.HidePanel() end }))
  NS.Sim.HidePanel()

  -- The first-run picker shows only while `skin.pickerSeen` is false; put back after each show.
  local function showPicker()
    local seen = NS.db.profile.skin.pickerSeen
    NS.db.profile.skin.pickerSeen = false
    NS.MaybeShowSkinPicker()
    NS.db.profile.skin.pickerSeen = seen
  end
  B:open("skinPickerFirstOpen", showPicker, spec("skinPickerFirstOpen"))
  NS.HideSkinPicker()
  B:frame("skinPickerReopen", showPicker,
    spec("skinPickerReopen", { iters = 10, setup = function() NS.HideSkinPicker() end }))
  NS.HideSkinPicker()

  -- ── the settings pages ──
  -- Shown the way the client shows one: on screen first, then OnShow (the mock's Show fires none).
  local function show(panel) panel:Show(); panel:__fire("OnShow") end
  local function hide(panel) panel:Hide(); panel:__fire("OnHide") end
  local function pageCtx(pageKey)
    for _, c in ipairs(H.__panels()) do
      if c.pageKey == pageKey and c.scroll then return c end
    end
  end
  -- The strip's buttons in tab order (ctx.__tabKids also holds the content Frame; see
  -- tests/test_realpages.lua). A click is the strip's own OnClick, the library's selectTab.
  local function tabButtons(ctx)
    local out = {}
    for _, f in ipairs(ctx.__tabKids or {}) do
      if f.__frameType == "Button" then out[#out + 1] = f end
    end
    return out
  end
  -- Click tab `i` (by name `label` in the record), from tab `from`. Two checks a tab, since both
  -- pages keep their tabs (LibKa0s OptionsTabbed 4, `keep`; X-1 of the 2026-12-19 perf run): the
  -- first visit, every kept body let go before each iteration (Helpers.ForgetTabs), so each one
  -- builds the tab; and `<name>Back`, a click back onto a tab already visited, which re-shows the
  -- kept body. Until the page kept its tabs, every click was the first visit.
  local function tabCheck(prefix, ctx, labels, i, from)
    local name = prefix .. labels[i]:gsub("%W", "")
    local function click() tabButtons(ctx)[i]:__fire("OnClick") end
    local function back() tabButtons(ctx)[from]:__fire("OnClick") end
    B:transition(name, click, spec(name, { iters = 10, setup = function()
      back(); H.ForgetTabs(ctx)
    end }))
    click(); back()
    B:transition(name .. "Back", click, spec(name .. "Back", { iters = 10, setup = back }))
  end

  local mainPanel = mocks.__mainPanel
  B:open("aboutPageFirstOpen", function() show(mainPanel) end, spec("aboutPageFirstOpen"))
  hide(mainPanel)

  local general = mocks.__subcategories["General"]
  B:open("generalPageFirstOpen", function() show(general) end, spec("generalPageFirstOpen"))
  hide(general)
  -- Re-shown with nothing changed: the audit's row 3 (a ClearScroll and full render every OnShow).
  B:repaint("generalPageReshow", function() show(general) end,
    spec("generalPageReshow", { iters = 10, setup = function() hide(general) end }))
  do
    local ctx = pageCtx("general")
    local labels = { "Master controls", "Behavior", "Window", "Skin" }
    for i = 2, #labels do tabCheck("generalTab", ctx, labels, i, 1) end
    tabCheck("generalTab", ctx, labels, 1, 2)
    tabButtons(ctx)[1]:__fire("OnClick")
  end
  hide(general)

  local appearance = mocks.__subcategories["Appearance"]
  B:open("appearancePageFirstOpen", function() show(appearance) end, spec("appearancePageFirstOpen"))
  hide(appearance)
  B:repaint("appearancePageReshow", function() show(appearance) end,
    spec("appearancePageReshow", { iters = 10, setup = function() hide(appearance) end }))
  do
    local ctx = H.__lastUnitCtx
    local labels = { "Size and position", "Bar", "Text" }
    for i = 2, #labels do tabCheck("appearanceTab", ctx, labels, i, 1) end
    tabCheck("appearanceTab", ctx, labels, 1, 2)
    tabButtons(ctx)[1]:__fire("OnClick")
    -- The unit picker (settings/UnitPanel.lua's Dropdown OnValueChanged): a full RenderUnitPanel.
    -- Each unit from the player, unmirrored, so every one draws its rows (the worst case). Then one
    -- linked unit, which draws the notice, Position and Attach.
    local function pick(unit)
      local dd = ctx.__bannerWidget
      dd.callbacks.OnValueChanged(dd, "OnValueChanged", unit)
    end
    for _, unit in ipairs(NS.Units.LIST) do
      if unit ~= "player" then
        local cfg = NS.db.profile.units[unit]
        local savedMirror = cfg.mirror
        cfg.mirror = false
        local name = "unitPick" .. unit:gsub("^%l", string.upper)
        -- As tabCheck: the first pick (kept bodies let go before each), then a pick back onto a
        -- unit already shown, which the picker's Helpers.ViewSwitch re-shows from its kept tab.
        B:transition(name, function() pick(unit) end,
          spec(name, { iters = 10, setup = function() pick("player"); H.ForgetTabs(ctx) end }))
        pick("player")
        B:transition(name .. "Back", function() pick(unit) end,
          spec(name .. "Back", { iters = 10, setup = function() pick("player") end }))
        pick("player")
        cfg.mirror = savedMirror
      end
    end
    do
      local cfg = NS.db.profile.units.target
      local savedMirror = cfg.mirror
      cfg.mirror = true
      B:transition("unitPickTargetLinked", function() pick("target") end, spec("unitPickTargetLinked",
        { iters = 10, setup = function() pick("player"); H.ForgetTabs(ctx) end }))
      pick("player")
      cfg.mirror = savedMirror
      H.ForgetTabs(ctx)
    end
  end
  hide(appearance)

  -- ── report verbs ──
  -- Each into an emptied console, so every iteration is the same report. `lines` is what it wrote.
  local diagLines = 0
  B:frame("reportDiagnostics", function()
    diagLines = diagLines + (NS.DebugLog:RunDiagnostics() or 0)
  end, spec("reportDiagnostics", { iters = 10, setup = function() NS.DebugLog:Clear() end,
    counters = { lines = function() return diagLines end } }))
  NS.DebugLog:Hide()
  B:frame("reportList", function() slash("list") end, spec("reportList", { iters = 10,
    counters = { lines = function() return chatLines end } }))
  B:frame("reportProfileList", function() slash("profile list") end, spec("reportProfileList", {
    iters = 10, setup = function() NS.DebugLog:Clear() end,
    counters = { lines = function() return reportLines end } }))
  NS.DebugLog:Hide()

  -- ── mode starts and ends (performance-§13: turning test or sim mode on or off is a transition) ──
  -- The preview: `/at unlock` from locked paints every enabled bar's placeholder.
  B:transition("previewStart", function() slash("unlock") end, spec("previewStart", {
    iters = 10, setup = function() slash("lock") end }))
  -- And off: `/at lock` restyles every bar without its handle and hands them back to live data.
  B:transition("previewStop", function() slash("lock") end, spec("previewStop", {
    iters = 10, setup = function() slash("unlock") end }))
  slash("lock")
  -- The sim: `/at sim start fight` holds the bars, opens the step window and plays step one. The
  -- mock fires every queued timer whatever its delay, so the session's 6 h hold expiry is dropped
  -- here (as tests/test_sim.lua does); the start's own work is unchanged.
  do
    local addon = NS.addon
    local realSchedule = addon.ScheduleTimer
    addon.ScheduleTimer = function(self, fn, delay, ...)
      if delay and delay >= 3600 then return {} end
      return realSchedule(self, fn, delay, ...)
    end
    local function stop()
      if NS.Sim:IsActive() then NS.Sim:Stop("stop") end
      NS.ClearPreview()
      NS.Sim.HidePanel()
    end
    B:transition("simStart", function() slash("sim start fight") end, spec("simStart", {
      iters = 10, setup = stop }))
    -- `/at sim stop` mid-session: the hold and the strips go and live data returns. The step window
    -- stays open, as in the client.
    B:transition("simStop", function() slash("sim stop") end, spec("simStop", {
      iters = 10, setup = function() stop(); slash("sim start fight") end }))
    stop()
    addon.ScheduleTimer = realSchedule
  end

  cf.AddMessage = savedAdd
  api.restore()
  budgetOver = B:finish(true)
end

-- ── record ──────────────────────────────────────────────────────────────────────────────────

if opts.out then
  local buckets = {}
  for _, r in ipairs(results) do
    -- Map the scenario table onto the shared bucket shape: `calls` is the iteration count and
    -- `totalMs` / `maxMs` carry the same meaning as in-game, so one reader handles both sources.
    -- No `within`, deliberately: these scenarios are entry points driven one at a time, each timing
    -- only its own loop, so no scenario's total is contained in another's. The record schema treats
    -- a missing `within` as exactly that — a top-level total, safe to sum.
    buckets[r.name] = {
      calls        = r.iterations,
      totalMs      = r.totalMs,
      maxMs        = r.msPerIter,
      apiPerIter   = r.apiPerIter,
      bytesPerIter = r.bytesPerIter,
    }
  end

  local record = {
    schema    = NS.Perf.SCHEMA,
    -- Self-identifying, exactly as BuildRecord's in-game record is: one reader, one shape.
    addon     = "AbsorbTracker",
    source    = "offline",
    version   = NS.version,
    interface = 0,          -- no client involved
    timestamp = os.time(),
    label     = opts.label,
    buckets   = buckets,
    fps       = {           -- fixed shape; an offline run has no frames to sample
      active    = { seconds = 0, frames = 0, avgFps = 0, msPerFrame = 0 },
      suspended = { seconds = 0, frames = 0, avgFps = 0, msPerFrame = 0 },
      deltaMsPerFrame = 0,
    },
    coalescing = { events = BURST, repaints = coalesced },
    failures   = failures,
  }

  local fh, err = io.open(opts.out, "w")
  if not fh then
    io.stderr:write("cannot write " .. opts.out .. ": " .. tostring(err) .. "\n")
    os.exit(2)
  end
  fh:write(NS.Perf.EncodeJSON(record), "\n")
  fh:close()
  print("wrote " .. opts.out)
end

os.exit((#failures == 0 and budgetOver == 0) and 0 or 1)
