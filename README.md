# Absorb Tracker (Retail and Forever)

![Interface](https://img.shields.io/badge/Midnight-12.1.7-purple)
![Interface](https://img.shields.io/badge/Forever-1.60.1-brown)
![CurseForge Version](https://img.shields.io/curseforge/v/1450165)
<br>
[![License](https://img.shields.io/badge/License-MIT-orange)](LICENSE)
[![Standard](https://img.shields.io/badge/Ka0s-WoW_Addon_Standard-yellow)](https://github.com/tusharsaxena/WowAddonStandards)
[![Tests](https://img.shields.io/badge/Tests-1337%2F1337_passing-green)](docs/automated-tests/RESULTS.md)

![Absorb Tracker: Your absorb shields at a glance](https://media.forgecdn.net/attachments/2505/122/absorbtracker-showcase-webp.webp)

Absorb Tracker shows your absorb shields as a movable bar. It adds every shield on the unit
into one number, so a glance tells you how much damage you can eat before your health starts
moving.

There are three bars, Player, Target and Focus, and each can be switched off on its own. Three
more, off until you turn them on, track heal absorbs on the same units. Put each
bar anywhere on screen and restyle it down to the texture, border and font, or link it to the
Player bar and let it follow along. The bars wear the same skins as the other Ka0s addons, and a
built-in sim plays a made-up fight, or a heal absorb, on them so you can see how they behave
before you pull.

Supports Retail and WoW Forever.

## Screenshots

**_Every shield, one number_**

![Every shield, one number](https://media.forgecdn.net/attachments/2505/123/absorbtracker-showcase-01-jpg.jpg)

**_Three bars, each its own_**

![Three bars, each its own](https://media.forgecdn.net/attachments/2505/124/absorbtracker-showcase-02-jpg.jpg)

**_Style each bar, or link them_**

![Style each bar, or link them](https://media.forgecdn.net/attachments/2505/125/absorbtracker-showcase-03-jpg.jpg)

**_Nine skins, one click_**

![Nine skins, one click](https://media.forgecdn.net/attachments/2505/126/absorbtracker-showcase-04-jpg.jpg)

## Usage

### Getting started

The first time you log in, the Player, Target and Focus bars appear stacked in the middle of the
screen, Player at the bottom, unlocked, and a small skin picker asks which look you'd like. An
unlocked bar draws a partial fill and a handle strip with the unit's name, so there's something to
grab even with no shield up. The strip's right end has a `?` for help, a gear that opens that bar's
settings (right-clicking the strip does the same) and an X that turns the bar off. That is the whole
preview; there's no separate test mode. `/at lock` pins the bars and `/at unlock` frees them again.
Entering combat locks them, and you can't unlock mid-fight.

Left-click the minimap button to open the settings. Right-click it for a menu that turns the addon
on or off (the same as `/at enable` and `/at disable`), locks or unlocks the bars, starts or stops
the sim, and opens the settings or the skin picker. **Minimap button** on General → Master controls
hides it.

Your settings belong to a profile, kept on the Profiles page. `/at profile` lists your profiles, and
`/at profile Name` switches to one.

### Bar position

Drag a bar or its handle strip where you want it, then type `/at lock`. The Appearance page's
**Size and position** tab has **X offset** and **Y offset** for pixel moves and **Reset unit
position** to put the picked bar back in the stack, and `/at resetposition` brings every bar back to
the middle if one ends up out of reach.

Under **Attach**, type a frame's name in **Attach to frame** or click **Pick a frame** and click it
on screen (your player frame, say) to make the bar sit on it and move with it. **Frame anchor
point** and **Bar anchor point** say which points meet, and the X and Y offsets then count from that
frame. Attaching is refused in combat, and a frame from an addon that has not loaded yet is used
once it loads. **Frame strata** under **Layer** sets the layer a bar draws in, Background to High,
so it can sit over or under other windows.

### The six bars

A new profile shows the Player, Target and Focus bars; an older profile keeps Target and Focus as
they were. Pick a bar in the **Unit** picker at the top of the Appearance page and tick or untick
**Enable this unit**, or type `/at toggle target` (or `player`, or `focus`). A Target or Focus bar
only draws while you have that unit, but it shows while unlocked so you can drag it into place.

The picker also lists **Player heal absorb**, **Target heal absorb** and **Focus heal absorb**: bars
of their own, off until you enable them (`/at toggle playerheal`, `targetheal` or `focusheal`), that
show heal absorbs, the effects that soak up healing before it lands. They stack below the Player bar
in a red-purple fill and style like the others; Target and Focus heal absorb link to and copy from
**Player heal absorb**.

### Bar style

The Unit picker also chooses the bar you're editing, with three tabs under it: **Size and
position**, **Bar** for the fill, background and border, and **Text** for the number. The fill,
background, border and text can each take a class color, always that bar's own unit's, so the Target
bar wears your target's class. **Border offset** under Bar's Border moves the edge out past the bar
or in over it, a pixel at a time, and **Fill direction** under Bar's Fill makes the fill grow from
the right edge instead of the left. **Bar maximum**, also under Fill, sets what a full bar means:
your max health (the default), a **Custom value** you type, so a small shield reads as a full bar,
or a **Percentage of max health**. Where Retail hides max health, in restricted content, the
percentage falls back to max health. **Text position** under Text puts the number inside the bar
(left, center or right), outside it (left or right of the bar, above or below it) or hides it, with
X and Y offsets to nudge it. Tick **Link to Player** on Target or Focus to follow the Player bar
live, or press **Copy from Player** for a one-time copy. A linked bar keeps its own position and
attached frame. If a bar looks stale, `/at update` repaints every bar.

### Visibility and fade

On General → Master controls, **General visibility** picks always, only in combat, only out of
combat or never for every bar, next to **Master scale** and **Master opacity**. Master opacity
multiplies with each bar's own **Bar opacity**: 50% under 50% draws at 25%.

**Fade windows and displays**, on General → Window, fades each bar in when it appears and out when
it goes, and does the same for the debug console, the copy window, the perf panel and the sim's step
window. **Fade-in duration (s)** and **Fade-out duration (s)** set how long each fade takes, from 0
to 1 second (0.2 by default); 0 shows or hides at once. **Tool window scale**, on the same
tab, sizes the debug console, the copy window, the perf panel, the sim's step window and the skin
picker, from 0.5 to 2 (1 by default). It leaves the bars alone; those follow **Master scale**.

### Skins

`/at skin` opens the skin picker again whenever you want another look. Hover over a skin or select
it and the bars show it at once; **Apply** keeps it, and closing without it puts your old skin back.
The picker unlocks the bars while it's open so you can see the skin on them (its eye button locks
and unlocks them), and puts the lock back when it closes. The General page's **Skin** tab holds the
same choice, plus the font, the bar texture and **Font outline**: all text, only the bars' numbers
(the default) or nothing. The same tab can keep the settings panel in the game's own look (the
default), follow EllesmereUI's look if you run it, or copy your choice to your other Ka0s addons.
Each bar's texture, border, font and colors follow the skin until you untick the matching **Use the
skin's ...** box on the Appearance page. A new profile starts on Ka0s Default on Retail and on the
WoW Forever skin on WoW Forever.

### The sim

To see how a real number looks, `/at debug hold 50000` puts a 50K absorb on every visible bar for
five seconds (add a second number for anywhere from half a second to a minute). To watch a whole
fight, type `/at sim` or tick **Sim mode** next to **Lock frame** on General → Master controls. A
step window opens beside the bar: pick a scenario (a full fight, one shield draining, a bigger
shield landing and breaking, or `healabsorb`, a heal absorb stacking up and being healed away) and
start it. Every bar you have turned on shows, even with nothing targeted or the bars set to show
only in combat, and plays a made-up shield, or on a heal-absorb bar a made-up heal absorb, sized
against your own health under a cyan **SIM** strip. `healabsorb` needs a heal-absorb bar turned on
first. Click a step to jump to it, and set the pace with **Simulation step delay** on General →
Behavior. `/at sim stop`, Stop in the window or unticking **Sim mode** gives the bars back to your
real shields, and nothing is saved. The sim won't start in combat, inside an instance or in a group,
and it stops if a fight starts. Unlocking or locking the bars mid-sim keeps it playing.

Everything else is on the addon's page under Settings → AddOns, which a bare `/at` (or `/at config`)
opens, and `/at help` (or `/absorbtracker help`) prints the full command list.

## How the bar works

The game adds up every absorb shield on a unit and hands Absorb Tracker that one total. In combat
the game can hand that number back as a secret: an addon can pass it to a bar or format it for
display, but it can't read it or compare it to anything. So Absorb Tracker never does math on your
shield. It gives the game's number straight to the bar and lets the game draw it.

- A tracked unit gains or loses a shield (Power Word: Shield, Ice Barrier, a trinket proc,
  whatever else is up), and the game reports the new total.
- The bar fills to that total, measured against the unit's maximum health, with the number written
  across it in short form (`1.2M`).
- Damage and expiry drain it toward 0.
- With nothing up, the bar reads 0 and sits empty.

At any moment, then, the bar shows how much a unit can take before its health starts dropping.

A heal-absorb bar works the same way, showing how much healing a unit's heal absorbs will eat
before any healing lands. It fills against that unit's maximum health and gets the same care when
the game keeps the number secret.

## FAQ

| Question | Answer |
|----------|--------|
| Do I need to install anything else? | No. Everything the addon needs comes inside it, including a shared set of Ka0s bar textures and fonts. For more choices, install a media pack (such as one that includes SharedMedia). |
| Does this replace the shield display on my unit frames? | No. These are separate movable bars. The addon leaves Blizzard's shield overlay on the player, target, and focus frames alone. Hide it in *Edit Mode* if you don't want to see both. |
| How do I turn on the Target or Focus bar? | Appearance page → pick **Target** or **Focus** in the **Unit** picker → tick **Enable this unit** (or type `/at toggle target`). It only appears while you actually have that unit. |
| How do I see heal absorbs? | Appearance page → pick **Player heal absorb** (or the Target or Focus one) in the **Unit** picker → tick **Enable this unit**, or type `/at toggle playerheal`. The bar tracks heal absorbs only; your shields stay on the absorb bars. |
| Why do my bars look different after updating? | Absorb Tracker now wears a skin, like the other Ka0s addons. The update moved every bar's texture, border, font, colors and shadow onto the skin once. Your sizes and class color choices stay as you set them, and your old picks are kept: to get one back, untick the matching **Use the skin's ...** box on the Appearance page. To try another skin, use `/at skin` or General → **Skin**. |
| Can I have different setups? | Yes. Use the Profiles page in the settings panel, or type `/at profile Name` to switch to a saved one (`/at profile` lists them). New characters start on the shared **Default** profile, so your changes carry over until you choose a separate setup. |
| Why is my bar empty? | The fill only shows a value when that unit has an absorb up. With no shield it sits empty, but the background and border stay where you placed them. |
| Why won't the settings panel open in combat? | WoW doesn't let addons change settings screens while you're fighting, so `/at config` answers with a gray "cannot open settings during combat" line. Run it again out of combat. |
| What is the "Bar update interval" setting (General → Behavior) for? | The bar redraws the moment a shield changes, not on a timer. The interval only caps how fast it repaints during a burst of rapid changes; the default suits almost everyone. |
| How do I see debug logs? | `/at debug` (or the **Debug console** box on the General page) toggles the on-screen debug window, and `/at debug on` / `off` starts and stops logging there. Logging resets to off on every reload. To send logs with a bug report, follow [Reporting a bug](#reporting-a-bug). |
| An addon CPU profiler shows Absorb Tracker using a lot of CPU. Is that real? | Almost certainly not; its actual cost is tiny (~0.18% of one core). Addon profilers bill a shared library's work to whichever addon loaded it first, and `AbsorbTracker` sorts near the top alphabetically, so it gets billed for *every* Ace addon's event traffic. Disabling it just moves that CPU to the next addon in line. [Read the full investigation](https://github.com/tusharsaxena/AbsorbTracker/blob/master/docs/investigations/2026-07-14-addon-profiler-attribution/analysis.md). |

## Troubleshooting

| Symptom | Fix |
|---------|-----|
| The Player bar never shows up | Check that **Enable this unit** is ticked for Player on the Appearance page (or run `/at toggle player`) and that the addon is enabled on the character-select screen. If **General visibility** is *Only in combat*, you also have to be in combat. The background and border show even with no shield, so if you see *nothing*, the bar is hidden, not empty. |
| The Target/Focus bar never shows up | Pick Target or Focus on the Appearance page and confirm **Enable this unit** is ticked. Even then it only appears while you have that target or focus set. |
| The bar(s) disappear when I leave combat | **General visibility** is set to *Only in combat*. Set it back to *Always* on **General → Master controls**. |
| `/at debug hold 50000` does nothing | It needs a number and at least one enabled bar to paint on. If every bar is off, tick **Enable this unit** on the Appearance page (or run `/at toggle player`) and try again. To see the bars without a number, just `/at unlock`. The old `/at test` command is now `/at debug hold`. |
| A bar won't stay where I put it | Lock it once it's positioned: `/at lock`, or tick **Lock frame** on **General → Master controls**. Unlock again whenever you want to drag it. |
| My class color isn't showing | Check that the matching **Use class color** toggle is on. The fill has nothing to color until a shield is up, though the background, border and text show theirs whenever the bar does. Each bar uses its *own unit's* class, so the Target bar takes your target's. If the game gives no class for that unit, you get the skin's color, or your own pick when **Use the skin's color** is unticked. |
| Custom textures or fonts aren't in the dropdowns | Install a media pack addon (one that includes SharedMedia). Without one you get WoW's built-in options plus the shared Ka0s textures and fonts. |
| A bar's position resets after I log out | WoW only saves your settings on a clean logout, so a crash or a force-quit can drop the last position. Log out through the menu and it will stick. |
| Something looks wrong and I want to report it | Follow [Reporting a bug](#reporting-a-bug) below. |

## Reporting a bug

- Type `/at debug on` and reproduce the bug.
- Type `/at diagnostics`.
- If the debug window isn't open, open it with `/at debug`. Press **Copy**, copy the entire output, and include it with your bug report.

The report is added after the debug trace in the same window, so one copy carries both.

## Issues and feature requests

Bugs, feature requests, and planned work are all tracked on GitHub:
[https://github.com/tusharsaxena/AbsorbTracker/issues](https://github.com/tusharsaxena/AbsorbTracker/issues).
Please file new reports there rather than in comments, so nothing gets lost.

## Version History

| Version | Date | Highlights |
|---------|------|------------|
| 2.3.0 | 2027-01-02 | - Added **Tool window scale** on General → Window. It sizes the debug console, the copy window, the perf panel, the sim's step window and the skin picker, from 0.5 to 2, and leaves the bars alone<br>- You can move a linked bar and attach it to another frame from its **Size and position** tab. The page used to hide those settings while the bar was linked, so you had to drag it or use a slash command<br>- `/at disable` cancels a **Pick a frame** in progress and closes the sim's step window. Until now the overlay stayed up and your next click still attached the bar<br>- Turning on a bar or changing its **Bar maximum** mid-sim shows the current step at once, and the step window can't be closed by its close button or Escape while a sim runs<br>- Renamed **Update throttle** to **Bar update interval**, and more tooltips say the setting's default. When `/at set` or `/at reset` is refused, chat says why |
| 2.2.0 | 2026-12-26 | - Going back to a settings tab you already opened, or to a unit you already picked on the Appearance page, shows it straight away instead of building it again<br>- Fonts and the skin picker load a few seconds after you log in, out of combat, rather than the first time you open the settings<br>- `/at diagnostics` fills the debug console a few lines each frame, so a long report doesn't stall the game |
| 2.1.0 | 2026-12-17 | - Added **Player heal absorb**, **Target heal absorb** and **Focus heal absorb** bars, off until you enable them, that show how much incoming healing a debuff will soak up. The sim gained a `healabsorb` scenario to try them out<br>- A bar can sit on another frame and move with it: under **Attach** on Size and position, type the frame's name or click **Pick a frame**, then choose which anchor points meet<br>- Added per-bar **Text position** with X and Y offsets, **Fill direction**, **Border offset**, **Frame strata**, and **Bar maximum**, which sets a full bar to your max health, a custom value or a percentage of max health<br>- Bars fade in and out, and so do the debug console, the copy window, the perf panel and the sim's step window. Turn it off or change the timing on General → Window<br>- Locking or unlocking the bars mid-sim no longer stops the sim |
| 2.0.0 | 2026-12-13 | - Added WoW Forever support from the same download, and updated for game patch 12.1.7. On Forever a new profile wears the WoW Forever skin<br>- Added skins shared with the other Ka0s addons. A picker asks the first time you log in, and `/at skin`, the minimap menu or the Skin tab on the General page change it later. Each bar's texture, border, font and colors follow the skin until you untick its **Use the skin's** box<br>- Added a sim: `/at sim`, the **Sim mode** box next to **Lock frame** or the minimap menu plays a made-up absorb fight on every bar you have turned on, sized against your own health. It refuses to start in combat, in an instance or in a group, and stops when a fight starts<br>- Moved the **Enable Player/Target/Focus Bar** boxes from General to the Appearance page: pick a bar in the **Unit** picker and tick **Enable this unit**. The page's tabs became **Size and position**, **Bar** and **Text**, with **X offset**, **Y offset** and **Reset unit position** for exact placement. A new profile shows all three bars<br>- Renamed **Use same styling as Player** to **Link to Player**, **Copy styling from Player** to **Copy from Player** and **Master alpha** to **Master opacity**. An unlocked bar's handle gained a gear, and right-clicking the handle also opens that bar's settings |
| 1.12.0 | 2026-10-09 | - `/at profile` followed by a profile's name switches to it, the way it does in every other Ka0s addon, and a bare `/at profile` lists your profiles with the current one marked. `/at profile use` no longer turns a mistyped name into a new profile<br>- Tooltips on an unlocked bar's handle, help mark and X open beside the bar, and flip to its left near the right edge of the screen<br>- Unlocked bars lock again if you enable the addon or reload in the middle of a fight<br>- The Appearance page tabs and the hint shown on a mirrored unit now look the same as in the other Ka0s addons |
| 1.11.0 | 2026-09-27 | - Added a minimap button. Left-click opens settings; right-click turns the addon on or off and locks or unlocks the bars. Hide it from General → Master controls. `/at enable` and `/at disable` do the same from chat<br>- An unlocked bar shows a handle with the unit's name, a help mark and an X that turns that bar off. Unlocking is the preview now: entering combat locks the bars again, and you can't unlock mid-fight<br>- `/at test` is now `/at debug hold`, with a duration from 0.5 to 60 seconds. Update any macros that use `/at test`<br>- Added `/at diagnostics`, which writes a report to include with a bug report<br>- Fixed: bars no longer flash on reload, a bare `/at` opens settings, and `/at profile new` refuses a name that already exists |
| 1.10.0 | 2026-09-10 | - The settings panel is now three tabbed pages with a **Master controls** group, replacing the single scrolling wall<br>- Target and Focus bars take composed appearance groups and unit-scoped class coloring<br>- Fixed the unlocked placeholder fill vanishing when a bar repainted<br>- Updated for game patch 12.1.0 |
| 1.9.0 | 2026-07-20 | - Added **Target and Focus absorb bars**, each switched on independently from the General page — the old single **Show Bar** master toggle is gone, and a bar you turn off stops receiving events entirely<br>- A Target/Focus bar can **mirror** the Player bar's look live, or take a one-time **Copy styling from Player** snapshot and then be customized on its own<br>- `/at set` and `/at get` paths are now **fully qualified** — `/at set units.player.barWidth 250` replaces `/at set barWidth 250`; update any macros<br>- Added a **Show only in combat** option that hides the bar out of combat<br>- The bar now redraws the instant a shield changes instead of on a fixed timer, for smoother tracking<br>- Added an on-screen debug window with a General-page **Debug console** toggle — `/at debug` opens it, `/at debug on`/`off` turns logging on or off (no more chat spam), each line tagged by what triggered it |
| 1.8.0 | 2026-05-03 | - Redesigned the settings panel with breadcrumb navigation and an About page<br>- Added a hold-time to `/at test` (`/at test value seconds`) and reshaped the Bar and Border pages |
| 1.7.0 | 2026-04-24 | - Rebranded to **Ka0s Absorb Tracker** with new artwork<br>- Split the settings into separate pages<br>- Chat messages now use a cyan `[AT]` tag |
| 1.6.0 | 2026-02-14 | - Added `/at` commands for the class-color options |
| 1.5.0 | 2026-02-14 | - Added class colors for the bar fill, background, and border |
| 1.4.0 | 2026-02-05 | - Long dropdowns now scroll and jump to the current selection |
| 1.3.0 | 2026-01-31 | - Bundled everything the addon needs, so nothing has to be installed separately<br>- Added screenshots for the public release |
| 1.1.0 | 2026-01-31 | - Dependencies install automatically |
| 1.0.0 | 2026-01-31 | - Initial release: movable absorb bar with configurable size, textures, colors, border, and font, plus saved setups |

## Credits

- [Phosphor](https://phosphoricons.com) by Phosphor Icons (MIT, the Fill weight): the **?** on the bar's drag handle.
- [Open Iconic](https://github.com/iconic/open-iconic) by Waybury (MIT): the **X** on the bar's drag
  handle, the close, minimize, copy and clear marks on the debug console, the skin picker's settings gear and eye, and the
  small marks beside controls in the settings panel.
