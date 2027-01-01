# Measuring the addon's performance

Two harnesses, one record format. Issue
[#17](https://github.com/tusharsaxena/AbsorbTracker/issues/17).

- **Offline** — `tests/perf.lua`, a headless runner over the real addon code. Catches algorithmic
  regressions (broken coalescing, new allocations in the repaint path). Cannot see anything the
  game does on the C side.
- **In-game** — `/at perf`, a probe inside the live addon. Measures our Lua *and*, through
  the FPS arms, the total frame cost of having the addon active at all.

The second exists because the first cannot answer the question that matters. Almost all of a WoW
addon's real cost is on the far side of an API call.

## Where the in-game probe actually lives

The in-game harness — the probe, its record schema, and the clickable step panel — is
`LibKa0s-Perf-1.0`, a Ka0s-owned shared library vendored into `libs/LibKa0s/` the same way Ace3 is
(copied in, not depended on at runtime). If the vendored copy is ever absent, `core/PerfSetup.lua`
degrades to a stub whose `Note` is a no-op but whose `OnCommand` answers honestly — one line naming
the missing library and where it is expected — which is the same degradation philosophy every setup
file in this addon follows. This addon supplies only a **descriptor**: `core/PerfSetup.lua` calls
`lib:New(descriptor)` with this addon's name, its `AbsorbTrackerPerfDB` SavedVariables global, the
ordered bucket declarations, and — since the LibKa0s v1.42.0 re-vendor — **the stand-down latch**
(`core/Lifecycle.lua`) rather than a `suspend` / `resume` pair of its own. That call returns the
`NS.Perf` instance every bracket and slash verb below reads.

**Nesting is declared *and* observed.** A bucket's `within` is what the descriptor claims;
`Perf.Note(key, ms, parentKey)` reports what the run actually saw, and the report distinguishes the
two (`performance-§3`). Two nestings exist here: `paintBar` inside `repaintPass` (doRepaint fans out
over `NS.UpdateAbsorbBar`), and `visibility` inside `appearance` (`NS.UpdateBarAppearance` ends by
calling `NS.ApplyVisibility` inside its own open bracket). `appearance` itself is a **root** — it is
entered from the `APPEARANCE` bus message and from a settings row's `onChange`, never from a
repaint pass — and declares no parent, which is why the report says nothing about containing it.
`visibility` is also reached directly by the `VISIBILITY` message; that path supplies no parent, so
the record claims containment only for the calls that actually had one.

The descriptor contract and the full public surface `lib:New` returns are documented in the
library's own repo, not duplicated here:
[LibKa0s README](https://github.com/tusharsaxena/LibKa0s/blob/master/README.md). What follows on
this page — the protocol, the A/B methodology, how to read a report — is unchanged by the extraction
and is still this addon's own to explain, since it is about how *this* addon should be measured, not
about the library's mechanics.

---

## 1. Offline

```sh
lua tests/perf.lua
lua tests/perf.lua --label "after-my-change" --out /tmp/at-offline-mychange.json
```

An ad-hoc `--out` goes to a scratch path, not into `docs/`. Offline records worth keeping are the
ones the vendored runner writes into that run's own bundle under
[`docs/automated-tests/`](./automated-tests/) (`automated-tests-§7`);
[`docs/perf-analysis/`](./perf-analysis/README.md) is the **in-game** store and takes nothing from
this harness.

**Not part of the green gate.** `lua tests/run.lua` does not invoke it and no commit depends on it.
Wall-clock numbers on a developer machine are not stable enough to fail a build on, and a perf suite
that fails spuriously gets switched off within a week.

What it *does* assert is the deterministic half — repaint counts, WoW API call counts, and bytes
allocated per pass. Those are machine-independent, so a real regression fails loudly while a busy
CPU never does. Exit code is non-zero on an assertion failure.

### Scenarios

| Scenario | Question |
|----------|----------|
| coalescing | Do 1,000 absorb events collapse into exactly one repaint? |
| `absorbEvent` | What does one absorb event cost with the throttle already armed? |
| `paintBars` | What does the bar-level paint cost — `NS.UpdateAbsorbBar` over all six bars from a test closure, without the scheduler? |
| `repaintPass` | What does the **shipped** coalesced pass cost — `modules/Timer.lua`'s `doRepaint`, reached through the test seam `NS.Timer.__doRepaint`? |
| `appearancePass` | What does a full restyle cost (`SetBackdrop` ×4, the LSM fetches, and the border, overlay and drag-strip re-level per bar)? |
| `settingsRead` | Does the `Units.Get` hot read path allocate? |
| `bgClassSwap` | Does the class-color background allocate on a target swap? The dimmed color is memoized per class (ABT-19); held under 16 bytes per swap, and it measured 0.6 on 2026-12-08 (224.0 before the memo). |
| `probeOverheadOff` / `On` | Is the instrumentation itself free when capture is off? Both arms run the shipped `doRepaint`, so the outer `repaintPass` bracket and every `paintBar` bracket are on the measured path. |

`paintBars` and `repaintPass` both assert 24 API calls per pass (4 per bar × 6 bars, the three heal-absorb bars included since AT-8; it was 12 over three). As of
2026-10-07, `repaintPass` and `probeOverheadOff` allocate 0.0 bytes per pass: `doRepaint` walks
`NS.Units.LIST` with a plain loop, so a coalesced pass allocates nothing. Before that change they
allocated 144.0, all of it the per-pass `function(unit)` closure `doRepaint` handed to
`NS.ForEachUnit` and the two upvalues it closed over. `paintBars` allocates 48.0, which is its own
test closure, not the bars. The dormant arm is held under `PROBE_OFF_BYTES_CEILING` (24: the 0.0
measurement plus 24 bytes of headroom, less than the 64 bytes one empty table costs).
`tests/perf.lua` records how that ceiling was derived.

`appearancePass` asserts 258 API calls per pass and is held under `APPEARANCE_BYTES_CEILING` (88: the
63.7 bytes it measured on the Forever kit profile on 2026-12-17, plus 24; Retail measured 62.6). The
count was 81 until its 2026-11-01 re-derivation (FS-AT-FIX): `S.BarGloss` and `S.HudFont` each ask
their target's `GetObjectType` first, 2 calls × 3 bars. It went from 87 to 90 on 2026-12-10 (S-8),
when the counting layer started wrapping the strip's gear mark, and from 90 to 126 on 2026-12-14
(AT-2), as the 2026-12-13 issue batch's four per-bar settings each placed something per bar: Frame
strata (AT-9, +3), Border offset (AT-3, +12), Fill direction (AT-4, +3) and Text position (AT-2, +18).
The bytes rose with the calls and none of it is per pass: at 20000 passes the figure stayed at 49.3,
so the rise is the counting wrapper's one-off memo of each new method. The three heal-absorb bars
(AT-8) doubled it to 252 the same day, and the fade (FF-2) added one call per bar on 2026-12-17, the
fader's `IsProtected` check, for 258. That last re-pin also gave the runner a warm-up pass, which took
the one-off memo out of the measurement and the bytes from about 300 to about 63. `tests/perf.lua`
records the derivation.

**The 2026-12-10 re-pin (S-8).** The ceiling had been 442 since 2026-10-31, while the pass measured
about 146 from early November (LibKa0s DragHandle minor 9 dropped the table per `ApplyLevel`). At run
20261209-184144 the pass read 436.2 bytes, 5.8 under the old ceiling. Running each commit's tree in
isolation traced the rise to `73e4d5e`, the LibKa0s v1.107.0 re-vendor. That release made the strip's
gear mark (`handle.settings`, DragHandle minor 15) standard, and `ApplyLevel` re-levels it. The
runner's counting layer wrapped the help and close marks but not the gear, so the mock's two fresh
closures per `SetFrameLevel` lookup (288 bytes a pass across three bars) were booked as the addon's
allocation, and the gear's three calls went uncounted. It is the same runner gap as the 2552.1 bytes
below. With the gear wrapped, the steady-state cost does not move: 49.0 bytes a pass at 20,000
iterations both before v1.107.0 and now, which is the scenario's own `ForEachUnit` closure. The extra
~3 bytes at 200 iterations come from the wrapper's one-off memo. No addon allocation needed removing.
The three added calls are real: one `SetFrameLevel` per gear mark, the re-level frame-layering-§3
requires. The 24-byte margin is less than the 64 bytes one empty table costs per pass.

It read 2552.1 bytes from `59147e7` until 2026-10-31, and that was the
runner, not the addon. The frame-layering commit added `bar.border`, `bar.overlay` and the strip's
`ApplyLevel`, the counting layer did not wrap them, and the mock answers an undefined method with a
fresh closure on each lookup. Once they were wrapped, 288 of the then 418 bytes were the library's
`ApplyLevel`, one small table per bar on a settings path.

### Frame budgets (performance-§13)

After the scenarios above, the runner holds every surface the addon opens to the owner's frame
budgets through the kit's `tests/_kit/perf_budget.lua`. Each check prints one `budget:` line and the
run exits non-zero on any breach. `ms` is the largest iteration, held to the budget times the kit's
machine factor (2): a first open 50 ms, a transition or repaint 16 ms, any other frame 16 ms. The
deterministic figures are held strictly to `BUDGET_CEIL` in `tests/perf.lua`, the figures measured
on both kit profiles plus about 2%: bytes allocated, client API calls, AceGUI widgets acquired,
frames created and, for a report, the lines it wrote. The AceGUI is the kit's mock, so the widget
counts are what carries the in-client cost.

| Group | Checks |
|-------|--------|
| Library windows the addon configures | debug console, perf panel, sim step panel, first-run skin picker: first open and re-open |
| Settings pages it builds | About first open; General first open, re-show and each of its four tabs; Appearance first open, re-show, each of its three tabs, the unit picker to each of the five other units, and to a Target linked to Player |
| Report verbs | `/at diagnostics`, `/at list`, `/at profile list` |
| Mode starts and ends | the preview: `/at unlock` (`previewStart`) and `/at lock` (`previewStop`); the simulator: `/at sim start fight` (`simStart`) and `/at sim stop` (`simStop`) |

Not covered offline: the Profiles page (AceDBOptions' rows, not mocked, so the page self-skips) and
the FramePick overlay (the library's hover OnUpdate, nothing built per open). The one stepped work is
the library's diagnostics fill (LibKa0s#154, below), whose steps the library's own suite holds to
the 5 ms step budget, so there is no stepped check here; `reportDiagnostics` measures the verb's frame.

Each tab and each unit pick has two checks since both pages keep their tabs (next section): the first
visit, with every kept body let go before each iteration, and `<name>Back`, a click back onto a tab
or unit already shown.

### The perf and loads run (2026-12-20)

Ka0sAddonsCommonTasks `docs/2026-12-19-PERF_LOADS_WINDOWS/` (PL-R-AbsorbTracker), the audit's fix list
for this addon and the cross-cutting X-n items that reach it. Figures are the default kit profile, mock
AceGUI; the widget counts carry over to the client, the ms do not.

| Item | What changed | Before -> after |
|---|---|---|
| Fix 1, MEASURE | `tests/perf.lua`'s frame-budget section (30 checks, then 42); `NS.TimeOpen`, the library's open timer, on each settings draw, tab click, unit pick and the first-run picker's show, read in `/at debug` as [TIMING] lines ([debug.md](debug.md#timing-lines)); the diagnostics report's `timing` section; the long-frame watch | each timed act +3 API calls (the clock reads), about 1.1 KB |
| Rows 1-2, X-1 | Kept tabs: `keep = true` on General's and Appearance's `RenderTabbedSchema`, and the Unit picker under `Helpers.ViewSwitch` (LibKa0s OptionsTabbed 4) | Appearance Bar tab, click back: 55 widgets, 546 KB -> 3 widgets, 58 KB. Unit pick back to Target: 39 widgets, 386 KB -> 5, 77 KB. General Skin tab, click back: 48 widgets, 511 KB -> 0, 24 KB. A first visit is unchanged in widgets and up to 24% in bytes (the kept-body record) |
| Row 3, CACHE | Nothing to change: General's re-show already draws nothing unless the page is dirty (`SetRenderer`'s dirty flag at LibKa0s v1.137.0). The audit measured it at the master head of 556f6e8, before the re-vendor | `generalPageReshow` 0 widgets, 1.8 KB, pinned |
| Row 4, X-8 | `skinPickerWarm = "idle"` in the Options descriptor: the picker's faces warm a step at a time after login | `skinPickerFirstOpen` 443,773 -> 281,893 bytes |
| X-7 | `fontPreload = "idle"`: the LibSharedMedia font preload runs in the idle slot, never in a settings page's first frame | (the library's figure: 0 faces in the show's frame) |
| performance-§14 | `DEPENDENCIES.md` says `Large data: none`; `tests/run.lua` wires the kit's `test_foreverdb_loads`, which passes by finding no load. No diagnostics load line is owed | |

**Recorded, not changed (for an owner ruling or a library round):**

- **The first-run skin picker is shown in OnEnable's frame (PLAYER_LOGIN), and after a combat login
  in the PLAYER_REGEN_ENABLED frame** (`core/AbsorbTracker.lua` OnEnable, `core/SkinSetup.lua`
  `NS.MaybeShowSkinPicker`). performance-§13 forbids work no player asked for in those frames. It is
  not moved here: OnEnable's own comment records the decision to show it at login rather than defer
  it (no cancelable deferral seam; a stand-down must leave nothing armed; `tests/test_skin_picker.lua`
  and `tests/test_skin_notice.lua` pin the shape), it shows once per profile, and with
  `skinPickerWarm = "idle"` its frame now loads no skin face. Moving it to `Stepper.WhenIdle` (about
  5 s after login) and the regen replay a frame later is a visible change that needs the owner's call.
- **The diagnostics report wrote its 132 lines in the verb's frame.** Retired on 2026-12-22: the
  console opts into `stepReports` (LibKa0s#154, next section). `/at list`'s 286 chat lines, which
  the library's schema CLI prints, stay a library follow-up.
- **The library windows' own opens are not timed** (the debug console, the perf panel, the sim step
  panel): they are the library's, opened through its own members, and their offline first opens sit
  at 0.5 to 1.5 ms. Their perf scenarios stand.

### The Item Search redesign run (2026-12-22)

Ka0sAddonsCommonTasks `docs/2026-12-21-IS_REDESIGN_LK140/` (IR-R-AbsorbTracker), on LibKa0s v1.138.0.

| Item | What changed | Before -> after |
|---|---|---|
| LibKa0s#154 | `stepReports = true` on the debug console (`core/DebugLogSetup.lua`). `/at diagnostics` (about 130 lines, over the library's `REPORT_SYNC_LINES` of 100) writes its begin marker in the verb's frame and the rest at most 50 lines and 5 ms a step, through `LibKa0s-Stepper-1.0`; the chat line reads *Diagnostics: N lines written, M to come* while lines are still to come. `/at profile list` (2 lines) still writes at once. `StandDown` (`core/Lifecycle.lua`) calls `D:CancelReport()`, so a stand-down leaves no fill armed | `reportDiagnostics` frame: 239,673 -> 183,248 bytes, 397 -> 268 API calls (ceilings 187,000 and 274) |
| Icon crop (skinning-§11, anti-pattern #140) | Nothing to move or crop: the addon draws no game icon art. Its textures are statusbar fills and backdrops, its own logo and LibKa0s catalog marks (the console, drag-handle and settings marks), all exempt under the rule. No zoom setting | |
| #140, #160 (library) | Nothing to adopt: the windows' titles are the library's title bars, now bounded (a centered title slides left and ends in an ellipsis rather than running under the buttons), and General and Appearance already keep their tab bodies (`keep = true`), which the library now keeps across profile, skin and unit switches too. Both suites stayed green on v1.138.0 | |

### Reading the output

Compare scenarios **within one run**. Never compare a millisecond figure across machines, and never
treat the mock's API calls as real costs — under the headless mock every WoW API call is a no-op, so
`ms/iter` measures our Lua and nothing else. That is the whole limitation, and it is why the
in-game harness exists.

`bytes/iter` and `api/iter` are the durable numbers. If `api/iter` for `paintBars` or `repaintPass`
changes, someone added or removed a UI call in the repaint path and should know it. If the
`bytes/iter` gap between the two moves, the scheduler's own pass changed, not the bars.

---

## 2. In-game

`/at perf` — a top-level verb. **Works whether or not debug logging is on**: perf output writes
straight to the console sink rather than through the gated `NS.Debug`, because a run only happens
when you explicitly ask for one. Everything also acknowledges in chat.

| Command | Effect |
|---------|--------|
| `/at perf` | Status + usage, **and** shows the step panel — Start is clickable from it, so this is the entry point. Any unrecognized sub-verb lands here too |
| `/at perf start [label]` | Begin a run. Records nothing until an experiment is armed. Captures character, spec, zone and group |
| `/at perf measure a` | Arm **Experiment A** — addon active. Records while in combat |
| `/at perf measure b` | Arm **Experiment B** — addon suspended (done for you). Same combat gating |
| `/at perf finish` | End the run, append to the ring, lift any suspend. Does **not** print the summary — use `report` |
| `/at perf cancel` | Abandon the run — discards it unsaved and restores the addon. Only while a run is in flight |
| `/at perf show` / `hide` / `toggle` | Drive the step panel. Never touches the run |
| `/at perf report` | Print the summary. The only thing that does — `finish` deliberately stays quiet |
| `/at perf dump` | Write the run as one line of JSON into the debug console. Same data the summary is built from; the console's own **Copy** button lifts it out |

### Suspend — one of two holds on one latch

Experiment B suspends the addon: every event unregistered, any pending repaint canceled, all bars
hidden — **without a reload**. `NS.ShouldShowBar` asks the latch (`NS.IsStoodDown()`) as step 0 of its ladder,
so nothing (a combat transition, a target swap, a settings edit) can re-show a bar mid-measurement.

**It is not a second teardown path.** Since Perf minor 12 the arm takes the `perf` hold on
`NS.lifecycle` and the host's `StandDown` is what runs — the *same* function `/at disable` reaches
through the `disabled` hold ([lifecycle.md → The disabled state is
total](./lifecycle.md)). `NS.Perf.suspended` is now a **view** of that
latch rather than a boolean beside it, and assigning to it raises. The reason is one specific
session: the player types `/at disable` halfway through a capture. With two booleans, whichever was
written last decided whether the addon came back, and a `Resume` at the end of the run resurrected an
addon they had switched off. With a hold set, `Resume` releases `perf`, `disabled` is still taken,
and the addon stays down — `finish` says `perf hold RELEASED — the addon stays down` rather than
claiming a restore that did not happen.

There is no manual `suspend` verb — `measure b` owns it, which is what guarantees the two
experiments differ by the addon and nothing else. The `perf` hold is session-only and **never
persisted**, `/at perf finish` releases it before it saves or formats anything (so no later failure
can strand it for the rest of the session), and `/reload` clears it regardless.

Suspend matters because **disabling an addon is not a clean experiment**. WoW's built-in Addon
Profiler bills a shared library's dispatch frame to whichever addon created it — the first to load
that LibStub copy — and addons load alphabetically. `AbsorbTracker` sorts near the top, so it
typically owns the shared AceEvent/CallbackHandler frame and is billed for *every* Ace addon's event
traffic. Disabling it hands that frame, and the blame, to the next alphabetical Ace addon. See
[docs/investigations/2026-07-14-addon-profiler-attribution/analysis.md](investigations/2026-07-14-addon-profiler-attribution/analysis.md).

Suspend holds load order and frame ownership fixed, and changes only whether our code runs.

---

## 3. The A/B protocol

Run this when you want a defensible number rather than an impression.

### Controlled environment

1. **Disable every other addon.** AbsorbTracker plus stock Blizzard UI only. This is the strongest
   arm available — with no other Ace addon present there is nothing to inherit the dispatch frame
   and attribution is not arguable.
2. Pick a **repeatable fight**: a training dummy, same spec, same rotation, same camera angle. Do
   not compare a dummy to a raid.
3. **Uncap the frame rate.** Untick **Max Foreground FPS** in the graphics options, and turn VSync
   off. This is not optional: a capped client absorbs the addon's cost in headroom, so both arms sit
   on the ceiling and the delta reads ~0 whether or not the addon is free — indistinguishable from a
   genuine null result. It has already wasted one capture (both arms returned 8.37 ms/frame, i.e.
   exactly 1/120 s).

   **Verify by measurement, not by CVar.** `GetCVar("maxFPS")` keeps the slider's last value even
   when the limiter is off, so it is not evidence either way — a client reading `maxFPS=120` was
   measured at 200 fps. The only reliable check is the report itself: if both arms land on the same
   frame time, or on a round number like 8.33 ms (120 fps) or 6.94 ms (144 fps), you were pinned.
4. Set a fixed graphics preset and don't touch it between arms.

### The step panel

**`/at perf` opens the panel, and the panel starts the run.** The first row is clickable whenever no
run is in flight, so one command is all anyone has to remember — every other step is a click from
there. It is **strictly linear** — only the next legal step is clickable, completed steps go green, and
everything else is grayed out. An armed or recording experiment shows gold, so it is obvious
mid-fight that a capture is running.

```
  Absorb Tracker — Perf Run                                            ×
  ──────────────────────────────────────────────────────────────────────
  ○  Start perf run                                        /at perf start   ← clickable
  ○  Measure A (with the addon)                       /at perf measure a
  ○  Measure B (without the addon)                    /at perf measure b
  ○  Finish perf run                                      /at perf finish
  ○  Report                                               /at perf report
  ○  JSON Dump                                              /at perf dump
  ○  Cancel perf run                                      /at perf cancel
```

Three columns: status dot, step, slash command. The command column is the point — it teaches the
typed form while you click, so the panel is a crutch you can stop needing.

The dot is green behind you, gold on the step actually happening, dim gray ahead. It is drawn with
`SetColorTexture` rather than a text glyph or an art path: a tick character renders as tofu in the
default font, and an `Interface\…` path that does not exist fails silently as a green box.

**Cancel perf run** sits outside the progression, in a muted red. It is clickable for as long as there is a
run to abandon — not before `start`, and not after `finish`, where the run is already saved and a
live-looking button that discarded nothing would only worry you. It discards the run unsaved,
restores the addon if Experiment B suspended it, and zeroes the counters so the next `start` begins
clean. Nothing an earlier `finish` wrote to the ring is touched.

**Report** and **JSON Dump** turn green once used but stay clickable — re-reading a summary or re-dumping the
JSON costs nothing and is regularly wanted twice.

**Closing the panel never touches the run.** The × hides it, Esc hides it, and `/at perf show`,
`hide` and `toggle` drive it from chat. A hidden window is not an abandoned capture; abandoning is
Cancel's job alone.

It exists because the *ordering* is what makes a run valid, and a numbered list in chat scrolls away
the moment combat starts. Each button hands its own full command string back to `LibKa0s-Perf-1.0`'s
`OnCommand` — the same entry point a typed `/at perf …` reaches, and *not* this addon's slash layer —
so a click and a typed command produce identical output and identical panel state by construction.

The panel is draggable. `/at perf` re-shows it if it ends up somewhere forgotten. The slash verbs are
**not** gated by the panel: if a run cannot complete Experiment B, `/at perf finish` still closes it
from chat.

### Capture

Each window opens the moment **you** enter combat and closes the moment you leave it. Everything
between windows — walking to the pull, resetting a dungeon, waiting on respawns — is not measured
and cannot contaminate the result.

```
/at perf start        (out of combat)
/at perf measure a    arms Experiment A; walk in and pull
   … fight …                A records on combat, ends when combat ends
/at perf measure b    arms Experiment B and suspends the addon; reset, pull again
   … same fight …           B records and ends the same way
/at perf finish
/reload
```

`measure b` suspends the addon and `measure a` resumes it, so the two experiments differ by the addon
and nothing else — there is no separate suspend step to forget. Re-arming a window zeroes it, so a
botched pull is simply redone with the same command.

**Blizzard's stopwatch is driven for you**: reset when an experiment is armed, started when
recording begins, paused when it ends. It gives you an on-screen timer for exactly the slice being measured. (Driven
by calling the FrameXML functions, not by running `/sw` as a macro — `RunMacroText` is protected and
would fail in combat.)

`finish` saves the run but prints nothing: it fires the moment a fight ends, when the console is
buried under combat output and a dozen unasked-for lines would scroll straight past. Click **Report**
(or **Dump**) in the panel when you actually want to read it.

The `/reload` is what flushes SavedVariables. Without it the capture stays in memory and is lost on
a crash or a logout.

**Making the arms comparable is on you.** The harness guarantees both windows contain only combat;
it cannot know whether they contain the *same* combat. A dungeon first-room pull reset and repeated,
or two one-minute dummy runs, both work well. Comparing a 20-mob pull against a single dummy does
not.

### Reading the result

```
capture:   2026-07-29 21:14 solo  (schema 2, v1.9.0)
who:       Kaosdk-Silvermoon, level 80 Blood Death Knight
where:     Nexus-Point Xenas — The Approach
group:     party (5) / party
active:      62.3s    4821 frames    77.4 fps   12.92 ms/frame
suspended:   60.1s    5903 frames    98.2 fps   10.18 ms/frame
delta:                                          +2.74 ms/frame

bucket            calls   total ms       ms/s    max ms
absorbEvent        1284      31.20      0.501     0.310
repaintPass         623     122.40      1.965     1.840
paintBar           1869      98.10      1.575     0.920
(buckets nest: paintBar declares itself within repaintPass — not observed, visibility observed inside appearance — do not sum)
```

**The bucket figures are the headline** (`performance-§7`). They time this addon's own code
directly, so they are what the capture actually resolves. `ms/s` divided by the frame rate gives the
Lua cost per frame: in the example above the buckets account for roughly 2.0 ms/s ≈ **0.026
ms/frame** at 77 fps. That is the addon's cost.

**`delta` is the frame you read them in, not the answer.** It is a difference of two noisy
aggregates, and this harness's run-to-run spread is roughly ±0.3 ms/frame on a 60–80 s arm (see the
caveats below — one of four captures came back negative). Below that spread the delta is
**unresolved**, and "unresolved" is the honest word: not zero, not free, not a pass. The example's
**+2.74 ms/frame** is comfortably above the spread, so it is a real difference — and the two orders
of magnitude between it and the 0.026 ms/frame the buckets account for is the finding: whatever that
cost is, it is not in our Lua. It is on the other side of the API calls our Lua makes, or it is the
environment.

If instead the buckets roughly *equal* a resolved delta, the cost is ours and the bucket breakdown
says which function to look at. And a delta inside the spread — including a near-zero or negative one
— resolves nothing on its own: read the buckets, and if they are small too, the sluggishness is not
this addon's and the investigation should move elsewhere.

### Caveats

- **The delta has a resolution floor of roughly ±0.3 ms/frame** on a 60–80 s arm. Below that it
  cannot distinguish a cheap addon from a free one — measured across four captures, one of which
  came back negative. If the addon under test costs less than that, the bucket table is the only
  instrument that will see it.
- **A capped frame rate invalidates the delta**, and nothing detects it for you. The probe reports
  measurements and draws no conclusions about frame limiters: an earlier version tried and got the
  verdict wrong twice, because `maxFPS` is not a reliable signal (it holds the slider's last value
  regardless of whether the limiter is enabled). Judge it from the arms themselves — two arms at the
  same frame time, or at a round one, means you were pinned. The bucket figures are unaffected
  either way; they time our code directly, independently of frame pacing.
- **Unequal combat between the arms invalidates the delta**, which is what the measurement windows
  exist to prevent — they contain only in-combat frames by construction. What they cannot check is
  whether the two fights were *equivalent*. Keep the pull, spec and rotation the same, and check the
  `[Perf] Experiment … ENDED` lines, which carry each one's duration and frame rate: two
  experiments of wildly different duration are a warning sign.
- Buckets **nest**. `repaintPass` contains `paintBar`. Never sum the column.
- Bucket `ms/s` divides by the *active* seconds only — nothing accrues while suspended.
- The sampler itself runs an `OnUpdate` during capture. It is in both arms, so it cancels out of the
  delta, but it is not free in absolute terms.
- One 60-second arm is a small sample. Two runs that disagree by more than about 1 ms/frame mean the
  environment was not held constant.

---

## 4. Where the numbers go

An in-game capture worth keeping is committed as a **frozen dated bundle** under
[`docs/perf-analysis/`](perf-analysis/README.md):

```
docs/perf-analysis/<YYYYMMDD-HHMMSS>/
  report.md      what the client printed - the `/at perf report` summary plus the run's lifecycle lines
  dump.json      the `/at perf dump` record, verbatim: one line, byte for byte, keys as sorted
  ANALYSIS.md    the write-up, following the root PERF_ANALYSIS.md playbook's uniform prompt
```

The directory stamp is **local time derived from the record's own `timestamp` field**, so it names
when the capture happened rather than when it was written up and a run analyzed a week later still
sorts against its neighbors. Bundles are frozen once written and never pruned; the store's
`README.md` — naming, a schema summary, the capture index — is the one file in there that is
rewritten. Offline scenario runs are not part of this store (`automated-tests-§7`).

`dump.json` goes in **unedited**. The library emits object keys in sorted order so two records diff
cleanly, and pretty-printing or rounding it destroys exactly that. The record shape is **schema 2**,
defined by `LibKa0s-Perf-1.0`; the authoritative field-by-field contract is
[LibKa0s docs/record-schema.md](https://github.com/tusharsaxena/LibKa0s/blob/master/docs/record-schema.md).

In-game captures persist to the `AbsorbTrackerPerfDB` SavedVariables global (a ring of the last 10),
written to `_retail_/WTF/Account/<ACCOUNT>/SavedVariables/AbsorbTracker.lua` on `/reload` or logout.
Reading that file directly is the normal path — no copy-paste. `/at perf dump` is the fallback
for when the client is somewhere you can't read from disk.

---

## 5. Complexity

Reported in each automated-test bundle's `complexity.txt`, with the watch list in [automated-tests/RESULTS.md](automated-tests/RESULTS.md), measured with `lizard`. Advisory only,
and outside the green gate pending an upstream rule in the Ka0s WoW Addon Standard.

## Profiler attribution and measured cost

Spilled from `ARCHITECTURE.md` under `documentation-§3`'s hub rule (standard v2.23.0); the hub now
carries the one-paragraph summary and links here.

The addon is purely reactive — **no `OnUpdate`, no repeating ticker, no combat-log parsing, no
hot-path hooks.** Its entire runtime cost is: a player/target/focus `UNIT_*` event (C-filtered) →
`OnAbsorbChanged` / `OnMaxHealthChanged` → `NS.RequestRepaint` (coalescing one-shot AceTimer,
`throttleWindow` default 0.1 s) → `NS.UpdateAbsorbBar` (fanned out over all six bars). The
measurements below predate the multi-unit-bars feature (player-only at the time) and have not been
re-run; after Finding 1 (above) the real cost was ~1.8 ms/s ≈ 0.18 % of one core for the single-bar
build.

**Reading the in-game Addon Profiler (`C_AddOnProfiler`) — important caveat.** The profiler bills a
shared library's dispatch frame to **whichever addon created it (first to load that LibStub copy)**,
not to the addons whose callbacks it later serves. Because WoW loads addons **alphabetically** and
`AbsorbTracker` sorts near the top, it typically **owns the shared AceEvent/CallbackHandler event
frame** and is billed for *every* Ace-based addon's event dispatch. This makes it rank far higher
than its own work warrants (it out-ranked ElvUI). This is **not** waste and is **not fixable from the
addon** — a standalone Ace addon must ship AceEvent and may legitimately load first. It was proven by
a controlled disable test (the blame transferred to the next alphabetical Ace addon, AlterEgo).

Full analysis, exact numbers, and profiler screenshots:
[docs/investigations/2026-07-14-addon-profiler-attribution/](./investigations/2026-07-14-addon-profiler-attribution/analysis.md).

**Measuring it yourself (issue #17).** Because the built-in profiler cannot attribute cost past the
shared-frame problem above, the addon ships its own harnesses:

- `lua tests/perf.lua` — offline, headless, over the real addon code. Asserts deterministic counters
  (repaints per event burst, API calls per pass, bytes allocated per pass) and reports timings.
  **Outside the green gate** — wall-clock numbers are not stable enough to gate a commit on.
- `/at perf` — in-game, via `LibKa0s-Perf-1.0` (vendored, `libs/LibKa0s/`), wired to this addon by
  `core/PerfSetup.lua`'s descriptor. `debugprofilestop()` brackets on the addon's own entry points,
  plus an FPS sampler bucketed by suspend state so one session yields both arms of an A/B. `suspend`
  makes the addon inert **without a reload**, holding load order and shared-frame ownership fixed —
  the one thing the July 14 confound cannot reach.

#### Five extracted libraries, one descriptor each

The instrumentation harness was the first thing to leave this addon for a shared library; it is now
one of five. `LibKa0s` is a Ka0s-owned library, vendored into `libs/LibKa0s/` the same way Ace3 is —
copied in, not depended on at runtime. The payload now ships **thirty majors**, across the files
load-ordered by `libs/LibKa0s/LibKa0s.xml`; the five that take a descriptor are carried by
`Core.lua` (+ `CorePixel.lua` and `CoreIcon.lua`), `DebugLog.lua`, `Slash.lua`, `Options.lua` (+ its attach files, `OptionsRegistry.lua`
through `OptionsWindowTab.lua`) and `Perf.lua` (+ `PerfSampler.lua`, `PerfCommands.lua` and `PerfPanel.lua`); `Lifecycle.lua`
and `Launcher.lua` take a descriptor too, and arrived after the five extractions this section is named for.
`LibKa0s-Core-1.0` is the root; every other major but `Tooltip` and `TooltipBlock` (which read Core only at call time) and `Export` (a pure serializer) declares a `NEEDS_CORE` guard and, if Core is absent or too old, `return`
before `LibStub:NewLibrary` — the major is simply never registered, which is what the addon's setup
files detect.

Every one of them follows the same shape: the algorithms are lib code, and this addon supplies only a
**descriptor** naming what is genuinely its own.

| Major | Wired by | What the descriptor carries | Published as |
|---|---|---|---|
| `LibKa0s-Core-1.0` | `core/CoreSetup.lua` | the `[AT]` prefix, passed as a **function** so a later `NS.PREFIX` change is not frozen in | `NS.Print`, `NS.Util.print`, `NS.Format`, `NS.IsConcatSafe`, `NS.SafeToString` |
| `LibKa0s-DebugLog-1.0` | `core/DebugLogSetup.lua` | frame-name prefix, title, monospace font, `/at`, call-time `print`/`safeToString`, the `[Init]` summary, and `isEnabled`/`setEnabled` over `NS.State.debug` | `NS.DebugLog`, `NS.Debug` |
| `LibKa0s-Slash-1.0` | `settings/Slash.lua` (no separate setup file) | `NS.COMMANDS`, the schema read/write/default seams, `groupKey`, the mirror annotator | `NS.Slash`, an addon-owned table wrapping the private dispatcher instance |
| `LibKa0s-Options-1.0` | `settings/OptionsSetup.lua` | the brand, the schema seams, the reset policy hooks, the color codec, AceTimer, LSM | `NS.Helpers` (the instance itself), `NS.AceGUI`, the four `NS.*OptionsPanel*` wrappers |
| `LibKa0s-Perf-1.0` | `core/PerfSetup.lua` | name, SavedVariables global, bucket declarations, and the stand-down **latch** (`suspend`/`resume` are no longer descriptor fields) | `NS.Perf` |
| `LibKa0s-Lifecycle-1.0` | `core/Lifecycle.lua` | the addon's folder name, `standDown`, `standUp` and the tagged printer | `NS.lifecycle` |

Each setup file also carries a degradation stub, so the addon still loads and runs with the library
absent. The stubs are honest rather than silent: they answer each member the addon calls with a line
naming what is missing. `settings/OptionsSetup.lua` is the one exception, and deliberately so — it is
load-completing rather than member-answering, because its members are reached at *file load* by the
page files rather than at click time.

The descriptor contracts, the full public surface each `lib:New` returns, and the perf record schema
(now schema 2 — see below) are documented in the library's own repo, not duplicated here:
[LibKa0s README](https://github.com/tusharsaxena/LibKa0s/blob/master/README.md) and
[LibKa0s docs/record-schema.md](https://github.com/tusharsaxena/LibKa0s/blob/master/docs/record-schema.md).
The design work sits in that repo too, as
`docs/superpowers/specs/2026-07-29-libka0s-perf-extraction-design.md` (Perf) and
`docs/superpowers/specs/2026-07-30-libka0s-five-module-extraction-design.md` (the other four).

For Perf specifically, the frozen hot-path bracket idiom (`local t0 = Perf.on and debugprofilestop()` /
`if t0 then Perf.Note(k, debugprofilestop()-t0) end`) is unchanged at every call site — that
byte-identity is what proves the extraction didn't change what is measured. The same rule was applied
to the other four: `NS.Print`, `NS.Debug`, `NS.Slash` and `NS.Helpers` all kept their names and their
member lists, so the call sites did not move either.

Protocol, caveats and how to read the numbers: [docs/performance.md](./performance.md). Captured
records: [docs/perf-analysis/](./perf-analysis/README.md). Automated test records: [docs/automated-tests/](./automated-tests/).
The current investigation into the reported in-combat FPS drop:
[docs/investigations/2026-07-29-combat-fps-drop/](./investigations/2026-07-29-combat-fps-drop/analysis.md).
