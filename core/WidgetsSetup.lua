local _, NS = ...

-- core/WidgetsSetup.lua — the LibKa0s-Widgets-1.0 seam (library-stack-§7, testing-§8).
--
-- The major is resolved ONCE, here, and published as NS.Widgets: the live library table when
-- libs/LibKa0s loaded, or a stub when it did not. modules/Bar.lua and modules/Display.lua capture
-- NS.Widgets as a file-scope upvalue at load, so this file has to load before modules\Bar.lua (the
-- TOC line says so). Until AT-02 each of those two modules called LibStub for the major itself and
-- carried its own nil-guard; the guards now reduce to the stub's contract below.
--
-- THE STUB CARRIES THE MEMBERS THE ADDON REACHES (tests/test_surface_parity.lua derives that set
-- from the source and pins it on both arms), and ContextMenu, which the release owes:
--
--   * DragHandle — a function answering nil. NS.CreateBar keeps `bar.handle` nil, so a build with
--     no LibKa0s draws no strip, and the bar body's own drag is the one grab point left. That is the
--     widget's documented degradation (LibKa0s Widgets docs, "Degraded"); a hand-built strip here
--     would be the second copy the widget exists to delete.
--   * TestStrip — a function answering nil, so a build with no LibKa0s draws no sim strip on the
--     bars (modules/Bar.lua, AD-88-AT). modules/Bar.lua only asks for one over a built handle, so
--     the stub's answer is never reached today; it is carried because the host names the member.
--   * DRAG_HANDLE — a table whose HEIGHT and GAP are both 0, rather than nil. modules/Display.lua
--     adds the two into HANDLE_ROOM, so zero sizes give HANDLE_ROOM = 0 (no strip, no room kept for
--     one in the default stack) with no nil-guard at the consumer. The live table's other members
--     (RESERVE, HELP_HIT, CLOSE_GAP) are read only off a strip that exists, which the stub never
--     builds, so it does not carry them.
--   * TEST_STRIP — a table whose HEIGHT is 0, for the same reason: modules/Display.lua adds it into
--     SIM_STRIP_ROOM (the docked sim strip's room in the default stack), so the stub keeps none.
--   * The fade's five (FF-2, modules/Bar.lua and modules/Display.lua): FadeSetShown shows or hides
--     at once, Fader and FaderOf answer nil (no fader on a bar), RegisterFade does nothing, and
--     FadeShown answers the frame's own IsShown (TS-1 and TS-6 of docs/test-sim/2026-12-16).
--   * The frame picker's five (AT-6, modules/Attach.lua): FramePick answers false, so "Pick a frame"
--     starts nothing; FramePickStop does nothing, there being no pick to stop (AT-100); ResolveFrame answers nil, so an attached bar sits on the screen at its
--     offsets; ANCHOR_POINTS and ANCHOR_POINT_LABELS carry the nine points, so the anchor-point rows
--     still read and write. A typed frame name is stored either way and resolves under the library.

local lib = LibStub and LibStub("LibKa0s-Widgets-1.0", true)

if lib then
    NS.Widgets = lib
    return
end

NS.Widgets = {
    DragHandle  = function() return nil end,
    -- TestStrip answers nil too, so modules/Bar.lua builds no sim strip (AD-88-AT); it is only ever
    -- reached with a handle, which the stub never builds either.
    TestStrip   = function() return nil end,
    -- Owed by every stub at LibKa0s v1.85.0 (docs/releasing.md, Step 8), though nothing here calls
    -- it: no menu on a build with no LibKa0s.
    ContextMenu = function() return nil end,
    DRAG_HANDLE = { HEIGHT = 0, GAP = 0 },
    -- modules/Display.lua adds HEIGHT into SIM_STRIP_ROOM: no sim strip, no room kept for one.
    TEST_STRIP  = { HEIGHT = 0 },
    FramePick   = function() return false end,
    FramePickStop = function() end,
    -- The fade's four (LibKa0s v1.134.0, WidgetsFade; FF-2): no library, no fader, so a bar shows
    -- and hides at once, no fader is attached or found, and the config has nowhere to go.
    FadeSetShown = function(frame, on) frame:SetShown(on and true or false) end,
    -- FadeShown answers the frame's own shown flag, as the library does for a frame with no fader
    -- (modules/Bar.lua's strip hide spares a bar fading out, and modules/Sim.lua's step panel never
    -- docks beside one: TS-1 and TS-6 of docs/test-sim/2026-12-16).
    FadeShown    = function(frame) return frame:IsShown() == true end,
    Fader        = function() return nil end,
    FaderOf      = function() return nil end,
    RegisterFade = function() end,
    ResolveFrame = function() return nil end,
    ANCHOR_POINTS = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT",
        "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" },
    ANCHOR_POINT_LABELS = {
        TOPLEFT = "Top left", TOP = "Top", TOPRIGHT = "Top right",
        LEFT = "Left", CENTER = "Center", RIGHT = "Right",
        BOTTOMLEFT = "Bottom left", BOTTOM = "Bottom", BOTTOMRIGHT = "Bottom right",
    },
}
