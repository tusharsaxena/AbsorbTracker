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

os.exit(#failures == 0 and 0 or 1)
