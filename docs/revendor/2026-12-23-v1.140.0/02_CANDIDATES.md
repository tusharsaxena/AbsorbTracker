# Candidates: LibKa0s v1.139.1 -> v1.140.0

**Class A (delivered on the copy):** Stepper 2's `Announce` seam and the ForeverDBLoad 3, ForeverDBCreatures 4
and Recipes 4 announce calls. With no host registered every call returns at once and allocates nothing, so
Absorb Tracker prints nothing new and behaves byte for byte as before; `st:Stats()` gains `paused`.

**Class B (host change):** `Stepper.Announce:Host` and the stepper descriptor's `announce` field. Not offered:
the load-notices run (Ka0sAddonsCommonTasks `docs/2026-12-23-LOAD_NOTICES/`) adopts the announcer in four named
addons only (Item Search, TradeCraft, Loot History, Drop Watcher). Deferred: none needed.

**Class C:** none. The release adds no module.
