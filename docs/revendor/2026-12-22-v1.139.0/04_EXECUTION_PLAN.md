# Execution plan

Nothing is adopted under this bundle. The re-vendor commit (FU-RV-AbsorbTracker on branch
`feat/2026-12-22-ir-followups`) carries the payloads, the provenance line, the one stub blocker and the one perf
ceiling, behind the green gate (both kit profiles, serial and `--jobs auto`, `luacheck .` 0/0, `tests/perf.lua`
exit 0 under both profiles, 1500-line cap).
