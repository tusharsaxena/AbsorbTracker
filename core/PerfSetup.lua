local addonName, NS = ...

-- core/PerfSetup.lua — wires the addon into LibKa0s-Perf (issue #17).
--
-- The probe itself lives in libs/LibKa0s/Perf.lua and is shared across every Ka0s addon; this file
-- is only the part that is ours: which hot paths get buckets, what "suspended" means here, and where
-- the output goes. The descriptor contract is documented in the LibKa0s repo (its README's
-- descriptor table, and that repo's docs/record-schema.md for what a saved run looks like — neither
-- file is vendored here).
--
-- The instance is created at LOAD TIME, before any module takes `local Perf = NS.Perf` as an
-- upvalue. The TOC order is CoreSetup -> Lifecycle -> PerfSetup: this file loads after
-- core/Lifecycle.lua, whose latch the descriptor carries, and after core/CoreSetup.lua, because the
-- descriptor's `log` and `print` sinks below both go through NS.Print.

local lib = LibStub and LibStub("LibKa0s-Perf-1.0", true)
if not lib then
    -- A missing vendored lib must degrade, not error at load: the addon's own function is unaffected
    -- by the absence of a diagnostics harness. The stub therefore has to cover EVERY member the
    -- addon calls, not just the bracket idiom (`on`/`Note`) — `/at perf` is registered
    -- unconditionally, so OnCommand has to answer too, and an honest "it is not installed" beats a
    -- Lua error in exactly the install this branch exists for. The show ladder asks the stand-down
    -- latch (NS.IsStoodDown), never this table, so the stub carries no suspended flag (ABT-18).
    NS.Perf = {
        on        = false,
        Note      = function() end,
        OnCommand = function()
            return { NS.LIBKA0S_MISSING .. ", so performance measurement is unavailable." }
        end,
    }
    return
end

NS.Perf = lib:New({
    name    = addonName,
    -- THE FOLDER NAME, a different question from the one above even though this addon
    -- answers both with the same string. `name` seeds the panel's frame globals;
    -- `addonName` is what LibKa0s-Core builds a texture path from, so the panel's own
    -- close control draws this collection's `close` mark rather than a multiplication
    -- sign. PerfPanel minor 4 reads `d.addonName or d.name`, so this addon would fall
    -- through to the right answer by luck; it is passed EXPLICITLY because a host where
    -- the two strings diverge would hand the library a path into nowhere, which draws
    -- nothing and raises nothing.
    addonName = addonName,
    title   = "Absorb Tracker",
    slash   = "/at",
    version = NS.version,
    sv      = "AbsorbTrackerPerfDB",

    -- Ordered for the report, and the nesting is DECLARED rather than left as prose, so two
    -- totals are never summed as if they were disjoint. Each declaration below is the containment
    -- the call graph actually has, and every nested bracket also SUPPLIES its parent to Perf.Note,
    -- so the capture reports containment it observed rather than one this table merely claims
    -- (performance-§3).
    --
    -- What this used to say, and why it was wrong: `appearance` and `visibility` both declared
    -- `within = "repaintPass"`. Neither runs there. `repaintPass` is doRepaint, which fans out over
    -- NS.UpdateAbsorbBar and nothing else; NS.UpdateBarAppearance is entered from the APPEARANCE bus
    -- message and from a settings row's onChange, and NS.ApplyVisibility from the VISIBILITY message
    -- — or from inside UpdateBarAppearance, which is the one real nesting here.
    buckets = {
        { key = "absorbEvent" },                        -- addon:OnAbsorbChanged
        { key = "repaintPass" },                        -- doRepaint, one coalesced pass over every unit
        { key = "paintBar",    within = "repaintPass" },-- NS.UpdateAbsorbBar, per bar, inside doRepaint
        -- A root: UpdateBarAppearance is an entry point (APPEARANCE message / settings onChange),
        -- contained in nothing. Declaring a parent it never runs under is the claim this table is
        -- supposed to make checkable, so it declares none — and the bracket still supplies whatever
        -- bucket happens to be open, so the day it does run inside one, the capture says so.
        { key = "appearance" },                         -- NS.UpdateBarAppearance, per bar
        -- UpdateBarAppearance ends by calling ApplyVisibility inside its own open bracket, so this
        -- IS nested — in `appearance`, never in `repaintPass`. Dropping `within` here would trade a
        -- wrong-parent claim for a disjoint-totals claim, which is worse: nothing contradicts it.
        { key = "visibility",  within = "appearance" }, -- NS.ApplyVisibility, per bar
    },

    -- THE LATCH, AND THE ONLY ROUTE THIS PROBE HAS TO MAKING THE ADDON INERT (Perf 12).
    --
    -- `suspend` and `resume` are gone from this descriptor, and their bodies are not gone with
    -- them: they are core/Lifecycle.lua's StandDown and StandUp, where the DISABLED arm reaches
    -- exactly the same two functions. That is the whole point of the move. Two teardown paths that
    -- both mean "be inert" have to agree about what inert means, and they diverge on the first
    -- module added after the second one was written — anti-pattern #85. There is one path now, and
    -- Experiment B and `/at disable` walk it together.
    --
    -- `P.suspended` is a VIEW of this latch rather than a boolean beside it, so a Resume at the end
    -- of a run releases the `perf` hold and NOTHING ELSE: an addon the player disabled mid-capture
    -- keeps its `disabled` hold and stays down.
    lifecycle = NS.lifecycle,

    -- Perf output is deliberately NOT gated on NS.State.debug, unlike NS.Debug. That gate keeps the
    -- addon free when idle, and a perf run is explicit user action — none of it executes unless
    -- someone typed `/at perf start`. Gating it meant a user who started a run without first
    -- enabling debug logging watched a console that stayed empty while a capture was plainly running.
    log = function(line)
        if NS.DebugLog and NS.DebugLog.Add then
            NS.DebugLog:Add("Perf", line)
        else
            NS.Print(line)
        end
    end,

    print = function(line) NS.Print(line) end,

    -- `start`, `report` and `dump` want the console in front of the user. Everything else must not
    -- pop it open — a lifecycle line mid-combat is the last moment to throw a window on screen.
    showLog = function()
        if NS.DebugLog and NS.DebugLog.Show and not NS.DebugLog:IsShown() then
            NS.DebugLog:Show()
        end
    end,

    -- NO `decorate`. The descriptor deliberately ends here: LibKa0s-Perf-1.0's panel draws its own
    -- close control (`libs/LibKa0s/PerfPanel.lua:204-215`) out of the same LibKa0s-Core factory, at
    -- the same TOPRIGHT anchor and the same -(TITLE_H - 18) / 2 offset, resolving the folder name
    -- through `d.addonName or d.name` — which the `addonName` field above answers explicitly.
    --
    -- THIS FILE USED TO SUPPLY THAT HOOK, and by the end it was a line-for-line copy of that arm. It
    -- earned its place once: it began as `NS.DebugLog.MakeCloseButton(frame, api.Hide)`, a
    -- two-argument call onto a three-argument function, so the panel drew a multiplication sign
    -- while every suite stayed green — a texture path that is never built draws nothing and raises
    -- nothing. Repairing it made it IDENTICAL to the library's arm rather than different from it,
    -- and the two arms are EXCLUSIVE: for as long as `decorate` sat here the library's own control
    -- never ran, so nothing stood against the drift a duplicate invites. Deleting the copy is what
    -- makes this panel and the debug console wear one close mark by construction rather than by
    -- agreement.
})
