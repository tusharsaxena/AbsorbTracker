Delta: LibKa0s v1.138.0 -> v1.139.0

Re-vendor run FU-RV-AbsorbTracker (Ka0sAddonsCommonTasks `docs/2026-12-22-IR_FOLLOWUPS/`), 2026-12-22.
Tag v1.139.0 at LibKa0s commit d4f23162, local only (`git -C ../LibKa0s ls-remote --tags origin v1.139.0` prints nothing).
Payload taken from the tag: `git -C ../LibKa0s archive v1.139.0 LibKa0s testkit tools | tar -x -C <scratch>/x`.

## Step 0: pre-flight

Newest single-tag bundle `2026-12-22-v1.138.0`, line 1 `Delta: LibKa0s v1.137.0 -> v1.138.0`. The commit that
rolled the provenance line to v1.138.0 (`0fa9202`) has v1.137.0 at its parent
(`git show 0fa9202^:CLAUDE.md | grep -oE 'Bundles \[LibKa0s\]\([^)]*\) v[0-9.]+'`). Base agrees: ok.

## 3a. Claimed version, the delta base

`grep -n '[Bb]undles' CLAUDE.md` -> `48: Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.138.0 (MIT).`
The last payload commit (`git log -1 -- libs/LibKa0s tests/_kit`) is `0fa9202`, whose line names v1.138.0.

Payload check: `git -C ../LibKa0s archive v1.138.0 LibKa0s testkit | tar -x -C <scratch>/claimed`, then
`diff -rq <scratch>/claimed/LibKa0s libs/LibKa0s` shows only what the declarations pruned (undeclared icons, the
voice packs, the seven `LibKa0sForever.xml` files), and `diff -rq <scratch>/claimed/testkit tests/_kit` is clean.
Base v1.138.0.

`git -C ../LibKa0s log --oneline v1.138.0..v1.139.0`: 10 commits (FU-LK-VB, FU-LK-POOL, FU-LK-KEEP, FU-LK-163,
FU-LK-TIPFONT, FU-LK-REV, FU-LK-REL x3, and the merge of the v1.138.0 run branch).

## 3b. Actual version

Every vendored file's minor matched the v1.138.0 payload (the payload diff above is clean). No disagreement.

## 3c. Per-file minor delta (files listed by the tag's LibKa0s.xml and LibKa0sForever.xml)

Command: the spec's loop over both aggregates, printing only rows that moved.

| File | old | new |
|---|---|---|
| TooltipBlock.lua | MAJOR, MINOR = "LibKa0s-TooltipBlock-1.0", 4 | MAJOR, MINOR = "LibKa0s-TooltipBlock-1.0", 5 |
| TooltipBlockRoles.lua | ROLES_MINOR = 1 | ROLES_MINOR = 2 |
| WidgetsReorder.lua | REORDER_MINOR = 8 | REORDER_MINOR = 9 |
| WidgetsReorderPool.lua | POOL_MINOR = 1 | POOL_MINOR = 2 |
| WidgetsVirtualBand.lua | BAND_MINOR = 1 | BAND_MINOR = 2 |
| ExportWindow.lua | WINDOW_MINOR = 3 | WINDOW_MINOR = 4 |
| ExportChat.lua |  | CHAT_MINOR = 1 |
| OptionsTabbed.lua | TABBED_MINOR = 5 | TABBED_MINOR = 6 |

New file: ExportChat.lua (after ExportWindow.lua in LibKa0s.xml). No cross-major skew: the whole folder is copied.

## 3d. Diffs

After the whole copy and before the prune: `diff -r --strip-trailing-cr <scratch>/x/LibKa0s libs/LibKa0s` and the
same for `testkit` / `tests/_kit` both empty; the byte diffs are empty too. After the prune, the only differences are
the undeclared icons, the voice packs (no `LibKa0s sounds:` line means none) and the seven files of
`LibKa0sForever.xml` (`forever: no`). No `Only in libs/LibKa0s` line: nothing removed upstream.

## 3e. Consumption map

`grep -rnoE 'LibStub\("LibKa0s-[A-Za-z]+-1\.0", true\)' --include='*.lua' --exclude-dir=libs --exclude-dir=tests .`:
Bus (core/Bus.lua:36), Core (core/CoreSetup.lua:26), DebugLog (core/DebugLogSetup.lua:14), Env
(core/EnvSetup.lua:62), Launcher (core/LauncherSetup.lua:79), Lifecycle (core/Lifecycle.lua:61), Media
(core/MediaSetup.lua:82), Options (settings/OptionsSetup.lua:78), Perf (core/PerfSetup.lua:16), Schema
(settings/Schema.lua:329), Sim (modules/Diagnostics.lua:332, modules/Sim.lua:295), Skin (core/Database.lua:226,
:340, core/SkinSetup.lua:83), Slash (settings/Schema.lua:500, settings/Slash.lua:24), Widgets
(core/WidgetsSetup.lua:36). No TooltipBlock or Export lookup. Unchanged from v1.138.0.

## 3f. Kit revision

`grep -n 'Kit.VERSION'`: 81 -> 81 (`git -C ../LibKa0s diff --stat v1.138.0 v1.139.0 -- testkit` is empty). Both
payloads still move together (the pairing rule); copied whole.

## 3g. Contract delta (moved majors this addon consumes: Options, Widgets)

Read from the v1.139.0 CHANGELOG "What a consumer owes" lines and the gate.

### Blockers

- **Fixed in this commit:** Options / OptionsTabbed 6 adds `O.KeepOwn` and `O.KeepDefer`; the CHANGELOG's v1.139.0
  "What a consumer owes" (FU-LK-KEEP) puts both on every degraded Options stub checked by `Kit.assertSurfaceParity`.
  `settings/OptionsSetup.lua` gains `Helpers.KeepOwn` (answers false, as the live one does outside a recorded draw)
  and `Helpers.KeepDefer` (answers a `part` that runs the fill at once, an inert `done`, and false, the live
  no-body answer at LibKa0s `LibKa0s/OptionsTabbed.lua:842-846`).
- **Fixed in this commit:** `tests/perf.lua` reported generalTabBehavior over by bytes (140,932 against 140,900,
  identical on both kit profiles) with the new OptionsTabbed. Raised to the measured figure plus 2% (143,800),
  with a dated note. No widget, frame or API ceiling moved.

### Not blockers

- WidgetsReorder 9, WidgetsReorderPool 2, WidgetsVirtualBand 2: no host change; this addon draws no reorder list
  or band, and no suite here pins those minors or the Widgets `MODULES` set.
- TooltipBlock and Export moved, but this addon looks up neither.
- No `__Attach*` site in the addon (`grep -rn '__Attach[A-Za-z]*'` outside libs/_kit is empty).

## 3h. Unrecorded tags

The spec's walk over `docs/revendor` since its horizon: empty (v1.81.0, v1.82.0, v1.111.0 and v1.112.0 are on the
existing span bundles' line 1). No span bundle.

## 3i. Declarations

`LibKa0s icons:` kept (15 names, unchanged, no set change). No `LibKa0s sounds:` line (none). `LibKa0s forever: no.`
kept. The TOC lists only `libs\LibKa0s\LibKa0s.xml`, never `LibKa0sForever.xml`. No provenance split needed.

## 3j. Tests assuming the whole icon folder

`grep -rn "media/icons\|lib.ICONS\|\.ICONS)" tests`: tests/test_optionssetup.lua:611 opens `info.tga` (declared),
tests/test_mediasetup.lua:125/158 check declared names only. No blocker.
