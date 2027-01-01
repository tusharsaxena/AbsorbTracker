# 03 — Evidence

All commands ran from the repo root at `8ccd0e7` on 2026-12-30. `kb` below is
`~/.claude/dev-copilot/bin/ka0s-bounded`. No run exited 124 or 137.

## E-1. Gates and measured checks

| Check | Command and scope | Result |
|---|---|---|
| Does the last audit hold | `prerelease.py holds --step audit` | exit 1: "docs/audits/2026-12-08 names standard v2.127.0 and the standard is at v2.153.1" |
| Lint | `kb luacheck .` | 0 warnings / 0 errors in 103 files |
| Suite, Retail | `kb lua tests/run.lua` | 1301 passed, 0 failed, 1 skipped, 1302 total |
| Suite, Forever | `KA0S_KIT_CLIENT=forever kb lua tests/run.lua` | the same figures |
| Frame budgets | `kb lua tests/perf.lua` | exit 0, "budget: 42 checks, 0 over (factor 2)" |
| Complexity | `kb bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | pass; 0 warnings, 24747 NLOC, 3809 functions, average CCN 1.8, highest 15 |
| Complexity drift | against `docs/automated-tests/20261226-134101/` (24673 NLOC, 3801 functions, highest 15) | no function crossed a threshold; the same two files in the 1000-1500 band |
| File size | `git ls-files '*.lua' \| grep -vE '^(libs/\|tests/_kit/)' \| xargs wc -l` (tests in, vendored code out) | 103 files, 38194 lines, largest 1184 |
| Vendored library | `diff -r` of LibKa0s at tag `v1.150.0` (`git archive`) against `libs/LibKa0s`, whole folder | only `Only in <LibKa0s>` lines: undeclared icons, the ten Forever data files, `media/sounds/callout`. No file differs |
| Vendored test kit | the same tag's `testkit` against `tests/_kit` | empty |
| Icons | declared in `CLAUDE.md` against `libs/LibKa0s/media/icons` | 15 and 15 |
| Line endings | AUDIT.md's working-tree check, every tracked file | 0 of 1229 disagree with the pin |
| Re-vendor records | vendored tags in history against `docs/revendor/` | 101 tags, 103 records, none missing |
| Register, formatted chat lines | `grep -nE 'print\((\(\|"[^"]*" *\.\.\|.*\):format)' settings/Slash.lua \| wc -l` | 16, as the register row says |
| Issues | `gh issue list --state all --limit 200 --json number,title,state,labels` (read only) | 35; the closed `will-not-do` ones decline no rule of the standard |

## E-2. The disabled state, probed

The probes ran in a scratch copy made with `git archive HEAD`, with one extra suite file added to its runner.
The repo itself was not touched.

| Probe | Result |
|---|---|
| Start a pick, then disable through the write seam | stood down; `FramePickActive()` true; 2 live timer/`OnUpdate` entries, against 1 with no pick |
| `FramePickStop()` afterwards | back to 1 (the console's long-frame watch, I-1) |
| `/at sim` (window open, idle), then disable | stood down; window still shown; `NS.IsSimOn()` true |
| `/at sim start fight`, then disable | session stopped, window hidden |
| Start `fight`, look at `UISpecialFrames` | the step window is listed, so Escape closes it |
| Hide the window mid-session | session still running, window gone |
| Then turn all six bars off | session still running, 0 bars shown |
| Count the schema rows | 279: 23 absolute, 256 per unit |

`grep -rn 'FramePickStop\|FramePickActive' --include='*.lua' --include='*.md' .` with `./libs` left out gives
0 hits.

### The ten conformance steps in `tests/test_disabled.lua`

| Step | Lines | Asserted |
|---|---|---|
| 1 baseline | 112-125 | yes, non-empty |
| 2 write seam | 107 | yes |
| 3 registrations | 129-142 | yes, by count and name; falsification comment at 133 |
| 4 timers | 146-164 | yes, but no pick is started (`AT-100a`) |
| 5 frames | 168-183 | bars only (`AT-101a`) |
| 6 events fired anyway | 187-321 | yes, with reach per event and the combat-entry event by name |
| 7 live verbs | 325-492 | yes |
| 8 launcher | 538-591 | yes |
| 9 re-enable | 595-717 | yes |
| 10 both hold orders | 721-776 | yes; falsification comment at 727 |

## E-3. Cited lines, re-read and quoted

Quotes are cut at 220 characters.

- **AT-100** `modules/Attach.lua:245`

  ```text
      local started = Widgets.FramePick({
  ```
- **AT-100** `core/Lifecycle.lua:87,97`

  ```text
  local function StandDown()
      -- Nothing armed may survive: a repaint queued a moment ago would land inside the stand-down,
      -- and the preview hold's one-shot would repaint a fake value onto a bar that is meant to be
      -- gone.
      local dropped = NS.CancelPendingRepaint and NS.CancelPendingRepaint()
      if NS.ClearPreview then NS.ClearPreview() end
      -- The first-run skin picker is a window this addon shows; it goes down unmarked (its pending
      -- preview put back, a held combat start dropped), so it comes back on the next login the addon
      -- stands up for (core/SkinSetup.lua).
      if NS.HideSkinPicker then NS.HideSkinPicker() end
      -- A diagnostics report still filling the console a step a frame (LibKa0s#154, stepReports) is
  ```
- **AT-100** `libs/LibKa0s/WidgetsFramePick.lua:359,363`

  ```text
  --- Stop a pick in progress with no callback (a host's stand-down, slash-commands-§7): the overlay's
  --- OnUpdate goes with it.
  function lib.FramePickStop()
    stop()
  end
  ```
- **AT-101** `modules/Sim.lua:268,273`

  ```text
  function NS.SimStop()
      if Host.arming then return false end
      local sim = NS.Sim
      if sim and sim:IsActive() then return sim:Stop("preview") end
      return false
  end
  ```
- **AT-101** `libs/LibKa0s/Sim.lua:840,844`

  ```text
  --- Stop's step (6): leave the cleanup phase; hide the panel when stood down, else repaint it.
  local function leaveCleanup(S)
    S.cleanup = false
    if S.d.isStoodDown() then S.sim:HidePanel() else S.sim:RefreshPanel() end
  end
  ```
- **AT-102** `modules/Sim.lua:318,326`

  ```text
          panel = {
              title = function() return "Absorb Tracker - SIM" end,
              anchorTo = function() return Host.PanelAnchor() end,
              -- Every change of the step window's own shown flag (R7-SIM): ShowPanel from any route,
              -- HidePanel, and the close mark and Escape, which hide the frame directly. The session's
              -- listener below does not fire for a window alone, so this is what re-reads the Sim
              -- mode box (LibKa0s-Sim-1.0 minor 7, ABT-13; Sim 6 refuses the field at New).
              onShown = function() Host.RefreshPage() end,
          },
  ```
- **AT-102** `libs/LibKa0s/SimPanel.lua:648,651`

  ```text
  local function closeOf(d)
    if type(d.panel) ~= "table" or d.panel.close == nil then return true end
    return d.panel.close
  end
  ```
- **AT-103** `docs/automated-tests/RESULTS.md:182,183`

  ```text
  | 1000–1500 (on notice) | `tests/test_display.lua` | 1184 | **Accepted — watch, carried forward (third release run: 2.0.0, 2.1.0, 2.1.1); now owed a fix or a tracked deviation ID (anti-pattern #53).** Unchanged in si
  | 1000–1500 (on notice) | `tests/test_schema.lua` | 1127 | **Accepted — watch, carried forward (third release run: 2.0.0, 2.1.0, 2.1.1); now owed a fix or a tracked deviation ID (anti-pattern #53).** Unchanged in siz
  ```
- **AT-104** `tests/perf.lua:764`

  ```text
    B:transition("previewStart", function() slash("unlock") end, spec("previewStart", {
  ```
- **AT-104** `tests/perf.lua:782`

  ```text
      B:transition("simStart", function() slash("sim start fight") end, spec("simStart", {
  ```
- **AT-100a** `tests/test_disabled.lua:146`

  ```text
  test("disabled 4: no timer, ticker or OnUpdate is left armed", function()
  ```
- **AT-101a** `tests/test_disabled.lua:95,102`

  ```text
  local function shownBars()
    local out = {}
    for _, unit in ipairs(NS.Units.LIST) do
      local bar = NS.bars[unit]
      if bar and bar.__shown then out[#out + 1] = unit end
    end
    return out
  end
  ```
- **AT-80.1** `docs/ARCHITECTURE.md:85`

  ```text
  schema row. **Twenty-three** rows carry an absolute path, all on General: the six flat globals
  ```
- **AT-80.1** `docs/ARCHITECTURE.md:155`

  ```text
  setting. Only the twenty-two absolute rows under [Settings Schema](#settings-schema) take a bare path.
  ```
- **AT-80.1** `docs/slash-dispatch.md:156`

  ```text
  `FindSchemaRow` has no bare-key row for a per-unit setting. Only the twenty-two unit-agnostic rows —
  ```
- **AT-80.2** `docs/ARCHITECTURE.md:102`

  ```text
  `Units.LIST`. It holds two pieces of **named non-setting state**:
  ```
- **AT-80.2** `docs/schema.md:398`

  ```text
  ### `db.global.skinNotice`
  ```
- **AT-80.3** `docs/testing.md:197`

  ```text
  [`CLAUDE.md`](../CLAUDE.md) (thirteen names today, `ph:question` the drag handle's help mark among them). Never hand-delete an icon.
  ```
- **AT-80.4** `docs/module-map.md:460`

  ```text
  -- Bound bare, which is why all thirteen NS.Debug call sites across five files are unchanged.
  ```
- **AT-80.4** `core/DebugLogSetup.lua:238`

  ```text
  -- The global gated sink (Ka0s debug-logging-§4), published under the name sixteen call sites across
  ```
- **AT-80.5** `docs/performance.md:504,505`

  ```text
  `Core.lua` (+ `CorePixel.lua` and `CoreIcon.lua`), `DebugLog.lua`, `Slash.lua`, `Options.lua` (+ twenty-three attach files, `OptionsRegistry.lua`
  through `OptionsIconChooser.lua`) and `Perf.lua` (+ `PerfSampler.lua`, `PerfCommands.lua` and `PerfPanel.lua`); `Lifecycle.lua`
  ```
- **AT-80.6** `docs/settings-panel.md:7`

  ```text
  **The shell is not this addon's code any more.** `LibKa0s-Options-1.0` — four vendored files, one major — owns the canvas panel factory, the unified header, the page registry, the widget makers, the chrome band, the 
  ```
- **AT-80.7** `docs/module-map.md:1215`

  ```text
  | 51 | `tests/test_surface_parity.lua` | 473 | Every degradation stub carries the whole live surface, asserted as a **set** rather than member by member. The addon adopts ten LibKa0s seams — Core, DebugLog, Options, Sl
  ```
- **AT-80.8** `docs/recorded-decisions.md:163,166`

  ```text
    Issue #26 still reads "LibKa0s-Widgets-1.0: declined — no control in this addon wants it" under
    `state:will-not-do`; that record predates the adoption and is stale (audit 2026-12-08 AT-Info-2,
    carried since 2026-10-07 AT-Info-3). The issue is owed a relabel to `state:done` pointing at
    `core/WidgetsSetup.lua`; no new issue is filed.
  ```
- **AT-80.8** `docs/ARCHITECTURE.md:458,459`

  ```text
  [recorded-decisions.md](./recorded-decisions.md), with the LibKa0s adoption record (Widgets adopted,
  issue #26 stale). None of them is a deviation.
  ```
- **AT-80.9** `docs/ARCHITECTURE.md:480`

  ```text
  repaint timer, and one bar update fanned across the three units.
  ```
- **AT-80.9** `docs/performance.md:74`

  ```text
  | `paintBars` | What does the bar-level paint cost — `NS.UpdateAbsorbBar` over three bars from a test closure, without the scheduler? |
  ```
- **AT-80.9** `docs/performance.md:469`

  ```text
  `throttleWindow` default 0.1 s) → `NS.UpdateAbsorbBar` (fanned out over all three units). The
  ```
- **AT-80.9** `docs/module-map.md:694`

  ```text
                                 -- handlers drive all three bars through this
  ```
- **AT-80.9** `docs/module-map.md:752`

  ```text
                         -- NS.Units.LIST into UpdateAbsorbBar(unit) — one pass paints all three
  ```
- **AT-80.9** `docs/message-bus.md:34`

  ```text
  three bars per message — this is what keeps the bus messages payload-free (no "which unit" to
  ```
- **AT-80.9** `docs/settings-panel.md:286`

  ```text
  session paints the bars itself, and the schema's `announce` would otherwise restyle all three.
  ```
- **AT-80.9** `docs/settings-panel.md:353`

  ```text
  dims **one** bar; Master opacity (stored leaf `alpha`) dims all three, and options-ui-§15 forbids
  ```
- **AT-80.9** `docs/schema.md:386`

  ```text
    Appearance page's **Defaults** (all three units) and its Position block's **Reset unit position** (the
  ```
- **AT-80.9** `docs/schema.md:473`

  ```text
  | `alpha` | number | `1.0` | 0 – 1 (step 0.05) | **New.** Addon-wide opacity. **Not** the per-unit `barAlpha`: this one dims all three bars, and `NS.GetBarAlpha` **multiplies** the two so all three paint sites take the
  ```
- **AT-80.10** `docs/smoke-tests.md:313`

  ```text
  - **LAUNCH-3. Right-click opens the options menu.** Right-click → the client's context menu titled `Ka0s Absorb Tracker` with exactly two checkboxes, **Enabled** (ticked) and **Locked** (ticked while locked); no Test m
  ```
- **I-2** `core/Lifecycle.lua:85`

  ```text
  --- leave three bars on screen over an addon that had stopped watching, which is the exact half-down
  ```
- **I-3** `settings/Slash.lua:87`

  ```text
      -- Listed HERE, second and third, rather than down beside `lock`/`toggle`. The player most
  ```

The rest of the module-map 1215 line, past the cut, reads: "The addon adopts ten LibKa0s seams — Core, DebugLog,
Options, Slash, Launcher, Bus, Schema, Perf, Lifecycle and Widgets".

## E-4. Counts behind the doc items

| Item | Command and scope | Result |
|---|---|---|
| AT-80.4 | `git ls-files '*.lua' \| grep -vE '^(libs/\|tests/)' \| xargs grep -nE 'NS\.Debug\(' \| grep -vE '^[^:]+:[0-9]+:\s*--'` (shipped code, comment lines out) | 40 lines in 11 files |
| AT-80.5, AT-80.6 | `grep -oE 'Options[A-Za-z]*\.lua' libs/LibKa0s/LibKa0s.xml` | 26, `Options.lua` included; `OptionsIconChooser.lua` is the 24th |
| AT-80.7 | `grep -nE '^test\(' tests/test_surface_parity.lua` | cases for Core, DebugLog, Options, Slash, Launcher, Bus, Schema, Perf, Lifecycle, Widgets, Sim and Skin |
| AT-80.8 | `gh issue view 26 --json labels,state` | closed, `state:done` |
| AT-80.9 | `core/Units.lua:20` | six units |
| AT-94 | `wc -l docs/ARCHITECTURE.md` | 490 |

The count of LibKa0s majors in the docs (thirty) was checked and is right.
