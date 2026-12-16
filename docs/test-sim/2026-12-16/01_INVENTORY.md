# Test and sim mode re-look 2026-12-16: inventory

`/dev-copilot:wow-test-sim-mode-data` (dev-copilot 2.31.2), Phase 1 (research), run on branch
`feat/2026-12-16-pre-release` at `5136636`, read-only on addon code.

**Why now.** The owner asked, before the next release: "update test/sim mode data (we'll be releasing
changes soon) for all addons that support it". The release carries everything on `master` since the
tag `2.0.0-release` (2026-12-13). This re-look lists what that span adds a player can see, checks the
test and sim data against it, and proposes only what the two earlier bundles have not already closed.

- **Standard:** Ka0s WoW Addon Standard **v2.134.0 (2026-12-16)**, fetched from `master` with `curl`
  into the session scratchpad: `standards/STANDARDS.md`, then by its Sections list preview-mode,
  options-ui, launcher, slash-commands, skinning, standalone-windows, frame-layering, compat, clients,
  client-quirks, forever-quirks, events-frames-taint, localization, savedvariables, library-stack,
  testing, automated-tests, documentation and anti-patterns.
- **Library:** LibKa0s **v1.135.0** (root `CLAUDE.md` provenance line). Vendored Sim minor 9,
  SimTimeline 3, SimPanelRender 8, SimPanel 13. The Sim document read is
  `docs/api/Sim/version-9.3.13.8-docs.md` at tag `v1.135.0` of the sibling checkout: *The host contract
  (H1–H10)*, *What the library enforces, and what it only documents*, the descriptor table and
  *Sample characters*. Its newest change is *the step panel fades* (SimPanelRender 8, LK-FADE): the
  panel shows and hides through the fader under the descriptor's `name`, which is this addon's folder
  name, so the panel follows General > Window.
- **Clients:** `retail+forever` (`scripts/roster_clients.py AbsorbTracker`).
- **Deviations read:** `docs/ARCHITECTURE.md` → `## Documented deviations`. The `localization-§1`
  English-only row still makes the hardcoded English sim labels, refusal lines and placeholder text
  compliant. No row touches the fade or the simulator's lock behavior.
- **Previous answers:**
  - `docs/test-sim/2026-12-09/`: all seven rows landed; nothing deferred.
  - `docs/test-sim/2026-12-14/`: all nine rows (TS-1 to TS-9) landed (`6251a2f` to `dab6f7f`, merged
    `1b56908`); nothing deferred. Its side finding SF-A (Text position *Above the bar* under the
    handle or the strip) was put to the owner as SIM-15, now marked `pass (owner-marked 2026-12-16)`.
    Its SF-B (the stand-down stops the session with the reason `"preview"`) is still present at
    `modules/Sim.lua:247` and is carried below.
  - `docs/automated-tests/20261210-233328/ANALYSIS.md` → `## Preview and simulation data`: the 2.0.0
    answer, **Refreshed**. Nothing deferred.

## What the release adds (git log 2.0.0-release..HEAD)

| Commit(s) | Player-visible change | Test/sim status before this re-look |
|---|---|---|
| `84f6d30`, `65f3f7b` (AT-8) | Player, Target and Focus heal-absorb bars | Closed by the 2026-12-14 bundle (TS-1 to TS-5, TS-9) |
| `a83a83f` (AT-6) | Attach a bar to another frame | Closed: drawn by the unlock preview and the sim; SIM-15 |
| `361dddc`, `2ef5565`, `6b31eba`, `9d782a1` (AT-9, AT-3, AT-4, AT-2) | Per-bar Frame strata, Border offset, Fill direction, Text position and offsets | Closed: the appearance pass paints the placeholder; SIM-15 |
| `8371a85` (AT-15) | Per-bar Bar maximum | Closed: the sim and the hold paint each bar's share; SIM-12 |
| `281391f`, `5031d81` (RV133-AT, AT-M6REV) | The debug console's minimize mark | Not test or sim data (a library window) |
| `8f81dd8` … `dab6f7f` (TS-0 … TS-9) | The `healabsorb` scenario, its refusal, per-kind strips and placeholder | The previous re-look itself |
| `b64f7b5`, `88eb84e`, `d59bc06` (FF-1, FF-2, FF-REV) | **The fade:** General > **Window** (*Fade windows and displays*, *Fade-in duration (s)*, *Fade-out duration (s)*); the six bars fade in and out on every show and hide; the library's console, copy window, perf panel and sim step panel fade | **New since the last re-look: the subject of this bundle** |
| `b9da496` (R8B-RV1) | LibKa0s v1.135.0: grips hidden on locked windows | No addon window of its own resizes; nothing for test or sim |
| `5004d18`, `5136636` (R9-SMOKE) | Smoke rows marked passed | Records only |

The 2.0.0-release..HEAD diff of `core/`, `modules/`, `settings/`, `defaults/` and `locales/` was
read whole. Every change outside the fade is one the 2026-12-14 bundle already mapped, and its rows
were re-checked against today's code (see `02_COVERAGE.md`, *The 2026-12-14 rows today*).

## 1.1 What the addon draws (whole addon, focus on the fade)

Six HUD bars (`core/Units.lua:20`): Player, Target and Focus (absorb), and Player, Target and Focus
heal absorb (off by default). There is no window of the addon's own. The library draws the debug
console, its copy window, the perf panel and the sim step panel. The surfaces, options and states of
the bars and the sim are unchanged from the 2026-12-14 inventory except for the fade, listed here.

### Surfaces the fade touches

| ID | Surface | Source |
|---|---|---|
| S-FADE | Each bar, as one unit, fading in on every show and out on every hide, through the fader attached at `NS.CreateBar` with the bar's opacity as its resting alpha | `modules/Bar.lua:484-490`; `modules/Display.lua:500` (`NS.Widgets.FadeSetShown`); `modules/Display.lua:54-58` (`NS.ApplyBarAlpha`) |
| S-STRIP | The cyan sim strip, a child of the bar, shown and hidden by `NS.ShowSimStrips` with plain `SetShown` (C8: parts of a display do not fade) | `modules/Bar.lua:243-252` |
| S-PANEL | The sim step panel, docking beside the first bar `Host.PanelAnchor` finds by raw `bar:IsShown()` | `modules/Sim.lua:188-194`; the library's SimPanelRender 8 |
| S-WINTAB | General > Window, the three composed rows | `settings/General.lua:435-449`; `defaults/Profile.lua:158-161` |

### Options that change rendering (the fade)

- `general.fade` (on or off), `general.fadeIn` and `general.fadeOut` (0 to 1 s in 0.05 steps, 0 = at
  once). Profile-scoped, read by the library at every show and hide through the getter
  `modules/Display.lua:46-48` registers.
- Each bar's `barAlpha` and the addon-wide Master opacity, through `NS.GetBarAlpha`, now the fader's
  resting alpha as well as the paint's.

### States walked (the fade)

- **Mode:** a bar shown or hidden by unlocking and re-locking (the preview), by a sim's start and stop
  (`Host.Prepare` sets `Host.showing` and publishes VISIBILITY, `modules/Sim.lua:204-216`; the stop
  clears it, `:308-316`), by combat starting mid-sim (SIM-9), by an enable, a target change or a
  visibility rule (live).
- **Time:** fading in, at rest, fading out, a fade reversed by a show during its fade-out, the fade
  off or at 0 s.
- **Values:** the bar's opacity at 0 % to 100 % as the resting alpha; a paint landing mid-fade (live,
  the placeholder and a sim step).
- **Lock during a session:** unlocking or re-locking while a sim runs. The lock row's `onChange`
  (`settings/General.lua:263`) calls `NS.ClearPreview`, which calls `NS.SimStop`
  (`modules/Display.lua:152`), which stops a running session with the reason `"preview"`
  (`modules/Sim.lua:244-249`). Probed headless in the scratchpad (not committed): a locked session
  reads `IsActive() == false` after `NS.SetByPath("locked", false)`, and an unlocked one after
  `NS.SetByPath("locked", true)`.
- **Client:** the fader is the library's on both clients; nothing in the fade is gated per client.
- **Combat:** bars are not secure frames, so they fade in combat; the library finishes every
  fade-out under way when combat starts, and a fade-out begun after it runs normally.

### Event-driven features (the fade)

| ID | Feature | Handler |
|---|---|---|
| E12 | A bar fades in when the ladder starts showing it and out when it stops | VISIBILITY → `NS.ApplyVisibility` → `FadeSetShown` (`modules/Display.lua:500`) |
| E13 | A paint during a fade leaves the ramp alone | `NS.ApplyBarAlpha` (`modules/Display.lua:54-58`) at the three paint sites; the sim's `paintHold` sets no alpha (`settings/Slash.lua:329-341`) |

## 1.2 The inventory of test and sim data

Discovery ran both of the playbook's commands. Since the 2026-12-14 bundle they list no new data
file and no new builder: the fade added no sample data, only a route every show and hide now takes.

### A. Test mode

None, by preview-mode's *Exception*: unlocking is the preview and *Lock frame* its switch
(`settings/General.lua`; `modules/Display.lua:436-438`). No state words (anti-pattern #80).

### B. The unlock preview

Unchanged in what it draws (six bars, a per-kind placeholder at 0.6, the appearance pass's layout
options). What the fade changed: a bar the ladder hid (a Target bar with no target, or every bar
under *Only in combat*) now **fades in** when unlocking shows it, and **fades out** when re-locking
hides it, because both run through `NS.UpdateBarAppearance` → `NS.ApplyVisibility`. The placeholder's
alpha goes through `NS.ApplyBarAlpha` (`modules/Display.lua:133`), so a placeholder painted during
the fade-in leaves the ramp alone. The unlocked view is exempt from the marker rule (preview-mode,
*A test mode MUST say so on the display*, the Exception's carve-out), so a placeholder fading out
unmarked is compliant.

### C. The simulator

Major, seam, descriptor, refusals and the four scenarios are as the 2026-12-14 inventory lists them
(`fight`, `drain`, `refresh`, `healabsorb`; both clients; no gate). What the fade changed:

- **Start.** `Host.Prepare` (`modules/Sim.lua:204-216`) sets `Host.showing`, publishes VISIBILITY
  (bars the ladder hid **fade in**), then `NS.ShowSimStrips(true)` shows each bar's cyan strip at
  once. The strip is the bar's child, so it rides the bar's fade-in.
- **Stop.** `NS.Sim:OnStop` (`modules/Sim.lua:308-316`) clears `Host.showing`, calls
  `NS.ShowSimStrips(false)` (every strip hides **at once**), clears the hold, then publishes
  VISIBILITY (a bar the sim alone showed **starts its fade-out**) and REPAINT. `NS.UpdateAbsorbBar`
  returns early for a bar the ladder now hides (`modules/Display.lua:528-530`), so that bar keeps the
  sim's last painted value through its fade-out **with no strip**. Probed headless in the
  scratchpad, fader in `live` mode: after `/at sim stop` the Target bar answers `FadeShown == false`,
  raw `IsShown == true`, `IsFading == "out"`, and its strip `IsShown == false`.
- **The step panel** fades (the library's, FADE-8) and docks by `Host.PanelAnchor`, which reads raw
  `bar:IsShown()` (`modules/Sim.lua:191`); FF-2 recorded this as not done.
- **Lock toggles stop the session** (1.1 above).

### D. One-shot previews and showcases

`/at debug hold <value> [secs]` is unchanged; it paints through `paintHold`, which sets no alpha. The
skin picker's eye unlocks (B). The frame picker is a settings tool.

### E. Sample people

None. Rule 6 is met vacuously; `tests/test_sample_names.lua` guards the frame-picker strings.

### F. Suites (fade and sim)

| Suite | Cases | Would it go red if a mode's show stopped reaching the fader? |
|---|---|---|
| `tests/test_fade.lua` (8 cases) | `:65` Window tab; `:101` defaults; `:111` the getter; `:125` console; `:154` fade-in keeps its ramp through a repaint; `:175` fade-out hides at the end; `:190` reversal; `:206` fade off or 0 s; `:225` resting alpha | **Only for the enable route.** `withBar` holds the bars locked (`:28-40`); no case unlocks, starts a sim or stops one, so a bare `Show` added on either mode's path would pass |
| `tests/test_sim.lua` (40 cases) | `:196` stop while unlocked repaints the placeholder; `:505` combat stops the session; `:542` a locked sim shows every enabled bar | Kit revision 76 runs every fade instantly, so these read end states only. **No case reads the strip during a stop's fade-out, and none toggles the lock during a session** |
| `tests/test_sim_strip.lua` | strip built, docked, shown and hidden per bar; per-kind words | Presence only, at once |

### G. Smoke rows (fade and sim)

| ID | Checks | Client | Result |
|---|---|---|---|
| FADE-1 … FADE-9 | The Window tab, live fades, reversal, 0 s and off, a repaint mid-fade, the library windows (FADE-8 includes the step window), combat and profiles | Retail | pass (owner-marked 2026-12-16) |
| FADE-10 | FADE-1, 2, 4, 6 on Forever | Forever | pass (owner-marked 2026-12-16) |
| SIM-1 … SIM-14 | The sim, its strip, refusals, combat stop, every enabled bar, the Bar maximum, `healabsorb` | both (as worded) | pass |
| SIM-15 | The sim over the layout options; its step says "Then `/at unlock` (the sim keeps running)" | both | pass (owner-marked 2026-12-16), **but see side finding SF-C** |

No row unlocks or re-locks with the fade in mind, watches the sim's bars fade in at start or out at
stop, or toggles the lock during a session as its own check.

### H. Docs

- `README.md:91-94` (the fade), `:104-115` (the sim; says nothing about the lock during a session).
- `docs/scope.md:15` (the simulator's spec; names no behavior for unlocking or re-locking during a
  session, which preview-mode asks a host's spec to state when it refuses while unlocked).
- `docs/smoke-tests.md` FADE theme (`:268-283`), SIM theme (`:336-350`).

## 1.4 The client split

The addon is `retail+forever`; the fade is the library's on both, and nothing in the focus is gated
per client. FADE-10 is the Forever pass. Currency of game content stays vacuous: the preview and the
sim name no item, spell, encounter, instance or currency id.

## 1.5 Secret values and combat

- The fade reads only settings (`NS.GetBarAlpha`) and the fader's own state; it adds no client read,
  so no new secret-value path. The heal-absorb and absorb reads stay pinned on `T.secret`
  (`tests/test_display.lua`).
- Combat: a running sim stops when combat starts (SIM-9). The stop's fade-out of the bars the sim
  alone showed begins after combat started, so it runs its full duration, in combat, with no strip
  (C above). Bars are not secure frames, so no taint path changes.
- Restriction model: none (the addon sends nothing).

## 1.7 Baseline

The gate ran from the repo root on 2026-12-16 at `5136636`, with output to the session scratchpad:

| Gate | Result |
|---|---|
| `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` | 0 warnings / 0 errors in 101 files |
| `~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` | 1272 passed, 0 failed, 1 skipped, 1273 total |
| `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` | 1272 passed, 0 failed, 1 skipped, 1273 total |

Green on both clients, so it does not block Phase 2.
