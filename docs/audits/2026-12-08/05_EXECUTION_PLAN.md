# 05 — Execution Plan

The order follows impact first, then dependency. Each step lands as its own commit on the addon's
default branch unless the owner isolates it (versioning-git). Each commit is gated on `luacheck .` and
`lua tests/run.lua` under **both** kit profiles (testing-§4, through `ka0s-bounded`). The figures here
match `02_DEVIATIONS.md`: 12 roots, 1 dependent, 2 Medium, 10 Low roots and 1 Low dependent.

| Wave | Step | IDs | Change | Gate / proof | Depends on |
|---|---|---|---|---|---|
| 1 | 1 | **AT-89** | The skin-notice retry moves to a cancelable handle, and `StandDown` cancels it (04 → AT-89) | A new `test_disabled` case that fails on the old code: notice refused for combat, then disable, then timer census empty and 0 writes after 5 s | — |
| 1 | 2 | **AT-91** | `NS.FeatureRefusal()`, the locale key, and `runHold`, `Host.Refusal` and the feature verbs routed through it | `grep -rn 'perf capture' settings modules` finds only the helper's key. The suite is green | — |
| 1 | 3 | **AT-90**, AT-90a | Combat, instance and group rungs in `Host.Refusal`, after the helper | Three `test_sim.lua` cases. `README.md:68` re-read and now true | step 2 |
| 2 | 4 | **AT-92** | Steps 6 (per-event reach, one-way listeners fired), 7 (perf-hold-alone pass) and 8 (*Sim mode* grayed) | Each new assertion is shown to fail by temporarily reverting its fix, and carries `-- red under:` | steps 1, 2 |
| 2 | 5 | **AT-99**, Info-1 | The Sim parity case. The Widgets case is split into named file-level helpers that the new case reuses | Sighted complexity: `warnings == 0`, max CCN ≤ 15 | — |
| 2 | 6 | **AT-98** | The host's `ShowPanel` wrapper is removed and the hook is driven from the session listener or the host route | A test asserts `NS.Sim.ShowPanel` is the library's function. In game: the panel's tabs still refresh on show | — |
| 2 | 7 | **AT-96** | The cross-profile `locked` restore: either removed, or a register row plus a schema note (owner's choice, 04) | Picker plus profile-switch test | — |
| 3 | 8 | **AT-93** | The `options-ui-§13` row retired to `recorded-decisions.md`. `EXEMPT` loses Behavior. The `General.lua:345` comment is fixed | `test_schema`'s two-line case now covers Behavior and stays green | — |
| 3 | 9 | **AT-97** | `db.global.skinNotice` named in `docs/schema.md` | `grep -rn skinNotice docs/schema.md` gives at least 1 hit | — |
| 3 | 10 | **AT-95** | Three *Not applicable* rows in the Conditional table | Map coverage re-run: every non-hub `.md` under `docs/` still appears exactly once, with no dangling row | — |
| 3 | 11 | **AT-94** | Module Map spilled to `module-map.md`. `## Skins` moved to a Tier 3 `docs/skins.md` and registered | No mandated hub section over ~60 lines. Every hub link resolves. Map coverage re-run | step 10 (same map edit) |
| 3 | 12 | **AT-80** | One `/dev-copilot:sync-docs` pass over the six items, folding in the doc consequences of steps 1–11 (the PANEL-3 and settings-panel layout, the register count, the seam count, the verb count) | The live-doc citation sweep still 0. PANEL-3 re-marked as owed, then owner-marked in game | steps 3, 8, 11 |

**Owner decisions this plan needs** (no issues filed, per the owner's standing instruction):

- **AT-90:** confirm the instance and group refusals apply to a solo-practice simulator. The standard
  says MUST, so declining it needs a `preview-mode` register row.
- **AT-96:** choose between removing the direct write and recording it.
- **Review the collated adoption declines:** `02_DEVIATIONS.md` → *Adoption declines, collated*. One
  housekeeping item sits there: issue #26 contradicts the adopted Widgets seam (Info-2).

**Release:** the next tag needs Info-1 (step 5) landed, because automated-tests-§3's gate requires zero
CCN warnings. Produce the release bundle with `/dev-copilot:wow-automated-tests` after step 12, so that
`RESULTS.md` and the watch list are measured against the remediated tree.

**Re-audit:** a follow-up `/dev-copilot:wow-standards-audit` after wave 3 should find AT-89 to AT-99 and
AT-80 closed. It should then carry only the two accepted register rows, the decision recorded for
AT-96 (if the owner chose to record it), and whatever the next standard release adds.
