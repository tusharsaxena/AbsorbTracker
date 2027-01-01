# Test and sim mode re-look 2026-12-30: fix list

The sample data is current and needed no change. Two documentation rows are fixed in this run. Two rows change what
the addon draws or what a player can click, so they wait for the owner.

| ID | Priority | Gap | Fix kind | Files | Test | Smoke | Clients | Outcome |
|---|---|---|---|---|---|---|---|---|
| TS-1 | **P1** | The step window has a close mark and closes on Escape while a session runs (`modules/Sim.lua:318`). Close it and turn every bar off, and a session runs with nothing on screen to say so (O3) | standard finding (preview-mode, *The in-game simulator*) | `modules/Sim.lua`, `tests/test_sim.lua`, `docs/smoke-tests.md` | the window's name is out of `UISpecialFrames` during a session and back when idle | SIM-3 and SIM-5 reworded and run again | both | **Left for later** |
| TS-2 | P3 | SIM-4, still unrun, asked for behavior the addon no longer has: `/at unlock` ending the sim, and a strip flush on the bar that takes no mouse. SIM-7 and SIM-17 replaced both, so the owner would have failed a correct build | smoke | `docs/smoke-tests.md` | none, prose | SIM-4 | both | Fixed |
| TS-3 | P3 | `docs/module-map.md` listed three scenarios and left out `healabsorb`, its refusal and the per-kind tracks | doc | `docs/module-map.md` | none, prose | none | both | Fixed |
| TS-4 | P2 | A bar turned on, or given another Bar maximum, during a session is not painted until the next step (O2). While paused or on the last step it stays wrong under a SIM strip; a bar never painted since login should read full with no number (`modules/Bar.lua`, `NS.CreateBar`) | render change | `modules/Sim.lua`, `tests/test_sim.lua` | turning Target on mid-session paints the current step at once | one new SIM row | both | **Left for later** |

## Left for later, and why

- **TS-1** changes what the player can click. Question id `SIM:2026-12-30:TS-1`. It is the same one-line change as the
  audit's **AT-102** (`docs/audits/2026-12-30/`), so one answer covers both. The audit graded it Low and not
  blocking. Here it is a P1, because it is a MUST on the sim's marker, and an open P1 blocks a release
  (releasing-§2.B15).
- **TS-4** changes what the bars draw. Question id `SIM:2026-12-30:TS-4`. Found by reading `paintHold`
  (`settings/Slash.lua:329`), which paints only when a step plays, and confirmed by the probe in `01_INVENTORY.md`.

## Side findings, left alone

- **SF-B (carried).** A stand-down stops a session with the reason `"preview"`, where the Sim document asks for
  `"standDown"`.
- **SF-D (carried).** The diagnostics report prints a bar's raw `IsShown`, so one fading out reads `shown=true`.
- **Follow-up.** If the settings review's amount format (D-3, `docs/settings/2026-12-30/`) is built, the sim and the
  value hold must draw the chosen form too.

## Upstream items and deferred carry-overs

None.
