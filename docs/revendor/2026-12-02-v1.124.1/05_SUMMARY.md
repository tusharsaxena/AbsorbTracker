# 05 Summary

- Tag moved v1.124.0 -> v1.124.1, base taken from the CLAUDE.md provenance line. Kit revision 68 -> 68 (unchanged). Eight payload files move a minor (3c): WidgetsDragPlace 1 -> 2, Feed 3 -> 4, FeedModel 5 -> 6, FeedRow 4 -> 5, FeedRowFit 1 -> 2, FeedInput 2 -> 3, FeedPreview 1 -> 2, Callout 6 -> 7. No file is added or removed, there is no skew, and no `NEEDS_*` floor rises.
- Arrived for free (class A): the place spec's number reader now asks `issecretvalue` before it compares. A secret extent or screen edge under any of this addon's three bars reads as "does not read" instead of raising. The Feed and Callout fixes ship too, but this addon does not consume those majors.
- Copy: `diff -r --strip-trailing-cr` of the v1.124.1 extract against both payloads was empty before the prune, and the byte diff was empty too. The prune (`tools/prune-icons.lua` at the tag) removed the 362 voice-pack files again (no sounds line). After it, the only differences are the `Only in <extract>/LibKa0s/media/icons` and `media/sounds` lines. Nothing was deleted by hand.
- Span bundle: none (3h listing empty). Base correction: none.
- Contract blockers: none. The Widgets API document states no member, field or default change, and nothing owed in code. Re-pins: only the CLAUDE.md provenance line. No suite pins a moved minor or version key, and the smoke lines naming v1.124.0 record when their checks were added.
- LibKa0s icons: line kept as written (13 names). Provenance split: none. README credits: unchanged. Dead stub mirrors: none.
- Candidates: none. The release adds no surface, so there is no 02-04 and nothing was adopted, declined or filed.
- Gate: `ka0s-bounded luacheck .` 0 warnings / 0 errors in 92 files; `ka0s-bounded lua tests/run.lua` 1150 passed, 0 failed, 1 skipped (1151); `KA0S_KIT_CLIENT=forever` the same, 1150 / 0 / 1 (1151); the 1500-line cap through the kit's layoutcap case. The totals are unchanged, so `docs/test-cases.md` and the README badge stay.
- Smoke owed (owner): the unlock checks BAR-28 and SIM-7 (`docs/smoke-tests.md`), as the Widgets document asks of every place-spec host.
