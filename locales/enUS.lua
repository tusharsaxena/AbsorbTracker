local _, NS = ...

-- Canonical locale. Metatable fallback returns the key itself, so English strings work
-- untranslated and a missing key never errors (localization-§1). Non-enUS files gate with
-- GetLocale() and only list overrides.
NS.L = setmetatable(NS.L or {}, { __index = function(_, k) return k end })

-- This addon ships English-only, and that decision is a ratified row in docs/ARCHITECTURE.md's
-- Documented deviations register (localization-§1), with the re-check trigger the standard asks for:
-- the first non-English locale file added to this folder. Almost every user-facing string -- labels,
-- tooltips, slash output, the reset-confirm popup -- is therefore still hardcoded English, and the
-- seam is here so a future pass can wrap them (`NS.L["Bar width (px)"]`) without touching call
-- sites.
--
-- The disabled-verb refusal that settings/Slash.lua used to route through here left the addon at
-- LibKa0s v1.42.0: slash-commands-§7 makes that line the COLLECTION's wording, built by
-- LibKa0s-Slash-1.0 out of one exported format string, precisely so a player running four Ka0s
-- addons does not read four different answers to the same question. `lib.L` does not reach it
-- either, so its key went with the call site.
--
-- What IS routed is the unlocked drag handle over each bar (modules/Bar.lua): its unit label, its
-- three tooltips and its close mark's chat line; and the library-absent line (slash-commands-§1),
-- one sentence with one placeholder, the full verb, which settings/Slash.lua's library-absent
-- stub prints for each schema verb it cannot run. (The minimap tooltip's left-click hint left
-- with LibKa0s-Launcher minor 4, whose hints and menu are the library's own strings.) So are the
-- `diagnostics`, `profile`, `sim` and `skin` rows of `/at help`, the diagnostics chat line, the sim
-- strip's line on each bar and the perf-hold refusal (NS.RefusalLine). Every key below is
-- read by one of those -- enUS.lua carries no key nothing reads (localization-§3)
-- -- and the English-only register row is otherwise unchanged: the rest of the addon's strings are
-- still hardcoded, and a future pass wraps them here without touching call sites.

local L = NS.L

-- The strip's label: the unit's display name (core/Units.lua's LABEL, which stays the identity).
L["Player"] = "Player"
L["Target"] = "Target"
L["Focus"]  = "Focus"
L["Player heal absorb"] = "Player heal absorb"
L["Target heal absorb"] = "Target heal absorb"
L["Focus heal absorb"]  = "Focus heal absorb"

-- The strip's tooltip.
L["Absorb Tracker"] = "Absorb Tracker"
L["Drag to move the %s bar."] = "Drag to move the %s bar."
L["Locked. Unlock the bars to move them \226\128\148 /at unlock."] =
    "Locked. Unlock the bars to move them \226\128\148 /at unlock."

-- The help mark's tooltip.
L["%s bar"] = "%s bar"
L["Drag this handle, or the bar itself, to move the bar."] =
    "Drag this handle, or the bar itself, to move the bar."
L["Each bar keeps its own position."] = "Each bar keeps its own position."
L["Locked. Unlock the bars to drag this handle \226\128\148 /at unlock."] =
    "Locked. Unlock the bars to drag this handle \226\128\148 /at unlock."
L["Lock the bars to hide this handle \226\128\148 /at lock."] =
    "Lock the bars to hide this handle \226\128\148 /at lock."

-- The close mark's tooltip and the chat line its click prints. `%s` in the way back is the unit
-- token `/at toggle` takes (player, target, focus), not its label. The way back quotes the band
-- control's exact label, Enable this unit (options-ui-§21, Location strings; settings rework
-- 2026-12-09). It sits in the band, under no tab, so there is no `> <Tab>` to append.
L["Hide the %s bar"] = "Hide the %s bar"
-- The settings mark's tooltip (AF-STRIP-AT): `%s` is the unit's label, as in the help mark's title.
L["%s bar settings"] = "%s bar settings"
L["Click to open this bar's settings on the Appearance page."] =
    "Click to open this bar's settings on the Appearance page."
L["Click to hide this bar."] = "Click to hide this bar."
L["Re-enable it with Enable this unit on the Appearance page, or with /at toggle %s."] =
    "Re-enable it with Enable this unit on the Appearance page, or with /at toggle %s."
L["%s bar hidden. Re-enable it with Enable this unit on the Appearance page, or with /at toggle %s."] =
    "%s bar hidden. Re-enable it with Enable this unit on the Appearance page, or with /at toggle %s."

-- A bar attached to another frame (AT-6, modules/Attach.lua): the pick's chat line (`%s` the unit's
-- label, then the frame's name), the drop the client would not measure, and the combat refusal the
-- frame picker prints on the error line.
L["%s bar attached to %s."] = "%s bar attached to %s."
L["Couldn't measure where the %s bar was dropped, so it stays where it was."] =
    "Couldn't measure where the %s bar was dropped, so it stays where it was."
L["Can't attach a bar in combat."] = "Can't attach a bar in combat."

-- The simulation's strip on each bar's top edge while `/at sim` runs (modules/Bar.lua, AD-88-AT):
-- an absorb bar's, then a heal-absorb bar's (TS-4, docs/test-sim/2026-12-14).
L["SIM: a simulated shield, not live data."] = "SIM: a simulated shield, not live data."
L["SIM: a simulated heal absorb, not live data."] = "SIM: a simulated heal absorb, not live data."

-- The diagnostics report (debug-logging-§14): the `diagnostics` row in `/at help` and on the About
-- page (settings/Slash.lua), and the one chat line the report prints, handed to LibKa0s-DebugLog
-- as its DIAG_WRITTEN string (core/DebugLogSetup.lua). The report body itself is English
-- diagnostic text and is not routed here.
L["Write a diagnostics report to the debug console"] =
    "Write a diagnostics report to the debug console"
L["Diagnostic report written to the debug console: %d lines. Use Copy to share it."] =
    "Diagnostic report written to the debug console: %d lines. Use Copy to share it."
-- The same chat line while the stepped report (LibKa0s#154, `stepReports`) still has lines to
-- write: DIAG_QUEUED, the lines written in the verb's frame, then the lines still to come.
L["Diagnostics: %d lines written, %d to come"] = "Diagnostics: %d lines written, %d to come"

-- The one chat pointer every other report prints (debug-logging-§15, LibKa0s#79): LibKa0s-DebugLog's
-- REPORT_WRITTEN string, handed over by core/DebugLogSetup.lua. `/at profile list` is the report
-- verb today; `%s` is the report's title and `%d` its line count, header included.
L["%s: %d lines written to the debug console. Use Copy to share it."] =
    "%s: %d lines written to the debug console. Use Copy to share it."

-- The `profile` row in `/at help` and on the About page (settings/Slash.lua): the collection's
-- one description for the verb (LibKa0s-Slash minor 17).
L["List profiles, or switch to one: profile <name>"] =
    "List profiles, or switch to one: profile <name>"

-- The `sim` row's help in `/at help` and on the About page (settings/Slash.lua).
L["Play a made-up absorb fight on the bars with a step window \226\128\148 try `/at sim`"] =
    "Play a made-up absorb fight on the bars with a step window \226\128\148 try `/at sim`"

-- The reserved `skin` row's help in `/at help` and on the About page (settings/Slash.lua): LibKa0s's
-- SKIN_PICKER_STRINGS.VERB_HELP, one wording for every host (LibKa0s v1.82.0).
L["Choose a skin: open the skin picker"] =
    "Choose a skin: open the skin picker"

-- The library-absent line: `%s` is the full verb, e.g. `/at list` (settings/Slash.lua's stub).
L["%s is unavailable: the LibKa0s library did not load."] =
    "%s is unavailable: the LibKa0s library did not load."

-- The collection's perf-hold refusal (slash-commands-§7, "Which refusal, by hold"), verbatim:
-- NS.RefusalLine (core/Lifecycle.lua) prints it for `/at debug hold` and the sim's start.
L["Not available during a performance capture."] = "Not available during a performance capture."
