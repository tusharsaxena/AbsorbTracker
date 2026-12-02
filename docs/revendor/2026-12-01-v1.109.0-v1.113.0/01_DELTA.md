Delta: LibKa0s v1.109.0 -> v1.113.0 (span: v1.109.0 v1.111.0 v1.112.0 v1.113.0)

Written 2026-12-01 by RV124-AT, beside `../2026-12-01-v1.124.0/`. A records-only back-fill: the tags this addon vendored without a bundle of their own. No code, library or kit file moved because of it.

## Listing

```sh
horizon=$(ls -1 docs/revendor | sort | head -1 | cut -c1-10)    # 2026-08-25
# the audit's walk over libs/LibKa0s and tests/_kit, plus the CLAUDE.md commits that roll the line
grep -vxF -f recorded.txt vendored.txt
```

Output:

```
v1.109.0
v1.111.0
v1.112.0
v1.113.0
```

Where each arrived (`git log --format='%h %s' -- libs/LibKa0s tests/_kit CLAUDE.md`, with the provenance tag at each commit):

- v1.109.0: `4c94a16` (FU-RV-AT, kit revision 59), re-cut copy `9fd8dfb`; base v1.108.0.
- v1.111.0: `acfa217` (SRC-AT-01, a strip's right-click opens what its gear opens); base v1.109.0.
- v1.112.0: `f327c20` (FB-AT-01, preview stand-in and FollowColor); base v1.111.0.
- v1.113.0: `16a9eec` (FB2-AT-01), re-cut copy `15e2f65` (FB2-AT-02), kit-only `0c4392d` (GLYPH-01); base v1.112.0.
