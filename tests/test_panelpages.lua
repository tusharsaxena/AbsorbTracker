local T = _G.AT_TEST
local NS = T.NS
local test, assertEqual, assertTrue, assertFalse =
  T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- The settings pages as the harness's OnEnable built them, driven through their real canvases:
-- settings/UnitPanel.lua's per-unit Appearance page (the Unit picker, the chrome block, the mirror
-- controls, the tab strip and the two-tier refresher) and the General page's inline Reset position
-- button, with `/at resetposition` alongside it because both run Helpers.ResetAllPositions.
--
-- Peeled out of tests/test_helpers.lua when that file neared the layout-§1 cap (review finding
-- AbsorbTracker-R-14). The cases moved verbatim and in their original order, and the runner loads
-- this file straight after test_helpers, so the shared environment they see is unchanged. That
-- order is load-bearing: the first case below asserts the Appearance page has not rendered yet, so
-- nothing earlier in the run may fire its OnShow.

local Helpers = NS.Helpers

-- ── The Appearance page: Unit banner + mirror header + tab strip ───────────────────

-- Reach the real Appearance page canvas the harness built, then drive its OnShow.
local function barPanel()
  return T.mocks.__subcategories["Appearance"]
end

-- FIRST, before anything below fires an OnShow, and that position is the case. It used to live in
-- tests/test_widgets.lua against the Font page, which worked only because nothing had opened that
-- page yet; the Appearance collapse left no unopened page there, and a case that depends on
-- which OTHER file ran first is a case that passes for the wrong reason. Asserted here, where the
-- ordering is local and visible.
test("a page renders nothing until its first OnShow", function()
  -- The body is deferred because ctx.body has zero width at enable time and AceGUI lays children
  -- out against the container's current width.
  local panel = barPanel()
  assertTrue(panel:GetScript("OnShow") ~= nil, "the deferred render is wired to OnShow")
  assertEqual(panel.defaultsBtn, nil, "and nothing has been built yet")
end)

test("the Appearance page opens on the player unit with no mirror controls", function()
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  assertEqual(ctx.unit, "player")
end)

-- Depth-first, because the header is laid out by LibKa0s-Options' RenderGrid rather than by hand:
-- every item — wide or paired — lands inside a full-width Flow SimpleGroup that RenderGrid adds to
-- the scroll, so nothing the header builds is a direct child of ctx.scroll any more.
local function findWidget(root, pred)
  for _, child in ipairs(root.children or {}) do
    if pred(child) then return child end
    local hit = findWidget(child, pred)
    if hit then return hit end
  end
end

local function isUnitDropdown(w) return w.type == "Dropdown" and w.labelText == "Unit" end

-- The widgets in the page's ONE chrome block (options-ui-§14), in creation order: the Unit picker,
-- and for target/focus the mirror checkbox and the copy button. They are not in the scroll and they
-- are not the library's, so `findWidget` cannot see them: RenderUnitPanel records them on
-- ctx.__chromeWidgets, the only handle a suite has on a widget a click would reach (the library
-- releases them, with the band's group, since LibKa0s v1.130.0).
local function chromeWidget(ctx, pred)
  for _, w in ipairs(ctx.__chromeWidgets or {}) do
    if pred(w) then return w end
  end
end

local function chromeLabel(ctx, label)
  return chromeWidget(ctx, function(w) return w.labelText == label end)
end

local function chromeButton(ctx, text)
  return chromeWidget(ctx, function(w) return w.type == "Button" and w.text == text end)
end

test("the Unit picker is in the page's chrome block, and is the page's only picker", function()
  -- options-ui-§14: the picker for "which thing is this page editing" belongs in the chrome band
  -- above the strip, and there must be exactly ONE of it. Three pages used to draw three copies of
  -- this dropdown into three scrolls over one piece of state. It is built INSIDE H.PageHeader's
  -- frame rather than through H.PageBanner, because §14 allows a page one chrome block and this
  -- one also carries the two page-wide mirror controls.
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  local dd = ctx.__bannerWidget
  assertTrue(dd ~= nil, "no Unit banner was rendered")
  assertEqual(dd.labelText, "Unit")
  -- Six units since the heal-absorb bars (AT-8), each named by its label.
  assertEqual(#dd.order, 6)
  assertEqual(dd.order[1], "player")
  assertEqual(dd.order[4], "playerheal")
  assertEqual(dd.list.playerheal, "Player heal absorb")
  assertEqual(dd.value, "player")
  assertEqual(findWidget(ctx.scroll, isUnitDropdown), nil,
    "the scroll must carry no second copy of the picker")
end)

test("switching the picker to focus re-renders the page for that unit", function()
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  local dd = ctx.__bannerWidget
  assertTrue(dd ~= nil, "no Unit banner was rendered")

  -- The mirror checkbox only exists for target/focus, never for player (buildChromeBlock returns
  -- at `if ctx.unit == "player"`). So its presence/absence is a proxy for "did the page actually
  -- get rebuilt for the new unit" — asserting only ctx.unit would pass even if the OnValueChanged
  -- callback dropped its RenderUnitPanel call and merely reassigned the field.
  local function hasMirrorCheckbox()
    return chromeLabel(ctx, "Link to Player") ~= nil
  end
  assertTrue(not hasMirrorCheckbox(), "the player page has no mirror controls before the switch")

  dd:__fire("OnValueChanged", "focus")
  assertEqual(ctx.unit, "focus")
  assertTrue(hasMirrorCheckbox(),
    "switching to focus must actually re-render the page, not just flip ctx.unit")

  NS.Helpers.RenderUnitPanel(ctx, "appearance")   -- restore to a known state for later tests
  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

-- ── The band's enable box (item 020, ABS-L01, L08, L13) ──────────────────────────────
--
-- The selected unit's `units.<unit>.enabled` is drawn in the band's one row, quarter cell 2 (the
-- right side of the left half), beside the Unit picker, for every unit (the player too). The row is
-- stamped page = "appearance", group = "Unit" (Appearance's Defaults resets it; General's Defaults
-- does not touch it and its tooltip no longer mentions it), so this box is bespoke, like the link
-- checkbox: it writes through NS.SetByPath, so the row's onChange fires exactly as `/at toggle`
-- and `/at set` make it fire, and the block's refresher re-syncs it.

-- The body line(s) a widget's tooltip shows, read the way AttachTooltip shows them.
local function tooltipLines(widget)
  local tip, lines = T.mocks.GameTooltip, {}
  local saved = rawget(tip, "AddLine")
  rawset(tip, "AddLine", function(_, text) lines[#lines + 1] = text end)
  local ok, err = pcall(widget.callbacks.OnEnter)
  rawset(tip, "AddLine", saved)
  assertTrue(ok, tostring(err))
  return lines
end

test("the band draws Enable this unit beside the picker, for every unit", function()
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  for _, unit in ipairs(NS.Units.LIST) do
    ctx.unit = unit
    NS.Helpers.RenderUnitPanel(ctx, "appearance")
    local cb = chromeLabel(ctx, "Enable this unit")
    assertTrue(cb ~= nil, unit .. ": no enable box in the band")
    assertEqual(ctx.__chromeWidgets[2], cb, unit .. ": the box is the band's second widget, after the picker")
    assertEqual(cb.value, NS.Units.IsEnabled(unit), unit .. ": the box shows the stored state")
    local lines = tooltipLines(cb)
    assertEqual(lines[1], NS.FindSchemaRow("units." .. unit .. ".enabled").desc,
      unit .. ": the box's tooltip is the row's own per-unit words")
    assertEqual(findWidget(ctx.scroll, function(w) return w.labelText == "Enable this unit" end),
      nil, unit .. ": and no copy of it in the scroll")
  end
  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

test("the band's enable box writes through SetByPath, and the refresher re-syncs it", function()
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  ctx.unit = "target"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
  local was = NS.Units.IsEnabled("target")

  local realSet, writes = NS.SetByPath, {}
  NS.SetByPath = function(path, value, ...)
    writes[#writes + 1] = path
    return realSet(path, value, ...)
  end
  local ok, err = pcall(function()
    chromeLabel(ctx, "Enable this unit"):__fire("OnValueChanged", not was)
  end)
  NS.SetByPath = realSet
  assertTrue(ok, tostring(err))
  assertEqual(writes[1], "units.target.enabled", "the box writes its one path through the seam")
  assertEqual(NS.Units.IsEnabled("target"), not was, "and the stored state follows")

  -- A write from elsewhere (`/at toggle target`) while the page is on screen: the block's refresher
  -- re-syncs the box in place.
  panel:Show()
  NS.SetByPath("units.target.enabled", was)
  NS.Helpers.RefreshAllPanels()
  assertEqual(chromeLabel(ctx, "Enable this unit").value, was, "the refresher re-syncs the box")

  panel:Hide()
  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

-- ── The tab strip (options-ui-§13) ────────────────────────────────────────────────
--
-- The mock records nothing about a Button's text, so a tab cannot be asserted by its label. What it
-- does record is `__enabled`, and that is enough to pin the whole contract: makeTab disables
-- exactly the ACTIVE tab (a disabled button does not highlight and does not fire, which is how
-- Blizzard's own tab groups mark selection), so the index of the one disabled button IS the
-- selected tab's position in the strip.

-- The strip's buttons, in tab order. ctx.__tabKids also holds the content panel TabStrip draws
-- under the tabs, which is a Frame rather than a Button — filtered out here rather than counted,
-- because it is not a tab and a count that included it would be one off forever.
local function tabButtons(ctx)
  local out = {}
  for _, f in ipairs(ctx.__tabKids or {}) do
    if f.__frameType == "Button" then out[#out + 1] = f end
  end
  return out
end

-- The strip the page owes: one tab per distinct `group` among the unit's DRAWN rows, in declaration
-- order. Derived here from the schema rather than read back from the page's own partition, so a
-- case comparing it with the buttons on screen compares two independent answers.
local function tabNames(ctx)
  local names, seen = {}, {}
  for _, row in ipairs(NS.SchemaForPage("appearance", ctx.unit)) do
    if row.group and not row.skipRender and not seen[row.group] then
      seen[row.group] = true
      names[#names + 1] = row.group
    end
  end
  return names
end

test("the Appearance page draws one tab per schema group, in declaration order", function()
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  ctx.unit = "player"
  ctx.activeTab = nil
  NS.Helpers.RenderUnitPanel(ctx, "appearance")

  local names = tabNames(ctx)
  assertEqual(#tabButtons(ctx), #names, "one button per group, and no more")
  assertEqual(ctx.activeTab, names[1],
    "a page with no tab selected opens on the first, never blank")

  local disabled = {}
  for i, b in ipairs(tabButtons(ctx)) do
    if not b.__enabled then disabled[#disabled + 1] = i end
  end
  assertEqual(#disabled, 1, "exactly one tab is marked selected")
  assertEqual(disabled[1], 1, "and it is the one ctx.activeTab names")
end)

test("clicking a tab switches the page to that tab's rows and nothing else's", function()
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  ctx.unit = "player"
  ctx.activeTab = nil
  NS.Helpers.RenderUnitPanel(ctx, "appearance")

  local names = tabNames(ctx)
  local textIndex
  for i, n in ipairs(names) do if n == "Text" then textIndex = i end end
  assertTrue(textIndex ~= nil, "the Appearance page has a Text tab")

  tabButtons(ctx)[textIndex]:__fire("OnClick")
  assertEqual(ctx.activeTab, "Text", "the click must retarget the page, not just repaint it")

  local labels = {}
  local function walk(w)
    for _, child in ipairs(w.children or {}) do
      if child.labelText then labels[child.labelText] = true end
      walk(child)
    end
  end
  walk(ctx.scroll)
  assertTrue(labels["Font size"], "the Text tab's own rows must be on screen")
  assertTrue(not labels["Bar width (px)"],
    "and the tab it came from must be gone, not stacked above it")

  ctx.activeTab = nil
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

test("a tab click keeps the chrome block, and never grows a second copy of it", function()
  -- The page hands RenderTabbedSchema a `rerender` (OptionsTabs minor 8), so a tab click re-runs
  -- the whole page render, block included, rather than the library's ClearScroll + rows-only
  -- redraw. The block is drawn once per render and its ledger replaced, never stacked.
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")

  tabButtons(ctx)[2]:__fire("OnClick")
  assertTrue(ctx.__bannerWidget ~= nil, "the picker survives a tab click")
  assertEqual(#ctx.__chromeKids, 2,
    "the chrome ledger holds the block's frame and its divider, never a second set")
  assertEqual(findWidget(ctx.scroll, isUnitDropdown), nil, "and no copy leaked into the scroll")

  ctx.activeTab = nil
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

-- What a linked unit's tabs say (D-2 of the settings review of 2026-12-30).
local MIRROR_HINT = "Linked to Player. Size, layer, bar and text come from the Player bar. "
  .. "Untick Link to Player above to give this unit its own look."

test("a mirrored unit STILL gets its tab strip, with the mirrored state as content", function()
  -- The reversal. A mirrored unit used to get no strip at all, on the argument that its five tabs
  -- hold nothing to click through. options-ui-§13 answers that the other way round: the strip is a
  -- property of the PAGE, not of its state, so the page that loses its chrome for one state is the
  -- page that looks broken -- and the only exemptions are pages the flow engine never renders,
  -- which this is not. So the strip is drawn first and unconditionally, and the empty state is
  -- content INSIDE the page.
  -- red under: restoring the `if not mirrored` branch around the strip, or dropping the hint.
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  NS.db.profile.units.focus.mirror = true
  ctx.unit = "focus"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")

  assertEqual(#tabButtons(ctx), #tabNames(ctx), "a mirrored unit gets the same strip as any other")
  assertTrue(#tabButtons(ctx) > 0, "and that strip is not empty")
  assertTrue(ctx.__bannerWidget ~= nil, "the Unit picker is still there")

  local texts = {}
  local function walk(w)
    for _, child in ipairs(w.children or {}) do
      if child.text then texts[child.text] = true end
      walk(child)
    end
  end
  walk(ctx.scroll)
  assertTrue(texts[MIRROR_HINT],
    "the mirrored state is explained in the page body, under the strip")

  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

test("a mirrored unit shows its chrome block and none of the linked rows", function()
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  NS.db.profile.units.focus.mirror = true
  ctx.unit = "focus"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")

  local labels = {}
  local function walk(w)
    for _, child in ipairs(w.children or {}) do
      if child.labelText then labels[child.labelText] = true end
      walk(child)
    end
  end
  walk(ctx.scroll)

  assertTrue(chromeLabel(ctx, "Link to Player") ~= nil,
    "the mirror checkbox is in the chrome block")
  assertTrue(not labels["Bar width (px)"], "mirrored appearance rows must be hidden")
  -- The enable box is in the chrome block beside the picker (item 020, ABS-L01), never in the
  -- body, so a linked unit keeps it while its tabs show the hint.
  assertTrue(not labels["Enable this unit"], "the enable box is never drawn in the scroll")
  assertTrue(chromeLabel(ctx, "Enable this unit") ~= nil, "a linked unit keeps its enable box")

  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

test("unchecking the mirror reveals the appearance rows", function()
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  NS.db.profile.units.focus.mirror = false
  ctx.unit = "focus"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")

  local labels = {}
  local function walk(w)
    for _, child in ipairs(w.children or {}) do
      if child.labelText then labels[child.labelText] = true end
      walk(child)
    end
  end
  walk(ctx.scroll)
  assertTrue(labels["Bar width (px)"], "an unlinked unit must expose its own appearance rows")

  NS.db.profile.units.focus.mirror = true
  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

test("the copy button snapshots the player's styling and clears the mirror", function()
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  NS.db.profile.units.player.barWidth = 288
  NS.db.profile.units.target.mirror = true
  ctx.unit = "target"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")

  local btn = chromeButton(ctx, "Copy from Player")
  assertTrue(btn ~= nil, "no copy button was rendered")
  btn:__fire("OnClick")

  assertEqual(NS.db.profile.units.target.mirror, false)
  assertEqual(NS.db.profile.units.target.barWidth, 288)

  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

test("a page Defaults button resets that page across every unit", function()
  NS.db.profile.units.player.barWidth = 111
  NS.db.profile.units.target.barWidth = 222
  NS.db.profile.units.focus.barWidth  = 333
  NS.Helpers.RestoreDefaults("appearance")
  assertEqual(NS.db.profile.units.player.barWidth, NS.unitDefaults.barWidth)
  assertEqual(NS.db.profile.units.target.barWidth, NS.unitDefaults.barWidth)
  assertEqual(NS.db.profile.units.focus.barWidth,  NS.unitDefaults.barWidth)
end)

test("RestoreAllDefaults clears all three saved positions", function()
  for _, u in ipairs(NS.Units.LIST) do
    NS.db.profile.units[u].position = { point = "TOP", relPoint = "TOP", x = 1, y = 1 }
  end
  NS.Helpers.RestoreAllDefaults()
  for _, u in ipairs(NS.Units.LIST) do
    assertEqual(NS.db.profile.units[u].position, nil, u .. "'s position survived the reset")
  end
end)

test("the mirror checkbox renders exactly once — the block owns it, RenderRows must skip it",
  function()
  -- RenderRows is handed BOTH perUnitRows (which includes the alwaysPerUnit+skipRender mirror
  -- row) and styledRows. If it ignored `row.skipRender`, the mirror row would render a second,
  -- bespoke CheckBox down in the body with the same label as the block's — a set-membership
  -- check (labels[x] = true) cannot see that duplicate, so this counts occurrences instead.
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  ctx.unit = "focus"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")

  local count = 0
  local function walk(w)
    for _, child in ipairs(w.children or {}) do
      if child.labelText == "Link to Player" then count = count + 1 end
      walk(child)
    end
  end
  walk(ctx.scroll)
  for _, w in ipairs(ctx.__chromeWidgets or {}) do
    if w.labelText == "Link to Player" then count = count + 1 end
  end
  assertEqual(count, 1,
    "the mirror checkbox must appear exactly once (the chrome block), never again from the body")

  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

-- ── the page's one chrome block (options-ui-§14) ──────────────────────────────────
--
-- These five replace the three that pinned the mirror header's layout INSIDE the scroll. The header
-- was RenderGrid'd into the scroll below the strip, which is exactly what §14 forbids for a control
-- that applies to every tab; the layout those three measured is gone with it. What is pinned now is
-- where the page-wide controls live, what the block reserves for them, what a raise inside it
-- costs, that its widgets go back to AceGUI's pool, and that the one row still in the scroll keeps
-- the page's vertical rhythm.

test("the page-wide mirror controls sit in the chrome block, never in the scroll", function()
  -- options-ui-§14: "Controls that apply to every tab MUST sit in that band too, above the strip --
  -- never in the scroll below it", and it names copy among the page-wide acts. Both controls govern
  -- all five tabs -- mirroring replaces every tab's rows with the hint, CopyFromPlayer copies every
  -- appearance key -- so drawn in the scroll they read as belonging to whichever tab happens to be
  -- selected, and vanish on the next click. They were drawn there until this change.
  -- red under: handing either control back to Helpers.RenderGrid.
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  ctx.unit = "focus"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")

  assertTrue(chromeLabel(ctx, "Link to Player") ~= nil,
    "the mirror checkbox belongs to the chrome block")
  assertTrue(chromeButton(ctx, "Copy from Player") ~= nil,
    "and so does the copy button")
  assertEqual(findWidget(ctx.scroll, function(w)
    return w.labelText == "Link to Player"
        or w.text == "Copy from Player"
  end), nil, "neither may be drawn into the scroll under the strip")

  -- ONE block, and the picker is inside it. PageHeader and PageBanner release the same ledger and
  -- write the same ctx.__bannerHeight, so a page calling both would draw one band and leave the
  -- other's widgets orphaned in it. The ledger holds the block's frame and its divider, and the
  -- picker is a widget of the block rather than a second entry.
  -- red under: swapping the picker back to Helpers.PageBanner.
  assertEqual(#ctx.__chromeKids, 2,
    "the chrome ledger holds one block frame and one divider, never a second block")
  assertTrue(chromeLabel(ctx, "Unit") ~= nil, "and the picker is built inside that one block")

  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

-- ── One band row for every unit (item 020, ABS-L11) ─────────────────────────────────
--
-- options-ui-§14: the band is ONE ROW, and its height MUST NOT depend on the selected instance.
-- Four quarter cells, [Unit][Enable this unit][Link to Player][Copy from Player], the last two
-- empty for the player, so switching the picker never moves the strip or any control.

-- Render `unit` with every chrome widget's frame recording the anchors it is given. The widgets
-- are inert data recorders whose frames answer SetPoint through the catch-all, so the recorder is
-- installed on each frame as the widget is created, and the real Create is put back afterwards.
local function renderRecordingAnchors(ctx, unit)
  local AceGUI = NS.AceGUI
  local realCreate = rawget(AceGUI, "Create")
  rawset(AceGUI, "Create", function(self, wtype)
    local w = realCreate(self, wtype)
    if w.frame then
      w.frame.__anchors = {}
      rawset(w.frame, "ClearAllPoints", function(f) f.__anchors = {} end)
      rawset(w.frame, "SetPoint", function(f, point, rel, relPoint, x, y)
        f.__anchors[point] = { rel = rel, relPoint = relPoint, x = x or 0, y = y or 0 }
      end)
    end
    return w
  end)
  ctx.unit = unit
  local ok, err = pcall(NS.Helpers.RenderUnitPanel, ctx, "appearance")
  rawset(AceGUI, "Create", realCreate)
  assertTrue(ok, tostring(err))
end

-- The band's AceGUI group (OptionsHeader minor 2's `layout`, G-36): the container whose first child
-- is this render's Unit picker. The library's own slots for it are private, so it is found the way
-- a widget is, through the factory's record of everything it handed out.
local function bandGroup(ctx)
  local created = NS.AceGUI.__created
  for i = #created, 1, -1 do
    local w = created[i]
    if w.type == "SimpleGroup" and w.children and w.children[1] == ctx.__bannerWidget then return w end
  end
end

test("the chrome band is the same height for every unit", function()
  -- red under: chromeBlockHeight adding a second row for target and focus.
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  local band = {}
  for _, unit in ipairs(NS.Units.LIST) do
    ctx.unit = unit
    NS.Helpers.RenderUnitPanel(ctx, "appearance")
    band[unit] = ctx.__bannerHeight
  end
  assertTrue(type(band.player) == "number" and band.player > 0, "the player's block reserves a band")
  assertEqual(band.target, band.player, "Target's band is the Player's height")
  assertEqual(band.focus, band.player, "Focus's band is the Player's height")

  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

test("the four band controls sit on one row, at the same x for every unit", function()
  -- G-36 (LibKa0s v1.130.0): the controls are quarter cells of the library's Flow group, in order,
  -- and the player's two empty cells come last, so the picker and the enable box are cells 1 and 2
  -- for every unit. AceGUI's Flow lines the boxes up with the dropdown's control; the host anchors
  -- nothing itself.
  -- red under: building the block into the band frame by hand again (no group child, or a host
  -- SetPoint on a control), or a cell that is not a quarter.
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx

  local expect = {
    player = { "Unit", "Enable this unit" },
    target = { "Unit", "Enable this unit", "Link to Player", "Copy from Player" },
    focus  = { "Unit", "Enable this unit", "Link to Player", "Copy from Player" },
    -- The heal-absorb bars (AT-8) link to and copy from the Player heal absorb bar.
    playerheal = { "Unit", "Enable this unit" },
    targetheal = { "Unit", "Enable this unit", "Link to Player heal absorb", "Copy from Player heal absorb" },
    focusheal  = { "Unit", "Enable this unit", "Link to Player heal absorb", "Copy from Player heal absorb" },
  }
  for _, unit in ipairs(NS.Units.LIST) do
    renderRecordingAnchors(ctx, unit)
    local group = bandGroup(ctx)
    assertTrue(group ~= nil, unit .. ": the block is drawn into the library's band group")
    assertEqual(group.layout, "Flow", unit .. ": a Flow row")
    assertEqual(#group.children, #expect[unit], unit .. ": one child per drawn control")
    for i, want in ipairs(expect[unit]) do
      local w = group.children[i]
      assertEqual(w.labelText or w.text, want, unit .. ": cell " .. i)
      assertEqual(w.relativeWidth, 0.25, unit .. ": cell " .. i .. " is a quarter of the band")
      assertEqual(next(w.frame.__anchors or {}), nil, unit .. ": the host anchors no control itself")
      assertEqual(ctx.__chromeWidgets[i], w, unit .. ": the test seam lists the cells in order")
    end
  end

  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

test("a raise inside the chrome block costs the block, not the page", function()
  -- H.PageHeader pcalls the builder and reports the raise. The hand-rolled header this replaced was
  -- pcall'd per ITEM by RenderGrid, which is the guarantee a block drawn in one go cannot make --
  -- so what has to hold is the coarser one: the strip and every row under it still render, and the
  -- user is told. AttachTooltip is the seam every block widget touches, so failing it for one label
  -- is the cheapest faithful stand-in for "an AceGUI widget error inside the block".
  -- red under: dropping the pcall in O.PageHeader, or building the block outside it.
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  NS.db.profile.units.focus.mirror = false
  ctx.unit = "focus"

  local out = {}
  local cf  = T.mocks.DEFAULT_CHAT_FRAME
  local oldMsg = rawget(cf, "AddMessage")
  cf.AddMessage = function(_, msg) out[#out + 1] = msg end

  local saved = Helpers.AttachTooltip
  Helpers.AttachTooltip = function(w, label, desc)
    if label == "Link to Player" then error("simulated widget failure") end
    return saved(w, label, desc)
  end
  local ok = pcall(NS.Helpers.RenderUnitPanel, ctx, "appearance")
  Helpers.AttachTooltip = saved
  cf.AddMessage = oldMsg

  assertTrue(ok, "RenderUnitPanel must not raise")
  assertTrue(#tabButtons(ctx) > 0, "the strip must still be drawn")
  assertTrue(findWidget(ctx.scroll, function(w) return w.labelText == "Bar width (px)" end) ~= nil,
    "and the schema rows below the block must still render")
  local joined = table.concat(out, "\n")
  assertTrue(joined:find("simulated widget failure", 1, true) ~= nil,
    "the block's failure must be reported, not swallowed: " .. joined)

  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

test("a raise in the unit panel body is reported as one space-joined chat line", function()
  -- settings/UnitPanel.lua hands the printer the label and the raw error as two PARTS rather than a
  -- pre-formatted line (events-frames-taint-§8's SHOULD half); NS.Print SafeToStrings each part and
  -- joins them with one space, so the line is byte-identical to the old ("...: %s"):format.
  -- red under: a changed separator (the label passed with its own trailing space prints two).
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx

  local out = {}
  local cf  = T.mocks.DEFAULT_CHAT_FRAME
  local oldMsg = rawget(cf, "AddMessage")
  cf.AddMessage = function(_, msg) out[#out + 1] = msg end
  local saved = NS.SchemaForPage
  NS.SchemaForPage = function() error("simulated body failure", 0) end
  local ok = pcall(NS.Helpers.RenderUnitPanel, ctx, "appearance")
  NS.SchemaForPage = saved
  cf.AddMessage = oldMsg

  assertTrue(ok, "RenderUnitPanel must not raise")
  local hit
  for _, line in ipairs(out) do
    if line:find("Unit panel render failed", 1, true) then hit = line end
  end
  assertTrue(hit ~= nil, "the failure must be reported: " .. table.concat(out, " / "))
  assertEqual(hit:match("Unit panel render failed.*$"), "Unit panel render failed: simulated body failure")
  assertTrue(hit:sub(-#"simulated body failure") == "simulated body failure", "nothing trails the error")

  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

test("the chrome block's group goes back to AceGUI's pool one render late, never while in use",
  function()
  -- The band's group is the library's since LibKa0s v1.130.0 (OptionsHeader minor 2, G-36): the
  -- next PageHeader hides the group this render drew and holds it, and the one after releases it,
  -- with every widget in it. A render is usually reached from one of the block's own callbacks, so
  -- the group holding that widget must still be out of the pool when the callback returns.
  -- red under: the host releasing the block itself on the way in, or the page not passing `layout`.
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  ctx.unit = "focus"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
  local first = bandGroup(ctx)
  assertTrue(first ~= nil and #first.children == 4,
    "the block holds the picker, the enable box, the link checkbox and the copy button")

  -- Driven from the picker's OWN callback, which is how a render is usually reached.
  ctx.__bannerWidget:__fire("OnValueChanged", "target")
  local second = bandGroup(ctx)
  assertTrue(second ~= nil and second ~= first, "the re-render draws a fresh group")
  assertFalse(first.__released, "the group whose picker started the render is held, not pooled")

  NS.Helpers.RenderUnitPanel(ctx, "appearance")
  assertTrue(first.__released, "one render later the library releases it")
  assertFalse(second.__released, "and holds the group the last render drew")
  assertFalse(bandGroup(ctx).__released, "the live group is never released")

  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

test("the mirrored hint is a full-width line followed by a ROW_VSPACER", function()
  -- What is left in a mirrored unit's scroll on Bar and Text: RenderTabbedSchema's disabled notice (a
  -- full-width Label, through TextRow) and the ROW_VSPACER the library adds under it, so the hint
  -- keeps the vertical rhythm of a schema row -- and nothing after them (disabledReplaces).
  -- AddSpacer builds a SimpleGroup with a fixed height, which is what tells the spacer apart.
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  NS.db.profile.units.focus.mirror = true
  ctx.unit, ctx.activeTab = "focus", "Bar"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")

  local kids = ctx.scroll.children
  assertEqual(kids[1].type, "Label", "the hint is a line of its own")
  assertEqual(kids[1].text, MIRROR_HINT)
  assertEqual(kids[2].type, "SimpleGroup")
  assertEqual(kids[2].height, Helpers.ROW_VSPACER, "and it is followed by a ROW_VSPACER")
  assertEqual(kids[3], nil, "and nothing under it: the hint replaces the rows")

  -- Size and position draws the same line and spacer, and then the bar's own place (D-2).
  ctx.activeTab = "Size and position"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
  kids = ctx.scroll.children
  assertEqual(kids[1].text, MIRROR_HINT)
  assertEqual(kids[2].height, Helpers.ROW_VSPACER)
  assertTrue(kids[3] ~= nil, "Position and Attach follow the hint")

  ctx.unit, ctx.activeTab = "player", nil
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
end)

test("ClearScroll resets ctx.refreshers, so repeated renders do not leak stale closures",
  function()
  -- Every RenderField call appends one refresher closure. Without ClearScroll wiping the table,
  -- each OnShow / unit switch would grow ctx.refreshers forever with closures over widgets that
  -- ReleaseChildren already tore down — and RefreshAllPanels pcalls every one of them on every
  -- /at set, profile change, and Reset All.
  local panel = barPanel()
  panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
  local firstCount = #ctx.refreshers
  assertTrue(firstCount > 0, "the render registered at least one refresher")

  NS.Helpers.RenderUnitPanel(ctx, "appearance")
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
  NS.Helpers.RenderUnitPanel(ctx, "appearance")

  assertEqual(#ctx.refreshers, firstCount,
    "re-rendering the SAME unit repeatedly must not grow ctx.refreshers")

  ctx.unit = "focus"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")

  assertEqual(#ctx.refreshers, firstCount,
    "switching units and back must also leave ctx.refreshers at a stable size")
end)

-- ── The General page's inline action buttons ────────────────────────────────────

-- Nothing in the suite reached Helpers.InlineButtonPair's onClick before this. The General page's
-- ctx is private to Helpers' `renderedPanels` list and there is no __lastUnitCtx equivalent for
-- it, so the "Reset Position" button was structurally untestable -- which is exactly how it
-- shipped as a silent no-op (it nil'd `db.profile.position`, the pre-v3 FLAT key the v3 migration
-- DELETES, while every bar re-anchors from units.<unit>.position). The harness's AceGUI factory
-- records every widget it hands out; that is the seam used here.
--
-- The General page's button, not the Appearance page's: since ATF-03 each bar's Position block
-- carries its own "Reset position" too (the one bar the page edits). General's is the one in the
-- button pair beside "Reset all settings", so the row holding both is what is looked for.
local function aceGUIButton(text)
  for _, w in ipairs(NS.AceGUI.__created) do
    local mine, paired
    for _, child in ipairs(w.children or {}) do
      if child.type == "Button" and child.text == text then mine = child end
      if child.type == "Button" and child.text == "Reset all settings" then paired = true end
    end
    if mine and paired then return mine end
  end
end

test("the General page's Reset position button clears EVERY unit's saved position", function()
  T.mocks.__subcategories["General"]:__fire("OnShow")
  local btn = aceGUIButton("Reset position")
  assertTrue(btn ~= nil, "no Reset position button was rendered on the General page")

  for _, u in ipairs(NS.Units.LIST) do
    NS.Units.SetPosition(u, { point = "TOP", relPoint = "TOP", x = 7, y = 7 })
  end
  btn:__fire("OnClick")
  for _, u in ipairs(NS.Units.LIST) do
    assertEqual(NS.Units.Position(u), nil,
      u .. "'s saved position survived the Reset position button")
  end
end)

test("the Reset position button and /at resetposition run the SAME shared helper", function()
  -- Helpers.RestoreAllDefaults's own comment records that the panel and the CLI diverged on
  -- exactly this once and were unified. Assert the delegation, not just the outcome, so a future
  -- re-inlined loop is caught even if it happens to behave identically on the day it lands.
  T.mocks.__subcategories["General"]:__fire("OnShow")
  local btn = aceGUIButton("Reset position")
  local real, calls = NS.Helpers.ResetAllPositions, 0
  NS.Helpers.ResetAllPositions = function() calls = calls + 1; return real() end

  btn:__fire("OnClick")
  assertEqual(calls, 1, "the panel button must delegate to Helpers.ResetAllPositions")
  NS.Slash:OnSlash("resetposition")
  assertEqual(calls, 2, "and so must the slash verb")

  NS.Helpers.ResetAllPositions = real
end)

-- G-37 (LibKa0s v1.130.0, Options minor 41, options-ui-§2): the Reset all settings confirmation is a
-- StaticPopup at DIALOG, above the page's combat cover, so it can be opened before a pull and
-- accepted during it, past the library's write seam. Both the press and OnAccept ask the library's
-- O.RefuseInCombat; a refused act opens nothing, writes nothing and claims nothing.
--
-- red under: dropping the OnAccept guard in settings/General.lua (the accept resets the profile and
-- prints the acknowledgment). The press case is held twice: the library's button pair refuses the
-- click itself, and the host's own guard refuses any other caller of onResetAll.
local function inCombatDo(fn)
  local savedICL, savedShow = T.mocks.InCombatLockdown, T.mocks.StaticPopup_Show
  local shown, lines = {}, {}
  local cf  = T.mocks.DEFAULT_CHAT_FRAME
  local old = rawget(cf, "AddMessage")
  cf.AddMessage = function(_, msg) lines[#lines + 1] = msg end
  T.mocks.StaticPopup_Show = function(which) shown[#shown + 1] = which end
  T.mocks.InCombatLockdown = function() return true end
  local ok, err = pcall(fn)
  T.mocks.InCombatLockdown, T.mocks.StaticPopup_Show = savedICL, savedShow
  cf.AddMessage = old
  -- The end-of-combat edge, so the library's once-per-combat notice is re-armed for the cases after.
  local lib = T.mocks.LibStub("LibKa0s-Options-1.0")
  for hook in pairs(lib.__combatHooks) do hook(false) end
  if not ok then error(err) end
  return shown, table.concat(lines, "\n")
end

test("the Reset all settings press opens no confirmation in combat (G-37)", function()
  T.mocks.__subcategories["General"]:__fire("OnShow")
  local btn = aceGUIButton("Reset all settings")
  assertTrue(btn ~= nil, "no Reset all settings button was rendered on the General page")
  local shown = inCombatDo(function() btn:__fire("OnClick") end)
  assertEqual(#shown, 0, "the press must be refused in combat, not open the popup")

  local savedShow, opened = T.mocks.StaticPopup_Show, nil
  T.mocks.StaticPopup_Show = function(which) opened = which end
  btn:__fire("OnClick")
  T.mocks.StaticPopup_Show = savedShow
  assertEqual(opened, "ABSORBTRACKER_RESET_ALL", "out of combat the press still opens the popup")
end)

test("the Reset all settings confirmation resets nothing when accepted in combat (G-37)", function()
  local dialog = T.mocks.StaticPopupDialogs["ABSORBTRACKER_RESET_ALL"]
  local savedScale = NS.GetSetting("scale")
  T.rawSet("scale", 1.7)
  local _, said = inCombatDo(function() dialog.OnAccept() end)
  local after = NS.GetSetting("scale")
  T.rawSet("scale", savedScale)
  assertEqual(after, 1.7, "a confirmation accepted in combat must not reset the profile")
  assertTrue(said:find("All settings reset to defaults", 1, true) == nil,
    "nothing was reset, so nothing may claim it was: " .. said)
end)

test("/at resetposition does not claim success when the settings helpers are absent", function()
  -- Same silent-lie shape as the Reset Position no-op: the acknowledgment must live inside the
  -- guard, not after it.
  local real = NS.Helpers.ResetAllPositions
  NS.Helpers.ResetAllPositions = nil
  local out = {}
  local cf  = T.mocks.DEFAULT_CHAT_FRAME
  local old = rawget(cf, "AddMessage")
  cf.AddMessage = function(_, msg) out[#out + 1] = msg end
  local ok, err = pcall(function() NS.Slash:OnSlash("resetposition") end)
  cf.AddMessage = old
  NS.Helpers.ResetAllPositions = real
  if not ok then error(err) end

  local joined = table.concat(out, "\n")
  assertTrue(joined:find("Bar positions reset", 1, true) == nil,
    "it must not report success it did not achieve: " .. joined)
  assertTrue(joined:find("Cannot reset positions", 1, true) ~= nil,
    "and it must say what went wrong: " .. joined)
end)
