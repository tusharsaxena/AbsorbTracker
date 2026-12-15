# Recorded decisions

Three sets of entries that sit next to the deviation register without being deviations: the rows the
register retired when the standard changed under them or their own trigger fired, four choices that cite no rule or meet
the one they cite, and the LibKa0s adoption record where the issue store and the code disagree. All three are here because an audit or a media sweep would otherwise surface them
cold. Ratified deviations themselves live only in
[ARCHITECTURE.md → Documented deviations](./ARCHITECTURE.md#documented-deviations); this page was
that section's tail until the hub was brought back under documentation-§3's spill rule.

## Retired register rows

**Retired on 2026-08-05** — four entries this register carried whose cited rule the standard has since
changed, so the behavior is now permitted outright and a row for it reads as a deviation that is not
one (`documentation-§3`: the register must not become a graveyard):

- **No `## X-Wago-ID` in the TOC.** `toc-file-§1` marks the distribution IDs as mandatory only for a
  platform the addon actually ships on. Absorb Tracker is CurseForge-only, so there is nothing to
  declare and nothing to deviate from.
- **`AbsorbTrackerPerfDB`, a second top-level SavedVariables global.** `savedvariables-§4` now names
  the diagnostics global as the one sanctioned non-AceDB SV, which is exactly what this is.
- **`lizard` as an optional dev dependency.** `performance-§10` mandates the complexity measurement
  and names the tool; `automated-tests-§3` places it outside the commit gate. Both are what this repo
  already does.
- **Instrumentation brackets in hot paths.** `performance-§2` now specifies the bracket idiom itself,
  including the inline `local t0 = Perf.on and debugprofilestop()` shape these files use.

The perf capture ring, the complexity tooling and the bracket idiom are all still described — in
[performance.md](./performance.md) and the hub's `## Performance & Profiler Attribution`, where they
belong as design, not as departures.

**Retired on 2026-10-07** — the `savedvariables-§1` row for the **per-profile** `schemaVersion` stamp
at `db.profile.schemaVersion`, decided 2026-07-28:

- **What it cited.** savedvariables-§1 put the migration stamp account-wide, in the global
  namespace's defaults, advanced by one runner. The row recorded a second, per-profile stamp gating
  the v3 lift (flat appearance keys onto `profile.units.<unit>`), because an account-wide flag cannot
  gate a per-profile mutation: a second pre-v3 profile would have its stored appearance stranded
  forever.
- **Why it is no longer a deviation.** Since standard v2.65.0, savedvariables-§1 (*Who owns the
  stamp*) requires a profile-scoped step to run for every stored profile, either by walking the raw
  `profiles` table or idempotently from AceDB's `OnProfileChanged` / `OnProfileCopied` /
  `OnProfileReset` callbacks against a per-profile stamp, and forbids gating it by the account-wide
  stamp alone. The v3 lift takes both routes. `migrateAllProfiles` in `core/Database.lua` sweeps the
  active profile and every profile in `db.sv.profiles` at load, and `NS.OnProfileChanged`,
  `NS.OnProfileCopied` and `NS.OnProfileReset` in `core/AbsorbTracker.lua` re-run
  `NS.MigrateProfileToV3` (through `adoptProfile`) for a profile that only appears afterwards. The
  account-wide stamp keeps its default of `0` and its runner. The argument in full is
  [profiles.md → The v3 lift, and why the gate is per-profile](./profiles.md#the-v3-lift-and-why-the-gate-is-per-profile).
- **Two residual differences**, recorded so a later audit does not re-raise them blind. §1's MUSTs
  on the default and on who writes the stamp are worded for the account-wide stamp and its runner;
  the per-profile route names neither, so each is read here as that rule's purpose applied to the
  per-profile stamp:
  - **The per-profile stamp defaults to `1`, not `0`** (`NS.defaults.profile.schemaVersion` in
    `defaults/Profile.lua`). §1's "default 0, never the current version" exists to dodge two AceDB
    failures: `removeDefaults` stripping a stamp equal to its default at logout, and the defaults
    merge marking an unstamped legacy profile as already migrated. `1` is a floor below the only
    per-profile version, `3`, and never the current one, so it avoids both: a lifted profile stores
    `3`, which differs from the default and persists, and an unstamped pre-v3 profile reads `1` and
    is lifted. A default of `0` would work the same way.
  - **The lift writes the per-profile stamp itself** (`NS.MigrateProfileToV3` in
    `core/Database.lua` sets `profile.schemaVersion = 3`), where §1 has the runner own the stamp and
    a step never write it. The callback route has no runner: `MigrateProfileToV3` is the gate and
    the step in one, called from the load sweep and from the callbacks alike. It keeps the rule's
    purpose: the stamp is the function's last write, made only after every flat key has moved, so a
    lift that raises leaves the profile at its old stamp and the next load or profile event retries
    it. The account-wide stamp is still the runner's alone (`runLadder`), and its v3 step is
    stamp-only.
  - **Re-check trigger** for both: a savedvariables-§1 ruling on per-profile stamp
    defaults/ownership.

**Retired on 2026-12-08** — the `options-ui-§13` row for General's one-line **Behavior** tab,
decided 2026-10-24 (ABT-8, audit `AT-93` in `docs/audits/2026-12-08/`):

- **What it recorded.** options-ui-§13 SHOULDs at least two lines per tab. Behavior drew one,
  **Update throttle (seconds)**, beside the three per-unit `enabled` rows that ride in the group as
  `skipRender`, and the owner's item 020 ruling (ABS-L-new1, XC-22/XC-23) accepted the one-line tab
  for parity with MultiMeters' and QuickComms' Behavior tab.
- **Why it is no longer a deviation.** Its own re-check trigger, *a second Behavior row arriving*,
  fired at `dcd01cb` (2026-11-02, SG-AT-1): `sim.stepDelay` (**Simulation step delay (seconds)**,
  under a **Simulator** heading) is Behavior's second drawn row. The tab now meets the rule, so
  `tests/test_schema.lua`'s two-visible-control case carries no `EXEMPT` entry and holds Behavior to
  the 2 like every other tab.

## Recorded, but not deviations

The first two entries below cite no rule; the last two cite one and meet it. All four are kept on
this page because an audit or a media sweep would otherwise surface them cold, and the reason
they exist is not obvious from the code.

- **A production test seam: `Helpers.__lastUnitCtx` (`settings/UnitPanel.lua`).**
  `Helpers.RenderUnitPanel` stashes the ctx it just rendered on `NS.Helpers.__lastUnitCtx`.
  **Why, now that the library has its own seams:** `LibKa0s-Options-1.0` does expose `O.__panels()`
  and `O.__panelFor(pageKey)`, so the panel registry is no longer unreachable. What those do not
  answer is *which unit was rendered* — `RenderUnitPanel` is the only renderer that sets `ctx.unit`,
  and a page key alone cannot distinguish the ctx of an Appearance page showing `target` from the
  same page showing `player`. `__lastUnitCtx` hands the harness the live ctx of the last unit render,
  `ctx.unit` and `ctx.activeTab` included, which is what makes the per-unit path (the chrome block's
  picker and mirror controls, the tab strip, the row partition) assertable headlessly instead of only through in-game smoke tests. It is a single dunder-prefixed
  field, written on every render and read by nothing in production — no behavior depends on it.
  Recorded here rather than removed because the coverage it buys is worth more than the purity; if
  the library ever grows a unit-aware panel accessor, this should collapse into it.

- **Non-Blizzard media that is intentionally fixed (no LSM selector).** The bar-appearance media —
  `barTexture`, `bgTexture` (both default `"Blizzard Raid Bar"`), `border` (`"Blizzard Tooltip"`) and
  `font` (`"Friz Quadrata TT"`) — is 100% Blizzard-stock by default and fully user-configurable
  through LSM (`Ka0sMedia_Statusbar`/`Ka0sMedia_Border`/`Ka0sMedia_Font` dropdowns in `settings/Appearance.lua`,
  resolved via `lsm:Fetch` in `core/Data.lua` with Blizzard-stock fallbacks in `core/Constants.lua`).
  Two assets sit outside that model — non-Blizzard *and* deliberately not exposed as a user setting.
  Both are standard-sanctioned; they are recorded here only so a font/texture audit (or a fresh
  `/standards-audit`) re-surfaces them with their justification rather than flagging them:
  - **Debug-console font — JetBrains Mono (OFL), shipped by LibKa0s, not by this addon.** The
    console is `libs/LibKa0s/DebugLog.lua` and renders in whatever face its descriptor's `font`
    names; `core/DebugLogSetup.lua` hands it `C.FONT_MONO`, so the choice of face is still this
    addon's — but the bytes are `libs/LibKa0s/media/fonts/JetBrainsMono-Regular.ttf`, resolved at
    load through `NS.MediaFont` (`core/MediaSetup.lua`) and falling back to `C.FALLBACK_FONT`
    (`Fonts\FRIZQT__.TTF`, a literal in `core/Constants.lua`) when the payload is missing — a
    literal rather than `_G.STANDARD_TEXT_FONT` so the last rung of the ladder cannot itself be nil. `Media.RegisterLSM` registers it with LSM as
    `"JetBrains Mono"` at FILE LOAD (this addon used to register its own copy at init), but the
    console does not read a user font setting. **Why:** a fixed
    monospace face is required for column-aligned debug output (debug-logging-§2). The console's backdrop is
    Blizzard-stock too, but it is no longer the tooltip frame: `WHITE8x8` for both the fill and
    the edge, the edge tinted flat black at `edgeSize = 1`, with a 1px gray highlight synthesized
    just inside it and a gold title, with no line under the title since the LibKa0s v1.85.0 round 4
    re-cut (R4-SEP; it was a gray divider until then). That edge is the **shared Ka0s window edge**,
    not this addon's — it is `LibKa0s-Core-1.0`'s `SKIN` + `ApplySkin` (`libs/LibKa0s/Core.lua`),
    and `core/DebugLogSetup.lua` takes it as-is (it passes neither `skin` nor `applySkin`), so the
    console and the perf panel wear whatever every other Ka0s window wears. The Ka0s WoW Addon
    Standard specifies those values normatively (standalone-windows); the 12px
    `UI-Tooltip-Border` is what the same seam drew before LibKa0s v1.3.0.
  - **About-page logo — `media/logos/absorbtracker.logo.tga`.** `settings/About.lua` draws the
    addon's branding logo via `C.LOGO_PATH`. **Why:** addon branding, not bar appearance; a
    user-swappable logo would be meaningless. Stored under a typed media subfolder per layout-§3.

- **No host window, and so no close-button wrapper (`standalone-windows`).** The section's "wrap
  `MakeCloseButton` exactly once" rule binds the close controls an addon builds on its own windows,
  and this addon builds none: it has no host window, and every window it shows is a library's. The
  debug console and its copy window are `LibKa0s-DebugLog-1.0`'s and `LibKa0s-Widgets-1.0`'s, and
  the perf panel's close control is `LibKa0s-Perf-1.0`'s own arm — the comment on the descriptor in `core/PerfSetup.lua`
  records why the descriptor carries no `decorate` hook. The old `NS.MakeCloseButton` seam came out
  at `f445da8`; the only surviving name is the degraded stub's field in `core/DebugLogSetup.lua`.
  Re-check if the addon ever grows a window of its own.
  The minimize rule (standalone-windows, standard v2.132.0) has nothing to adopt here either: the three bars are HUDs with no title band and the copy window is a copy box, both carved out (Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/M6_MINIMIZE_ROLLOUT.md`, D7), and the debug console carries the library's own mark from LibKa0s v1.133.0 (D9).
  The fold's mode marker (LibKa0s v1.134.0, WidgetsHeader minor 6, `W.Fold`'s `spec.marker`; Ka0sAddonsCommonTasks `docs/2026-12-15-FADE_AND_FOLDED_MARKER/` call C6, item FF-3) has nothing to replace either: this addon calls no `W.Fold` and builds no folded mode word, and the console's fold is the library's. The fade (call C8, FF-2) does reach this addon: the six bars are HUD displays and fade through the library's fader, and the library's windows fade under its owner name.

- **Bootstrap spelling and file headers (`documentation-§9`).** Twenty authored files open
  `local _, NS = ...` (the ten that read the folder name bind `addonName`, see
  [module-map.md → The `NS` bus](./module-map.md#the-ns-bus)), and luacheck keeps that spelling honest. Eight of the twenty carry a self-naming
  header comment: the five `settings/` pages (`About`, `Appearance`, `General`, `Profiles`,
  `UnitPanel`) in the `-- AbsorbTracker: settings/General.lua` form, and `core/CoreSetup.lua`,
  `core/WidgetsSetup.lua` and `modules/Diagnostics.lua` in the `-- core/CoreSetup.lua — …` form. The
  section grandfathers the seven that predate it, so they stay where they are; `core/WidgetsSetup.lua`
  was authored after it and already follows its placement rule (the header sits immediately after the
  bootstrap), as any file authored from here must.

## LibKa0s adoption record

By the owner's standing instruction, a LibKa0s major this addon declines is collated in the
documentation for later review, not filed as an issue. This section records the one place the older
issue store contradicts the code, so an audit reads the code's answer first.

- **`LibKa0s-Widgets-1.0` is adopted, not declined.** `core/WidgetsSetup.lua` binds it
  (`LibStub("LibKa0s-Widgets-1.0", true)`) and is the seam every widget in the addon goes through.
  Issue #26 still reads "LibKa0s-Widgets-1.0: declined — no control in this addon wants it" under
  `state:will-not-do`; that record predates the adoption and is stale (audit 2026-12-08 AT-Info-2,
  carried since 2026-10-07 AT-Info-3). The issue is owed a relabel to `state:done` pointing at
  `core/WidgetsSetup.lua`; no new issue is filed.
