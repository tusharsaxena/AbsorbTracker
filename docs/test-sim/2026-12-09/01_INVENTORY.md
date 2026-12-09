# Test and sim mode re-look 2026-12-09: inventory

`/dev-copilot:wow-test-sim-mode-data`, Phase 1 (research), run on branch `feat/2026-12-09-addon-polish`
at `76343ba`, read-only on addon code. No focus area: the whole addon.

- **Standard:** Ka0s WoW Addon Standard **v2.128.0 (2026-12-08)**, fetched from `master` with `curl`
  (`standards/STANDARDS.md`, then by its Sections list: preview-mode, options-ui, launcher,
  slash-commands, skinning, standalone-windows, frame-layering, compat, clients, client-quirks,
  forever-quirks, events-frames-taint, localization, savedvariables, library-stack, testing,
  automated-tests, documentation, anti-patterns, debug-logging).
- **Library:** LibKa0s **v1.129.0** (root `CLAUDE.md` provenance line). Vendored `libs/LibKa0s/Sim.lua`
  is Sim minor 7 (SimTimeline 3, SimPanelRender 5, SimPanel 12), so the Sim document read is
  `docs/api/Sim/version-7.3.12.5-docs.md` at tag `v1.129.0` of the sibling checkout: *The host
  contract (H1–H10)*, *What the library enforces, and what it only documents*, the descriptor table
  and *Sample characters*.
- **Clients:** `retail+forever` (`scripts/roster_clients.py AbsorbTracker`). TOC `## Interface: 120105, 16001`.
- **Deviations read:** `docs/ARCHITECTURE.md` → `## Documented deviations` has three rows
  (`architecture-§5` skin-picker lock restore, `events-frames-taint-§8` SHOULD half, `localization-§1`
  English-only). The third makes every hardcoded English sim label and refusal line compliant
  (localization-§3, state 2).
- **Previous answers:** no `docs/test-sim/` bundle existed before this one. No
  `docs/automated-tests/<run>/ANALYSIS.md` carries `## Preview and simulation data` (newest run
  `20261104-042117`); the last release tag, `1.12.0-release`, is dated 2026-10-09, before the rule
  commenced (preview-mode, *Kept current at every release*: first release after v2.87.0). Nothing is
  carried forward as Deferred.

## 1.1 What the addon draws

The addon draws three HUD bars (Player, Target, Focus), one per unit, built in `modules/Bar.lua:275-385`
and painted by `modules/Display.lua`. It has no window of its own (`docs/recorded-decisions.md`, *no
host window*). Everything else it shows is library chrome over those bars or a settings or chat surface.

### Surfaces

| ID | Surface | Source |
|---|---|---|
| S-BAR | Each bar: backdrop background, status-bar fill, border frame, centered value text | `modules/Bar.lua:275-357`; painted by `modules/Display.lua:201-307` (appearance) and `:443-500` (live value) |
| S-HANDLE | The unlocked drag handle over each bar: unit label, `?` · gear · X marks, three tooltips | `modules/Bar.lua:113-193` |
| S-SIMSTRIP | The cyan SIM strip per bar, docked `dock = "anchor"` on the handle | `modules/Bar.lua:213-238` |
| S-PANEL | The library's step panel ("Absorb Tracker - SIM"), anchored beside the first shown bar or floating | `modules/Sim.lua:173-181`, `:100-106` |
| S-MASTER | General → Master controls: *Lock frame* (the preview switch, `lockIsPreview`) and *Sim mode* | `settings/General.lua:127-147`, `:209-245` |
| S-BEHAVIOR | General → Behavior → *Simulator* → *Simulation step delay (seconds)* | `settings/General.lua:391-404` |
| S-LAUNCHER | Launcher right-click *Locked* and *Sim mode*; the status tooltip | `core/LauncherSetup.lua:153-170` |
| S-PICKER | The skin picker's eye (unlock mode) and the first-run picker | `core/SkinSetup.lua:212`; `tests/test_skin_picker_preview.lua` |
| S-CHAT | Chat lines: the combat re-lock line, the unlock refusal, `/at debug hold` announce and refusals, sim refusals and stop text, the strip X's line | `core/AbsorbTracker.lua:341-347`; `settings/General.lua:221-229`; `settings/Slash.lua:298-363`; `modules/Sim.lua:87-97`, `:170`; `modules/Bar.lua:60-64` |
| S-DIAG | `/at diagnostics` report (no `sim` section) | `modules/Diagnostics.lua` (no match for `sim`) |

### Options that change rendering (each read by `modules/Display.lua` or `core/Data.lua`)

Per unit (`units.<unit>.*`, `defaults/Profile.lua:14-81`): `barWidth`, `barHeight`, `barTexture` and
`barTextureFromSkin`, `bgTexture`, `border`, `borderSize` and `borderFromSkin`, `barColor`, `bgColor`,
`borderColor`, `fontColor` and their four `…FromSkin` companions, the four `useClassColor…` toggles,
`font`, `fontSize`, `fontFlags`, `fontShadow`, `fontFromSkin`, `fontShadowFromSkin`, `barAlpha`,
`enabled`, `mirror` (Target and Focus). Addon-wide: `enabled`, `visibility` (`always`, `inCombat`,
`outOfCombat`, `never`), `scale` and `alpha` (Master scale and opacity), `locked`, `throttleWindow`,
`sim.stepDelay` (0.5 to 10, step 0.5), and the skin block (`skin.skin`, `skin.font`, `skin.texture`,
`skin.outline`, `skin.ignoreFonts`).

### States walked per surface (S-BAR unless named)

- **Amount:** zero absorb (reads `0`); one typical shield; an absorb at or above the unit's max health
  (a full bar, the fill's overflow); an empty-state view (unlocked with nothing live: the placeholder).
- **Values:** a huge absorb (abbreviated, `1.2M`); a `nil` read; a long text in a narrow bar (the
  minimum bar height and a 16 px border, a wide skin face); a secret absorb and a secret max health.
- **Variety:** every class the class-color toggles paint (13 in the background palette,
  `core/Data.lua:260-274`); an NPC or classless target; a mirrored Target or Focus; Player, Target
  and Focus at once.
- **Time:** a shield draining, refreshed, breaking; a `/at debug hold` expiring.
- **Mode:** locked, unlocked (the preview), the addon stood down (`disabled` or `perf` hold), a sim
  running locked and unlocked, every skin the picker offers (Ka0s Default, Obsidian, Azeroth, Glass,
  High Contrast, WoW Forever and the rest of the Skin major's list).
- **Visibility:** each of the four `visibility` values, locked, with and without a target or focus.
- **Client:** nothing is gated to one client (`docs/smoke-tests.md:30`, "nothing in this addon is absent
  on either client"); what differs per client is only the plausible magnitude of an absorb (a
  vanilla-era Forever shield is hundreds, a Retail one tens or hundreds of thousands).
- **Combat and restriction:** in combat the bars re-lock (`core/AbsorbTracker.lua:349-359`) and unlocking
  is refused (`settings/General.lua:221-229`); `UnitGetTotalAbsorbs` and `UnitHealthMax` arrive secret in
  Retail combat and restricted content (client-quirks-§2), and the forever-quirks catalog records the
  secret-value system live on Forever too (forever-quirks-§2, §3).

### Event-driven features (in the player's words)

| ID | Feature | Handler |
|---|---|---|
| E1 | A shield lands and the bar fills and shows its value | `UNIT_ABSORB_AMOUNT_CHANGED` → coalesced repaint (`modules/Timer.lua`) → `NS.UpdateAbsorbBar` |
| E2 | A shield drains as damage eats it | same |
| E3 | A shield breaks and the bar reads `0` | same |
| E4 | Targeting or focusing someone shows the bar and repaints its class colors | `PLAYER_TARGET_CHANGED`, `PLAYER_FOCUS_CHANGED` → `addon:OnUnitSwap` → `NS.ApplyBarColors` |
| E5 | Entering combat re-locks unlocked bars, says so, and applies the visibility mode | `PLAYER_REGEN_DISABLED` → `addon:OnEnterCombat` (`core/AbsorbTracker.lua:349`) |
| E6 | Leaving combat re-applies visibility and repaints | `PLAYER_REGEN_ENABLED` → `addon:OnLeaveCombat` |
| E7 | A profile switch restyles and repositions the bars | AceDB callbacks → `NS.OnProfileChanged` |

## 1.2 The inventory of test and sim data

Discovery ran both commands the playbook gives. The name pattern lists `modules/Sim.lua` and the
suites; the code grep adds `modules/Display.lua` (the placeholder), `modules/Bar.lua` (the strip),
`settings/Slash.lua` (the value hold that the sim paints through) and `settings/General.lua` (the
`lockIsPreview` declaration).

### A. Test mode

**None, by the preview-mode exception.** Unlocking is the preview and *Lock frame* is its switch, so
there is no Test mode row, no `test` verb and no amber strip (preview-mode, the Exception;
options-ui-§15 `lockIsPreview`). Evidence: `settings/General.lua:56-57`, `:133-139`;
`modules/Display.lua:80-87`; `tests/test_debughold.lua:65` (*the `test` verb is gone*). The unlocked
view is therefore the test mode for every row below and is recorded under B.

### B. The unlock preview

- **Switch:** the `locked` row (`settings/General.lua:209-245`): the Master-controls *Lock frame*
  checkbox, `/at lock` and `/at unlock` (`settings/Slash.lua:106-115`), the launcher's *Locked* entry
  (`core/LauncherSetup.lua:160-161`), and the skin picker's eye (`tests/test_skin_picker_preview.lua:88`).
  Unlocking is refused in combat; combat re-locks (`core/AbsorbTracker.lua:341-347`).
- **What it draws:** every enabled bar, skipping the visibility and unit-exists rungs
  (`modules/Display.lua:362-370`), with a fixed placeholder: fill `PLACEHOLDER_FRACTION = 0.6` against a
  0..1 scale and the text `Absorb` (`modules/Display.lua:66-67`, `:98-110`), drawn through the real
  appearance pass (`:294`), so every appearance option and skin applies. A Target or Focus with no unit
  takes the player's class for a class color (`core/Data.lua:316-330`, options-ui-§17). The drag handle
  shows on each bar (`:280-281`).
- **Determinism:** fully deterministic (constants). Session-only: nothing is stored beyond the
  `locked` setting itself.
- **What re-locking clears:** the placeholder, any `/at debug hold` and a running sim
  (`settings/General.lua:244` `NS.ClearPreview` → `modules/Display.lua:119-131` → `NS.SimStop`).
- **Read path:** `NS.InPreview()` (`modules/Display.lua:85-87`); live repaints stand down while it is
  true (`:472-474`).

### C. The simulator

- **Major:** `LibKa0s-Sim-1.0` (`modules/Sim.lua:153-192`), a library-absent stub at `:193-203`.
- **Seam:** `Lib:NewSeam({}, …)` (`modules/Sim.lua:155`) over an **empty** table: the addon has no
  `NS.Compat` family (compat applicability condition: no version-variant call), the simulation answers
  no client read, and the TOC places `modules/Sim.lua` after the modules (`AbsorbTracker.toc:85-87`), not
  after a compat family, which is correct for an empty seam. `tests/test_sim.lua:53` asserts
  `Unwrapped()` is empty.
- **Descriptor:** `refusal` = `Host.Refusal` (`:87-97`: the disabled or perf line through
  `NS.RefusalLine`, combat, instance, group, every bar disabled); no `gate`; `prepare` = `Host.Prepare`
  (`:110-117`: a 6 h `NS.HoldPreview`, then `NS.ShowSimStrips(true)`, then `ready()`); `play` =
  `Host.Play` (`:120-123`: `NS.PaintHold(step.value)`); `deliver` answers 0 (`:163`); `stepDelay` =
  `Host.DelayAfter` (`:77-81`, the `sim.stepDelay` setting, else the step's `wait`); `stopText.preview`
  (`:170`); `panel` with `title`, `anchorTo` and `onShown` (`:173-181`); no host `verbs`;
  `isStoodDown` (`:164`). Guarded members: none (nothing is sent).
- **The world:** none built; the shield values are painted onto the real bars by `NS.PaintHold`
  (`settings/Slash.lua:315-324`, `:370`), which paints **only bars `NS.ShouldShowBar` answers true for**
  and scales the fill against `math.max(n, 100000)`, not the unit's max health.
- **Drivers:** `/at sim …` (`settings/Slash.lua:126-127`, `:372-374`), the launcher's `toggleSim` and the
  Master-controls *Sim mode* box, both `NS.ToggleSimMode` (`core/LauncherSetup.lua:168`,
  `settings/General.lua:144`), and the panel's own Start.
- **Stop paths:** `/at sim stop`, the panel's Stop, `NS.ClearPreview` (a lock toggle, a stand-down via
  `core/Lifecycle.lua:92`, a second hold, *Reset all settings*); the `OnStop` handler hides the strips,
  clears the hold, puts back the unlocked placeholder and repaints (`modules/Sim.lua:187-192`).
  **Not a stop path:** combat starting while the bars are locked (`core/AbsorbTracker.lua:349-359` only
  re-locks, and a locked bar has nothing to re-lock).

Scenario table (`modules/Sim.lua:28-36`; one `FIGHT` table of `{ seconds, shield }` steps):

| Scenario | Label | Steps (kind `shield`, value) | Clients |
|---|---|---|---|
| `fight` | A full fight: a shield drains, is refreshed, then breaks | 120K, 96K, 71K, 44K, 20K, 200K, 158K, 90K, 31K, 0 (10) | both, no gate |
| `drain` | One shield draining away | 120K, 96K, 71K, 44K, 20K (5) | both, no gate |
| `refresh` | A bigger shield landing, then breaking | 200K, 158K, 90K, 31K, 0 (5) | both, no gate |

Each step fires no event: it paints one value. Step labels are `Shield at <n>k` or `Shield breaks`
(`:52-55`).

### D. One-shot previews and showcases

- **`/at debug hold <value> [secs]`** (`settings/Slash.lua:286-363`): paints any value on every shown bar
  for 0.5 to 60 s, then falls back to live data or the placeholder (`modules/Display.lua:135-157`). It is
  what the sim paints through. Not a test mode (preview-mode, the Exception's last sentence).
- **The skin picker's eye** unlocks the bars, so its preview is B (`tests/test_skin_picker_preview.lua:120-130`).

### E. Sample people

None. The bars show shield values; the handles and strips show the unit labels Player, Target and Focus
(`modules/Bar.lua:114`). No `Sample…` or `Mock…` person literal lives in shipped code, no realm and no
`Name-Realm` pair; `tests/test_sample_names.lua:85` holds that. Preview-mode rule 6 binds from LibKa0s
v1.113.0 (vendored v1.129.0) and is met vacuously.

### F. Suites

| Suite | Cases | What it asserts | Would it go red if the data stopped reaching the renderer? |
|---|---|---|---|
| `tests/test_sim.lua` | 32 | The COMMANDS row; empty seam; three scenarios of numeric shield steps; the step-delay setting; usage and stop lines; a start holds, opens and plays to the end; `NS.PaintHold` argument values; manual step; stop clears the hold; a preview clear or a debug hold ends the sim; unlocked stop puts back the placeholder; the refusals (disabled, perf, combat, instance, group); the Sim mode box and launcher row | **No** for the paint: *the held shield is what the last step painted* (`:116`) records `NS.PaintHold`'s argument, so a `paintHold` that painted no bar (every bar hidden, the case in TS-2) still passes |
| `tests/test_sim_strip.lua` | 10 | Each bar's strip built hidden, docked on its handle, its slot locked and unlocked, width, flip, right-click, shown by a sim and hidden by every stop, re-placed on a move, absent without LibKa0s | Yes, for the strip |
| `tests/test_sim_start_panel.lua` | 7 | The step panel on every start route (bare verb, `start`, the panel's Start and Restart, the box and launcher, a host start); the picker's selected row | Yes |
| `tests/test_display.lua` | 361, 379, 397, 410, 426, 455, 469, 510, 521, 561, 582, 592, 610, 640, 1026 | The unlocked placeholder (fill 0.6 of 1, text), none when locked, live repaints stand down while unlocked, hold expiry falls back to the placeholder, unlocking shows a bar the visibility or a missing unit would hide, combat re-locks, unlocking refused in combat; a `nil` read paints 0 of 1 and a secret absorb reaches the status bar | Yes for the placeholder (asserts the widget's value and text) |
| `tests/test_debughold.lua` | 16 | The hold's parse, range, refusals, paint (status bar values) and expiry | Yes (asserts `statusBar` values, `:165-205`) |
| `tests/test_skin_picker_preview.lua` | 11 | The picker's eye drives the lock through the verbs' handlers; restores the lock on close; refused in combat | Yes for the lock; it does not read the bars |
| `tests/test_sample_names.lua` | 3 | No sample-name literal outside `tests/`, `libs/`, the frozen bundles | Yes |
| `tests/test_visibility.lua` | 367 | Unlocking bypasses visibility | Yes |

Secret values: no case uses the kit's simulator (`Kit.secret`, `Kit.installSecretValue`: no match in
`tests/`). `tests/test_display.lua:1026-1059` hand-rolls a stand-in that traps arithmetic and comparison,
feeds it as the absorb with a **plain** `UnitHealthMax` (100000), and asserts only `SetValue`; it does
not pass a secret max health to `SetMinMaxValues` or check what `AbbreviateNumbers` is handed.

### G. Smoke rows

| ID | Line | Checks | Client | Results |
|---|---|---|---|---|
| BAR-10 | `docs/smoke-tests.md:139` | Unlocked placeholder on every enabled bar, visibility *Never* overridden | Retail | signed off |
| BAR-11 | `:140` | Lock box and verbs are one switch | Retail | signed off |
| BAR-29 | `:158` | Secret reads painted in restricted content | Retail | see row |
| COMBAT-5, COMBAT-6 | `:123-124` | Combat re-locks; unlock refused in combat | Retail | signed off |
| DIAG-16, DIAG-17, DIAG-52 | `:293-294`, `:339` | The value hold, its refusals, its perf refusal | Retail | see rows |
| SKIN-5, SKIN-43, SKIN-46 | `:198`, `:236`, `:239` | Every skin on the unlocked bars; the whole number under every face; the eye is unlock mode | Retail | see rows |
| SIM-1 | `:295` | The sim and its step window, scenarios, stop, refusals | Retail | Passed (owner, 2026-11-02) |
| SIM-2, SIM-3 | `:296-297` | The Sim mode box | Retail | Passed (owner, 2026-11-04) |
| SIM-4 … SIM-8 | `:298-302` | The strip; every start route; the picker row; the docked strip; the refusals | Retail | blank (owed) |
| FOREVER-10, FOREVER-11 | `:381-382` | Launcher entries; the sim | Forever | Passed (owner, 2026-11-08) |

The Index says `SIM-1–7` and `BAR-1–28` (`docs/smoke-tests.md:15`, `:21`) while SIM-8 and BAR-29 exist.
SIM-1 names the panel *Absorb Tracker - Simulation*; the panel's title is *Absorb Tracker - SIM*
(`modules/Sim.lua:174`).

### H. Docs

`README.md:26-31` (the unlocked preview, no separate test mode), `:59-70` (`/at debug hold`, `/at sim`,
the Sim mode box); `docs/scope.md:12`, `:14`; `docs/slash-dispatch.md:11-12`, `:98-108`, `:157-158`,
`:181-182`; `docs/debug.md:22`, `:41-45`, `:205` (`[Sim]` tag); `docs/testing.md` suite rows.

## 1.4 The client split

`retail+forever`. Nothing is gated per client: no `ForClient`, `IsRetail` or `IsForever` branch in the
preview or the sim, and the three scenarios are listed on both. The suite passes under both kit profiles
(below), and FOREVER-11 signed off the sim on a live Forever client.

- **What exists on each client:** every feature on both. No `n/a` column.
- **What differs:** no identity shape (no named person); no currencies, warband bank or per-client
  labels. **The magnitude does:** the scenarios paint 20K to 200K on both clients. On Forever, whose game
  data is vanilla-era (forever-quirks-§2), a real shield is far smaller, so the sim's numbers are
  implausible there (TS-3).
- **Currency of game content:** the sim and the preview name no item, spell, encounter, instance,
  currency or affix id. Nothing to check against seed data or wago.tools DB2; currency passes vacuously.

## 1.5 Secret values and combat

- **Which values arrive secret:** `UnitGetTotalAbsorbs(unit)` and `UnitHealthMax(unit)` in Retail combat
  and restricted content (client-quirks-§2; forever-quirks-§3 records the system live on Forever).
  Receiver: `NS.UpdateAbsorbBar` (`modules/Display.lua:478-488`), which compares only with `nil` and hands
  both to `SetMinMaxValues`, `SetValue` and `AbbreviateNumbers`; the debug trace guards with
  `NS.IsConcatSafe` (`core/AbsorbTracker.lua`).
- **Headless coverage with secrets:** `tests/test_display.lua:1013-1024` pins the source against a truth
  test; `:1026` feeds a hand-rolled stand-in for the absorb only (plain max health). `tests/test_diagnostics.lua`
  and `tests/test_debugcoverage.lua:131-181` use hand-rolled stand-ins for the readout and the log edge.
  No case uses `Kit.secret`; none feeds a secret max health.
- **The combat transition:** the unlock preview ending on combat is covered (`tests/test_display.lua:610`,
  COMBAT-5). A sim refusing to start in combat is covered (`tests/test_sim.lua:220`, SIM-8). **A sim
  already running when combat starts is not stopped while the bars are locked:** a headless probe
  (scratch runner, not committed) started `fight` with `locked = true`, set `UnitAffectingCombat` true and
  called `addon:OnEnterCombat()`; the session stayed active and the 6 h hold stayed armed, so live
  repaints stay held and the bars show the made-up shield through a real fight (TS-1). With the bars
  unlocked the re-lock clears it. No scenario plays a simulated combat edge: there is no Compat seam for
  `PlayerInCombat` to answer through.
- **Restriction model:** none (no chat send, no restricted send).

## 1.7 Baseline

Run from the repo root on 2026-12-09, output to the session scratchpad:

| Gate | Result |
|---|---|
| `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` | 0 warnings / 0 errors in 93 files |
| `~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` | 1172 passed, 0 failed, 1 skipped, 1173 total |
| `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` | 1172 passed, 0 failed, 1 skipped, 1173 total |

Green on both clients; Phase 2 is not blocked by the baseline.

Two headless probes informed TS-1 and TS-2. Each was a copy of `tests/run.lua`'s setup in the scratchpad
with one scratch case, run through the bounded runner. Neither is in the repo:

- With `visibility` at `inCombat` or `never` and the bars locked, `sim start fight` then one step left
  every bar hidden (`IsShown() == false`) while the session ran. With `always` and no target, only the
  Player bar showed.
- `locked = true`, a running `fight`, then `OnEnterCombat()` with `UnitAffectingCombat` true: the session
  was still active and the hold still armed. With `locked = false` both were cleared.
