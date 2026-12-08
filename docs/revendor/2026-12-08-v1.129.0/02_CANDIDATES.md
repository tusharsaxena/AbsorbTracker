# 02 Candidates

Sources, never memory: `git -C ../LibKa0s log --oneline v1.124.1..v1.129.0`, the CHANGELOG blocks v1.125.0 to v1.129.0 at the tag, the member manifests and the `Since` markers of the API documents for every major whose minor moved (3c) and this addon consumes (3e). Line numbers cite LibKa0s@v1.129.0 `CHANGELOG.md`. Two candidates are pre-decided by the run (Ka0sAddonsCommonTasks `docs/2026-12-08-COLLECTION_SWEEP/plan-data/items.tsv`: ABT-6, ABT-13); the rest are the lead's under the run's standing rule (adopt a clear win: retires host code or a deviation, no behavior regression, testable headlessly).

## A. Reached the addon on the re-vendor alone (delivered, not offered)

- OptionsAppearance minor 8: one 8 px spacer under the Skin tab's skin note (`:86-92`). Library-drawn; smoke SKIN-49.
- WidgetsDragPlace 3: a docked strip on a secret anchor is never zero-width (`:79-84`). The bars are on plain geometry, so nothing moves here.
- WidgetsDragHandle 19's `dhNumber` secret guard, and the other readers that now ask `issecretvalue` first (`:187-195`).
- Test kit 72: a cheaper `M.__fire` (`:65-70`); `KA0S_KIT_CLIENT` runs unchanged.

## B. Host change required

| # | Surface | Evidence | Files here | Blast radius | Recommendation |
|---|---|---|---|---|---|
| B1 | Slash 24 descriptor `isPerfHeld` | `:121-125`; `docs/api/Slash/version-24.2-docs.md:49` | `settings/Slash.lua`, `tests/test_disabled.lua` | Additive field; closes a live defect (feature verbs ran and wrote under the perf hold alone) | Adopt (ABT-6, mandated) |
| B2 | Sim 7 `d.panel.onShown(shown)` | `:127-132`; `docs/api/Sim/version-7.3.12.5-docs.md:46-49` | `modules/Sim.lua`, `tests/test_sim.lua` and three suites that found the frame by `Host.PANEL_NAME` | Replaces host code: `Host.PANEL_NAME`, `Host.HookPanel` and the instance `ShowPanel` wrapper | Adopt (ABT-13, mandated) |
| B3 | `O.SkinNoticeArm` (OptionsSkinPickerQueue 2) | `:107-111` | `core/SkinSetup.lua` | Would replace ABT-1's regen-event wait with a timer retry | Decline: no `NOTICE_RETRY` block; a poll for an event wait |
| B4 | `Core.PixelStop` / `RefreshPixels`; `Footer{pixelStopAt}` | `:72-77` | none | Additive | Decline: no frame under a foreign parent, no Footer |
| B5 | `place.width` (WidgetsDragPlace 3) | `:79-84` | `modules/Bar.lua` | Additive | Decline: plain geometry, nothing to retire |
| B6 | `O.TextRow{gapBelow}` / `O.Section{gapAbove}` | `:86-92` | none | Additive | Decline: #127 survey clean |
| B7 | Function tooltips (OptionsWidgets 47) | `:94-99` | none | Additive | Decline: no hover-time value |
| B8 | `lib.CreateMediaPicker` (OptionsMedia 5) | `:101-105` | none | Additive | Decline: no host picker |
| B9 | Sim `d.panel.close = false` | `:134-138` | `modules/Sim.lua` | Behavior change | Decline: the window is meant to close |
| B10 | DebugLog `unchangedSuffix` | `:140-144` | `core/DebugLogSetup.lua` | Changes console wording | Decline: no host gate to retire |
| B11 | `Skin.Escape` / `S.Escape` | `:152-156` | none | Additive | Decline: no host escape builder (degraded `S.Escape` added for parity in the copy commit) |
| B12 | Kit `M.__hooks` / `M.__fireHooks` | `:65-70` | tests | Test-only | Decline: no hook installed after ABT-13 |
| B13 | Kit `Kit.flushNotes` | `:86-92` | tests | Test-only | Decline: nothing to guard, nothing retired |

## C. Whole-module adoption

| # | Major | Evidence | Recommendation |
|---|---|---|---|
| C1 | `LibKa0s-Export-1.0` (new) | `:197-206` | Decline: no table view (`docs/scope.md:18`) |
| C2 | `LibKa0s-Recipes-1.0` + GatherNodes (new) | `:265-273` | Decline: out of scope |
| C3 | `LibKa0s-IconBrowser-1.0` (moved; not consumed) | `:113-119` | Decline: no icon setting |

Feed, Toast, TooltipBlock, Verdict, Charts, Callout and ForeverDB moved minors but are not consumed and were not consumed before this range; their changes give no new adoption premise, so they are not offered.
