# Test and sim mode re-look 2026-12-14: inventory

`/dev-copilot:wow-test-sim-mode-data` (dev-copilot 2.30.0), Phase 1 (research), run on branch
`feat/2026-12-14-test-sim` at `5e83bb8`, read-only on addon code.

**Focus area:** the features the 2026-12-13 issue batch added (merged 2026-12-14, `5e83bb8`):

- the Player, Target and Focus heal-absorb bars (AT-8, `84f6d30`, `65f3f7b`);
- attaching a bar to another frame (AT-6, `a83a83f`);
- each bar's Frame strata (AT-9, `361dddc`), Border offset (AT-3, `2ef5565`), Fill direction (AT-4,
  `6b31eba`), Text position and offsets (AT-2, `9d782a1`) and Bar maximum (AT-15, `8371a85`);
- the minimize rollout (RV133-AT, `281391f`).

The standards check and the inventory below still cover the whole addon's preview and sim surfaces,
because a gap's fix lands in shared data (`modules/Sim.lua`, `settings/Slash.lua`'s paint, the
placeholder). The rows of the matrix are narrowed to the focus features.

- **Standard:** Ka0s WoW Addon Standard **v2.132.0 (2026-12-14)**, fetched from `master` with `curl`
  into the session scratchpad: `standards/STANDARDS.md`, then by its Sections list preview-mode,
  options-ui, launcher, slash-commands, skinning, standalone-windows, frame-layering, compat, clients,
  client-quirks, forever-quirks, events-frames-taint, localization, savedvariables, library-stack,
  testing, automated-tests, documentation and anti-patterns.
- **Library:** LibKa0s **v1.133.0** (root `CLAUDE.md` provenance line). Vendored `libs/LibKa0s/Sim.lua`
  is Sim minor 9, with SimTimeline 3, SimPanelRender 7 and SimPanel 13. The Sim document read is
  `docs/api/Sim/version-9.3.13.7-docs.md` at tag `v1.133.0` of the sibling checkout. The parts used
  were *The host contract (H1–H10)*, *What the library enforces, and what it only documents*, the
  descriptor table and *Sample characters*.
- **Clients:** `retail+forever` (`scripts/roster_clients.py AbsorbTracker`).
- **Deviations read:** `docs/ARCHITECTURE.md` → `## Documented deviations`. The `localization-§1`
  English-only row makes hardcoded English sim labels, refusal lines and the placeholder text
  compliant. Its list of routed keys names each key `enUS.lua` carries, so a new routed key (TS-4)
  owes that row a line.
- **Previous answers:**
  - `docs/test-sim/2026-12-09/` is the last deep re-look. All seven of its fix rows landed, and its
    TS-8 (does the sim refusal bind an unlocked `lockIsPreview` view?) was answered upstream by
    standard v2.129.0. Under preview-mode's *Exception*, an unlocked display is not refused.
    `modules/Sim.lua:111-116` already cites that answer.
  - `docs/automated-tests/20261210-233328/ANALYSIS.md` → `## Preview and simulation data` answered
    **Refreshed** for the 2.0.0 release, citing the 2026-12-09 commits.
  - Nothing was recorded as Deferred, so nothing carries forward. Two side findings of that bundle,
    SF-1 and SF-2, live in the CommonTasks 2026-12-09 side-findings file. SF-2 is still present at
    `modules/Sim.lua:181`, and is carried as a side finding below.

## 1.1 What the addon draws (the focus rows)

The addon draws **six** HUD bars since AT-8 (`core/Units.lua:20`): Player, Target and Focus (absorb),
and Player, Target and Focus heal absorb. The heal-absorb bars are off by default (`defaults/Profile.lua`,
`unit(false, …)`), keyed `playerheal`, `targetheal` and `focusheal`. They read `UnitGetTotalHealAbsorbs`
on the same three client units (`core/Units.lua:28-37`, `:143-150`), and their red-purple fill keeps
off the skin (`core/Units.lua:55`). They stack below the Player bar. There is still no window. The
only window the addon reaches is the library's debug console.

### Surfaces touched by the focus features

| ID | Surface | Source |
|---|---|---|
| S-HBAR | Each heal-absorb bar: the same frame as an absorb bar (fill, border, value text, drag handle, sim strip), painted from `UnitGetTotalHealAbsorbs` | `core/Units.lua:16-55`, `:143-150`; `modules/Display.lua:528-541` |
| S-ATTACH | A bar anchored to another frame by its stored global name, else on the screen at its stored offsets; the library's frame picker on the settings row | `modules/Attach.lua:1-30`, `:95-115`, `:230-282` |
| S-LAYOUT | Per-bar Frame strata, Border offset, Fill direction, Text position and offsets, all set by the appearance pass | `modules/Display.lua:236-306`; `modules/Bar.lua:252-336` |
| S-MAX | Per-bar Bar maximum (health, custom, percent), the scale every paint draws against | `core/Data.lua:486-547`; `modules/Display.lua:535-541`; `settings/Slash.lua:317-341`; `modules/Sim.lua:160-170` |
| S-MIN | The debug console's minimize mark, which folds the console to its title bar | the library's `DebugLogWindow` minor 6; `docs/smoke-tests.md:369` (DIAG-58) |

### Options that change rendering (focus)

These keys are per bar (`units.<unit>.*`) and are mirrored and copied with the look
(`core/Units.lua:72-81`):

- `strata` (Background, Low, Medium, High);
- `borderOffset` (-10 to 20 px);
- `fillDirection` (LTR, RTL);
- `textPosition` (Inside left, center and right; Above; Below; Outside left and right; Hidden);
- `textOffsetX` and `textOffsetY`;
- `barMaxMode` (health, custom, percent), `barMaxValue` and `barMaxPercent`.

Two keys are per bar and never mirrored: `enabled` (the heal-absorb bars ship off) and
`position.relativeTo` (the Attach to frame name).

### States walked (focus rows)

- **Amount (heal absorb):** none (reads `0`); one typical heal absorb; a stack growing; one at or
  past max health (a full bar); cleared.
- **Values:** a secret heal absorb and a secret max health (Retail combat and restricted content,
  client-quirks-§2; live on Forever too, forever-quirks); a `nil` read where the client lacks
  `UnitGetTotalHealAbsorbs` (`core/Units.lua:146`).
- **Variety:** the six bars at once; a heal-absorb bar linked to Player heal absorb; a heal-absorb bar
  on its own red-purple against a skinned absorb bar.
- **Mode:** locked, unlocked (the preview), a sim running locked and unlocked, the heal-absorb bars off
  (the default) or on.
- **Layout:** each strata, an outward and an inward border offset, RTL, each text position, an
  attached bar whose frame exists, is late or is gone, each Bar maximum mode.
- **Client:** nothing in the focus is gated to one client. `UnitGetTotalHealAbsorbs` and
  `UNIT_HEAL_ABSORB_AMOUNT_CHANGED` are read on both clients (FOREVER-16). The percent fallback under
  a secret max health is Retail-shaped (LOOK-36).
- **Combat and restriction:**
  - An attach or detach is refused in combat, and a Refresh that finds work in combat defers to
    PLAYER_REGEN_ENABLED (`modules/Attach.lua:23-27`).
  - A restricted frame's rect may answer secrets, so `OffsetsTo` keeps the stored offsets
    (`modules/Attach.lua:131-171`).
  - The percent Bar maximum falls back to max health while it reads secret (`core/Data.lua:533-547`).

### Event-driven features (focus)

| ID | Feature | Handler |
|---|---|---|
| E8 | A heal absorb lands, stacks, is healed through and clears, and the heal-absorb bar fills, drains and reads `0` | `UNIT_HEAL_ABSORB_AMOUNT_CHANGED` on the bar's token (`core/Units.lua:40-43`) → the coalesced repaint → `NS.UpdateAbsorbBar` |
| E9 | The attach target appears later (a late-loading unit frame) and the bar moves onto it | `ADDON_LOADED`, `PLAYER_ENTERING_WORLD` → `NS.Attach.Refresh` (`modules/Attach.lua:264`) |
| E10 | Leaving combat runs a deferred attach Refresh | `PLAYER_REGEN_ENABLED` → `NS.Attach.LeaveCombat` (`modules/Attach.lua:282`) |
| E11 | A max-health change repaints a bar on Max health or a share of it, and not one on a Custom maximum | `UNIT_MAXHEALTH` → repaint (`tests/test_bar_max.lua:192`) |

## 1.2 The inventory of test and sim data

Discovery ran both of the playbook's commands. Since the 2026-12-09 bundle they list no new data file.
The batch added data paths inside existing files:

- `modules/Sim.lua:58-68`, `:160-170`: AT-15's per-bar maximum in the sim.
- `settings/Slash.lua:317-341`: AT-15's hold scale.
- `modules/Display.lua:104-105`: AT-4's direction on the placeholder.
- `tests/test_sample_names.lua`: 58 new lines, guarding the frame-picker strings.

### A. Test mode

There is none, by preview-mode's *Exception*: unlocking is the preview, and *Lock frame* is its switch
(`settings/General.lua`; `modules/Display.lua:85-87`). Nothing in the batch changes this. There are no
state words, and preview-mode forbids the lock verbs a state argument under the Exception (anti-pattern
#80).

### B. The unlock preview

The switch, the ladder bypass and the clear-on-relock are unchanged from the 2026-12-09 inventory. What
the batch changed:

- **Six bars.** Every *enabled* bar shows its placeholder, heal-absorb ones included. A heal-absorb bar
  draws in its own red-purple and its handle reads *Player heal absorb* (and so on,
  `core/Units.lua:21-24`).
- **The placeholder text is one constant for every kind:** `PLACEHOLDER_TEXT = "Absorb"`
  (`modules/Display.lua:67`, `:110`). An unlocked heal-absorb bar therefore reads *Absorb* (TS-5).
- **The placeholder honors the new layout options.** The appearance pass sets each of them before it
  paints (`modules/Display.lua:236-306`): strata, border offset, fill direction (also set on the
  placeholder itself, `:104-105`) and text position. An attached bar draws at its frame, because the
  position pass is the one live uses.
- **The placeholder ignores the Bar maximum, by design.** It is 0.6 of a 0..1 scale
  (`modules/Display.lua:62-66`), so every mode reads three-fifths full.

### C. The simulator

- **Major and seam:** `LibKa0s-Sim-1.0` Sim minor 9, with an empty seam (`modules/Sim.lua:205-210`). The
  one client read is `UnitHealthMax("player")` at prepare (`:140-142`). That is unchanged.
- **Descriptor:** as in the 2026-12-09 inventory, plus:
  - `stopText.combat` (`:224`, TS-1 of 2026-12-09);
  - the step label's share-of word, `Host.ShareOf()` (`:58-68`), which reads **the Player bar's** Bar
    maximum mode only.
- **Paint (AT-15):** `Host.Play` (`:163-170`) hands `NS.PaintHold` a function of the unit. On each
  shown bar it answers `step.fraction × NS.ResolveBarMax(unit, health)`. **The function ignores the
  bar's kind.** `NS.PaintHold` walks all six bars of `NS.Units.LIST` (`settings/Slash.lua:329-341`), so
  every shown heal-absorb bar paints the *shield* fraction of the step (TS-1). BAR-32
  (`docs/smoke-tests.md:162`) records that as the intended behavior: "every enabled bar, heal-absorb ones
  included, plays the shield steps".
- **The world shows its bars:** `NS.SimShowsBars` (`:175`) passes the visibility and unit-exists rungs,
  below the per-unit `enabled` rung (`modules/Display.lua:406-416`). A heal-absorb bar that is off stays
  hidden under the sim (`tests/test_sim.lua:566-573`), so on a default profile no scenario shows a
  heal-absorb bar at all.
- **The refusal** (`:117-127`): stood down, combat, instance, group, every bar off. It has no
  per-scenario prerequisite. The descriptor's `refusal(opts)` receives the scenario, and H5 allows a
  per-scenario prerequisite.
- **The strip text:** one string for every bar, `L["SIM: a simulated shield, not live data."]`
  (`modules/Bar.lua:228`), heal-absorb bars included (TS-4).

Scenario table (`modules/Sim.lua:35-48`; one `FIGHT` table of `{ seconds, fraction }`):

| Scenario | Label | Steps (fractions of each bar's maximum) | What a heal-absorb bar draws | Clients |
|---|---|---|---|---|
| `fight` | A full fight: a shield drains, is refreshed, then breaks | 0.6, 0.48, 0.36, 0.22, 0.1, 1.25, 0.8, 0.45, 0.15, 0 (10) | the same shield fractions | both, no gate |
| `drain` | One shield draining away | 0.6, 0.48, 0.36, 0.22, 0.1 (5) | the same | both |
| `refresh` | A bigger shield landing, then breaking | 1.25, 0.8, 0.45, 0.15, 0 (5) | the same | both |

**No scenario plays a heal absorb** (E8). Each step is labeled *Shield at N% of your health* (or *…of
the bar's maximum*), or *Shield breaks* (`:60-63`, `:81-82`).

### D. One-shot previews and showcases

- **`/at debug hold <value> [secs]`** (`settings/Slash.lua:288-380`) paints the one value on every shown
  bar, heal-absorb ones included. It paints against `holdScale` (`:321-324`): the 100K floor on Max
  health, else the bar's own Custom maximum or Share of max health (AT-15). It is kind-agnostic by
  design: a diagnostic for eyeballing text, which preview-mode says is not a test mode.
- **The skin picker's eye** unlocks the bars, so its preview is B.
- **The frame picker** (`modules/Attach.lua:230`, the library's `FramePick`) outlines frames under the
  cursor. It is a settings tool, not a preview of data.

### E. Sample people

There are none. The frame picker's strings are guarded by `tests/test_sample_names.lua` (the batch
added 58 lines). Preview-mode's rule 6 is met vacuously.

### F. Suites (focus)

| Suite | Focus cases | Would it go red if the data stopped reaching the renderer? |
|---|---|---|
| `tests/test_sim.lua` (36 cases) | `:560-573` locked sim shows every **enabled** bar and a heal-absorb bar off stays hidden; `:604` each step's fill against max health; `:641` labels name a share | Yes for the fill. **No case checks what a heal-absorb bar draws under the sim.** `:569` only checks that the text is not `"Absorb"`, which the shield value also satisfies |
| `tests/test_bar_max.lua` | `:214` hold against a chosen maximum; `:234` the sim's steps as each bar's share of its own maximum | Yes (reads `SetMinMaxValues` and `SetValue`). Absorb bars only |
| `tests/test_display.lua` | `:1003` paint order across six bars; `:1008` a heal-absorb bar paints `UnitGetTotalHealAbsorbs` (plain numbers); `:1053`, `:1095` secret absorb and secret max health (the second on `T.secret`) | Yes. **No secret heal-absorb case** |
| `tests/test_fill_direction.lua` | `:70` appearance pass, `:83` the placeholder reverses | Yes |
| `tests/test_text_position.lua` | `:106-204` every position and the appearance pass | Yes. Nothing on the text against the handle or the sim strip |
| `tests/test_border_offset.lua` | `:117` the handle measures an outward border | Yes |
| `tests/test_layers.lua` | `:217-237` strata on the appearance pass and through the link | Yes |
| `tests/test_attach.lua` | `:110-292` attach, late frame, unreadable rect, combat deferral, reset, picker | Yes. No case under unlock or sim (none needed: position is mode-independent) |
| `tests/test_sim_strip.lua` | iterates `NS.Units.LIST` (six bars): built, docked, shown and hidden | Yes for presence. Nothing on the strip's words per kind |
| `tests/test_diagnostics.lua` | `:132` heal-absorb readout `heal absorb=` | Yes |

### G. Smoke rows (focus)

Every batch row's Results are blank: they are owed from the 2026-12-13 run.

| ID | Line | Checks | Client |
|---|---|---|---|
| BAR-30 | `docs/smoke-tests.md:160` | Heal-absorb bars ship off; the Unit picker lists six | Retail and Forever |
| BAR-31 | `:161` | A heal-absorb bar tracks the heal absorb, not the shield (live) | Retail |
| BAR-32 | `:162` | Link and copy; and **"every enabled bar, heal-absorb ones included, plays the shield steps"** under `/at sim` | Retail |
| LOOK-26 … LOOK-36 | `:193-203` | Strata, border offset, fill direction, text position, Bar maximum (several on the unlocked placeholder) | Retail and Forever; LOOK-36 Retail only |
| LOOK-37 … LOOK-40 | `:204-207` | Attach: picker, typed names and late frames, restricted frames (Retail only), resets | Retail and Forever |
| SIM-12 | `:326` | The sim and the value hold follow the Bar maximum | Retail |
| FOREVER-16 | `:413` | `UNIT_HEAL_ABSORB_AMOUNT_CHANGED` fires on Forever | Forever |
| DIAG-2, DIAG-58 | `:299`, `:369` | The console's minimize mark | Retail |

No row checks the sim with a heal absorb, the sim strip's words on a heal-absorb bar, or Text position
*Above the bar* against the drag handle or the docked sim strip.

### H. Docs

- `README.md:18`, `:69-73`, `:133-144`: the heal-absorb bars.
- `README.md:101-107`: the sim. It reads "a made-up absorb fight", and does not mention heal absorbs.
- `docs/scope.md:8` (heal-absorb bars) and `:15` (the sim: "three scripted scenarios", absorb only).
- `docs/slash-dispatch.md`, `docs/debug.md`: the `sim` verb, unchanged by the batch.

## 1.4 The client split

The addon is `retail+forever`, and nothing in the focus is gated per client.

- **What exists on each client:**
  - The heal-absorb bars draw on both. `Units.Amount` guards a client without `UnitGetTotalHealAbsorbs`
    (`core/Units.lua:146`). FOREVER-16 is the event parity check.
  - Attach, the layout options and the Bar maximum exist on both.
  - The minimize mark is the library's, on both.
- **What differs:**
  - The magnitude, which the sim already handles through fractions of the player's own max health
    (TS-3 of 2026-12-09). A heal-absorb scenario built the same way is plausible on both clients.
  - The percent fallback under a secret max health is checked on Retail (LOOK-36).
- **Currency of game content:** the preview and the sim name no item, spell, encounter, instance or
  currency id, so currency passes vacuously. A heal-absorb scenario must keep to that: its steps name
  no spell (for example no *Necrotic Wound* id), only a fraction.

## 1.5 Secret values and combat

- **Which values arrive secret:**
  - `UnitGetTotalHealAbsorbs(token)` and `UnitHealthMax(token)` in Retail combat and restricted
    content (client-quirks-§2; forever-quirks records the system live on Forever).
  - Receiver: `NS.UpdateAbsorbBar` (`modules/Display.lua:528-541`), which compares only with `nil` and
    passes both through.
  - The percent Bar maximum hands a secret max health back untouched (`core/Data.lua:533-547`).
  - Attach's rect reads are guarded (`modules/Attach.lua:131-171`).
- **Headless coverage with secrets:**
  - The absorb path is on `T.secret` (`tests/test_display.lua:1095`).
  - The percent fallback is on a secret (`tests/test_bar_max.lua:130`).
  - The unreadable rect is a stand-in (`tests/test_attach.lua:149`).
  - **The heal-absorb read has no secret case:** `tests/test_display.lua:1008` feeds plain numbers, so
    a heal-absorb-only branch that compared its value would pass (TS-6).
- **The combat transition:** unchanged since 2026-12-09. A running sim stops at combat
  (`core/AbsorbTracker.lua:393`), and the sim refuses in combat. The attach refusal and deferral are
  covered by `tests/test_attach.lua:198`, `:219` and LOOK-38.
- **Restriction model:** none (the addon sends nothing).

## 1.7 Baseline

The gate ran from the repo root on 2026-12-14 at `5e83bb8`, with output to the session scratchpad:

| Gate | Result |
|---|---|
| `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` | 0 warnings / 0 errors in 100 files |
| `~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` | 1254 passed, 0 failed, 1 skipped, 1255 total |
| `KA0S_KIT_CLIENT=forever ~/.claude/dev-copilot/bin/ka0s-bounded lua tests/run.lua` | 1254 passed, 0 failed, 1 skipped, 1255 total |

The baseline is green on both clients, so it does not block Phase 2.
