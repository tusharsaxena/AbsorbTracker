# AbsorbTracker: pre-release checklist, 2026-12-26 (standard v2.142.0)

Last release: 2.1.0-release (2026-12-17), 37 commits since. HEAD 334c030 on master.

| Id | Check | State | Evidence |
|---|---|---|---|
| releasing-§2.B1 | Clean, current default branch | pass | `git fetch` ok; branch master = default; `branch.dirty` empty (record left out); behind 0 (ahead 1, the B13 commit) |
| releasing-§2.B2 | Vendored LibKa0s is the newest tag | pass | CLAUDE.md:48 v1.142.0 = newest tag v1.142.0 (`git ls-remote`); byte-identity half rides B4 |
| releasing-§2.B3 | Standard reference current | pass | 3 places present (TOC X-Standard, README badge, CLAUDE.md Standards compliance); quirks stamps v2.142.0 (docs/midnight-quirks.md, docs/forever-quirks.md) = current v2.142.0 |
| releasing-§2.B4 | Four-suite battery | owed | owed — Step 2 (bump-version's four-suite battery decides both halves) |
| releasing-§2.B5 | Interface numbers current | pass | AbsorbTracker.toc `## Interface: 120107, 16001` (retail+forever shape); Retail 120107 = the owner's confirmed Live number (`interface=120107`); Forever 16001 = clients.md:18; badges 12.1.7 / 1.60.1 match |
| releasing-§2.B6 | Quirks catalogs current | pass | midnight-quirks.md and forever-quirks.md present and expected, both stamped v2.142.0 |
| releasing-§2.B7 | Dual-client load clean | pass | docs/smoke-tests.md:612 REL-LOAD-1: `Retail: owner reported pass (2026-12-25); Forever: owner reported pass (2026-12-25)`, both on/after the tag date 2026-12-17 |
| releasing-§2.B8 | No smoke debt since tag | pass | `smoke.blocking` empty: 14 checks new since 2.1.0-release, all cleared |
| releasing-§2.B9 | No open critical/high bug | pass | `timeout 30 gh issue list --repo tusharsaxena/AbsorbTracker --state open --label bug --label severity:critical` and `severity:high`: both empty |
| releasing-§2.B10 | Changed schema has upgrade test | n/a | `schema.changed` false: SCHEMA_STEPS max 11 at tag and HEAD (core/Database.lua:466); no migration file changed |
| releasing-§2.B11 | Changed hot paths have fresh capture | n/a | Diffs read from 2.1.0-release: no hot-path handler changed (list below). core/DebugLogSetup.lua's long-frame watch is debug-gated (libs/LibKa0s/DebugLogTiming.lua sets its OnUpdate only while the watch is wanted and logging is on); the other host diffs are settings timing brackets, kept tabs and the stepped diagnostics report; vendored files with hot markers (Callout, Feed, WaypointArrow, TooltipBlock) are majors this addon does not consume; Skin, OptionsSkinPicker, WidgetsAutocomplete OnUpdate bodies unchanged. Since this morning's run only tests and docs moved |
| releasing-§2.B12 | Version named everywhere | owed | owed — Step 4 |
| releasing-§2.B13 | No doc drift outside README | pass | Report-only sync-docs analysis after 334c030: module-map line-count rows all match `wc -l` (the kept-tabs row, 161 vs 226 after TS3-1, fixed in 334c030); Documentation map vs docs/ both ways (docs/pre-release-checklist/ now named, 334c030); comment citations and slash parity as this morning's run (0 findings), with no code change since but tests |
| releasing-§2.B14 | CurseForge page matches repo | owed | owed — after the bump (`/dev-copilot:wow-update-curseforge-project apply`); published (TOC `## X-Curse-Project-ID: 1450165`), docs/curseforge.json tracked |
| releasing-§2.B15 | Test and sim data re-looked at | owed | owed — Step 1b (recorded in the release bundle's ANALYSIS.md) |
| releasing-§2.B16 | README passes wow-readme check | pass | 237 lines; Usage: lead 0, Getting started 198, Bar position 162, The six bars 144, Bar style 214, Visibility and fade 109, Skins 170, The sim 215, configuration line (README.md:146) 30, total 1242; How it works names no API (f6d0cfe); `/at config`, `/at profile` named; Tests badge 1296/1296 = docs/test-cases.md |
| releasing-§2.W1 | Older smoke debt | warn | 39 older checks not cleared (list below) |
| releasing-§2.W2 | Open lesser bugs and enhancements | warn | medium 0, low 0 bugs; enhancement 1: #34 Merge absorbs and heal absorbs onto one bar |
| releasing-§2.W3 | Screenshots older than the look | pass | Screenshots 2026-12-12; none of the player-file commits since changes what the gallery shows (re-vendors, kept tabs, timing, stepped diagnostics, README) |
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

Newest perf bundle docs/perf-analysis/20261210-115114 (2026-12-10) predates the tag, so the base is the tag. Host files: core/DebugLogSetup.lua (debug-named, debug-gated watch), core/Lifecycle.lua, core/SkinSetup.lua, locales/enUS.lua, modules/Diagnostics.lua (debug-named), settings/Appearance.lua, settings/General.lua, settings/OptionsSetup.lua, settings/UnitPanel.lua; plus 55 vendored libs/LibKa0s/ files from the v1.137.0 to v1.142.0 re-vendors (full list in facts.json, `hot_paths.files`).
