# Candidates (v1.135.0 -> v1.137.0)

Class A (delivered on the copy, nothing to offer): the Options refresh-of-hidden-pages statement (Options 42, no code), the skin picker's first-open warm (OptionsSkinPicker 15 / Queue 4: X-8 reaches this addon unmodified), Skin 20's shown-frames-only repaint, the font preload leaving the settings frame by default stepping (OptionsScroll 14 / OptionsMedia 6), ForeverDB 8 and Verdict fixes this addon does not read.

Class B (host change):

| # | Candidate | Evidence | Touches | Recommendation |
|---|---|---|---|---|
| 1 | `keep = true` on tabbed pages / `O.ViewSwitch` around the Appearance unit switch (X-1) | CHANGELOG v1.137.0 OptionsTabbed 4 block; `docs/api/Options/version-42.5.48.4.7.2.9.19.4.2.4.22.4.14.7.5.8.9.15.4.1.2.6.2-docs.md` | `settings/UnitPanel.lua`, `settings/General.lua` | adopt: PL-R-AbsorbTracker (audit rows 1-2) |
| 2 | `D:OpenTimer` brackets on window opens and transitions; `TimingSection` in diagnostics (LibKa0s#149) | CHANGELOG v1.137.0 DebugLogTiming 1 block | settings pages, `core/DebugLogSetup.lua` | adopt: PL-R-AbsorbTracker (audit MEASURE) |
| 3 | `tests/perf.lua` budget scenarios through `tests/_kit/perf_budget.lua` | CHANGELOG v1.137.0 kit 78 block | `tests/perf.lua` | adopt: PL-R-AbsorbTracker |
| 4 | `fontPreload = "idle"` in the Options descriptor (X-7, S-2) | CHANGELOG v1.137.0 OptionsScroll 14 block | `settings/OptionsSetup.lua` | adopt: PL-R-AbsorbTracker (if the run's plan lists it for this addon) |
| 5 | `stepReports = true` / `D:CancelReport()` in standDown (X-9) | CHANGELOG v1.137.0 DebugLog 26 block | `core/DebugLogSetup.lua`, `core/Lifecycle.lua` | adopt: PL-R-AbsorbTracker (if the run's plan lists it for this addon) |
| 6 | `ScheduleLoad` / `RequestLoad` for ForeverDB (LibKa0s#150) | CHANGELOG v1.137.0 ForeverDBLoad 1 block | none: the addon loads no ForeverDB data | deferred, out of scope for this run (no reader) |

Class C (whole-module): `LibKa0s-Stepper-1.0` (no build here over 5 ms a frame per the audit), `W.VirtualList` (no data list), `W.SearchBox` (no search box), `W.LoadingState` (no view that waits): deferred, out of scope for this run unless PL-R-AbsorbTracker's audit fixes call for one.
