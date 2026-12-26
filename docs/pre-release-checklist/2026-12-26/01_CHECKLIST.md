# AbsorbTracker: pre-release checklist, 2026-12-26 (standard v2.142.0)

Last release: 2.1.0-release (2026-12-17), 41 commits since (plus 12 merges). HEAD 59c5a0e on master.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current default branch | pass | `git fetch` ok; branch master = default; `branch.dirty` empty (record left out); ahead 0, behind 0 |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | CLAUDE.md:48 v1.142.0 = newest tag v1.142.0 (`git ls-remote`); byte-identity half rides B4 |
| releasing-§2.B3 | Standard reference current | pass | 3 places present (TOC X-Standard, README badge, CLAUDE.md Standards compliance); quirks stamps v2.142.0 (docs/midnight-quirks.md, docs/forever-quirks.md) = current v2.142.0 |
| releasing-§2.B4 | Four-suite battery | pass | Check: `ka0s-bounded lua tests/run.lua` 1296 passed, 0 failed, 1 skipped; `KA0S_KIT_CLIENT=forever` the same 1296/0/1; both again with `--jobs auto`, the same totals; `ka0s-bounded luacheck .` 0 warnings / 0 errors in 103 files. Bump: docs/automated-tests/20261226-134101/manifest.json (release 2.2.0, committed in 59c5a0e, after the tag): lint, tests, perf, complexity all `pass`, complexity warnings 0, blindFiles 0, verdict green |
| releasing-§2.B5 | Interface numbers current | pass | AbsorbTracker.toc `## Interface: 120107, 16001` (retail+forever shape); Retail 120107 = the owner's confirmed Live number (`interface=120107`); Forever 16001 = clients.md:18; badges 12.1.7 / 1.60.1 match |
| releasing-§2.B6 | Quirks catalogs current | pass | midnight-quirks.md and forever-quirks.md present and expected, both stamped v2.142.0 |
| releasing-§2.B7 | Dual-client load clean | pass | docs/smoke-tests.md:612 REL-LOAD-1: `Retail: owner reported pass (2026-12-25); Forever: owner reported pass (2026-12-25)`, both on/after the tag date 2026-12-17 |
| releasing-§2.B8 | No smoke debt since tag | pass | `smoke.blocking` empty: 14 checks new since 2.1.0-release, all cleared |
| releasing-§2.B9 | No open critical/high bug | pass | `timeout 30 gh issue list --repo tusharsaxena/AbsorbTracker --state open --label bug --label severity:critical` and `severity:high`: both empty |
| releasing-§2.B10 | Changed schema has upgrade test | n/a | `schema.changed` false: SCHEMA_STEPS max 11 at tag and HEAD (core/Database.lua:466); no migration file changed |
| releasing-§2.B11 | Changed hot paths have fresh capture | n/a | Diffs read from 2.1.0-release: no hot-path handler changed (list below). core/DebugLogSetup.lua's long-frame watch is debug-gated (libs/LibKa0s/DebugLogTiming.lua sets its OnUpdate only while the watch is wanted and logging is on); the other host diffs are settings timing brackets, kept tabs and the stepped diagnostics report; vendored files with hot markers (Callout, Feed, WaypointArrow, TooltipBlock) are majors this addon does not consume; Skin, OptionsSkinPicker, WidgetsAutocomplete OnUpdate bodies unchanged. Since the earlier record (7709353) the re-version 59c5a0e changed only `NS.version` (core/Namespace.lua:7) in code |
| releasing-§2.B12 | Version named everywhere | pass | AbsorbTracker.toc:5 `## Version: 2.2.0`; README.md:217 Version History top row `2.2.0 / 2026-12-26`; core/Namespace.lua:7 `NS.version = "2.2.0"`; docs/module-map.md:62 and docs/slash-dispatch.md:273 name 2.2.0; no README version badge; `git grep 2.1.1` outside frozen bundles: nothing (the 2.1.1 row was retitled 2.2.0) |
| releasing-§2.B13 | No doc drift outside README | pass | Report-only sync-docs analysis: the pre-bump run's 0 findings (module-map line counts, Documentation map both ways, comment citations, slash parity) stand; since 7709353 the re-version 59c5a0e changed only version strings (TOC, core/Namespace.lua, docs/slash-dispatch.md, docs/module-map.md, all now 2.2.0, line counts unchanged), retitled the README row and added the release bundle 20261226-134101 and its RESULTS.md row |
| releasing-§2.B14 | CurseForge page matches repo | pass | Published (TOC `## X-Curse-Project-ID: 1450165`), docs/curseforge.json tracked. Evidence: Ka0sAddonsCommonTasks/docs/2026-12-26-RELEASE/CF_SYNC.md (eaa958b), *Second pass, after every addon was re-versioned to 2.2.0*: the lead's `/dev-copilot:wow-update-curseforge-project apply` after the push of 59c5a0e, the save PUT answered 200 carrying the new `2.2.0` row, the public page shows 2.2.0 dated 2026-12-26 at the top of Version History, name/slug/summary equal the repo (README H1, `ka0s-` slug, TOC Notes), and no other managed source changed since the 2026-12-24/25 sync. README unchanged since 59c5a0e (only this record moved). No browser opened by this run |
| releasing-§2.B15 | Test and sim data re-looked at | pass | docs/automated-tests/20261226-134101/ANALYSIS.md:61-67 `## Preview and simulation data`: Refreshed (carried from the 2.1.1 run; the re-version adds no code), files reviewed; refreshed by the 2026-12-26 re-look (docs/test-sim/2026-12-26/, 15e6dc8 TS3-1) |
| releasing-§2.B16 | README passes wow-readme check | pass | 238 lines; counter: lead 0, Getting started 198, Bar position 162, The six bars 144, Bar style 214, Visibility and fade 109, Skins 170, The sim 215, configuration line (README.md:146) 30, total 1242; section order unchanged; no angle-bracket placeholder, no numbered list; Tests badge 1296/1296 = docs/test-cases.md Total 1296; Version History top row 2.2.0 = TOC; since the earlier record only that row's version cell changed (2.1.1 to 2.2.0) |
| releasing-§2.W1 | Older smoke debt | warn | 39 older checks not cleared (list below) |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | medium 0, low 0 bugs; enhancement 1: #34 Merge absorbs and heal absorbs onto one bar, with distinct overlay colors and styles |
| releasing-§2.W3 | Screenshots older than the look | pass | Screenshots 2026-12-12; none of the player-file commits since changes what the gallery shows (re-vendors, kept tabs, timing, stepped diagnostics, README, the version strings) |
| releasing-§2.W4 | Nothing for players changed | pass | `pkgmeta.nothing_for_players` false |

## Smoke checks new since 2.1.0-release (B8)

PERF-1..7 (docs/smoke-tests.md:468-474), RV138-1..2 (:480-481), IR-AT-1..4 (:487-490), REL-LOAD-1 (:612): all new since the tag, all cleared (owner reported pass, 2026-12-25).

## Older open smoke checks (W1), by theme

- INSTALL (1): INSTALL-2
- PROFILE (2): PROFILE-17, PROFILE-18
- BAR (7): BAR-17, BAR-18, BAR-24, BAR-25, BAR-27, BAR-28, BAR-29
- LOOK (5): LOOK-7, LOOK-8, LOOK-20, LOOK-21, LOOK-25
- SKIN (10): SKIN-5, SKIN-11, SKIN-17, SKIN-33, SKIN-34, SKIN-44, SKIN-45, SKIN-46, SKIN-48, SKIN-49
- MIGRATE (3): MIGRATE-2, MIGRATE-7, MIGRATE-8
- DIAG (5): DIAG-1, DIAG-52, DIAG-54, DIAG-55, DIAG-56
- SIM (5): SIM-4, SIM-5, SIM-6, SIM-7, SIM-8
- GLYPH (1): GLYPH-1

## Files changed since the base 2.1.0-release (B11)

Newest perf bundle docs/perf-analysis/20261210-115114 (2026-12-10) predates the tag, so the base is the tag. Host files: core/DebugLogSetup.lua (debug-named, debug-gated watch), core/Lifecycle.lua, core/Namespace.lua (the version string), core/SkinSetup.lua, locales/enUS.lua, modules/Diagnostics.lua (debug-named), settings/Appearance.lua, settings/General.lua, settings/OptionsSetup.lua, settings/UnitPanel.lua; plus 55 vendored libs/LibKa0s/ files from the v1.137.0 to v1.142.0 re-vendors (full list in facts.json, `hot_paths.files`).
