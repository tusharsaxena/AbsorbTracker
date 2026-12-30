# 01 — Current State

**Addon:** Ka0s Absorb Tracker (`AbsorbTracker`), version `2.2.0`, `## Interface: 120107, 16001`.
**Audited against:** Ka0s WoW Addon Standard **v2.153.1**.
**Run date:** 2026-12-30, as the `audit` step of the pre-release chain.
**Commit audited:** `8ccd0e7924b9d63f52f4435b9db969d8fbe31984` on `feat/2026-12-30-pre-release`, clean tree.

**Source of the rules.** The sibling checkout `../WowAddonStandards` at
`2a41941c8c3a2b9353ee26bb52b428234448a5c8`. `git status --porcelain` printed nothing there, and
`git rev-parse HEAD` equals what `git ls-remote origin refs/heads/master` reports. No network copy was
fetched, so there was nothing to `diff -rq`.

**How much of the standard was read.** `AUDIT.md` was read in full. For the section files, the previous
audit measured v2.127.0 (`969d90b`), so this run read the lines added since then and re-read the parts a
finding rests on (slash-commands-§7, preview-mode's simulator rules, performance-§13, automated-tests-§4,
documentation-§3, releasing-§2). Some of those added lines were read cut to a fixed width. Not read in
full: `library-stack`, `standalone-windows`, `options-ui` §34-§35 and `open-evolutions`; those were
checked through `AUDIT.md`'s own checks and targeted greps. A rule stated only in an unread part could
have been missed.

**Repo kind: Addon.** `dev-copilot-profile` answers `profile=wow`, `kind=addon`,
`reason=toc:## Interface`. `standards/ADDONS.md:19` lists the addon with Clients `Retail · Forever`. The
two agree.

**Deviation IDs:** prefix `AT-`. The highest earlier ID is `AT-99` (`docs/audits/2026-12-08/`). `AT-80`
and `AT-94` recur. New IDs start at `AT-100`.

This run is read-only on the addon: it writes these five files and the pre-release attempt file.

## What happened to the 2026-12-08 findings

Each was measured again in the tree, not taken from the commit that claimed it.

| Prior ID | Status | What was found |
|---|---|---|
| `AT-89` skin notice retry | **Closed** | The wait is a tracked bus target, dropped by `NS.HideSkinPicker`, which `StandDown` calls |
| `AT-90`, `AT-90a` simulator world refusals | **Closed** | `Host.Refusal` refuses in combat, in an instance and in a group |
| `AT-91` perf-hold refusal wording | **Closed** | One helper, `NS.RefusalLine` (`core/Lifecycle.lua`) |
| `AT-92` gaps in the conformance suite | **Closed as filed** | Reach per event, one-way listeners and the perf-hold pins are present. Two different gaps are filed now (`AT-100a`, `AT-101a`) |
| `AT-93` stale register row | **Closed** | Row retired |
| `AT-94` hub shape | **MUST half closed, SHOULD half recurs** | No mandated prose section is over 60 lines. The file is 490 lines |
| `AT-95` missing *Not applicable* rows | **Closed** | Rows present |
| `AT-96` lock restore outside the seam | **Closed** | Ratified register row, 2026-12-08 |
| `AT-97` `skinNotice` in the schema doc | **Closed there** | `docs/schema.md:398`. The hub's summary still omits it (`AT-80`) |
| `AT-98` host wrapper on the library instance | **Closed** | `panel.onShown` replaces it |
| `AT-99` Sim parity case | **Closed** | `tests/test_surface_parity.lua:401` |
| `AT-80` doc drift | **Recurs, new items** | See 02 |

## Section by section

| Area | State |
|---|---|
| Layout and size | 103 authored Lua files, 38,194 lines, none over 1500; two suites between 1000 and 1500 (`AT-103`) |
| Library stack | LibKa0s v1.150.0, byte-identical outside the undeclared icons, the sound art and the Forever data (`LibKa0s forever: no.`). 15 icons declared and 15 shipped |
| Shared subsystems | Console, options, slash, perf, launcher, lifecycle, bus, schema, sim, skin and widgets are LibKa0s modules behind descriptors, each with a stub and a parity case. No host copy found |
| Architecture, bus, schema | One write seam, 279 rows (23 absolute, 256 per unit), closed message catalog |
| Slash | 21 verbs; reserved verbs keep answering while disabled |
| Disabled state | One latch with holds `disabled` and `perf`; events, bus, repaint timer, preview hold and report fill all come down. Two things survive it: a frame pick and an idle step window (`AT-100`, `AT-101`) |
| Simulator | Refusals, strips, step window on every start all present. The step window is not pinned (`AT-102`) |
| Performance | `tests/perf.lua`: 42 budget checks, 0 over. Mode ends are not measured (`AT-104`) |
| Icons and art | Every mark drawn comes from the declared LibKa0s catalog. No private copy, atlas or glyph found outside the settings pages |
| Settings pages | Composed rows; no label over 40 characters. No settings-coverage bundle exists, so options-ui-§27's register has nothing to hold yet. That is the settings review's subject, not a finding here |
| Docs | All Tier 1 and required Tier 2 files present; the map covers every `docs/*.md` once; both quirks files carry the right client's block, stamped v2.153.1 |
| README | Title, badges and links, clients sentence, seven Usage sections and credits all as documentation-§1 asks |
| Line endings, packaging | 0 of 1229 tracked files disagree with the pin; `.gitattributes` equals the canonical body |
| Register | Three rows, all still valid; no trigger has fired |
| Issues | No closed `will-not-do` issue declines a rule of the standard, so no register row is owed |

releasing-§2.B18 (debug coverage) was not evaluated here: no debug-coverage bundle exists in the repo, and
that check belongs to another step of the chain.
