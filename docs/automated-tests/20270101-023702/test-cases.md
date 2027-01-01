# Test Cases

The full inventory of every headless test case in this repo, grouped by the suite file it
lives in. The `## Totals` table below counts the cases that run: its **Total** is the
authoritative pass count, and the README test badge and any count quoted in the docs must equal
it. A declared skip is listed by name in its group and counted on the `Skipped` row, never in
Total.

**Generated — do not hand-edit.** Regenerate with `lua tests/run.lua --list > docs/test-cases.md`.

### test_loadorder.lua (15)

- loadorder: tocFiles returns every addon lua file, in TOC order
- loadorder: core/MediaSetup.lua loads before core/Constants.lua
- loadorder: the settings seams load before every file-load reader, annotated
- loadorder: tocFiles skips libs, directives and comments
- loadorder: tocFiles converts backslashes to forward slashes
- loadorder: every derived path exists on disk
- loadorder: the runner loaded exactly the TOC's files, in the TOC's order
- loadorder: tests/perf.lua derives its list from the TOC too
- loadorder: xmlFiles returns every LibKa0s script the vendored XML lists, in its order
- loadorder: the runner loaded exactly the vendored XML's library files, in its order
- loadorder: the loaded library registered — NS.Perf is the lib, not the degradation stub
- loadorder: tests/perf.lua derives its library half from the vendored XML too
- loadorder: LibStub raises for a missing major without the silent flag
- loadorder: LibStub returns nil for a missing major with the silent flag
- loadorder: LibStub keeps the higher minor when a major registers twice

### test_schema.lua (53)

- FormatSchemaValue formats by type
- SchemaForPage keeps groups in registration order, which IS the Appearance tab strip
- Size and position runs Size, Position, Attach, Layer; Bar runs Fill, Background, Border; Text runs Font, Placement; each contiguous
- the page -> tab -> row-count partition is the designed one
- no tab holds fewer than two visible controls
- ValidateSchema resolves every real path against defaults (0 errors, 0 missing)
- ValidateSchema reports a planted path that does not resolve against defaults
- ValidateSchema flags an invalid page/type as a shape error
- ValidateSchema prints through NS.Print, resolved at call time, with no hand-typed tag
- FindSchemaRow returns the row for a known path and nil for an unknown one
- SetByPath writes the value and fires the row's own onChange with it
- a write stores, then logs its [Set] line, then runs the row's onChange, once each
- SetByPath falls back to broadcasting APPEARANCE for a row with no onChange
- the schema runtime is LibKa0s-Schema-1.0's, over the live schema array
- the minimap row survives a sweep, and a named reset still resets it
- SetByPath refuses a path with no schema row, and stores nothing
- SetByPath stores a table value as a copy, so the caller's table never aliases the store
- ApplyDefault deep-copies a color table so profiles never share one
- ApplyDefault is a no-op for a row with no default
- ResolvePath walks a dotted path
- ResolvePath returns nil for a missing branch instead of raising
- ResolvePath still handles a flat key
- SetPath writes through a dotted path and creates intermediate tables
- GetSetting and SetByPath round-trip a dotted path
- ValidateSchema resolves nested paths against defaults.profile
- SchemaForPage with no unit returns every unit's rows
- SchemaForPage filtered to a unit excludes the other units' rows
- the appearance page carries a full row set for all three units
- each unit's row set for a page is the same size
- the enable row is per-unit, lives on Appearance, and survives mirroring
- the Master controls tab is the canonical set, in order, and leads the General page
- there is no Test mode row beside Lock frame
- Reset all settings returns the lock to its shipped default
- the Behavior tab draws the throttle under Performance and the step delay under Simulator
- item 020: the Appearance and Master controls words
- every Size and position row this addon writes names its default
- no tooltip goes on after its default, except with the Multiplied by tail
- every Bar row this addon writes names its default, and a skin color says class color wins
- every Text row this addon writes names its default, and the skin's color says class color wins
- the mirror row exists for target and focus but not the player
- the mirror row is kept out of the auto-rendered body
- General's rows are the flat globals; each unit's one enable toggle is on Appearance
- FormatSchemaValue resolves the Slash major at load, never per call
- a build without LibKa0s-Slash-1.0 falls back to a minimal FormatSchemaValue
- degraded Schema stub: SetMany refuses the whole batch on one invalid entry
- degraded Schema stub: SetMany refuses an unknown path with its index
- degraded Schema stub: a valid SetMany stores both, reacts once each, announces per write
- degraded Schema stub: SetMany announces once through announceBatch when given
- degraded Schema stub: a writeThrough path with no row stores raw and announces a synthetic row
- degraded Schema stub: a row-less path outside writeThrough is still refused
- degraded Schema stub: row.normalize's answer is stored, and a nil answer refuses
- degraded Schema stub: Get forwards the instance id to a row's own get
- degraded Schema stub: ApplyDefault forwards the instance id to Set

### test_schema_integrity.lua (13)

- every schema row carries a label and a tooltip description
- every schema path is unique
- every schema row declares a default
- every row's default matches the value in defaults.profile
- every persisted profile default is reachable from a schema row
- every number row declares a usable min/max range
- every string row supplies a values source
- every row on every page carries a `group`
- every color row is immediately followed by its class-color companion
- no color row carries `disabledIf`, and every pair declares whose class it means
- every media-backed row answers a populated option list
- `disabledIf` names a real sibling setting
- every schema row lands on a page the panel actually builds

### test_layoutguard.lua (1)

- layout guard: every stored path keeps its type, page, default and range

### test_database.lua (40)

- RunMigrations migrates a fresh DB to the current version (7)
- a freshly-materialized global runs the ladder, because its default is pre-ladder
- RunMigrations leaves an already-current (v7) DB unchanged
- RunMigrations is idempotent across repeated runs
- RunMigrations v2 retires the legacy updateInterval profile key
- the account-wide schemaVersion default is 0 (savedvariables-§1)
- NS.SCHEMA_VERSION is the highest ladder step's `to`
- v2 clears updateInterval from every stored profile, not only the active one
- a step that raises leaves the stamp unmoved and says so once in chat
- a malformed profile in the pre-ladder sweep stops the upgrade with one line, stamp unmoved
- RunMigrations backfills throttleWindow from flatDefaults
- RunMigrations backfills a missing scalar per-unit key from the defaults
- RunMigrations deep-copies per-unit table defaults (no shared reference to defaults)
- RunMigrations does not overwrite an existing user value
- RunMigrations is a safe no-op when the DB is absent
- RunMigrations logs [Migrate] only when a version bump happens
- RunMigrations emits the [Migrate] lines for a v1->v11 upgrade in order
- InitDB produced a profile carrying every default key
- v3 migration lifts flat appearance keys onto the player unit
- v3 migration seeds target and focus disabled and mirrored
- v3 migration leaves the remaining global keys flat
- v4 drops the dead `hidden` key from every profile, not just the active one
- v5 maps showOnlyInCombat onto visibility on every profile, not just the active one
- v5 leaves a profile that never had the boolean on the shipped default
- v4 does not resurrect `hidden` via the defaults backfill
- v3 migration is idempotent
- v3 migration does not share nested tables between units
- the schema version lands on 8
- real AceDB init: a legacy flat profile is lifted onto the player unit, not overwritten by fresh defaults
- real AceDB init: a fresh install (no saved data) converges on factory defaults at v11
- InitDB lifts EVERY saved profile, not only the active one
- a profile that appears AFTER the upgrade is lifted when it becomes active
- the InitDB sweep and the profile-change lift compose without double-applying
- the per-profile stamp defaults to 1 so copyDefaults cannot mark a pre-v3 profile migrated
- a fresh install logs no [Migrate] lift line -- nothing was actually lifted
- a real upgrade still logs the lift, with an accurate count
- profile adopt: a same-state switch publishes APPEARANCE once
- profile adopt: an off-to-on switch publishes APPEARANCE once, not twice
- profile adopt: an on-to-off switch stands down and delivers nothing
- v10 moves a stored Ka0s Friz Quadrata TT to Ka0s Ubuntu on every profile, Blizzard's Friz kept

### test_profiledefaults.lua (9)

- profile defaults: an existing profile keeps target and focus off and linked
- profile defaults: every stored profile keeps its look, inactive ones included
- profile defaults: a bar the player turned on or unlinked stays that way
- profile defaults: the kept values survive AceDB's strip at the next switch
- profile defaults: a fresh install gets three enabled, unlinked bars and three off heal-absorb bars
- profile defaults: a profile made after the upgrade gets three enabled, unlinked bars
- profile defaults: a reset profile starts from the new defaults
- profile defaults: a pre-v3 profile restored after the upgrade starts with target and focus off
- profile defaults: a new profile's six bars stack from the center with no overlap

### test_units.lua (20)

- LIST is player, target, focus, then their heal-absorb bars, in render order
- AT-8: each heal-absorb bar reads its unit's token, its own kind and links to Player heal absorb
- AT-8: a linked heal-absorb bar takes Player heal absorb's look, never the Player bar's
- AT-8: Amount reads UnitGetTotalHealAbsorbs on a heal-absorb bar and UnitGetTotalAbsorbs on an absorb bar
- Get reads the unit's own value when it is not mirrored
- Get resolves to the player's value when the unit is mirrored
- player is never mirrored even if a mirror key is force-written
- Position is never mirror-resolved
- SetPosition writes the unit's own position while mirrored
- CopyFromPlayer snapshots every appearance key and clears the mirror
- a copied unit does not track later player changes
- CopyFromPlayer deep-copies color tables rather than sharing them
- CopyFromPlayer leaves position and enabled alone
- CopyFromPlayer is a no-op for the player itself
- CopyFromPlayer writes every key through the settings seam
- CopyFromPlayer logs one [Set] copy line with its row count, and no per-row line
- IsEnabled reads the per-unit flag and ignores the global hidden toggle
- all three bars ship enabled, so a new profile shows them all
- target and focus ship unlinked, each with its own look
- every per-unit appearance row is in APPEARANCE_KEYS, and vice versa

### test_envsetup.lua (7)

- EnvSetup: NS.Meta asks about THIS addon's folder, not its title or its frame prefix
- EnvSetup: NS.Meta degrades to nil when the client exposes no manifest reader
- EnvSetup: NS.Version prefers the TOC over this addon's own constant
- EnvSetup: NS.Version falls back to this addon's own constant
- EnvSetup degraded: an install with no LibKa0s still reads its own TOC
- EnvSetup degraded: a legacy-only surface yields nil, and the dead global is never called
- EnvSetup: the deleted shim is gone, and so is the file that was only ever the shim

### test_coresetup.lua (8)

- core: the secret seam is the library's, not a private copy
- core: NS.SECRET is the library's sentinel, live and degraded
- core: the perf descriptor names the folder and leaves the close control to the library
- core: NS.Print carries the [AT] tag and survives a secret arg
- core: NS.Print and NS.Util.print are the same object after the AceConsole reclaim
- core: the addon still prints, tagged, with LibKa0s absent
- core: NS.Format formats its parts into one tagged line, live and degraded
- core: the degraded SafeRegisterEvent isolates a raise and lists the name once

### test_mediasetup.lua (10)

- MediaSetup: NS.Icon answers the vendored path, extensionless
- MediaSetup: an icon the library does not ship answers nil
- MediaSetup: NS.MediaFont answers the vendored face, and an unknown face answers nil
- MediaSetup: the font this addon names is the face the library registers
- MediaSetup: FONT_MONO resolves into the payload, not into this addon's own media/
- MediaSetup: every mark this addon's windows draw is one the library ships
- MediaSetup: every icon CLAUDE.md declares has a file in the vendored copy
- MediaSetup: the seam is handed the FOLDER name, never a frame prefix or a literal
- MediaSetup: the LSM registration happens at file load, not at OnInitialize
- MediaSetup: with no library there is no art, and that is not an error

### test_debuglog.lua (14)

- the console's font resolves through the Media seam to the LibKa0s payload
- the descriptor tells the library the FOLDER name, not just the frame name
- and it takes that folder name from the vararg, not from a hand-typed literal
- the debug flag the library reads and writes is NS.State.debug
- the library-absent stub's SetEnabled acks the new state as one space-joined line
- the library-absent stub's RunDiagnostics prints the one absent line and writes nothing
- NS.Debug is published and reaches the console buffer
- our title and our font reach the descriptor
- the console checkbox the General page renders is wired to this addon
- /at debug on enables session state
- /at debug off disables session state
- /at debug (no arg) toggles the window, not the state
- /at debug on writes an [Init] summary naming our version, schema and profile
- the console checkbox label the library renders is prose, not its own STRINGS key

### test_slash.lua (22)

- NS.Print survives AceConsole's embed and stays the [AT]-prefixed printer
- bare /at opens the settings panel through the config verb, not the help index
- /at help prints the help index: header + one row per command
- unknown verb prints 'unknown command' then the help index
- /at version prints the addon version (slash-commands-§3)
- /at get <path> dispatches to the schema read
- /at list uses the mandated color scheme (slash-commands-§5)
- /at set <path> <value> writes through the schema and preserves path case
- /at set clamps out-of-range numbers to the row max
- /at options is aliased to /at config (no unknown-command error)
- /at config in combat refuses with a gray notice (options-ui-§2)
- OpenOptionsPanel logs [Cfg] refused in combat
- SetByPath logs one [Set] path = value line (debug-logging-§10)
- the schema CLI's list header the library renders is prose, not its own STRINGS key
- slash verbs: /at debug lowercases its sub-verb and keeps the remainder (EVENTS, HOLD)
- slash verbs: /at profile NEW <MixedCase> lowercases only the verb
- slash verbs: the stub's split agrees with the live dispatcher's over a corpus
- slash verbs: degraded /at debug events and /at profile current still answer
- slash verbs: degraded /at profile list lists from the store, plainly
- slash verbs: the stub's SplitVerb returns what the library's does, over a corpus
- slash verbs: /at profile list and bare /at profile list the same names in the same order
- slash verbs: /at profile list names the current profile even when the store leaves it out

### test_timer.lua (13)

- RequestRepaint coalesces multiple requests into one scheduled repaint
- the coalesced repaint paints every tracked unit, not just the player
- one coalesced pass counts one repaint, however many bars it painted
- a pass in which no bar painted counts no repaint
- a pass counts one repaint when only some of the bars painted
- RequestRepaint schedules the timer at the throttleWindow delay
- RequestRepaint hands AceTimer a clamped number, never the raw stored value
- OnAbsorbChanged requests a repaint for the player
- OnAbsorbChanged requests a repaint for any tracked unit, not just the player
- OnMaxHealthChanged requests a repaint for the player
- OnMaxHealthChanged requests a repaint for any tracked unit, not just the player
- OnEnterWorld requests a repaint
- seam: IsRepaintPending tracks the one-shot without arming or canceling it

### test_perf.lua (33)

- perf: the addon holds a real LibKa0s-Perf instance
- perf: the descriptor declares this addon's buckets, with their nesting
- perf: the capture OBSERVES visibility inside appearance, it does not just declare it
- perf: a standalone ApplyVisibility claims no parent rather than inventing one
- perf: the capture OBSERVES paintBar inside repaintPass, it does not just declare it
- perf: a standalone UpdateAbsorbBar claims no parent rather than inventing one
- perf: the throttle and console rows publish no restyle, because they have no stake in one
- perf: records identify this addon and land in its own global
- perf: the ring is reachable through its own global and nowhere in AceDB
- perf: brackets record nothing while capture is off
- perf: paintBar records when capture is on
- perf: paintBar does not count a bar that early-outed
- perf: repaintPass records one note per coalesced pass
- perf: every declared bucket is reached by a real bracket
- perf: suspend hides bars through the visibility ladder
- perf: suspend unregisters every unit event frame
- perf: suspend unregisters the lifecycle events
- perf: resume restores the lifecycle set from one definition
- perf: RequestRepaint no-ops while suspended
- perf: CancelPendingRepaint drops a queued pass
- perf: suspend leaves no repaint queued behind it
- perf: the suspended state is session-only, never persisted
- perf: lifecycle lines appear even with debug logging OFF
- perf: the slash verb dispatches into the lib
- debug: the flag still flips and acks with LibKa0s absent
- debug: /at debug names the missing library instead of erroring
- debug: every member the addon reaches for answers with LibKa0s absent
- perf: the schema with LibKa0s absent is the full one minus the composed rows, by tab
- perf: the addon loads with LibKa0s absent
- perf: /at perf explains itself instead of erroring with LibKa0s absent
- perf: the brackets and the show ladder survive LibKa0s being absent
- every perf step label the library renders is prose, not its own STRINGS key
- Perf: the descriptor hands the library the FOLDER name, not just the frame name

### test_visibility.lua (27)

- ShouldShowBar: a disabled unit wins even in combat
- ShouldShowBar: default (enabled, visibility=always) is shown
- ShouldShowBar: combat-only + in combat is shown
- ShouldShowBar: combat-only + out of combat is hidden
- ShouldShowBar: out-of-combat-only is the mirror of combat-only
- ShouldShowBar: never hides the bar in either combat state
- ShouldShowBar: an unrecognized visibility mode reads as always
- ShouldShowBar: the addon-wide enable gates every unit, whatever the per-unit flag says
- ShouldShowBar: combat-only shows when lockdown lags actual combat
- SyncUnitEventFrames registers each enabled unit on its own frame, one token each
- AT-8: a heal-absorb bar alone registers its unit's swap event, and its events repaint
- a disabled unit is registered for nothing at all
- enabling a unit registers it and disabling it again unregisters
- the target/focus swap events are registered only while that bar is enabled
- SyncUnitEventFrames reuses its frames — a re-sync must not leak a new set
- the UNITS message re-syncs the registrations
- OnEnterCombat applies visibility and requests a repaint
- OnLeaveCombat applies visibility and requests a repaint
- OnLeaveCombat never opens config, even with a stale panelOpenPending (options-ui-§2)
- combat rollup: OnLeaveCombat logs one [Combat] left summary with counts
- OnAbsorbChanged is silent on an unchanged value (no per-event spam)
- [Absorb] transition logs on a non-secret 0->nonzero change
- ShouldShowBar: unlocking bypasses visibility entirely
- seam: VisibilityReason names the rung ShouldShowBar decided on
- seam: LastAppliedVisibility reports what ApplyVisibility applied, debug on or off
- seam: SessionCounters returns a copy of the since-combat-start counters
- seam: the diagnostics accessors answer on a library-less load too

### test_fade.lua (15)

- fade: General carries a Window tab with the three fade rows, after Behavior and before Skin
- window tab: Tool window scale is the fourth row, 0.5 to 2, default 1
- window tab: Tool window scale's tooltip names this addon's own tool windows and Master scale
- window tab: a new Tool window scale reaches the open debug console at once
- fade: the profile defaults are on, 0.2 s in, 0.2 s out
- fade: the library reads this addon's fade from the active profile
- fade: the debug console follows the Window tab (fade off opens it at once)
- fade: a bar fades in to its opacity when shown and keeps the ramp through a repaint
- fade: a bar fades out when hidden, and is hidden only at the end
- fade: a bar shown again during its fade-out reverses and is never hidden
- fade: the fade off, or 0 s, shows and hides a bar at once
- fade: each bar's resting alpha is its opacity setting
- fade: unlocking fades in a bar the ladder hid, with its placeholder, and re-locking fades it out
- fade: a sim's start fades in the bars it alone shows, and its stop fades them out
- fade: the fade off shows and hides them at once on both routes

### test_bus.lua (12)

- bus, NewBusTarget, and the message catalog are published
- the catalog is exactly the five declared messages, walkable with pairs
- a receiver on its own target hears a message, then is silent after unregister
- two receivers of one message both fire (no (message,target) clobber)
- a message payload reaches the receiver after the message name
- REPAINT routes through Timer to one coalesced repaint
- APPEARANCE / VISIBILITY / POSITION route to their Display consumers
- sending a message with no subscribers is a harmless no-op
- the bus record is LibKa0s-Bus-1.0's, built under the folder name
- the catalog is strict: an undeclared key raises at the call site
- with LibKa0s absent, receivers still get a private working target and nothing is recorded
- with LibKa0s absent, a UNITS publish while disabled registers nothing

### test_data.lua (32)

- GetSetting reads the value out of the active profile
- GetSetting falls back to flatDefaults when the key is missing from the profile
- GetSetting falls back to flatDefaults when the DB is absent entirely
- GetSetting returns nil for a key that is neither in the profile nor the defaults
- GetSetting returns a stored `false` rather than falling through to the default
- SetByPath writes through to the active profile
- SetByPath refuses without raising when the DB is absent, and writes nowhere
- media fetchers return the hardcoded fallbacks when LSM is absent
- media fetchers return the LSM path when LSM resolves the configured key
- media fetchers fall back when LSM is present but the key does not resolve
- ClearLSMCache lets a late-loading LSM be picked up
- LSMValues yields a self-keyed map of the live LSM hash table
- GetBarColor returns the stored color when useClassColorBar is off
- GetBarColor substitutes the class color but KEEPS the stored alpha
- GetBorderColor honors useClassColorBorder and keeps its own alpha
- GetBorderColor returns the stored color when the toggle is off
- GetBgColor uses the DIMMED class color, not the raw one
- GetBgColor returns the stored color when the toggle is off
- GetFontColor honors useClassColorText and keeps its own alpha
- an unknown class keeps the CONFIGURED color, never a hue invented for the occasion
- GetBarAlpha clamps a hand-edited SavedVariable to the slider's own range
- GetThrottleWindow clamps a hand-edited SavedVariable to the row's own range
- the four class-color toggles are independent of each other
- media getters read through the unit's mirror resolution
- a media getter with no unit still resolves the player
- with LSM present, the media getter resolves the REQUESTED unit's own key, not the player's
- GetBarColor reads the requested unit's color
- class color on a target bar is the TARGET's class, not the player's
- a MIRRORED focus bar reads the player's swatch but takes the focus's class
- the background palette is per-unit too, and stays the DARKENED set
- three bar frames exist and the retired player aliases stay off the namespace
- each bar carries its own unit tag and its own backdrop table

### test_display.lua (48)

- RestoreBarPosition centers the bar when no position is saved
- RestoreBarPosition restores the saved anchor verbatim
- RestoreBarPosition clears the old anchors before re-anchoring
- UpdateBarAppearance sizes the bar from the profile
- UpdateBarAppearance derives the backdrop inset from borderSize (floor of a quarter)
- UpdateBarAppearance floors the inset to 1 for a hairline border
- UpdateBarAppearance scales the inset up with a thick border
- UpdateBarAppearance clears the backdrop before re-applying it
- UpdateBarAppearance pushes the resolved media into the backdrop
- UpdateBarAppearance makes the bar immovable and mouse-inert when locked
- UpdateBarAppearance restores drag + mouse when unlocked
- an untouched profile paints the same white text and full alpha it always did
- the Text tab's color reaches the absorb amount, alpha included
- barAlpha reaches all three paint sites, not just the appearance pass
- fontShadow reaches the absorb amount, and turning it off CLEARS the shadow
- Master scale is applied to the frame on every appearance pass
- Master alpha MULTIPLIES the per-unit barAlpha rather than replacing it
- UpdateBarAppearance re-applies the font from the profile
- the value text spans the bar, so a wider face is never clipped (SF-AT-1)
- UpdateBarAppearance reads a nil fontFlags as From skin, never handing SetFont nil
- UpdateBarAppearance ends by applying visibility
- ApplyVisibility shows the bar when the gate passes and hides it when it does not
- UpdateAbsorbBar is a no-op while the bar is hidden
- UpdateAbsorbBar is a no-op inside a /at debug hold window
- UpdateAbsorbBar paints again once the hold window has expired
- UpdateAbsorbBar scales the bar to max health and sets the absorb value
- UpdateAbsorbBar substitutes 0 / 1 when the absorb and health reads come back nil
- UpdateAbsorbBar writes the abbreviated value into the bar text
- UpdateAbsorbBar reports true when it paints
- UpdateAbsorbBar reports false for a bar it skipped
- UpdateAbsorbBar reports false while a /at debug hold is active
- each unit's enable flag governs only its own bar
- a disabled unit stays hidden even when the others are on
- an enabled target bar hides when there is no target
- the player bar never consults UnitExists
- visibility=inCombat gates every bar on PLAYER combat
- UpdateAbsorbBar reads the absorb of the unit it is painting
- UpdateBarAppearance sizes the bar it is given, not always the player's
- a mirrored unit paints with the player's size
- the player bar defaults to dead center
- target and focus default stacked above the player bar
- ForEachUnit walks all six units in order
- AT-8: a heal-absorb bar paints the heal absorb of its unit, never the damage absorb
- the absorb and max-health reads compare with nil, never truth-test
- a nil read paints 0 of 1, and a secret absorb reaches the status bar untouched
- a secret absorb and a secret max health both reach the widgets untouched
- the unlocked placeholder on a heal-absorb bar reads Heal absorb, and Absorb on an absorb bar
- a secret heal absorb and a secret max health reach a heal-absorb bar's widgets untouched

### test_display_preview.lua (19)

- an unlocked bar paints a placeholder fill against a 0..1 scale
- a locked bar paints no placeholder
- a live repaint leaves the unlocked placeholder alone
- UpdateAbsorbBar reports false while the bars are unlocked
- HoldPreview arms an expiry timer for exactly the announced duration
- the expiry timer clears the hold and republishes REPAINT
- a hold that expires while unlocked falls back to the placeholder
- ClearPreview reports whether a hold was actually live
- there is no test-mode flag left behind the lock
- a LOCKED bar does not preview
- a live repaint stands down while unlocked
- re-locking ends any /at debug hold and restores live data
- unlocking shows a bar the visibility dropdown or a missing unit would hide
- unlocking does not override the addon-wide or per-unit switch
- a hold that expires while unlocked falls back to the placeholder
- combat re-locks the bars, says so, and refreshes the panel
- combat with the bars already locked says nothing and leaves the panel alone
- unlocking will not happen in combat, and says why
- re-locking in combat is always allowed

### test_draghandle.lua (54)

- every bar body is registered for a left-button drag
- dropping a bar body saves the position to that bar's own unit
- dropping one bar leaves the other bars' positions alone
- the widget major is present, so the handle is not the degraded path
- every bar owns a drag handle: a named Button parented to the bar
- the handle is labeled with its own unit's name
- the handle moves its own bar, with the help icon from the Media seam
- every handle hands its placement to the widget's place spec, measured on its bar (PS-AT)
- the handle sits centered on its bar's top edge, the widget's gap clear
- a bar at the screen's top takes its handle under it, flipped
- the default stack keeps every unflipped handle and its shown sim strip clear of the bar above
- unlocking shows every bar's handle; locking hides it
- an unlocked handle is exactly as wide as its bar
- a handle over a narrow bar takes its own natural width instead
- a locked pass does not resize the hidden handle
- the combat re-lock hides every handle
- a locked handle refuses the drag and does not move the bar
- an unlocked handle drags its bar
- dropping a handle saves the position to its own bar's unit
- the handle and the bar body save through the same writer
- the strip's tooltip names the addon and says how to move this bar
- the strip's tooltip reads the lock on every hover
- the help mark has its own tooltip, with a footer saying how to put the strip away
- every bar's strip carries a close mark, the player bar included
- the close mark's art comes from the Media seam
- a strip with a close mark and a settings mark reserves room for both on both sides
- clicking X turns off exactly that unit's bar, through the schema seam
- clicking X leaves the bar's position, the other bars and the addon-wide enable alone
- clicking X prints one line naming the way back
- the close mark's tooltip says what X does and names the same way back
- every bar's strip carries all three marks: ?, settings and close
- the settings mark opens this bar's own settings, with its art from the Media seam
- clicking a strip's settings mark opens the Appearance page on that strip's unit
- a refused open (combat) leaves the Appearance page's unit alone
- NS.OpenUnitSettings hands the page key through to the library's opener
- the settings mark's click touches no bar setting
- the strips pass no onRightClick, so the library routes a right-click to the gear's action
- a right-click on a strip, its ?, its gear or its X opens the Appearance page on that unit
- a right-click on the X opens the settings and hides nothing
- the settings mark's tooltip names its bar and its page, not how to drag the strip
- the close mark's tooltip says the bar can be turned back on, and where
- no strip hands the widget a tooltipPlace hook: the library places every strip tooltip
- the addon's own beside-the-strip placer is retired
- hovering a strip, its ?, its X or its settings mark attaches the tooltip centered above the strip
- a mark's tooltip is centered on its STRIP, not on the mark
- a strip at the screen's top opens its tooltip below it
- a strip near the screen's right edge keeps its tooltip on screen, slid only as far as it must
- a scaled strip is measured in screen units
- a strip whose top is a secret value opens its tooltip above its bar, never the cursor
- a strip with no readable rect up its tree shows no tooltip, never a point into the strip or the cursor
- degraded: with LibKa0s absent the bars load with no handle and keep their own drag
- degraded: with no widget the default stack reserves no strip room
- degraded: NS.Widgets is the stub, whose DragHandle draws nothing and whose strip takes no room
- an appearance pass over a bar with no handle raises nothing

### test_layers.lua (17)

- LAYERS names the HUD strata and an ordered level ladder
- a bar root states its HUD strata, is toplevel and is clamped
- inside a bar: fill, border, text overlay and drag strip sit at their LAYERS offsets
- the strip's marks sit above the strip
- the value text is drawn on the overlay frame, not on the fill
- the border and text overlay frames take no mouse, so a drag still reaches the bar
- the drag strip ignores the bar's alpha
- NS.ApplyBarLayers re-bases every child over the bar's current level
- the appearance pass re-asserts the bar's layers
- ApplyBarLayers survives a level that is not a plain number
- STRATA_CHOICES is frame-layering-§1's BACKGROUND to HIGH, and holds the HUD default
- the appearance pass sets the bar's stored strata, then re-bases its levels
- a stored strata that is not a choice draws at the HUD default
- a bar linked to Player draws in the Player bar's strata
- the Frame strata row: per unit, Size and position > Layer, the library's tooltip before the default
- no strata literal and no absolute level at any call site
- the appearance pass draws the edge on the border frame and the background on the bar

### test_border_offset.lua (9)

- Border offset: the default is 0, the bar's own edge, and the range is named
- Border offset: the getter clamps, rounds and refuses a non-number
- Border offset: inward, it never crosses the bar's middle on a short bar
- Border offset: a bar linked to Player draws at the Player bar's offset
- Border offset: the border is the bar's rect grown by the offset on every side
- Border offset: the clamp rect grows with an outward border, and only outward
- Border offset: the drag handle measures the border only while it sits outside the bar
- Border offset: the appearance pass places the border
- Border offset: one row per unit, last on Bar > Border, the named range

### test_fill_direction.lua (6)

- Fill direction: the default is left to right, the fill the bars always drew
- Fill direction: the getter answers RTL only for RTL, LTR for anything else
- Fill direction: a bar linked to Player fills the Player bar's way
- Fill direction: the appearance pass reverses the fill for RTL and only for RTL
- Fill direction: the unlocked placeholder fills the bar's way too
- Fill direction: one dropdown per unit, last on Bar > Fill, two choices

### test_bar_max.lua (16)

- Bar maximum: the default is max health, so an untouched profile scales as before
- Bar maximum: the mode getter answers a listed mode and health for anything else
- Bar maximum: the value and the share are clamped and rounded, a non-number reads the default
- Bar maximum: custom is the typed value and never reads max health
- Bar maximum: percent is that share of max health, never below 1
- Bar maximum: percent falls back to the max health itself while it reads secret
- Bar maximum: a bar linked to Player uses the Player bar's maximum; the keys mirror and copy
- Bar maximum: the live paint draws the absorb against the bar's maximum in each mode
- Bar maximum: a max-health change does not repaint for a bar on a Custom maximum
- Bar maximum: /at debug hold paints against a chosen maximum, and the 100K floor on max health
- Bar maximum: the sim's steps are each bar's share of that bar's maximum
- Bar maximum: a mode dropdown and each value mode's own row, last on Bar > Fill
- Bar maximum: /at set takes a mode, refuses another, and clamps a value of 0 to 1
- Bar maximum: the healabsorb steps are each heal-absorb bar's share of its own maximum, worded by Player heal absorb's mode
- Bar maximum: changed mid-session, the step window names the new share at once
- Bar maximum: changed with the step window idle, its list names the new share at once

### test_text_position.lua (12)

- Text position: the default is inside, center, where the text always drew, with no offset
- Text position: the getter answers a listed choice and INSIDE_CENTER for anything else
- Text position: the offsets are clamped, rounded and a non-number reads 0
- Text position: a bar linked to Player places its text the Player bar's way
- Text position: inside, the text spans the bar and is justified, so a wider face never clips (SF-AT-1)
- Text position: left or right outside, a sized box off the bar's side, justified toward it
- Text position: above and below span the outer frame, clear of its edge
- Text position: outside text clears an outward border (AT-3), inside text keeps the bar
- Text position: Hidden hides the overlay and leaves the text's anchors alone
- Text position: the appearance pass places the text
- Text position: three rows per unit, last on Text, after the font block
- Text position: the offset rows gray only while the position is Hidden

### test_helpers.lua (44)

- CreatePanel returns a ctx wired to a panel, a body and an empty refresher list
- the canvas frame carries OnCommit, OnDefault and OnRefresh from the library
- OnDefault reaches a defaultsOnClick parked AFTER the panel is built
- a page that parks no defaults action still has a callable, inert OnDefault
- CreatePanel names the panel with the plain title for the Blizzard left tree
- CreatePanel starts the panel hidden
- CreatePanel only DECLARES the Defaults button, never builds it
- CreatePanel records no Defaults intent when the page did not ask for one
- CreatePanel carries the defaults tooltip through to the lazy builder
- EnsureDefaultsButton builds the button once, then is idempotent
- EnsureDefaultsButton is a safe no-op without AceGUI, and on a nil panel
- EnsureDefaultsButton leaves a panel that never wanted one alone
- RestoreDefaults resets every row on the named page
- RestoreDefaults leaves other pages untouched
- Appearance's Defaults shows every hidden bar again, on every unit
- General's Defaults leaves every unit's enable as it is
- RestoreDefaults runs the ctx refreshers so open widgets re-read
- RestoreDefaults survives a refresher that throws
- RestoreDefaults on a page with no rows is a harmless no-op
- the Defaults button fires each reset row's onChange exactly once
- the appearance page's Defaults logs one [Set] line counting the rows it changed
- the appearance page's Defaults at defaults already logs 0 rows
- the general page's Defaults logs one [Set] line counting the rows it changed
- the general page's Defaults at defaults already logs 0 rows
- a nested bulk act logs exactly one line, the outer act's, summing every level
- a nested bulk act that includes a profile reset logs only the handler's line
- a page reset that raises still unmutes the seam
- a bulk act that raises logs its one line marked as stopped by an error
- a library page reset that raises logs its one line marked as stopped by an error
- Reset All on a clean profile logs (0 rows)
- a reset the addon did not drive logs the reset line with no count
- a counted reset that never reached the handler leaks no count into a later reset
- Reset All logs exactly one line in total, the profile handler's
- RestoreAllDefaults resets every schema row that is not on the profiles page
- RestoreAllDefaults clears the saved bar position so the bar recenters
- RestoreAllDefaults publishes POSITION so the bar moves immediately
- RestoreAllDefaults skips the profiles page (resetting it would delete user data)
- Reset all settings puts the lock back to its shipped default (G-11, lockIsPreview)
- Reset all settings with the lock already at its default moves nothing and says nothing of it
- RefreshAllPanels runs the refreshers of every registered panel
- RefreshAllPanels isolates a throwing refresher from the rest
- NS.RefreshOptionsPanel delegates to RefreshAllPanels
- the cross-slice layout constants are published for the widget/about slices
- the Defaults button the library renders is prose, not its own STRINGS key

### test_panelpages.lua (29)

- a page renders nothing until its first OnShow
- the Appearance page opens on the player unit with no mirror controls
- the Unit picker is in the page's chrome block, and is the page's only picker
- switching the picker to focus re-renders the page for that unit
- the band draws Enable this unit beside the picker, for every unit
- the band's enable box writes through SetByPath, and the refresher re-syncs it
- the Appearance page draws one tab per schema group, in declaration order
- clicking a tab switches the page to that tab's rows and nothing else's
- a tab click keeps the chrome block, and never grows a second copy of it
- a mirrored unit STILL gets its tab strip, with the mirrored state as content
- a mirrored unit shows its chrome block and none of the linked rows
- unchecking the mirror reveals the appearance rows
- the copy button snapshots the player's styling and clears the mirror
- a page Defaults button resets that page across every unit
- RestoreAllDefaults clears all three saved positions
- the mirror checkbox renders exactly once — the block owns it, RenderRows must skip it
- the page-wide mirror controls sit in the chrome block, never in the scroll
- the chrome band is the same height for every unit
- the four band controls sit on one row, at the same x for every unit
- a raise inside the chrome block costs the block, not the page
- a raise in the unit panel body is reported as one space-joined chat line
- the chrome block's group goes back to AceGUI's pool one render late, never while in use
- the mirrored hint is a full-width line followed by a ROW_VSPACER
- ClearScroll resets ctx.refreshers, so repeated renders do not leak stale closures
- the General page's Reset position button clears EVERY unit's saved position
- the Reset position button and /at resetposition run the SAME shared helper
- the Reset all settings press opens no confirmation in combat (G-37)
- the Reset all settings confirmation resets nothing when accepted in combat (G-37)
- /at resetposition does not claim success when the settings helpers are absent

### test_panelmirror.lua (11)

- a page refresh re-syncs the mirror checkbox and re-runs the row partition
- `/at set units.<unit>.mirror` re-syncs an open panel's mirror checkbox
- the block's refresher cannot recurse: a refresh fired mid-render is a no-op
- a raise mid-render must not latch the re-entrancy flag for the session
- a failed unit-panel render is reported in chat, never swallowed
- an ordinary schema write does NOT re-render the whole unit page
- a mirror-state change DOES re-render -- the two-tier refresher keeps both halves
- the band: Copy from says what it copies and leaves out, and the picker names no one link
- after a tab click the two-tier refresher is still registered
- every unit's strip is exactly Size and position, Bar, Text: Unit and Link draw no tab
- a hidden Appearance page is not rebuilt by a mirror flip; its next OnShow rebuilds it

### test_profilepanel.lua (5)

- profile events: the Unit picker survives a new, copied and reset profile on player
- profile events: the Unit picker survives a new, copied and reset profile on target
- profile events: deleting another profile leaves the Unit picker as it was
- profile events: the picked unit survives a profile switch
- profile events: the page draws one render per event, never a nested one

### test_positionrows.lua (13)

- position rows: X and Y offset per unit, under Size and position > Position, on a 1 px step
- position rows: they read the stacked default while nothing is stored
- position rows: a write stores the whole position and moves the bar live
- position rows: a write keeps the anchor a drag stored
- position rows: the Size and position tab draws them, and a slider writes the bar's position
- position rows: dragging the bar moves its sliders
- position rows: Reset unit position puts this bar back in the stack, and only this one
- position rows: the page's Defaults puts every bar back in the stack
- position rows: a linked unit's Size and position tab keeps Position and its reset, without Size
- position rows: /at set moves a bar
- position rows: a write back onto the stacked default clears the position
- position rows: a drag writes its offsets through the schema seam
- position rows: Reset unit position writes through the schema seam too

### test_attach.lua (14)

- attach: a name is trimmed, and this addon's own frames and over-long names are refused
- attach rows: Attach to frame and both anchor points per unit, under Size and position > Attach
- attach: attaching keeps the bar where it is and anchors it to the frame
- attach: offsets are in the bar's own units when the two scales differ
- attach: an unreadable rect keeps the offsets as they were
- attach: a frame that is not loaded yet leaves the bar on the screen, then Refresh attaches it
- attach: Refresh in combat waits for the end of combat
- attach: Attach to frame refuses a write in combat and an own frame
- attach: an anchor point keeps the frame and the offsets
- attach: dragging an attached bar measures the drop against its frame
- attach: Reset unit position detaches the bar
- attach: Pick a frame runs the library's picker for this addon and stores the pick
- attach rows: the Size and position tab draws Attach to frame with Pick a frame beside it
- attach: clearing Attach to frame on a bar on the screen stores nothing

### test_launcher.lua (34)

- launcher: Register builds ONE broker object and hands that same object to LibDBIcon
- launcher: LibDBIcon is handed db.global.minimap ITSELF, not a copy
- launcher: Register is idempotent
- launcher: the broker label is the BRAND NAME in plain text
- launcher: the label is not WIRED to the TOC Title, even though both read the same today
- launcher: LEFT-click opens the settings panel, and writes nothing
- launcher: RIGHT-click opens the options menu: the brand title, Enabled, Locked, nothing else
- launcher menu: each entry reads its state on every open
- launcher menu: Enabled runs the /at enable and /at disable handlers themselves
- launcher menu: Locked runs the /at lock and /at unlock handlers themselves
- launcher menu: while disabled, Locked is grayed with the note and Enabled stays live
- launcher: with no client menu API, right-click falls back to the settings panel
- launcher: the descriptor carries none of the fields Launcher minor 4 retired
- launcher tooltip: enabled and locked, the whole tooltip is exactly five lines
- launcher tooltip: the version is the TOC's, and absent it the title is the label alone
- launcher tooltip: Locked follows the lock on every show, green Yes and red No
- launcher tooltip: no Test mode line, because this addon has no Test mode
- launcher tooltip: disabled, it still draws, says No, and the hints do not change
- launcher: the icon file is the one the TOC names, and is a format the client can load
- launcher: the Minimap button row is stored, global, and says SHOWN
- launcher: the row's get/set invert onto `hide`, and the button follows immediately
- launcher: Reset all settings cannot un-hide the button
- launcher: the General page's Defaults button cannot un-hide the button either
- launcher: the page Defaults button still resets every OTHER General row
- launcher: /at get global.minimap.shown reads the row's sense off the stored hide
- launcher: /at set global.minimap.shown false stores hide = true and hides the button
- launcher: the old CLI spelling global.minimap.hide answers unknown setting
- launcher: the renamed path is not reported missing from the defaults
- launcher: a legacy store keeps its hidden button, and its angle, across the rename
- launcher: with BOTH broker libraries absent, Register reports absent and does not raise
- launcher: Register's state lines wait for logging to be turned on, then land once
- launcher: with logging already on, Register's state line is written at once, and once
- launcher: with LibDataBroker but no LibDBIcon, the plugin exists and the button does not
- launcher: with LibKa0s absent the seam still answers, and still remembers the choice

### test_launcher_skin_entry.lua (1)

- launcher descriptor passes openSkinPicker, which runs the skin verb

### test_optionssetup.lua (24)

- the live and degraded builds veto exactly the same rows from Reset All
- Reset All resets a sessionOnly row and fires its onChange once, on both builds
- the degraded Reset All logs one line in total, the profile handler's, with no count
- the degraded Reset All with no AceDB writes the session row and logs nothing
- with LibKa0s absent, the lock and unlock verbs still write the store
- with LibKa0s absent, /at disable stands the addon down and /at enable brings it back
- with LibKa0s absent, /at unlock in combat is refused and the lock stays on
- with LibKa0s absent, entering combat still re-locks unlocked bars in the store
- the degraded stub publishes LSMValues, the one member reached at file load
- the degraded stub publishes the five composers, hollow
- the degraded stub answers LibKa0s v1.77.0's four members inert
- the degraded stub answers LibKa0s v1.78.0's and v1.79.0's skin members inert
- the degraded stub answers OptionsCompose minor 11's ResetAllTooltip with the tail alone
- the degraded stub answers OptionsCompose minor 15's PositionBlock with no rows and an inert hook
- the degraded stub keeps no private copy of the library's layout constants
- PARENT_TITLE reaches the library through the descriptor, not the namespace
- the Profiles page SHOWS the container AceConfigDialog fills, even a pooled (hidden) one
- General's Reset all settings tooltip says it is the same act as Profiles -> Reset Profile
- both Defaults tooltips say what each page resets
- both reset-position buttons name the default stack with the picker's labels
- the Options descriptor tells the library the FOLDER name
- and the Options descriptor takes that name from the first vararg, not a literal
- the id-list help mark ships: v1.85.0 owes info on every consumer's line
- the descriptor queues the font preload and the skin picker's warm on the idle queue

### test_slashcmds.lua (61)

- every COMMANDS entry is a {name, description, handler} triple
- COMMANDS verbs are unique and already lower-case
- the About page renders one row per verb, through the same formatter as /at help
- the About rows carry the help colors, without the chat indent
- /at lock and /at unlock write the `locked` setting and echo it in the set shape
- /at unlock in combat echoes the refused write: the stored value, not the argument
- /at lock and /at unlock each refresh an open options panel once
- /at toggle turns every bar off, then every bar back on
- /at toggle <unit> flips only that unit
- /at toggle rejects an unknown unit and changes nothing
- /at toggle requests a repaint when SHOWING, not when hiding
- /at update publishes REPAINT and acknowledges
- /at reset with no path prints usage rather than resetting anything
- /at reset rejects a path that is not a setting
- /at reset restores one setting and leaves its neighbors alone
- /at reset <path> writes the default and fires the row's onChange exactly once
- /at reset <path> logs exactly one [Set] line and fires onChange exactly once
- /at reset does NOT lower-case its argument
- /at resetall goes through the one shared RestoreAllDefaults helper
- /at resetall really does restore the defaults end to end
- /at resetall says the helpers are missing instead of claiming success
- /at resetposition clears the saved anchor and republishes POSITION
- /at get with no path prints usage
- /at get on an unknown path says so instead of printing nil
- /at set with no path prints usage and points at /at list
- /at set on an unknown path says so
- /at set rejects a junk boolean and lists the words it accepts
- /at set rejects a non-numeric value for a number setting
- /at set writes a color from `r g b a` and echoes the STORED value
- /at set accepts a bool written as a human word
- set writes a dotted per-unit path
- set on one unit leaves the others alone
- an unqualified appearance key is rejected
- a global key still uses its flat path
- get echoes a dotted path
- list groups the appearance page by unit
- reset takes one fully-qualified path, not a page
- resetposition clears all three positions
- toggle round-trips the enabled set
- /at get annotates a row whose unit is currently mirroring the player
- /at get does NOT annotate an unmirrored unit, or the player
- /at get does NOT annotate the per-unit rows a mirror never covers
- /at set echoes the mirrored note alongside the value it just stored
- /at list annotates only the mirrored units' appearance rows
- the mirrored note keeps the Ka0s color scheme intact and stays subordinate
- parity: both dispatchers fold the verb and preserve the rest's case
- parity: both dispatchers resolve the `options` alias to `config`
- parity: an unknown verb reaches no handler and prints the same shape in both
- parity: a bare /at reaches the config handler with an empty rest in both
- degraded: the stub's disabled-line format is the library's, byte for byte
- degraded: a schema verb prints the library-absent line
- degraded: /at skin prints the library-absent line, through the Options stub's SkinVerb
- degraded: the library-absent line is keyed by its English text (localization-§2)
- degraded: /at help rows are plain, with no color escape
- degraded: DisabledLine is the live build's line, color escapes intact
- /at set stores a multi-word string value whole
- /at set takes a Frame strata choice and refuses Dialog (AT-9)
- /at set takes a Fill direction choice and refuses another (AT-4)
- /at set takes a Text position choice and refuses another, and clamps a Text offset (AT-2)
- /at set takes a Border offset inside its range and clamps one outside it (AT-3)
- degraded: /at profile prints the library-absent line and switches nothing

### test_slashgate.lua (10)

- /at enable and /at disable write the Enable row's OWN path, through the one seam
- /at disable echoes the stored value in the set shape, and /at enable undoes it
- the pair is never one-way: the dispatcher still answers while the addon is disabled
- enable and disable hold no state of their own
- every verb is either on the live list or refuses while disabled, and none is unclassified
- the refusal is the collection's one line, tagged, and not re-spelled here
- a refused `toggle` does not touch a single bar's enabled flag
- a refused `unlock` leaves the lock exactly where it was
- a refused `update` publishes nothing on the bus
- /at profile <name> switches while the addon is disabled

### test_slashprofile.lua (40)

- /at profile with no subcommand lists the profiles, then prints the sub-help
- /at profile current names the active profile
- /at profile list writes the profiles to the console, the current one marked
- /at profile list lands with logging off, leaves it off, and reveals the console
- /at profile list prints exactly one chat line, the pointer with the line count
- /at profile list routes its pointer through this addon's locale
- /at profile list without AceDB refuses in chat and writes nothing to the console
- degraded: /at profile list streams the profiles to chat with no pointer
- /at profile use switches the active profile
- /at profile use of an unknown name refuses it and creates nothing
- /at profile use reaches a profile named like a sub-verb
- /at profile use with no name prints usage and switches nothing
- /at profile new creates a profile carrying the defaults, not the old values
- /at profile new refuses a name that already exists and leaves it untouched
- /at profile new with no name prints usage
- /at profile copy pulls another profile's values into the current one
- /at profile copy with no name prints usage
- /at profile copy of a missing profile refuses before AceDB sees the name
- /at profile copy of the current profile refuses
- /at profile delete refuses to delete the profile in use
- /at profile delete removes a profile that is not in use
- /at profile delete of a missing profile says so and deletes nothing
- /at profile delete with no name prints usage
- /at profile reset restores the current profile's defaults in place
- /at profile reset logs one [Set] line from the reset handler, counting the rows it changed
- /at resetall logs one line in total, the same reset handler's
- /at profile new logs the switch line, then a (0 rows) reset line
- /at profile new adopts the new profile once, on the reset, not on the switch as well
- a profile copy logs one [Set] line naming both profiles
- /at profile copy reaches the copy handler, one line
- a profile switch keeps its [Profile] line and logs no [Set] line
- /at profile <word> that is neither a sub-verb nor a profile is refused and creates nothing
- /at profile <name> switches to an existing profile and the profile handler runs
- /at profile <name> keeps case and inner spaces, and strips one pair of quotes
- /at profile <name> in the wrong case is refused with a did-you-mean
- /at profile <current name> says so and switches nothing
- /at profile <name> refuses in combat and switches nothing
- /at profile sub-verbs are case-insensitive
- /at profile degrades gracefully when AceDB is unavailable
- a profile switch repaints the bar through OnProfileChanged

### test_perfcmds.lua (42)

- /at perf (bare) reports status and prints usage
- /at perf start starts a capture
- /at perf start resets the counters from the previous capture
- /at perf finish refuses when no run is active
- /at perf finish does not print the summary
- /at perf report still prints the summary on demand
- /at perf finish saves the record to the perf ring
- /at perf finish lifts a suspend left over from the capture
- /at perf report prints without stopping the capture
- /at perf routes output to the debug console, not chat
- /at perf report writes the JSON to the console, not to a copy window
- /at perf report emits parseable JSON carrying the schema stamp, as its LAST line
- /at perf with an unknown sub falls back to the usage block
- /at debug on|off still toggles logging with perf present
- perf is a top-level verb in the help index
- perf is registered in NS.COMMANDS, so the About page lists it too
- /at debug no longer swallows a perf argument
- /at perf start accepts an optional label, appended to the timestamp
- /at perf start without a label still stamps the capture
- /at perf start label reaches the saved record
- /at perf start records who and where the capture happened
- /at perf report prints the capture's context, not just the numbers
- /at perf measure a arms Experiment A
- /at perf measure b arms Experiment B and suspends
- /at perf measure refuses outside an experiment
- /at perf measure rejects an unknown window
- /at perf bare reports the armed window
- the perf usage block documents the measure workflow
- /at perf start opens the panel instead of listing the steps in chat
- /at perf cancel abandons the run and closes the panel
- /at perf show, hide and toggle drive the panel without touching the run
- /at perf (bare) opens the panel — it is the entry point to a run
- /at perf then clicking Start runs a whole run without another typed command
- a panel click reaches chat through this addon's print sink, like typing does
- the perf usage block documents show/hide/toggle
- /at perf cancel says so when there is nothing to cancel
- the perf usage block documents cancel
- /at perf start announces to the console with debug logging OFF
- /at perf no longer offers suspend or resume
- /at perf finish resumes before it saves, so a later error cannot strand the addon
- /at perf report opens the debug console when it is hidden
- /at perf report marks itself reviewed exactly once

### test_debughold.lua (16)

- the `test` verb is gone: it prints unknown command
- COMMANDS carries no `test` row, and the debug row names `hold <value> [secs]`
- /at debug hold with a word it does not know prints the usage and changes nothing
- bare /at debug hold prints the usage and holds nothing
- /at debug hold with a negative duration prints the usage and holds nothing
- /at debug hold refuses a duration above 60 s and below 0.5 s
- /at debug hold accepts both ends of the range
- /at debug hold announces a fractional duration as given, and holds for it
- /at debug hold refuses while every bar is disabled and says how to fix it
- /at debug hold paints the given value and arms the hold window
- /at debug hold with a value and no duration holds it for 5 seconds
- /at debug hold keeps the bar scale usable for a value below the 100k floor
- /at debug hold schedules the expiry it just announced
- re-locking the bars clears a live /at debug hold preview
- /at debug hold refuses while the addon is disabled: one line, no paint, no hold
- /at debug hold refuses while stood down for a perf capture, arms no timer

### test_sim.lua (46)

- sim: COMMANDS carries a sim row
- sim: the library session is bound and the seam wraps nothing
- sim: four scenarios, each a list of shield or heal-absorb steps with a wait
- sim: the step delay setting paces every step (SG-AT-1)
- sim: with no valid setting a step's wait is the gap to the next, the last waits the default
- sim: a bad word prints the usage and holds nothing
- sim: stop with nothing running says so
- sim: a start holds the bars, opens the stepper and plays the steps
- sim: the held shield is what the last step painted
- sim: a manual step paints one value and holds the run
- sim: stop ends the session and clears the hold
- sim: clearing the preview mid-sim (a stand-down, a second hold) ends the session
- sim: unlocking and re-locking during a session neither stops it nor restarts it
- sim: a debug hold mid-sim replaces the sim
- sim: stop with the bars unlocked gives them their placeholder back
- sim: a disabled addon refuses and holds nothing
- sim: a running perf capture refuses on the collection's perf line
- sim: a start in combat is refused
- sim: a start in an instance is refused
- sim: a start in a group is refused
- sim: the launcher's mode row follows the session
- sim box: Master controls draws a session-only Sim mode row beside Lock frame
- sim box: the box and the launcher take the one NS pair
- sim box: ticking does what /at sim does and stays ticked, unticking stops and closes
- sim box: the window open and idle reads ticked, closing it reads unticked
- sim box: a sim running with its window hidden reads ticked
- sim box: the untick with the window open and idle closes it
- sim box: the step window's show and hide refresh the open page
- sim box: the step window cannot be closed while a session runs, and can again when idle
- sim box: the instance's ShowPanel is the library's own member
- sim box: every ShowPanel and HidePanel refreshes the page exactly once
- sim box: the row's write publishes no appearance pass
- sim box: a sim started or stopped elsewhere refreshes the open page
- sim box: Reset all settings stops a running sim and never starts one
- sim: combat starting mid-sim stops the session and releases the hold, locked or unlocked
- sim: a locked sim shows every enabled bar, whatever the visibility mode or the unit
- sim: each step fills the bar as live would: value over the player's max health, full past it
- sim: a bar turned on mid-session shows the current step at once
- sim: a Bar maximum changed mid-session repaints the current step against it at once
- sim: an appearance pass after the stop paints no step
- sim: step labels name a share of health, never a number
- sim: a heal-absorb bar paints its own kind's track, never the shield
- sim: healabsorb plays a heal absorb on the heal-absorb bars and leaves the shield bars at 0
- sim: healabsorb refuses while every heal-absorb bar is off, and starts once one is on
- sim: each heal-absorb bar's Enable tooltip names /at sim start healabsorb
- sim: the step panel docks beside a bar that is shown, not one fading out

### test_sim_strip.lua (12)

- sim strip: every bar carries its own cyan strip, docked by the library, born hidden
- sim strip: docked on its own bar's drag handle (dock = "anchor", PS-AT)
- sim strip: on a locked bar it takes the hidden handle's slot on the top edge
- sim strip: while the drag handle shows, the strip stacks beyond it
- sim strip: it is as wide as its handle
- sim strip: near the screen's top it flips under the bar with its handle
- sim strip: a right-click on it opens this bar's settings while the handle shows, none locked
- sim strip: a sim shows it on every bar and every stop hides it
- sim strip: a bar the sim alone showed keeps its strip until its fade-out ends, and shows none when it comes back live
- sim strip: moving a bar places its handle and strip again
- sim strip: a build with no LibKa0s draws no strip and the sim still answers
- sim strip: each heal-absorb bar's strip names a heal absorb, each absorb bar's a shield

### test_sim_start_panel.lua (7)

- sim start panel: the window comes from the library's start, not the addon's prepare
- sim start panel: bare /at sim shows the window and starts nothing
- sim start panel: /at sim start <scenario> shows the window
- sim start panel: the window's picker Start and its Restart show the window
- sim start panel: the Master controls box and the launcher row show the window
- sim start panel: a host start through the session shows the window
- sim start panel: the scenario picker's selected row stands off the plain rows

### test_sample_names.lua (4)

- sample names: the guard reads the addon's own source and docs
- sample names: the guard flags a planted name and passes words and the prefixes alone
- sample names: no sample-name literal outside tests/, libs/ and the frozen bundles
- sample names: the unlocked preview and the sim draw no real name or realm (LibKa0s#138)

### test_widgets.lua (47)

- NS.AceGUI is stashed once by CreateOptionsPanel, not re-fetched per builder
- a bool row renders a CheckBox labeled from the schema
- a checkbox reads its initial state from the current setting
- clicking a checkbox writes through SetByPath
- a checkbox registers a refresher that re-reads after an external change
- every widget gets tooltip callbacks wired from the schema desc
- relativeWidth is applied when given, full width otherwise
- SessionCheckbox reads and writes the caller's get/set, never the DB
- SessionCheckbox registers a refresher so external state changes show up
- a number row renders a Slider carrying the schema's range and step
- a slider shows the current value
- a slider falls back to the row default when the stored value is not a number
- releasing a slider snaps the value to the row's step
- slider snapping is relative to the row's min, not to zero
- a media row falls back to a plain Dropdown when no picker can be built
- a media row draws the library's picker when that IS registered
- every media row asks for a Ka0sMedia_* picker, none for an LSM30_* widget
- the addon vendors and loads no AceGUI-3.0-SharedMediaWidgets
- a dropdown's list is alphabetically ordered by default
- a row with explicit `sorting` keeps that order instead of sorting
- a dropdown shows the current value and writes the chosen one
- a dropdown's refresher re-applies the list, so a grown LSM list appears
- a color row renders a ColorPicker seeded from the stored rgba
- a color picker substitutes 1s for a missing/corrupt stored color
- disabledIf grays a swatch out while its sibling toggle is on
- the refresher re-evaluates disabledIf, so the pair tracks on the same frame
- no shipped color row disables itself, under either class-color mode
- OnValueConfirmed commits the color immediately (cancel must not wait on the throttle)
- OnValueChanged throttles a drag to ONE timer and commits the latest value
- a drag that resumes after the timer fired arms a fresh one
- RenderField dispatches each schema type to its widget
- RenderField returns nil for an unrecognized type instead of erroring
- RenderField adds the widget to the parent it was given
- RenderSchema pairs widgets two-to-a-row inside full-width Flow groups
- RenderSchema gives each paired widget half the row
- a `solo` row is rendered alone on its own line
- `startsLine` flushes the pending line, so a declared pair can never be split
- RenderSchema emits a Heading for each schema group
- an afterGroup callback fires exactly once, after its group's last row
- General draws the canonical pairs and no per-unit enable toggle
- every tracked unit's enable row is stamped to Appearance and drawn nowhere on General
- visibility repaints for a target-only setup, not just for the player
- the Reset All popup does not claim success when the settings helpers are absent
- a pairWith partner is attached to the named row and is one-shot
- RenderSchema runs a layout pass at the end
- EnsureScroll is lazy, created once, and patched for an always-visible scrollbar
- a composed row's tooltip says its default once

### test_realpages.lua (15)

- every schema page registered a real Blizzard subcategory at build time
- the Profiles page self-skips when AceDBOptions is unavailable
- the sidebar path is covered in combat, draws nothing and leaves the window open (options-ui-§2)
- first OnShow builds the Defaults button and renders the page
- the Defaults button restores just its own page
- a second OnShow rebuilds the panel body without stacking duplicate widgets
- the General page draws its groups as a tab strip, Master controls first, Skin last
- clicking Window draws the fade's three rows (FF-2)
- clicking Behavior swaps the rows and leaves the button pair on Master controls
- every unit's Appearance strip is its schema's groups, and each tab draws that group's rows
- a mirrored unit's every tab draws the hint, and only its own place under it
- a linked unit's X offset is live, and writes that unit's own position
- showing every page builds it without error
- the main page's About content renders on its first OnShow
- re-rendering the About page replaces its body rather than stacking a second copy

### test_skinsetup.lua (17)

- Skin seam: the owner is the folder name, and NS.Skin is its facade
- Skin seam: the read answers the client's default skin before the profile store exists
- Skin seam: the nine skin keys default to the client's default skin, as skip-render rows on General
- Skin seam: the skin row's values are every registered skin, in the library's order
- Skin seam: /at set refuses a skin that is not registered and applies one that is
- Skin seam: the Skin tab is General's last, and opens
- Skin seam: one tab pick is one effective SetChoice and one repaint
- Skin seam: the tab's Ignore fonts reaches the library and the profile, one repaint
- Skin seam: another addon's copy to every Ka0s addon repaints AbsorbTracker once
- Skin seam: a whole apply carries the stored exceptions and overrides with the skin
- Skin seam: the outline row offers the library's three modes, in its order
- Skin seam: the write seam stores media.outline, and leaves it alone when it is nil
- Skin seam: /at set skin.outline applies the mode live and refuses an unknown one
- Skin seam: /at set reaches an exception and an override, each only its own half
- Skin seam: a profile switch applies the new profile's skin, and back
- Skin seam: a profile switch applies the new profile's Font outline, and back
- Skin seam: every bar's drag strip is built with this owner, so a switch repaints it

### test_skin_hud.lua (20)

- every unit's three skin companions default on (X3)
- the companions are composed schema rows, bools defaulting on, on the tab of the pick
- the background texture and the border thickness follow the companions too (D3, D4)
- a companion on draws the skin's token; off, the stored pick
- Ignore fonts keeps the value text on the stored face, over the skin and a font override
- the getters fetch the skin's media through LibSharedMedia
- a mirrored bar follows the player's companion, an unlinked one its own
- Copy from Player copies the companions
- the appearance pass draws the skin's border thickness and inset
- the background's bgFile and the border's edgeFile follow the skin on their own
- a skin switch repaints every bar
- v6 puts every stored companion back on, keeps the picks and the colors
- v6 runs once: a pick made after it is kept
- every bar's Font flags default to From skin, offered first
- From skin draws the Font outline's flags; a picked flag draws as picked
- the Font outline's change repaints the bars' flags live
- v7 moves a stored OUTLINE onto From skin and keeps a flag the player changed
- v7 runs once: an OUTLINE picked after it is kept
- the skin's face draws at the skin's HUD size; the stored size never moves
- a mirrored bar follows the player's Use the skin's font for its size

### test_skin_flip.lua (28)

- every unit's color and shadow companions are bool rows defaulting on, in both places
- no swatch carries disabledIf, Font shadow is governed by its companion, and a class color has no companion
- the picks' defaults moved to the Ka0s picks, in both places
- the border family puts the thickness on the skin through the composer
- Ka0s Default keeps this addon's pixels: fill, background, border, text, no shadow
- a skin switch changes every flipped surface
- a skin that says no shadow draws none, whatever the stored row says
- a companion off draws the stored color and shadow
- a class color comes first, whatever the companion says
- Ignore fonts: the stored fontShadow stands
- the shadow lands on a font object where the client has CreateFont
- a glossy skin glosses the fill; Ka0s Default and the player's own texture do not
- the gloss layer is built on the fill, in the one white look
- with no library the facade draws no gloss, and HudFont still gives the text its face
- with no library the stored border stands, and the shipped None draws no edge
- the step: every listed key follows, every stored pick and color is byte-identical
- the step names no size, class toggle, Scope key or color
- a second run writes nothing, and a companion turned off afterwards stays off
- General's Defaults keeps the record, so the next migration leaves a turned-off companion off
- past the stamp the runner still moves an active profile with no record
- a failed ladder step stops the run before the step onto the skin
- the step creates the record's table on a raw profile with none
- the step is the same write with the library absent
- the ladder walks every stored profile, and a profile change runs the step
- an untouched bar draws no edge and keeps its inset under Ka0s Default
- a skin's None defers to the player's stored style and size, companion on
- a real style in a skin wins over the player's, and the companion off gives it back
- v9 moves a stored old default to None, once, and leaves a pick and a companion off

### test_color_ladder.lua (7)

- an unresolved class falls to the skin while its companion is on (locked, no target)
- an unresolved class with its companion off still draws the stored swatch
- the unlocked preview shows the player's class on a target bar with no target
- the sim is a preview too: it shows the player's class while the target is absent
- a target that exists is never replaced by the stand-in
- a class that resolves wins over the skin, alpha kept from the swatch
- a target swap recolors the target bar

### test_skin_picker.lua (21)

- Skin picker: the spec names this owner, its seams, General's Skin tab, and the unlock eye
- Skin picker: an unseen profile shows it; a seen one does not
- Skin picker: it shows at login, from addon:OnEnable
- Skin picker: in combat a start waits for PLAYER_REGEN_ENABLED, once
- Skin picker: a held start is dropped by HideSkinPicker
- Skin picker: never while the addon is switched off
- Skin picker: a new profile and a reset profile show it again
- Skin picker: the title is Choose a skin, the name line names this addon, and the eye shows
- Skin picker: the player's close marks it seen; this addon's own hide does not
- Skin picker: a profile that has seen it takes a shown picker down, unmarked
- Skin picker: the stand-down takes the picker down, unseen
- Skin picker: a pick previews, unsaved; Apply saves it and marks the picker seen
- Skin picker: the close control puts the old skin back, saves nothing, and marks it seen
- Skin picker: a new profile closed with no choice keeps the client's default skin, worn and stored
- Skin picker: the gear saves the pick and opens General on its Skin tab
- Skin verb: the row sits right after config, with the library's help words
- Skin verb: /at skin shows the picker on a profile that has closed it
- Skin verb: in combat every call prints the library's gray line and shows nothing
- Skin verb: refused while the addon is disabled, and no picker shows
- Skin verb: without the library's picker the verb prints the library-absent line
- General's Defaults keeps skin.pickerSeen, so the first-run picker does not come back

### test_skin_picker_preview.lua (16)

- Skin preview: the spec hands the picker spec.preview in unlock mode, and no onPreview
- Skin preview: isActive and isShown read the stored lock, as the launcher's isLocked does
- Skin preview: enter and exit run the /at unlock and /at lock verbs' own handlers
- Skin preview: opened with the bars locked, the picker unlocks them and shows a lit eye
- Skin preview: the eye toggles the lock, off and on
- Skin preview: the close control locks the bars it unlocked
- Skin preview: Apply locks the bars it unlocked
- Skin preview: Escape locks the bars it unlocked
- Skin preview: the library's HideSkinPicker locks the bars it unlocked
- Skin preview: the gear locks the bars it unlocked
- Skin preview: this addon's own close (stand-down, reset) moves no lock
- Skin preview: a profile switch puts back the lock of the profile the picker opened on
- Skin preview: a mode that was on and the eye turned off is on again after the close
- Skin preview: bars already unlocked are left alone, open and close
- Skin preview: in combat the eye's unlock is refused and the close undoes nothing
- Skin preview: this addon's own close in combat parks no lock move for after combat

### test_skin_tools.lua (7)

- the chrome block's four widgets are painted for this owner, even off the raw AceGUI
- under the default Scope (Ignore settings panel) the chrome block stays stock
- NS.SkinPaintAceTree paints every widget under a container
- the Profiles page paints AceConfigDialog's tree after each Open
- the debug console and its copy window are painted for this owner
- no window this addon opens draws a line under its title (R4-SEP)
- the perf panel is painted for this owner

### test_skin_notice.lua (4)

- Skin notice: refused for combat, it waits on one PLAYER_REGEN_ENABLED target and arms no timer
- Skin notice: a stand-down in combat drops the waiting target, and its handler writes nothing
- Skin notice: a profile that has seen the picker still keeps the notice's combat wait
- Skin notice: out of combat it is claimed once

### test_kepttabs.lua (7)

- Appearance: a click back onto a visited tab re-shows its rows and builds only the unit block
- Appearance: a kept tab re-reads its values when it is shown again
- Appearance: picking a unit visited before re-shows that unit's rows
- Appearance: a tab kept while a unit was linked is not re-shown once it is unlinked
- Appearance: a structural refresh lets the kept tabs go
- General: a click back onto a visited tab builds nothing
- General: a kept Master controls tab re-reads Sim mode and Lock frame on its return

### test_timing.lua (5)

- timing: the Appearance page's draw, a tab click and a unit pick are each timed
- timing: the General page's draw and a tab click are each timed
- timing: the skin picker's show is timed
- timing: the diagnostics report carries the timing section
- timing: the long-frame watch runs while logging is on, and only then

### test_glyphs.lua (1)

- glyphs: display strings use only characters every shipped skin face draws

### test_docs.lua (7)

- README.md carries no angle-bracket argument placeholders
- README.md carries ## Reporting a bug with the standard's text, placed and pointed at
- README.md carries no numbered list
- every Tier 2 documentation-map row agrees with docs/
- every deviation id the register cites is assigned by a bundle in docs/audits/
- docs/smoke-tests.md carries a non-English-client section
- DEPENDENCIES.md's runtime section carries its Large data row, and the kit's load gate is wired

### test_prose.lua (16)

- prose: no authored file carries a British spelling from localization-§5's published list
- prose: the gate carries localization-§5's two lists whole, and nothing of its own
- prose self-test: the carve-out suppresses the named generated folder, and only it
- prose self-test: a path the carve-out does not name is not covered by one that looks like it
- prose self-test: a carve-out that is not a set of path strings is a failure, not a silence
- prose self-test: a TOC's file lines are read as paths, and its directives and comments are not
- prose self-test: a .pkgmeta's ignore block is read, and the keys around it are not
- prose self-test: an ignore entry covers a path exactly, by folder, and by wildcard
- prose self-test: the carve-out admits a generated dump and refuses a file the TOC loads
- prose self-test: a waiver-file exclusion meets the same two refusals as the carve-out
- prose self-test: each list is refused on the matching rule its own scan uses
- prose self-test: the scan and the refusals read the added exclusions through one reader
- prose self-test: a narrowing is refused by what it suppresses, not by how it is written
- prose self-test: the disclosure names what each entry suppressed, and says when it is bounded
- prose self-test: the seed-research, test-sim and settings-rework bundles are skipped, docs/testing.md is not
- prose self-test: a malformed waived is a failure, not a silence

### test_ltrap.lua (8)

- the source matcher tells the three `L =` spellings apart
- no LibKa0s descriptor in this addon is handed the key-returning locale table
- locales/enUS.lua really does answer every key, so the check above guards something
- LibKa0s-Core tripwire: Core ships no STRINGS and reads no descriptor L
- LibKa0s-Options tripwire: Options reads no descriptor L
- vendored DebugLog resolves a fallback-only override to its own strings
- vendored Slash resolves a fallback-only override to its own strings
- vendored Perf resolves a fallback-only override to its own strings

### test_surface_parity.lua (14)

- parity: the Core stub publishes everything core/CoreSetup.lua publishes live
- parity: the DebugLog stub carries the whole live surface
- parity: the Options stub carries every helper the degraded build can reach
- parity: the Slash stub carries every dispatcher member the addon calls
- parity: the Launcher stub carries the whole live surface
- parity: the Bus stub carries the library's whole surface
- parity: the Schema stub carries the library's lib-level surface
- parity: the Schema stub's instance carries every member of a live instance
- parity: the Perf stub carries every Perf member the addon reaches
- parity: the Lifecycle stub carries the whole live surface
- parity: the Widgets stub carries every Widgets member the addon reaches
- parity: the Sim stub carries every Sim member the addon reaches
- parity: the degraded Skin facade answers every name the live facade carries
- parity: the Skin seam publishes the same NS members on both paths

### test_vendor_sync.lua (3)

- libs/LibKa0s is the LibKa0s release CLAUDE.md says this addon bundles
- tests/_kit is the test kit that shipped with that release
- the automated-test runner is recorded executable (100755)

### test_lintconfig.lua (4)

- lintconfig: .luacheckrc sets no top-level ignore
- lintconfig: .luacheckrc switches no warning class off wholesale
- lintconfig: every files[...] ignore is narrowed to a file or a name
- lintconfig: no source file carries a bare inline luacheck ignore

### test_events.lua (6)

- events: the session rejected list exists and starts empty
- events: one unknown lifecycle name costs only itself, and is listed once
- events: one unknown unit event on the per-unit frame costs only itself
- events: a name IsEventValid refuses never reaches the target
- events: /at debug events lists the rejected names, and 'none' once they are gone
- events: OnEnable while in combat on an unlocked profile re-locks

### test_disabled.lua (29)

- disabled 1: the enabled addon registers something to stand down from
- disabled 3: writing the enable path leaves NOTHING registered
- disabled 4: no timer, ticker or OnUpdate is left armed
- disabled 4: a frame pick in progress is stopped, writing and reopening nothing
- disabled 4: the perf hold stops a frame pick in progress too
- disabled 4: another addon's frame pick is left running
- disabled 5: every frame that was on screen is hidden, and stays hidden
- disabled 5: the simulator's idle step window closes, and the Sim mode box unticks
- disabled 5: the perf hold closes the idle step window too
- disabled 5: a debug hold leaves the idle step window open
- disabled 6: firing every baseline event writes nothing, says nothing, shows nothing
- disabled 6: every baseline event's handler is still reachable, so the silence is earned
- disabled 6: a skin switch and the sim window's OnShow while down write, say and show nothing
- disabled 7: every reserved verb answers, and only a feature verb refuses
- disabled 7: a refused feature verb reaches no write seam
- disabled 7: `debug` stays live, and its `hold` sub-verb refuses on its own gate
- disabled 7: under the perf hold alone `debug hold` answers the collection's perf line
- disabled 7: under the perf hold alone a feature verb answers the perf line and writes nothing
- disabled 7: both diagnostics forms reach RunDiagnostics, each once, with no refusal
- disabled 8: the left click opens the panel; the menu grays Locked and still re-enables
- disabled 9: re-enabling restores the registration set, from the settings as they are NOW
- disabled 9: the bus subscriptions come back as the same five pairs, and each still reaches its consumer once
- disabled 9: /at enable mid-combat on an unlocked profile re-locks and prints once
- disabled 10: releasing one hold does not stand up an addon the other still holds down
- disabled 10: the perf hold is session-only and the disabled hold is the stored path
- bus: a registration made while stood down is recorded, and not live until the stand-up
- bus: a subscription its owner dropped is not brought back by a stand-up
- bus: the stand-down and stand-up counts are the record's, and the latch drives both
- lifecycle stub: PrintHolds names the addon and its holds as one space-joined line

### test_diagnostics.lua (16)

- diagnostics: the row sits straight after debug and its text is routed through NS.L
- diagnostics: the report carries every DX-AT section, and none of them fails
- diagnostics: a changed setting prints as path = value (default), and the always rows print
- diagnostics: a secret absorb prints as <secret> and costs no section
- diagnostics: stood down, the released runtime state says so rather than printing empty
- diagnostics: the sections change nothing, and the run only turns logging on
- diagnostics: the media rung is read off LSM, never off the path the getter answered
- diagnostics: the [UI] section reports the Appearance page's Unit picker
- diagnostics: the session's rejected events are folded into the report
- diagnostics: a raising section costs exactly one line and the rest still print
- diagnostics: an over-cap report ends in the truncated line, then the end marker
- diagnostics: the chat line is ours to localize and names the line count
- diagnostics: the whole report fills the console a step a frame (LibKa0s#154)
- diagnostics: a stand-down stops a report still filling
- diagnostics: with the library absent both forms print the one absent line
- diagnostics: the sim section reports idle, and a running scenario with its step and hold

### test_debugcoverage.lua (40)

- coverage: a stand-down and a stand-up are the library's one [Lifecycle] line each, naming the holds
- coverage: a hold that fires no edge writes no [Lifecycle] line
- coverage: the stand-down line says whether it dropped a queued repaint
- coverage: [World] names the loading screen's kind: login, reload or zone change
- coverage: entering combat unlocked says the bars were re-locked
- quiet: the absorb read's secret edge is one line each way, however many events
- coverage: the console's Clear re-arms the absorb read's secret edge
- coverage: the console's Clear re-arms the bar visibility line
- quiet: the repaint throttle, the swap and max-health events and the ladder log nothing unchanged
- coverage: a /at debug hold logs when it holds live repaints and when it lets them go
- coverage: an in-combat unlock refusal names the guard
- coverage: a verb the disabled gate refuses is the library's one [Cmd] line; help is not a refusal
- coverage: the dispatcher's other refusals land as the library's [Cmd] lines
- coverage: with logging off, a refusal writes nothing to the console
- coverage: /at debug hold names which guard refused it, once
- coverage: [Init] names missing libraries and a stood-down addon, and nothing on a clean one
- coverage: the real MissingLibraries answers an array the ui section and [Init] share
- coverage: a refused event name is one [Events] line, however many syncs refuse it
- coverage: the console's Clear re-arms the refused-event gate
- coverage: with logging off, a refused event spends nothing
- coverage: a unit panel that raises on every render is one [Cfg] line per distinct error
- coverage: the console's Clear re-arms the unit panel's render-error gate
- coverage: a Defaults click refused in combat is the library's one [Cfg] line per combat
- coverage: placing an attached bar builds no text while logging is off, and one line on change
- coverage: a refused event hands the gate its own name, nothing joined first
- coverage: an upgrade at login is told once logging is turned on, and only then
- coverage: an upgrade step that raised gives its reason, after how far the run got
- coverage: a store already current holds no upgrade line
- coverage: a deleted profile is one line, by the verb or straight through the database
- coverage: a /at profile command refused names its guard
- coverage: a re-attach held for combat is one line per fight, and one when it is let go
- coverage: an anchor the client refuses is told in the client's words, not as a missing frame
- coverage: a drop that could not be measured, and a pick canceled or refused, each say so
- coverage: the player's heal absorb coming up and going is one line each, and is counted
- coverage: a secret heal absorb prints no number and is never compared
- coverage: a skin picker or notice held for combat says so once
- coverage: /at set with a value the setting refuses says so in the log and says why in chat
- coverage: a value refused on the settings page says so, with its reason, in the log and in chat
- coverage: with logging off a refused value still says why in chat, and writes no line
- coverage: /at reset of a setting that refuses it says why, in the log and in chat

### test_diagnostics_contract.lua (9)

- diagnostics contract: both forms run the report
- diagnostics contract: the debug word is matched in any case
- diagnostics contract: both markers carry the brand and the end counts the report
- diagnostics contract: the report appends after what the console already holds
- diagnostics contract: the report lands with logging off and turns it on for the session
- diagnostics contract: an addon that opts out lands the report and leaves logging off (skipped: this addon keeps the default (Kit.diagnostics.enablesLogging is not false), so its report turns logging on; the case above holds it)
- diagnostics contract: with logging already on, the report writes no second enable line
- diagnostics contract: both forms run while the addon is disabled
- diagnostics contract: no other name runs the report

### test_eol.lua (2)

- eol: every tracked file carries the terminator .gitattributes declares for it
- eol: .gitattributes is line-endings-§5's canonical body for this repo kind

### test_layout_cap.lua (13)

- layoutcap: every authored file over the 1500-line cap is named in the census
- layoutcap: no census row outlives the breach it records
- layoutcap: every over-cap census row carries one of layout-§1's three terminal states
- layoutcap: the census and the exempt set agree about which paths were exempted
- layoutcap: an empty census is written as a result rather than left standing empty
- layoutcap self-test: the parser reads the census nested under the register, and stops there
- layoutcap self-test: a census outside its register, or at the wrong level, is not read
- layoutcap self-test: an over-cap file missing from the census is reported, and an exempt one is not
- layoutcap self-test: a census row that outlives its breach is reported
- layoutcap self-test: an over-cap row that names no terminal state is reported
- layoutcap self-test: the census and the exempt set are held to naming the same paths
- layoutcap self-test: a census that states nothing is told apart from one that states none
- layoutcap self-test: the exempt set takes folders as well as paths

### test_lizard_sighted.lua (9)

- lizard sighted: every hazard lizard loses a function over is neutralized
- lizard sighted: fields, strings, comments and look-alike names come through unchanged
- lizard sighted: a method definition is rewritten to its dot form with self
- lizard sighted: no line is added or removed, CRLF included
- lizard sighted: a multi-line loop header keeps its line count
- lizard sighted: countFunctions counts the keyword, not strings, comments or longer names
- lizard sighted: listedCounts reads the per-file table, once per file
- lizard sighted: parity names every file whose counts differ, and only those
- lizard sighted: lizard lists every function of a hazard fixture once it is sanitized

### test_skin_values.lua (3)

- skin values: every host row carries its file, substring, why and a cause id or kit row category
- skin values: no typed value outside the kit's categories and the host's rows
- skin values: the check is falsifiable, a planted value of each shape is reported

### test_skin_switch.lua (18)

- skin switch: the check is falsifiable, a surface that redraws a literal is reported
- skin switch: the check is falsifiable, a bar whose texture never moves is reported
- skin switch: a bar's fill changes
- skin switch: a bar's background changes
- skin switch: a bar's border changes
- skin switch: a bar's value text changes
- skin switch: a bar's drag strip changes
- skin switch: a bar's drag strip changes with the Scope ignored
- skin switch: a bar's sim strip changes
- skin switch: a bar's sim strip changes with the Scope ignored
- skin switch: the debug console changes
- skin switch: the debug console changes with the Scope ignored
- skin switch: the perf panel changes
- skin switch: the perf panel changes with the Scope ignored
- skin switch: the sim step panel changes
- skin switch: the sim step panel changes with the Scope ignored
- skin switch: the skin picker changes
- skin switch: the skin picker changes with the Scope ignored

### test_client_globals.lua (3)

- client globals: no call of a global a client lacks
- client globals: every allowlist row has a reason and a finding to excuse
- client globals: the check is falsifiable, a planted bare call is flagged for both clients

### test_toc_paths.lua (2)

- toc paths: every core/modules/settings path a TOC comment names exists
- toc paths: the check is falsifiable, a planted stale path fails and a live one passes

### test_foreverdb_loads.lua (3)

- foreverdb loads: no addon code loads ForeverDB, ForeverDB_Full or ForeverDB_Locales itself
- foreverdb loads: every allowlist row has a path, a reason and a load to excuse
- foreverdb loads: the check is falsifiable, a planted load is flagged and a comment is not

## Totals

| Suite | Cases |
|-------|------:|
| test_loadorder.lua | 15 |
| test_schema.lua | 53 |
| test_schema_integrity.lua | 13 |
| test_layoutguard.lua | 1 |
| test_database.lua | 40 |
| test_profiledefaults.lua | 9 |
| test_units.lua | 20 |
| test_envsetup.lua | 7 |
| test_coresetup.lua | 8 |
| test_mediasetup.lua | 10 |
| test_debuglog.lua | 14 |
| test_slash.lua | 22 |
| test_timer.lua | 13 |
| test_perf.lua | 33 |
| test_visibility.lua | 27 |
| test_fade.lua | 15 |
| test_bus.lua | 12 |
| test_data.lua | 32 |
| test_display.lua | 48 |
| test_display_preview.lua | 19 |
| test_draghandle.lua | 54 |
| test_layers.lua | 17 |
| test_border_offset.lua | 9 |
| test_fill_direction.lua | 6 |
| test_bar_max.lua | 16 |
| test_text_position.lua | 12 |
| test_helpers.lua | 44 |
| test_panelpages.lua | 29 |
| test_panelmirror.lua | 11 |
| test_profilepanel.lua | 5 |
| test_positionrows.lua | 13 |
| test_attach.lua | 14 |
| test_launcher.lua | 34 |
| test_launcher_skin_entry.lua | 1 |
| test_optionssetup.lua | 24 |
| test_slashcmds.lua | 61 |
| test_slashgate.lua | 10 |
| test_slashprofile.lua | 40 |
| test_perfcmds.lua | 42 |
| test_debughold.lua | 16 |
| test_sim.lua | 46 |
| test_sim_strip.lua | 12 |
| test_sim_start_panel.lua | 7 |
| test_sample_names.lua | 4 |
| test_widgets.lua | 47 |
| test_realpages.lua | 15 |
| test_skinsetup.lua | 17 |
| test_skin_hud.lua | 20 |
| test_skin_flip.lua | 28 |
| test_color_ladder.lua | 7 |
| test_skin_picker.lua | 21 |
| test_skin_picker_preview.lua | 16 |
| test_skin_tools.lua | 7 |
| test_skin_notice.lua | 4 |
| test_kepttabs.lua | 7 |
| test_timing.lua | 5 |
| test_glyphs.lua | 1 |
| test_docs.lua | 7 |
| test_prose.lua | 16 |
| test_ltrap.lua | 8 |
| test_surface_parity.lua | 14 |
| test_vendor_sync.lua | 3 |
| test_lintconfig.lua | 4 |
| test_events.lua | 6 |
| test_disabled.lua | 29 |
| test_diagnostics.lua | 16 |
| test_debugcoverage.lua | 40 |
| test_diagnostics_contract.lua | 8 |
| test_eol.lua | 2 |
| test_layout_cap.lua | 13 |
| test_lizard_sighted.lua | 9 |
| test_skin_values.lua | 3 |
| test_skin_switch.lua | 18 |
| test_client_globals.lua | 3 |
| test_toc_paths.lua | 2 |
| test_foreverdb_loads.lua | 3 |
| Skipped | 1 |
| **Total** | **1337** |
