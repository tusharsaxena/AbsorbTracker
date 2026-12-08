# 04 — Technical Design

The remediation is keyed to the IDs in `02_DEVIATIONS.md`, measured against standard v2.127.0. Nothing
here needs a new library major. Every change sits in host code, tests or docs, and `libs/LibKa0s/`
stays as vendored (library-stack-§5).

---

## AT-89 — Make the skin-notice retry cancelable (slash-commands-§7)

**Today:** `core/SkinSetup.lua:367-372` arms an anonymous `C_Timer.After`. The only state it keeps is the
`noticeWaiting` boolean.

**Design:**

```lua
local noticeRetry            -- the handle; nil when nothing is armed

local function cancelNoticeRetry()
    if noticeRetry then noticeRetry:Cancel(); noticeRetry = nil end
    noticeWaiting = false
end
NS.CancelSkinNoticeRetry = cancelNoticeRetry

-- in NS.MaybeShowSkinNotice, replacing the C_Timer.After arm:
if why == "combat" and not noticeRetry and type(_G.C_Timer) == "table" and _G.C_Timer.NewTimer then
    noticeRetry = _G.C_Timer.NewTimer(NOTICE_RETRY, function()
        noticeRetry = nil
        NS.MaybeShowSkinNotice()
    end)
end
```

- `StandDown` (`core/Lifecycle.lua:87-119`) calls `NS.CancelSkinNoticeRetry()` beside its existing
  `NS.HideSkinPicker()`. Going through the existing stand-down keeps one latch and avoids a parallel
  teardown (anti-pattern #85, its second face).
- `StandUp` does not re-arm the retry. The next login, or the next `NS.MaybeShowSkinNotice` call site,
  covers it. A retry that was pending when the addon went down was waiting for combat to end, and the
  player turned the addon off in the meantime.
- **Alternative:** `NS.addon:ScheduleTimer`, if the kit's AceTimer mock records it in the step-4 timer
  set. Pick whichever shape `tests/_kit`'s step-4 census already sees, so the new test fails against the
  old code.

**Test (step 4 / step 6 extension):** add a case to `tests/test_disabled.lua`. Force
`O.SkinNotice` to answer `false, "combat"`, call `NS.MaybeShowSkinNotice()`, run `disable()`, then assert
the armed-timer census is empty. Advance the mock clock 5 s and assert zero `svWrites`. Add the comment
`-- red under: a C_Timer.After retry; a StandDown that skips CancelSkinNoticeRetry`.

## AT-90 / AT-90a — The simulator's world rules (preview-mode)

**Today:** `Host.Refusal` (`modules/Sim.lua:84-92`) has two rungs, a perf capture and no enabled bar.

**Design:** add the three world rungs, in the order the player is most likely to hit them:

```lua
function Host.Refusal()
    local line = NS.FeatureRefusal and NS.FeatureRefusal()      -- AT-91: disabled / perf hold
    if line then return line end
    if UnitAffectingCombat("player") then return L["The simulator doesn't start in combat."] end
    if IsInInstance()               then return L["The simulator doesn't start in an instance."] end
    if IsInGroup()                  then return L["The simulator doesn't start in a group."] end
    if not anyBarEnabled()          then return <existing line> end
end
```

- The library reads `refusal` inside `seam:Live`, so a library-absent session never calls it, and the
  stub path needs nothing.
- `IsInInstance()` returns two values, and only the first is read. These three are standard API on both
  clients, and the Forever kit profile already mocks them (`test_client_globals` is green over them
  elsewhere). Check this when implementing.
- **Tests** in `tests/test_sim.lua`: one case per rung. Set the mock (`M.__setCombat(true)`, the instance
  stub, the group stub), call `NS.ToggleSimMode()` and `/at sim start fight`, then assert the refusal line
  printed once, `NS.Sim:IsActive() == false` and `NS.IsSimMode() == false`.
- **AT-90a:** with the rungs in place, `README.md:68` ("It won't start in combat.") is true. If the owner
  decides the instance and group rules should not apply here, that decision needs a
  `## Documented deviations` row keyed `preview-mode`, and the README sentence is re-read either way.

## AT-91 — One refusal helper, keyed by hold (slash-commands-§7, *Which refusal, by hold*)

**Design:** add one host function next to the latch, in `core/Lifecycle.lua` or wherever
`NS.IsStoodDown` lives:

```lua
function NS.FeatureRefusal()
    local lc = NS.lifecycle
    if not lc then return nil end
    if lc:IsHeld("disabled") then return NS.Slash and NS.Slash:DisabledLine() end
    if lc:IsHeld("perf")     then return L["Not available during a performance capture."] end
    return nil
end
```

- `disabled` wins when both holds are taken. That is the standard's order, because the player must
  hear the instruction that actually brings the addon back.
- Route these through the helper: `runHold` (`settings/Slash.lua:339-342`, which today prints the perf
  wording under **either** hold); `Host.Refusal`'s capture rung (`modules/Sim.lua:85-86`); and every host
  feature verb that can run while the perf hold alone is taken: `lock`, `unlock`, `toggle`, `update`,
  `resetposition`, `sim`. While `disabled` is held the dispatcher already refuses those on the library's
  line, so for them the helper only adds the perf rung.
- Add `L["Not available during a performance capture."]` to `locales/enUS.lua` as a literal key (the
  `test_prose` / localization-§7 shape). Format it once at the call site, as v2.127.0's
  events-frames-taint-§8 paragraph allows.

## AT-92 — Complete conformance steps 6, 7 and 8 (slash-commands-§7, testing-§12)

- **Step 6:** replace the `M.__fire` loop at `:199` with a per-event reach loop over `R_on`:

  ```lua
  for _, e in ipairs(R_on) do
      local reached = M.__fireUnconditional(e.frame, e.event, e.unit)
      assertTrue(reached >= 1, "fired " .. e.event .. " reached no handler")
  end
  -- red under: a harness whose __fireUnconditional dispatches nothing; a loop that discards the count
  ```

  Then fire the one-way registrations while stood down: call each listener the Skin mock recorded for
  `OnLooksChanged`, and run the sim frame's `OnShow` script if the mock built it. Assert zero writes,
  zero prints and zero shows. After `enable()`, assert that one `APPEARANCE` publish replays.
- **Step 7:** add a pass with only `NS.Perf.Suspend()` (no disable). Each feature verb prints exactly
  `Not available during a performance capture.` once and reaches no write seam, and each reserved verb
  answers normally. This depends on AT-91.
- **Step 8:** in the right-click block, add
  `assertFalse(menu:Find("Sim mode").enabled, "Sim mode is grayed while disabled")` and a
  `menu:Click("Sim mode")` that writes nothing and starts no session.

## AT-93 — Retire the `options-ui-§13` row (audit-review-history)

- Move `docs/ARCHITECTURE.md:601` into `docs/recorded-decisions.md` → *Retired register rows*, worded:
  "Retired 2026-12-08 (audit AT-93): the trigger fired at `dcd01cb` (2026-11-02), when `sim.stepDelay`
  became the Behavior tab's second row".
- Remove the `Behavior` entry from `EXEMPT` (`tests/test_schema.lua:134`) and its comment block
  (`:119-126`), so the two-line assertion covers the tab. It passes today, which is the evidence for the
  retirement.
- Update the comment at `settings/General.lua:345-346`.

## AT-94 — Hub shape (documentation-§3)

- **Module Map spill:** replace `docs/ARCHITECTURE.md:35-110` with five to ten lines: the four folders,
  the bound-majors sentence, and one link to `docs/module-map.md`. Its table, `### Per-client features`
  included (v2.124.0: a per-client table spills whole), moves into `module-map.md`, which already carries
  the per-file table. Merge the two rather than keeping both. Before deleting any hub row, check that
  `module-map.md` covers what that row says.
- **Toward ~400 lines:** move `## Skins` (`:379-505`) into a new Tier 3 `docs/skins.md`, and register it
  in the Addon-specific table. It is not a mandated section, and it overlaps `settings-panel.md` →
  *The Skin tab and the first-run picker*. Keep a three-line summary and the link. The projected hub size
  after both moves is about 450 lines. The rest is the SHOULD; report the shape, not the count.

## AT-95 — Three *Not applicable* rows (documentation-§3)

Append these to the Conditional table (`docs/ARCHITECTURE.md:557-568`):

| Doc | Status | Trigger |
|---|---|---|
| `known-limitations.md` | Not applicable | Known Limitations is under ~60 lines in the hub (as measured on 2026-12-08: 26 lines) |
| `taint.md` | Not applicable | Taint Notes is under ~60 lines in the hub (as measured on 2026-12-08: 20 lines) |
| `forever-probes.md` | Not applicable | No unanswered Forever probe; `docs/forever-quirks.md` → *This addon's own Forever quirks* reads "None yet" |

The map's coverage check is unchanged, because rows for absent files are allowed in the Conditional
table.

## AT-96 — The cross-profile `locked` restore (architecture-§5)

**Options, in order of preference:**

1. **Make the write unnecessary.** Restore the lock at profile-switch time rather than writing into the
   old profile. `NS.OnProfileChanged` already runs on a switch. If the picker is open with a pending
   `home` restore, close the picker there, restoring through `NS.SetByPath` **before** AceDB swaps, or
   record "restore pending" and let the old profile keep its stored value. That value was never changed,
   because previewing the unlock goes through `runLockVerb` on the then-current profile. Check whether
   the write is needed at all: if the unlock went through `NS.SetByPath` on `home`, then `home`'s stored
   `locked` already holds the previewed value, and the restore has to undo it. In that case option 2
   applies.
2. **Record it.** Add a `## Documented deviations` row keyed `architecture-§5` (class a): "the skin
   picker's preview restores `locked` on the profile it opened on, after a profile switch, by direct
   table write, because the schema seam addresses the active profile only". Give a re-check trigger:
   "LibKa0s-Schema gains a per-profile write". Name the write in `docs/schema.md`.

Either way, add a test: open the picker, switch profile, close it, then assert the old profile's
`locked` is restored and the active profile's is untouched.

## AT-97 — Name `db.global.skinNotice` (architecture-§5 (e))

Add this under `docs/schema.md` → *Named non-setting state*:

> ### `db.global.skinNotice`
> The version of the one-time skin notice this installation has seen. **Owner:** `core/SkinSetup.lua`.
> **Writer:** `noticeStore.set`, reached only from `NS.MaybeShowSkinNotice` → `LibKa0s-Skin`'s
> `SkinNotice`, at login, and on a stood-down login, where a seen record still silences later notices.
> **Readers:** the same store's `get`. No control, no schema row and no reset touches it. A
> `SKIN_NOTICE_VERSION` bump re-shows the notice once.

## AT-98 — Host member off the library instance (preview-mode)

Replace `modules/Sim.lua:193-201` with a hook driven from the host side:

- In the session listener at `:189`, call `Host.HookPanel()`, which is idempotent and does its existing
  work: find the frame and `HookScript` the pair once. The listener fires on start and on show changes.
- Check whether the panel can be shown without a session start (`/at sim panel`). If it can, call
  `Host.HookPanel()` from that verb's host route before `NS.Sim:ShowPanel()`.
- `NS.Sim` is then never assigned to after `NewSeam`. A test asserts
  `NS.Sim.ShowPanel == <the library's own function>` (capture `lib.Session`'s method before the host file
  loads).

## AT-99 — Sim parity case (testing-§8)

In `tests/test_surface_parity.lua`, mirror the Perf case's shape (`:253`):

```lua
test("parity: the Sim stub carries every Sim member the addon reaches", function()
  -- reached members: grep -rhoE 'NS\.Sim[:.][A-Za-z_]+' core modules settings | sort -u
  -- red under: a caller that starts reaching NS.Sim:Start / :Session with the stub unchanged
  local reached = { "IsActive", "Stop", "ShowPanel", "HidePanel", "IsPanelShown", "RunVerb" }
  local live, dead = loadLive().Sim, loadDegraded().Sim
  for _, k in ipairs(reached) do
      assertEqual(type(live[k]), "function", "live Sim lacks " .. k)
      assertEqual(type(dead[k]), "function", "Sim stub lacks " .. k)
  end
end)
```

Derive `reached` at test time from a file walk, as the Widgets case does, so the list cannot go stale.
Keep the walk in a named file-level helper (see Info-1) so this case does not become the next CCN
warning.

## AT-80 — Doc sync rollup (documentation-§5/§6)

One `/dev-copilot:sync-docs` pass:

1. `docs/module-map.md:1075`: rewrite the Widgets clause as "bound through `core/WidgetsSetup.lua`
   (`NS.Widgets`, live major or stub)".
2. `docs/ARCHITECTURE.md:128`: replace "The ten seams" with a rule ("every `*Setup.lua` seam listed
   under Module Map"), or name them.
3. `docs/settings-panel.md:72` and `:220`: add the `Simulator` subgroup's step-delay slider under
   Behavior, and *Sim mode* beside Lock frame in the Master-controls block.
4. `docs/smoke-tests.md:70` (PANEL-3): the same two additions. Re-mark the result as owed, because the
   owner has not marked the new layout.
5. `docs/ARCHITECTURE.md:599` register row: set "17" to "16", or reword it as the rule "every
   pre-formatted chat line in `settings/Slash.lua`".
6. `docs/ARCHITECTURE.md:200`: date "Twenty-one verbs" ("as measured on 2026-12-08"), or point at
   `docs/slash-dispatch.md`'s list.

## Info-1 — Release-gate blocker (not a deviation)

`tests/test_surface_parity.lua:302-361` is at CCN 18. Pull its member-derivation walk and its per-arm
field check into two named file-level helpers, for example `reachedMembers(pattern)` and
`assertArmCarries(arm, members, label)`. The AT-99 case reuses both. Do not build a dispatch table
inside the function (anti-pattern #43), and do not dump the body into a vaguely named helper
(anti-pattern #52). A characterization test is not needed, because the function is itself a test and
its assertions are the behavior. Re-run the sighted complexity suite and confirm `warnings == 0` before
the next tag.
