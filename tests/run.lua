-- Headless test runner for Ka0s Absorb Tracker.
-- Run from the repo root:  lua tests/run.lua
--
-- The registry, the assertions, the source loader and the universal WoW-API mock all live in the
-- shared kit under tests/_kit/ (vendored from LibKa0s/testkit — see its README). What stays here is
-- what is genuinely this addon's: the load list, the lifecycle kick, and the suite list.

local Kit        = dofile("tests/_kit/framework.lua")
local Loader     = dofile("tests/_kit/loader.lua")
local buildMocks = dofile("tests/wow_mock.lua")

-- --- build the shared addon environment once (mirrors in-game load + OnInitialize) ---
local mocks = buildMocks()
local NS = {}

Loader.addonName = "AbsorbTracker"

-- The vendored library files, which the TOC pulls in through libs\LibKa0s\LibKa0s.xml and so are
-- invisible to Loader.tocFiles. Derived from that XML rather than re-typed: a hand-kept copy that
-- is short by one file does not raise — the module simply never registers, its degradation stub
-- takes over, and whichever cases never reach it stay green. Loader.xmlFiles returns XML order,
-- directory-prefixed, and raises on a missing XML.
local LIB_FILES = Loader.xmlFiles("libs/LibKa0s/LibKa0s.xml")

-- The addon's own files come from the TOC rather than a copy of it, so this runner cannot drift
-- from what the client actually loads. tests/test_loadorder.lua pins the derivation.
local ADDON_FILES = Loader.tocFiles("AbsorbTracker.toc")

Loader.loadAll(LIB_FILES, NS, mocks)
Loader.loadAll(ADDON_FILES, NS, mocks)

NS:InitDB()
-- The profile's skin (core/SkinSetup.lua), right after the store exists, as in the client.
NS.ApplySkinChoice()

-- Mirror the in-game lifecycle: OnInitialize inits the DB (above), OnEnable builds the settings
-- panel. Building it here is what stashes NS.AceGUI and runs every settings/<page>.lua builder for
-- real, so the schema → AceGUI widget layer is exercised as the client exercises it rather than
-- through hand-called fictions. The Profiles page self-skips: its builder returns nil without
-- AceDBOptions / AceConfigDialog, which are not mocked.
NS.CreateOptionsPanel()

-- Where Kit.assertSurfaceParity's by-name form looks the LIVE half up (kit 15, vendored by M4-01).
-- Registered explicitly, and the explicitness is the point. Kit.expose auto-wires the mock's
-- LibStub for a repo whose stubs mirror LIBRARY TABLES; five of this addon's library-backed
-- degradation stubs mirror an INSTANCE instead -- what `lib:New(descriptor)` returned. Left to the
-- auto-wiring, "LibKa0s-Options-1.0" resolves the four-member library table (LAYOUT, New,
-- PatchAlwaysShowScrollbar, STRINGS) rather than the surface the page files actually call, and
-- tests/test_surface_parity.lua goes red naming three members no stub was ever meant to carry.
--
-- Set BEFORE Kit.expose, which is what makes it stick: expose registers a source only when none is
-- registered yet, precisely so a runner like this one keeps its own.
Kit.setSurfaceSource{
  ["LibKa0s-Options-1.0"]  = NS.Helpers,
  ["LibKa0s-DebugLog-1.0"] = NS.DebugLog,
  ["LibKa0s-Slash-1.0"]    = NS.Slash and NS.Slash.__cli,
  ["LibKa0s-Launcher-1.0"] = NS.Launcher,
  -- The one row whose stub mirrors the LIBRARY TABLE rather than an instance: core/Bus.lua's
  -- untracked-target stub stands in for LibStub("LibKa0s-Bus-1.0") itself (`New`, `Catalog`).
  ["LibKa0s-Bus-1.0"]      = mocks.LibStub("LibKa0s-Bus-1.0", true),
  -- Same shape as Bus: settings/Schema.lua's stub stands in for the library table (SplitPath, Read,
  -- Write, SameValue, New). Its INSTANCE is pinned with the two-table form instead, because the
  -- library's member manifest lists lib-level members only.
  ["LibKa0s-Schema-1.0"]   = mocks.LibStub("LibKa0s-Schema-1.0", true),
  -- An INSTANCE again, like the first four: core/Lifecycle.lua's hold-set stub stands in for what
  -- `lib:New(descriptor)` returned, not for the library table.
  ["LibKa0s-Lifecycle-1.0"] = NS.lifecycle,
}

-- Kit.expose merges `test` and the assertions in, so the key set every existing suite file reads is
-- unchanged by the move to the shared harness.
_G.AT_TEST = Kit.expose{
  NS = NS, mocks = mocks,
  -- What this runner actually fed the loader, so tests/test_loadorder.lua can compare it against a
  -- fresh reading of the TOC (and of the vendored XML) instead of trusting that they still match.
  -- Publishing the lists themselves, rather than leaving the suite to grep this file's source, is
  -- what makes the load lists OBSERVABLE: a runner that spells the derivation differently but loads
  -- the right files must stay green, and one that loads the wrong files must not.
  loadedAddonFiles = ADDON_FILES,
  loadedLibFiles   = LIB_FILES,
  -- A RAW write into the active profile: no row lookup, no onChange, no announce, no [Set] line.
  -- For a case that has to change a stored value behind the seam's back ("as if /at set had run
  -- earlier") or seed a fixture. The addon itself has no such writer: since LibKa0s-Schema-1.0 every
  -- write goes through NS.SetByPath (architecture-§5), which is why this lives in the harness.
  rawSet = function(path, value) NS.SetPath(NS.db.profile, path, value) end,
  -- The kit's secret-value simulator (tests/_kit/secrets.lua) -- T.secret, T.isSecret, T.reveal --
  -- is NOT threaded here: Kit.expose publishes it itself since kit revision 73 (LG-12), for the
  -- cases that hand a Retail combat read to a render path (test-sim 2026-12-09 TS-3, TS-5).
}

-- The facts the kit's diagnostics contract runs against (tests/_kit/test_diagnostics_contract.lua):
-- the brand both markers carry, the one door every verb comes through, the live console, and the
-- two switches the contract flips. `setDisabled` writes `enabled` through NS.SetByPath, the seam
-- `/at disable` and the Master-controls checkbox use, so its onChange moves the stand-down latch
-- and the dispatcher's gate sees exactly what a player's disabled addon shows it. `setDebug` writes
-- the session flag directly, with no chat line. No `retired`: this addon never shipped another name
-- for the report.
Kit.diagnostics = {
  brand       = NS.Constants.BRAND,
  dispatch    = function(line) NS.Slash:OnSlash(line) end,
  console     = function() return NS.DebugLog end,
  setDebug    = function(on) NS.State.debug = on and true or false end,
  setDisabled = function(off) NS.SetByPath("enabled", not off) end,
}

-- The typed-value gate (kit revision 50, tests/_kit/test_skin_values.lua).
Kit.skinValues = {}

-- The skin-switch test (kit revision 50, tests/_kit/test_skin_switch.lua): what this addon paints.
-- The bars are NS.bars, and every look on them comes from the one appearance pass, so `paint` runs
-- it. The strip, the console and the perf panel are the library's, painted for this owner. The
-- settings rows are not listed: the mock's AceGUI frames draw nothing, so a surface there reports
-- no setter at all; tests/test_skin_tools.lua pins their owner, and they carry no paint of ours.
--
-- A BAR ON THE PAINT RECORDER, WITH MEDIA THAT MOVE (kit revision 58, SD-SK-AT). The family check
-- asks every StatusBar to draw its fill and move it on a switch, and `expect = "texture"` asks a
-- surface to move its texture on its own, not pass on its tint (the audit's U-5). Two things in
-- the base harness hide that: mock_base.lua answers CreateTexture and CreateFontString with the
-- frame itself and has no StatusBar fill, and with no LibSharedMedia every key fetches
-- C.FALLBACK_TEXTURE, so the fill draws one path under every skin. So each bar surface builds a
-- fresh player bar on the kit's paint recorder (tests/_kit/mock_paint.lua, as test_skin_flip.lua's
-- gloss cases do), swapped in as NS.bars.player so the one appearance pass and the looks listener
-- paint it, with a LibSharedMedia fake answering every key with a path of its own. `reset` puts
-- the real bar, the base CreateFrame and the LibStub back after every surface.
local fixture

local function fakeLSM()
  local function path(mtype, key) return "Fake\\" .. tostring(mtype) .. "\\" .. tostring(key) end
  return {
    Fetch     = function(_, mtype, key) return key ~= nil and path(mtype, key) or nil end,
    HashTable = function() return {} end,
    List      = function() return {} end,
    Register  = function() return true end,
  }
end

local function undoFixture()
  local f = fixture
  if not f then return end
  fixture = nil
  NS.bars.player = f.real
  local Skin = mocks.LibStub("LibKa0s-Skin-1.0", true)
  if Skin and f.bar then
    for _, region in ipairs({ f.bar, f.bar.statusBar, f.bar.border, f.bar.valueText, f.bar.handle,
      f.bar.simStrip }) do
      if region then Skin:Untrack(region) end
    end
  end
  if f.bar then f.bar:Hide() end
  mocks.LibStub = f.libStub
  NS.ClearLSMCache()
  rawset(_G, "CreateFrame", f.createFrame)
  f.restorePaint()
end

local probeBars = 0

--- A fresh player bar on the paint recorder, the live NS.bars.player until `reset`.
local function paintedBar()
  undoFixture()
  local f = { real = NS.bars.player, libStub = mocks.LibStub, createFrame = rawget(_G, "CreateFrame") }
  f.restorePaint = dofile("tests/_kit/mock_paint.lua")(mocks)
  fixture = f
  local lsm, savedLibStub = fakeLSM(), mocks.LibStub
  mocks.LibStub = setmetatable({}, {
    __index = savedLibStub,
    __call = function(_, name, silent)
      if name == "LibSharedMedia-3.0" then return lsm end
      return savedLibStub(name, silent)
    end,
  })
  NS.ClearLSMCache()
  rawset(_G, "CreateFrame", mocks.CreateFrame)
  probeBars = probeBars + 1
  f.bar = NS.CreateBar("player", "AbsorbTrackerSkinSwitchProbe" .. probeBars)
  rawset(_G, "CreateFrame", f.createFrame)
  f.bar:Show()
  NS.bars.player = f.bar
  NS.UpdateBarAppearance("player")
  return f.bar
end
local function setCompanions(on, ...)
  for _, unit in ipairs(NS.Units.LIST) do
    local cfg = NS.db.profile.units[unit]
    for _, key in ipairs({ ... }) do cfg[key] = on end
  end
end

local function barSurface(name, pick, expect, ...)
  local keys = { ... }
  return {
    name      = name,
    expect    = expect,
    build     = function() return pick(paintedBar()) end,
    paint     = function() NS.UpdateBarAppearance("player") end,
    companion = function(on) setCompanions(on, unpack(keys)) end,
  }
end

Kit.skinSwitch = {
  owner = "AbsorbTracker",
  skin  = function() return mocks.LibStub("LibKa0s-Skin-1.0") end,
  -- After every surface: the real bar and the base mock back, and a shown picker taken down.
  reset = function()
    undoFixture()
    NS.HideSkinPicker()
  end,
  surfaces = {
    -- The fill is a data fill in the skin's `bar.texture`, the background's backdrop `bgFile` the
    -- same texture and the border's backdrop `edgeFile` the skin's `bar.borderStyle`, all three
    -- `expect = "texture"`. The kit's family check proves the fill's own texture moves, but not
    -- the two backdrop files: it walks the background surface's children, so the fill moving passes
    -- it, and it reads the border's SetBackdrop whole, so the skin's `bar.borderSize` moving edgeSize
    -- passes it. tests/test_skin_hud.lua pins bgFile and edgeFile on their own ("the background's
    -- bgFile and the border's edgeFile follow the skin on their own").
    barSurface("a bar's fill", function(b) return b.statusBar end, "texture",
      "barColorFromSkin", "barTextureFromSkin"),
    barSurface("a bar's background", function(b) return b end, "texture",
      "bgColorFromSkin", "barTextureFromSkin"),
    barSurface("a bar's border", function(b) return b.border end, "texture",
      "borderColorFromSkin", "borderFromSkin"),
    barSurface("a bar's value text", function(b) return b.valueText end, nil,
      "fontColorFromSkin", "fontShadowFromSkin", "fontFromSkin"),
    { name = "a bar's drag strip", build = function() return paintedBar().handle end },
    -- The bar's docked cyan SIM strip (modules/Bar.lua buildSimStrip), the library's TestStrip built
    -- for this owner: its wash is `strip.sim`, the library's meaning color whose legibility a skin
    -- moves (skinning-§7), and its line `text.accent`.
    { name = "a bar's sim strip", build = function()
      local strip = paintedBar().simStrip
      strip:Show()
      return strip
    end },
    -- Library windows, opened by the host's own seams and painted for this owner.
    { name = "the debug console", build = function()
      NS.DebugLog:Show()
      return NS.DebugLog._frameForTest
    end, reset = function() NS.DebugLog:Hide() end },
    { name = "the perf panel", build = function()
      NS.Perf.ShowPanel()
      return NS.Perf.__panel()
    end, reset = function() NS.Perf.HidePanel() end },
    -- The sim step panel (modules/Sim.lua), LibKa0s-Sim-1.0's window built for this owner.
    { name = "the sim step panel", build = function()
      NS.Sim.ShowPanel()
      for _, f in ipairs(mocks.__shownFrames()) do
        if f.__name == "AbsorbTrackerSimPanel" then return f end
      end
    end, reset = function() NS.Sim.HidePanel() end },
    -- The first-run skin picker (core/SkinSetup.lua), the library's window for this owner; the
    -- profile's `skin.pickerSeen` is put back so the run does not mark the picker seen.
    { name = "the skin picker", build = function()
      local seen = NS.GetSetting("skin.pickerSeen")
      NS.db.profile.skin.pickerSeen = false
      local frame = NS.MaybeShowSkinPicker()
      NS.db.profile.skin.pickerSeen = seen
      return frame
    end },
  },
}

-- --- load test suites (order is load-order-sensitive; keep it) ---
--
-- `dir` is given explicitly, so Kit.run calls Kit.assertSuiteInventory before it loads anything:
-- a tests/test_*.lua that is on disk but missing from this list, or listed here but not on disk,
-- takes the run down instead of running zero cases in silence.
Kit.run{
  dir = "tests/",
  suites = {
    "test_loadorder",
    "test_schema",
    -- The per-row invariants, peeled out of test_schema (AT-103).
    "test_schema_integrity",
    -- Item 020's guard: every stored path, default and range as they stood before the layout pass.
    "test_layoutguard",
    "test_database",
    -- ATF-02: what a new profile starts with and what an existing one keeps (ladder v11).
    "test_profiledefaults",
    "test_units",
    "test_envsetup",
    "test_coresetup",
    "test_mediasetup",
    "test_debuglog",
    "test_slash",
    "test_timer",
    "test_perf",
    "test_visibility",
    -- FF-2: the fade (LibKa0s#98): the Window tab, the config getter, the bars through the fader.
    "test_fade",
    "test_bus",
    "test_data",
    "test_display",
    -- The unlocked placeholder, the value hold and the lock, peeled out of test_display (AT-103).
    "test_display_preview",
    "test_draghandle",
    -- frame-layering: where each bar frame sits, read through the kit's opt-in layer recorder.
    "test_layers",
    -- AT-3: the Border offset, its getter, the border's placement and the handle's extent.
    "test_border_offset",
    -- AT-4: the Fill direction, its getter, the pass and the placeholder reversing the fill.
    "test_fill_direction",
    -- AT-15: the Bar maximum, its getters, the paint, the hold, the sim and the rows.
    "test_bar_max",
    -- AT-2: the Text position and offsets, their getters and the value text's placement.
    "test_text_position",
    "test_helpers",
    -- Peeled out of test_helpers near the layout-§1 cap (R-14). Straight after it: its first case
    -- asserts the Appearance page has not rendered yet, so nothing earlier may fire that OnShow.
    "test_panelpages",
    -- Its mirror half, peeled out when test_panelpages entered the layout-§1 1000-1500 band;
    -- straight after it, so the Appearance page those cases reach is the one it already opened.
    "test_panelmirror",
    -- ATF-01: the Unit picker across every profile event, under a pooled AceGUI. Straight after
    -- the two Appearance-page suites, on the page they already opened.
    "test_profilepanel",
    -- ATF-03: Appearance > Size and position > Position, on the same page.
    "test_positionrows",
    -- AT-6: a bar attached to another frame, its rows, the pick, the resolve and the drop.
    "test_attach",
    -- Attach to frame as the library's save box (LibKa0s v1.151.0): what unsaved text is kept for.
    "test_savebox",
    "test_launcher",
    "test_launcher_skin_entry",
    "test_optionssetup",
    "test_slashcmds",
    -- /at enable, /at disable and the disabled gate, peeled out of test_slashcmds in the layout-§1
    -- band. Straight after it, so its cases keep their place in the run.
    "test_slashgate",
    -- The /at profile sub-dispatcher, peeled out of test_slashcmds near the layout-§1 cap. Straight
    -- after it, where those cases ran before the split.
    "test_slashprofile",
    -- Peeled out of test_slashcmds when that file crossed the layout-§1 cap; it runs
    -- straight after its sibling so the two halves stay adjacent in a red.
    "test_perfcmds",
    -- The value hold, `/at debug hold`, moved out of test_slashcmds with the verb it drives (it
    -- was the `test` verb). Straight after the other two halves of the slash surface.
    "test_debughold",
    -- `/at sim` (SF-AT-2), beside the other slash halves.
    "test_sim",
    -- AD-88-AT: the sim's cyan strip docked on each bar's top edge, straight after the sim.
    "test_sim_strip",
    -- FB2-AT-01: every start path shows the step window (LibKa0s v1.113.0, decision D2).
    "test_sim_start_panel",
    -- FB2-AT-01: no named sample person outside the library (decision D1, LibKa0s#104).
    "test_sample_names",
    "test_widgets",
    -- The real pages' OnShow cases, peeled out of test_widgets in the layout-§1 band. Straight after
    -- it, so its cases keep their place in the run.
    "test_realpages",
    -- The LibKa0s-Skin-1.0 seam (AT-01). After test_realpages, which leaves General built and parked
    -- on its first tab; it parks the page there again and puts the skin back on Ka0s Default.
    "test_skinsetup",
    -- The HUD bars follow the skin (AT-03): companions, getters, repaint, the v6 reset. After
    -- test_skinsetup, on the Ka0s Default it leaves applied.
    "test_skin_hud",
    -- The colors and shadow, and the one per-profile step (FS-AT-FLIP).
    "test_skin_flip",
    -- FB-AT-01: class -> skin -> swatch, and the preview's stand-in class. After test_skin_flip.
    "test_color_ladder",
    -- The first-run skin picker (AT-04): when it shows, its spec, the real window. After
    -- test_skin_hud; it leaves the skin on Ka0s Default and the picker down, unseen.
    "test_skin_picker",
    -- The picker's eye (R6-PV): spec.preview in unlock mode, driving the real lock. After
    -- test_skin_picker; it leaves the picker down, unseen, and the bars unlocked.
    "test_skin_picker_preview",
    -- The AceGUI rows this addon acquires and the tool surfaces on the skin (AT-04). After
    -- test_skin_picker; it leaves the Scope on its defaults.
    "test_skin_tools",
    -- The one-time skin notice (ABT-1): its combat wait is a tracked bus target a stand-down drops.
    -- After test_skin_tools; it puts the claim and db.global.skinNotice back.
    "test_skin_notice",
    -- Kept tabs (X-1 of the 2026-12-19 perf run): shows and hides General and Appearance, and puts
    -- each back on its first tab, the player picked.
    "test_kepttabs",
    -- The in-game open timer (PL-LK-149): the labels, the diagnostics section, the long-frame watch.
    "test_timing",
    -- The display-glyph guard (AT-02, kit revision 45): reads source only, so it can sit anywhere.
    "test_glyphs",
    "test_docs",
    { name = "test_prose", dir = "tests/_kit/" },
    "test_ltrap",
    "test_surface_parity",
    "test_vendor_sync",
    "test_lintconfig",
    -- events-frames-taint-§1: the SafeRegister helpers. Straight before test_disabled, and it
    -- puts the full registration set back, because test_disabled compares registration sets.
    "test_events",
    -- slash-commands-§7's conformance suite. Last of this addon's own, because it drives the
    -- addon through OnEnable and a full disable/enable cycle on the SHARED environment: run
    -- earlier, its stand-downs would be another suite's mysteriously empty registration set.
    "test_disabled",
    -- debug-logging-§14: this addon's half of the diagnostics report (the DX-AT sections, the
    -- command surface, the library-absent arm), then the kit's shared dispatcher contract (revision
    -- 27), wired through Kit.diagnostics above. Both after test_disabled, because both drive the
    -- addon through the disabled state and put it back.
    "test_diagnostics",
    -- The debug log's coverage and quiet steady state (debug-logging-§8, §9). After
    -- test_diagnostics, on the shared environment: it takes the addon down and back up.
    "test_debugcoverage",
    { name = "test_diagnostics_contract", dir = "tests/_kit/" },
    -- Shipped in the kit, so every consumer inherits the gate instead of re-typing it; the
    -- inventory assertion goes red in any repo that vendors it and leaves it undeclared.
    { name = "test_eol", dir = "tests/_kit/" },
    -- layout-§1's 1500-line cap, gated against the census under docs/ARCHITECTURE.md's
    -- Documented deviations. No Kit.layoutCap opts: the hub is the default and nothing here
    -- is generated data, so there is no exempt set to hand it.
    { name = "test_layout_cap", dir = "tests/_kit/" },
    -- automated-tests-§3: the sighted complexity gate (kit revision 35). Pins the sanitizer the
    -- runner's complexity suite measures through, and the parity reader that fails a blind run.
    { name = "test_lizard_sighted", dir = "tests/_kit/" },
    -- skinning-§1: the typed-value gate and the skin-switch test (kit revision 50, FS-AT-GATE).
    { name = "test_skin_values", dir = "tests/_kit/" },
    { name = "test_skin_switch", dir = "tests/_kit/" },
    { name = "test_client_globals", dir = "tests/_kit/" },
    -- toc-file-§5 (kit revision 68): every core\, modules\ or settings\ path a root TOC comment
    -- names resolves to a tracked file. Kit 68's inventory fails until this suite is declared.
    { name = "test_toc_paths", dir = "tests/_kit/" },
    -- performance-§14 (kit revision 78): no ForeverDB load outside the library's gate and scheduler.
    -- This addon reads no large data, so it passes by finding no load (DEPENDENCIES.md, Large data).
    { name = "test_foreverdb_loads", dir = "tests/_kit/" },
  },
}
