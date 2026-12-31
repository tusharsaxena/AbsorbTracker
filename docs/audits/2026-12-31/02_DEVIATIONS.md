# 02 — Deviations

**Audited against:** Ka0s WoW Addon Standard **v2.154.0**, at `b9e9e0c`.

**Verdict: minor deviations.** One Low finding, a SHOULD, which the owner has already put off. Everything
else filed on 2026-12-30 is closed.

## Counts

- **Headline tally (roots only): 1.** High 0, Medium 0, Low 1, Info 0.
- **Total with `derived from` dependents: 1.** There are no dependents.
- **MUST failures: 0**, on either basis.
- **Info entries: 4**, in neither tally.
- **Recorded deviations accepted: 3** register rows, in neither tally.

## Roots

| ID | Section | Strength | Grade | Deviation | Fix direction |
|---|---|---|---|---|---|
| **AT-94** | `documentation-§3` | SHOULD | Low | **The hub is 491 lines against roughly 400** (recurs, 490 yesterday). No mandated prose section is over 60 lines | Move slash and event detail to their topic docs, or record the size in the register |

The owner answered `AT-94` with "not now" on 2026-12-31 and the evidence has not changed, so it is not asked
again. That answer is in the attempt file, not in the register, so the entry stays open here.

## Info

- **I-1.** *Pick a frame* can still be started from the settings page while the addon is disabled. It is the
  player's own act on a settings page, and it only writes a setting. The stand-down stops a pick already
  running.
- **I-2.** Some code comments are out of date: "three bars" where there are six (for example
  `core/Lifecycle.lua:98`), and `settings/Slash.lua:87` calls `enable` and `disable` second and third when
  they are fourth and fifth.
- **I-3.** The watch list in `docs/automated-tests/RESULTS.md` still names the two suites `AT-103` split, and
  its newest bundle is 59 commits behind HEAD. The release run rewrites both.
- **I-4.** Commit `f279faf` has its trailers as its subject line.

## Recorded deviations accepted

`architecture-§5` (the skin picker's lock restore), `events-frames-taint-§8`'s SHOULD half (formatted chat
lines) and `localization-§1` (English only).
