# Notes: gap-triage consumer items and the standards refresh (2026-12-09)

Written 2026-12-09 by the LG consumer pass of the 2026-12-09 addon polish (Ka0sAddonsCommonTasks
`docs/2026-12-09-ADDON_POLISH/GAPS.md`), on `feat/2026-12-09-addon-polish`, after standard v2.129.0
and LibKa0s v1.130.0. Nothing pushed, no GitHub write. This run's own `docs/test-sim/2026-12-09/`
(ledger closed, *Finish* written) and `docs/settings-rework/2026-12-09/` (every ledger step `done`)
bundles have ended, so they are frozen (documentation-§3 from v2.129.0), and this pass records its
outcomes here instead.

## Per-item outcome

Every GAPS cluster whose consumer list or member rows name AbsorbTracker, plus the *Late rows* table.

| Gap | Consumer note for this addon | Outcome |
|---|---|---|
| G-02 (late row, joined) | The Sim API document still said slash-only (H7/C.11), "never a schema row" and an old H8 marker | Done by the re-vendor (class A, 02_CANDIDATES.md). LG-01 corrected the document. The re-read finds nothing to change here: `modules/Sim.lua` `Host.Refusal` refuses combat, an instance and a group (H5); the `sim` verb, the launcher entry and the Master-controls box are the three surfaces (H7); `docs/debug.md:90` cites H8 for the `sim` diagnostics section. No addon doc copied the stale library text (a grep for *slash-only* and *never a schema row* outside the frozen stores finds nothing). |
| G-03 | Other simulator hosts: no action unless one wants the instance/group waiver | Nothing owed. The waiver is not taken: the addon keeps all three refusals (`modules/Sim.lua`, `Host.Refusal`). |
| G-06 | Remove the logged tension from `docs/settings-rework/2026-12-09/02_PROPOSAL.md` row 161 (or note it resolved by v2.129.0); keep the Size/Position subsections | Done, as far as live text goes. That bundle is frozen, so row 161 (and `03_PLAN.md:41`, `APPROVAL.md:23`) stays as written; this note is the resolution side finding S-5 asked for. v2.129.0's options-ui-§7 two-subject case allows *Size* then *Position* under *Size and position*, and options-ui-§16 now says so. The subsections stay. The `settings/Appearance.lua` header comment, which still called them a logged §7/§16 clash, now cites the two-subject case (`bfdc92f`). |
| G-11 | Pick up the fix on re-vendor; check the test-mode set is value-based; add a *Reset all settings ends test mode* case | Done by the re-vendor: B2, `2dbc918`. The addon declares no `testModePath` (unlocking is its preview), so the case pins what the reset does to the lock instead. It returns `locked` to its shipped default, which is unlocked, so the reset starts the preview. The open question is side finding S-6. |
| G-23 | Pick up kit 73; name both stores in the Documentation map's out-of-scope sentence | Done. Kit 73 arrived in `c0bf207`, and B3, `cbcc43c`, added `docs/settings-rework/` beside `docs/test-sim/` (`docs/ARCHITECTURE.md:356`). There was no local skipDirs waiver to retire. |
| G-36 | Check whether the Unit-picker block hand-builds the same bridge | It did. Done by the re-vendor: B4, `82a18ea`, draws the block into `O.PageHeader{ layout = "Flow" }`'s library group. Smoke LOOK-3, LOOK-19 and SKIN-8 are owed. |
| G-37 | Sweep settings-page StaticPopups at re-vendor | Done by the re-vendor: B1, `892b6d2`. *Reset all settings* (the one popup) refuses in combat through `O.RefuseInCombat`, on the press and on `OnAccept`. Smoke PANEL-12 is owed. |
| G-46 | None (declined) | Nothing owed by the ruling. The live text still said "options-ui-§7 lets only a leading master switch sit unheaded" and "the standard names no heading for a performance knob, so *Performance* is this addon's word until it does". `docs/settings-panel.md` and the `settings/General.lua` header now say *governing row* (v2.129.0's U-05b) and that the heading's name is free by design (`bfdc92f`). The subgroup stays `Performance`. |
| G-47 | Re-vendor LibKa0s v1.130.0; no host edit | Done by the re-vendor (class A). The composed tooltips on Appearance's Fill and Text blocks name *the General page > Skin*. No test or smoke row quoted the old words. |
| G-48 (late row) | Standard: the simulator refusal under the unlock-is-preview Exception | Done. v2.129.0 rules that an unlocked display is not refused under the Exception (preview-mode, *The in-game simulator*). `Host.Refusal` already allows it, and its comment now cites the ruling (`bfdc92f`). This closes test-sim TS-8, which that frozen ledger left at `P4`. |

No new side-findings row: S-5's resolution is the G-06 row above, and S-6 stays open for an owner
ruling.

## Standards refresh (`/dev-copilot:wow-revendor-standards`, this repo only)

- Standard resolved: **v2.129.0, 2026-12-09**, from the run branch
  (`https://raw.githubusercontent.com/tusharsaxena/WowAddonStandards/feat/2026-12-09-addon-polish`;
  v2.129.0 is not on `master` yet). `STANDARDS.md` plus the 32 section files its Sections list links
  were fetched with `curl -fsSL`.
- 3a, the three-place reference: the TOC `## X-Standard:` URL (`AbsorbTracker.toc:12`), the bare
  README badge (`README.md:6`) and the `CLAUDE.md` *Standards compliance (read first)* block (with
  stop-and-flag and the two-way classification) all match documentation-§6. No edit. None of them
  carries a version, and none should.
- 3b sweep: `grep -rEn '§[0-9]+\.[0-9]' . --exclude-dir=.git --exclude-dir=libs --exclude-dir=_kit
  --exclude-dir=audits --exclude-dir=reviews --exclude-dir=automated-tests` gives 3 hits, all inside
  the frozen `docs/test-sim/2026-12-09/` bundle (`02_COVERAGE.md:3`, `:132`, `03_FIX_LIST.md:32`).
  They cite that bundle's own `01_INVENTORY.md` sections, not the standard, and are left as they are.
  A range check of every `filename-§N` in the tracked tree outside `libs/`, `tests/_kit/` and the
  three frozen stores against the fetched heading counts found no out-of-range or malformed citation.
  The only unknown name was the `filename-§N` placeholder (`CLAUDE.md:19` and line 6 of both quirks
  blocks), which is notation, not a citation. No code or config hit.
- 3c: the root set is `README.md`, `CLAUDE.md`, `DEPENDENCIES.md` and `LICENSE`. The `docs/` canonical
  trio, the five verification-and-record docs (`test-cases.md`, `performance.md`,
  `perf-analysis/README.md`, `automated-tests/README.md`, `automated-tests/RESULTS.md`) and the six
  Tier 1 docs are all present. There is no `complexity.md`, `file-index.md`, `conventions.md` or
  `agent-context.md`.
- 3d: Clients is `retail+forever` (from `roster_clients.py`), so the addon carries both
  `docs/midnight-quirks.md` and `docs/forever-quirks.md`. Each vendored block was already
  byte-identical (CR stripped) to v2.129.0's `client-quirks` and `forever-quirks`, so the refresh
  moves only the stamps, v2.127.0 -> v2.129.0. Nothing new was promoted, so nothing was pruned, and no
  own-section entry is misfiled.
- 3e: there is no `docs/agent-context.md`.
- 3f: the gate statements in `docs/testing.md` (*The green gate* and its checkpoint table) and
  `docs/automated-tests/README.md` (*What gates, and what only records*) already name the commit and
  release checkpoints. No edit. The `docs/automated-tests/RESULTS.md` lead-in is written by the
  runner, so this sweep does not touch it.
- 3g: `.gitattributes` is byte-identical to line-endings-§5's client body. Worktree stragglers: 0, from
  the line-endings-§7 check command. No renormalization was run.
