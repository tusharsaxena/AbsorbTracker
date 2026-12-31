local T = _G.AT_TEST
local NS = T.NS
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

-- The invariants every row of the live schema has to hold, peeled out of tests/test_schema.lua when
-- that file sat in the 1000-1500 line band for a third release run (AT-103). What stays there is the
-- schema's machinery: page and tab order, validation, the write seam, paths, and the stub.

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
