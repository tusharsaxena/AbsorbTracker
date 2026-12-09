Delta: LibKa0s v1.129.0 -> v1.130.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.130.0 LibKa0s testkit tools` (tag object aef8b29e, commit b59690cd, pushed: `git -C ../LibKa0s ls-remote --tags origin v1.130.0` prints it). Run under Ka0sAddonsCommonTasks `docs/2026-12-09-ADDON_POLISH/` (the P4 re-vendor follow-up), Steps 0 to 8 of `/dev-copilot:wow-revendor-libka0s` 2.13.1, non-interactive: the run lead's rulings stand in for the interview (adopt every candidate `GAPS.md` names for AbsorbTracker in a consumer list, plus any whose value clearly beats its cost), and this run makes no GitHub writes, so a decline worth tracking is a row in the run's `plan-data/side-findings/AbsorbTracker.md`, never an issue.

## Step 0. Pre-flight

Run over the whole roster (`../WowAddonStandards/standards/ADDONS.md`, *In-scope addons*) with Step 0's script: every row reads `ok`. This addon's row:

```
AbsorbTracker  2026-12-08-v1.129.0  base v1.124.1  vendored-before v1.124.1@17aafdb  ok
```

Base correction: none.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `47:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.129.0 (MIT).` The last commit touching either payload, `git log -1 --format=%H -- libs/LibKa0s tests/_kit` -> `17aafdb`, leaves the line at v1.129.0, and `git log --format='%h %s' 17aafdb..HEAD -- CLAUDE.md` is empty. `diff -rq` of the v1.129.0 extract against `libs/LibKa0s` is clean apart from the undeclared icons and `media/sounds/callout` (no `LibKa0s sounds:` line, so none, by the kit's sound carve-out); against `tests/_kit` it is clean. Base **v1.129.0**.

`git -C ../LibKa0s log --oneline v1.129.0..v1.130.0` -> 26 commits (the census follow-ups of v1.129.0, then LG-01 to LG-13 and the LG-REL release commits). `git -C ../LibKa0s diff --stat v1.129.0 v1.130.0` -> 85 files changed, 82285 insertions(+), 1031 deletions(-); most of it is `docs/api/` (the restored v1.129.0 Options page) and tests.

## 3b/3c. Minors

The vendored minors match v1.129.0 file for file (3b, `grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR ...' libs/LibKa0s/*.lua`). Files whose constant moves, from the tag's `LibKa0s.xml` (3c loop); every other file of the 113 is unchanged:

| File | Old | New |
|---|---|---|
| Callout.lua | MINOR 7 | MINOR 8 |
| WaypointArrow.lua | MINOR 3 | MINOR 4 |
| Options.lua | MINOR 40 | MINOR 41 |
| OptionsWidgets.lua | WIDGETS_MINOR 47 | WIDGETS_MINOR 48 |
| OptionsFlow.lua | FLOW_MINOR 3 | FLOW_MINOR 4 |
| OptionsHeader.lua | HEADER_MINOR 1 | HEADER_MINOR 2 |
| OptionsCompose.lua | COMPOSE_MINOR 21 | COMPOSE_MINOR 22 |
| OptionsComposeMaster.lua | MASTER_MINOR 1 | MASTER_MINOR 2 |
| Sim.lua | MINOR 7 | MINOR 8 |
| SimPanel.lua | SIM_PANEL_MINOR 12 | SIM_PANEL_MINOR 13 |
| SimPanelRender.lua | RENDER_MINOR 5 | RENDER_MINOR 6 |

No file is new and none is removed; no `NEEDS_*` floor rises. No file is behind: no cross-major skew.

## 3d. Diffs (before the copy, against the v1.130.0 extract)

- `diff -r --strip-trailing-cr <extract>/LibKa0s libs/LibKa0s`: the eleven files above, plus `Schema.lua` and `SimTimeline.lua` (comments only, no minor) differ; `Only in <extract>/LibKa0s/media/icons` for the undeclared icons and `media/sounds/callout` for the voice packs (both carve-outs working). Nothing `Only in libs/LibKa0s`: nothing removed upstream.
- `diff -rq <extract>/testkit tests/_kit`: `README.md`, `framework.lua`, `prose_lists.lua`, `prose_selftests.lua`, `secrets.lua` differ.
- The byte diffs read the same as the content diffs: no line-ending drift.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v '/libs/' | grep -v '/tests/'`: Launcher (`core/LauncherSetup.lua:79`), Bus (`core/Bus.lua:36`), Env (`core/EnvSetup.lua:62`), Core (`core/CoreSetup.lua:26`), DebugLog (`core/DebugLogSetup.lua:14`), Media (`core/MediaSetup.lua:82`), Lifecycle (`core/Lifecycle.lua:61`), Skin (`core/Database.lua:226`, `:337`, `core/SkinSetup.lua:83`), Widgets (`core/WidgetsSetup.lua:29`), Perf (`core/PerfSetup.lua:16`), Sim (`modules/Sim.lua:192`, `modules/Diagnostics.lua:317`), Options (`settings/OptionsSetup.lua:76`), Slash (`settings/Slash.lua:24`, `settings/Schema.lua:498`), Schema (`settings/Schema.lua:329`). Unchanged from v1.129.0.

The majors that moved and that this addon consumes: **Options** and **Sim**. Callout and WaypointArrow moved and are not consumed (no lookup; their premise did not move this release).

## 3f. Kit revision

`grep -n 'Kit.VERSION' <extract>/testkit/framework.lua tests/_kit/framework.lua` -> 73 against 72. The pairing rule (a consumer taking LibKa0s v1.9.0 or newer takes kit revision 11 or newer in the same commit) is met by construction: both payloads are copied whole in one commit, which is why they move together. No suite here pins `KIT_VERSION` or a `MODULES` minor (`grep -rnE 'MODULES|KIT_VERSION|MINOR' tests --include='*.lua' | grep -v '/_kit/'` finds only `tests/test_loadorder.lua:186`'s presence check of `MODULES.PerfPanel`).

## 3g. Contract delta

Read for Options and Sim, the two majors that moved and are consumed. `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs --exclude-dir=_kit` finds nothing: this addon hands the library no `__Attach` member.

- Options: `diff <(git -C ../LibKa0s show v1.129.0:docs/api/Options/version-40.5.47.3.7.2.9.18.3.1.4.21.1.13.7.5.8.8.12.2.1.2.5.2-docs.md) <(git -C ../LibKa0s show v1.130.0:docs/api/Options/version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.12.2.1.2.5.2-docs.md)`. Two changes under an unchanged surface:
  - **OptionsFlow 4** reports, through `geterrorhandler`, a drawn row with no `subgroup` after a subsection in the same group (new document, *What changed at this version*, lines 20-28). The harness defines no `geterrorhandler`, so a report would pass every suite silently. Checked two ways in a scratch copy carrying the new payload: the whole run with a recording `geterrorhandler` injected (`lua -e "geterrorhandler=..." tests/run.lua`) records no report, and a walk of `NS.SchemaForPage` for General and Appearance, every unit, finds no drawn row without a subgroup after a subsection. **Not a blocker here.**
  - **OptionsComposeMaster 2**'s Test mode row `default = false` reaches only a `testModePath` host. This addon declares none (`settings/General.lua:56`, `lockIsPreview = true`), so nothing moves.
  - **OptionsCompose 22**'s skin tooltip words (LG-05): no test or smoke row here quotes the old words (`grep -rn "this addon's Skin\|Font outline setting\|From skin follows"` over the authored tree finds none).
- Sim: `diff` of `docs/api/Sim/version-7.3.12.5-docs.md` at v1.129.0 against `version-8.3.13.6-docs.md` at v1.130.0. `panel.close` gains `"session"`; `true`/`false` and the default are unchanged, and `modules/Sim.lua` passes no `close`. The H5 refusal is now stated as a MUST over combat, an instance and a group in every host: `modules/Sim.lua:101-113` (`Host.Refusal`) already refuses all three. H7 (three surfaces, no key binding) and H8 (the docked strip, a `sim` diagnostics section) match what the addon ships.

### Blockers

1. **The Options degradation stub misses `RefuseInCombat`.** Options 41 publishes one instance member, `O.RefuseInCombat` (new document, the instance-surface row `RefuseInCombat(kind, subject[, subject2])`, **O41**; old document, line 2649, lists only `O.__combatRefused` as internal). `tests/test_surface_parity.lua` holds the library-absent stub in `settings/OptionsSetup.lua` to the live instance's whole public surface, so the copy turns *parity: the Options stub carries every helper the degraded build can reach* red (`RefuseInCombat is missing (live: function)`, measured in the scratch copy). Fixed in the re-vendor commit: the stub gains `RefuseInCombat`, answering false (no lock exists on a load with no panel), beside the other members.

No other blocker. No signature moved under a host-supplied member.

## 3h. Tags vendored and never recorded

The audit's listing (store horizon `2026-08-25`, both payload paths plus the `CLAUDE.md` rolls) against the bundles' tags: `grep -vxF -f recorded.txt vendored.txt` prints nothing. No span bundle.

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> `48:LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, settings, volume-high.`, the next non-blank line after the provenance line. Kept as it is: v1.130.0 adds no library-drawn icon (the tag's `docs/releasing.md` diff adds no row to *Library-drawn icons are the host's to declare*, and the v1.130.0 `CHANGELOG.md` block names no icon), and no candidate below draws a new catalog name. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop, because a pruned icon still resolves to a path and draws blank.

## 3j. Tests that assume the whole icon folder

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: `tests/test_mediasetup.lua:122` reads `lib.ICONS` only to know the catalog's names, and `:154` opens declared names only; `tests/test_optionssetup.lua:610` opens `info.tga`, which is declared. No blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` -> nothing.
