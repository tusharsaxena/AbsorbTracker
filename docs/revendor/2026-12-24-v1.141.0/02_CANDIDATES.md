# Candidates: LibKa0s v1.140.1 -> v1.141.0

Sources: `git -C ../LibKa0s log --oneline v1.140.1..v1.141.0`, the v1.141.0 CHANGELOG block, and
`docs/api/ForeverDB/version-11.4.3.1-docs.md` (the only major whose minor moved).

- **Class A (delivered):** nothing reaches this addon. Every file `LibKa0s.xml` loads is byte-identical to v1.140.1.
- **Class B (host change):** none. No consumed major moved.
- **Class C (whole module):** `LibKa0s-ForeverDB-1.0` 11 (`IsToy`, CHANGELOG v1.141.0 "Toys in ForeverDB"; the
  ForeverDBSpots peel). Not offered: the addon declares `LibKa0s forever: no.` (CLAUDE.md), so the module is not
  shipped, and an absorb tracker has no item or toy lookup. Settled by that declaration; recommendation: not adopted.
