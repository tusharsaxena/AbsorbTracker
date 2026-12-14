Delta: LibKa0s v1.131.1 -> v1.131.1 (span: v1.131.1)

Written 2026-12-13 by RV-AT (Ka0sAddonsCommonTasks `docs/2026-12-13-ISSUE_BATCH/`), beside `../2026-12-13-v1.132.0/`. A records-only back-fill: the one tag this addon vendored without a bundle. No code, library or kit file moved because of it.

## Listing

```sh
horizon=$(ls -1 docs/revendor | sort | head -1 | cut -c1-10)    # 2026-08-25
# the audit's walk over libs/LibKa0s and tests/_kit, plus the CLAUDE.md commits that roll the line
# -> vendored.txt ends ... v1.130.0 v1.130.1 v1.131.0 v1.131.1
grep -vxF -f recorded.txt vendored.txt
```

Output:

```
v1.131.1
```

v1.131.1 was vendored by `243db4e` (RV-1311, "re-vendor LibKa0s v1.131.1"), base v1.131.0 (`git show 243db4e^:CLAUDE.md` names v1.131.0), under the 2026-12-12 sim panel hotfix sweep, which kept no revendor bundle. It moved one payload file, `SimPanelRender.lua` minor 6 -> 7 (`git -C ../LibKa0s log --oneline v1.131.0..v1.131.1`: `1f8b80b6`, `ba1af8e1`).
