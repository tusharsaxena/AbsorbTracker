-- tests/test_surface_parity.lua — every degradation stub carries the whole live surface.
--
-- The addon adopts ten LibKa0s seams — Core, DebugLog, Options, Slash, Launcher, Bus, Schema, Perf,
-- Lifecycle and Widgets — and each of the ten setup files carries a degradation stub for the install where
-- libs/LibKa0s is missing. A stub is a
-- second implementation of somebody else's surface, so it drifts the moment the library grows a
-- member the host starts calling: the live path stays green, and the degraded path raises in
-- exactly the install the stub exists for.
--
-- These cases assert the surface as a SET, in one message per seam, using the kit's
-- T.assertSurfaceParity. Two rules they follow, both from testing-§8:
--
--   * The degraded arm comes from a real load with a partial file list (tests/degraded_env.lua
--     loads the TOC and nothing from libs/), never from a hand-written stub. A hand-stub asserts
--     the test author's typing, not the shipped file.
--   * Where a member is live-only on purpose, it is named in the `ignore` set with the reason,
--     because otherwise a deliberate omission and a bug read identically.
--
-- EVERY LIBRARY-BACKED SEAM BUT PERF CALLS THE KIT'S BY-NAME FORM — assertSurfaceParity(stub, major,
-- ignore), new at kit 15 and vendored by M4-01. What it changes is which keys of the live half get
-- walked: the by-name form compares only Kit.publicMembers, which drops LibStub's own MAJOR, MINOR
-- and MODULES and every `__`-prefixed key. Those are the library talking to itself across its own
-- file boundary — __bannerBand, __layoutTabs, __tabPlacement, __print — and a stub is obliged to
-- carry none of them. Under the four-argument form this file exempted twelve of them BY HAND, and
-- the list grew on every re-vendor that added an internal; libs/LibKa0s/Options.lua's own comment
-- at O.__print states the rule the kit now enforces for us.
--
-- WHERE THE LIVE HALF COMES FROM, and why it is not the obvious place. tests/run.lua registers it
-- with Kit.setSurfaceSource. It has to: five of the stubs mirror an INSTANCE — what
-- `lib:New(descriptor)` returned — and not the library table LibStub answers for the same name.
-- Left to Kit.expose's auto-wiring, which reaches for the mock's LibStub, "LibKa0s-Options-1.0"
-- would resolve a four-member table (LAYOUT, New, PatchAlwaysShowScrollbar, STRINGS) and this case
-- would go red for three reasons that have nothing to do with the stub.
--
-- Core stays on the four-argument form, because it is not a major's surface at all: its two halves
-- are two blocks of one file of ours, and what they have in common is a set of NS names.
--
-- The member lists below are not typed from memory; each case names the grep that produces it.

local T = _G.AT_TEST
local test, assertTrue = T.test, T.assertTrue
local NS = T.NS

local loadDegraded = dofile("tests/degraded_env.lua")

-- ── Core ───────────────────────────────────────────────────────────────────────────────────────

test("parity: the Core stub publishes everything core/CoreSetup.lua publishes live", function()
  -- The live and degraded halves of this seam are two blocks of ONE file, and what they have in
  -- common is the set of names they hang on NS. Derived from the source rather than typed here, so
  -- a publication added to the live half joins this case on the commit that adds it:
  --   grep -nE "^NS\.[A-Za-z_]+ *=" core/CoreSetup.lua
  local f = io.open("core/CoreSetup.lua", "r")
  assertTrue(f ~= nil, "cannot open core/CoreSetup.lua (tests run from the repo root)")
  local src = f:read("*a")
  f:close()

  local live = {}
  local n = 0
  for name in src:gmatch("\nNS%.([A-Za-z_]+)%s*=") do
    if NS[name] ~= nil then live[name] = NS[name]; n = n + 1 end
  end
  assertTrue(n >= 3, "the derivation found only " .. n .. " NS publications in core/CoreSetup.lua " ..
    "— a pattern that matches nothing passes this case without looking at anything")

  local NS2 = loadDegraded()
  T.assertSurfaceParity(live, NS2, "Core stub")
end)

-- ── DebugLog ───────────────────────────────────────────────────────────────────────────────────

test("parity: the DebugLog stub carries the whole live surface", function()
  -- The live half is the LibKa0s-DebugLog-1.0 instance core/DebugLogSetup.lua:123 builds, which
  -- tests/run.lua registers under that name. Read off the built instance rather than the file,
  -- which is the same list as
  --   grep -nE "^function D[:.]|^  [A-Za-z_]+ *= *function" libs/LibKa0s/DebugLog.lua
  -- without a parser.
  local NS2 = loadDegraded()
  T.assertSurfaceParity(NS2.DebugLog, "LibKa0s-DebugLog-1.0", {
    -- The four formatters and the text accessors are live-only ON PURPOSE, and core/DebugLogSetup.lua
    -- says so where the stub is written: nothing in the addon calls them (they are reached only
    -- inside the library's own Add), and hand-copying the exact line format whose seven-way drift
    -- this extraction exists to end is the duplicate testing-§8 most specifically forbids.
    --   grep -nE "DebugLog[.:](FormatPlain|FormatColored|CopyText|Text)" core modules settings
    -- returns nothing.
    "FormatPlain", "FormatColored", "CopyText", "Text",
    -- Test seams the library stamps on the instance when it BUILDS the console window (its
    -- `EnsureFrame`, in libs/LibKa0s/DebugLog.lua). They are on the live instance by the time this case
    -- runs because tests/test_debuglog.lua showed the window; a library-less build has no window to
    -- build, so their absence from the stub is the condition under test, not a gap in it. Single
    -- underscore, so Kit.publicMembers does not filter them — that exclusion is the `__` prefix.
    "_frameForTest", "_toggleClickForTest",
  })
end)

-- ── Options ────────────────────────────────────────────────────────────────────────────────────

test("parity: the Options stub carries every helper the degraded build can reach", function()
  -- The live half is the LibKa0s-Options-1.0 instance the live arm of settings/OptionsSetup.lua
  -- assigns to NS.Helpers, decorated by settings/UnitPanel.lua and settings/About.lua, and
  -- registered under that name by tests/run.lua.
  --   grep -n "Helpers\.[A-Za-z_]" core modules settings   names the addon's call sites.
  local NS2 = loadDegraded()
  T.assertSurfaceParity(NS2.Helpers, "LibKa0s-Options-1.0", {
    -- Layout scalars. A host copy of a library constant is the copy that goes stale, and every
    -- degraded reader of these sits behind an AceGUI a library-less build never gets.
    -- tests/test_optionssetup.lua pins their absence directly, as a measured fact.
    "ROW_VSPACER", "SECTION_HEADING_H", "BUTTON_PAIR_REL", "PADDING_X",
    -- The chrome band's three scalars, new at LibKa0s v1.23.0 (options-ui-§13/§14) and exactly the
    -- same class as the four above: they are lib.LAYOUT's numbers, published so a host that draws
    -- its OWN chrome can measure where the library's band ends. This addon draws one --
    --   grep -rn "CHROME_GAP\|TAB_H\|BANNER_H" core modules settings
    -- names settings/UnitPanel.lua's BANNER_H alone, which sizes the block it hands PageHeader --
    -- and it reads it from inside a render the degraded build never reaches. So a stub copy of
    -- 8 / 37 / 44 would still be three numbers with no reader and one re-vendor to go stale.
    -- tests/test_optionssetup.lua pins their absence beside the other three.
    "CHROME_GAP", "TAB_H", "BANNER_H",
    -- The panel machinery itself. settings/OptionsSetup.lua's stub answers these on NS (a single
    -- honest "the settings panel is unavailable" line) rather than on Helpers, because there is no
    -- panel for them to act on: NS.CreateOptionsPanel / NS.OpenOptionsPanel / NS.RegisterOptionsPage
    -- are the degraded seam and tests/test_optionssetup.lua exercises them there.
    "CreateOptionsPanel", "OpenOptionsPanel", "RegisterOptionsPage",
    "BuildLandingPage", "RefreshScalars", "TextRow",
    -- The AceGUI handle the live panel stashes. There is no AceGUI on the degraded path — that is
    -- the condition, not a divergence.
    "AceGUI",
    -- New at Options minor 8 (libs/LibKa0s/Options.lua's O.RefreshPanel): the library's way for a
    -- host to say "this one page's contents changed" without touching the private dirty flag. This
    -- addon has no call site for it —
    --   grep -rn "RefreshPanel" core modules settings   returns nothing —
    -- and the Slash case below states the rule this follows: a stub member with no caller is a copy
    -- waiting to go stale. It joins the stub on the commit that gives it a caller.
    "RefreshPanel",
    -- New at LibKa0s v1.73.0 (libs/LibKa0s/OptionsDrawer.lua, minor 1): O.Drawer, the drawer row,
    -- exempt under the same rule. Its single roster consumer is QuickComms; this addon has none --
    --   grep -rn Drawer core modules settings   returns nothing --
    -- and the degraded build never reaches it.
    "Drawer",
    -- New at LibKa0s v1.123.0 (libs/LibKa0s/OptionsIconChooser.lua, minor 1; Options minor 39 attaches
    -- it to every instance at lib:New): the icon chooser row and its shared browser lease, exempt
    -- under the same rule. This addon has no icon setting --
    --   grep -rn IconChooser core modules settings   returns nothing --
    -- and the degraded build never reaches a panel to draw one in.
    "IconChooser", "IconChooserLease", "IconChooserStandDown", "IconChooserStandUp",
    "IconChooserIsStoodDown",
    -- New at LibKa0s v1.24.0 (OptionsWidgets 13 / OptionsCompose 1), and exempt under the rule the
    -- RefreshPanel entry above states. The five COMPOSERS this addon does call are in the stub,
    -- hollow, because they must be for the page files to finish loading; these are the members it
    -- does not call, or calls only from a panel build.
    --
    --   * The published CONSTANTS. `grep -rn "FONT_FLAGS\|VISIBILITY_\|CLASS_COLOR_NOTE" core
    --     modules settings` returns nothing: the composers stamp those values onto the rows they
    --     emit, so nothing outside the library ever reads the tables themselves. A stub copy would
    --     be the same class of thing as a stub copy of lib.LAYOUT's numbers, one layer up.
    "CLASS_COLOR_NOTE", "FONT_FLAGS", "FONT_FLAGS_SORT", "VISIBILITY_SORT", "VISIBILITY_VALUES",
    --   * The banner and the secondary strip. The Appearance page's one chrome block is a
    --     PageHeader (settings/UnitPanel.lua) -- options-ui-§14 allows a page ONE block, and this
    --     one carries the Unit picker AND the two page-wide mirror controls, so the picker is built
    --     inside it and PageBanner is never called. No tab of the five holds a list of like
    --     subjects that would earn a sub-strip.
    "PageBanner", "SubTabStrip",
    --   * MASTER_GROUP, the Master controls tab's literal. Its one reader is settings/General.lua's
    --     build(), which a library-less load never reaches (there is no panel to build), and the
    --     stub's composers are hollow (options-ui-§1, anti-pattern #73), so no degraded
    --     row is filed under that group for the literal to name either.
    "MASTER_GROUP",
    -- New at LibKa0s v1.129.0 (OptionsSkinPickerQueue minor 2): the skin notice's cancelable
    -- combat retry. Exempt under the RefreshPanel rule while
    --   grep -rn SkinNoticeArm core modules settings   returns nothing.
    "SkinNoticeArm",
    -- NOT on this list: the six members new at LibKa0s v1.35.0 (Options 18.16.5.3) -- ChoiceGrid,
    -- IdInput, IdList, ResolveId, UnnamedCandidates and ID_NAME_HINT. This addon has no caller for
    -- any of them, so the RefreshPanel rule above would exempt them, but the owner asked for them
    -- inert on every consumer's stub (2026-09-14) and settings/OptionsSetup.lua carries them.
    -- WHAT IS NO LONGER ON THIS LIST, and why the file got shorter rather than laxer. Twelve
    -- `__`-prefixed live members used to be exempted here one at a time -- the six chrome
    -- primitives, __pages, __lastUnitCtx, __releaseSubTabs, __resetTabArtHeight, __tabArtHeight and
    -- __print. Kit.publicMembers drops the whole prefix, so the exemptions are the kit's rule now
    -- instead of this file's typing, and the next internal the library publishes needs no edit
    -- here. The library said as much where it published the last of them: O.__print's own comment
    -- calls it "internal rather than surface" and cites this filter by name.
  })
end)

-- ── Slash ──────────────────────────────────────────────────────────────────────────────────────

test("parity: the Slash stub carries every dispatcher member the addon calls", function()
  -- Both arms are the object settings/Slash.lua builds with SlashLib:New(...) — the library's
  -- instance live, the file's own stub degraded — reached through Sl.__cli, because both are
  -- otherwise file-scope locals. tests/run.lua registers the live one under the major's name.
  --   grep -nE "cli[:.][A-Za-z_]+" settings/Slash.lua   names what the addon actually calls.
  local NS2 = loadDegraded()
  assertTrue(type(NS.Slash.__cli) == "table", "the live dispatcher is published for introspection")
  assertTrue(type(NS2.Slash.__cli) == "table", "and so is the degraded one")
  T.assertSurfaceParity(NS2.Slash.__cli, "LibKa0s-Slash-1.0", {
    -- Live-only, with no call site in this addon: the grep above returns nothing for any of them.
    -- The stub deliberately renders a plain help row instead of re-implementing the library's
    -- header, its coloring or its list builder — LootHistory calls HelpHeader and its stub carries
    -- one; this addon does not, and a stub member with no caller is a copy waiting to go stale.
    "HelpHeader", "HelpRows", "BuildListLines", "CliVersion", "Text",
    -- New at Slash minor 24 (LibKa0s v1.129.0): the perf-hold line for a host's own call site. The
    -- dispatcher prints it itself under the descriptor's isPerfHeld, so the addon has no caller.
    "PerfHeldLine",
  })
end)

-- ── Launcher ───────────────────────────────────────────────────────────────────────────────────

test("parity: the Launcher stub carries the whole live surface", function()
  -- The live half is the LibKa0s-Launcher-1.0 instance core/LauncherSetup.lua builds, which
  -- tests/run.lua registers under that name. Read off the built instance rather than the file:
  --   grep -nE "^  function Lb[:.]" libs/LibKa0s/Launcher.lua
  -- names the same five.
  --
  -- NO `ignore` LIST, and that is the point of this stub rather than an oversight. The other three
  -- seams have live-only members because the library owns formatting and drawing this addon never
  -- calls; the launcher's whole surface is five questions about one button, and core/Data.lua and
  -- core/AbsorbTracker.lua call three of them on the degraded path. A stub short one member would
  -- raise inside the minimap row's own set (NS.SetMinimapShown) — on the very install the stub exists for.
  local NS2 = loadDegraded()
  assertTrue(type(NS2.Launcher) == "table", "core/LauncherSetup.lua publishes NS.Launcher either way")
  T.assertSurfaceParity(NS2.Launcher, "LibKa0s-Launcher-1.0", {})
end)

-- ── Bus ────────────────────────────────────────────────────────────────────────────────────────

test("parity: the Bus stub carries the library's whole surface", function()
  -- The one stub in this file that mirrors the LIBRARY TABLE, not an instance: core/Bus.lua
  -- stands the untracked-target stub in for LibStub("LibKa0s-Bus-1.0") and builds its record
  -- from it either way. tests/run.lua registers the library table under the name. The members it
  -- owes are `New` and `Catalog` (LibKa0s docs/api/Bus/members-1.json). No ignore list: the surface is two
  -- members and core/Bus.lua calls both on the degraded path.
  local NS2 = loadDegraded()
  assertTrue(type(NS2.__busLib) == "table", "core/Bus.lua publishes its stub for this case")
  T.assertSurfaceParity(NS2.__busLib, "LibKa0s-Bus-1.0")
end)

-- ── Schema ─────────────────────────────────────────────────────────────────────────────────────

test("parity: the Schema stub carries the library's lib-level surface", function()
  -- settings/Schema.lua's write-completing stub stands in for LibStub("LibKa0s-Schema-1.0") itself,
  -- primitives included, so NS.ResolvePath / NS.SetPath keep answering on a degraded load.
  -- STRINGS is live-only on purpose: the stub's refusals are the host's own words, not a copy of
  -- the library's constants (the Schema API document, "The degradation stub").
  local NS2 = loadDegraded()
  assertTrue(type(NS2.__schemaLib) == "table", "settings/Schema.lua publishes its stub for this case")
  T.assertSurfaceParity(NS2.__schemaLib, "LibKa0s-Schema-1.0", { "STRINGS" })
end)

test("parity: the Schema stub's instance carries every member of a live instance", function()
  -- The instance surface is not in LibKa0s docs/api/Schema/members-1.json, so the two-table form pins it: the
  -- live NS.SchemaRuntime against the degraded one, member for member. No ignore list: every member
  -- the library's instance answers, the stub answers too (the host trims nothing it could reach).
  local NS2 = loadDegraded()
  T.assertSurfaceParity(NS.SchemaRuntime, NS2.SchemaRuntime, "schema instance vs host stub")
end)

-- ── Perf ───────────────────────────────────────────────────────────────────────────────────────

test("parity: the Perf stub carries every Perf member the addon reaches", function()
  -- NOT the whole-surface form, deliberately. The live half is the LibKa0s-Perf-1.0 instance
  -- core/PerfSetup.lua builds, which publishes far more than the host ever touches (the report,
  -- the panel, the dump, the bucket internals); its three-member stub is honest about carrying only
  -- what the addon calls. An ignore set covering the rest would be most of the instance, and would
  -- need an edit on every re-vendor that grew it. So the case asserts the member set the host
  -- REACHES, derived from the source rather than typed from memory:
  --   grep -rohE '\bPerf[.:][A-Za-z_]+' core modules settings | sort -u
  -- which answers on, Note and OnCommand (and `Perf.lua`, a file name in a comment). The show
  -- ladder asks the stand-down latch, not the Perf instance, so `suspended` is not reached (ABT-18).
  -- Each must be present on BOTH arms, and a function degraded wherever it is a function live —
  -- the kit's two rules, applied to the reached subset. The live arm is the instance NS.Perf; the
  -- degraded arm is the stub a real partial load builds (tests/degraded_env.lua).
  local reached = { "on", "Note", "OnCommand" }
  local NS2 = loadDegraded()
  assertTrue(type(NS.Perf) == "table", "core/PerfSetup.lua publishes the live instance as NS.Perf")
  assertTrue(type(NS2.Perf) == "table", "and publishes its degradation stub under the same name")
  local problems = {}
  for _, k in ipairs(reached) do
    local lv, dv = NS.Perf[k], NS2.Perf[k]
    if lv == nil then problems[#problems + 1] = k .. " is missing live" end
    if dv == nil then
      problems[#problems + 1] = ("%s is missing degraded (live: %s)"):format(k, type(lv))
    elseif type(lv) == "function" and type(dv) ~= "function" then
      problems[#problems + 1] = ("%s is a function live but %s degraded"):format(k, type(dv))
    end
  end
  assertTrue(#problems == 0, "LibKa0s-Perf-1.0: the stub diverges from what the addon reaches in "
    .. #problems .. " place(s) — " .. table.concat(problems, "; "))
end)

-- ── Lifecycle ──────────────────────────────────────────────────────────────────────────────────

test("parity: the Lifecycle stub carries the whole live surface", function()
  -- The live half is the LibKa0s-Lifecycle-1.0 instance core/Lifecycle.lua builds, which
  -- tests/run.lua registers under that name. The addon reaches
  --   grep -rohE 'lifecycle[.:][A-Za-z_]+' core modules settings
  -- Set, IsDown and Holds of it, but the stub mirrors the instance closely enough — it IS a hold
  -- set, so it answers rather than reporting itself missing — that the whole-surface form applies.
  --
  -- NO `ignore` LIST, measured at this commit: the instance publishes name, Hold, Release, Set,
  -- IsHeld, IsDown, Holds, Reevaluate and PrintHolds, and the stub carries all nine. A member the
  -- library adds later lands here as a divergence to either copy or name with its reason.
  local NS2 = loadDegraded()
  assertTrue(type(NS2.lifecycle) == "table", "core/Lifecycle.lua publishes NS.lifecycle either way")
  T.assertSurfaceParity(NS2.lifecycle, "LibKa0s-Lifecycle-1.0", {})
end)

-- ── Widgets ────────────────────────────────────────────────────────────────────────────────────

--- Every member the host reaches of `major` (a name like "Widgets"), derived: the TOC's own files
--- with comments stripped, scanned for `<major>.<k>` and `<major>:<k>`. Sorted.
local function reachedMembers(major)
  local Loader = dofile("tests/_kit/loader.lua")
  local seen, derived = {}, {}
  local pattern = "%f[%w_]" .. major .. "[.:]([%a_][%w_]*)"
  for _, path in ipairs(Loader.tocFiles("AbsorbTracker.toc")) do
    local f = assert(io.open(path, "r"))
    local src = f:read("*a"):gsub("%-%-[^\n]*", "")
    f:close()
    for k in src:gmatch(pattern) do
      if not seen[k] then seen[k] = true; derived[#derived + 1] = k end
    end
  end
  table.sort(derived)
  return derived
end

--- Append to `problems` each of `members` missing on the live arm, missing on the degraded arm, or
--- of a different type on the two.
local function checkArmsCarry(problems, live, degraded, members)
  for _, k in ipairs(members) do
    local lv, dv = live[k], degraded[k]
    if lv == nil then problems[#problems + 1] = k .. " is missing live" end
    if dv == nil then
      problems[#problems + 1] = ("%s is missing degraded (live: %s)"):format(k, type(lv))
    elseif type(lv) ~= type(dv) then
      problems[#problems + 1] = ("%s is a %s live but %s degraded"):format(k, type(lv), type(dv))
    end
  end
end

--- Append to `problems` each `<name>.<field>` that is not a number on an arm of `arms`.
local function checkNumberFields(problems, arms, name, fields)
  for _, field in ipairs(fields) do
    for arm, W in pairs(arms) do
      local t = W and W[name]
      if not (type(t) == "table" and type(t[field]) == "number") then
        problems[#problems + 1] = ("%s.%s is not a number %s"):format(name, field, arm)
      end
    end
  end
end

test("parity: the Widgets stub carries every Widgets member the addon reaches", function()
  -- The Perf case's shape, for the Perf case's reason: LibKa0s-Widgets-1.0 publishes a whole
  -- widget kit (Reorder, the panel helpers, the strip's own internals) and the host reaches two
  -- members of it, so an ignore set covering the rest would be most of the major. core/WidgetsSetup.lua
  -- publishes the live major as NS.Widgets, or a stub carrying exactly what the host reaches:
  --   grep -rohE '\bWidgets[.:][A-Za-z_]+' core modules settings | sort -u
  -- answers DragHandle, DRAG_HANDLE, TEST_STRIP and TestStrip (modules/Bar.lua draws the strip with
  -- the first and anchors it at DRAG_HANDLE.GAP; modules/Display.lua sizes the default stack from
  -- DRAG_HANDLE.HEIGHT and GAP and TEST_STRIP.HEIGHT, the PS-AT review; modules/Bar.lua builds each
  -- bar's docked sim strip with TestStrip, AD-88-AT). reachedMembers re-runs that grep over the TOC's own file list with comments
  -- stripped, so a member the host starts reaching joins this case or turns it red.
  -- AT-6 added the frame picker's four, and AT-100 a fifth, FramePickStop, which the stand-down reaches
  -- through Attach.CancelPick: modules/Attach.lua starts a pick with FramePick, resolves a
  -- stored name with ResolveFrame and checks a point against ANCHOR_POINTS; settings/Appearance.lua
  -- labels the anchor-point dropdowns with ANCHOR_POINT_LABELS.
  -- red under: NS.Widgets unpublished (both arms nil), or a stub missing DRAG_HANDLE or TEST_STRIP.
  -- FF-2 added the fade's four: modules/Bar.lua attaches each bar's Fader, modules/Display.lua
  -- registers the config (RegisterFade), routes the show and hide (FadeSetShown) and asks for a
  -- running fade before a paint sets the alpha (FaderOf). TS-1 (docs/test-sim/2026-12-16) added
  -- FadeShown: modules/Bar.lua's strip hide spares a bar that is fading out, and TS-6 has
  -- modules/Sim.lua's Host.PanelAnchor dock the step panel only beside a bar logically shown.
  local reached = { "ANCHOR_POINTS", "ANCHOR_POINT_LABELS", "DragHandle", "DRAG_HANDLE", "FadeSetShown",
    "FadeShown", "Fader", "FaderOf", "FramePick", "FramePickStop", "RegisterFade", "ResolveFrame",
    "TEST_STRIP", "TestStrip" }
  local derived = reachedMembers("Widgets")
  local want = "ANCHOR_POINTS,ANCHOR_POINT_LABELS,DRAG_HANDLE,DragHandle,FadeSetShown,FadeShown,Fader,FaderOf,"
    .. "FramePick,FramePickStop,RegisterFade,ResolveFrame,TEST_STRIP,TestStrip"
  assertTrue(table.concat(derived, ",") == want,
    "the host reaches exactly " .. want .. " of the Widgets major, derived: "
    .. table.concat(derived, ","))

  local live = T.mocks.LibStub("LibKa0s-Widgets-1.0", true)
  local NS2 = loadDegraded()
  assertTrue(NS.Widgets ~= nil and NS.Widgets == live,
    "core/WidgetsSetup.lua publishes the live major itself as NS.Widgets")
  assertTrue(type(NS2.Widgets) == "table", "and publishes its degradation stub under the same name")
  local problems = {}
  checkArmsCarry(problems, NS.Widgets, NS2.Widgets, reached)
  local arms = { live = NS.Widgets, degraded = NS2.Widgets }
  -- DRAG_HANDLE's two read fields, on both arms: Display adds them at file load.
  checkNumberFields(problems, arms, "DRAG_HANDLE", { "HEIGHT", "GAP" })
  -- TEST_STRIP.HEIGHT, on both arms: Display adds it at file load too (SIM_STRIP_ROOM).
  checkNumberFields(problems, arms, "TEST_STRIP", { "HEIGHT" })
  assertTrue(#problems == 0, "LibKa0s-Widgets-1.0: the stub diverges from what the addon reaches in "
    .. #problems .. " place(s) — " .. table.concat(problems, "; "))
end)

-- ── Sim ──────────────────────────────────────────────────────────────────────────────────────

test("parity: the Sim stub carries every Sim member the addon reaches", function()
  -- The Perf and Widgets cases' shape (ABT-14): modules/Sim.lua publishes the live
  -- LibKa0s-Sim-1.0 session as NS.Sim, or with the library absent an inert seven-member stub, and
  -- the session publishes far more than the host touches. The reached set is derived:
  --   grep -rhoE 'NS\.Sim[:.][A-Za-z_]+' core modules settings | sort -u
  -- answers AddListener, HidePanel, IsActive, IsPanelShown, OnStop, RefreshPanel, RunVerb, Status and Stop (Status
  -- since TS-6, the diagnostics report's sim section; RefreshPanel since TS-1 of
  -- docs/test-sim/2026-12-31, a Bar maximum changed under an open step window). ShowPanel left
  -- the set (and the stub) with ABT-13: the host no longer wraps it, the library's onShown tells it.
  -- AddListener and OnStop are excluded: both are called only inside modules/Sim.lua's live branch,
  -- after Lib:New, so the degraded build never reaches them. Stop joined the derived set with TS-1
  -- (core/AbsorbTracker.lua's OnEnterCombat); NS.SimStop reaches it too, through the local alias
  -- `sim = NS.Sim`, which the grep cannot see. reachedMembers re-runs the
  -- grep over the TOC's own files with comments stripped, so a member the host starts reaching
  -- turns this red until it is listed here (and carried by the stub, or excluded with a reason).
  -- red under: a stub member removed (IsPanelShown, say), or NS.Sim unpublished on either arm.
  local LIVE_ONLY = { AddListener = true, OnStop = true }
  local derived = reachedMembers("NS%.Sim")
  assertTrue(table.concat(derived, ",") == "AddListener,HidePanel,IsActive,IsPanelShown,OnStop,RefreshPanel,RunVerb,Status,Stop",
    "the host reaches exactly these members of NS.Sim, derived: " .. table.concat(derived, ","))
  local reached = {}
  for _, k in ipairs(derived) do
    if not LIVE_ONLY[k] then reached[#reached + 1] = k end
  end

  local NS2 = loadDegraded()
  assertTrue(type(NS.Sim) == "table", "modules/Sim.lua publishes the live session as NS.Sim")
  assertTrue(type(NS2.Sim) == "table", "and publishes its inert stub under the same name")
  local problems = {}
  for _, k in ipairs(reached) do
    local lv, dv = NS.Sim[k], NS2.Sim[k]
    if lv == nil then problems[#problems + 1] = k .. " is missing live" end
    if dv == nil then
      problems[#problems + 1] = ("%s is missing degraded (live: %s)"):format(k, type(lv))
    elseif type(lv) == "function" and type(dv) ~= "function" then
      problems[#problems + 1] = ("%s is a function live but %s degraded"):format(k, type(dv))
    end
  end
  assertTrue(#problems == 0, "LibKa0s-Sim-1.0: the stub diverges from what the addon reaches in "
    .. #problems .. " place(s) — " .. table.concat(problems, "; "))
end)

-- ── Skin (the owner's facade, and the seam's NS members) ─────────────────────────────────────────

test("parity: the degraded Skin facade answers every name the live facade carries", function()
  -- core/SkinSetup.lua: live, NS.Skin is LibKa0s-Skin-1.0's `Skin:For("AbsorbTracker")`; without
  -- the library it is the host's table, whose painting names are no-ops and whose Token / Color
  -- answer nil ("leave the host's"). A facade is per owner and built by `For`, not a major's
  -- lib-level surface, so this is the two-table form, key for key, with nothing ignored: a
  -- vocabulary name the library adds fails here until the stub answers it (LootHistory's case).
  local NS2 = loadDegraded()
  T.assertSurfaceParity(NS.Skin, NS2.Skin, "Skin facade vs host stub", {})
end)

test("parity: the Skin seam publishes the same NS members on both paths", function()
  -- Members from: grep -nE '^\s*function NS\.[A-Za-z_]+|^\s*NS\.[A-Za-z_]+\s*=' core/SkinSetup.lua
  local f = io.open("core/SkinSetup.lua", "r")
  assertTrue(f ~= nil, "cannot open core/SkinSetup.lua (tests run from the repo root)")
  local src = f:read("*a")
  f:close()
  local found, n = {}, 0
  for line in src:gmatch("[^\r\n]+") do
    local key = line:match("^%s*function NS%.([A-Za-z_][A-Za-z0-9_]*)")
      or line:match("^%s*NS%.([A-Za-z_][A-Za-z0-9_]*)%s*=")
    if key and not found[key] then found[key] = true; n = n + 1 end
  end
  assertTrue(found.ApplySkinChoice and n >= 5, "the derivation found " .. n .. " NS members in "
    .. "core/SkinSetup.lua and no NS.ApplySkinChoice -- the file changed shape and this case is now "
    .. "asserting nothing")
  local NS2 = loadDegraded()
  local live, degraded = {}, {}
  for key in pairs(found) do live[key], degraded[key] = NS[key], NS2[key] end
  T.assertSurfaceParity(live, degraded, "Skin seam (NS members)")
end)
