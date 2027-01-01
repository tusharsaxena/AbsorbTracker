# AbsorbTracker: version, 2027-01-02

- Base: 2.2.0
- Released as: **2.3.0** (minor), in 0be14b09. The owner confirmed it on 2027-01-02.
- Set by:
  - 798843c RV-AT: re-vendor LibKa0s v1.148.0 and add Tool window scale
  - a829fb8 SETTINGS D-2: a linked bar is placed from the settings page

The whole proposal is in the ready record: `git show 0be14b09^:docs/pre-release-checklist/2027-01-02/03_VERSION.md`.

## Release notes, as they stand in the README

- Added **Tool window scale** on General → Window. It sizes the debug console, the copy window, the perf panel, the sim's step window and the skin picker, from 0.5 to 2, and leaves the bars alone
- You can move a linked bar and attach it to another frame from its **Size and position** tab. The page used to hide those settings while the bar was linked, so you had to drag it or use a slash command
- `/at disable` cancels a **Pick a frame** in progress and closes the sim's step window. Until now the overlay stayed up and your next click still attached the bar
- Turning on a bar or changing its **Bar maximum** mid-sim shows the current step at once, and the step window can't be closed by its close button or Escape while a sim runs
- Renamed **Update throttle** to **Bar update interval**, and more tooltips say the setting's default. When `/at set` or `/at reset` is refused, chat says why
