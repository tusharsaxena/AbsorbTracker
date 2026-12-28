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

-- The two styled tabs' subsections, in reading order and each contiguous (options-ui-§7, §16;
-- XC-19). Contiguity is the half that matters: SchemaForPage sorts a group's rows by `order`, so a
-- subsection whose orders overlap another's interleaves with it and the flow engine prints its
-- heading twice. Size and position runs Size, Position, then Layer (options-ui-§16's "Size and position";
-- Position straight under Size, as the owner's ATF-03 ask of 2026-11-23 put it; settings rework
-- 2026-12-09, D1). Bar runs the composed bar block as Fill, then Background (L04) and Border
-- (L-new2), options-ui-§16's "One tab per styled surface".
-- red under: two subsections' `order` ranges overlapping, a subgroup renamed, or one moved to the
-- other tab.
test("Size and position runs Size, Position, Attach, Layer; Bar runs Fill, Background, Border; each contiguous", function()
  local want = {
    -- Layer holds the one Frame strata row (AT-9), kept as a subsection by options-ui-§16.
    -- Attach (AT-6) sits between Position and Layer: the frame a bar sits on and both anchor points.
    ["Size and position"] = { "Size", "Position", "Attach", "Layer" },
    ["Bar"]               = { "Fill", "Background", "Border" },
  }
  for _, unit in ipairs(NS.Units.LIST) do
    local runs = { ["Size and position"] = {}, ["Bar"] = {} }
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
-- Update throttle (seconds) slider; the Simulator's step delay (SG-AT-1, dcd01cb) is its second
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

-- ── Schema integrity ───────────────────────────────────────────────────────────────
--
-- ValidateSchema above is the runtime guard the addon ships with (it only PRINTS, and only checks
-- page/type/path). These are the stricter build-time invariants: they hold for the schema as it
-- stands today, so a new row that forgets a tooltip, a slider range, or a default fails here
-- rather than shipping a half-wired option.

test("every schema row carries a label and a tooltip description", function()
  -- `tooltip` OR `desc`, because the flow engine reads exactly that: `row.tooltip or row.desc`
  -- (libs/LibKa0s/OptionsWidgets.lua's tooltipBody). `desc` is this addon's older spelling and the
  -- one its hand-written rows still use; `tooltip` is what the composers emit and what the rest of
  -- the collection declares. Asserting only `desc` would fail every composed row while the tooltip
  -- it names renders perfectly, which is a test measuring a spelling rather than a behavior.
  -- red under: dropping the tooltip from any composed block, or the desc from a hand-written row.
  for i, row in ipairs(NS.Schema) do
    local where = "row #" .. i .. " (" .. tostring(row.path) .. ")"
    local body = row.tooltip or row.desc
    assertTrue(type(row.label) == "string" and row.label ~= "", where .. " needs a label")
    assertTrue(type(body) == "string" and body ~= "", where .. " needs a tooltip or desc")
  end
end)

test("every schema path is unique", function()
  -- FindSchemaRow returns the FIRST match, so a duplicate path silently shadows the later row:
  -- its widget writes the setting but /at get/set and the Defaults button read the other one.
  local seen = {}
  for _, row in ipairs(NS.Schema) do
    assertEqual(seen[row.path], nil, "duplicate schema path: " .. tostring(row.path))
    seen[row.path] = true
  end
end)

test("every schema row declares a default", function()
  -- ApplyDefault bails out on a nil default, so a row without one is silently skipped by
  -- /at reset, /at resetall and the per-panel Defaults button.
  --
  -- A `sessionOnly` row is exempt, and is the only thing that is: its value is not in the profile
  -- at all (core/Data.lua's session-settings registry answers it), so there is nothing for a reset
  -- to restore it TO. Giving the debug-console toggle a default would make "reset all settings"
  -- close a console window the player opened, which is not a setting.
  -- red under: adding a default to the console row, or dropping one from any stored row.
  for _, row in ipairs(NS.Schema) do
    if not row.sessionOnly then
      assertTrue(row.default ~= nil, tostring(row.path) .. " has no default to reset to")
    end
  end
end)

test("every row's default matches the value in defaults.profile", function()
  -- Two sources for one value: the schema row drives /at reset, defaults.profile drives a fresh
  -- profile and the RunMigrations backfill. If they disagree, resetting a setting lands somewhere
  -- other than where a brand-new profile starts.
  --
  -- A `sessionOnly` row is skipped: it has no profile value at all, so defaults.profile has nothing
  -- to agree with. Its `default` (the console's `false`) is only the value a reset writes back
  -- through its session set().
  --
  -- The minimap button is skipped for a DIFFERENT reason, not that one: its value is genuinely
  -- stored, but in the GLOBAL store and in LibDBIcon's own INVERTED spelling, so defaults.profile
  -- has nothing to say about it and defaults.global disagrees with the row on purpose (`hide =
  -- false` is `Minimap button = true`). tests/test_launcher.lua pins that pair head-on, which is
  -- where a reader should look for it.
  --
  -- The Position rows are skipped for a third reason (ATF-03): their default is the bar's stacked
  -- default position, which follows the player bar's height, while defaults.profile's `position`
  -- is nil, which IS that stacked default. tests/test_positionrows.lua pins the pair. The Attach
  -- rows (AT-6) are the same table's other leaves, for the same reason: "" (the screen) and CENTER
  -- are what a nil position means. tests/test_attach.lua pins them.
  local defaults = NS.defaults.profile
  for _, row in ipairs(NS.Schema) do
    local skip = row.sessionOnly or row.path == NS.Constants.MINIMAP_PATH
      or row.path:match("%.position%.[%a]+$") ~= nil
    local want = NS.ResolvePath(defaults, row.path)
    if type(row.default) == "table" and not skip then
      assertEqual(type(want), "table", row.path .. " default should be a table in both places")
      for k, v in pairs(row.default) do
        assertEqual(want[k], v, row.path .. "." .. tostring(k) .. " disagrees")
      end
    elseif not skip then
      assertEqual(row.default, want, row.path .. " default disagrees with defaults.profile")
    end
  end
end)

test("every persisted profile default is reachable from a schema row", function()
  -- The other direction: a default with no row is a setting the user can neither see in the panel
  -- nor reach via /at set. (`position` is exempt by construction — it defaults to nil, so it is
  -- not a key here; it is written by dragging and cleared explicitly by RestoreAllDefaults.)
  -- Appearance defaults now live two levels deep, at profile.units.<unit>.<key>, so walk that one
  -- extra level explicitly rather than a generic recursive walk (the shape is exactly two levels:
  -- flat globals at the root, and per-unit tables under `units`).
  -- `schemaVersion` is also exempt: it is the per-profile migration stamp (defaults/Profile.lua),
  -- bookkeeping the migration seam owns, not a user-facing setting. A schema row for it would put
  -- a "schema version" slider on a settings page and let `/at set schemaVersion 1` re-trigger the
  -- v3 lift on a live profile.
  local EXEMPT = { schemaVersion = true }
  local paths = {}
  for _, row in ipairs(NS.Schema) do paths[row.path] = true end
  for key, val in pairs(NS.defaults.profile) do
    -- 542 by name, not a bare `-- luacheck: ignore`: bare silences EVERY code on the line,
    -- so a genuine finding here would go quiet too. The empty branch is the point -- an
    -- exempt key is asserted about in neither direction -- and spelling it as a first arm
    -- keeps the three cases (exempt / units / flat) readable as one list.
    if EXEMPT[key] then -- luacheck: ignore 542
      -- bookkeeping, not a setting
    elseif key == "units" then
      for unitName, unitDefaults in pairs(val) do
        for field in pairs(unitDefaults) do
          local path = "units." .. unitName .. "." .. field
          assertTrue(paths[path], "profile default '" .. path .. "' has no schema row")
        end
      end
    elseif key == "sim" then
      -- The simulator's pace (SG-AT-1), one level deep: profile.sim.<field>.
      for field in pairs(val) do
        local path = "sim." .. field
        assertTrue(paths[path], "profile default '" .. path .. "' has no schema row")
      end
    elseif key == "general" then
      -- The fade (FF-2, General > Window), one level deep: profile.general.<field>.
      for field in pairs(val) do
        local path = "general." .. field
        assertTrue(paths[path], "profile default '" .. path .. "' has no schema row")
      end
    elseif key == "skin" then
      -- The skin choice (AT-01), one level deep: profile.skin.<field>.
      for field in pairs(val) do
        local path = "skin." .. field
        assertTrue(paths[path], "profile default '" .. path .. "' has no schema row")
      end
    else
      assertTrue(paths[key], "profile default '" .. key .. "' has no schema row")
    end
  end
end)

test("every number row declares a usable min/max range", function()
  for _, row in ipairs(NS.Schema) do
    if row.type == "number" then
      assertEqual(type(row.min), "number", row.path .. " needs a min for its slider and clamp")
      assertEqual(type(row.max), "number", row.path .. " needs a max")
      assertTrue(row.min < row.max, row.path .. " has an inverted range")
      assertTrue(row.default >= row.min and row.default <= row.max,
        row.path .. " default sits outside its own range")
    end
  end
end)

test("every string row supplies a values source", function()
  -- parseString validates against allowedValues(row). A free-text row (dialogControl = "EditBox")
  -- is the one exception: LibKa0s-Slash's parser leaves it unconstrained (SlashParse minor 10), so
  -- `/at set` takes any value; the Skin tab's Font and Texture overrides are two (AT-01), because a
  -- media pack may register its keys after the schema loads.
  for _, row in ipairs(NS.Schema) do
    if row.type == "string" and row.dialogControl ~= "EditBox" then
      local t = type(row.values)
      assertTrue(t == "function" or t == "table", row.path .. " needs values for its dropdown")
    end
  end
end)

-- ── the options-ui v2 adoption invariants ──────────────────────────────────────────
--
-- Three loops over the whole schema, each pinning one rule the library now depends on. They are
-- deliberately whole-schema rather than per-page: a rule that holds on the pages someone remembered
-- to list is a rule that stops holding the day a page is added.

test("every row on every page carries a `group`", function()
  -- options-ui-§13: a page whose rows declare no group cannot draw a strip. The library reports it
  -- and renders the page untabbed, which is a silent downgrade -- the page simply looks unlike
  -- every other page in the collection and nothing in a suite notices.
  --
  -- `skipRender` rows are exempt and are the only exemption: their widget is bespoke chrome, not a
  -- tab's content (the mirror flag, drawn in the Appearance page's header). They still carry a
  -- group naming their subject -- settings/UnitPanel.lua's partition is what keeps them out of the
  -- strip -- so this is an exemption from being COUNTED, not from being attributable.
  -- red under: deleting `group` from any row, on any page.
  for i, row in ipairs(NS.Schema) do
    local where = "row #" .. i .. " (" .. tostring(row.path) .. ")"
    assertTrue(type(row.group) == "string" and row.group ~= "",
      where .. " carries no group, so it belongs to no tab")
  end
end)

test("every color row is immediately followed by its class-color companion", function()
  -- options-ui-§17: the companion is placed immediately to the swatch's RIGHT, and in a
  -- two-column flow that means immediately after it in DECLARATION order. The composers guarantee
  -- it; this is what would notice a hand-written pair that got separated by a third row.
  --
  -- Walked over NS.Schema in registration order, which is the order the composers appended in and
  -- the order RenderRows fills the columns in.
  -- red under: inserting any row between a swatch and its companion, or dropping a companion.
  local seen = 0
  for i, row in ipairs(NS.Schema) do
    if row.type == "color" then
      seen = seen + 1
      local next_ = NS.Schema[i + 1]
      local where = row.path .. " (row #" .. i .. ")"
      assertTrue(next_ ~= nil and next_.type == "bool",
        where .. " has no companion bool beside it")
      assertTrue(next_.label == "Use class color",
        where .. "'s companion is labeled " .. tostring(next_ and next_.label))
      assertEqual(next_.group, row.group, where .. "'s companion sits on another tab")
      -- The pair may not be split across two lines by an odd number of widgets above it, and
      -- `startsLine` is what makes that a property of the declaration rather than of the count.
      assertEqual(row.startsLine, true, where .. " must start its own line")
    end
  end
  assertTrue(seen > 0, "the walk found no color rows at all")
end)

test("no color row carries `disabledIf`, and every pair declares whose class it means", function()
  -- Two halves of options-ui-§17, in one walk because they are the same rule from two sides.
  --
  -- `disabledIf` on a color row is anti-pattern #74: the swatch is still read for its ALPHA under
  -- class color, so graying it tells the player something untrue. The tooltip says it in words
  -- instead (H.CLASS_COLOR_NOTE).
  --
  -- `classColorSource` is DECLARED because the path cannot be trusted to say it: a row stored
  -- under `units.<unit>.` that drew the player's own spells would be player-scoped. On this addon
  -- every one of the four surfaces paints the tracked unit's own bar, so every pair is "unit" --
  -- and that declaration is what an audit reads.
  -- red under: a `disabledIf` coming back, or a pair silently reverting to the player's class.
  for _, row in ipairs(NS.Schema) do
    if row.type == "color" then
      assertEqual(row.disabledIf, nil, row.path .. " must never gray itself out")
      assertEqual(row.classColorSource, "unit", row.path .. " does not declare whose class it means")
      assertEqual(row.classColorUnit, row.unit, row.path .. " names a unit other than its own")
    end
  end
  -- The companion carries the same declaration, so an audit reading either row gets one answer.
  for i, row in ipairs(NS.Schema) do
    if row.type == "color" then
      local companion = NS.Schema[i + 1]
      assertEqual(companion.classColorSource, row.classColorSource,
        row.path .. " and its companion disagree about whose class")
      assertEqual(companion.classColorUnit, row.classColorUnit)
      assertEqual(companion.disabledIf, nil)
    end
  end
end)

test("every media-backed row answers a populated option list", function()
  -- This case outlived the defect it was written for, and that is the point of it. Through
  -- OptionsCompose minor 2 the composers declared `values` as a closure returning O.LSMValues(kind)
  -- -- a closure returning a CLOSURE, where enumList unwraps exactly once and expects a table. It
  -- got a function, answered an empty list, and gated its own "no options" report on `row.values ==
  -- nil`, so the dropdown rendered empty and nothing said why. settings/Appearance.lua carried a
  -- `fixMediaValues` that re-pointed each media row on the way past; LibKa0s v1.26.0 fixes it at
  -- source and the workaround is deleted. Minor 3 reads `O.LSMValues(kind)` ONCE, at
  -- row-declaration time, and assigns the deferred reader it hands back straight into `values`
  -- (libs/LibKa0s/OptionsCompose.lua:712, :760, :790), so enumList's single unwrap lands on a
  -- table. The contract at :382-389 is that a host's own `O.LSMValues` MUST RETURN A FUNCTION;
  -- this addon's does, and tests/test_data.lua:208 is what pins that.
  --
  -- What survives is the assertion, which was never about the workaround: a media-backed row must
  -- answer a list a player can open. It is now the ACCEPTANCE test for the upstream fix rather than
  -- the guard on a local patch, and it is what would catch the composer regressing to a double wrap
  -- in some future re-vendor -- the one failure mode that is silent in a live client.
  -- red under: an upstream `values` shape that answers a non-table, or an empty one.
  local seen = 0
  for _, row in ipairs(NS.Schema) do
    -- A free-text EditBox row is not media-backed: it names a key and offers no list (the Skin
    -- tab's Font and Texture overrides, AT-01, which the library's tab draws as its own dropdowns).
    if row.dialogControl and row.dialogControl ~= "EditBox" then
      seen = seen + 1
      local v = type(row.values) == "function" and row.values() or row.values
      assertEqual(type(v), "table",
        row.path .. " (" .. row.dialogControl .. ") answers " .. type(v) .. ", not a list")
      assertTrue(next(v) ~= nil, row.path .. " answers an EMPTY list, which cannot be opened")
    end
  end
  assertTrue(seen > 0, "the walk found no media-backed rows at all")
end)

test("`disabledIf` names a real sibling setting", function()
  -- A typo'd disabledIf reads nil, which is falsey, so the widget would simply never gray out —
  -- a silent failure with no error to notice. The bar family's is a predicate of the row, as the
  -- engine takes it (OptionsCompose minor 18), and has no path to resolve.
  for _, row in ipairs(NS.Schema) do
    if type(row.disabledIf) == "function" then
      assertEqual(type(row.disabledIf(row)), "boolean", row.path)
    elseif row.disabledIf then
      assertTrue(NS.ResolvePath(NS.defaults.profile, row.disabledIf) ~= nil,
        row.path .. " disabledIf='" .. row.disabledIf .. "' does not resolve")
    end
  end
end)

test("every schema row lands on a page the panel actually builds", function()
  local pages = { general = true, appearance = true, profiles = true }
  for _, row in ipairs(NS.Schema) do
    assertTrue(pages[row.page], tostring(row.path) .. " is on unknown page " .. tostring(row.page))
  end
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
  assertEqual(NS.FindSchemaRow("units.player.enabled").desc,
    "Show the Player bar and track absorbs on yourself.")
  assertEqual(NS.FindSchemaRow("units.target.enabled").desc,
    "Show the Target bar and track absorbs on your target. It appears only while you have a target.")
  assertEqual(NS.FindSchemaRow("units.focus.enabled").desc,
    "Show the Focus bar and track absorbs on your focus. It appears only while you have a focus.")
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
  -- The Update throttle (seconds) slider is the addon-wide performance knob XC-23 sends to a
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
  assertEqual(throttle.label, "Update throttle (seconds)")   -- options-ui-§21 units, XC-08
  assertEqual(throttle.desc, "Fastest the bars repaint during a burst of changes. Applies to every "
    .. "bar. Lower = snappier but more CPU.")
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
      "Width of this bar, in pixels. Multiplied by Master scale on General > Master controls.")
    assertEqual(row(p .. "barHeight").label, "Bar height (px)")
    assertEqual(row(p .. "barHeight").desc,
      "Height of this bar, in pixels. Multiplied by Master scale on General > Master controls.")
    assertEqual(row(p .. "barWidth").fmt, "%d px", "the readout stays")
    assertEqual(row(p .. "bgTexture").label, "Background texture")
    assertEqual(row(p .. "bgTexture").desc, "Texture drawn behind the fill, across the whole bar. "
      .. "Not read while Use the skin's texture (Fill) is on.")
    assertEqual(row(p .. "barAlpha").label, "Bar opacity", "the composed label stays canonical")
    assertEqual(row(p .. "barAlpha").tooltip, "Opacity of this whole bar (fill, background, border, "
      .. "text). Multiplied by Master opacity on General > Master controls.")
    -- A heal-absorb bar links to the Player heal absorb bar (AT-8).
    local source = NS.Units.LinkSource(unit)
    if source then
      local name = NS.Units.LABEL[source]
      assertEqual(row(p .. "mirror").label, "Link to " .. name)
      assertEqual(row(p .. "mirror").desc, "Use the " .. name .. " bar's look for this bar (all appearance "
        .. "settings). Position and enable stay this bar's own.")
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
