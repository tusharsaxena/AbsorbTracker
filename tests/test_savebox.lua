-- tests/test_savebox.lua -- Attach to frame as LibKa0s's save box (v1.151.0, options-ui-§36).
--
-- The box, its button and its states are the library's and pinned in its own suites. Pinned here is
-- what this addon owes it on its one text row a page draws, one per unit: unsaved text is kept for
-- the bar and the profile it was typed for, whatever moves the bar meanwhile (the row's `draftKey`),
-- and it is forgotten where something else has decided what the box holds: a profile switched, copied
-- or reset (adoptProfile), a picked frame, and a position reset.
--
-- The kit's AceGUI fake has no edit frame, on which the library keeps the plain box, so this suite
-- registers an EditBox that has one, behaving as the client's does where the save box depends on it.

local T = _G.AT_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local H = NS.Helpers
local gui = M.LibStub("AceGUI-3.0")

--- Give frame `f` a text, chained scripts and insets.
local function clientEditBox(f)
  local text, scripts = "", {}
  rawset(f, "SetScript", function(_, name, fn) scripts[name] = fn end)
  rawset(f, "GetScript", function(_, name) return scripts[name] end)
  rawset(f, "HookScript", function(_, name, fn)
    local first = scripts[name]
    scripts[name] = first and function(...) first(...); fn(...) end or fn
  end)
  rawset(f, "SetTextInsets", function() end)
  rawset(f, "GetText", function() return text end)
  rawset(f, "SetText", function(self, v)
    text = tostring(v or "")
    if scripts.OnTextChanged then scripts.OnTextChanged(self, false) end
  end)
  return f
end

local function editBox()
  local w = M.__makeAceGUIWidget("EditBox")
  local eb = clientEditBox(M.CreateFrame("EditBox"))
  w.editbox = eb
  w.SetText = function(_, v) eb:SetText(v) end
  w.GetText = function() return eb:GetText() end
  return w
end

--- The Attach to frame box on screen now.
local function box()
  for i = #gui.__created, 1, -1 do
    local w = gui.__created[i]
    if w.type == "EditBox" and not w.__released and w.labelText == "Attach to frame" then return w end
  end
  error("no Attach to frame box on screen", 2)
end

local function state() return H.SaveBoxState(box()) end

local function typeName(text)
  box().editbox:SetText(text)
  assertEqual(state(), "unsaved", "typed text is not stored yet")
end

local function show(unit)
  local ctx = H.__lastUnitCtx
  ctx.unit, ctx.activeTab = unit, nil
  H.RenderUnitPanel(ctx, "appearance")
end

--- Run `body` with the Appearance page on the unlinked Target bar, its edit boxes real enough, and
--- put the profile, the page and the fake back.
local function withPage(body)
  local profile = NS.db:GetCurrentProfile()
  local units, plain = NS.db.profile.units, gui.WidgetRegistry.EditBox
  local positions, mirror = {}, units.target.mirror
  for _, unit in ipairs(NS.Units.LIST) do
    positions[unit], units[unit].position = units[unit].position, nil
  end
  units.target.mirror = false
  gui.WidgetRegistry.EditBox = editBox
  local page = M.__subcategories["Appearance"]
  page:Show(); page:__fire("OnShow")
  H.ForgetTabs(H.__lastUnitCtx)   -- a body kept from an earlier suite holds the plain box
  show("target")
  local ok, err = pcall(body)
  gui.WidgetRegistry.EditBox = plain
  if NS.db:GetCurrentProfile() ~= profile then NS.db:SetProfile(profile) end
  units = NS.db.profile.units
  units.target.mirror = mirror
  for _, unit in ipairs(NS.Units.LIST) do units[unit].position = positions[unit] end
  H.DropSaveDrafts()
  H.ForgetTabs(H.__lastUnitCtx)
  show("player")
  page:Hide(); page:__fire("OnHide")
  NS.bus:SendMessage(NS.MSG.POSITION)
  if not ok then error(err, 0) end
end

-- red under: the row losing dialogControl = "EditBox", a write seam that stops answering true, or no
-- `draftKey` (a save replaces the position table, so the green look would be lost with it).
test("save box: Attach to frame stores on Enter alone, and says so", function()
  withPage(function()
    typeName("SaveBoxFrame")
    assertEqual(NS.Attach.Target("target"), nil, "typing alone stores nothing")
    box():__fire("OnEnterPressed", "SaveBoxFrame")
    assertEqual(NS.Attach.Target("target"), "SaveBoxFrame", "Enter stores it")
    assertEqual(state(), "justSaved")
  end)
end)

-- red under: validate's refusal not reaching the box (it would read Saved over a name not stored).
test("save box: a refused name stays in the box, unsaved", function()
  withPage(function()
    typeName("AbsorbTrackerFrame")
    box():__fire("OnEnterPressed", "AbsorbTrackerFrame")
    assertEqual(NS.Attach.Target("target"), nil, "an own frame is not stored")
    assertEqual(box():GetText(), "AbsorbTrackerFrame", "the text is still there to correct")
    assertEqual(state(), "unsaved")
  end)
end)

-- red under: no `draftKey` on the row, or one that is the same for two bars.
test("save box: unsaved text survives a redraw and a moved bar, on its own bar alone", function()
  withPage(function()
    typeName("SaveBoxFrame")
    H.RefreshAllPanels()
    assertEqual(box():GetText(), "SaveBoxFrame", "a redraw keeps it")
    NS.SetByPath("units.target.position.x", 33)
    H.RefreshAllPanels()
    assertEqual(box():GetText(), "SaveBoxFrame", "a move, which replaces the position table, keeps it")
    show("player")
    assertEqual(box():GetText(), "", "the Player bar never shows the Target bar's text")
    show("target")
    assertEqual(box():GetText(), "SaveBoxFrame", "and it is still there on Target")
    assertEqual(NS.Attach.Target("target"), nil, "and still not stored")
  end)
end)

-- red under: adoptProfile not calling O.DropSaveDrafts. The three handlers are called as AceDB calls
-- them, over the same profile, so it is the call and not a new table that is measured.
test("save box: a profile switched, copied or reset forgets unsaved text", function()
  for _, handler in ipairs({ "OnProfileChanged", "OnProfileCopied", "OnProfileReset" }) do
    withPage(function()
      typeName("SaveBoxFrame")
      NS[handler](handler, NS.db, "Other")
      assertEqual(box():GetText(), "", handler .. ": the box shows the profile's own text")
      assertEqual(state(), "empty", handler)
    end)
  end
end)

-- red under: Attach.Pick or clearPosition not calling Attach.DropDraft.
test("save box: a picked frame and a position reset replace unsaved text", function()
  withPage(function()
    local W, got = NS.Widgets, nil
    local real, open = W.FramePick, NS.OpenUnitSettings
    W.FramePick = function(spec) got = spec; return true end
    NS.OpenUnitSettings = function() end
    typeName("SaveBoxFrame")
    local ok, err = pcall(function()
      NS.Attach.Pick("target")
      got.onPick("PickedFrame")
    end)
    W.FramePick, NS.OpenUnitSettings = real, open
    if not ok then error(err, 0) end
    H.RefreshAllPanels()
    assertEqual(box():GetText(), "PickedFrame", "the box shows the frame that was picked")
    assertEqual(state(), "saved")

    typeName("SaveBoxFrame")
    H.ResetUnitPosition("target")
    assertEqual(box():GetText(), "", "a reset detaches the bar and empties the box")
    assertEqual(state(), "empty")
    assertTrue(NS.Units.Position("target") == nil, "back in the stack")
  end)
end)
