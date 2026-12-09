# Execution plan

No candidate was adopted (03_DECISIONS), so there is no candidate commit. The run is one commit: the re-vendor itself, carrying both payloads as they stand after the prune, the provenance roll in `CLAUDE.md` (v1.130.0 -> v1.130.1, the `LibKa0s icons:` line kept unchanged under it) and this bundle.

Gate before that commit, each through `~/.claude/dev-copilot/bin/ka0s-bounded`: `luacheck .` at 0/0, `lua tests/run.lua` and `KA0S_KIT_CLIENT=forever lua tests/run.lua` green (both kit profiles, per `CLAUDE.md`), the 1500-line cap, `docs/test-cases.md` plus the README badge if the count moves, and line endings per `git check-attr eol`.
