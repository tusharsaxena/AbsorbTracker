# 04 — Technical Design

Nothing here has been applied.

## AT-94 — hub size

- **Before:** `docs/ARCHITECTURE.md` is 491 lines.
- **After:** about 400, by moving detail from *Slash Commands* to `slash-dispatch.md` and from *Event
  Subscriptions* to `data-flow.md`, each leaving a summary and a link. Both headings stay.
- **Or:** a register row that records the size and says when to look again.
- **Risk:** docs only. Anchors other pages link to must still resolve.

The Info entries need no design. The two comments in I-2 can be corrected whenever those files are next
edited.
