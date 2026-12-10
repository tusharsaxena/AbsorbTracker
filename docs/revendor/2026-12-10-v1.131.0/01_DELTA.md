Delta: LibKa0s v1.130.1 -> v1.131.0

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.131.0 LibKa0s testkit tools` (tag object 503b26c7, commit 1eb4f011). The tag is local only: `git -C ../LibKa0s ls-remote --tags origin v1.131.0` prints nothing, and it is pushed only at the run's finalize. Run under Ka0sAddonsCommonTasks `docs/2026-12-10-PERF_FINDINGS_REMEDIATION/` item PF-RV-AT (branch `feat/2026-12-10-perf-findings`), Steps 0 to 8 of `/dev-copilot:wow-revendor-libka0s` 2.14.0, non-interactive: the run's brief adopts only what the run needs (PF-LK-01, -02, -04, all class A here) and records every other candidate as declined in this bundle. This run makes no GitHub writes, so no decline is filed as an issue.

## Step 0. Pre-flight (this addon's row)

```
AbsorbTracker  2026-12-10-v1.130.1  base v1.130.0  vendored-before v1.130.0@6a7eb80  ok
```

`head -1 docs/revendor/2026-12-10-v1.130.1/01_DELTA.md` -> `Delta: LibKa0s v1.130.0 -> v1.130.1`; `git show 6a7eb80^:CLAUDE.md` names v1.130.0. Base correction: none. The other roster rows were not run: this item is one repo of a sequential sweep, and each sibling's re-vendor records its own row.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `47:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.130.1 (MIT).` The last commit touching either payload, `git log -1 --format=%H -- libs/LibKa0s tests/_kit` -> `6a7eb80` (SF-RV), leaves the line at v1.130.1. The payload today matches the v1.130.1 extract (`diff -rq --strip-trailing-cr <v1.130.1>/LibKa0s libs/LibKa0s` lists only the undeclared icons and `media/sounds: callout`; `diff -rq --strip-trailing-cr <v1.130.1>/testkit tests/_kit` is empty). Base **v1.130.1**.

`git -C ../LibKa0s log --oneline v1.130.1..v1.131.0` -> 7 commits: `247cee3e` PF-LK-01, `075790de` PF-LK-02, `75db4188` PF-LK-04, `889da520` PF-LK-04 review fix, `7b1687f1` PF-LK-02 review fix, `034cfdcb` PF-LK-03 (v1.131.0), `1eb4f011` the release record. `git -C ../LibKa0s diff --stat v1.130.1 v1.131.0` -> 32 files changed, 41525 insertions(+), 79 deletions(-). Under `LibKa0s/` only `Perf.lua`, `TooltipBlock.lua`, `OptionsSkinPicker.lua` and `OptionsSkinPickerQueue.lua` change; nothing under `testkit/` changes.

## 3b/3c. Minors

3b (`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua`): the vendored minors are v1.130.1's, file for file.

3c (the loop over the tag's `LibKa0s/LibKa0s.xml`), the files that move:

| File | old | new |
|---|---|---|
| `TooltipBlock.lua` | `MINOR = 2` | `MINOR = 3` |
| `OptionsSkinPicker.lua` | `PICKER_MINOR = 12` | `PICKER_MINOR = 13` |
| `OptionsSkinPickerQueue.lua` | `QUEUE_MINOR = 2` | `QUEUE_MINOR = 3` |
| `Perf.lua` | `MINOR = 17` | `MINOR = 18` |

No file is new, none is removed, no `NEEDS_*` floor rises, no file is behind: no cross-major skew. The v1.131.0 `CHANGELOG.md` block says the same ("No payload file is added, no major is new, and no `NEEDS_*` floor rises").

## 3d. Diffs (before the copy, against the v1.131.0 extract)

- Content (`diff -r --strip-trailing-cr`) and bytes (`diff -r`) for `LibKa0s`: the four files above differ; otherwise only `Only in <extract>/LibKa0s/media/icons...` (the undeclared icons) and `Only in <extract>/LibKa0s/media/sounds: callout` (no `LibKa0s sounds:` line means none). Nothing `Only in libs/LibKa0s`: nothing removed upstream. No line-ending drift.
- `testkit` against `tests/_kit`: empty in both readings.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua' | grep -v '/libs/' | grep -v '/tests/'`: Bus (`core/Bus.lua:36`), Core (`core/CoreSetup.lua:26`), Skin (`core/Database.lua:226`, `:337`, `core/SkinSetup.lua:83`), DebugLog (`core/DebugLogSetup.lua:14`), Env (`core/EnvSetup.lua:62`), Launcher (`core/LauncherSetup.lua:79`), Lifecycle (`core/Lifecycle.lua:61`), Media (`core/MediaSetup.lua:82`), Perf (`core/PerfSetup.lua:16`), Widgets (`core/WidgetsSetup.lua:29`), Sim (`modules/Diagnostics.lua:317`, `modules/Sim.lua:194`), Options (`settings/OptionsSetup.lua:76`), Schema (`settings/Schema.lua:329`), Slash (`settings/Schema.lua:498`, `settings/Slash.lua:24`). Unchanged from v1.130.1. Of the moved majors this addon consumes **Perf** and **Options** (its skin picker, `core/SkinSetup.lua`). It does not consume **TooltipBlock** (`grep -rn TooltipBlock --include='*.lua' . | grep -v '/libs/\|/_kit/'` finds nothing).

## 3f. Kit revision

`grep -n 'Kit.VERSION' <extract>/testkit/framework.lua tests/_kit/framework.lua` -> 74 and 74. The pairing rule (LibKa0s v1.9.0 or newer travels with kit revision 11 or newer in one commit) is met by construction, both payloads copied whole. No suite pins `KIT_VERSION`.

## 3g. Contract delta

Read for the consumed moved majors, Perf and Options:

- **Perf 17 -> 18** (`docs/api/Perf/version-17.1.1.14-docs.md` -> `version-18.1.1.14-docs.md`): `P.FormatReport` adds `(no bucket fired)` under the bucket header for an empty bucket table. Output-only, no member, argument or record field moves. No suite here pins a report line count (`grep -rnE 'no bucket fired|MODULES' tests --include='*.lua' | grep -v '/_kit/'` finds only `tests/test_loadorder.lua:185-186`, which reads `MODULES.PerfPanel`'s presence).
- **Options key ...8.8.12.2.1.2.5.2 -> ...8.8.13.3.1.2.5.2** (OptionsSkinPicker 13, OptionsSkinPickerQueue 3): every player close of the skin picker now calls `settleDefault` after the put-back and before `spec.onClose`; `O.HideSkinPicker()` marks the record quiet and settles nothing. `settleDefault` reads `spec.get` again and acts only when it answers no skin (nil, "", not a string). This addon's `spec.get` is `NS.SkinChoice` (`core/SkinSetup.lua:123-125`), which answers `stored("skin.skin") or NS.DEFAULT_SKIN`, never nil, so the settle is always a no-op here and the host's call order is unchanged: its `onClose` (`pickerClosed`, `core/SkinSetup.lua:229-233`) still runs once per player close, and its own close (`NS.HideSkinPicker`) still settles nothing, which is what it wanted already (a profile switch mid-close). No host-supplied member's call site moved in a way this host depends on.

`grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs --exclude-dir=_kit` finds nothing.

### Blockers

None.

## 3h. Tags vendored and never recorded

The listing (store horizon `2026-08-25`, both payload paths plus the `CLAUDE.md` rolls) against the bundles' tags: `grep -vxF -f recorded.txt vendored.txt` prints nothing. No span bundle.

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> `48:LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, settings, volume-high.`, the next non-blank line after the provenance line. Kept: the tag's `docs/releasing.md` diff adds no row to *Library-drawn icons are the host's to declare*, and the v1.131.0 `CHANGELOG.md` block names no icon. No `LibKa0s sounds:` line, so the prune removes every voice pack, as before. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop.

## 3j. Tests that assume the whole icon folder

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: `tests/test_optionssetup.lua:610-611` opens `info.tga` (declared); `tests/test_mediasetup.lua:122` builds a name set from `lib.ICONS`, and `:154` opens only declared names. Not a blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` finds nothing.
