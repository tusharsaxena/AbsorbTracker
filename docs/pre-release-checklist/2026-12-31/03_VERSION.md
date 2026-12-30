# AbsorbTracker: version proposal, 2026-12-31

Base: 2.2.0 (the TOC at 2.2.0-release). Proposed: **2.3.0, minor**. The owner confirms it.

## What set the level

798843c "RV-AT: re-vendor LibKa0s v1.148.0 and add Tool window scale" adds a setting a player can use (settings/General.lua, General → Window; default in defaults/Profile.lua). The helper names two new default keys, `fade` and `toolScale`; the diff shows only `toolScale` is new, and `fade` moved onto its own line.

No level was raised or lowered. `proposal.flags` is empty: no default key was removed. The schema is unchanged and no slash verb was removed.

| Commit | Level | Reason |
|---|---|---|
| 450301d README: correct the class color troubleshooting row | patch | player files changed, nothing new named |
| a5ccc1f docs: bring the living docs in line with the code before the release | none | touches only paths .pkgmeta ignores |
| af44330 TS4-1: test and sim re-look 2026-12-30 | none | touches only paths .pkgmeta ignores |
| b1e79b4 Docs: debug coverage check 2026-12-30 | none | touches only paths .pkgmeta ignores |
| a12dd86 Docs: settings review 2026-12-30 (coverage, layout, words) | none | touches only paths .pkgmeta ignores |
| 141c8de Docs: standards audit 2026-12-30 (v2.153.1) | none | touches only paths .pkgmeta ignores |
| 8ccd0e7 Re-vendor LibKa0s v1.150.0 | none | touches only paths .pkgmeta ignores |
| 50633c2 Docs: quirks catalog at standard v2.153.1, with the right AbbreviateNumbers call | none | touches only paths .pkgmeta ignores |
| 1ebafdb R2-AT: re-vendor LibKa0s v1.149.0 and name this addon's own tool windows | patch | reads as a fix, re-vendor or wording change |
| 4618658 Smoke: the owner passed the 2 checks of the 2026-12-28 issue batch | none | touches only paths .pkgmeta ignores |
| 798843c RV-AT: re-vendor LibKa0s v1.148.0 and add Tool window scale | minor | adds default key(s) fade, toolScale |
| 7143e63 Link the README's License, Standard and Tests badges (LibKa0s#174) | patch | player files changed, nothing new named |
| e8862d1 Re-vendor LibKa0s v1.145.0: no change in game | patch | reads as a fix, re-vendor or wording change |
| c1dd972 Re-vendor LibKa0s v1.144.0: WebP is binary, no change in game | none | touches only paths .pkgmeta ignores |
| 3b73a77 Showcase: publish to CurseForge | patch | player files changed, nothing new named |
| 7d13d8a Showcase: render the deck | none | touches only paths .pkgmeta ignores |
| 6b6238f Re-vendor LibKa0s v1.143.0: no visible change | patch | reads as a fix, re-vendor or wording change |

## The release notes

Drafted by the version step from the 17 commits above, not the owner's words; the de-AI pass was run there.

- Added **Tool window scale** on General → Window. Set it from 0.5 to 2 to resize the debug console, the copy window, the perf panel, the sim's step window and the skin picker; the bars keep their own size<br>- More settings say their default value in the tooltip

Two highlights, under the usual three to five, because players can see only two changes. The first is 798843c and 1ebafdb; the second is 798843c (LibKa0s v1.148.0 adds the default to the tooltips of the rows it builds). If accepted fixes add something players can see, the notes are drafted again.

No perf sentence yet: it is read from the battery's manifest, and there is no battery for 2.3.0. The trial ran all four suites.
