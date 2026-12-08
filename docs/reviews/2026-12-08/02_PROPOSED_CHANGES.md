# Proposed changes — AbsorbTracker (2026-12-08)

**Standard resolved:** Ka0s WoW Addon Standard **v2.127.0 (2026-12-07)**. It was read from the sibling checkout `../WowAddonStandards` at `969d90b`, which is clean and equal to `origin/master`, so no network fetch was needed. Every change below was checked against it, and the rule that shaped each one is cited.

Finding IDs refer to `01_FINDINGS.md`. No change below targets a path under `libs/` or `tests/_kit/`.

---

## HLD — themes

### T1. Secret-safe reads on the repaint path (F-001)

**What:** replace the three `x or <default>` truth tests on absorb and max-health returns with a `nil` comparison.
**Why:** client-quirks-§2 (vendored at `docs/midnight-quirks.md:95`) says a truth test on a non-boolean secret is contested, and that until it is probed the code compares with `nil`. The `nil` form is never worse. It costs nothing and removes the open question from the hottest path the addon has.
**Alternatives rejected:**
- Wrapping in `pcall`: a closure per call on the hot path, and it hides a real raise.
- `issecretvalue()` branching: an extra call per repaint to answer a question the `nil` comparison makes moot.
- Doing nothing on the strength of the smoke results: those results were never recorded as a probe, and the standard asks for the safe form until they are.
**Trade-off:** none at runtime. The `03_SMOKE_TESTS.md` probe S-01 still runs, because its answer belongs in client-quirks-§6.

### T2. Nothing armed survives a stand-down: the skin notice retry (F-002)

**What:** retire the `C_Timer.After` poll in `NS.MaybeShowSkinNotice` and defer on the `PLAYER_REGEN_ENABLED` edge through a tracked bus target, the shape the picker beside it already uses. Drop that target in the same helper the stand-down already calls (`NS.HideSkinPicker` → `dropPickerDeferral`, reached from `core/Lifecycle.lua:96`).
**Why:** slash-commands-§7 (v2.127.0) names this exact code as the measured case. It requires a callback that can fire after a stand-down to be cancelable and canceled. This addon's own `OnEnable` comment (`core/AbsorbTracker.lua:130-133`) already rules out the bare timer.
**Alternatives rejected:**
- `C_Timer.NewTimer` and cancel it: still polls every 5 s through a whole fight, where one edge does the job.
- AceTimer with `CancelAllTimers`: the same polling, and `CancelAllTimers` would also take the repaint and hold timers, which `StandDown` handles individually on purpose.
**Trade-off:** the notice appears at the end of combat rather than up to 5 s after it. That is better.

### T3. Profile callbacks under the v2.127.0 callback rule — an owner decision (F-003)

**What:** this needs a decision before any code moves. slash-commands-§7 now requires CallbackHandler registrations to be unregistered at stand-down. This addon's AceDB `OnProfileChanged` callback is the path that lets a profile switch bring a disabled addon back up (`adoptProfile` → `NS.SyncEnabledHold`). The three options:

1. **Adopt literally, and keep re-enable-by-profile on a setup-side route.** Unregister the three callbacks in `StandDown` and re-register them in `StandUp`. Then make the Profiles page and `/at profile` (both setup surfaces that stay live while disabled, per slash-commands-§2) call `NS.SyncEnabledHold()` after they switch, copy or reset. A profile change made outside those two surfaces (a `/run`, another addon) would no longer wake the addon until `/reload`. That is acceptable and should be documented.
2. **Keep the callbacks, and record a deviation row** in `docs/ARCHITECTURE.md` → `## Documented deviations`. Rule `slash-commands-§7`. What differs: AceDB profile callbacks stay registered while stood down. Why: they are the route by which a profile switch re-reads `enabled`. Re-check trigger: the standard carving out stand-up-path callbacks.
3. **Push the question upstream** to WowAddonStandards: a callback whose body exists to re-evaluate the latch is setup, the same way the slash surface is. Then conform to whatever the standard says.

**Recommendation:** option 3 first, with option 2 as the interim. If the owner instead declines to adopt the v2.127.0 callback bullet for this addon, record that decline in the documentation alongside the collection's other adoption declines for later review, not as a GitHub issue. Option 1 is the fallback if the standard declines the carve-out.

### T4. Release-gate hygiene for the test tree (F-004)

**What:** split the CCN-18 test body into descriptively named file-local helpers. Behavior and case count stay the same.
**Why:** automated-tests-§3's release gate allows zero functions above CCN 15. Anti-pattern #52 rules out a helper named after its position, so each one is named for what it checks.
**Alternative rejected:** a deviation row for the test file, because the cost of the split is a few minutes.

### T5. Documentation that agrees with today's code (F-005, F-006, F-008)

**What:** correct `docs/performance.md`'s `appearancePass` paragraph. Record BAR-18's `moved`/`stayed` and resolve the known-limitation entry. Drop the unread `suspended` field and its comment from the Perf stub.

### T6. One refusal helper, chosen by hold (F-007)

**What:** add `NS.RefusalLine()`. It returns the disabled line while `NS.lifecycle:IsHeld(NS.HOLD_DISABLED)`, and otherwise the collection's exact `Not available during a performance capture.` through a locale key. `runHold` uses it. The library's dispatcher gate reads only `isEnabled`, so it cannot refuse the feature verbs under the `perf` hold. That half goes upstream as an additive Slash descriptor field, and the addon stays on the library rather than bringing back the host-side wrapper `settings/Slash.lua:140-165` describes deleting (*Don't propose re-hand-rolling*).
**Alternative:** decline §2's feature-verb SHOULD under the `perf` hold. Then `runHold` must not refuse under perf alone either. "Once it refuses at all" is the trigger in slash-commands-§7. The owner chooses.

### T7. Small cleanups (F-009, F-010, F-011, F-012)

Memoize the class-background color per class, correct the migration failure sentence and guard the pre-ladder sweep, take the Sim panel listener upstream, and collapse `/at profile new` to one adoption.

---

## Upstream change-set (lands outside this repo)

| ID | Repo / file | Change | Version effect | Then, here |
|---|---|---|---|---|
| U-1 (F-011) | LibKa0s `LibKa0s/Sim.lua` + `SimPanel.lua` | Additive: notify `AddListener` listeners on panel show and hide, or a `panel.onShown(shown)` descriptor callback | Sim minor bump (additive) | Re-vendor the whole `libs/LibKa0s/` folder as its own commit, then delete `modules/Sim.lua:153-160` and `:193-201` (C-11) |
| U-2 (F-007) | LibKa0s `LibKa0s/Slash.lua` | Additive descriptor field (for example `isPerfHeld = function() … end`). Under it, a feature verb prints `Not available during a performance capture.` and reaches no handler. The disabled line still wins when both holds are taken | Slash minor bump (additive) | Re-vendor, add `isPerfHeld` to `settings/Slash.lua`'s descriptor, extend `tests/test_disabled.lua` step 7 |
| U-3 (F-001) | WowAddonStandards `standards/standards/client-quirks.md` §6 | Record S-01's result as the probe for the open question "A truth test on a non-boolean secret" | Standards-process input | None |
| U-4 (F-003) | WowAddonStandards `standards/standards/slash-commands.md` §7 | Clarify whether a callback whose body re-evaluates the latch counts as setup | Standards-process input | Conform per T3 |

---

## LLD — change-set

### C-1 (F-001) — `nil` comparison on absorb and max-health reads

`modules/Display.lua`, `NS.UpdateAbsorbBar`:

```lua
-- before
local totalAbsorb = UnitGetTotalAbsorbs(unit) or 0
local maxHealth = UnitHealthMax(unit) or 1
-- after (client-quirks-§2: nil-ness is never secret; a truth test is contested until probed)
local totalAbsorb = UnitGetTotalAbsorbs(unit)
if totalAbsorb == nil then totalAbsorb = 0 end
local maxHealth = UnitHealthMax(unit)
if maxHealth == nil then maxHealth = 1 end
```

Apply the same change to `core/AbsorbTracker.lua:260` (`traceAbsorb`) and `:372` (`OnLeaveCombat`).
**Risk:** none. The API calls and the order of widget calls are unchanged, so `paintBars` and `repaintPass` stay at 12 API calls per pass.
**Test:** add a case to `tests/test_display.lua` that stubs `UnitGetTotalAbsorbs` to return a kit secret whose truth test raises, if the kit's `secrets.lua` offers one, and asserts the bar paints. `-- red under: restore the "or 0"`. This moves the pass count by 1, so `docs/test-cases.md` and the README badge move in the same commit.

### C-2 (F-002) — Notice retry on the combat-end edge

`core/SkinSetup.lua`:

```lua
local noticeTarget       -- the one-shot PLAYER_REGEN_ENABLED target, while a notice is held for combat
local function dropPickerDeferral()
    if pickerTarget then pickerTarget:UnregisterAllEvents(); pickerTarget = nil end
    if noticeTarget then noticeTarget:UnregisterAllEvents(); noticeTarget = nil end
end
-- in NS.MaybeShowSkinNotice, replacing the C_Timer.After block:
if why == "combat" and not noticeTarget and NS.NewBusTarget then
    noticeTarget = NS.NewBusTarget()
    NS.SafeRegisterEvent(noticeTarget, "PLAYER_REGEN_ENABLED", function()
        if noticeTarget then noticeTarget:UnregisterAllEvents(); noticeTarget = nil end
        NS.MaybeShowSkinNotice()
    end, NS.State and NS.State.rejectedEvents)
end
```

`NOTICE_RETRY` and `noticeWaiting` go. The `dropPickerDeferral` name can stay, since it is file-local, or become `dropDeferrals`. Rename the call sites in the same edit if it changes.
**Risk:** `StandDown` reaches `dropPickerDeferral` through `NS.HideSkinPicker` (`core/Lifecycle.lua:96`), so the new target is torn down with no new line in `Lifecycle.lua`.
**Tests:** add a new `tests/test_skin_notice.lua`, listed in `tests/run.lua`'s suite list:
1. In combat, the notice registers exactly one `PLAYER_REGEN_ENABLED` target and arms no `C_Timer` (`-- red under: restore C_Timer.After`).
2. `disable()` in combat leaves that target unregistered, and firing `PLAYER_REGEN_ENABLED` unconditionally writes nothing to `db.global.skinNotice` (assert the `__fireUnconditional` count against the expected 0 *after* the stand-down, and ≥1 *before* it, so the zero is earned).
3. Out of combat, the notice is claimed once.

This moves the pass count by about 3, so `docs/test-cases.md` and the README badge move in the same commit.
**Standards:** slash-commands-§7 ("A callback that can fire after a stand-down MUST be armed on a cancelable timer … or a tracked combat-end edge").

### C-3 (F-003) — Owner decision, then one of three shapes

There is no code until T3 is decided. If option 1 is chosen: add `NS.db.UnregisterAllCallbacks(NS)` (CallbackHandler's API on the AceDB object) to `StandDown`, and a `NS.RegisterProfileCallbacks()` extracted from `core/Database.lua:16-20` to `StandUp`. Call `NS.SyncEnabledHold()` from `PROFILE_VERBS.use/new/copy/reset` and from the Profiles page's switch handler. Extend `tests/test_disabled.lua` step 1's `R_on` with the three callbacks, which the standard's step 1 now requires to be hand-written until the kit records callbacks. If option 2 is chosen: one deviation row, and the tests stay as they are.

### C-4 (F-004) — Split the Widgets parity test

`tests/test_surface_parity.lua`: hoist two file-local helpers above the case:
- `local function widgetsMembersReached(tocPath)` returns the sorted derived list.
- `local function stubProblems(liveW, degradedW, reached)` returns the `problems` list, covering the member, `DRAG_HANDLE.{HEIGHT,GAP}` and `TEST_STRIP.HEIGHT` checks.

The case body keeps its assertions and messages verbatim, so each function lands under CCN 15. The case count does not change and no inventory line moves. The next release's regeneration should show the CCN-warning count go 1 → 0 and the max CCN fall back to ≤ 15. That is a note for the release, not a run to do now.

### C-5 (F-005) — `docs/performance.md`

Rewrite the paragraph at `:89-94`: "`appearancePass` asserts 87 API calls per pass (81 until 2026-11-01, when the move onto `S.BarGloss` added six; `tests/perf.lua` records the derivation) and is held under `APPEARANCE_BYTES_CEILING` (442) …", and quote the bytes figure with the date measured. Doc only.

### C-6 (F-006) — Close or confirm BAR-18

The owner re-runs BAR-18 (S-06) and writes `moved` or `stayed` into `docs/smoke-tests.md:147`. If `stayed`, delete the known-limitation bullet at `docs/ARCHITECTURE.md:526-530`. If `moved`, re-word the bullet as confirmed and open the 2026-10-07 review's C-6 as an owner-approved spec. That spec needs a schema step, which this review does not design.

### C-7 (F-007) — One refusal helper

`settings/Slash.lua`: add `function NS.RefusalLine()`, which returns `Sl:DisabledLine()` while `NS.lifecycle:IsHeld(NS.HOLD_DISABLED)` and otherwise `NS.L["Not available during a performance capture."]`. Use it in `runHold` (replacing `:330-343`'s two branches with one `if NS.IsStoodDown() then return print(NS.RefusalLine()) end`). Add the enUS key verbatim (localization; slash-commands-§7 says the key carries the exact text). Pin the string in `tests/test_disabled.lua` step 7. The feature verbs follow when U-2 lands. The pass count moves only if a case is added, and if one is, the inventory and badge move with it.

### C-8 (F-008) — Perf stub

`core/PerfSetup.lua`: delete `suspended = false,` (`:26`) and fix the comment at `:20-23` to name `on`, `Note` and `OnCommand` only. Before deleting, confirm with `grep -rn 'Perf.suspended\|Perf%.suspended' core modules settings tests` that nothing reads it. `tests/test_surface_parity.lua`'s Perf case would go red if the live library made `suspended` part of the reached surface, so run the suite.

### C-9 (F-009) — Memoize class background colors per class

`core/Data.lua`, `GetBgClassColor`: cache by `classFilename` (`local bgCache = {}`, filled on first use), not only for the player. `NS.__ResetBgClassColor` clears the cache. Add an offline `targetSwap` scenario to `tests/perf.lua` (`ApplyBarColors("target")` with `useClassColorBg = true`) asserting 0 bytes/iter. A scenario is not a test case, so no inventory change.

### C-10 (F-010) — Honest migration failure

`core/Database.lua:476`: re-word the line to "Settings upgrade stopped at v%s -> v%s; it will retry on the next login". Wrap `migrateAllProfiles()` and the two backfills (`:506-518`) in one `pcall`, reported the same way, so a malformed profile costs the upgrade and not `OnInitialize`. Add a `tests/test_database.lua` case with `units = "x"` in a stored profile (`-- red under: drop the pcall`). This moves the pass count by 1.

### C-11 (F-011) — After U-1 is re-vendored

Delete the `ShowPanel` wrapper and `Host.HookPanel`, and replace them with the library's listener or callback. `Host.PANEL_NAME` goes too, unless a test reads it.

### C-12 (F-012) — `/at profile new`, one adoption

`settings/Slash.lua:594-595`: AceDB's `SetProfile` on a new name already starts from defaults. Drop the `ResetProfileCounted` call and print the created line. If the counted `[Set]` line is wanted, keep the reset and skip it only when the profile did not exist before `SetProfile`. `tests/test_slashprofile.lua` gets a case asserting one `OnProfileChanged`/`OnProfileReset` total for `new` (`-- red under: restore the reset`).

---

## Standards conformance (per change)

| Change | Conformance note |
|---|---|
| C-1 | client-quirks-§2 (`nil` comparison until §6 is probed), the same shape savedvariables-§5 already mandates for stored values (`== nil`, not `or`). events-frames-taint-§8 is unaffected, since no value reaches a string operation |
| C-2 | slash-commands-§7 ("Every timer, ticker and `OnUpdate` is canceled", v2.127.0). events-frames-taint-§1 (registration through `SafeRegisterEvent`) |
| C-3 | Option 1 conforms to slash-commands-§7. Option 2 is a ratified deviation, with the register as the single home per this repo's `CLAUDE.md`. Option 3 is a standards-process input |
| C-4 | automated-tests-§3 (release gate). Anti-pattern #52 (no position-named helpers) |
| C-5, C-6 | documentation-§3 (docs move with the change). C-6 makes no code change without an owner-approved spec |
| C-7 | slash-commands-§7 "Which refusal, by hold" (exact string, one helper). localization (enUS key verbatim). Rejected: a host-side feature-verb wrapper, the dispatcher gate this file deleted (`settings/Slash.lua:140-165`) |
| C-8 | anti-patterns #56 (a degradation stub whose member set has drifted from the host's call sites) |
| C-9 | performance-§9 (offline scenario evidence) |
| C-10 | savedvariables (migrations are retried, never half-stamped) |
| C-11 | library-stack (additive upstream member, never a local fork) |
| C-12 | debug-logging-§10 (one line per act) |
