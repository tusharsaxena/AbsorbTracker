# 02 Candidates: LibKa0s v1.130.1 -> v1.131.0

Sources: `git -C ../LibKa0s log --oneline v1.130.1..v1.131.0` (7 commits), the v1.131.0 `CHANGELOG.md` block (`CHANGELOG.md:13-40` at the tag), and the moved majors' API documents (`docs/api/Perf/version-18.1.1.14-docs.md`, `docs/api/TooltipBlock/version-3-docs.md`, `docs/api/Options/version-41.5.48.4.7.2.9.18.3.2.4.22.2.13.7.5.8.8.13.3.1.2.5.2-docs.md`). No member moves on any major; the release has no `Since` addition a host calls.

## Class A: reached this addon on the re-vendor alone (delivered, not offered)

| Item | What it does here | Evidence |
|---|---|---|
| PF-LK-01, Perf 18 | `/at perf` reports print `(no bucket fired)` under the bucket header when a capture recorded no bucket, instead of a bare header. | v1.131.0 `CHANGELOG.md`, *An empty bucket table says so*; `LibKa0s/Perf.lua` `addBucketLines` |
| PF-LK-04, OptionsSkinPicker 13 + OptionsSkinPickerQueue 3 | A player close of the first-run skin picker settles a store with no skin on `Skin:DefaultSkin()`. This addon's `get` (`core/SkinSetup.lua:123-125`) always answers a skin (the profile default is `NS.DEFAULT_SKIN`, `core/SkinSetup.lua:92`), so a close already left the client default worn and stored; the settle is a no-op here. Pinned by the new case in `tests/test_skin_picker.lua`. | v1.131.0 `CHANGELOG.md`, *A skin picker closed with no choice*; `LibKa0s/OptionsSkinPickerQueue.lua` `settleNow` |

## Not applicable

| Item | Why |
|---|---|
| PF-LK-02, TooltipBlock 3 (`spec.perfParent`) | This addon builds no tooltip block (`grep -rn TooltipBlock --include='*.lua' . \| grep -v '/libs/\|/_kit/'` finds nothing). |

## Class B / C candidates

None. The release adds no host-facing surface beyond `NewBlock`'s optional `perfParent`, which needs a tooltip block this addon does not have. No unconsumed major is new in this range; whole-module candidates are unchanged from earlier bundles and stay as those bundles recorded them.
