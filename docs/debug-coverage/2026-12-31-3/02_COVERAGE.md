# Absorb Tracker: debug coverage, coverage and counts (2026-12-31, third check)

## Each flow against the output

| Flow | Trace | Report | Not covered |
|---|---|---|---|
| F1 upgrade | `[Migrate]` | state | |
| F2 login | `[Init]`, `[Launcher]` | state, ui | |
| F3 absorb | `[Absorb]`, `[Combat]` | absorb, events, repaint, counters | target and focus amounts, untraced on purpose (`docs/debug.md`) |
| F4 heal absorb | `[Absorb]`, `[Combat]` | absorb, events, counters | the same |
| F5 shown or hidden | `[Bar]` | units, frames | |
| F6 unit swap | `[Bar]` | units | |
| F7 placed | `[Bar]` | frames | |
| F8 after combat | `[Bar]` | none | |
| F9 drag | `[Set]`, `[Bar]` | frames | the drag before the drop, untraced on purpose |
| F10 pick | `[Set]`, `[Bar]` | frames | |
| F11 combat | `[Combat]` | counters | |
| F12 settings | `[Set]`, `[Cmd]`, `[Cfg]` | settings | |
| F13 profiles | `[Profile]`, `[Set]` | state | |
| F14 deleted | `[Set]` | none | |
| F15 profile verb refused | `[Cmd]` | none | |
| F16 off and on | `[Lifecycle]`, `[Life]` | lifecycle | |
| F17 verbs | `[Cmd]` | none | |
| F18 settings window | `[Cfg]`, `[TIMING]` | ui, timing | |
| F19 skin picker | `[TIMING]`, `[Skin]` | timing | |
| F20 refused events | `[Events]` | rejected | |
| F21 sim, hold | `[Sim]`, `[Bar]` | sim, repaint | why a sim did not start (the library's line, ruled 2026-12-31) |
| F22 long frames | `[TIMING]` | timing | |

## Bug reports tried

| Report | From the log and the report today |
|---|---|
| "CPU utilization seems high" (#11) | Yes, as on 2026-12-30. |
| "Border is acting funny" (#10) | Yes, as on 2026-12-30. |
| "The bar does not show" or "shows nothing" | Yes. For a heal absorb bar the log now says when one came and went, without a report taken at that moment. |
| "My attached bar is in the wrong place" | Yes. A missing frame, a frame the client refuses and a move waiting for combat each have their own line. |
| "My settings, or a profile, are gone after the update" | Yes. The upgrade lines name each step and a failure's reason, and a deleted profile leaves a line. |
| "I set a frame to attach to and nothing happens" | Yes. A missing frame, a frame the client refuses and a name the setting refuses each have a line, and chat gives the reason. |

## The counts

Made headless, with the suite's fakes, by the script below. They are not counts from the game.

| | Retail | WoW Forever |
|---|---|---|
| Lines in a normal session (steps 1 to 3) | 112 | 112 |
| Lines in the steady state (step 4, eight paths of 100 passes) | 2, both on the first absorb event | 2, the same |
| Lines in the report, running | 133 of 1200 | 133 of 1200 |
| Lines in the report, stood down | 127 | 127 |
| Lines written with logging off | 0 | 0 |
| Texts formatted for a debug line with logging off | 0 | 0 |

The report per section, running: Diag 23, Life 3, Set 16, Unit 12, Frame 18, Media 24, Color 12, Absorb 6, Events 8, Repaint
2, Counters 1, Sim 1, UI 4, TIMING 3. It read 133 before this step's fixes too, so they added no line to it.

The off count sees `string.format`, `table.concat` and `tostring` called from the addon's own files, not text joined with
two dots; those joins were read in the source, and each sits behind the flag or runs once at load. The upgrade lines are
the exception by design: `DebugAtEnable` builds them at login with logging off, once, and only when an upgrade did
something. The two other entries the script prints, in `settings/Slash.lua`, are chat answers.

```text
    0  1a login and enable, an older store upgraded (logging is always off here)
    7  1b debug on
    7  1c a loading screen
    2  2a bars locked
    1  2b absorb event, no shield
    1  2c player shield comes up
    1  2d player shield goes
    0  2e target picked
    0  2f target shield comes up
    0  2g target dropped
    2  2h Player heal absorb turned on
    1  2i heal absorb lands
    1  2j heal absorb goes
    2  2k Player heal absorb turned off
    2  2l visibility never (bars hidden)
    2  2m visibility always
    2  2n attached to a frame not loaded
    1  2o combat entered
    1  2p the frame loads in combat (move held)
    1  2q absorb read turns secret
    3  2r unlock refused in combat
    3  2s combat left (held move done)
    1  2t the client refuses that anchor
    3  2u detached
    2  2v unlocked
    1  2w bar dragged
    2  2x locked
    2  2y a debug hold, expired
    4  2z a sim, played
    3  2aa sim stopped
    1  3a settings opened
    1  3b General shown
    1  3c Appearance shown
    3  3d a setting changed
    3  3e a color changed
    3  3f a setting reset
    1  3g unknown verb
    8  3h profile created
    1  3i profile new, name taken (refused)
    6  3j profile switched
    1  3k delete the current profile (refused)
    1  3l copy a missing profile (refused)
    0  3m profile deleted
    1  3n positions reset
   11  3o stand-down
    1  3p a verb while disabled (refused)
   11  3q stand-up
    2  4a 100 absorb events, shield up
    0  4b 100 max-health events
    0  4c 100 target events, no target
    0  4d 100 visibility passes
    0  4e 100 appearance passes
    0  4f 100 position passes
    0  4g 100 addon-loaded events
    0  4h 100 position passes, bar attached
normal session: 112   steady state: 2
```

Played apart, with the Target bar attached to `PlayerFrame`. The page row is played by `tests/test_debugcoverage.lua`:

| Played | Chat | Log |
|---|---|---|
| `/at set units.target.position.relativeTo AbsorbTrackerFrame` | invalid value, and the reason | one `[Cmd] refused set` line |
| the same name typed on the page | the reason | one `[Set] ... refused:` line with the reason |
| `/at set units.target.position.relativeTo PlayerFrame` in combat | invalid value, and the reason | one `[Cmd] refused set` line |
| `/at reset units.target.position.relativeTo` in combat | the reason, then `units.target.position.relativeTo = PlayerFrame` | one `[Cmd] refused reset` line with the reason |
| `/at sim start drain` in combat | the reason | nothing (the library's, ruled) |
| `/at sim start nosuch` | the reason | nothing (the library's, ruled) |

Step 3m reads 0 because the suite's fake database never announces a deleted profile. The vendored AceDB does, and
`tests/test_debugcoverage.lua` plays it: one line, from the verb and from the database.

**Not measured:** the amount of a real secret value (the script stands one in with a table that joins); the Profiles page's
own buttons; the minimap button; page times and long frames, which need the game's clock. The frame pick, a refused event
and the held skin picker are played by the suite instead.

## The measuring script

The one of 2026-12-30, unchanged: played before and after the evaluated commit, with the same counts. Run from the addon's root: `ka0s-bounded lua <path>/measure.lua`, with `verbose` to see
the lines, and with `KA0S_KIT_CLIENT=forever` for WoW Forever (leave it unset for Retail).

```lua
-- measure.lua: one normal session of Absorb Tracker with debug logging on, then off (fakes throughout).
-- Run from the addon's root: ka0s-bounded lua <this file> [verbose]; KA0S_KIT_CLIENT=forever for WoW Forever.
local VERBOSE = arg and arg[1] == "verbose"
local Loader = dofile("tests/_kit/loader.lua")
local buildMocks = dofile("tests/wow_mock.lua")
Loader.addonName = "AbsorbTracker"
local realPrint = print
local real = { format = string.format, concat = table.concat, tostring = tostring }
local built                                   -- "file:line" -> calls, while counting
local function hook(tbl, name)
  tbl[name] = function(...)
    if built then
      local i = debug.getinfo(2, "Sl")
      local src = i and i.source or ""
      if src:find("core/") or src:find("modules/") or src:find("settings/") then
        local k = src:gsub("^@", "") .. ":" .. i.currentline
        built[k] = (built[k] or 0) + 1
      end
    end
    return real[name](...)
  end
end

local function session(on)
  local M, NS = buildMocks(), {}
  M.print = function() end
  M.DEFAULT_CHAT_FRAME.AddMessage = function() end
  Loader.loadAll(Loader.xmlFiles("libs/LibKa0s/LibKa0s.xml"), NS, M)
  Loader.loadAll(Loader.tocFiles("AbsorbTracker.toc"), NS, M)
  -- An older saved store: one profile from schema v7, so the ladder has work.
  _G.AbsorbTrackerDB = { global = { schemaVersion = 7 },
    profiles = { Default = { schemaVersion = 3, units = { player = { border = "Blizzard Tooltip" } } } } }
  M.AbsorbTrackerDB = _G.AbsorbTrackerDB
  local buf, steps, last = NS.DebugLog.buffer, {}, 0
  local function step(name)
    steps[#steps + 1] = { name = name, n = #buf - last, from = last + 1, to = #buf }
    last = #buf
  end
  -- The fake clock runs every armed timer; the simulator's six-hour hold must not run out here.
  local function tick(dt)
    local long = {}
    for i = #M.__timers, 1, -1 do
      if (M.__timers[i].delay or 0) > 3600 then long[#long + 1] = table.remove(M.__timers, i) end
    end
    M.__now = M.__now + dt; M.__fireTimers()
    for _, t in ipairs(long) do M.__timers[#M.__timers + 1] = t end
  end
  local function fire(n) for _ = 1, n or 2 do tick(0.2) end end
  local function slash(s) NS.Slash:OnSlash(s) end
  local function ev(e, ...) M.__fireEvent(e, ...); fire() end
  local function unitEv(bar, e, token) NS.addon.__unitEventFrames[bar]:__fire("OnEvent", e, token); fire() end
  local combat = false
  M.UnitAffectingCombat = function() return combat end
  M.InCombatLockdown = function() return combat end
  M.IsInInstance = function() return false end
  M.IsInGroup = function() return false end
  M.UnitExists = function(u) return u == "player" or M.__unitExists[u] == true end
  built = (not on) and {} or nil

  NS.addon:OnInitialize(); NS.db.profile.skin.pickerSeen = true
  NS.SetByPath("skin.pickerSeen", true)
  NS.addon:OnEnable(); step("1a login and enable, an older store upgraded (logging is always off here)")
  if on then slash("debug on") end; step("1b debug on")
  ev("PLAYER_ENTERING_WORLD", false, false); step("1c a loading screen")
  NS.SetByPath("locked", true); fire(); step("2a bars locked")
  M.__absorbs.player = 0; unitEv("player", "UNIT_ABSORB_AMOUNT_CHANGED", "player"); step("2b absorb event, no shield")
  M.__absorbs.player = 5000; unitEv("player", "UNIT_ABSORB_AMOUNT_CHANGED", "player"); step("2c player shield comes up")
  M.__absorbs.player = 0; unitEv("player", "UNIT_ABSORB_AMOUNT_CHANGED", "player"); step("2d player shield goes")
  M.__unitExists.target = true; ev("PLAYER_TARGET_CHANGED"); step("2e target picked")
  M.__absorbs.target = 900; unitEv("target", "UNIT_ABSORB_AMOUNT_CHANGED", "target"); step("2f target shield comes up")
  M.__unitExists.target = false; ev("PLAYER_TARGET_CHANGED"); step("2g target dropped")
  slash("toggle playerheal"); fire(); step("2h Player heal absorb turned on")
  M.__healAbsorbs.player = 700; unitEv("playerheal", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED", "player"); step("2i heal absorb lands")
  M.__healAbsorbs.player = 0; unitEv("playerheal", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED", "player"); step("2j heal absorb goes")
  slash("toggle playerheal"); fire(); step("2k Player heal absorb turned off")
  slash("set visibility never"); fire(); step("2l visibility never (bars hidden)")
  slash("set visibility always"); fire(); step("2m visibility always")
  M.LateFrame = nil
  slash("set units.player.position.relativeTo LateFrame"); fire(); step("2n attached to a frame not loaded")
  combat = true; ev("PLAYER_REGEN_DISABLED"); step("2o combat entered")
  M.LateFrame = M.CreateFrame("Frame", "LateFrame"); _G.LateFrame = M.LateFrame
  ev("ADDON_LOADED", "Other"); step("2p the frame loads in combat (move held)")
  M.UnitGetTotalAbsorbs = function() return setmetatable({}, { __concat = function() return "x" end }) end
  NS.addon:OnAbsorbChanged(nil, "player"); step("2q absorb read turns secret")
  M.UnitGetTotalAbsorbs = function(u) return M.__absorbs[u] or 0 end
  slash("unlock"); fire(); step("2r unlock refused in combat")
  combat = false; ev("PLAYER_REGEN_ENABLED"); step("2s combat left (held move done)")
  local bar, sp = NS.bars.player, NS.bars.player.SetPoint
  rawset(bar, "SetPoint", function(self, p, a, ...) if a == M.LateFrame then error("Cannot anchor to a restricted frame", 0) end return sp(self, p, a, ...) end)
  NS.bus:SendMessage(NS.MSG.POSITION); step("2t the client refuses that anchor")
  rawset(bar, "SetPoint", sp)
  slash("set units.player.position.relativeTo "); NS.SetByPath("units.player.position.relativeTo", ""); fire(); step("2u detached")
  slash("unlock"); fire(); step("2v unlocked")
  local h = NS.bars.player:GetScript("OnDragStop"); if h then h(NS.bars.player) end; step("2w bar dragged")
  slash("lock"); fire(); step("2x locked")
  slash("debug hold 5000 5"); fire(); tick(6); fire(); step("2y a debug hold, expired")
  slash("sim start drain"); for _ = 1, 12 do tick(2) end; step("2z a sim, played")
  slash("sim stop"); fire(); step("2aa sim stopped")
  NS.OpenOptionsPanel(); fire(); step("3a settings opened")
  local function show(n) local p = M.__subcategories[n]; if p then p:Show(); p:__fire("OnShow"); fire() end end
  show("General"); step("3b General shown")
  show("Appearance"); step("3c Appearance shown")
  slash("set units.player.barWidth 250"); fire(); step("3d a setting changed")
  slash("set units.player.barColor 1 0 0 1"); fire(); step("3e a color changed")
  slash("reset units.player.barWidth"); fire(); step("3f a setting reset")
  slash("nosuchverb"); step("3g unknown verb")
  slash("profile new Alt"); fire(); step("3h profile created")
  slash("profile new Alt"); step("3i profile new, name taken (refused)")
  slash("profile Default"); fire(); step("3j profile switched")
  slash("profile delete Default"); step("3k delete the current profile (refused)")
  slash("profile copy Nope"); step("3l copy a missing profile (refused)")
  slash("profile delete Alt"); fire(); step("3m profile deleted")
  slash("resetposition"); fire(); step("3n positions reset")
  slash("disable"); fire(); step("3o stand-down")
  slash("toggle"); step("3p a verb while disabled (refused)")
  slash("enable"); fire(); step("3q stand-up")
  local normal = #buf
  NS.SetByPath("locked", true); fire(); NS.ForEachUnit(NS.ApplyVisibility); last = #buf
  for i = 1, 100 do M.__absorbs.player = 5000 + i; unitEv("player", "UNIT_ABSORB_AMOUNT_CHANGED", "player") end; step("4a 100 absorb events, shield up")
  last = #buf
  for i = 1, 100 do unitEv("player", "UNIT_MAXHEALTH", "player") end; step("4b 100 max-health events")
  for i = 1, 100 do ev("PLAYER_TARGET_CHANGED") end; step("4c 100 target events, no target")
  for i = 1, 100 do NS.ForEachUnit(NS.ApplyVisibility) end; step("4d 100 visibility passes")
  for i = 1, 100 do NS.bus:SendMessage(NS.MSG.APPEARANCE) end; step("4e 100 appearance passes")
  if h then h(NS.bars.player) end; NS.Units.SetPosition("player", { point = "CENTER", relPoint = "CENTER", x = 0, y = 0 })
  NS.bus:SendMessage(NS.MSG.POSITION); last = #buf
  for i = 1, 100 do NS.bus:SendMessage(NS.MSG.POSITION) end; step("4f 100 position passes")
  for i = 1, 100 do ev("ADDON_LOADED", "Other") end; step("4g 100 addon-loaded events")
  NS.SetByPath("units.player.position.relativeTo", "LateFrame"); fire(); last = #buf
  for i = 1, 100 do NS.bus:SendMessage(NS.MSG.POSITION) end; step("4h 100 position passes, bar attached")
  local eager = built; built = nil
  return NS, steps, buf, normal, eager, M
end

hook(string, "format"); hook(table, "concat"); hook(_G, "tostring")
local NS, steps, buf, normal = session(true)
realPrint("== logging on")
local steady = 0
for _, s in ipairs(steps) do
  realPrint(real.format("%5d  %s", s.n, s.name))
  if s.name:sub(1, 1) == "4" then steady = steady + s.n end
  if VERBOSE then for i = s.from, math.min(s.to, s.from + 9) do realPrint("         " .. buf[i]) end end
end
realPrint("normal session: " .. normal .. "   steady state: " .. steady)
for _, down in ipairs({ false, true }) do
  if down then NS.SetByPath("enabled", false) end
  local r, per, order = NS.DebugLog:BuildDiagnostics(), {}, {}
  for _, l in ipairs(r.lines) do
    local tag = type(l) == "table" and (l.tag or l[1]) or "?"
    if not per[tag] then per[tag] = 0; order[#order + 1] = tag end
    per[tag] = per[tag] + 1
  end
  local out = {}
  for _, t in ipairs(order) do out[#out + 1] = real.tostring(t) .. " " .. per[t] end
  realPrint("== report" .. (down and ", stood down" or "") .. ": " .. #r.lines .. " lines of 1200: " .. real.concat(out, ", "))
  if VERBOSE and not down then for _, l in ipairs(r.lines) do realPrint("   " .. (type(l) == "table" and real.concat({ real.tostring(l.tag or l[1]), real.tostring(l.msg or l.text or l.line or l[2]) }, " ") or l)) end end
end
local _, _, off, _, eager = session(false)
realPrint("== logging off: console lines " .. #off)
local keys = {}
for k in pairs(eager) do keys[#keys + 1] = k end
table.sort(keys)
for _, k in ipairs(keys) do
  local file, line = k:match("^(.-):(%d+)$")
  local n, text = 0, ""
  local f = io.open(file)
  if f then for l in f:lines() do n = n + 1; if n == tonumber(line) then text = l end end f:close() end
  realPrint(real.format("%6d  %s  %s", eager[k], k, (text:gsub("^%s+", ""))))
end
```
