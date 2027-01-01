# 01 — Current State

**Addon:** Ka0s Absorb Tracker (`AbsorbTracker`), version `2.2.0`, `## Interface: 120107, 16001`.
**Audited against:** Ka0s WoW Addon Standard **v2.154.0**.
**Run date:** 2026-12-31, as the `audit` step of the pre-release chain.
**Commit audited:** `b9e9e0cf69e0bfb68e08023b634bbed66e442509` on `feat/2026-12-30-pre-release`, clean tree.

**Source of the rules.** A network fetch of `AUDIT.md`, `STANDARDS.md`, `ADDONS.md` and all 33 section files
from raw GitHub `master`. The sibling `../WowAddonStandards` was clean at
`e0d5927ba4b214e60a2c6542a2f2ed0e1246ba60`, which is what `git ls-remote origin` reports, and `diff -rq`
between the two was empty.

**How much was read.** `AUDIT.md` was read in full. The last audit measured v2.153.1 yesterday, so this run
read the whole diff from v2.153.1 to v2.154.0, and the whole diff of the addon's own code since `8ccd0e7`.
Of the standard it also re-read the parts the open and closed findings rest on: slash-commands-§7 (most of
it), standalone-windows' *Fading*, and options-ui §25, §27, §32 to §34. The other sections were not re-read
in full. They were covered by `AUDIT.md`'s checks, by targeted greps, and by yesterday's result where
neither the rule nor the code has changed. A gap yesterday's audit missed in unchanged code could still be
missed here.

**Repo kind: Addon.** `dev-copilot-profile` answers `kind=addon`. `ADDONS.md:19` lists it `Retail · Forever`.
**Deviation IDs:** prefix `AT-`. The highest used is `AT-104`; this run files no new ID.

## What happened to the 2026-12-30 findings

Each was measured again in the tree.

| Prior ID | Status | What was found |
|---|---|---|
| `AT-100`, `AT-100a` frame pick survives disable | **Closed** | `closeWindows` calls `NS.Attach.CancelPick`; step 4 has the pick cases. A probe disabling mid-pick ends with no pick |
| `AT-101`, `AT-101a` idle step window survives disable | **Closed** | `closeWindows` hides it; step 5 covers it |
| `AT-102` step window not pinned | **Closed** | The panel descriptor passes `close = "session"` |
| `AT-103` two long suites | **Closed** | Both split. No file is between 1000 and 1500 lines |
| `AT-104` mode ends not measured | **Closed** | `previewStop` and `simStop` are scenarios with ceilings |
| `AT-80` doc drift | **Closed as filed** | None of the four stale phrases searched for remains, and the six-bar wording is in. Module line counts, verb count and row count match the tree |
| `AT-94` hub size | **Recurs** | 491 lines. The owner answered "not now" on 2026-12-31 |

## Section by section

| Area | State |
|---|---|
| Layout and size | 105 authored Lua files, 39,369 lines, the largest 972 |
| Library stack | LibKa0s v1.152.0. No shipped file differs from the tag. The only gaps are undeclared icons, the sounds, and the Forever data (`LibKa0s forever: no.`). 15 icons declared, 15 shipped |
| Shared subsystems | Console, options, slash, perf, launcher, lifecycle, bus, schema, sim, skin and widgets are LibKa0s modules behind descriptors with stubs. No host copy found |
| Schema | 279 rows, 23 of them absolute |
| Slash | 21 verbs; reserved verbs keep answering while disabled |
| Disabled state | One latch, holds `disabled` and `perf`. All ten conformance steps are in `tests/test_disabled.lua` |
| Save box (options-ui-§36, new) | Compliant. The addon has no text box in a window of its own; its three text boxes are plain settings rows |
| Performance | 45 budget checks, 0 over |
| Icons and art | No private copy of library media, no atlas |
| Docs | Tier 1 and required Tier 2 present; the map covers every `docs/*.md`; both quirks blocks are stamped v2.154.0. The hub is long (`AT-94`) |
| README | Title, badges and links, seven Usage sections and credits as documentation-§1 asks |
| Line endings, packaging | 0 of 1277 tracked files disagree with the pin |
| Re-vendor record | Every vendored tag has a bundle |
| Register | Three rows, all valid; no trigger has fired |
| Issues | No closed `will-not-do` issue declines a rule of the standard |
