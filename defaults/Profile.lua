local _, NS = ...

-- AceDB defaults. Bar appearance is PER UNIT (player / target / focus) under `profile.units`;
-- the three master toggles stay flat at the profile root because they govern all three bars.
-- There are TWO schema-version stamps. The account-wide one under `global` (Ka0s standard savedvariables-§1) is
-- the DB-wide marker NS:RunMigrations walks regardless of the active profile. The second lives
-- per-profile, below, and gates the v3 lift — which is a per-profile mutation an account-wide flag
-- structurally cannot gate. That second stamp is the per-profile route savedvariables-§1 sanctions
-- (re-run from the AceDB profile callbacks): see docs/profiles.md and docs/recorded-decisions.md.
NS.defaults = NS.defaults or {}

-- The per-unit appearance block. Built by a factory so each unit gets its OWN tables — sharing
-- one literal across three units would make a color picker on the target bar repaint the player's.
local function appearance()
    return {
        -- The Ka0s picks (LibKa0s v1.85.0, FS-D1), so a player who turns a companion off lands on
        -- Ka0s Default's texture and face and not on a client one. A stored pick is never rewritten.
        barTexture = "Ka0s Default",
        bgTexture = "Ka0s Default",
        -- None, so an untouched bar draws no edge: under a skin's None the stored style is the
        -- player's and draws (LibKa0s v1.85.0, the owner's ruling), and the library cannot tell a
        -- shipped default from a pick. It was Blizzard Tooltip until the v9 step. The thickness
        -- stays 12, the size a real pick has always drawn at; with no edge it is not read while the
        -- border follows the skin (NS.GetBorderSize).
        border = "None",
        borderSize = 12,
        -- The border's offset from the bar's edge, in pixels (AT-3, issue #3): 0, the edge the
        -- border always drew on, so an untouched bar looks as before. Positive is outward;
        -- NS.GetBorderOffset (core/Data.lua) clamps it to C.MIN_BORDER_OFFSET .. C.MAX_BORDER_OFFSET.
        borderOffset = 0,
        -- Which edge the absorb fill grows from (AT-4, issue #4): "LTR", left to right, the fill
        -- the bars always drew, or "RTL". NS.GetFillDirection (core/Data.lua) reads anything else
        -- as "LTR".
        fillDirection = "LTR",
        -- What a full bar means (AT-15, issue #15): "health", the unit's max health, the scale the
        -- bars always drew; "custom", barMaxValue; or "percent", barMaxPercent of the max health
        -- (the max health itself while it reads secret). NS.ResolveBarMax (core/Data.lua) answers
        -- the scale and reads any other mode as "health", so no profile needs a migration.
        barMaxMode = "health",
        barMaxValue = 100000,
        barMaxPercent = 50,
        -- Where the absorb value text sits (AT-2, issue #2): INSIDE_CENTER, the place it always
        -- drew, or one of C.TEXT_POSITIONS; NS.GetTextPosition (core/Data.lua) reads anything else
        -- as INSIDE_CENTER. The two offsets nudge it from there, in pixels, right and up positive.
        textPosition = "INSIDE_CENTER",
        textOffsetX = 0,
        textOffsetY = 0,
        -- The three "Use the skin's ..." companions (the composers' `fromSkin`, LibKa0s
        -- OptionsCompose minor 12), default ON so a new or reset profile follows the skin the way
        -- an adopted one does after the v6 reset (core/Database.lua). Each governs a media pick:
        -- barTextureFromSkin the fill AND the background texture (`bar.texture`),
        -- borderFromSkin the border style AND its thickness (`bar.borderStyle`,
        -- `bar.borderSize`), fontFromSkin the face only (`hud.font`). The stored picks above are
        -- kept for when the player turns a companion off.
        barTextureFromSkin = true,
        borderFromSkin = true,
        fontFromSkin = true,
        -- The colors and the shadow follow the skin too (FS-AT-FLIP, the owner's ruling of
        -- 2026-11-01, causes D2, D3, D4 and D6), each with a companion of its own: fill `at.barFill`,
        -- background `at.barBg`, border `at.barBorder`, text `hud.text`, shadow `hud.shadow`. The
        -- swatches below are kept the same way. A class color comes first and has no companion.
        barColorFromSkin = true,
        bgColorFromSkin = true,
        borderColorFromSkin = true,
        fontColorFromSkin = true,
        fontShadowFromSkin = true,
        borderColor = { r = 0.5, g = 0.5, b = 0.5, a = 1.0 },
        font = "Ka0s Prototype",
        fontSize = 12,
        -- "From skin" (LibKa0s v1.82.0, ruling D-07): the Skin tab's Font outline decides, OUTLINE
        -- under its default HUD text only, the bars being HUD text. It was "OUTLINE"; the v7 step
        -- moves a stored OUTLINE here.
        fontFlags = "@skin",
        -- The sixth row of the canonical font block (options-ui-§16), new with the composer.
        -- Default OFF, so an install that never opens the Text tab is drawn exactly as it was;
        -- modules/Display.lua applies it beside SetFont on every appearance pass.
        fontShadow = false,
        -- Opaque white: what a FontString draws at when nothing sets a color, which is what the
        -- absorb amount did before it had a row. Stated here so an install that never opens the
        -- Text tab is drawn exactly as it was.
        fontColor = { r = 1.0, g = 1.0, b = 1.0, a = 1.0 },
        barWidth = 200,
        barHeight = 20,
        -- The literal `1` modules/Display.lua used to pass to bar:SetAlpha at both paint sites.
        -- Same reason as fontColor above: the promoted default has to BE the number it replaced.
        barAlpha = 1.0,
        barColor = { r = 0.4, g = 0.7, b = 1.0, a = 0.8 },
        bgColor = { r = 0.2, g = 0.2, b = 0.2, a = 0.8 },
        useClassColorBar = false,
        useClassColorBg = false,
        useClassColorBorder = false,
        useClassColorText = false,
        -- The bar's frame strata (AT-9, issue #9; frame-layering-§1): the HUD tier the bars always
        -- drew in, so an install that never opens Size and position > Layer draws exactly as before.
        -- One of LAYERS.STRATA_CHOICES; NS.GetBarStrata answers this for anything else stored.
        strata = NS.Constants.LAYERS.STRATA.HUD,
        position = nil,
    }
end

local function unit(enabled, mirror)
    local t = appearance()
    t.enabled = enabled
    t.mirror = mirror
    return t
end

-- A heal-absorb bar (AT-8, issue #8): off, so an existing profile and a new one draw what they
-- drew, and unlinked like its absorb peer. Its fill is its own, a dark red-purple that cannot be
-- read as an absorb bar's blue, so its color companion starts OFF: every skin has one fill color,
-- the absorb bars' (core/Units.lua OWN_COLOR_KEYS keeps the step onto the skin off it).
local function healUnit(mirror)
    local t = unit(false, mirror)
    t.barColor = { r = 0.6, g = 0.1, b = 0.45, a = 0.8 }
    t.barColorFromSkin = false
    return t
end

NS.defaults.profile = {
    -- PER-PROFILE schema stamp — the per-profile route Ka0s standard savedvariables-§1 sanctions beside
    -- the account-wide stamp under `global` (see docs/profiles.md, and docs/recorded-decisions.md
    -- "Retired register rows"). The account-wide stamp still exists below and remains the
    -- DB-wide marker; this one answers the narrower question "has THIS profile been lifted?", which
    -- an account-wide stamp structurally cannot: the v3 lift is a PER-PROFILE mutation, so one
    -- global flag flipping after the active profile migrates strands every other profile.
    --
    -- The default is 1 ("legacy — not yet lifted"), NOT the current 3, and that is load-bearing.
    -- AceDB-3.0's copyDefaults fills every ABSENT key the first time a profile section is
    -- instantiated, which happens BEFORE NS:RunMigrations ever reads it. A default of 3 would stamp
    -- every pre-v3 profile as already-migrated on first touch and make the gate permanently dead —
    -- the exact failure mode the old `units == nil` guard had. Defaulting to 1 makes an unstamped
    -- profile read as what it is: pre-v3.
    schemaVersion = 1,

    -- Globals: one value shared by all three bars.
    --
    -- The Master controls block (options-ui-§15) is five of them — `enabled`, `visibility`,
    -- `scale`, `alpha` and `locked`; its sixth row, the debug console, is session state and stores
    -- nothing here. There is no seventh: options-ui-§15 exempts this addon from the Test mode row,
    -- because unlocking already is its preview. `enabled` is the addon-wide
    -- switch the three per-unit `enabled` flags are NOT — §15 forbids conflating an addon-wide row
    -- with a per-instance one, so both exist and the addon-wide one gates the per-unit ones
    -- (NS.ShouldShowBar). `visibility` REPLACES the old `showOnlyInCombat` boolean, which could
    -- only ever answer two of the four states; the v5 migration in core/Database.lua carries every
    -- existing install across. `scale` and `alpha` are the addon-wide multipliers, and are a
    -- different question from the per-unit `barAlpha` on the Appearance page.
    --
    -- There is deliberately no `hidden` master toggle — that key was dropped in v4, and `enabled`
    -- above is not a re-introduction of it: `hidden` had no UI left to clear it, which is exactly
    -- what made it a defect.
    enabled = true,
    visibility = "always",
    scale = 1.0,
    alpha = 1.0,
    locked = false,
    throttleWindow = 0.1,

    -- The fade (LibKa0s#98; General > Window): the six bars and the library's windows fade in on
    -- show and out on hide. The library's defaults (W.FADE_DEFAULTS): on, 0.2 s in, 0.2 s out;
    -- 0 s is no fade. Profile-scoped and additive, so no schema step: AceDB fills the block in.
    general = {
        fade = true, fadeIn = 0.2, fadeOut = 0.2,
        toolScale = 1,   -- the scale of the library's own windows (Tool window scale)
    },

    -- The simulator's pace (SG-AT-1; General > Behavior > Simulator): the seconds `/at sim` waits
    -- between two steps while the stepper plays. 0.5 to 10 in halves, as every Ka0s simulator's.
    sim = { stepDelay = 1 },

    -- The skin this addon wears (skinning-§2: per addon, per profile), applied through
    -- core/SkinSetup.lua and drawn by the library's Skin tab on General. `source` is "ka0s" (a Ka0s
    -- skin) or "eui" (EllesmereUI's look), `skin` the Ka0s skin's key; "ka0s"/"ka0s" is Ka0s
    -- Default. The Scope's two exceptions: `ignorePanel` keeps this addon's settings pages the
    -- client's (on for a new profile, the owner's 2026-10-27 call that LootHistory ships too, so the
    -- pages look as they did before skins), `ignoreFonts` keeps every font as the addon set it. The
    -- Font and texture overrides are an LSM key each, "" for the skin's own. `outline`, the Font
    -- outline (LibKa0s v1.82.0, Skin minor 9): "all" text, "hud" text only (the default
    -- since LibKa0s v1.83.0, D-10; a stored choice stays), or "off"; what every element's "From skin"
    -- flags resolve through. `pickerSeen`: the first-run skin picker was closed on this profile;
    -- false on every profile, old and new, so every player sees it once (the rollout's O3). New keys with defaults, so AceDB merges them
    -- into every existing profile and no migration is owed.
    skin = {
        -- The client's default skin: WoW Forever on the Forever client, Ka0s Default on Retail (skinning-§2).
        source = "ka0s", skin = NS.DEFAULT_SKIN or "ka0s", ignorePanel = true, ignoreFonts = false,
        font = "", texture = "", outline = "hud", pickerSeen = false,
        -- This profile has been through the one step onto the skin (core/Database.lua,
        -- NS.ResetProfileToSkin). False on every profile until it has; the step sets it.
        fullSkinReset = false,
    },

    -- Per-unit. Player has no `mirror` key — it is the mirror SOURCE, so a player mirror row
    -- would be circular. A NEW profile shows all three bars, none linked, stacked one above
    -- another by their default position (ATF-02, the owner's call of 2026-11-23). Every profile
    -- that existed before that change kept its target and focus off and linked: ladder step v11
    -- (core/Database.lua) wrote those two values into each one, because AceDB stores only what
    -- differs from a default and the new default would otherwise have reached them all.
    units = {
        player = unit(true, nil),
        target = unit(true, false),
        focus  = unit(true, false),
        -- The heal-absorb peers (AT-8): off by default, the player's the link source of the other two.
        playerheal = healUnit(nil),
        targetheal = healUnit(false),
        focusheal  = healUnit(false),
    },
}

NS.defaults.global = {
    -- Persisted-DB schema version. NS:RunMigrations (core/Database.lua) reads it once at init and
    -- is the only writer: it advances the stamp to a step's `to` only after that step returned, and
    -- its target is NS.SCHEMA_VERSION, derived from the ladder's last step. v2 retired the
    -- poll-interval key, v3 introduced profile.units, v4 dropped the dead `hidden` global, v5
    -- mapped `showOnlyInCombat` onto `visibility`, v6 put every bar's media back on the skin, v7
    -- moved the old default flags to From skin, v8 put every bar's colors and shadow on the skin and
    -- v9 moved a stored old default border style to None, v10 moved a stored Ka0s Friz pick to
    -- Ka0s Ubuntu and v11 kept every existing profile's target and focus off and linked.
    --
    -- The default is 0, the pre-migration floor, and never the current version (savedvariables-§1).
    -- AceDB's removeDefaults strips every stored value equal to its default at logout, so a stamp
    -- that defaulted to the current version would never persist and the next raise of the version
    -- would drag the default up with it, skipping the first real migration for every existing user.
    -- And AceDB's defaults merge backfills a declared default onto a legacy account that stored no
    -- stamp, so a default above 0 makes such an account read as already past those steps. 0 has
    -- neither problem: a stamp the runner advanced differs from it and persists, and an account
    -- with no stamp reads 0 and runs every step. Every step is idempotent, so a genuinely new
    -- install costs its no-ops and is stamped at the ladder's top.
    schemaVersion = 0,

    -- LibDBIcon's OWN table, handed to it whole by core/LauncherSetup.lua (launcher-§3). Declaring
    -- it here is what MATERIALIZES it: AceDB's copyDefaults fills it in the moment the global
    -- section is instantiated, so the launcher's `minimap` closure always answers a real table and
    -- nothing in the addon ever writes `minimap = { ... }` over a path a schema row addresses
    -- (architecture-§5).
    --
    -- `hide = false` is the DEFAULT SENSE INVERTED: the Master-controls row is "Minimap button" and
    -- defaults to SHOWN, which is `hide = false` in LibDBIcon's spelling. core/Data.lua pays that
    -- inversion once, at the read/write seam.
    --
    -- `minimapPos` is deliberately NOT declared beside it. LibDBIcon writes the angle the player
    -- dragged the button to, and a declared default would be this addon asserting an angle it has
    -- no opinion about; the library adds the key itself on the first drag.
    --
    -- GLOBAL, not profile, and that is the decision rather than an accident of where the file's
    -- other tables live: a button is furniture the player arranged once, so a profile switch must
    -- not move it and options-ui-§12's *Reset all settings* -- a profile reset by definition -- must
    -- not un-hide one they deliberately hid.
    minimap = {
        hide = false,
    },
}

-- Flat alias for the no-AceDB fallback path: GetSetting reads this when NS.db is absent. It now
-- carries the six globals (enabled, visibility, scale, alpha, locked, throttleWindow), the
-- per-profile schema stamp and the `units` table.
NS.flatDefaults = NS.defaults.profile

-- Per-unit default alias. settings/Appearance.lua reads each row's `default =` from here,
-- so every unit's rows share one canonical default regardless of which unit generated them.
NS.unitDefaults = NS.defaults.profile.units.player
