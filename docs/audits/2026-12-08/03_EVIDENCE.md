# 03 — Evidence

Every command was run from the repo root `/mnt/d/Profile/Users/Tushar/Documents/GIT/AbsorbTracker` at
`d5538e0` on 2026-12-08. Each citation was re-read before it was written here, and the cited text is
quoted beside it. Each count names its scope. Commands that run code went through
`~/.claude/dev-copilot/bin/ka0s-bounded`, and none exited 124 or 137.

**Scopes used**

| Scope | Covers |
|---|---|
| **default** | `git ls-files '*.lua' \| grep -vE '^(libs/\|tests/_kit/)'`, the layout-§1 denominator, which includes `tests/` |
| **load list** | the TOC-derived authored `.lua`, for runtime claims |
| **whole tracked set** | `git ls-files`, for line endings and packaging |
| **live docs** | `git ls-files 'docs/*.md' README.md CLAUDE.md DEPENDENCIES.md`, minus the frozen stores (`docs/audits/`, `docs/reviews/`, `docs/revendor/`, `docs/superpowers/`, `docs/investigations/`, `docs/automated-tests/<run>/`, `docs/perf-analysis/<run>/`) |

---

## E-0 — Standard source and repo kind

```
$ git -C ../WowAddonStandards status --porcelain          -> (empty)
$ git -C ../WowAddonStandards rev-parse HEAD              -> 969d90b85ff0d81d1f0e1d3cd3eb2d8ef96cd27f
$ git -C ../WowAddonStandards ls-remote origin refs/heads/master
969d90b85ff0d81d1f0e1d3cd3eb2d8ef96cd27f	refs/heads/master
$ head -1 ../WowAddonStandards/standards/STANDARDS.md     -> v2.127.0, 2026-12-07
$ dev-copilot-profile                                     -> profile=wow kind=addon reason=toc:## Interface
$ sed -n 19p ../WowAddonStandards/standards/ADDONS.md
| Ka0s Absorb Tracker | … | Retail · Forever | Enabled · Locked · Sim mode | unlock | next to Lock frame |
```

## E-1 — Skeleton

```
$ ls
AbsorbTracker.toc CLAUDE.md DEPENDENCIES.md LICENSE README.md core defaults docs libs locales media modules settings tests
$ git ls-files '*.py' '*.sh'      -> tests/_kit/run-automated-tests.sh
$ ls Bindings.xml                  -> No such file or directory
```

## E-2 — Lint

```
$ ka0s-bounded luacheck .
Total: 0 warnings / 0 errors in 92 files          (exit 0)
.luacheckrc:13  exclude_files = { "libs/", "docs/audits/", "docs/reviews/", "_dev/", "tests/_kit/" }
$ grep -nE '^ignore' .luacheckrc   -> (no output)
```

The scope is `.luacheckrc`'s file set: authored `.lua`, with `tests/` included.

## E-3 — Headless suites, both kit profiles

```
$ ka0s-bounded lua tests/run.lua
1150 passed, 0 failed, 1 skipped (1151 total)     (exit 0)
$ KA0S_KIT_CLIENT=forever ka0s-bounded lua tests/run.lua
1150 passed, 0 failed, 1 skipped (1151 total)     (exit 0)
$ sed -n 20p tests/_kit/framework.lua             -> Kit.VERSION = 68
tests/run.lua:361   "test_disabled",
README.md:7          Tests badge: 1150/1150
docs/test-cases.md:1423   Total **1150**
```

The single skip is the kit's `test_diagnostics_contract` opt-out case, which the addon declares.

## E-4 — Complexity (sighted runner, verbatim)

```
$ ka0s-bounded bash tests/_kit/run-automated-tests.sh --suite complexity --no-bundle
complexity: pass — 1 warning; 20361 NLOC, 3162 functions, avg CCN 1.8, max CCN 18; blindFiles 0, crashedFiles 0
record: newest bundle 20261104-042117 measured 6529089, 99 commit(s) behind HEAD
```

The `--no-bundle` output does not name the warned function. The same runner was run with bundling inside
a scratch `git clone` at `/tmp/claude-1000/s/260158023069/scratchpad/atcopy`, not in the repo. Its
`complexity.txt` names:

```
18   46  ...  (anonymous)@302-361@./tests/test_surface_parity.lua
tests/test_surface_parity.lua:302  test("parity: the Widgets stub carries every Widgets member the addon reache…
```

Newest release bundle: `docs/automated-tests/20261009-191726/` (1.11.0 → 1.12.0). The RESULTS.md watch
list has one *Accepted* entry, `tests/test_schema.lua`, which no release run has carried since.

## E-5 — Register and issue store

```
$ grep -n '^## Documented deviations' docs/ARCHITECTURE.md      -> 589:## Documented deviations
docs/ARCHITECTURE.md:599  | `events-frames-taint-§8` (SHOULD half) | 17 chat lines in `settings/Slash…
docs/ARCHITECTURE.md:600  | `localization-§1` | This addon ships **English only**: the `NS.L` seam is…
docs/ARCHITECTURE.md:601  | `options-ui-§13` (SHOULD: a tab holds at least two lines) | General's **B…
$ gh issue list --state all --limit 200 --json number,title,state,body,labels,url
33 issues; state:will-not-do = #16 #21 #22 #23 #26 #27 #28 #31; state:triaged (open) = #2 #3 #4 #5 #6 #8 #9 #15
no "[" status prefix in any title; ls docs/pending/LEDGER.md -> No such file or directory
```

The `options-ui-§13` trigger fired here (AT-93):

```
$ git log --format='%h %ad %s' --date=short -S'sim.stepDelay' -- settings/General.lua | tail -1
dcd01cb 2026-11-02 SF-FIX: Add the sim.stepDelay slider and pace every /at sim step by it (SG-AT-1)
settings/General.lua:354   group    = "Behavior",            (throttleWindow)
settings/General.lua:376   group    = "Behavior",            (sim.stepDelay)
settings/General.lua:377   subgroup = "Simulator",
settings/General.lua:345   -- The one row the Behavior tab draws. See the note at the head of this file for why the
tests/test_schema.lua:119  -- ONE TAB IS EXEMPT, by the owner's ruling rather than by a bespoke control: General > Behavior
tests/test_schema.lua:134  local EXEMPT = {    -- { ["<tab>"] = "<why>" }
```

## E-6 — Vendored payloads against the provenance tag

```
CLAUDE.md:47  Bundles [LibKa0s](https://github.com/tusharsaxena/LibKa0s) v1.124.1 (MIT).
CLAUDE.md:48  LibKa0s icons: chevron-down, chevron-up, clear, close, confirm, copy, eye, info, move, ph:question, reset, settings, volume-high.
$ grep -n 'Bundles \[LibKa0s\]' README.md   -> (none)
$ git -C ../LibKa0s archive v1.124.1 | tar -x -C $S/lib1241
$ diff -r $S/lib1241/LibKa0s libs/LibKa0s | wc -l                        -> 1648
$ diff -r $S/lib1241/LibKa0s libs/LibKa0s | grep -c 'Only in .*/lib1241/LibKa0s/media/icons'   -> 1647
$ diff -r $S/lib1241/LibKa0s libs/LibKa0s | grep -v 'media/icons'
Only in .../lib1241/LibKa0s/media/sounds: callout
$ diff -r $S/lib1241/testkit tests/_kit ; echo $?                        -> 0
AbsorbTracker.toc:29  libs\LibKa0s\LibKa0s.xml
```

The `callout` voice pack is undeclared. Because no `LibKa0s sounds:` line exists, the declaration is
`none`, and the pack's absence is correct. No `differ` line appears and no `Only in libs/…` line appears.

## E-7 — Packaging and `.gitattributes`

```
$ <AUDIT.md .pkgmeta three-check block>   -> (no output from any of the three)
.gitattributes:26  * text=auto eol=crlf
.gitattributes:36  *.sh text eol=lf
.gitattributes:37  *.py text eol=lf
$ tr -d '\r' < .gitattributes | diff - <canonical client-bound body from line-endings-§5>   -> (empty)
$ <check (e), the named-variable loop verbatim from the audit prompt>   -> 0
```

The scope of check (e) is the whole tracked set, 934 files from `git ls-files | wc -l`.

## E-8 — Layout cap census, and the TOC icon

```
$ git ls-files '*.lua' | grep -vE '^(libs/|tests/_kit/)' | wc -l      -> 92
$ … | xargs wc -l | sort -rn | sed -n 2,4p
   1103 tests/test_schema.lua
   1005 tests/test_display.lua
    936 tests/test_draghandle.lua
docs/ARCHITECTURE.md:609  ### Files over the 1500-line cap
AbsorbTracker.toc  ## IconTexture: media\logos\absorbtracker.logo.128.tga   (header: type 2, 128x128, 32 bpp)
```

The scope is the default scope. Nothing exceeds 1500 lines. Two files are in the 1000–1500 band, and
both were in it when the 2026-11-04 bundle was taken.

## E-9 — Re-vendor bundles

`AUDIT.md`'s payload-side walk: 79 tags vendored and 80 recorded, horizon 2026-08-25, 44 bundles, latest
`docs/revendor/2026-12-02-v1.124.1/`. Unrecorded tags: **0**.

## E-10 — Quirks blocks

```
docs/midnight-quirks.md:5    <!-- BEGIN vendored client-quirks … v2.127.0 -->   ; end marker :325
docs/forever-quirks.md:5     <!-- BEGIN vendored forever-quirks … v2.127.0 -->  ; end marker :313
$ diff <(sed -n '6,324p' docs/midnight-quirks.md | tr -d '\r') <(body of client-quirks.md)  -> (empty)
$ diff <(sed -n '6,312p' docs/forever-quirks.md | tr -d '\r') <(body of forever-quirks.md)  -> (empty)
docs/forever-quirks.md:317  None yet. The addon's own quirks, all measured on Retail or holding on both clients, stay in `docs/midnight-qu…
```

## E-11 — The disabled state: registration census and the AT-89 survivor

```
$ loadlist | xargs grep -nE 'Register(Unit)?Event|RegisterMessage|RegisterBucketEvent'
   -> SafeRegister helpers (core/AbsorbTracker.lua:158, :162), per-unit frames, AceEvent five, picker REGEN
core/Lifecycle.lua:87   local function StandDown()
core/Lifecycle.lua:96       if NS.HideSkinPicker then NS.HideSkinPicker() end
core/Lifecycle.lua:118      if NS.BusStandDown then NS.BusStandDown() end
core/Database.lua:17-19     NS.db.RegisterCallback(NS, "OnProfileChanged" | "OnProfileCopied" | "OnProfileReset", …)   (setup: survives)
core/SkinSetup.lua:505      NS.Skin.OnLooksChanged(function()                                (one-way; Info-3)
libs/LibKa0s/Skin.lua:711   function lib:OnLooksChanged(owner, fn)                           (no remove through :717)
modules/Sim.lua:158-159     frame:HookScript("OnShow" | "OnHide", Host.RefreshPage)          (one-way; Info-4)
```

The `C_Timer.After` census uses the load-list-equivalent scope, authored `.lua` with `libs/` and `tests/`
excluded:

```
$ git ls-files '*.lua' | grep -vE '^(libs/|tests/)' | xargs grep -n 'C_Timer.After'
core/SkinSetup.lua:367:    if why == "combat" and not noticeWaiting and type(_G.C_Timer) == "table" and _G.C_Timer.After then
core/SkinSetup.lua:369:        _G.C_Timer.After(NOTICE_RETRY, function()
```

The stood-down branch that the timer re-enters, and the write it reaches:

```
core/SkinSetup.lua:352  local noticeStore = {
core/SkinSetup.lua:354      set = function(v) local g = noticeGlobal(); if g then g.skinNotice = v end end,
core/SkinSetup.lua:357  function NS.MaybeShowSkinNotice()
core/SkinSetup.lua:360      if NS.IsStoodDown and NS.IsStoodDown() then
core/SkinSetup.lua:362          O.SkinNotice(nil, noticeStore, true)
```

AT-96, the direct write:

```
core/SkinSetup.lua:265      local function move(lock)
core/SkinSetup.lua:267          if p then p.locked = lock; return end
```

AT-97: `grep -rln skinNotice docs/*.md` returns **0** files (live docs).
`docs/schema.md:355  ## Named non-setting state`.

AT-98 and AT-99:

```
modules/Sim.lua:189     NS.Sim:AddListener(function() Host.RefreshPage() end)
modules/Sim.lua:193     local showPanel = NS.Sim.ShowPanel
modules/Sim.lua:194     NS.Sim.ShowPanel = function(...)
modules/Sim.lua:212     NS.Sim = {                 (library-absent stub, through :219)
modules/Sim.lua:213         IsActive = function() return false end,
$ grep -c 'parity:' tests/test_surface_parity.lua   -> 13   (Core, DebugLog, Options, Slash, Launcher, Bus, Schema x2, Perf, Lifecycle, Widgets, Skin x2; no Sim)
```

## E-12 — `tests/test_disabled.lua` against the ten steps (AT-92)

| Step | Verdict | Line |
|---|---|---|
| 1 Baseline, `R_on` non-empty | present | `bringUp()` helper, asserted in step 3's case |
| 2 Through the single write seam | present | `disable()` → `NS.SetByPath("enabled", false)` |
| 3 Registry empty by count and name, from the mock | present | `-- red under:` at `:122` |
| 4 No timer armed | present | — |
| 5 Every frame in `F_on` hidden | present | — |
| 6 Every event fired, reach per event | **partial** | `:199  for event in pairs(events) do ran = ran + M.__fire(event, "player") end`, which is live-set dispatch. `:215  local reached = M.__fireUnconditional(frame, "UNIT_ABSORB_AMOUNT_CHANGED", "player")` covers one event. `:224  NS.addon:OnEnterCombat()` is called by hand. `-- red under:` at `:184`. No one-way listener is fired. |
| 7 Live list, plus the feature-verb pin | **partial** | The disabled walk is present, but no perf-hold-alone pass exists. `grep -rn 'Not available during a performance capture' --include='*.lua' .` outside `libs/` returns **0** |
| 8 Launcher left and right | **partial** | `:411  assertFalse(menu:Find("Locked").enabled, "Locked is grayed while disabled")`. *Sim mode* is not asserted |
| 9 Re-enable from the current state | present | the "disabled 9" case |
| 10 Latch, both orders | present | `-- red under:` at `:561` |

AT-91, the perf-hold refusal sites:

```
settings/Slash.lua:339-342  if NS.IsStoodDown() then … print("Bars are suspended for a perf capture; run /at perf finish (or /at perf measure a) first")
modules/Sim.lua:84          function Host.Refusal()
modules/Sim.lua:85-86       "A performance capture is running: finish it first (/at perf finish)."
```

AT-90, the world rules:

```
$ grep -nE 'UnitAffectingCombat|IsInInstance|IsInGroup|InCombatLockdown' modules/Sim.lua libs/LibKa0s/Sim*.lua  -> (no output)
modules/Display.lua:323   if mode == "inCombat" then return not not UnitAffectingCombat("player") end
README.md:68              the window. It won't start in combat.
```

## E-13 — Inventories

```
NS.COMMANDS: 21 verbs: help config skin enable disable list get set reset resetall resetposition lock unlock toggle debug diagnostics sim perf update version profile
docs/ARCHITECTURE.md:200   … Twenty-one verbs (the reserved `skin`, the …     (undated)
docs/ARCHITECTURE.md:561   | `slash-dispatch.md` | Present | 21 verbs as measured on 2026-11-06, …
docs/ARCHITECTURE.md:53    **Fourteen majors bound by name** of the twenty-nine `libs/LibKa0s/` vendors …
distinct NewLibrary majors in libs/LibKa0s: 29 ; LibKa0s.xml <Script> lines: 107
```

## E-14 — The pre-formatted-line count behind the register row (AT-80 item 5)

```
$ grep -nE 'print\((\(|"[^"]*" *\.\.|.*\):format)' settings/Slash.lua settings/Schema.lua | wc -l   -> 16
$ grep -rnE 'print\((\(|"[^"]*" *\.\.|.*\):format)' core modules | wc -l                           -> 0
$ grep -nE 'UnitGetTotalAbsorbs|UnitHealth|GetThreat|AuraUtil' settings/Slash.lua settings/Schema.lua | wc -l -> 0   (trigger not fired)
```

The second command is also the evidence that AT-78 is closed.

## E-15 — Docs: map, hub shape and citations

```
$ wc -l < docs/ARCHITECTURE.md         -> 631
$ grep -n '^## ' docs/ARCHITECTURE.md
7 Overview · 35 Module Map · 111 Invariants · 137 Settings Schema · 172 Message Bus · 195 Slash Commands ·
240 Launcher · 255 The disabled state is total · 264 Event Subscriptions · 311 Taint Notes · 331 Frame layering ·
350 Tooltip placement · 379 Skins · 506 Known Limitations · 532 Documentation map · 589 Documented deviations ·
624 Performance & Profiler Attribution
```

Module Map runs 35–110, which is **76 lines**. Skins runs 379–505, which is 127 lines.

```
$ git ls-files 'docs/*.md' | grep -vE '<frozen stores>|^docs/ARCHITECTURE.md$' | wc -l   -> 22   (map rows: 22)
docs/ARCHITECTURE.md:557-568  Conditional table: slash-dispatch, midnight-quirks, forever-quirks, profiles,
                              message-bus, compat-layer (NA), debug, perf-analysis/README
                              -> no row for known-limitations.md, taint.md, forever-probes.md   (AT-95)
$ grep -noE '\b[A-Za-z0-9_./-]+\.(lua|toc|xml|md):[0-9]+' <live docs> | grep -vE '@[0-9a-f]{7,}|[0-9a-f]{7,}:' | wc -l -> 0
```

The citation sweep covered 24 live-doc files.

The AT-80 drift items, as quoted:

```
docs/module-map.md:1075   … `Widgets` is bound by name **without a seam**: `modules/Bar.lua` builds each bar's unlocked drag handle with `lib.DragHandl…
docs/module-map.md:950    | 12a | `core/WidgetsSetup.lua` | 47 | The `LibKa0s-Widg…
docs/ARCHITECTURE.md:128  - **Every LibKa0s seam publishes the same `NS` names whether the library loaded or not.** The ten
docs/settings-panel.md:72   … *Behavior*: the repaint throttle — how fast the bars may redraw during a burst of changes. …
docs/settings-panel.md:220  Behavior         [Update throttle (seconds)]
docs/smoke-tests.md:70    … Click **Behavior** → **[Update throttle (seconds)]** alone, no heading over it, …
```

## E-16 — Non-findings, measured

The load-list-equivalent scope is used where named.

```
$ git ls-files '*.lua' | grep -vE '^(libs/|tests/)' | xargs grep -nE 'SetOwner\('      -> 0   (no host tooltip anchoring)
SendChatMessage / macrotext                                                           -> 0   (§11 has no instance)
WOW_PROJECT_ID / GetBuildInfo / ForeverDB reads                                       -> 0
LSM30_ / ScrollUp-Up / SetBinding / Create("Keybinding")                              -> 0
Sim.Sample in authored code                                                           -> only tests/test_sample_names.lua:6-7 (the guard's comment)
core/Bus.lua:116-120   five Ka0s_AbsorbTracker_<PascalCase> constants; 0 literals at call sites
modules/Bar.lua:280    SetFrameStrata(LAYERS.STRATA.HUD) ; :284 SetToplevel(true) ; core/Constants.lua:119 LAYERS
core/LauncherSetup.lua:154-168  isEnabled/setEnabled, isLocked/toggleLock, isSimMode/toggleSim
settings/Slash.lua:124  diagnostics row ; :405 debug handler tests `diagnostics` first
```
