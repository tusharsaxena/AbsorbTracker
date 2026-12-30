# 02 — Deviations

**Audited against:** Ka0s WoW Addon Standard **v2.153.1**, at `8ccd0e7`. Commands and outputs are in
`03_EVIDENCE.md`.

**Verdict: minor deviations.** Lint, both client profiles of the suite, the frame budgets, complexity,
the vendored copies and the line endings all pass. The two Medium findings are both things that stay
alive after the player disables the addon.

## Counts

- **Headline tally (roots only): 7.** High 0, Medium 2, Low 5, Info 0.
- **Total with `derived from` dependents: 9.** The two dependents are Low.
- **MUST failures: 6 roots, 8 with dependents.** `AT-94` fails a SHOULD only.
- **Info entries: 4**, in neither tally.
- **Recorded deviations accepted: 3** register rows, in neither tally.

## Roots

| ID | Section | Strength | Grade | Deviation | Fix direction |
|---|---|---|---|---|---|
| **AT-100** | `slash-commands-§7` | MUST | **Medium** | **A frame pick in progress survives the stand-down.** *Pick a frame* starts the library's picker (`modules/Attach.lua:245`). `StandDown` (`core/Lifecycle.lua:87-122`) never stops it. Typing `/at disable` during a pick leaves the overlay on screen with its `OnUpdate` running, and the next click still attaches the bar and reopens the settings. The same holds under a performance capture's hold. Nothing is written without a click | Stop the pick from `StandDown` with the library's `FramePickStop`, which exists for this |
| **AT-101** | `slash-commands-§7` | MUST | **Medium** | **The simulator's idle step window stays on screen after disable.** `NS.SimStop` (`modules/Sim.lua:268-273`) acts only on a running session. With the window open and nothing playing, disabling leaves it shown and the *Sim mode* box ticked, on an addon that refuses every start. A running session does stop and hide its window | Hide the step window from `StandDown` whether or not a session runs |
| **AT-102** | `preview-mode` (*The in-game simulator*) | MUST | Low | **The step window is not pinned while a session runs.** The panel descriptor (`modules/Sim.lua:318-326`) passes no `close`, so Escape or the close mark removes the window mid-session. The bars' strips are not certain to stay either: with every bar turned off mid-session, the session runs with nothing on screen to mark it. Low because every bar that does show an invented value carries its strip | `close = "session"` on the descriptor |
| **AT-103** | `automated-tests-§4`, `performance-§10`, anti-pattern #53 | MUST | Low | **Two watch-list entries are past their shelf life.** `tests/test_display.lua` (1184 lines) and `tests/test_schema.lua` (1127) have been "Accepted" for three release runs. The list itself says each is "now owed a fix or a tracked deviation ID" | Peel both under 1000 lines. This row is the tracked ID until then; the watch list should point at it |
| **AT-104** | `performance-§13` | MUST | Low | **Turning the preview and the simulator off is not measured.** The section names "turning either off" as a transition and asks for one scenario per transition. `tests/perf.lua` has `previewStart` (`:764`) and `simStart` (`:782`) and nothing for the ends | Add `previewStop` and `simStop` with ceilings, and name them in `docs/performance.md` |
| **AT-80** | `documentation-§5`, `documentation-§6` | MUST | Low | **Living docs that no longer match the code** (recurring rollup). Eleven items, listed below | One docs pass |
| **AT-94** | `documentation-§3` | SHOULD | Low | **The hub is 490 lines against roughly 400** (recurs; its MUST half is closed). It has grown from the 449 lines the last spill left | Spill the Slash Commands and Event Subscriptions detail to their topic docs, or record the size in the register |

### AT-80 items

1. `docs/ARCHITECTURE.md:155` and `docs/slash-dispatch.md:156` say twenty-two absolute rows. There are 23,
   and the hub's own `:85` says so.
2. `docs/ARCHITECTURE.md:102` counts two pieces of named non-setting state and omits
   `db.global.skinNotice`, which `docs/schema.md:398` names.
3. `docs/testing.md:197` says thirteen icon names. `CLAUDE.md` declares 15.
4. `docs/module-map.md:460` says thirteen `NS.Debug` call sites across five files, and the comment at
   `core/DebugLogSetup.lua:238` says sixteen. There are 40 lines in 11 files.
5. `docs/performance.md:504-505` counts twenty-three attached options files ending at
   `OptionsIconChooser.lua`. The payload has 25, the last two being `OptionsDefaultLine.lua` and
   `OptionsWindowTab.lua`.
6. `docs/settings-panel.md:7` calls the options library "four vendored files". It is 26.
7. `docs/module-map.md:1215` says the addon adopts ten LibKa0s seams. The suite it describes now has parity
   cases for twelve (Sim and Skin are missing from the list).
8. `docs/recorded-decisions.md:163` and `docs/ARCHITECTURE.md:459` call issue #26 stale and owed a relabel.
   It is labeled `state:done`.
9. Three bars or three units, where there are six: `docs/ARCHITECTURE.md:480`, `docs/performance.md:74`
   and `:469`, `docs/module-map.md:694` and `:752`, `docs/message-bus.md:34`,
   `docs/settings-panel.md:286` and `:353`, `docs/schema.md:386` and `:473`.
10. `docs/smoke-tests.md:313` (LAUNCH-3) expects exactly two checkboxes in the launcher menu. *Sim mode* is
    there too.
11. `docs/lifecycle.md`'s *What stands down* list needs the two additions `AT-100` and `AT-101` bring.

## Dependents, outside the headline tally

| ID | Section | Strength | Grade | Deviation |
|---|---|---|---|---|
| **AT-100a** derived from AT-100 | `slash-commands-§7`, step 4 | MUST | Low | The step 4 case (`tests/test_disabled.lua:146`) never starts a pick, so it stays green over the armed `OnUpdate` |
| **AT-101a** derived from AT-101 | `slash-commands-§7`, step 5 | MUST | Low | `shownBars()` (`tests/test_disabled.lua:95`) surveys the bars only, so step 5 cannot see the step window |

## Info

- **I-1.** The debug console's long-frame watch keeps an `OnUpdate` while the addon is disabled, but only
  while debug logging is on. `debug` is live in that state, so this is not filed.
- **I-2.** Comments in the code still say "three bars" in many places (for example
  `core/Lifecycle.lua:85`). The docs are in `AT-80`; the comments can go with the same pass.
- **I-3.** `settings/Slash.lua:87` says `enable` and `disable` are listed second and third. They are now
  fourth and fifth.
- **I-4.** The perf harness's newest release bundle (`20261226-134101`) is 21 commits behind HEAD. The
  figures measured today cross no threshold, and the release run will replace it.

## Recorded deviations accepted

`architecture-§5` (the skin picker's lock restore), `events-frames-taint-§8`'s SHOULD half (16 formatted
chat lines, counted again today at 16) and `localization-§1` (English only). No re-check trigger has fired.
