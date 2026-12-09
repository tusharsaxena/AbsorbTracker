Delta: LibKa0s v1.130.0 -> v1.130.1

Recorded before the copy. Payload taken from the tag, never the sibling tree: `git -C ../LibKa0s archive v1.130.1 LibKa0s testkit tools` (tag object 871239e8, commit 0fb3ee3e, pushed: `git -C ../LibKa0s ls-remote --tags origin v1.130.1` prints `871239e8ba0c0380a5b6a9b85906fbc7042b695f refs/tags/v1.130.1`). Run under Ka0sAddonsCommonTasks `docs/2026-12-09-ADDON_POLISH/` side findings (branch `feat/2026-12-10-side-findings`), Steps 0 to 8 of `/dev-copilot:wow-revendor-libka0s` 2.13.1, non-interactive: the run lead decides on the owner's behalf, and this run makes no GitHub writes, so a decline would be recorded in this bundle, never as an issue.

## Step 0. Pre-flight

Run over the whole roster (`../WowAddonStandards/standards/ADDONS.md`, *In-scope addons*) with Step 0's script. This addon's row:

```
AbsorbTracker  2026-12-09-v1.130.0  base v1.129.0  vendored-before v1.129.0@c0bf207  ok
```

Base correction: none. Every other roster row reads `ok` except AuraMaster, CombatTrail, DropWatcher, MultiMeters and PanelMaster, whose newest folder is a `2026-12-10-v1.130.1` bundle being written by a concurrent re-vendor of the same tag, not yet committed (blank base, or no re-vendor commit to find yet). Those rows describe in-flight work in other repos, not a misstated base, and are not this addon's to correct.

## 3a. Base

`grep -n '[Bb]undles' CLAUDE.md` -> `47:Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.130.0 (MIT).` The last commit touching either payload, `git log -1 --format=%H -- libs/LibKa0s tests/_kit` -> `c0bf207`, leaves the line at v1.130.0 (`git show c0bf207:CLAUDE.md | grep -oE 'Bundles ...'`), and `git log --format='%h %s' c0bf207..HEAD -- CLAUDE.md` is empty. Base **v1.130.0**.

`git -C ../LibKa0s log --oneline v1.130.0..v1.130.1` -> 3 commits: `67f4cb8f` (kit revision 74, the runner reads perf rows wider than five columns), `8fbfb952` (v1.130.1), `0fb3ee3e` (the release record). `git -C ../LibKa0s diff --stat v1.130.0 v1.130.1` -> 22 files changed, 35436 insertions(+), 46 deletions(-). Nothing under `LibKa0s/` changes; under `testkit/` only `README.md`, `framework.lua` and `run-automated-tests.sh` change. The rest is the library's own release bundle, docs and tests.

## 3b/3c. Minors

3b (`grep -hoE 'local (MAJOR, )?[A-Z_]*MINOR *= *("[^"]+", *)?[0-9]+' libs/LibKa0s/*.lua`): the vendored minors are v1.130.0's, file for file.

3c (the loop over the tag's `LibKa0s/LibKa0s.xml`, 113 files): **no file's constant moves.** No file is new, none is removed, no `NEEDS_*` floor rises, and no file is behind: no cross-major skew. The v1.130.1 `CHANGELOG.md` block says the same (`CHANGELOG.md:17` at the tag: "every file at its v1.130.0 minor, and the test kit at revision **74**. No payload file changes, no major is new, and no `NEEDS_*` floor rises.").

## 3d. Diffs (before the copy, against the v1.130.1 extract)

- `diff -r --strip-trailing-cr <extract>/LibKa0s libs/LibKa0s`: no `.lua`, `.xml` or other file differs. Only `Only in <extract>/LibKa0s/media/icons...` lines (1647, the undeclared icons) and `Only in <extract>/LibKa0s/media/sounds: callout` (no `LibKa0s sounds:` line, so none, by the kit's sound carve-out). Both carve-outs working. Nothing `Only in libs/LibKa0s`: nothing removed upstream.
- `diff -r <extract>/LibKa0s libs/LibKa0s` (bytes) reads the same: no line-ending drift.
- `diff -r --strip-trailing-cr <extract>/testkit tests/_kit`: `README.md`, `framework.lua` (`Kit.VERSION` 73 -> 74), `run-automated-tests.sh` (the perf row reader) differ. `diff -rq` (bytes) names the same three files.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' . --include='*.lua'`, outside `libs/` and `tests/`: Bus (`core/Bus.lua:36`), Launcher (`core/LauncherSetup.lua:79`), Core (`core/CoreSetup.lua:26`), Skin (`core/Database.lua:226`, `:337`, `core/SkinSetup.lua:83`), DebugLog (`core/DebugLogSetup.lua:14`), Env (`core/EnvSetup.lua:62`), Media (`core/MediaSetup.lua:82`), Lifecycle (`core/Lifecycle.lua:61`), Widgets (`core/WidgetsSetup.lua:29`), Perf (`core/PerfSetup.lua:16`), Sim (`modules/Diagnostics.lua:317`, `modules/Sim.lua:194`), Options (`settings/OptionsSetup.lua:76`), Slash (`settings/Slash.lua:24`, `settings/Schema.lua:498`), Schema (`settings/Schema.lua:329`). Unchanged from v1.130.0 apart from `modules/Sim.lua`'s lookup line (192 -> 194, the addon's own edits).

## 3f. Kit revision

`grep -n 'Kit.VERSION' <extract>/testkit/framework.lua tests/_kit/framework.lua` -> 74 against 73. The pairing rule (a consumer taking LibKa0s v1.9.0 or newer takes kit revision 11 or newer in the same commit) is met by construction: both payloads are copied whole in one commit, which is why they move together. No suite here pins `KIT_VERSION` (`grep -rnE 'KIT_VERSION|Kit.VERSION' tests --include='*.lua' | grep -v '/_kit/'` finds nothing), so nothing re-pins.

Revision 74 changes how `run-automated-tests.sh` reads perf scenario rows: five-column rows read as before, wider all-numeric rows now count (`docs/api/testkit/version-74-docs.md:19-30` at the tag). This addon's `tests/perf.lua:369` prints five columns (`scenario`, `iters`, `ms/iter`, `api/iter`, `bytes/iter`), so its record is unchanged; its last bundle (`docs/automated-tests/20261209-184144/`) already reports 8 scenarios.

## 3g. Contract delta

No LibStub minor moved (3c), so no consumed major has a new API document to diff, and no surface changed under an unchanged signature. `grep -rn '__Attach[A-Za-z]*' . --include='*.lua' --exclude-dir=libs --exclude-dir=Libs --exclude-dir=_kit` finds nothing: this addon hands the library no `__Attach` member. The kit's document moves 73 -> 74; its *Moving to revision 74* section (`docs/api/testkit/version-73-docs.md`, appended at the tag) asks only for the whole-folder copy and a `KIT_VERSION` re-pin, which this addon does not have.

### Blockers

None.

## 3h. Tags vendored and never recorded

The audit's listing (store horizon `2026-08-25`, both payload paths plus the `CLAUDE.md` rolls) against the bundles' tags: `grep -vxF -f recorded.txt vendored.txt` prints nothing. No span bundle.

## 3i. The icon declaration

`grep -n 'LibKa0s icons:' CLAUDE.md` -> `48:LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, settings, volume-high.`, the next non-blank line after the provenance line. Kept as it is: v1.130.1 adds no library-drawn icon (the tag's `docs/releasing.md` diff adds no row to *Library-drawn icons are the host's to declare*, and the v1.130.1 `CHANGELOG.md` block names no icon), and there is no candidate to draw a new name. No `LibKa0s sounds:` line, so the prune removes every voice pack, as at v1.130.0. Hand lists have drifted before (KickCD `tests/test_mediasetup.lua:28`, WhatGroup `tests/test_mediasetup.lua:19`); the owner's in-client smoke is the backstop, because a pruned icon still resolves to a path and draws blank.

## 3j. Tests that assume the whole icon folder

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests --include='*.lua' | grep -v '/_kit/'`: `tests/test_optionssetup.lua:610-611` opens `info.tga`, which is declared; `tests/test_mediasetup.lua:122` builds a name set from `lib.ICONS` to validate declared names, and `:154` opens only declared names. No whole-catalog loop and no undeclared-file assertion. Not a blocker.

## Dead stub mirrors

`grep -rn '__releaseChrome' . --include='*.lua' --exclude-dir=libs --exclude-dir=_kit` finds nothing.
