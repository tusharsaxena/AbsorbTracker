# 01 — Current State

**Addon:** Ka0s Absorb Tracker (`AbsorbTracker`), version `1.12.0` (`AbsorbTracker.toc:5`).
**Audited against:** Ka0s WoW Addon Standard **v2.127.0 (2026-12-07)**, line 1 of
`standards/STANDARDS.md`.

**Source of the rules.** The sibling checkout `../WowAddonStandards` at
`969d90b85ff0d81d1f0e1d3cd3eb2d8ef96cd27f`. The three conditions for reading a sibling were checked
first: `git status --porcelain` printed nothing; `git rev-parse HEAD` and
`git ls-remote origin refs/heads/master` both answered `969d90b…`. No network copy was fetched, so
there was nothing to `diff -rq` against. `AUDIT.md` (1893 lines), `standards/STANDARDS.md` and the
section files its **Sections** list links (32 files under `standards/standards/`) were read from that
tree. The sections this run needed were read in full: documentation, slash-commands,
events-frames-taint, preview-mode, localization §7, testing §8, line-endings §5 and client-quirks §1.
The v2.127.0 changelog entry was read in full because it is the newest one. The previous audit measured
v2.76.1, and the checks added since then come in through `AUDIT.md`, which carries each new check with
its version.

**Repo kind: Addon.** `dev-copilot-profile` reports `profile=wow`, `kind=addon`,
`reason=toc:## Interface`. The repo carries `AbsorbTracker.toc`. `standards/ADDONS.md:19` lists it in
the addon table with Clients **`Retail · Forever`**, launcher menu entries **Enabled · Locked · Sim
mode** and skin picker preview **`unlock`**. The detector and the roster agree, so the whole addon rule
set and the whole playbook apply.

**Commit audited:** `d5538e0d20a6192d1ecb312b3f824fb961cac1f7` on branch
`feat/2026-12-08-collection-sweep`, with a clean tree at the start of the run. That is 239 commits past
the previous audit's `4cedffa`. **Run date:** 2026-12-08. Today had no bundle yet, so this one is
`docs/audits/2026-12-08/` with no suffix. **Bounded runner:** every `luacheck`, test-suite and
complexity run went through `~/.claude/dev-copilot/bin/ka0s-bounded`, and none exited 124 or 137.

This is a **read-only measurement**. The only files it writes are the five in this folder.

**Deviation IDs:** prefix `AT-`. The prior bundle is `docs/audits/2026-10-07/`, and its highest ID
was `AT-88`. One ID recurs with new evidence (`AT-80`). New IDs start at `AT-89`.

**No issues filed.** The audit writes documents only. Following the owner's standing instruction that
adoption declines are not filed as issues, they are collected in one place for review:
`02_DEVIATIONS.md` → *Adoption declines, collated*.

---

## What changed since the 2026-10-07 audit

Each prior deviation was measured again against the tree:

| Prior ID | Status | Evidence |
|---|---|---|
| `AT-78` (pre-formatting at `core/Database.lua`) | **Closed** | The recorded grep over `core/ modules/ settings/` finds no pre-formatted site outside `settings/Slash.lua` (03, E-14) |
| `AT-80` (doc drift) | **Recurs, new items** | See `AT-80` in 02 |
| `AT-82` (re-vendor bundles) | **Closed** | The payload-side walk finds 79 vendored tags and 80 recorded, with none unrecorded (03, E-9) |
| `AT-83` (raw `lizard` in the automated-tests README) | **Closed** | `docs/automated-tests/README.md:29` now names the runner |
| `AT-84`, `AT-85` (TOC annotations) | **Closed** | `AbsorbTracker.toc:93` and `:97` carry `LOAD-BEARING` comments naming what resolves |
| `AT-86` (stale register row) | **Closed** | The row is retired to `docs/recorded-decisions.md` (`docs/ARCHITECTURE.md:603-607`) |
| `AT-87` (log-on-change memos) | **Closed** | `core/AbsorbTracker.lua:262` and `modules/Display.lua:416` use `NS.DebugLog.DebugChanged` |
| `AT-88` (Widgets without a seam) | **Closed** | `core/WidgetsSetup.lua` exists, and its TOC line is annotated `LOAD-BEARING` |

Since 2026-10-07 the addon has re-vendored LibKa0s from v1.70.0 to **v1.124.1**, moving the test kit
from revision 37 to **68**. In that time it adopted skins (`LibKa0s-Skin-1.0`), the in-game simulator
(`LibKa0s-Sim-1.0`), the docked sim strip, the anchor place spec, the Retail · Forever dual client and
the split quirks files. The suite grew from 877 cases to 1151.

---

## Layout (`layout`)

- The skeleton is `core/` (17 files), `defaults/Profile.lua`, `locales/enUS.lua`, `modules/` (5),
  `settings/` (8), `tests/` and `libs/`. There is no `tools/` folder, no `Bindings.xml` and no stray
  file at the root (03, E-1).
- **The over-cap census** sits under `docs/ARCHITECTURE.md` → `### Files over the 1500-line cap`
  (`:609`), nested under `## Documented deviations`, and reads "Nothing is over the cap today". The
  default-scope census agrees: 92 authored `.lua` files, the largest `tests/test_schema.lua` at 1103
  lines (03, E-8). The hub's dated figure of 1097, measured on 2026-11-21, is dated and therefore not a
  finding. The gate `{ name = "test_layout_cap", dir = "tests/_kit/" }` is declared at
  `tests/run.lua:377`.
- No authored generator exists. `git ls-files '*.py' '*.sh'` returns only the vendored
  `tests/_kit/run-automated-tests.sh`.

## TOC (`toc-file`)

- `## Interface: 120105, 16001` is the dual-client shape, with no load-gating line, as `Retail · Forever`
  requires (`toc-file-§3`, `clients`).
- `## IconTexture` names `media\logos\absorbtracker.logo.128.tga`. The TGA header reads image type 2,
  128×128, 32 bpp (03, E-8).
- `## X-Curse-Project-ID: 1450165` is a real id, and the README badge carries the same id.
- `## OptionalDeps` lists `EllesmereUI`, and no `## Dependencies` line exists (skinning-§5).
- `libs\LibKa0s\LibKa0s.xml` is listed once, after Ace3 (`AbsorbTracker.toc:29`).
- Every load-bearing position carries a comment naming what resolves, including `settings\Schema.lua`
  and `settings\OptionsSetup.lua`, the closed `AT-84`/`AT-85`. The path gate
  `{ name = "test_toc_paths", dir = "tests/_kit/" }` is declared (`tests/run.lua:387`) and green.

## Libraries (`library-stack`)

- LibKa0s **v1.124.1** is vendored whole. `diff -r` against `git archive v1.124.1` of `../LibKa0s`
  prints 1648 lines. 1647 are `Only in <LibKa0s>/media/icons` lines for undeclared icons, and one is
  `Only in <LibKa0s>/media/sounds: callout`, which is correct because the addon has no `LibKa0s sounds:`
  line and so declares `none`. Nothing differs and nothing is present only on the addon side. The kit
  diff `diff -r <LibKa0s>/testkit tests/_kit` is empty (03, E-6).
- **The icon subset matches its declaration.** `CLAUDE.md:48` declares 13 names. `media/icons/` holds
  those 13 (`ph:question` as `phosphor/question.tga`), plus `LICENSE-open-iconic.txt`,
  `phosphor/LICENSE-phosphor.txt` and `CREDITS.txt`. The library-drawn `close`, `copy`, `clear` and
  `info` are all declared.
- **The provenance line** appears once, in `CLAUDE.md:47`, and not in `README.md`. The `LibKa0s
  icons:` line follows directly at `:48`.
- **Bound majors (14):** Core, DebugLog, Lifecycle, Perf, Launcher, Options, Slash (each through a
  descriptor), Media, Env (folder name), Skin (owner registration), Widgets (`core/WidgetsSetup.lua`),
  Bus, Schema and Sim. 15 majors are vendored and unread. Each is listed in
  *Adoption declines, collated* in 02.
- **Stubs.** Each setup file degrades to a stub. Parity cases in `tests/test_surface_parity.lua`
  cover Core, DebugLog, Options (load-completing, the documented exception), Slash, Launcher, Bus,
  Schema (both levels), Perf, Lifecycle, Widgets and Skin (`:48`–`:375`). **Sim has a stub
  (`modules/Sim.lua:210-219`) and no parity case**, which is `AT-99`. Media and Env publish `NS`
  functions whose degraded arm is exercised by `tests/test_mediasetup.lua:210` and
  `tests/test_envsetup.lua:71`/`:87`.

## Patterns and events (`architecture`, `events-frames-taint`)

- **Event registration** goes through `NS.SafeRegisterEvent` / `NS.SafeRegisterUnitEvent`
  (`core/AbsorbTracker.lua:158`, `:162`). Rejected names land in `NS.State.rejectedEvents`, which
  `/at debug events` reads (`settings/Slash.lua:277-285`). There is one private `RegisterUnitEvent`
  frame per unit, which is the unit-filter carve-out.
- **Bus.** The five `Ka0s_AbsorbTracker_<PascalCase>` constants are declared once
  (`core/Bus.lua:116-120`). No literal appears at any call site.
- **Hooks.** No `hooksecurefunc` exists. The only `HookScript` calls are on the library's own sim
  step window (`modules/Sim.lua:158-159`), so §9 and §10 have no Blizzard target to check.
- **Chat sent as the player (§11, v2.127.0):** the addon has no `SendChatMessage` and no `macrotext`,
  so §11 has no instance.
- **Secret values.** `NS.Print` and `NS.Debug` are the library's. Every site that reads
  `UnitGetTotalAbsorbs` passes raw arguments to the sink.
- **Frame layering.** `NS.Constants.LAYERS` (`core/Constants.lua:119`) is the one table. Strata and
  levels read it (`modules/Bar.lua:267-269`, `:280`), and each bar calls `SetToplevel(true)`
  (`modules/Bar.lua:284`). No literal strata or absolute level appears.
- **Display characters.** The non-ASCII glyphs in painted strings are the em dash, which is in the safe
  set. Arrows appear only in debug-console lines, which draw in the monospace face.

## Settings (`savedvariables`, `options-ui`)

- `NS.SCHEMA_VERSION` is 7, derived from the migration ladder, and
  `NS.defaults.global.schemaVersion = 0` (`docs/ARCHITECTURE.md:88`).
- **Write paths** (architecture-§5). Writes go through `NS.SetByPath`. The load pass is
  `core/Database.lua`'s migration steps. The minimap container is created lazily
  (`core/Data.lua:87`). The bar anchor is named non-setting state in `docs/schema.md:355-397`. **Two
  writes are outside that model.** One is `core/SkinSetup.lua:267`, which writes `p.locked` straight
  into another profile's stored table (`AT-96`). The other is `db.global.skinNotice`, which
  `core/SkinSetup.lua:354` writes and no doc names (`AT-97`).
- **Panel.** General has the tabs `Master controls`, `Behavior` and `Skin`. The Master-controls rows are
  composed (`settings/General.lua:102`). Unlocking is the preview (`lockIsPreview = true`), so there is
  no Test mode row. The `Sim mode` box comes from `isSimMode`/`toggleSim` (`settings/General.lua:133-134`).
  Media rows use `Ka0sMedia_*` (`settings/Appearance.lua:374`). There are no reorder arrows, no
  `LSM30_*` and no host keybinding code. **Behavior now holds two rows**: `throttleWindow`, and
  `sim.stepDelay` under the subgroup `Simulator` (`settings/General.lua:354`, `:376-377`). That fires the
  options-ui-§13 register row's trigger (`AT-93`).
- **Skins.** `RegisterOwner` is called at file load from `core/SkinSetup.lua`. The defaults are
  `outline = "hud"`, `ignorePanel = true` and `ignoreFonts = false` (`defaults/Profile.lua:140-141`).
  The picker preview mode is `"unlock"` (`core/SkinSetup.lua:273`), which matches the roster. Nothing
  matches `EllesmereUIDB` or `stockDefault`. `test_skin_values` and `test_skin_switch` are declared
  (`tests/run.lua:382-383`).

## Slash and the disabled state (`slash-commands`)

- `NS.COMMANDS` holds 21 verbs (03, E-13): `help config skin enable disable list get set reset
  resetall resetposition lock unlock toggle debug diagnostics sim perf update version profile`. `skin`
  comes straight after `config`, and `diagnostics` appears once. The addon ships no client probe and so
  needs no `probe` verb.
- **One latch, two holds.** The latch is `core/Lifecycle.lua` on `LibKa0s-Lifecycle-1.0`. `StandDown`
  (`:87-119`) cancels the pending repaint, clears the preview, hides the skin picker (which drops its
  deferred `PLAYER_REGEN_ENABLED`), publishes `VISIBILITY` and unregisters every per-unit frame and
  the five AceEvent events. It then calls `NS.BusStandDown`. `StandUp` rebuilds from the current state.
- **Callback registrations (v2.127.0).** AceDB's three profile callbacks (`core/Database.lua:17-19`)
  are on *What MUST survive*. The `OnLooksChanged` listener (`core/SkinSetup.lua:505`) cannot be undone,
  because `lib:OnLooksChanged` offers no remove (`libs/LibKa0s/Skin.lua:711-717`). Its body only
  publishes onto the stood-down bus, and stand-up republishes `APPEARANCE`, so it falls inside the
  widened carve-out and is compliant.
- **The one survivor:** the skin notice's combat retry `C_Timer.After(NOTICE_RETRY, …)`
  (`core/SkinSetup.lua:369`). It returns no handle, `StandDown` cannot cancel it, and its callback
  re-enters a stood-down branch that can write `db.global.skinNotice` (`:360-362`). That is `AT-89`, the
  known instance v2.127.0 names.
- **Surfaces.** Every reserved verb and the schema CLI answer while disabled. Feature verbs refuse on
  the library's line. The launcher keeps left-click (the panel) and right-click (the menu), with
  Enabled live. **Under the `perf` hold alone**, `debug hold` and `sim` refuse on wording of their own
  (`settings/Slash.lua:339-342`, `modules/Sim.lua:85-86`) rather than the collection's line (`AT-91`).
- **The conformance suite** `tests/test_disabled.lua` (681 lines) is listed in `tests/run.lua:361` and
  green. Steps 1, 2, 3, 4, 5, 9 and 10 are covered, and steps 3, 6 and 10 carry `-- red under:`. Steps
  6, 7 and 8 are only partly covered (`AT-92`; 03, E-12 walks all ten steps).

## Launcher (`launcher`)

The addon builds one LDB object and registers it once. The label is `NS.Constants.BRAND` = `"Ka0s
Absorb Tracker"` (`core/Constants.lua:64`). The descriptor passes `isEnabled`/`setEnabled`,
`isLocked`/`toggleLock` and `isSimMode`/`toggleSim` (`core/LauncherSetup.lua:154-168`), which matches
the roster column. It also passes `debug` and `debugAtEnable`. The host draws no `OnTooltipShow` and no
menu of its own. The minimap row is at `global.minimap` and is vetoed out of both resets
(`settings/OptionsSetup.lua:111`). The addon has no `Bindings.xml`, which is correct because the
roster names no *Show window*.

## Debug and diagnostics (`debug-logging`)

The DebugLog descriptor lives in `core/DebugLogSetup.lua`, with a stub that answers `RunDiagnostics`
with the library-absent line and carries `DebugOnce` and `DebugChanged`. `diagnostics` is one
`COMMANDS` row (`settings/Slash.lua:124`), and `debug diagnostics` is tested first
(`settings/Slash.lua:405`). No alias, host `SetEnabled` or `diagnosticsEnablesLogging` override is
present. The README carries `## Reporting a bug` verbatim for `/at`.

## Tests, lint and complexity (`testing`, `lint`, `automated-tests`)

- `luacheck .`: **0 warnings / 0 errors in 92 files** (03, E-2). `.luacheckrc` has no top-level
  `ignore`. Its three per-file stanzas name `212/self` (`:107-129`), the harness global sits in
  `files["tests/"]`, and `exclude_files` holds no `tests/`.
- `lua tests/run.lua`: **1150 passed, 0 failed, 1 skipped (1151)** under the Retail profile, and the
  same under `KA0S_KIT_CLIENT=forever` (03, E-3). The skip is the kit's diagnostics opt-out case,
  declared. The README badge reads `1150/1150`, and `docs/test-cases.md:1423` says Total **1150**.
- Kit revision **68** (`tests/_kit/framework.lua:20`). `test_lizard_sighted`, `test_eol`,
  `test_layout_cap`, `test_toc_paths`, `test_client_globals`, `test_prose`,
  `test_diagnostics_contract`, `test_skin_values` and `test_skin_switch` are all declared from
  `tests/_kit/`.
- **Complexity, sighted, measured now:** `pass` with **1 warning**, max CCN **18**, 3162 functions,
  0 blind and 0 crashed files. The warned function is the anonymous Widgets parity case,
  `tests/test_surface_parity.lua:302-361` (CCN 18, 46 NLOC), and it is dense guarding: per-arm `if`
  checks with `and` chains. **Drift against the newest bundle** `20261104-042117` (`6529089`, 99 commits
  behind HEAD, max 14, 0 warnings): this function crossed CCN 15 after that bundle, and no file newly
  entered the 1000–1500 band. The newest **release** bundle is `20261009-191726` (1.11.0 → 1.12.0),
  which predates v2.87.0, so it owes no `## Preview and simulation data`. The watch list has one
  *Accepted* entry, `tests/test_schema.lua`, carried by no release run yet, so it is not #53.

## Performance (`performance`)

The harness is wired (`core/PerfSetup.lua`), and `docs/performance.md` and `docs/perf-analysis/README.md`
are present. The addon has no `OnUpdate` and no repeating ticker. The perf ring
`AbsorbTrackerPerfDB` is named in `docs/schema.md:398-418`.

## Packaging (`packaging`)

`.pkgmeta` ignores every named entry: `docs`, `tests`, `_dev`, `.luacheckrc`, `.gitattributes`,
`.gitignore`, `.pkgmeta`, `CLAUDE.md`, `DEPENDENCIES.md`, `media/screenshots`, and `.claude` and
`.superpowers`, which are untracked and justified. All three checks printed nothing (03, E-7).

## `.gitattributes` (`line-endings`)

The pin is verbatim `* text=auto eol=crlf` (`:26`), with `*.sh text eol=lf` (`:36`),
`*.py text eol=lf` (`:37`) and 20 `binary` lines. The 84-line body is **byte-identical** (after CR
stripping) to `line-endings-§5`'s client-bound canonical body, with no appendix. **Check (e): 0 of
934 tracked files disagree with the pin.** `test_eol` is wired.

## Root doc set (`documentation-§1/§2/§7`)

- `README.md` keeps the canonical order. The H1 is `# Absorb Tracker`, which drops the brand as allowed
  because the TOC title and the launcher label both carry `Ka0s Absorb Tracker`. The five badges are in
  order, the dual-client badge is `Midnight_12.1.5_and_Forever_1.60.1`, and the standard badge is bare.
  The description opens with "Supports Retail and WoW Forever." The README has no logo, no numbered
  list, no library inventory and no font text. `## Usage` is prose and names `/at skin`. `## Credits`
  names Phosphor and Open Iconic. One README sentence is false: "It won't start in combat."
  (`README.md:68`, a dependent of `AT-90`).
- `CLAUDE.md` is a stub in the mandated order, with the green gate covering both kit profiles, the
  provenance line and the icons line.
- `DEPENDENCIES.md` is present.

## `docs/` (`documentation-§3`)

- The trio and all six Tier 1 docs are present under their canonical names. The verification-and-record
  docs are all six, plus `perf-analysis/README.md`.
- **Tier 2.** The present docs are `slash-dispatch.md` (21 verbs plus subcommand trees),
  `midnight-quirks.md` and `forever-quirks.md` (Clients `Retail · Forever`), `profiles.md`,
  `message-bus.md` (a spill target), `debug.md` and `perf-analysis/README.md`. `compat-layer.md` is a
  *Not applicable* row. **No row exists** for `known-limitations.md` (Known Limitations is 26 lines,
  `:506-531`), `taint.md` (Taint Notes is 20 lines, `:311-330`) or `forever-probes.md` (no unanswered
  Forever probe; `docs/forever-quirks.md:317` says "None yet"). That is `AT-95`.
- **Quirks blocks.** `docs/midnight-quirks.md:5-325` and `docs/forever-quirks.md:5-313` are stamped
  `v2.127.0` with the right catalog each. Their bodies are identical to `client-quirks.md` and
  `forever-quirks.md`, compared after CR stripping (03, E-10).
- **Map.** There are 22 non-hub `.md` files under `docs/`, outside the frozen stores (audits, reviews,
  revendor, superpowers, investigations, automated-tests/`<run>`, perf-analysis/`<run>`). There are 22
  rows across four tables, and the fourth is exactly the six. Nothing is orphaned and nothing dangles.
  The hub does not register itself, which is a MAY and is not filed.
- **Hub shape.** `docs/ARCHITECTURE.md` is **631 lines**. Its mandated **Module Map** section runs
  **76 lines** (`:35-110`) and has not spilled to `module-map.md`, which is `AT-94`. Every other
  mandated section is under ~60 lines.
- No file has a non-canonical or retired name. There is no `docs/pending/` and no `docs/perf-runs/`.
- **`docs/superpowers/` since 2026-10-07:** one pair,
  `specs/2026-11-23-absorbtracker-feedback-design.md` and `plans/2026-11-23-absorbtracker-feedback.md`,
  is correctly shaped and paired.
- **Citations.** The live docs contain 0 bare in-repo `path:line` citations (03, E-15).

## Register (`documentation-§3`, `audit-review-history`)

`docs/ARCHITECTURE.md` → `## Documented deviations` (`:589`) holds three rows (`:599-601`). Each row's
status is in 02 → *Recorded deviations*. The issue store holds 33 issues. No issue carries a `[status]`
prefix and no `LEDGER.md` exists. Issue #26 (`state:will-not-do`, Widgets declined) is still
contradicted by the Widgets adoption.
