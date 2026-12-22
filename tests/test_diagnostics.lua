-- tests/test_diagnostics.lua — this addon's half of the diagnostics dump (debug-logging-§14).
--
-- What the report IS is shared: the markers, the identity header, the per-section pcall, the cap
-- and the truncated line are LibKa0s-DebugLog-1.0's helper (libs/LibKa0s/DebugLogDiagnostics.lua)
-- and are tested in that library's own suite. The dispatcher contract (both forms, while disabled,
-- append, ungated, the markers carrying our brand, `diag` not running it) is the kit's shared case,
-- tests/_kit/test_diagnostics_contract.lua, wired to this addon's dispatcher in tests/run.lua.
--
-- What is OURS, and what this file covers: the `diagnostics` row and the `debug diagnostics` word
-- as settings/Slash.lua spells them; the sections modules/Diagnostics.lua writes (DX-AT), and that
-- each of them reads state without changing it; the secret-value discipline on the absorb readout;
-- the stood-down wording; and the library-absent arm.

local T = _G.AT_TEST
local NS, M = T.NS, T.mocks
local test, assertEqual, assertTrue, assertFalse =
  T.test, T.assertEqual, T.assertTrue, T.assertFalse

-- ── helpers ────────────────────────────────────────────────────────────────────────────────

--- The report as `[tag] msg` lines, built as data (nothing reaches the console), plus the raw
--- result for the cap fields.
local function report(spec)
  local r = NS.DebugLog:BuildDiagnostics(spec)
  local lines = {}
  for i, l in ipairs(r.lines) do lines[i] = "[" .. l[1] .. "] " .. l[2] end
  return lines, r
end

local function joined(lines) return table.concat(lines, "\n  ") end

--- The first line holding `needle`, or nil.
local function find(lines, needle)
  for _, l in ipairs(lines) do
    if l:find(needle, 1, true) then return l end
  end
  return nil
end

--- The lines the helper wrote for a section that raised.
local function failures(lines)
  local out = {}
  for _, l in ipairs(lines) do
    if l:find("^%[Diag%] section .- failed:") then out[#out + 1] = l end
  end
  return out
end

--- A combat secret, as far as a headless run can make one: it survives `..` (as the client's do)
--- and RAISES on every comparison and every piece of arithmetic, so a report that so much as asks
--- whether it is zero fails here the way it would fail in a Mythic+ key.
local function secret()
  local function refuse() error("attempted arithmetic or comparison on a secret value", 2) end
  return setmetatable({}, {
    __concat = function() return "secret-propagated" end,
    __lt = refuse, __le = refuse, __add = refuse, __sub = refuse, __mul = refuse,
    __div = refuse, __unm = refuse,
  })
end

-- ── the command surface ─────────────────────────────────────────────────────────────────────

test("diagnostics: the row sits straight after debug and its text is routed through NS.L", function()
  -- debug-logging-§14 / slash-commands-§2: `diagnostics` is a reserved verb with its own COMMANDS
  -- row, and the help index reads it next to the console it writes into.
  -- red under: a missing row (the report reachable only as a debug word), a row somewhere else in
  -- the index, or a hardcoded description that bypasses the locale table.
  local debugAt, diagAt
  for i, entry in ipairs(NS.COMMANDS) do
    if entry[1] == "debug" then debugAt = i end
    if entry[1] == "diagnostics" then diagAt = i end
  end
  assertTrue(diagAt ~= nil, "NS.COMMANDS has a `diagnostics` row")
  assertEqual(diagAt, debugAt + 1, "straight after `debug`")
  local desc = NS.COMMANDS[diagAt][2]
  assertEqual(rawget(NS.L, desc), desc, "the description is a key locales/enUS.lua sets")
  assertTrue(NS.COMMANDS[debugAt][2]:find("`diagnostics`", 1, true) ~= nil,
    "the debug row names its diagnostics word: " .. NS.COMMANDS[debugAt][2])
end)

-- ── the sections (DX-AT) ────────────────────────────────────────────────────────────────────

-- One needle per fact DX-AT asks the report for. Per-unit needles are checked for all three bars.
local ONCE = {
  "[Diag] schema: stored=",
  "[Diag] profile: ",
  "[Diag] enabled (stored)=",
  "[Diag] test mode: none",
  "[Life] holds:",
  "[Life] perf: capturing=",
  "[Life] bus: ",
  "[Set] state.debugConsole = ",
  "[Events] AceEvent registered:",
  "[Repaint] pending=",
  "[Repaint] hold remaining=",
  "[Counters] since last combat start",
  "[Sim] session=",
  "[UI] settings panel open=",
  "[UI] launcher: registered=",
  "[UI] libraries missing:",
  "[Events] rejected events:",
}

local PER_UNIT = {
  "[Unit] %s: enabled=",
  "[Frame] %s: shown=",
  "[Frame] %s: live point=",
  "[Frame] %s: handle=",
  "[Media] %s: barTexture=",
  "[Media] %s: bgTexture=",
  "[Media] %s: border=",
  "[Media] %s: font=",
  "[Color] %s: class=",
  "[Color] %s: bar=",
  "[Absorb] %s: absorb=",
  "[Events] %s frame:",
}

test("diagnostics: the report carries every DX-AT section, and none of them fails", function()
  -- red under: a section dropped from NS.Diagnostics.Sections, a section that raises in the
  -- headless client (it would cost its one line and every fact below it), or a report that grew
  -- past the < 150-line budget DX-AT sets.
  NS.SetByPath("enabled", true)
  local lines = report()
  assertEqual(#failures(lines), 0, "no section failed: " .. joined(failures(lines)))
  for _, needle in ipairs(ONCE) do
    assertTrue(find(lines, needle) ~= nil, "missing `" .. needle .. "` in:\n  " .. joined(lines))
  end
  for _, unit in ipairs(NS.Units.LIST) do
    for _, pattern in ipairs(PER_UNIT) do
      local needle = pattern:format(unit)
      -- A heal-absorb bar (AT-8) reads out its own kind's amount.
      if NS.Units.Kind(unit) == "healAbsorb" then needle = needle:gsub(": absorb=", ": heal absorb=") end
      assertTrue(find(lines, needle) ~= nil, "missing `" .. needle .. "` in:\n  " .. joined(lines))
    end
  end
  assertTrue(#lines < 150, "DX-AT's budget is under 150 lines, got " .. #lines)
end)

test("diagnostics: a changed setting prints as path = value (default), and the always rows print", function()
  -- DX-AT's always-print rows are the six flat globals and the minimap row; everything else prints
  -- only when it differs from its default. state.debugConsole is session-only, which the library's
  -- walk skips, so the section prints it on its own line.
  -- red under: a walk that prints every row (the report drowns), one that prints none, or an
  -- always list that lost a global.
  NS.SetByPath("scale", 1.5)
  local lines = report()
  NS.SetByPath("scale", 1)
  assertTrue(find(lines, "[Set] scale = 1.5 (1)") ~= nil, "the changed row: " .. joined(lines))
  for _, path in ipairs({ "enabled", "visibility", "alpha", "locked", "throttleWindow",
      "global.minimap.shown" }) do
    assertTrue(find(lines, "[Set] " .. path .. " = ") ~= nil, "always printed: " .. path)
  end
  assertTrue(find(lines, "[Set] units.player.barWidth = ") == nil,
    "an untouched row stays out of the report")
end)

test("diagnostics: a secret absorb prints as <secret> and costs no section", function()
  -- events-frames-taint-§8 / debug-logging-§14: in restricted content UnitGetTotalAbsorbs and
  -- UnitHealthMax answer secrets. The readout is gated by NS.IsConcatSafe and never compared,
  -- converted or abbreviated.
  -- red under: a `tonumber`, `<`, `==0` or arithmetic on the value; an AbbreviateNumbers call; a
  -- readout that prints the value without the gate.
  local absorbs, health = M.__absorbs.player, M.__maxHealth.player
  M.__absorbs.player, M.__maxHealth.player = secret(), secret()
  local ok, lines = pcall(report)
  M.__absorbs.player, M.__maxHealth.player = absorbs, health
  assertTrue(ok, "the report raised on a secret: " .. tostring(lines))
  assertEqual(#failures(lines), 0, "no section failed: " .. joined(failures(lines)))
  assertTrue(find(lines, "[Absorb] player: absorb=<secret> max health=<secret>") ~= nil,
    joined(lines))
  assertTrue(find(lines, "absorb=" .. NS.SECRET .. " max health=" .. NS.SECRET) ~= nil,
    "the readout prints the published sentinel: " .. joined(lines))
end)

test("diagnostics: stood down, the released runtime state says so rather than printing empty", function()
  -- debug-logging-§14 (STD-05): the report runs while disabled, and a section whose state the
  -- stand-down released says it is stood down. The configuration still prints in full.
  -- red under: a report that refuses while disabled, or one that prints an empty registration set
  -- as if that were the live state of an enabled addon.
  NS.SetByPath("enabled", false)
  local lines = report()
  NS.SetByPath("enabled", true)
  assertEqual(#failures(lines), 0, "no section failed: " .. joined(failures(lines)))
  assertTrue(find(lines, "[Diag] enabled (stored)=false stood down=true") ~= nil, joined(lines))
  assertTrue(find(lines, "[Life] holds: disabled") ~= nil, joined(lines))
  assertTrue(find(lines, "[Events] stood down:") ~= nil, joined(lines))
  assertTrue(find(lines, "[Repaint] pending=stood down") ~= nil, joined(lines))
  assertTrue(find(lines, "[Unit] player: enabled=true") ~= nil, "configuration still prints")
end)

test("diagnostics: the sections change nothing, and the run only turns logging on", function()
  -- debug-logging-§14 (STD-05): no hold, no event, no timer, no stand-up, no settings panel, no
  -- Clear. Snapshotted around the REAL run, which writes into the console and prints its chat line.
  -- red under: a section that calls NS.RequestRepaint, OpenOptionsPanel, SyncUnitEventFrames or a
  -- setter; a report that clears the console first; a run that leaves logging off.
  NS.SetByPath("enabled", true)
  NS.DebugLog:Show()       -- shown first, so the reveal the report performs is not in the diff
  NS.DebugLog:SetEnabled(false)   -- off, so the run's own enable (and its [Init] summary) is inside the diff
  local registrations = #M.__registrations()
  -- The kit's live set (`M.__timers()`, a canceled handle not counted) less its OnUpdate frames:
  -- the long-frame watch's OnUpdate comes on with logging, which is the run's one change.
  local function armed()
    local n = 0
    for _, h in ipairs(M.__timers()) do
      if not h.__scripts then n = n + 1 end
    end
    return n
  end
  local timers = armed()
  local holds = table.concat(NS.lifecycle:Holds(), ",")
  local pending = NS.IsRepaintPending()
  local opened, cleared = 0, 0
  local open, clear = NS.OpenOptionsPanel, NS.DebugLog.Clear
  NS.OpenOptionsPanel = function() opened = opened + 1 end
  NS.DebugLog.Clear = function(...) cleared = cleared + 1 return clear(...) end
  local ok, err = pcall(NS.DebugLog.RunDiagnostics, NS.DebugLog)
  -- The report's own fill (LibKa0s#154, stepReports) is the one timer a run arms; it is the
  -- library's and finishes by itself, so it is written out before the snapshot is compared.
  NS.DebugLog.__flushReport()
  NS.OpenOptionsPanel, NS.DebugLog.Clear = open, clear
  NS.DebugLog:Hide()
  assertTrue(ok, tostring(err))
  assertEqual(#M.__registrations(), registrations, "no registration made or dropped")
  assertEqual(armed(), timers, "no timer armed")
  assertEqual(table.concat(NS.lifecycle:Holds(), ","), holds, "no hold taken or released")
  assertEqual(NS.IsRepaintPending(), pending, "the throttle is as it was")
  -- The one thing a RUN changes is the session logging flag, and only ever to on (debug-logging-§14
  -- at v2.71.0); the kit's diagnostics contract holds the off-to-on edge and the no-second-enable case.
  assertTrue(NS.State.debug, "a run leaves logging on, never off")
  assertEqual(opened, 0, "the settings panel was not opened")
  assertEqual(cleared, 0, "the console was not cleared")
end)

test("diagnostics: the media rung is read off LSM, never off the path the getter answered", function()
  -- DX-AT's "fallback rung". Three rungs: LSM resolved the stored name (`lsm`), LSM answered its own
  -- default for a name nobody registered (`lsm default`, e.g. a SharedMedia pack uninstalled), or
  -- there is no LSM and the getter's literal drew (`fallback`). The shipped border and font names
  -- resolve under LSM to the very paths C.FALLBACK_BORDER and C.FALLBACK_FONT hold, so a flag
  -- computed by comparing paths reads "fallback" on every default install.
  -- red under: a rung computed as `resolved == C.FALLBACK_*`.
  local C = NS.Constants
  local byName = {
    ["Blizzard Tooltip"] = C.FALLBACK_BORDER, ["Ka0s Prototype"] = C.FALLBACK_FONT,
    ["Ka0s Default"] = "Interface\\RaidFrame\\Raid-Bar-Hp-Fill",
  }
  local fake = { Fetch = function(_, _, key, noDefault)
    if byName[key] then return byName[key] end
    if noDefault then return nil end
    return "Interface\\LSM\\Default"
  end }
  local realGetLSM = NS.GetLSM
  NS.GetLSM = function() return fake end
  -- The player's own picks (AT-03): every companion off, so the rows name the stored keys.
  local cfg = NS.Units.Config("player")
  local bg, border = cfg.bgTexture, cfg.border
  cfg.bgTexture = "An Uninstalled Pack Texture"
  cfg.border = "Blizzard Tooltip"
  for _, k in ipairs(NS.Units.FROM_SKIN_KEYS) do cfg[k] = false end
  local ok, lines = pcall(report)
  local second = ok and report() or nil
  for _, k in ipairs(NS.Units.FROM_SKIN_KEYS) do cfg[k] = true end
  cfg.bgTexture, cfg.border = bg, border
  NS.GetLSM = realGetLSM
  assertTrue(ok, tostring(lines))
  assertTrue(find(second, "[Media] player: font=Ka0s Prototype -> " .. C.FALLBACK_FONT
    .. " rung=lsm skin=no") ~= nil, "a stored pick says so: " .. joined(second))
  assertTrue(find(lines, "[Media] player: border=Blizzard Tooltip -> "
    .. C.FALLBACK_BORDER .. " rung=lsm") ~= nil, joined(lines))
  assertTrue(find(lines, "[Media] player: font=Ka0s Prototype -> "
    .. C.FALLBACK_FONT .. " rung=lsm") ~= nil, joined(lines))
  assertTrue(find(lines, "[Media] player: bgTexture=An Uninstalled Pack Texture -> "
    .. "Interface\\LSM\\Default rung=lsm default") ~= nil, joined(lines))
  lines = report()
  -- A skin's None is no border of its own: the stored style draws, so the report says stored.
  assertTrue(find(lines, "[Media] player: border=None -> none rung=fallback skin=no") ~= nil,
    "no LSM headlessly, and None draws no edge: " .. joined(lines))
end)

-- ATF-01 (2026-11-23): the Appearance page's Unit picker has been seen drawing its label and not
-- its control right after a profile was made, and the harness cannot reproduce it (the spec,
-- docs/superpowers/specs/2026-11-23-absorbtracker-feedback-design.md). So the report says what
-- that widget is doing when the player runs it: drawn, still this page's (not released or handed
-- to anyone else), shown and visible, the control's own visibility, its size and the alpha of its
-- stock art, and the unit it shows.
-- red under: the line dropped from the [UI] section, or `live` that does not follow a release.
test("diagnostics: the [UI] section reports the Appearance page's Unit picker", function()
  local panel = M.__subcategories["Appearance"]
  panel:Show(); panel:__fire("OnShow")
  local ctx = NS.Helpers.__lastUnitCtx
  ctx.unit = "player"
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
  local line = find(report(), "[UI] unit picker: ")
  assertTrue(line ~= nil, "a [UI] unit picker line")
  assertTrue(line:find("drawn=yes live=yes shown=yes", 1, true) ~= nil, "a drawn, live picker: " .. tostring(line))
  assertTrue(line:find("value=player", 1, true) ~= nil, "it names the unit it shows: " .. line)
  assertTrue(line:find("control visible=", 1, true) ~= nil, "the control's own visibility: " .. line)
  assertTrue(line:find("art alpha=", 1, true) ~= nil, "the stock art's alpha: " .. line)

  -- A picker AceGUI took back while the page still shows it reads live=no. Release wipes a
  -- widget's userdata, and that is all this models: the next render still releases it normally.
  local dd = ctx.__bannerWidget
  for k in pairs(dd.userdata) do dd.userdata[k] = nil end
  line = find(report(), "[UI] unit picker: ")
  assertTrue(line:find("live=no", 1, true) ~= nil, "a released picker reads live=no: " .. line)
  NS.Helpers.RenderUnitPanel(ctx, "appearance")
  panel:Hide()
end)

test("diagnostics: the session's rejected events are folded into the report", function()
  -- `/at debug events` stays as a topic (debug-logging-§4's MAY); the report carries the same list,
  -- so a pasted report does not need a second command.
  -- red under: a report that leaves NS.State.rejectedEvents out.
  local list = NS.State.rejectedEvents
  list[#list + 1] = "AT_DIAGNOSTICS_PROBE_EVENT"
  local lines = report()
  list[#list] = nil
  assertTrue(find(lines, "AT_DIAGNOSTICS_PROBE_EVENT") ~= nil, joined(lines))
end)

test("diagnostics: a raising section costs exactly one line and the rest still print", function()
  -- debug-logging-§14 (STD-12): every section runs under its own pcall.
  -- red under: sections run in one pcall (a raise takes the rest of the report with it), or a
  -- host-side wrapper that swallows the raise without saying so.
  local real = NS.VisibilityReason
  NS.VisibilityReason = function() error("diagnostics probe raise") end
  local ok, lines = pcall(report)
  NS.VisibilityReason = real
  assertTrue(ok, tostring(lines))
  local failed = failures(lines)
  assertEqual(#failed, 1, "one line: " .. joined(failed))
  assertTrue(failed[1]:find("diagnostics probe raise", 1, true) ~= nil, failed[1])
  assertTrue(find(lines, "[Frame] focus: shown=") ~= nil, "the sections after it still ran")
end)

test("diagnostics: an over-cap report ends in the truncated line, then the end marker", function()
  -- red under: sections that write around the helper's writer (hand-rolled Add calls would not be
  -- counted or dropped), which is anti-pattern #90.
  local lines, r = report({ maxLines = 12 })
  assertTrue(r.capped, "the cap bit")
  assertTrue(lines[#lines - 1]:find("^%[Diag%] truncated: %d+ line%(s%) omitted") ~= nil,
    lines[#lines - 1])
  assertTrue(lines[#lines]:find(NS.Constants.BRAND .. " diagnostics end: 12 line(s)", 1, true)
    ~= nil, lines[#lines])
end)

test("diagnostics: the chat line is ours to localize and names the line count", function()
  -- debug-logging-§14 (STD-09 / STD-13): the one chat line is localized; the report body is not.
  -- The descriptor hands the library's DIAG_WRITTEN key a string from NS.L, never NS.L itself
  -- (tests/test_ltrap.lua).
  -- red under: dropping the descriptor's `L` entry (the line would still read, but no longer from
  -- this addon's locale table), or a second chat line.
  -- A capped report (50 lines) is under REPORT_SYNC_LINES, so it writes in the verb's frame and the
  -- chat line is DIAG_WRITTEN even on this stepReports console; the whole report is the next case.
  local key = "Diagnostic report written to the debug console: %d lines. Use Copy to share it."
  assertEqual(rawget(NS.L, key), key, "locales/enUS.lua sets the key")
  assertEqual(NS.DebugLog:Text("DIAG_WRITTEN"), key, "the descriptor routes it to the library")
  M.__resetPrinted()
  local n = NS.DebugLog:RunDiagnostics({ maxLines = 50 })
  NS.DebugLog:Hide()
  local out = {}
  for _, line in ipairs(M.__printed()) do
    if line:find("Diagnostic report", 1, true) then out[#out + 1] = line end
  end
  assertEqual(#out, 1, "one chat line: " .. table.concat(M.__printed(), " / "))
  assertTrue(out[1]:find(key:format(n), 1, true) ~= nil, out[1])
end)

-- LibKa0s#154 (IR-R-AbsorbTracker): the console opts into stepReports, so the whole report, longer
-- than the library's REPORT_SYNC_LINES, writes its begin marker in the verb's frame and the rest a
-- step a frame, and the chat line says how many lines are still to come (DIAG_QUEUED, routed
-- through NS.L like DIAG_WRITTEN). docs/performance.md's "RunDiagnostics not stepped" deviation is
-- retired by it.
-- red under: dropping `stepReports = true` from core/DebugLogSetup.lua (the whole report lands in
-- the verb's frame and the chat line is DIAG_WRITTEN), or dropping the descriptor's DIAG_QUEUED.
test("diagnostics: the whole report fills the console a step a frame (LibKa0s#154)", function()
  local DL = M.LibStub("LibKa0s-DebugLog-1.0")
  local lines = report()
  assertTrue(#lines > DL.REPORT_SYNC_LINES, ("the report (%d lines) is longer than %d")
    :format(#lines, DL.REPORT_SYNC_LINES))
  local key = "Diagnostics: %d lines written, %d to come"
  assertEqual(rawget(NS.L, key), key, "locales/enUS.lua sets the key")
  assertEqual(NS.DebugLog:Text("DIAG_QUEUED"), key, "the descriptor routes it to the library")
  M.__resetPrinted()
  local n = NS.DebugLog:RunDiagnostics()
  local left = NS.DebugLog.__reportPending()
  assertTrue(left > 0, "lines are still to come after the verb's frame")
  local out = {}
  for _, line in ipairs(M.__printed()) do
    if line:find("Diagnostic", 1, true) then out[#out + 1] = line end
  end
  assertEqual(#out, 1, "one chat line: " .. table.concat(M.__printed(), " / "))
  assertTrue(out[1]:find(key:format(n - left, left), 1, true) ~= nil, out[1])
  local endMarker = NS.Constants.BRAND .. " diagnostics end"
  assertTrue(not NS.DebugLog:LastLine():find(endMarker, 1, true),
    "the end marker is not written in the verb's frame: " .. NS.DebugLog:LastLine())
  NS.DebugLog.__flushReport()
  assertEqual(NS.DebugLog.__reportPending(), 0)
  assertTrue(NS.DebugLog:LastLine():find(endMarker, 1, true) ~= nil,
    "the fill writes the rest, end marker last: " .. NS.DebugLog:LastLine())
  NS.DebugLog:Hide()
end)

-- slash-commands-§7 with LibKa0s#154: a stand-down leaves nothing armed, the report's fill included.
-- red under: a StandDown (core/Lifecycle.lua) that does not call NS.DebugLog:CancelReport().
test("diagnostics: a stand-down stops a report still filling", function()
  NS.DebugLog:RunDiagnostics()
  assertTrue(NS.DebugLog.__reportPending() > 0, "a report is filling")
  NS.lifecycle:Hold(NS.HOLD_PERF)
  local left = NS.DebugLog.__reportPending()
  NS.lifecycle:Release(NS.HOLD_PERF)
  assertEqual(left, 0, "the stand-down dropped the rest")
  assertTrue(NS.DebugLog:FindLine("report line(s) not written: stopped") ~= nil,
    "one line says so")
  NS.DebugLog:Hide()
end)

test("diagnostics: with the library absent both forms print the one absent line", function()
  -- debug-logging-§14 (STD-14). The sections module loads without the library, and the degraded
  -- dispatcher routes both forms to the DebugLog stub, which says what is missing.
  -- red under: a degraded load that raises in modules/Diagnostics.lua, or a form that goes silent.
  local NS2, M2 = dofile("tests/degraded_env.lua")()
  assertEqual(type(NS2.Diagnostics and NS2.Diagnostics.Sections), "function",
    "modules/Diagnostics.lua loaded without the library")
  assertEqual(type(NS2.Diagnostics.Sections()), "table")
  local want = "/at diagnostics is unavailable: the LibKa0s library did not load."
  for _, form in ipairs({ "diagnostics", "debug diagnostics" }) do
    M2.__resetPrinted()
    NS2.Slash:OnSlash(form)
    local hits = 0
    for _, line in ipairs(M2.__printed()) do
      if line:find(want, 1, true) then hits = hits + 1 end
    end
    assertEqual(hits, 1, "/at " .. form .. ": " .. table.concat(M2.__printed(), " / "))
  end
  assertFalse(NS2.DebugLog:DebugVerb("events"), "the stub leaves the topic words to the host")
end)

-- TS-6 (docs/test-sim/2026-12-09): the Sim document's H8 asks every host for a `sim` section, and
-- the report had none, so a stuck sim (a hold left armed, a bar the sim shows, the step window open)
-- could not be read off a report. The section reads the session through its own getters and writes
-- nothing.
-- red under: no sim section.
test("diagnostics: the sim section reports idle, and a running scenario with its step and hold", function()
  local function quiet(line)
    local cf = M.DEFAULT_CHAT_FRAME
    local old = rawget(cf, "AddMessage")
    cf.AddMessage = function() end
    local ok, err = pcall(NS.Slash.OnSlash, NS.Slash, line)
    cf.AddMessage = old
    if not ok then error(err, 0) end
  end
  if NS.Sim:IsActive() then NS.Sim:Stop("stop") end
  NS.Sim:HidePanel()
  NS.ClearPreview()
  local idle = report()
  assertEqual(#failures(idle), 0, "no section failed: " .. joined(failures(idle)))
  assertTrue(find(idle, "[Sim] session=idle") ~= nil, joined(idle))
  assertTrue(find(idle, "[Sim] session=idle panel shown=no") ~= nil, joined(idle))

  local ok, err = pcall(function()
    quiet("sim start drain")
    quiet("sim step")
    quiet("sim step")
    local running = report()
    assertEqual(#failures(running), 0, "no section failed: " .. joined(failures(running)))
    local line = find(running, "[Sim] session=running")
    assertTrue(line ~= nil, joined(running))
    assertTrue(line:find("scenario=drain", 1, true) ~= nil, line)
    assertTrue(line:find("step=2/5", 1, true) ~= nil, line)
    assertTrue(line:find("panel shown=yes", 1, true) ~= nil, line)
    assertTrue(line:find("hold armed=yes", 1, true) ~= nil, line)
    assertTrue(line:find("shows bars=yes", 1, true) ~= nil, line)
    assertTrue(NS.Sim:IsActive(), "the report changed nothing: the session still runs")
  end)
  if NS.Sim:IsActive() then NS.Sim:Stop("stop") end
  NS.Sim:HidePanel()
  NS.ClearPreview()
  if not ok then error(err, 0) end
  local after = report()
  assertTrue(find(after, "[Sim] session=idle") ~= nil, "after the stop it reads idle: " .. joined(after))
end)
