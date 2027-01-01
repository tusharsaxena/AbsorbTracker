# 03 — Evidence

All commands ran from the repo root at `b9e9e0c`.

## E-1. Checks

| Command | Result |
|---|---|
| `ka0s-bounded luacheck .` | 0 warnings / 0 errors in 105 files, exit 0 |
| `ka0s-bounded lua tests/run.lua --jobs 4` | 1332 passed, 0 failed, 1 skipped, 1333 total, exit 0 |
| `KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua --jobs 4` | 1332 passed, 0 failed, 1 skipped, 1333 total, exit 0 |
| `ka0s-bounded lua tests/perf.lua` | 45 checks, 0 over, exit 0 |
| `ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | pass, 0 warnings, 3979 functions, average CCN 1.8, max 14 |
| `diff -r` of LibKa0s v1.152.0 (`dab58d1d6a191aa5d500554ff8c73f6e242ff8af`) against `libs/LibKa0s` | No `differ` line. Only source-side `Only in` lines: undeclared icons, sounds and 10 Forever data files |
| `diff -r` of the same tag's `testkit` against `tests/_kit` | Empty |
| The line-ending byte count from `AUDIT.md`, over all of `git ls-files` | 0 of 1277 |

## E-2. Counts and their scope

- File sizes: `git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | xargs wc -l`. 105 files, 39,369
  lines, largest 972. `tests/` is in; vendored code is out.
- `docs/module-map.md`: all 105 stated line counts were compared with the files. None differs, none is missing.
- Hub: `wc -l docs/ARCHITECTURE.md` gives 491. The longest prose section is *Slash Commands* at 48 lines.
- Verbs: 21 entries in `NS.COMMANDS` (`settings/Slash.lua`), as the hub says.
- Schema rows: 279, 23 absolute, counted by walking `NS.SchemaRuntime.AllRows()` in a scratch copy.
- Retired `§N.M` notation: `grep -nE '§[0-9]+\.[0-9]+'` over 131 live tracked `.md` and `.lua` files gives 0.
  Out of scope: `libs/`, `tests/_kit/` and every dated bundle folder.
- Text boxes: `grep -rn 'dialogControl = "EditBox"' settings` gives three rows, one in `Appearance.lua` and
  two in `General.lua`.

## E-3. The disabled state, probed

One temporary test, run in a scratch copy of the tree and never in the repo. It started a frame pick and a
bare `/at sim`, then disabled through `NS.SetByPath("enabled", false)`.

| State | Registrations in the mock | Pick active | Sim mode on |
|---|---|---|---|
| Up, pick and step window open | 20 | yes | yes |
| Disabled | 3 | no | no |
| *Pick a frame* started while disabled (I-1) | 3 | yes | no |

The mock's totals include library frames as well as the addon's, and the probe did not name the three left.
The addon's own set is asserted empty, by count and by name, in `tests/test_disabled.lua`.

## E-4. Cited lines, re-read and quoted

- `core/Lifecycle.lua:82`: `local function closeWindows()`
- `core/Lifecycle.lua:85`: `if NS.IsSimWindowShown and NS.IsSimWindowShown() then NS.Sim:HidePanel() end`
- `core/Lifecycle.lua:87`: `if NS.Attach and NS.Attach.CancelPick then NS.Attach.CancelPick() end`
- `core/Lifecycle.lua:98`: `--- leave three bars on screen over an addon that had stopped watching, which is the exact half-down`
- `modules/Attach.lua:254`: `function Attach.Pick(unit)`
- `modules/Attach.lua:293`: `function Attach.CancelPick()`
- `modules/Sim.lua:347`: `close = "session",`
- `tests/perf.lua:599`: `previewStop                      = { bytes = 17100, api = 255, widgets = 0, frames = 0 },`
- `tests/perf.lua:601`: `simStop                          = { bytes = 60600, api = 20, widgets = 0, frames = 0 },`
- `tests/test_disabled.lua:149`: `test("disabled 4: no timer, ticker or OnUpdate is left armed", function()`
- `settings/Slash.lua:87`: `-- Listed HERE, second and third, rather than down beside lock/toggle. The player most`
- `CLAUDE.md:48`: `Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.152.0 (MIT).`
- `CLAUDE.md:49`: `LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, expand, eye, info, minimise, move, ph:question, reset, settings, volume-high.`
- `CLAUDE.md:50`: `LibKa0s forever: no.`
- `docs/ARCHITECTURE.md:491`: `not cover are in **[performance.md](performance.md)**.`
- `docs/automated-tests/RESULTS.md:182`: `| 1000–1500 (on notice) | tests/test_display.lua | 1184 | **Accepted — watch, carried forward (third release run: 2.0.0, 2.1.0, 2.1.1); now owed a`

The `file:line` places in `docs/settings-panel.md`'s *Fixed by design* table were re-read too. Each lands on
or beside the code it describes.
