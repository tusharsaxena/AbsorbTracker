Delta: LibKa0s v1.149.0 -> v1.150.0

Step `libka0s` of the 2026-12-30 pre-release chain. The payload was extracted from the tag (`a3048753`) with
`git -C ../LibKa0s archive v1.150.0 LibKa0s testkit tools`.

## Base

- `grep -n '[Bb]undles' CLAUDE.md`: v1.149.0.
- `git log -1 --format=%H -- libs/LibKa0s tests/_kit` gives `1ebafdb`, and `git show 1ebafdb:CLAUDE.md` names v1.149.0. The
  two agree.
- The newest earlier bundle (`2026-12-29-v1.149.0`) states base v1.148.0, and `git show 1ebafdb^:CLAUDE.md` names v1.148.0.
  Nothing to correct.
- Every tag this addon vendored since its first bundle is recorded, so no span bundle is owed.

## Payload before the copy

`diff -r --strip-trailing-cr` of the v1.149.0 tag against `libs/LibKa0s/` and `tests/_kit/`: only the undeclared icons
and sounds and the ten Forever files are missing here. No `differ` line by bytes either. Nothing had forked.

## Per-file minors

Every file this addon ships is at the same minor in both, compared file by file. One library file moved,
`ForeverDBCreatures.lua` 5 to 6, and it is pruned here under `forever: no`.

## Test kit

Revision 83 to 84 (`Kit.VERSION` in `testkit/framework.lua`). `degradation.lua` adds `RecipeTaught` to the ForeverDB
members a stand-in answers with nil. This addon has no ForeverDB stand-in. Both payloads move in the same commit.

## Contract changes under the majors this addon looks up

None. The addon looks up Bus, Core, DebugLog, Env, Launcher, Lifecycle, Media, Options, Perf, Schema, Sim, Skin, Slash and
Widgets, and none of them moved. No file calls an `__Attach*` entry point.

## Blockers

None. No suite pins `KIT_VERSION` or a `ForeverDBCreatures` minor, and none assumes the whole icon folder
(`tests/test_mediasetup.lua` reads the declared names).

## Declarations

- **Icons:** kept, 15 names. The host asks for `ph:question`, `close`, `settings` and `info` (`modules/Bar.lua:136`, `:174`,
  `:186`, `:233`). The other names are drawn by library surfaces, and none of those moved.
- **Forever:** `no.` kept. No addon file reads a Forever-only member, and the TOC does not name `LibKa0sForever.xml`.
