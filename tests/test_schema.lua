local T = _G.AT_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

-- The type-aware parser is LibKa0s-Slash-1.0's now (`lib.ParseValue`), and its cases live in that
-- repo's tests/test_slash.lua — the bool vocabulary, the clamp, the case-sensitive enum, the
-- 0-255 color rescale and the unknown-type message. Keeping copies here would be two places to
-- fix one bug, which is what testing-§8 forbids.

test("FormatSchemaValue formats by type", function()
  assertEqual(NS.FormatSchemaValue({ type = "bool" }, true), "true")
  assertEqual(NS.FormatSchemaValue({ type = "bool" }, false), "false")
  assertEqual(NS.FormatSchemaValue({ type = "number", fmt = "%d px" }, 200), "200 px")
  assertEqual(NS.FormatSchemaValue({ type = "number" }, 3), "3")
  assertEqual(NS.FormatSchemaValue({ type = "color" }, { r = 1, g = 0, b = 0, a = 1 }),
    "{1.00, 0.00, 0.00, 1.00}")
end)

test("SchemaForPage keeps groups in registration order, which IS the Appearance tab strip",
  function()
  -- Filtered to one unit so the three units' rows don't interleave when checking group order.
  -- RenderTabbedSchema takes one tab per distinct `group` in declaration order, and the page keeps
  -- its skipRender-only groups off the strip with `untabbedSkipRender` (OptionsTabs minor 8): Unit,
  -- the per-unit enables settings/General.lua declares first (settings rework 2026-12-09, D2), and
  -- on target and focus Link. The whole list, in order, not just the first ones -- a run that ends
  -- where the assertions stop is a run that can grow a tab nobody named. Since the settings rework
  -- (D1) Size and Position lead on their own tab, so the strip a player sees is
  -- [ Size and position ][ Bar ][ Text ] and the page opens on Size and position;
  -- tests/test_realpages.lua pins the drawn strip itself.
  -- red under: declaring Bar's rows before Size and position's, or the enables moving off the page.
  local rows = NS.SchemaForPage("appearance", "player")
  local order, seen = {}, {}
  for _, r in ipairs(rows) do
    if r.group and not seen[r.group] then
      seen[r.group] = true
      order[#order + 1] = r.group
    end
  end
  local want = { "Unit", "Size and position", "Bar", "Text" }
  assertEqual(#order, #want, "unexpected group count on the Appearance page")
  for i, name in ipairs(want) do
    assertEqual(order[i], name, "Appearance tab " .. i)
  end
end)

-- The three tabs' subsections, in reading order and each contiguous (options-ui-§7, §16;
-- XC-19). Contiguity is the half that matters: SchemaForPage sorts a group's rows by `order`, so a
-- subsection whose orders overlap another's interleaves with it and the flow engine prints its
-- heading twice. Size and position runs Size, Position, then Layer (options-ui-§16's "Size and position";
-- Position straight under Size, as the owner's ATF-03 ask of 2026-11-23 put it; settings rework
-- 2026-12-09, D1). Bar runs the composed bar block as Fill, then Background (L04) and Border
-- (L-new2), options-ui-§16's "One tab per styled surface".
-- Text runs the composed font block as Font, then Placement, the text's position and its two offsets
-- (settings review 2026-12-30, D-4; options-ui-§7, §13).
-- red under: two subsections' `order` ranges overlapping, a subgroup renamed, or one moved to the
-- other tab.
test("Size and position runs Size, Position, Attach, Layer; Bar runs Fill, Background, Border; Text runs Font, Placement; each contiguous", function()
  local want = {
    -- Layer holds the one Frame strata row (AT-9), kept as a subsection by options-ui-§16.
    -- Attach (AT-6) sits between Position and Layer: the frame a bar sits on and both anchor points.
    ["Size and position"] = { "Size", "Position", "Attach", "Layer" },
    ["Bar"]               = { "Fill", "Background", "Border" },
    ["Text"]              = { "Font", "Placement" },
  }
  for _, unit in ipairs(NS.Units.LIST) do
    local runs = { ["Size and position"] = {}, ["Bar"] = {}, ["Text"] = {} }
    for _, r in ipairs(NS.SchemaForPage("appearance", unit)) do
      local tabRuns = runs[r.group]
      if tabRuns and tabRuns[#tabRuns] ~= r.subgroup then tabRuns[#tabRuns + 1] = r.subgroup end
    end
    for tab, names in pairs(want) do
      assertEqual(#runs[tab], #names, unit .. ": " .. tab .. " tab subsection runs")
      for i, name in ipairs(names) do
        assertEqual(runs[tab][i], name, unit .. ": " .. tab .. " subsection " .. i)
      end
    end
  end
end)

-- The page -> tab -> row-count partition, as designed. This is the case that catches a row drifting
-- into the wrong tab: a moved row leaves one count short and lands another one over, and neither
-- shows up in a test that only asserts the tab NAMES.
--
-- Counts are per unit for the Appearance page (it renders one unit at a time behind the banner) and
-- unfiltered for General (it renders with ctx.unit nil). The player has no mirror row, so its
-- Appearance page has no Link group; its Unit group is the one skipRender enable the band draws.
test("the page -> tab -> row-count partition is the designed one", function()
  local want = {
    -- Master controls is FIRST and holds exactly the eight schema rows options-ui-§15 entitles this
    -- addon to: enable, general visibility, master scale, master alpha, lock frame, sim mode,
    -- debug console, minimap button. NOT test mode: §15 exempts an addon whose unlocked view already is its
    -- preview, which this one is, and that row here would be the duplicate switch anti-pattern #80
    -- names. The minimap row is the one that ARRIVED (launcher-§3, compose minor 7) -- it is
    -- unconditional for every addon, which is why it takes the column Test mode would have paired
    -- beside. The two resets are the tab's closing BUTTON PAIR rather than rows, so they are not
    -- counted here -- tests/test_realpages.lua is what pins them onto this tab. The eighth is Sim
    -- mode (R6-SIM, OptionsCompose minor 19), a session row beside Lock frame, where Test mode
    -- would have sat.
    -- Behavior is the two rows it draws, the throttle (Performance) and the step delay
    -- (Simulator). The per-unit enables left it for the Appearance page's Unit group (settings
    -- rework 2026-12-09, D2).
    -- Appearance is the Skin tab's group (AT-01): seven skip-render rows the library's
    -- O.AppearanceTab draws as its own controls, the host tab keyed by this group's name.
    -- Window is the fade's three (FF-2, LibKa0s#98) and Tool window scale (LibKa0s#167): the library's O.FadeRows.
    { page = "general", unit = nil,
      tabs = { { "Master controls", 8 }, { "Behavior", 2 }, { "Window", 4 }, { "Appearance", 9 } } },
    -- Unit is the player's enable (skipRender, drawn in the band, no tab). Size and position is
    -- Size 2 + Position 2 (ATF-03; settings rework D1) + Attach 3 (AT-6) + Layer 1 (AT-9), Bar is Fill 9 + Background 3 + Border 6
    -- (item 020; Border offset, AT-3; Fill direction, AT-4; Bar maximum and its two value rows,
    -- AT-15), and Text the font block's six plus one: Fill, Border and Text each end on their
    -- "Use the skin's ..." companion (AT-03), Text then the Text position row and its two offsets (AT-2).
    { page = "appearance", unit = "player",
      tabs = { { "Unit", 1 }, { "Size and position", 8 }, { "Bar", 21 }, { "Text", 12 } } },
  }
  for _, page in ipairs(want) do
    local counts, order, seen = {}, {}, {}
    for _, r in ipairs(NS.SchemaForPage(page.page, page.unit)) do
      if r.group then
        if not seen[r.group] then
          seen[r.group] = true
          order[#order + 1] = r.group
        end
        counts[r.group] = (counts[r.group] or 0) + 1
      end
    end
    assertEqual(#order, #page.tabs, page.page .. ": unexpected tab count")
    for i, spec in ipairs(page.tabs) do
      assertEqual(order[i], spec[1], page.page .. " tab " .. i)
      assertEqual(counts[spec[1]], spec[2], page.page .. " / " .. spec[1] .. " row count")
    end
  end
end)

-- The two-visible-control rule (options-ui-§13, PROMPT Step 1): a tab holding fewer than two
-- visible controls is not a subject, it is a click that reveals one checkbox. Merge it into the tab
-- whose subject contains it.
--
-- NO TAB IS EXEMPT. General > Behavior was, by the owner's item 020 ruling, while it drew the one
-- Bar update interval (seconds) slider; the Simulator's step delay (SG-AT-1, dcd01cb) is its second
-- drawn row, so the exemption fell away with its trigger and docs/recorded-decisions.md retires the
-- row (ABT-8). The Appearance page's bespoke chrome -- the Unit banner, the enable box, and the link
-- checkbox and "Copy from Player" button -- sits in the band above the strip, so none of it props up
-- a tab. Any future exemption is named in EXEMPT with its reason and a Documented deviations row --
-- never by dropping the assertion or lowering the 2.
--
-- Counted the way the strip is DRAWN, one page-and-unit at a time: NS.Schema as a whole would show
-- every Appearance tab at three times its size (once per unit) and a genuinely one-row tab would
-- read as three and pass.
-- red under: a tab losing rows until one is left, or a new one-row group.
test("no tab holds fewer than two visible controls", function()
  local EXEMPT = {}   -- { ["<tab>"] = "<why>" }; empty since ABT-8
  local views = { { "general", nil } }
  for _, unit in ipairs(NS.Units.LIST) do
    views[#views + 1] = { "appearance", unit }
  end

  local sawTab = false
  for _, view in ipairs(views) do
    local page, unit = view[1], view[2]
    local counts, order, seen = {}, {}, {}
    for _, r in ipairs(NS.SchemaForPage(page, unit)) do
      if r.group and not r.skipRender then
        if not seen[r.group] then
          seen[r.group] = true
          order[#order + 1] = r.group
        end
        counts[r.group] = (counts[r.group] or 0) + 1
      end
    end
    for _, group in ipairs(order) do
      sawTab = true
      local where = page .. (unit and ("/" .. unit) or "") .. " / " .. group
      if not EXEMPT[group] then
        assertTrue(counts[group] >= 2,
          where .. " holds only " .. counts[group] .. " visible control(s)")
      end
    end
  end
  assertTrue(sawTab, "no tabs were counted at all -- the walk found nothing")
end)

test("ValidateSchema resolves every real path against defaults (0 errors, 0 missing)", function()
  local errors, resolved, missing = NS.ValidateSchema()
  assertEqual(errors, 0)
  assertEqual(missing, 0)
  assertTrue(resolved > 0, "at least one path should resolve")
end)

test("ValidateSchema reports a planted path that does not resolve against defaults", function()
  local bogus = { path = "doesNotExist", page = "appearance", type = "number", label = "x" }
  NS.Schema[#NS.Schema + 1] = bogus
  local _, _, missing = NS.ValidateSchema()
  assertEqual(missing, 1)
  NS.Schema[#NS.Schema] = nil  -- remove the planted row
end)

test("ValidateSchema flags an invalid page/type as a shape error", function()
  local bad = { path = "barWidth", page = "nope", type = "weird", label = "x" }
  NS.Schema[#NS.Schema + 1] = bad
  local errors = NS.ValidateSchema()
  assertTrue(errors >= 2, "invalid page + invalid type should be two errors")
  NS.Schema[#NS.Schema] = nil
end)

test("ValidateSchema prints through NS.Print, resolved at call time, with no hand-typed tag", function()
  -- R-08: the chat tag comes from the single NS.PREFIX that NS.Print stamps (slash-commands-§4).
  -- red under: a DEFAULT_CHAT_FRAME write with its own "[AT]" literal, or a load-time capture of
  -- NS.Print that this spy cannot reach.
  local bad = { path = "barWidth", page = "nope", type = "weird", label = "x" }
  local lines, orig = {}, NS.Print
  NS.Print = function(...) lines[#lines + 1] = table.concat({ ... }, " ") end
  NS.Schema[#NS.Schema + 1] = bad
  local ok, err = pcall(NS.ValidateSchema)
  NS.Schema[#NS.Schema] = nil
  NS.Print = orig
  assertTrue(ok, tostring(err))
  assertTrue(#lines > 0, "the shape errors reached chat through NS.Print")
  local src = io.open("settings/Schema.lua", "r")
  assertTrue(src ~= nil, "cannot open settings/Schema.lua (tests run from the repo root)")
  local body = src:read("*a")
  src:close()
  assertEqual(body:find("[AT]", 1, true), nil, "no second copy of the chat tag in settings/Schema.lua")
  assertEqual(body:find("DEFAULT_CHAT_FRAME", 1, true), nil, "no direct chat-frame write")
end)

-- ── SetByPath / ApplyDefault dispatch ──────────────────────────────────────────────

test("FindSchemaRow returns the row for a known path and nil for an unknown one", function()
  local row = NS.FindSchemaRow("units.player.barWidth")
  assertTrue(row ~= nil and row.path == "units.player.barWidth")
  assertEqual(NS.FindSchemaRow("nothingLikeThis"), nil)
end)

test("SetByPath writes the value and fires the row's own onChange with it", function()
  local row = NS.FindSchemaRow("units.player.barWidth")
  local saved = row.onChange
  local got
  row.onChange = function(v) got = v end
  local ok, err = pcall(NS.SetByPath, "units.player.barWidth", 240)
  row.onChange = saved
  if not ok then error(err) end
  assertEqual(NS.GetSetting("units.player.barWidth"), 240)
  assertEqual(got, 240, "the onChange receives the written value")
  NS.SetByPath("units.player.barWidth", NS.unitDefaults.barWidth)
end)

test("a write stores, then logs its [Set] line, then runs the row's onChange, once each", function()
  -- The seam's order, pinned by what each step can SEE rather than by a count: the onChange must
  -- find the value already stored and the debug line already written. A seam that reacted before
  -- storing would hand every onChange the previous value to re-read.
  local row = NS.FindSchemaRow("units.player.barWidth")
  local savedOnChange, savedDebug, savedFlag = row.onChange, NS.Debug, NS.State.debug
  local events = {}
  NS.State.debug = true
  NS.Debug = function(tag, fmt, ...)
    events[#events + 1] = ("debug %s " .. fmt):format(tag, ...)
  end
  row.onChange = function(v)
    events[#events + 1] = ("onChange %s stored=%s lines=%d")
      :format(tostring(v), tostring(NS.GetSetting("units.player.barWidth")), #events)
  end
  local ok, err = pcall(NS.SetByPath, "units.player.barWidth", 243)
  row.onChange, NS.Debug, NS.State.debug = savedOnChange, savedDebug, savedFlag
  if not ok then error(err) end
  assertEqual(table.concat(events, " | "),
    "debug Set units.player.barWidth = 243 px | onChange 243 stored=243 lines=1")
  NS.SetByPath("units.player.barWidth", NS.unitDefaults.barWidth)
end)

test("SetByPath falls back to broadcasting APPEARANCE for a row with no onChange", function()
  local row = NS.FindSchemaRow("units.player.barWidth")
  local saved = row.onChange
  row.onChange = nil
  local seen = 0
  local target = NS.NewBusTarget()
  target:RegisterMessage(NS.MSG.APPEARANCE, function() seen = seen + 1 end)
  local ok, err = pcall(NS.SetByPath, "units.player.barWidth", 210)
  target:UnregisterMessage(NS.MSG.APPEARANCE)
  row.onChange = saved
  if not ok then error(err) end
  assertEqual(seen, 1, "the default onChange repaints the bar's appearance")
  NS.SetByPath("units.player.barWidth", NS.unitDefaults.barWidth)
end)

test("the schema runtime is LibKa0s-Schema-1.0's, over the live schema array", function()
  -- The live build must be on the library: a stub answering here would keep every case in this file
  -- green while the [Set] line, the bracket's count and the validator went silent.
  local lib = T.mocks.LibStub("LibKa0s-Schema-1.0", true)
  assertTrue(lib ~= nil, "the vendored Schema major registered in this build")
  assertTrue(NS.__schemaLib == lib, "settings/Schema.lua resolved the library, not its stub")
  assertTrue(NS.SchemaRuntime.AllRows() == NS.Schema, "the runtime holds the schema array itself")
  assertTrue(NS.SetByPath == NS.SchemaRuntime.Set, "the host's seam name is the instance's Set")
  assertTrue(NS.FindSchemaRow == NS.SchemaRuntime.FindRow, "and its lookup the instance's FindRow")
end)

test("the minimap row survives a sweep, and a named reset still resets it", function()
  -- launcher-§3 through the runtime's resetExempt, which binds only while a bracket is open. It
  -- replaced a wrapper on the Options descriptor's applyDefault, which a reset through the
  -- instance's own ApplyDefault would have bypassed.
  local path = NS.Constants.MINIMAP_PATH
  local row = NS.FindSchemaRow(path)
  NS.SetByPath(path, false)
  NS.Bulk.Run("reset", "probe", function() NS.ApplyDefault(row) end)
  assertEqual(NS.GetSetting(path), false, "a sweep left the hidden button hidden")
  NS.ApplyDefault(row)
  assertEqual(NS.GetSetting(path), true, "a reset that names the row brings the button back")
end)

test("SetByPath refuses a path with no schema row, and stores nothing", function()
  -- A behavior change taken on purpose with LibKa0s-Schema-1.0 (its adoption notes, JC-2):
  -- architecture-§5 scopes the seam to schema-row paths, so an unknown path is refused rather than
  -- stored. It used to round-trip, because the write happened before the row lookup; nothing in the
  -- addon relied on that, and a typo'd path now says so instead of writing a key nobody reads.
  local ok, why = NS.SetByPath("someInternalKey", 7)
  assertEqual(ok, false, "the write is refused")
  assertTrue(type(why) == "string" and why:find("someInternalKey", 1, true) ~= nil,
    "and the reason names the path: " .. tostring(why))
  assertEqual(NS.db.profile.someInternalKey, nil, "nothing was stored")
end)

test("SetByPath stores a table value as a copy, so the caller's table never aliases the store", function()
  -- The other behavior change taken on purpose (JC-6). Every shipped caller already hands the seam
  -- a fresh table (the color picker's encode, a deep-copied default, CopyFromPlayer's deepcopy), so
  -- nothing visible moves; what the copy closes is a caller mutating its own table afterwards and
  -- repainting a bar behind the seam's back.
  local mine = { r = 0.1, g = 0.2, b = 0.3, a = 1 }
  NS.SetByPath("units.player.barColor", mine)
  local stored = NS.GetSetting("units.player.barColor")
  assertTrue(stored ~= mine, "the store holds its own table")
  assertEqual(stored.r, 0.1, "with the same values")
  mine.r = 0.9
  assertEqual(NS.GetSetting("units.player.barColor").r, 0.1, "a later edit of the caller's table does not reach it")
  NS.ApplyDefault(NS.FindSchemaRow("units.player.barColor"))
end)

test("ApplyDefault deep-copies a color table so profiles never share one", function()
  -- Handing out the row's own table would let a ColorPicker drag in one profile mutate the schema
  -- default itself, and through it every other profile that was reset from it.
  local row = NS.FindSchemaRow("units.player.barColor")
  assertTrue(row ~= nil, "units.player.barColor is a color row")
  NS.ApplyDefault(row)
  local stored = NS.GetSetting("units.player.barColor")
  assertTrue(stored ~= row.default, "the stored table must be a copy, not the row's own")
  stored.r = 0.123
  assertTrue(row.default.r ~= 0.123, "mutating the stored color must not reach the default")
  NS.ApplyDefault(row)
end)

test("ApplyDefault is a no-op for a row with no default", function()
  T.rawSet("units.player.barWidth", 250)
  NS.ApplyDefault({ path = "units.player.barWidth", type = "number" })   -- no `default` key
  assertEqual(NS.GetSetting("units.player.barWidth"), 250, "nothing should have been written")
  T.rawSet("units.player.barWidth", NS.unitDefaults.barWidth)
end)

test("ResolvePath walks a dotted path", function()
  local t = { units = { target = { barWidth = 275 } } }
  assertEqual(NS.ResolvePath(t, "units.target.barWidth"), 275)
end)

test("ResolvePath returns nil for a missing branch instead of raising", function()
  local t = { units = {} }
  assertEqual(NS.ResolvePath(t, "units.focus.barWidth"), nil)
  assertEqual(NS.ResolvePath(t, "nope.at.all"), nil)
end)

test("ResolvePath still handles a flat key", function()
  assertEqual(NS.ResolvePath({ hidden = true }, "hidden"), true)
end)

test("SetPath writes through a dotted path and creates intermediate tables", function()
  local t = {}
  NS.SetPath(t, "units.focus.barWidth", 321)
  assertEqual(t.units.focus.barWidth, 321)
end)

test("GetSetting and SetByPath round-trip a dotted path", function()
  local saved = NS.GetSetting("units.target.barWidth")
  NS.SetByPath("units.target.barWidth", 313)
  assertEqual(NS.GetSetting("units.target.barWidth"), 313)
  NS.SetByPath("units.target.barWidth", saved)
end)

test("ValidateSchema resolves nested paths against defaults.profile", function()
  local errors, resolved, missing = NS.ValidateSchema()
  assertEqual(errors, 0, "no malformed schema rows")
  assertEqual(missing, 0, "every schema path must resolve against the defaults profile")
  assertTrue(resolved > 0)
end)

test("SchemaForPage with no unit returns every unit's rows", function()
  local rows = NS.SchemaForPage("appearance")
  local seen = {}
  for _, r in ipairs(rows) do if r.unit then seen[r.unit] = true end end
  assertTrue(seen.player and seen.target and seen.focus,
    "resets and /at list need every unit's rows")
end)

test("SchemaForPage filtered to a unit excludes the other units' rows", function()
  local all = NS.SchemaForPage("appearance")
  local focusRows = NS.SchemaForPage("appearance", "focus")

  -- Prove the unfiltered set actually contains other units' rows to exclude — otherwise this
  -- test would pass vacuously even if the `unit` argument were ignored entirely.
  local haveOther = false
  for _, r in ipairs(all) do
    if r.unit and r.unit ~= "focus" then haveOther = true end
  end
  assertTrue(haveOther,
    "the unfiltered Appearance page must contain player/target rows to prove against")

  for _, r in ipairs(focusRows) do
    assertTrue(r.unit == nil or r.unit == "focus",
      "a unit-filtered page must not leak another unit's widgets")
  end

  -- Prove the filter actually filters: a no-op SchemaForPage(page, unit) that ignored `unit`
  -- would return the same row count as the unfiltered call, and the assertion above would still
  -- pass (every unit-tagged row on this page happens to be "focus" only if nothing else were
  -- excluded — which is false here, so this also catches that no-op).
  assertTrue(#focusRows < #all,
    "the focus-filtered set must be strictly smaller than the unfiltered set")
end)

test("the appearance page carries a full row set for all three units", function()
  for _, page in ipairs({ "appearance" }) do
    for _, unit in ipairs(NS.Units.LIST) do
      local rows = NS.SchemaForPage(page, unit)
      assertTrue(#rows > 0, page .. " page has no rows for " .. unit)
      for _, r in ipairs(rows) do
        assertTrue(r.path:match("^units%." .. unit .. "%."),
          "row " .. r.path .. " on " .. page .. "/" .. unit .. " is not unit-scoped")
      end
    end
  end
end)

test("each unit's row set for a page is the same size", function()
  for _, page in ipairs({ "appearance" }) do
    local n = #NS.SchemaForPage(page, "target")
    assertEqual(#NS.SchemaForPage(page, "focus"), n,
      page .. ": target and focus must expose identical settings")
  end
end)

test("the enable row is per-unit, lives on Appearance, and survives mirroring", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local row = NS.FindSchemaRow("units." .. unit .. ".enabled")
    assertTrue(row ~= nil, unit .. " has no enable row")
    -- alwaysPerUnit is what keeps `/at get units.<unit>.enabled` free of the "(mirrored)" note:
    -- the flag is honored per-unit whatever the mirror says.
    assertEqual(row.alwaysPerUnit, true)
    -- Drawn in the Appearance band (ABS-L01) and STAMPED there (settings rework 2026-12-09, D2;
    -- options-ui-§14's SHOULD), so Appearance's Defaults resets which bars are shown and
    -- `/at list` prints them under [appearance / <unit>].
    -- red under: restamping the enables back to `general`.
    assertEqual(row.page, "appearance", "the enables are stamped to the page that draws them")
    assertEqual(row.skipRender, true, "the Appearance band draws it, not a tab body")
    assertEqual(row.group, "Unit", "an all-skipRender group, which untabbedSkipRender keeps off the strip")
    -- No subgroup: the flow engine opens a subgroup heading even for skipRender rows, and an
    -- empty "Tracked units" heading would sit over nothing.
    assertEqual(row.subgroup, nil, unit .. " enable carries no subgroup")
    assertEqual(row.label, "Enable this unit")   -- options-ui-§21, XC-16: the picker's own noun
  end
  -- ABS-L13: written per unit, so the Player's never says "your player" and never carries the
  -- target/focus sentence.
  -- D-6 of the settings review of 2026-12-30 (options-ui-§33, Enable): what turns on, and what stops.
  local OFF = "While it is off, the bar is hidden and nothing is tracked for it. "
  assertEqual(NS.FindSchemaRow("units.player.enabled").desc,
    "Turn the Player bar on: it shows the absorbs on you. " .. OFF .. "Default: on.")
  assertEqual(NS.FindSchemaRow("units.target.enabled").desc,
    "Turn the Target bar on: it shows the absorbs on your target. It appears only while you have a "
      .. "target. " .. OFF .. "Default: on.")
  assertEqual(NS.FindSchemaRow("units.focus.enabled").desc,
    "Turn the Focus bar on: it shows the absorbs on your focus. It appears only while you have a "
      .. "focus. " .. OFF .. "Default: on.")
  for _, unit in ipairs(NS.Units.LIST) do
    local row = NS.FindSchemaRow("units." .. unit .. ".enabled")
    assertTrue(row.desc:find(OFF, 1, true) ~= nil, unit .. ": says what stops")
    assertTrue(row.desc:find(row.default and "Default: on." or "Default: off.", 1, true) ~= nil,
      unit .. ": names its own default")
  end
end)

-- The Master controls tab, and it is the one options-ui-§15 mandates rather than one this addon
-- chose: the canonical set in the canonical order, composed by H.MasterControls and spliced at the
-- HEAD of the general page so it is the first tab in the strip.
--
-- The set is asserted WHOLE and in order. An addon may omit the four frame-only rows only when it is
-- frameless, and this one is not -- modules/Bar.lua calls SetMovable(true) on every bar -- so those
-- four are here. The Test mode row is the one legitimate omission: options-ui-§15 exempts an addon
-- whose unlocked view already IS its preview, and unlocking here both paints the placeholder and
-- short-circuits the visibility and unit-exists rungs of NS.ShouldShowBar. Eight rows, none of them
-- Test mode: the Minimap button (launcher-§3), unconditional for every addon in the collection, and
-- Sim mode (R6-SIM, OptionsCompose minor 19), the session row the composer pairs with Lock frame
-- when there is no Test mode row.
-- The two resets are the tab's closing BUTTON PAIR rather than rows; tests/test_realpages.lua pins
-- those onto this group's afterGroup hook.
-- red under: a reordered composer, a `frameless = true` this addon is not entitled to, a row moved
-- back to the tab it came from, or a Test mode row creeping back in beside the lock.
test("the Master controls tab is the canonical set, in order, and leads the General page", function()
  local want = {
    "enabled", "visibility", "scale", "alpha", "locked", "state.sim", "state.debugConsole",
    NS.Constants.MINIMAP_PATH,
  }
  local got, firstGroup = {}, nil
  for _, r in ipairs(NS.SchemaForPage("general")) do
    firstGroup = firstGroup or r.group
    if r.group == "Master controls" then got[#got + 1] = r.path end
  end
  assertEqual(firstGroup, "Master controls", "Master controls must be the FIRST tab")
  assertEqual(#got, #want, "unexpected Master controls row count")
  for i, path in ipairs(want) do
    assertEqual(got[i], path, "Master controls row " .. i)
  end
  -- The console toggle is session state and must never reach the profile (options-ui-§15). Pinned
  -- through the SEAM, because routing is the whole job of the row's own get/set: the read and the
  -- write take this one path to the console WINDOW's own show/hide state, and db.profile never
  -- grows a `state` key on the way.
  -- red under: dropping the get/set settings/General.lua stamps onto the console row.
  assertEqual(NS.FindSchemaRow("state.debugConsole").sessionOnly, true)
  local wasShown = NS.GetSetting("state.debugConsole")
  NS.SetByPath("state.debugConsole", not wasShown)
  assertEqual(NS.GetSetting("state.debugConsole"), not wasShown,
    "the console path must round-trip through its live get/set pair")
  assertEqual(NS.db.profile.state, nil, "and must never reach db.profile")
  NS.SetByPath("state.debugConsole", wasShown)
end)

-- The Test mode row's ABSENCE (options-ui-§15, preview-mode, anti-pattern #80). This addon is
-- exempt: unlocking already is its preview, so a Test mode checkbox beside Lock frame would be two
-- switches for one state. Asserted rather than left to the row-count case above, because a count
-- that is right for the wrong reason (some other row removed, this one added) would still pass.
test("there is no Test mode row beside Lock frame", function()
  local row = NS.FindSchemaRow("state.testMode")
  assertTrue(row == nil, "options-ui-§15 exempts this addon; the lock is the only preview switch")
  for _, r in ipairs(NS.SchemaForPage("general")) do
    assertTrue(r.label ~= "Test mode",
      "a row labeled Test mode is the duplicate switch anti-pattern #80 names")
  end
end)

-- This case used to read "Reset all settings ends test mode". With the lock as the only preview
-- switch the act changes sign, and deliberately so: `locked` is a PROFILE row whose shipped default
-- is false, so the global reset returns the bars to the fresh-install state -- unlocked, every
-- enabled bar on screen with its placeholder, ready to be positioned. That is the same thing a new
-- install gets, which is what "restore defaults" is supposed to mean.
test("Reset all settings returns the lock to its shipped default", function()
  T.rawSet("locked", true)
  NS.Helpers.RestoreAllDefaults()
  local locked = NS.GetSetting("locked")
  T.mocks.__fireTimers()
  assertEqual(locked, false, "the shipped default is unlocked, so a reset unlocks")
  assertTrue(NS.InPreview(), "and unlocked is preview, so the placeholders come back with it")
end)

test("the Behavior tab draws the throttle under Performance and the step delay under Simulator", function()
  -- The Bar update interval (seconds) slider is the addon-wide performance knob XC-23 sends to a
  -- General tab named Behavior; the Simulator's step delay follows under its own heading (SG-AT-1).
  -- The throttle sits under a Performance heading (settings rework 2026-12-09): options-ui-§7 lets
  -- only a leading master switch sit unheaded. The three per-unit enables rode here as skipRender
  -- rows until the same rework restamped them to the Appearance page (D2), so nothing rides along.
  -- red under: an enable restamped back into this group, the Performance heading dropped, or the
  -- tab renamed.
  local want = {
    { "throttleWindow",       nil, "Performance" },
    { "sim.stepDelay",        nil, "Simulator"   },
  }
  local got = {}
  for _, r in ipairs(NS.SchemaForPage("general")) do
    if r.group == "Behavior" then got[#got + 1] = r end
  end
  assertEqual(#got, #want, "unexpected Behavior row count")
  for i, spec in ipairs(want) do
    assertEqual(got[i].path, spec[1], "Behavior row " .. i)
    assertEqual(got[i].skipRender, spec[2], "Behavior row " .. i .. " skipRender")
    assertEqual(got[i].subgroup, spec[3], "Behavior row " .. i .. " subgroup")
  end
  local throttle = NS.FindSchemaRow("throttleWindow")
  assertEqual(throttle.label, "Bar update interval (seconds)")   -- options-ui-§21 units, §33 (Interval)
  assertEqual(throttle.desc, "The shortest time between two repaints of the bars during a burst of "
    .. "changes. Applies to every bar. A lower value follows changes faster and uses more CPU. "
    .. "Default: 0.1 seconds.")
  assertEqual(throttle.default, 0.1, "the default the tooltip names")
  local delay = NS.FindSchemaRow("sim.stepDelay")
  assertEqual(delay.desc:sub(-19), " Default: 1 second.", "the step delay names its default")
  assertEqual(delay.default, 1)
  assertEqual(throttle.fmt, "%.2f sec", "the readout is not the label and stays")
end)

-- Item 020's words (options-ui-§21): the labels and tooltips the layout pass set, row by row.
-- Composed rows keep the composer's words except where the composer's own seam takes the host's
-- (BarGroup `tooltips`, MasterControls `lockIsPreview` and `notes`).
-- red under: any of these strings drifting back, or the composer seams being dropped.
test("item 020: the Appearance and Master controls words", function()
  local function row(path) return assert(NS.FindSchemaRow(path), "no row " .. path) end
  for _, unit in ipairs(NS.Units.LIST) do
    local p = "units." .. unit .. "."
    assertEqual(row(p .. "barWidth").label, "Bar width (px)")
    assertEqual(row(p .. "barWidth").desc,
      "Width of this bar, in pixels. Default: 200 px. Multiplied by Master scale on General > Master controls.")
    assertEqual(row(p .. "barHeight").label, "Bar height (px)")
    assertEqual(row(p .. "barHeight").desc,
      "Height of this bar, in pixels. Default: 20 px. Multiplied by Master scale on General > Master controls.")
    assertEqual(row(p .. "barWidth").fmt, "%d px", "the readout stays")
    assertEqual(row(p .. "bgTexture").label, "Background texture")
    assertEqual(row(p .. "bgTexture").desc, "Texture drawn behind the fill, across the whole bar. "
      .. "Not read while Use the skin's texture (Fill) is on. Default: the skin's texture.")
    assertEqual(row(p .. "barAlpha").label, "Bar opacity", "the composed label stays canonical")
    assertEqual(row(p .. "barAlpha").tooltip, "Opacity of this whole bar (fill, background, border, "
      .. "text). Multiplied by Master opacity on General > Master controls.")
    -- A heal-absorb bar links to the Player heal absorb bar (AT-8).
    local source = NS.Units.LinkSource(unit)
    if source then
      local name = NS.Units.LABEL[source]
      assertEqual(row(p .. "mirror").label, "Link to " .. name)
      assertEqual(row(p .. "mirror").desc, "Use the " .. name .. " bar's size, layer, bar and text settings "
        .. "for this bar. Position, the attached frame and Enable this unit stay this bar's own. "
        .. "Default: off.")
      assertEqual(row(p .. "mirror").default, false, "the default the tooltip names")
    end
  end
  -- ABS-L-new3: the canonical lockIsPreview sentence, then the combat note, which is true here:
  -- the `locked` onChange refuses an unlock in combat and core/AbsorbTracker.lua re-locks on entry.
  -- The sentence is OptionsComposeMaster minor 3's (LibKa0s v1.132.0, LibKa0s#135), which added
  -- "or your own content" for hosts whose unlocked view is the player's own.
  assertEqual(row("locked").tooltip, "Stop the frame being dragged. While it is unlocked the "
    .. "display shows placeholder content, or your own content, so it can be seen and placed; this "
    .. "is the addon's test mode. Unlocking is refused in combat, and entering combat locks the bars "
    .. "again.")
end)

-- The settings review of 2026-12-30, D-7 to D-9 (options-ui-§32): a tooltip names its default, and
-- the default it names is the row's.
local function namesDefault(path, value, sentence)
  local row = assert(NS.FindSchemaRow(path), "no row " .. path)
  assertEqual(row.default, value, path .. ": the default the tooltip names")
  assertTrue((row.tooltip or row.desc):find("Default: " .. sentence .. ".", 1, true) ~= nil,
    path .. " names its default: " .. tostring(row.tooltip or row.desc))
end

test("every Size and position row this addon writes names its default", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local p = "units." .. unit .. "."
    namesDefault(p .. "barWidth", 200, "200 px")
    namesDefault(p .. "barHeight", 20, "20 px")
    namesDefault(p .. "position.relativeTo", "", "empty, the screen")
    namesDefault(p .. "position.relPoint", "CENTER", "Center")
    namesDefault(p .. "position.point", "CENTER", "Center")
    namesDefault(p .. "strata", "MEDIUM", "Medium")
  end
end)

-- D-1 of the settings review of 2026-12-31, second run (options-ui-§32): what a setting does comes
-- first and its default closes the text, with only the Multiplied by tail behind it.
-- red under: any sentence after the default, as Frame strata, Attach to frame and the heal absorb
-- bars' Enable this unit had.
test("no tooltip goes on after its default, except with the Multiplied by tail", function()
  local seen = 0
  for _, row in ipairs(NS.Schema) do
    local text = row.tooltip or row.desc or ""
    local _, at = text:find("Default: ", 1, true)
    if at then
      seen = seen + 1
      local rest = text:sub(at + 1):gsub(" Multiplied by Master %a+ on General > Master controls%.$", "")
      assertEqual(rest:find(". ", 1, true), nil, row.path .. " goes on after its default: " .. rest)
      assertEqual(rest:sub(-1), ".", row.path .. " ends its default with a period")
    end
  end
  assertTrue(seen >= #NS.Units.LIST * 3, "the walk reached the rows that name a default: " .. seen)
  for _, unit in ipairs(NS.Units.LIST) do
    local p = "units." .. unit .. "."
    assertEqual(NS.FindSchemaRow(p .. "strata").desc:sub(-17), " Default: Medium.")
    local ending = " Can't be changed in combat. Default: empty, the screen."
    assertEqual(NS.FindSchemaRow(p .. "position.relativeTo").desc:sub(-#ending), ending, unit)
  end
end)

test("every Bar row this addon writes names its default, and a skin color says class color wins", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local p = "units." .. unit .. "."
    for key, what in pairs({ bar = "fill", bg = "background", border = "border" }) do
      local row = NS.FindSchemaRow(p .. key .. "ColorFromSkin")
      local governs = key == "bar" and "Bar color" or key == "bg" and "Background color" or "Border color"
      assertEqual(row.desc, ("Draw the %s in the skin's color. %s is not read while this is on. "
        .. "Use class color wins over it. Default: %s."):format(what, governs, row.default and "on" or "off"))
    end
    namesDefault(p .. "fillDirection", "LTR", "Left to right")
    namesDefault(p .. "barMaxMode", "health", "Max health")
    namesDefault(p .. "barMaxValue", 100000, "100000")
    namesDefault(p .. "barMaxPercent", 50, "50%")
    namesDefault(p .. "borderOffset", 0, "0 px")
  end
end)

test("every Text row this addon writes names its default, and the skin's color says class color wins", function()
  for _, unit in ipairs(NS.Units.LIST) do
    local p = "units." .. unit .. "."
    assertEqual(NS.FindSchemaRow(p .. "fontColorFromSkin").desc, "Draw the text in the skin's color. Font "
      .. "color is not read while this is on. Use class color wins over it. Default: on.")
    assertEqual(NS.FindSchemaRow(p .. "fontShadowFromSkin").desc, "Draw the shadow the way the skin does. "
      .. "Font shadow is not read while this is on. Default: on.")
    namesDefault(p .. "textPosition", "INSIDE_CENTER", "Inside, center")
    namesDefault(p .. "textOffsetX", 0, "0 px")
    namesDefault(p .. "textOffsetY", 0, "0 px")
  end
end)

test("the mirror row exists for target and focus but not the player", function()
  assertTrue(NS.FindSchemaRow("units.target.mirror") ~= nil)
  assertTrue(NS.FindSchemaRow("units.focus.mirror") ~= nil)
  assertEqual(NS.FindSchemaRow("units.player.mirror"), nil,
    "the player is the mirror source; a player mirror row would be circular")
end)

test("the mirror row is kept out of the auto-rendered body", function()
  -- The panel draws it bespoke in the header; it stays in the schema so /at set can reach it.
  assertEqual(NS.FindSchemaRow("units.focus.mirror").skipRender, true)
end)

-- General carries the three flat globals plus exactly one enable toggle per unit. Nothing else
-- unit-scoped belongs here: appearance is what the Appearance page's Unit banner is for, and a
-- second unit-scoped row would silently render all three units' copies at once (the General page
-- renders with ctx.unit nil, so SchemaForPage does no unit filtering).
-- Since the settings rework of 2026-12-09 (D2) the per-unit enables are stamped to Appearance, so
-- General holds no per-unit row at all, and each unit's Appearance rows carry exactly one enable.
-- red under: restamping the enables back to `general`, or a per-unit path with no unit tag.
test("General's rows are the flat globals; each unit's one enable toggle is on Appearance", function()
  for _, r in ipairs(NS.SchemaForPage("general")) do
    assertEqual(r.unit, nil, r.path .. " is unit-scoped on General")
    assertTrue(not r.path:match("^units%."),
      r.path .. " writes a per-unit path on General")
  end
  for _, unit in ipairs(NS.Units.LIST) do
    local n = 0
    for _, r in ipairs(NS.SchemaForPage("appearance", unit)) do
      if r.path == "units." .. unit .. ".enabled" then n = n + 1 end
    end
    assertEqual(n, 1, unit .. " has exactly one enable toggle on Appearance")
  end
end)

-- ── FormatSchemaValue's library seam ───────────────────────────────────────────────
--
-- The formatter itself is LibKa0s-Slash-1.0's and is covered in that repo. What this addon owns is
-- the seam: the major is resolved once at file load (library-stack-§4 — settings/Schema.lua loads
-- long after libs\LibKa0s\LibKa0s.xml, so the answer can never change later), and the branch taken
-- when that resolution came back empty.

test("FormatSchemaValue resolves the Slash major at load, never per call", function()
  local savedLibStub = T.mocks.LibStub
  local calls = 0
  T.mocks.LibStub = setmetatable({}, {
    __call = function(_, name, silent)
      calls = calls + 1
      return savedLibStub(name, silent)
    end,
  })
  local ok, err = pcall(function()
    NS.FormatSchemaValue({ type = "bool" }, true)
    NS.FormatSchemaValue({ type = "color" }, { r = 1, g = 0, b = 0, a = 1 })
  end)
  T.mocks.LibStub = savedLibStub
  if not ok then error(err) end
  assertEqual(calls, 0)
end)

test("a build without LibKa0s-Slash-1.0 falls back to a minimal FormatSchemaValue", function()
  -- Re-load settings/Schema.lua into a scratch namespace with the Slash major absent, which is the
  -- only way to reach the fallback now that the lookup happens once at load. The fallback is
  -- deliberately minimal: its sole caller is the debug-gated [Set] line, inert in that build.
  local Loader = dofile("tests/_kit/loader.lua")
  Loader.addonName = "AbsorbTracker"
  local savedLibStub = T.mocks.LibStub
  local mocks = setmetatable({
    LibStub = setmetatable({}, {
      __call = function(_, name, silent)
        if name == "LibKa0s-Slash-1.0" then return nil end
        return savedLibStub(name, silent)
      end,
    }),
  }, { __index = T.mocks })
  -- Constants is the one namespace member the file reads at load (the minimap row's sweep
  -- exemption); core/Constants.lua loads long before it in the TOC.
  local NS2 = { Constants = NS.Constants }
  Loader.load("settings/Schema.lua", NS2, mocks)
  assertEqual(NS2.FormatSchemaValue({ type = "bool" }, nil), "nil")
  assertEqual(NS2.FormatSchemaValue({ type = "bool" }, true), "true")
  assertEqual(NS2.FormatSchemaValue({ type = "number", fmt = "%d px" }, 200), "200")
end)

-- the degradation stub, Schema minor 2
--
-- settings/Schema.lua's HostSchemaStub is the instance a library-less load writes through, and it
-- keeps pace with LibKa0s-Schema-1.0 minor 2 (LibKa0s docs/api/Schema/version-2-docs.md, "The
-- degradation stub"): SetMany's all-or-nothing batch, row.normalize, the instance id reaching a
-- row's own get and ApplyDefault, and the writeThrough store for row-less paths the host names.
-- Each case builds its own instance over a local store, so nothing touches the shared suite's db.

local loadDegraded = dofile("tests/degraded_env.lua")
local stubLib = loadDegraded().__schemaLib

local function stubFixture(extra)
  local store, calls = {}, { onChange = {}, announce = {}, batches = {} }
  local rows = {
    { path = "width", default = 100,
      onChange = function(v) calls.onChange[#calls.onChange + 1] = "width=" .. tostring(v) end },
    { path = "height", default = 20,
      validate = function(v) return type(v) == "number", "not a number" end,
      onChange = function(v) calls.onChange[#calls.onChange + 1] = "height=" .. tostring(v) end },
  }
  local d = {
    rows = rows,
    resolveRoot = function() return store, 1 end,
    announce = function(row, path, value)
      calls.announce[#calls.announce + 1] = { row = row, path = path, value = value }
    end,
    writeThrough = { "enabled" },
  }
  for k, v in pairs(extra or {}) do d[k] = v end
  return stubLib:New(d), store, calls, rows
end

test("degraded Schema stub: SetMany refuses the whole batch on one invalid entry", function()
  -- red under: committing inside phase 1 (entry 1 would already be in the store)
  local S, store, calls = stubFixture()
  local ok, err, why, index = S.SetMany({
    { path = "width", value = 150 },
    { path = "height", value = "tall" },
  })
  assertEqual(ok, false)
  assertTrue(type(err) == "string" and err:find("invalid", 1, true) ~= nil, "err: " .. tostring(err))
  assertEqual(why, "not a number")
  assertEqual(index, 2)
  assertEqual(store.width, nil, "entry 1 must not be stored when entry 2 is refused")
  assertEqual(#calls.onChange, 0)
  assertEqual(#calls.announce, 0)
end)

test("degraded Schema stub: SetMany refuses an unknown path with its index", function()
  local S, store = stubFixture()
  local ok, _, _, index = S.SetMany({ { path = "width", value = 1 }, { path = "nope", value = 2 } })
  assertEqual(ok, false)
  assertEqual(index, 2)
  assertEqual(store.width, nil)
end)

test("degraded Schema stub: a valid SetMany stores both, reacts once each, announces per write",
  function()
  local S, store, calls = stubFixture()
  assertEqual(S.SetMany({ { path = "width", value = 150 }, { path = "height", value = 30 } }), true)
  assertEqual(store.width, 150)
  assertEqual(store.height, 30)
  assertEqual(table.concat(calls.onChange, ","), "width=150,height=30")
  assertEqual(#calls.announce, 2)
  assertEqual(calls.announce[1].path, "width")
  assertEqual(calls.announce[2].path, "height")
end)

test("degraded Schema stub: SetMany announces once through announceBatch when given", function()
  local batches = {}
  local S, store, calls = stubFixture({
    announceBatch = function(writes, rid) batches[#batches + 1] = { writes = writes, rid = rid } end,
  })
  assertEqual(S.SetMany({ { path = "width", value = 1 }, { path = "enabled", value = false } },
    { instanceId = 7 }), true)
  assertEqual(#batches, 1)
  assertEqual(#batches[1].writes, 2)
  assertEqual(batches[1].rid, 7)
  assertEqual(batches[1].writes[2].row.writeThrough, true)
  assertEqual(#calls.announce, 0, "announceBatch replaces the per-write announce")
  assertEqual(store.enabled, false)
end)

test("degraded Schema stub: a writeThrough path with no row stores raw and announces a synthetic row",
  function()
  -- red under: dropping the through lookup (the write would be refused as an unknown path)
  local S, store, calls = stubFixture()
  assertEqual(S.Set("enabled", false), true)
  assertEqual(store.enabled, false)
  assertEqual(#calls.onChange, 0, "a written-through path runs no onChange")
  assertEqual(#calls.announce, 1)
  assertEqual(calls.announce[1].row.writeThrough, true)
  assertEqual(calls.announce[1].row.path, "enabled")
  assertEqual(S.FindRow("enabled"), nil, "FindRow answers only real rows")
  S.Set("enabled", true)
  assertTrue(calls.announce[2].row == calls.announce[1].row, "the synthetic row is built once")
end)

test("degraded Schema stub: a row-less path outside writeThrough is still refused", function()
  local S, store, calls = stubFixture()
  local ok, err = S.Set("nope", 1)
  assertEqual(ok, false)
  assertTrue(type(err) == "string" and err:find("no setting", 1, true) ~= nil, tostring(err))
  assertEqual(store.nope, nil)
  assertEqual(#calls.announce, 0)
end)

test("degraded Schema stub: row.normalize's answer is stored, and a nil answer refuses", function()
  local S, store, calls, rows = stubFixture()
  rows[1].normalize = function(v) if v < 0 then return nil, "negative" end return math.floor(v) end
  assertEqual(S.Set("width", 12.7), true)
  assertEqual(store.width, 12)
  assertEqual(calls.onChange[1], "width=12", "onChange receives the normalized value")
  local ok, err, why = S.Set("width", -1)
  assertEqual(ok, false)
  assertTrue(err:find("invalid", 1, true) ~= nil, err)
  assertEqual(why, "negative")
  assertEqual(store.width, 12)
end)

test("degraded Schema stub: Get forwards the instance id to a row's own get", function()
  local S, _, _, rows = stubFixture()
  local seen
  rows[#rows + 1] = { path = "session", get = function(id) seen = id; return "v" end,
    set = function() end }
  assertEqual(S.Get("session", 42), "v")
  assertEqual(seen, 42)
end)

test("degraded Schema stub: ApplyDefault forwards the instance id to Set", function()
  local S, _, _, rows = stubFixture()
  local seen
  rows[1].onChange = function(_, rid) seen = rid end
  assertEqual(S.ApplyDefault(rows[1], 9), true)
  assertEqual(seen, 9)
end)
