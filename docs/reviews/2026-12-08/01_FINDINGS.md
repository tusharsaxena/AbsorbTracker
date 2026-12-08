# Review findings — AbsorbTracker (2026-12-08)

**Verdict: minor issues.** Nothing is Critical or High. Lint is clean, and both client profiles pass 1150 of 1151 cases (the one skip is the disclosed diagnostics-contract opt-out). The offline perf assertions hold, the vendored LibKa0s and test kit match their pinned tag, and the cross-addon pass shows no collision. Standard v2.127.0, released yesterday, sharpened two rules that this addon's code now misses: the skin notice's bare `C_Timer.After` retry (F-002) and its AceDB profile callbacks staying live while stood down (F-003). The hot repaint path also still truth-tests a value the addon's own docs call secret in combat (F-001). One test function has crossed CCN 15 since the last record, and that blocks the release gate (F-004).

**Resolved scope:** the whole repository (`all`), reviewed at `d5538e0` on `feat/2026-12-08-collection-sweep`, with a clean tree before this bundle was written. Addon v1.12.0, `## Interface: 120105, 16001`, Clients `retail+forever` (`roster_clients.py AbsorbTracker` → `retail+forever`), vendored LibKa0s v1.124.1 (`CLAUDE.md`: "Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.124.1 (MIT).").

**Standards cross-check: performed** against the Ka0s WoW Addon Standard **v2.127.0 (2026-12-07)**, read from the sibling checkout `../WowAddonStandards` at `969d90b`. That checkout is clean (`git status --porcelain` printed nothing), and its HEAD equals `git ls-remote origin refs/heads/master` (`969d90b85ff0d81d1f0e1d3cd3eb2d8ef96cd27f`). No network fetch was made, and no rule was reconstructed from memory.

---

## Measurement run (Step 0b: everything in this block was executed today, 2026-12-08)

Every run went through `~/.claude/dev-copilot/bin/ka0s-bounded` (written `B` below), started at the repo root, and wrote its output under a session scratch directory outside the repo. No committed artifact was written or modified.

| Suite | Result | Command | Counts |
|---|---|---|---|
| luacheck | **pass** | `B luacheck .` | `Total: 0 warnings / 0 errors in 92 files` |
| Headless suite, Retail | **pass** (1 declared skip) | `B lua5.1 tests/run.lua` | `1150 passed, 0 failed, 1 skipped, 1151 total`. The skip is `diagnostics contract: an addon that opts out lands the report and leaves logging off — this addon keeps the default …` |
| Headless suite, Forever | **pass** (1 declared skip) | `KA0S_KIT_CLIENT=forever B lua5.1 tests/run.lua` | `1150 passed, 0 failed, 1 skipped, 1151 total`, with the same skip |
| `--list` inventory, both profiles | **pass** (matches committed) | `B lua5.1 tests/run.lua --list > <scratch>/list_retail.md` and the same under `KA0S_KIT_CLIENT=forever` | Both outputs are 1423 lines. `diff <scratch>/list_retail.md docs/test-cases.md` is empty, and so is retail against forever. README badge `Tests-1150%2F1150_passing` (`README.md:7`) agrees with the run |
| Offline perf runner, both profiles | **ran**, all assertions held (exit 0) | `B lua5.1 tests/perf.lua` and the same under `KA0S_KIT_CLIENT=forever` | Retail api/iter · bytes/iter: absorbEvent 0.0 · 0.0; paintBars 12.0 · 48.0; repaintPass 12.0 · 0.0; appearancePass 87.0 · 424.4; settingsRead 0.0 · 0.0; probeOverheadOff 12.0 · 0.0; probeOverheadOn 12.0 · 0.5. 1000 absorb events coalesced into 1 repaint. The Forever run's dormant and armed probe rows match (12.0 · 0.0 / 12.0 · 0.5) |
| Complexity (sighted) | **pass**, 1 warning | `B bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle` | `1 warnings (fun rate 0.00), 20361 NLOC / 3162 funcs, avg CCN 1.8 (max 18)`. Kit revision 68 (`tests/_kit/framework.lua`: `Kit.VERSION = 68`), so the run is sighted. It reported no blind or crashed files. The warned function, found by repeating the runner's shadow step and running `lizard -l lua -L 1500 -w .` in scratch, is `./tests/test_surface_parity.lua:302: warning: (anonymous) has 46 NLOC, 18 CCN` (F-004) |
| `make test` | **not applicable** | none | No root `Makefile` |
| Vendor sync | **pass** at the pinned tag | `git -C ../LibKa0s archive v1.124.1 LibKa0s testkit \| tar -x -C <scratch>/lk`, then `diff -rq libs/LibKa0s <scratch>/lk/LibKa0s` and `diff -rq tests/_kit <scratch>/lk/testkit` | The kit diff is empty. The library diff contains only pruned media: 1647 `Only in …/media/icons` lines and `Only in …/media/sounds: callout`. The addon ships 13 icons, the ones its `CLAUDE.md` names. The working tree of `../LibKa0s` is at `v1.128.0-1-ge61a8c7c`, ahead of the vendored tag, so a diff against the working tree, rather than against the tag, would have reported drift that is not there |
| Cross-addon (4 classes) | **pass**, no collision. One expected mid-sweep split | The overlay's four loops, run from `GIT/` over the 21 rows of `WowAddonStandards/standards/ADDONS.md` (`set -- $(awk … ADDONS.md \| sed …)`; `N=21`) | **Class 1:** 40 roots, `cut -f1 roots \| uniq -d` printed nothing, and loaded source has zero raw `SLASH_*` assignments. AbsorbTracker holds `at` and `absorbtracker`. **Class 2:** two lines. 19 addons vendor v1.124.1 (`… Feed:4 ForeverDB:4 …`). LootHistory (v1.128.0) and TradeCraft (v1.127.0) differ only by **higher** minors (`Feed:5 ForeverDB:5`, plus `Recipes:1`). Across those two, every file that shares a minor is byte-identical after CR-normalization (DebugLogDiagnostics, Feed, FeedPreview, FeedRowFit, ForeverDB, WidgetsHeader). LibStub therefore resolves to the higher minor in a mixed session, so the hazard is latent, not live. **Class 3:** reference AbsorbTracker, 202 files. Only LootHistory and TradeCraft differ (the same version-ahead files above). **Class 4:** the Retail slot `120105` and the Forever slot `16001` are each uniform. AbsorbTracker's two-number line fits `retail+forever`. The provenance tags are 19 × v1.124.1, LootHistory v1.128.0 and TradeCraft v1.127.0. That is a re-vendor sweep in progress, not a cross-addon fault |

**Committed artifacts that disagree with today's run.** These are observations: stale is not non-compliant, and regenerating them is release work.

- `docs/automated-tests/RESULTS.md`. Its newest row is `20261104-042117` (commit `6529089`, 1058/1/1059, 2832 functions, max CCN 14, 0 warnings). The runner reports that bundle as "99 commit(s) behind HEAD". Today's run shows 3162 functions, **max CCN 18 and 1 warning** (F-004).
- `docs/performance.md:89`: "`appearancePass` asserts 81 API calls per pass", with 418.0 bytes. The runner has asserted 87 since 2026-11-01 (`tests/perf.lua:271`: `local APPEARANCE_API_CALLS, APPEARANCE_BYTES_CEILING = 87, 442`), and today's run measured 87.0 · 424.4 (F-005).
- `docs/test-cases.md` and the README badge **agree** with the fresh run.

In-client checks are not in this block. They are in `03_SMOKE_TESTS.md`.

---

## Medium

### F-001 — The repaint path truth-tests values the addon itself documents as secret in combat `[secret-value]` `[correctness]` (**unverified in-client**)

- **Where:** `modules/Display.lua:478` (`local totalAbsorb = UnitGetTotalAbsorbs(unit) or 0`) and `:479` (`local maxHealth = UnitHealthMax(unit) or 1`), on the hot path, plus the two debug-gated reads at `core/AbsorbTracker.lua:260` and `:372` (`local v = UnitGetTotalAbsorbs("player") or 0`).
- **Problem:** `x or 0` is a truth test. The addon's own catalog says the absorb value "IS secret" in combat (`docs/midnight-quirks.md:348`, AbsorbTracker-specific section). The vendored client-quirks block the addon carries (`docs/midnight-quirks.md:95`, restamped to v2.127.0 by `d5538e0`) states that a truth test on a non-boolean secret "is contested (§6); until it is probed, compare with `nil`". MultiMeters records `value or 0` raising on a secret number.
- **Impact:** If the raise is real for these returns, every in-combat repaint raises before it paints, and the bars freeze on their last value with a Lua error per pass. `modules/Timer.lua:18` clears `pending` first, so the throttle re-arms and the error repeats. The addon's own combat smoke results (BAR-1 to BAR-28, owner-marked) suggest the raise does **not** occur for these calls, or that the tested content returned plain numbers. That is exactly the probe client-quirks-§6 asks for, and this repo has not recorded it as one.
- **Reachability:** Any player, on a default profile, on every coalesced repaint in combat content where `UnitGetTotalAbsorbs` or `UnitHealthMax` returns a secret. Whether it raises is contested by the standard and unmeasured here, so this is graded Medium. If smoke check S-01 shows a raise, regrade to High.

### F-002 — The skin notice's combat retry is an uncancelable `C_Timer.After` that outlives a stand-down and can write SavedVariables while disabled `[lifecycle]` `[correctness]`

- **Where:** `core/SkinSetup.lua:367` (`if why == "combat" and not noticeWaiting and type(_G.C_Timer) == "table" and _G.C_Timer.After then`) and `:369` (`_G.C_Timer.After(NOTICE_RETRY, function()`). The stood-down branch is `:362` (`O.SkinNotice(nil, noticeStore, true)`). In the vendored library, that call runs `store.set(v)` when another addon has already claimed the notice (`libs/LibKa0s/OptionsSkinPicker.lua:1341-1343`).
- **Problem:** A login or `/reload` in combat on an account that has not seen the notice starts a five-second poll that re-arms until combat ends. Nothing can cancel it, because `C_Timer.After` returns no handle, and `StandDown` does not know about it. The addon's own `OnEnable` comment rules this shape out ("a bare timer would outlive a stand-down, which must leave nothing armed", `core/AbsorbTracker.lua:132`). The library's own doc comment says "No timer: a stand-down must leave nothing armed" (`OptionsSkinPicker.lua:1329`). The first-run picker beside it already defers on the `PLAYER_REGEN_ENABLED` edge through a tracked target that the stand-down drops (`core/SkinSetup.lua:330`, `:293`).
- **Impact:** If the player disables the addon mid-fight, the timer still fires and writes `db.global.skinNotice` from a timer. slash-commands-§7 (v2.127.0) names this exact code ("The skin notice's combat retry in the per-addon `core/SkinSetup.lua` … is the measured case") and makes the cancelable shape a MUST. It also polls for the whole fight where one edge would do.
- **Untested:** no file under `tests/` references `MaybeShowSkinNotice` or `SkinNotice` (`grep -ln 'MaybeShowSkinNotice\|SkinNotice' tests/*.lua` prints nothing). The `tests/test_disabled.lua` step 4 case ("no timer, ticker or OnUpdate is left armed") never drives this path.
- **Reachability:** A player who logs in or reloads during combat before the account has recorded `SKIN_NOTICE_VERSION` 1. The SavedVariables write needs that player to also disable the addon before combat ends while a sibling addon holds the claim. Narrow, but a shipped path.

### F-003 — The AceDB profile callbacks stay registered while stood down, and they are also the addon's only route to re-enabling on a profile switch `[lifecycle]` `[design]`

- **Where:** `core/Database.lua:17-19` (`NS.db.RegisterCallback(NS, "OnProfileChanged", NS.OnProfileChanged)`, and the same for `OnProfileCopied` and `OnProfileReset`). `core/Lifecycle.lua`'s `StandDown` does not touch them. The body that runs is `adoptProfile` (`core/AbsorbTracker.lua:391-443`), which re-reads the latch at `:426` (`NS.SyncEnabledHold()`).
- **Problem:** slash-commands-§7 as of v2.127.0 (`slash-commands.md:215`) requires "every callback registration on a registry that offers an unregister" to be unregistered at stand-down and re-registered at stand-up, and to be counted in `tests/test_disabled.lua`'s `R_on`. AceDB's callbacks are a CallbackHandler registry. Here, though, the callback is load-bearing **while** disabled: switching to a profile whose `enabled` is true is how a disabled addon comes back up without `/at enable`. An unregister applied mechanically would leave the latch reading the old profile.
- **Impact:** Today a disabled addon runs the whole `adoptProfile` body on every profile switch, copy or reset: migrations, `ResetProfileToSkin` writes, `ApplySkinChoice`, the guarded UNITS publish and a panel refresh. That is setup work rather than a feature, but it is a registration the new rule says must be gone. The obvious compliant edit would break re-enable-by-profile.
- **Reachability:** A player with the addon disabled who switches, copies or resets a profile from the Profiles page or `/at profile`.

### F-004 — A test function has crossed CCN 15, which blocks the release gate `[complexity]` `[tests]`

- **Where:** `tests/test_surface_parity.lua:302` (`test("parity: the Widgets stub carries every Widgets member the addon reaches", function()`), measured today at 46 NLOC and **CCN 18**.
- **Problem:** The committed record's maximum is 14 with 0 warnings (`RESULTS.md`, row `20261104-042117`). This is the only function in the default scope above 15. Most of the CCN is dense `and`/`or` defaulting inside three nested loops over `{ live, degraded }` arms, not tangled control flow.
- **Impact:** automated-tests-§3's release gate needs zero functions above CCN 15. The next `/dev-copilot:bump-version` reads the fresh `manifest.json` and refuses the tag. The commit gate is unaffected, by design.
- **Reachability:** The maintainer, at the next release. No runtime effect, so capped at Medium.

---

## Low

### F-005 — `docs/performance.md` still quotes the pre-2026-11-01 `appearancePass` figures `[docs]`

- **Where:** `docs/performance.md:89` ("`appearancePass` asserts 81 API calls per pass", with 418.0 bytes) against `tests/perf.lua:271` (`= 87, 442`) and today's run (87.0 · 424.4).
- **Impact:** A reader comparing a fresh run against the write-up sees a six-call regression that is not one. The runner's own comment (`tests/perf.lua:265`, "RE-DERIVED 2026-11-01 (FS-AT-FIX). The call count went 81 -> 87 …") has the reason the write-up lacks.
- **Reachability:** Documentation only.

### F-006 — Master-scale drift is filed as "pending BAR-18", but BAR-18 carries a result with no outcome `[docs]`

- **Where:** `docs/ARCHITECTURE.md:526` ("**A Master scale change may move a dragged bar** (unverified in a client)") and `:529` ("Pending smoke check BAR-18 (review S-05)"), against `docs/smoke-tests.md:147` (BAR-18, "Confirm or refute only … Record `moved` or `stayed` for each change. Result: pass (owner-marked 2026-10-10)").
- **Problem:** BAR-18 asks for `moved` or `stayed`. "pass" answers neither, and the limitation still reads as pending eight weeks later. The 2026-10-07 review deferred F-005/C-6 on this exact result.
- **Reachability:** Documentation only. Any runtime effect is the open question itself.

### F-007 — `/at debug hold` under the perf hold prints its own wording, while the other feature verbs are not refused at all `[ux]`

- **Where:** `settings/Slash.lua:339-342` (`return print("Bars are suspended for a perf capture; run /at perf finish " .. "(or /at perf measure a) first")`). The dispatcher's gate reads only `enabled` (`settings/Slash.lua:770`, `isEnabled = function() return NS.GetSetting("enabled") ~= false end`).
- **Problem:** With only the `perf` hold taken, `lock`, `unlock`, `toggle` and `update` run normally (they write while the addon is stood down), but `debug hold` refuses with a sentence of its own. slash-commands-§7, "Which refusal, by hold", fixes the perf-hold line as exactly `Not available during a performance capture.`, from one host helper. No source file in the repo carries that string (`grep -rn 'Not available during a performance capture' --include='*.lua' . | grep -v '^./libs\|^./tests/_kit'` prints nothing).
- **Reachability:** A player who types a feature verb during a `/at perf` suspended arm, which is a diagnostic session.

### F-008 — The Perf degradation stub keeps a field and a comment for a reader that no longer exists `[naming]` `[dead-code]`

- **Where:** `core/PerfSetup.lua:26` (`suspended = false,`) and `:21` ("the show-decision ladder (`suspended`)"). Nothing in `core/`, `modules/` or `settings/` reads `Perf.suspended`, and the ladder asks the latch (`modules/Display.lua:364`, `if NS.IsStoodDown() then return false end`). The 2026-10-07 review's F-006 removed the test that pinned the field, and left the field.
- **Reachability:** A comment and an unread stub field. No runtime effect.

### F-009 — The class-color background allocates a fresh table on every target or focus swap `[perf]` (unmeasured offline)

- **Where:** `core/Data.lua:295` (`local c = {`), memoized only for `unit == "player"` (`:300`). It is reached from `NS.ApplyBarColors` on every `PLAYER_TARGET_CHANGED` / `PLAYER_FOCUS_CHANGED` (`core/AbsorbTracker.lua:313`) and from every appearance pass.
- **Impact:** One small table per swap, and only with *Class color* on for the background (`defaults/Profile.lua:69`, `useClassColorBg = false`). It is garbage on a path that fires constantly in ordinary play. No offline scenario drives a swap, so the size is unmeasured.
- **Reachability:** A player who turns on class-color background for the target or focus bar, on every target or focus change.

### F-010 — The migration failure line overstates what it left alone `[error-handling]`

- **Where:** `core/Database.lua:476` (`NS.Format("Settings upgrade stopped at v%s -> v%s; saved settings were left as they were", …)`). Pre-ladder work runs outside any `pcall` (`:506`, `local lifted = migrateAllProfiles()`, and the backfills after it).
- **Problem:** A step raises from inside `forEachProfile`, after earlier profiles in the same step were already mutated, so "left as they were" is not true for them. The steps are idempotent and the stamp is not advanced, so the retry is safe. Only the sentence is wrong. A malformed profile (for example a non-table `units` or a string `schemaVersion`) raises in `MigrateProfileToV3` before the ladder, unguarded, and takes `OnInitialize` with it.
- **Reachability:** Only a corrupted or hand-edited `AbsorbTrackerDB`.

### F-011 — The sim host patches a library instance method and reaches the library's panel through a global name `[design]` (upstream ask)

- **Where:** `modules/Sim.lua:194` (`NS.Sim.ShowPanel = function(...)`), wrapping `NS.Sim.ShowPanel` (`:193`), and `:155` (`local frame = _G[Host.PANEL_NAME]`), where `:141` builds that name as `addonName .. "SimPanel"`.
- **Problem:** The host replaces a method on the `LibKa0s-Sim-1.0` instance and finds the library's window through a naming convention the library does not publish as API, all to learn when the panel shows and hides. A library rename of that frame, or a `ShowPanel` that the library calls internally through an upvalue, silently stops the General page refresh. Nothing raises.
- **Reachability:** No player today. It is a maintenance hazard that bites at the next Sim minor which changes either detail.
- **Direction:** an additive panel show/hide listener on `LibKa0s-Sim-1.0` (upstream, listed in `02_PROPOSED_CHANGES.md`), then drop the patch. Not a local re-implementation.

### F-012 — `/at profile new` runs the profile adoption twice `[perf]` `[debug-log]`

- **Where:** `settings/Slash.lua:594` (`db:SetProfile(name)`, which fires `OnProfileChanged`) followed by `:595` (`NS.ResetProfileCounted(db)`, which fires `OnProfileReset`).
- **Impact:** Two full `adoptProfile` runs: two skin applications, two three-bar appearance passes and two `[Profile]`/`[Set]` debug lines for one command. The reset exists to produce the counted line.
- **Reachability:** Any player who runs `/at profile new <name>`.

---

## Upstream and cross-repo (these do not land in this repo's own files)

No defect was found under `libs/` or `tests/_kit/`. Two asks go out of this repo:

- **LibKa0s, `LibKa0s/Sim.lua`:** an additive panel show/hide listener (F-011). This is an additive member, not a fix.
- **WowAddonStandards, client-quirks-§6:** this addon is a natural probe for "a truth test on a non-boolean secret" (F-001). Its combat smoke results are evidence the open question needs. Recording them is a standards-process input, not an issue against anyone.

---

## Non-findings worth recording (checked, clean)

- **Buckets match brackets.** Five buckets are declared (`core/PerfSetup.lua`: `absorbEvent`, `repaintPass`, `paintBar` within `repaintPass`, `appearance`, `visibility` within `appearance`), and each is reached: `core/AbsorbTracker.lua:284`, `modules/Timer.lua:51`, `modules/Display.lua:494`, `:305`, `:424`. Every gate is the plain `Perf.on` field read through a load-time upvalue. The dormant-probe scenario holds at 0.0 bytes/iter under a 24-byte ceiling.
- **The stand-down is one latch** (`core/Lifecycle.lua`), with the `perf` and `disabled` holds. `ADDON_EVENTS` (`core/Lifecycle.lua:69-72`) is compared against the live set by `tests/test_disabled.lua`, and step 6 asserts `__fireUnconditional` reach (`tests/test_disabled.lua:215`).
- **Events.** The per-unit `RegisterUnitEvent` frames are created once and only re-registered. Every registration goes through the `SafeRegister` helpers. No `OnUpdate` or `CreateFrame` runs per event.
- **Taint.** No protected API, secure template or `hooksecurefunc` exists in loaded source. The bars are plain frames, so `Show`/`Hide`/`SetPoint` in combat is legal.
- **Load list.** `tests/run.lua` and `tests/perf.lua` derive from the TOC (`test_loadorder.lua` pins both), and the two client profiles produce identical inventories.
- **Cross-addon.** See the measurement block. No slash collision, and no same-minor byte divergence.
