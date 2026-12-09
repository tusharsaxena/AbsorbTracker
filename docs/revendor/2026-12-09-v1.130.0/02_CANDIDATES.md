# Candidates: LibKa0s v1.129.0 -> v1.130.0

Sources, in order: `git -C ../LibKa0s log --oneline v1.129.0..v1.130.0`, the v1.130.0 `CHANGELOG.md` block (each item's *What a consumer owes*), and the `Since` markers of `docs/api/Options/version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.12.2.1.2.5.2-docs.md` and `docs/api/Sim/version-8.3.13.6-docs.md` against the documents this addon was on. Cross-checked against every consumer list in Ka0sAddonsCommonTasks `docs/2026-12-09-ADDON_POLISH/GAPS.md` that names AbsorbTracker: G-06, G-11, G-23, G-36, G-37, G-47 and the late rows G-02 (joined) and G-48.

The 3g blocker (the stub's `RefuseInCombat`) is in none of the classes: it was fixed in the re-vendor commit.

## Class A: delivered on the copy, not offered

| Item | What reached the addon | Evidence |
|---|---|---|
| LG-05 (G-47) | FontGroup's *From skin* tooltip names *the General page > Skin*; *Use the skin's font* and *Use the skin's texture* say where the skin is set. Appearance's Text and Fill blocks pick the words up with no host edit; no test or smoke row quoted the old words. | Options document, *the skin tooltips name the Skin tab's place (LG-05)*; `settings/Appearance.lua:352`, `:454` |
| LG-01 (G-02 joined) | The Sim 7.3.12.5 document corrected in place. The re-read this addon owes finds nothing to change: `modules/Sim.lua:101-113` refuses combat, an instance and a group (H5); the `sim` verb, the launcher entry and the Master-controls box are the three surfaces (H7); `docs/debug.md:90` cites H8 for the `sim` diagnostics section, which the corrected H8 still asks for. | `docs/api/Sim/version-8.3.13.6-docs.md` H5, H7, H8 |
| LG-09 | OptionsFlow 4's stray-row report. No drawn row here trips it (01_DELTA 3g). | Options document, LG-09 |
| LG-03 (G-11, library half) | The composed Test mode row's `default = false`. This addon declares no `testModePath` (unlocking is its preview), so the row is never emitted; the consumer half is candidate B2. | `settings/General.lua:56`, `:128` |
| G-48 | Standard v2.129.0: under the unlock-is-preview exception an unlocked display is not refused by the simulator. `Host.Refusal` does not refuse an unlocked display, which is what the ruling now allows. | `modules/Sim.lua:101`; WowAddonStandards `f754dd1` |

## Class B: host change required

Ordered as the interview runs: live defect, then recorded gap, then capability; ties by blast radius.

### B1. `O.RefuseInCombat` on the Reset all settings confirmation (LG-07, G-37)

- What: refuse the Master-controls *Reset all settings* press and its StaticPopup's `OnAccept` in combat through the library's published refusal.
- Evidence: Options document, `RefuseInCombat(kind, subject[, subject2])` **O41** and *O.RefuseInCombat, the combat refusal for a host's own confirmation (LG-07)*; `CHANGELOG.md` v1.130.0, LG-07 ("every other host with a settings-page StaticPopup sweeps its confirmations"); GAPS.md G-37 consumers (AbsorbTracker named).
- Touches: `settings/General.lua` (`onResetAll`, `StaticPopupDialogs["ABSORBTRACKER_RESET_ALL"].OnAccept`), `tests/test_widgets.lua`.
- Live defect: the popup sits at `DIALOG` above the page's combat cover, so a player can open it, enter combat, and accept: the whole profile resets mid-pull, past the library's lock. The sweep found this one popup (`grep -rn StaticPopup settings`).
- Blast radius: additive (two guards); nothing deleted.
- Recommendation: **adopt**.

### B2. What Reset all settings does to the preview, pinned (G-11, consumer half)

- What: G-11 asks every host to check that Reset all settings ends its test mode and to pin it with a case. Here the test mode is the unlocked view (`lockIsPreview`), so the check is the lock's, and the `locked` reaction must be value-based (a reset that leaves the lock where it was prints nothing).
- Found while writing the case: `locked`'s shipped default is **unlocked** (`defaults/Profile.lua:119`), so Reset all settings unlocks and *starts* the preview, as a fresh profile does. options-ui-§15's "ended by Reset all settings" binds the session-only Test mode row this addon omits, so nothing is out of rule; the cases pin the behavior as it is, and the open question is side finding S-6.
- Evidence: `CHANGELOG.md` v1.130.0, LG-03 ("every other `testModePath` host adds a *Reset all settings ends test mode* case and checks its bound set takes a value"); GAPS.md G-11 consumers (AbsorbTracker named).
- Touches: a test only (`tests/test_helpers.lua`).
- Blast radius: additive, test only.
- Recommendation: **adopt**.

### B3. Name `docs/settings-rework/` in the Documentation map's out-of-scope sentence (LG-13, G-23)

- What: kit 73's prose gate skips `docs/seed-research/`, `docs/test-sim/` and `docs/settings-rework/`; every host keeping test-sim or settings-rework names both stores in the Documentation map. This one names `docs/test-sim/` and not `docs/settings-rework/`.
- Evidence: `CHANGELOG.md` v1.130.0, LG-13; GAPS.md G-23 consumers (AbsorbTracker named); `docs/ARCHITECTURE.md:356`.
- Touches: `docs/ARCHITECTURE.md`.
- Blast radius: additive, docs only.
- Recommendation: **adopt**.

### B4. `O.PageHeader{ layout = "Flow" }` for the Appearance page's Unit block (LG-06, G-36)

- What: let the library own the AceGUI container the Unit picker block draws into, instead of the host's hand-built bridge.
- Evidence: Options document, *O.PageHeader{ layout }, the band's AceGUI container (LG-06)* and the `PageHeader` row (`spec.layout`: OptionsHeader **2**); GAPS.md G-36 consumers ("AbsorbTracker (settings/OptionsSetup.lua:299-304: check whether its Unit-picker block hand-builds the same bridge)").
- The check: it does. `settings/UnitPanel.lua` hand-parents four AceGUI widgets into the plain band frame (`place`, `blockHalves`), keeps its own release ledger (`ctx.__chromeWidgets` / `__staleChromeWidgets`) and releases it one render late itself (`releaseStaleChromeWidgets`), which is the whole of what `layout` now does in the library, plus the pooled-hidden re-show the host never had.
- Touches: `settings/UnitPanel.lua`, `tests/test_panelpages.lua`, `docs/settings-panel.md` / `docs/module-map.md` where they describe the bridge.
- Blast radius: **replaces** host code: the quarter-cell placement becomes a Flow row of four quarter-width widgets, and the host's ledger release goes. Rendered geometry moves slightly (AceGUI Flow aligns the boxes on their `alignoffset`, where the host bottom-aligned them by hand), which only the owner's in-client smoke can confirm.
- Recommendation: **adopt** (GAPS.md names it, the bridge is exactly the one the minor retires).

### B5. Drop the runner's secret-simulator threading (LG-12)

- What: `Kit.expose` now publishes `secret`, `isSecret` and `reveal` where the runner leaves them nil, so `tests/run.lua:89` repeats what the kit does.
- Evidence: `CHANGELOG.md` v1.130.0, LG-12 ("runners that thread `Kit`, `secret` or `reveal` through may drop the line"); `docs/api/testkit/version-73-docs.md`.
- Touches: `tests/run.lua`.
- Blast radius: test harness only; the same three functions reach `T`.
- Recommendation: **adopt**: one line and its comment gone, no risk.

### B6. `d.panel.close = "session"` (LG-02)

- What: pin the sim step panel only while a session runs.
- Evidence: Sim document, *d.panel.close = "session"* (**Since 8**).
- Touches: `modules/Sim.lua`.
- Recommendation: **decline**. The panel is closable today (no `close`), and preview-mode asks for a pin only when no strip is certain to stay up; every bar this sim paints carries its own docked `SIM` strip for the whole session (`modules/Bar.lua:213-220`, `buildSimStrip`), so the step panel is not the marker.

### B7. Composer `needs` (LG-04)

- Recommendation: **decline**. No composed group here sits under a feature switch: the Appearance page's blocks depend on no switch on their page, and a mirrored unit replaces the rows (`disabledReplaces`) rather than dimming them (`settings/UnitPanel.lua:398`).

### B8. `O.Section(ctx, label, { parent })` (LG-08)

- Recommendation: **decline**. No bespoke editor draws a heading into its own container here.

## Class C: whole-module

Callout (minor 8, LG-10) and WaypointArrow (minor 4, LG-11) moved; neither is consumed (no lookup, 01_DELTA 3e), and nothing in this release changes the premise: the addon has no call-out and no waypoint. Settled, not re-offered.

## Not library candidates

- **G-06** (standard): GAPS.md asks AbsorbTracker to note the options-ui-§7 vs §16 tension in `docs/settings-rework/2026-12-09/02_PROPOSAL.md` row 161 as resolved by v2.129.0. That bundle is frozen and this command edits no bundle; the note belongs to the next settings-rework or standards re-vendor bundle. Side-findings row filed.
