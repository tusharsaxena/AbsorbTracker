Delta: LibKa0s v1.131.1 -> v1.132.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.132.0 LibKa0s testkit tools` (tag object 438b3a2b, commit 0c70eaf4). The tag is local only: `git -C ../LibKa0s ls-remote --tags origin v1.132.0` prints nothing, and it is pushed only at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/` item RV-AT (branch `feat/2026-12-13-issue-batch`), Steps 0 to 8 of `/dev-copilot:wow-revendor-libka0s` 2.30.0, non-interactive: the run's brief decides adoption (no owner interview) and records declines in this bundle. This run makes no GitHub writes, so no decline is filed as an issue.

## Step 0. Pre-flight (this addon's row)

```
AbsorbTracker  2026-12-10-v1.131.0  base v1.130.1  vendored-before v1.130.1@8b360c5  ok
```

`head -1 docs/revendor/2026-12-10-v1.131.0/01_DELTA.md` -> `Delta: LibKa0s v1.130.1 -> v1.131.0`; `git show 8b360c5^:CLAUDE.md` names v1.130.1. Base correction: none. The other roster rows were not run: this item is one repo of a sweep, and each sibling's re-vendor records its own row.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `47:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.131.1 (MIT).` The last commit touching either payload, `git log -1 --format=%h -- libs/LibKa0s tests/_kit` -> `243db4e` (RV-1311), leaves the line at v1.131.1. The payload today matches the v1.131.1 extract (`diff -rq --strip-trailing-cr <v1.131.1>/LibKa0s libs/LibKa0s` lists only the undeclared icons and the pruned `media/sounds`; `diff -rq --strip-trailing-cr <v1.131.1>/testkit tests/_kit` is empty). Base **v1.131.1**.

`git -C ../LibKa0s log --oneline v1.131.1..v1.132.0` -> 10 commits: `173ca1e1` LK-138, `a5e713a3` LK-137, `b517dfd6` LK-136, `3f6c5604` LK-135, `8a432870` LK-FP, `534096c5` LK-TABS, `05ef2fc2` LK-EUI, `af5e44a2` LK-REV, `9371f3da` LK-TAG (v1.132.0), `0c70eaf4` the release record. `git -C ../LibKa0s diff --stat v1.131.1 v1.132.0 | tail -1` -> 63 files changed, 55913 insertions(+), 101 deletions(-).

## 3b/3c. Minors

3b (`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua`): the vendored minors were v1.131.1's, file for file.

3c (the loop over the tag's `LibKa0s/LibKa0s.xml`), the files that move:

| File | old | new |
|---|---|---|
| `SkinEUI.lua` | `EUI_MINOR = 4` | `EUI_MINOR = 5` |
| `WidgetsHeader.lua` | `HEADER_MINOR = 4` | `HEADER_MINOR = 5` |
| `WidgetsFramePick.lua` | (new) | `FRAMEPICK_MINOR = 1` |
| `OptionsTabs.lua` | `TABS_MINOR = 18` | `TABS_MINOR = 19` |
| `OptionsComposeMaster.lua` | `MASTER_MINOR = 2` | `MASTER_MINOR = 3` |
| `Perf.lua` | `MINOR = 18` | `MINOR = 19` |
| `Sim.lua` | `MINOR = 8` | `MINOR = 9` |

One file is new (`WidgetsFramePick.lua`, after `WidgetsDragPlace.lua` in `LibKa0s.xml`), none is removed, no `NEEDS_*` floor rises, no file is behind: no cross-major skew. `tests/run.lua` loads the library through `Loader.xmlFiles("libs/LibKa0s/LibKa0s.xml")`, not by name, so the new file needed no list edit.

## 3d. Diffs

Before the copy (against the v1.132.0 extract): content and bytes for `LibKa0s` differ in exactly the seven files above plus `LibKa0s.xml`, and `Only in <extract>/LibKa0s: WidgetsFramePick.lua`; otherwise only `Only in <extract>/LibKa0s/media/icons...` and `media/sounds` (undeclared). Nothing `Only in libs/LibKa0s`: nothing removed upstream. `testkit` against `tests/_kit`: `README.md` and `framework.lua` differ, `Only in <extract>/testkit: real_name.lua`.

After the copy, before the prune: `diff -r --strip-trailing-cr` and `diff -r` are empty for both payloads (no line-ending drift).

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v '/libs/' | grep -v '/tests/'`: Bus (`core/Bus.lua:36`), Core (`core/CoreSetup.lua:26`), Skin (`core/Database.lua:226`, `:337`, `core/SkinSetup.lua:83`), DebugLog (`core/DebugLogSetup.lua:14`), Env (`core/EnvSetup.lua:62`), Launcher (`core/LauncherSetup.lua:79`), Lifecycle (`core/Lifecycle.lua:61`), Media (`core/MediaSetup.lua:82`), Perf (`core/PerfSetup.lua:16`), Widgets (`core/WidgetsSetup.lua:29`), Sim (`modules/Diagnostics.lua:317`, `modules/Sim.lua:194`), Options (`settings/OptionsSetup.lua:76`), Schema (`settings/Schema.lua:329`), Slash (`settings/Schema.lua:498`, `settings/Slash.lua:24`). Unchanged from v1.131.0. Every moved major (Options, Widgets, Skin, Perf, Sim) is consumed here.

## 3f. Kit revision

`grep -n 'Kit.VERSION' <extract>/testkit/framework.lua tests/_kit/framework.lua` -> 75 and 74. The pairing rule (LibKa0s v1.9.0 or newer travels with kit revision 11 or newer in one commit) is met by construction, both payloads copied whole. No suite pins `KIT_VERSION` or any moved minor (`grep -rnE 'KIT_VERSION|TABS_MINOR|MASTER_MINOR|HEADER_MINOR|EUI_MINOR|MODULES\.(OptionsTabs|OptionsComposeMaster|WidgetsHeader|SkinEUI|Sim|Perf)' tests --include='*.lua' | grep -v '/_kit/'` finds nothing), so nothing re-pins for the numbers.

## 3g. Contract delta

Read for the consumed moved majors:

- **Options, OptionsComposeMaster 2 -> 3** (`docs/api/Options/version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.13.3.1.2.5.2-docs.md` -> `version-41.5.48.4.7.2.9.19.3.2.4.22.3.13.7.5.8.8.13.3.1.2.5.2-docs.md`): the `lockIsPreview` *Lock frame* tooltip (`LibKa0s/OptionsComposeMaster.lua:49` at v1.131.1, `:52` at v1.132.0) adds "or your own content". This addon passes `lockIsPreview = true` (`settings/General.lua`), so its Lock frame tooltip changes words, and `tests/test_schema.lua`'s *item 020: the Appearance and Master controls words* pinned the old sentence byte for byte. See Blockers.
- **Options, OptionsTabs 18 -> 19**: `muted = true` on a tab spec is opt-in; no field moves for a host that passes none. Nothing here passes it.
- **Widgets, WidgetsHeader 4 -> 5 and WidgetsFramePick 1 (new)**: `HeaderButtons`' `spec.minimize` and `W.Fold` are opt-in; this addon owns no titled window and builds no `HeaderButtons` (`grep -rn HeaderButtons --include='*.lua' core modules settings` finds nothing). `W.FramePick` and its readers are new surfaces (Step 5). `core/WidgetsSetup.lua`'s degradation stub carries only the members the addon reaches (`tests/test_surface_parity.lua` derives that set from the source), so `Fold` and the ten frame-pick members join it only when a caller does (AT-6 in this run).
- **Skin, SkinEUI 4 -> 5**: `S.Checkbox` under `eui` passes `borderInset` and `hover` through. This addon calls no `S.Checkbox` with either (`grep -rn 'borderInset\|S.Checkbox' --include='*.lua' core modules settings` finds nothing).
- **Perf 18 -> 19**: the record's `context.client`, and `ContextLines` leads with a `client:` line. No suite here counts the report's or the start ack's context lines or matches a Forever `who:` line (the gate stayed green on the perf suites).
- **Sim 8 -> 9**: `SAMPLE_YOU`, `SampleYou`, `SampleYouAs`, lib-level data and readers; no session, panel, verb or strip path moves. `modules/Sim.lua`'s library-absent stub is a session stand-in, not a stub of the Sim library table, so it owes none of the three.

`grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs --exclude-dir=_kit` finds nothing.

### Blockers

- **The Lock frame preview sentence (OptionsComposeMaster minor 3).** `tests/test_schema.lua:886-888` pinned "...shows placeholder content, so it can be seen and placed...", red on the copy. Fixed in the re-vendor commit: the case re-pins the new sentence, with a comment naming the minor. `docs/settings-panel.md` and smoke PANEL-3 paraphrase the sentence ("unlocking shows placeholder content and is the addon's test mode"), which stays true, so neither moved.

## 3h. Tags vendored and never recorded

The listing (store horizon `2026-08-25`, both payload paths plus the `CLAUDE.md` rolls) against the bundles' tags: `grep -vxF -f recorded.txt vendored.txt` -> `v1.131.1` (vendored by `243db4e`, RV-1311, with no bundle). Back-filled as `../2026-12-13-v1.131.1-v1.131.1/`.

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> `48:LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, settings, volume-high.`, the next non-blank line after the provenance line. Kept, decided by this run (no owner interview): the tag's `docs/releasing.md` table *Library-drawn icons are the host's to declare* adds no row this addon reaches, and the v1.132.0 `CHANGELOG.md` names only `minimise` and `expand`, which `HeaderButtons` draws for a host passing `spec.minimize` (none here). No `LibKa0s sounds:` line, so the prune removes every voice pack, as before. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop.

## 3j. Tests that assume the whole icon folder

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: `tests/test_optionssetup.lua:610-611` opens `info.tga` (declared); `tests/test_mediasetup.lua:122` builds a name set from `lib.ICONS`, and `:154` opens only declared names. Not a blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` finds nothing.
