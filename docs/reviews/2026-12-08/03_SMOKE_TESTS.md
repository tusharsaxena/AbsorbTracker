# In-client smoke tests — AbsorbTracker (2026-12-08)

These checks need a game client. The headless suites already ran in Step 0b (see `01_FINDINGS.md`).

**Pre-flight (headless, once, after the changes land):** `lua tests/run.lua`, `KA0S_KIT_CLIENT=forever lua tests/run.lua` and `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` must all be green. `docs/test-cases.md` and the README badge must equal the new pass count.

**Pre-flight (client):**
- Retail 12.1.5 (`## Interface: 120105`) and, for the Forever rows, WoW Forever 1.60.1 (`16001`).
- `/console scriptErrors 1`.
- Use a character with an absorb source: a Discipline Priest (Power Word: Shield) or any class with a self-shield. A raid or Mythic+ key is needed for S-01's restricted-content arm.
- Take a SavedVariables backup of `AbsorbTrackerDB` before S-03 and S-10.

---

## S-01 — C-1: secret reads on the repaint path (F-001), also the client-quirks-§6 probe

- **Setup:** Run once on the code **before** C-1 and once after it. All three bars enabled. Target and focus set on a mob that gains a shield, or on a friendly player.
- **Steps:**
  1. Open world: shield yourself, pull a training dummy, and fight for 30 s with `/at debug on`.
  2. Restricted content (a raid boss or a Mythic+ key, where combat values go secret): shield yourself during the encounter.
  3. After each fight, `/at diagnostics` and read the debug console's `[Absorb]` lines.
- **Expected:** In both arms the bars update during the fight, with no Lua error and no red error count. `[Absorb] reads secret: …` appears at least once in the restricted arm, which confirms the value really was secret.
- **Record for U-3:** on the **pre-C-1** build, whether `UnitGetTotalAbsorbs(unit) or 0` raised on a value the console confirmed secret (`raised` or `did not raise`).
- **Pass:** the post-C-1 build shows no error in either arm, and the pre-C-1 outcome is recorded.

## S-02 — C-2: the skin notice in combat (F-002)

- **Setup:** An account where `AbsorbTrackerDB.global.skinNotice` is nil and no other Ka0s addon has claimed the notice (rename their `skinNotice` keys in the SV backup, or test with AbsorbTracker alone).
- **Steps:**
  1. Pull a dummy, then `/reload` while still in combat.
  2. Stay in combat for 20 s.
  3. Leave combat.
- **Expected:** No picker appears during combat. It appears once, immediately after combat ends. With `/etrace` open, no repeated 5-second wakeups are attributed to the addon.
- **Variant:** repeat step 1, then `/at disable` while still in combat, then leave combat. No picker appears, and after `/reload` `AbsorbTrackerDB.global.skinNotice` is still nil.
- **Pass:** both expectations hold.

## S-03 — C-3: profile switch while disabled (F-003), after the owner's T3 decision

- **Setup:** Two profiles, `A` with `enabled = false` and `B` with `enabled = true`. Active profile `A`, so the addon is disabled.
- **Steps:**
  1. Settings → Absorb Tracker → Profiles: switch to `B`.
  2. Switch back to `A`.
  3. Repeat both switches with `/at profile use B` and `/at profile use A`.
- **Expected:** Switching to `B` brings the bars up (shown per their visibility rules). Switching to `A` takes them down. Both surfaces behave the same. If option 1 was chosen, `/run AbsorbTrackerDB` edits are documented as not waking the addon.
- **Pass:** the addon follows each switch on both surfaces.

## S-04 — C-4: no in-client effect

C-4 is a test-file refactor with no in-client effect. The headless pre-flight covers it.

## S-05 — C-5: docs only

C-5 changes documentation only and needs no client step.

## S-06 — C-6: BAR-18, recorded properly (F-006)

- **Setup:** Default profile, bars locked.
- **Steps:**
  1. `/at unlock`, drag the Player bar near the top-right of the screen, `/at lock`, and note its on-screen position. A screenshot works.
  2. General → Master controls → Master scale `1.0` → `1.5`.
  3. Set it back to `1.5` → `1.0`.
- **Expected:** Write `moved` or `stayed` for step 2, and the same for step 3, into `docs/smoke-tests.md` BAR-18.
- **Pass:** both outcomes are recorded as words, not as "pass".

## S-07 — C-7: the refusal under the perf hold (F-007)

- **Steps:**
  1. `/at perf start`, `/at perf measure b` (the suspended arm).
  2. `/at debug hold 50000`.
  3. `/at perf finish`.
  4. `/at disable`.
  5. `/at debug hold 50000`.
  6. `/at enable`.
- **Expected:** Step 2 prints exactly `[AT] Not available during a performance capture.` (with the cyan tag) and the bars stay hidden. Step 5 prints the collection's disabled line naming `/at enable`.
- **Pass:** each line is exact and nothing paints.

## S-08 — C-8: no client-visible effect

C-8 has no client-visible effect. As a check of the stub path only: rename `libs/LibKa0s/LibKa0s.xml` in a throwaway install copy, `/reload`, then `/at perf`. It prints the "LibKa0s … unavailable" line and raises no error.

## S-09 — C-9: class background on target swap (F-009)

- **Setup:** Target bar enabled with *Class color* on for its background.
- **Steps:** Tab-target through five different classes of players or NPCs. Then `/run collectgarbage("collect") UpdateAddOnMemoryUsage() print(GetAddOnMemoryUsage("AbsorbTracker"))`, make 50 target swaps, and run the same line again.
- **Expected:** The background tint follows each class, and memory growth across the swaps is flat.
- **Pass:** colors are correct and there is no per-swap growth.

## S-10 — C-10: a malformed stored profile (F-010)

- **Setup:** SV backup taken. Edit `AbsorbTrackerDB.profiles["<another profile>"].units = "x"` with the game closed.
- **Steps:** Log in.
- **Expected:** One chat line saying the upgrade stopped and will retry. The addon still loads, its panel opens and `/at` answers.
- **Pass:** no Lua error at login. Restore the backup afterwards.

## S-11 — C-11 (after U-1 is re-vendored)

- **Steps:** `/at sim`, then close the SIM window with Escape, then re-open it from General's sim control.
- **Expected:** The General page's sim control reflects the panel state each time.
- **Pass:** the state matches on show and on hide.

## S-12 — C-12: `/at profile new` (F-012)

- **Steps:** `/at debug on`, then `/at profile new Smoke`.
- **Expected:** The debug console shows **one** `[Profile]` or `[Set]` adoption line, and the bars repaint once.
- **Pass:** exactly one adoption line.

---

## Regression suite

- `/reload` is clean, and login → first-time defaults populate on a fresh profile.
- The ADDON_LOADED → PLAYER_LOGIN → PLAYER_ENTERING_WORLD sequence runs with no error.
- Combat enter and leave with all three bars visible. An unlocked profile re-locks at the pull with one chat line.
- `/at disable` → no bar, and `/at debug events` still answers. `/at enable` → the bars return.
- Every option on General and Appearance is toggled once, a profile switch, copy and reset each run, and the Profiles page opens.

## Cross-addon (in-client half of the pass)

Load the roster addons together. Type each one's root (for this addon, `/at` and `/absorbtracker`) and confirm it reaches its own addon. Then open Settings → AddOns and confirm each addon appears exactly once, and each multi-page addon's pages appear once each.

## Secret-value spot-check

S-01 covers it. Also run `/at diagnostics` in combat in restricted content: the report prints the sentinel for the secret absorb, never a raw value, and raises no `table.concat` error.

## Performance spot-check

For F-009 / C-9, the evidence is the new offline `targetSwap` scenario (0 bytes/iter, compared within one run). An in-client `/at perf` capture is optional. If taken, follow the two-arm protocol, read the `appearance` bucket rather than the frame delta, and record it with `/dev-copilot:wow-perf-analysis`.

---

## Sign-off

| ID | Tested? | Pass/Fail | Notes |
|---|---|---|---|
| S-01 / C-1 | | | pre-C-1 outcome for U-3: |
| S-02 / C-2 | | | |
| S-03 / C-3 | | | T3 option chosen: |
| S-04 / C-4 | n/a | | headless |
| S-05 / C-5 | n/a | | doc |
| S-06 / C-6 | | | step 2: moved/stayed; step 3: moved/stayed |
| S-07 / C-7 | | | |
| S-08 / C-8 | | | |
| S-09 / C-9 | | | |
| S-10 / C-10 | | | |
| S-11 / C-11 | | | after U-1 |
| S-12 / C-12 | | | |
