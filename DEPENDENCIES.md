# Dependencies

Everything you need installed to build, run, test or release **Ka0s Absorb Tracker**, with commands
that work on **WSL2 / Ubuntu** — the collection's development environment. Per the Ka0s WoW Addon
Standard, `documentation-§7`.

Every entry below names **what needs it and how that is known** — a file and line, a script's call,
or a command this repo documents. Nothing here is listed because it seemed likely. If a tool is only
plausibly required, it says so in words.

Three groups, and most readers need exactly one:

| Group | Who needs it | Short answer |
|---|---|---|
| [Runtime (in-game)](#runtime-in-game) | Players | World of Warcraft, Retail or WoW Forever. Nothing else. |
| [Development](#development) | Contributors | Lua **5.1**, `luacheck`, `lizard`, `ka0s-bounded`, `git`, a POSIX shell. |
| [Release / assets](#release--assets) | Nobody, locally | No local packaging or asset toolchain exists in this repo. |

---

## Runtime (in-game)

**World of Warcraft, Retail or WoW Forever,** at the interface the TOC declares for that client:
`## Interface: 120107, 16001`, Retail's number first and Forever's second (`AbsorbTracker.toc`, its
`## Interface:` line; toc-file-§3). One codebase serves both clients. That is the whole runtime requirement.

The addon declares **no** `## Dependencies` line. Its `## OptionalDeps` (`AbsorbTracker.toc`) reads
`Ace3, LibStub, CallbackHandler-1.0, LibSharedMedia-3.0, LibDataBroker-1.1, LibDBIcon-1.0, EllesmereUI`.
**Every one of those but EllesmereUI is vendored** under `libs/` and listed in the TOC's `# Libraries` block
(`AbsorbTracker.toc`), alongside `LibKa0s` (`libs\LibKa0s\LibKa0s.xml`). EllesmereUI is a separate
addon the player may already run, never shipped here: it is listed only so it loads first when present,
because the Skin tab's **Skin source** can take its look (`eui`, `core/SkinSetup.lua`'s `SKIN_SOURCE_OPTIONS`). `OptionalDeps` exists
so the client loads a *standalone* copy first when the user happens to have one; it is not an
install instruction. **A player installs the addon and nothing else** (`library-stack`).

**Large data: none** (performance-§14). Absorb Tracker has no LoadOnDemand dependency and reads neither
ForeverDB nor QuestieDB, so it schedules no large load and its diagnostics report has no load line. Its
SavedVariables are one small AceDB profile store and the perf capture store, read at `OnInitialize`.
`tests/run.lua` declares the kit's `test_foreverdb_loads` suite, which holds the tree to that.

---

## Development

### Lua 5.1 — a hard version requirement, not a preference

The headless harness loads every source file into a sandboxed environment with **`setfenv`**, which
was **removed in Lua 5.2**:

```
tests/_kit/loader.lua  Loader.load        setfenv(chunk, makeEnv(mocks))
tests/_kit/loader.lua  Loader.loadSource  local chunk, err = loadstring(src, chunkname)
tests/_kit/loader.lua  Loader.loadSource  setfenv(chunk, makeEnv(mocks))
```

`loadstring` went the same way in 5.2. So "5.2 will probably work" is **false**: `lua tests/run.lua`
fails at the first file it tries to load. WoW's own client is Lua 5.1 as well, which is why the
harness can run addon source unmodified in the first place. Install **5.1**, not "lua".

```sh
sudo apt install -y lua5.1
```

`luac` — used for the one-file syntax check `luac -p path/to/file.lua` documented in
`docs/testing.md` — arrives in that same package. There is nothing extra to install for it.

**Verify:**

```sh
lua -v      # -> Lua 5.1.x
luac -v     # -> Lua 5.1.x
```

On Ubuntu, `lua5.1` also installs `/usr/bin/lua` pointing at it. If `lua -v` reports 5.3 or 5.4, you
have a second interpreter ahead of it on `PATH`; run the suite as `lua5.1 tests/run.lua`.

### luacheck — the lint half of the green gate

Configured by `.luacheckrc` at the repo root, and one of the two gates `docs/testing.md` requires
green before every commit. Installed through LuaRocks, which needs the Lua 5.1 headers:

```sh
sudo apt install -y lua5.1 luarocks
sudo luarocks install luacheck
```

**Verify:**

```sh
luacheck --version    # -> Luacheck: 1.x
```

**Version: any recent.** Nothing in `.luacheckrc` uses a version-gated option, and pinning a number
here would be false precision.

### ka0s-bounded — the memory and time bound on lint

`~/.claude/dev-copilot/bin/ka0s-bounded`, installed with the dev-copilot Claude Code plugin. The green
gate runs lint through it, `~/.claude/dev-copilot/bin/ka0s-bounded luacheck .` (`CLAUDE.md`,
`docs/testing.md`), because `luacheck` loads no test kit and so nothing else bounds it (`testing-§15`).
`lua tests/run.lua` needs no wrapper: the kit bounds the suite on load. Exit 124 means the time limit
ended the run, and 137 means it was killed.

**Verify:**

```sh
~/.claude/dev-copilot/bin/ka0s-bounded luacheck --version    # -> Luacheck: 1.x
```

### lizard — the complexity report

Drives the `complexity` suite of `tests/_kit/run-automated-tests.sh`. Run the suite through the runner:

```sh
bash tests/_kit/run-automated-tests.sh --suite complexity
```

Since kit revision 35 the runner does not run lizard over the real tree. It copies every measured file
into a sanitized "sighted shadow" (`tests/_kit/lizard_sighted.lua`), runs the fixed `performance-§10`
invocation `lizard -l lua -L 1500 -x "./libs/*" -x "./tests/_kit/*" .` there, and checks function-count
parity per file. Raw `lizard` over the real tree is blind in Lua (it loses whole functions over `#` and
some keywords, WowAddonStandards#6), so it is not the suite: use it only to confirm the tool is
installed. The command, the tool version, and the date are stamped in the report's own generated header.

The headless suite reaches for it too, without needing it: the vendored
`tests/_kit/test_lizard_sighted.lua` runs lizard end-to-end over a sanitized fixture when
`command -v lizard` finds it, and skips that one case, with its reason, when it does not.

**Install it with `pipx`, not `pip`.** Ubuntu 24.04 marks its system Python `EXTERNALLY-MANAGED`
(PEP 668), so `pip install lizard` **fails** with `error: externally-managed-environment`. This is
the instruction that works:

```sh
sudo apt install -y pipx
pipx ensurepath
pipx install lizard
```

`pipx ensurepath` adds `~/.local/bin` to `PATH`; open a new shell afterwards, or `source ~/.profile`.

The documented alternative, if you would rather not have `pipx`, is to override PEP 668 explicitly:

```sh
pip3 install --user --break-system-packages lizard
```

It works, and it is a documented escape hatch rather than a recommendation — it installs into the
same user site-packages the system Python reads.

**Verify:**

```sh
lizard --version    # -> 1.x
```

**Version: any recent.** The report is compared release to release by the *same* invocation, not by a
pinned tool build; the header records which version produced each report, which is the part that
matters. **lizard is optional**: without it the complexity report simply goes stale, which is a
documented state, not a compliance failure (`performance-§10`). Do not hand-edit the report to
compensate.

### git — required by the test suite, not just by you

Nine gates read the tracked file set through `git`, and each one **fails**, rather than skips,
when it cannot run it:

```
tests/test_lintconfig.lua       trackedLua     io.popen("git ls-files -z '*.lua'")
tests/_kit/test_eol.lua         trackedAttrs   io.popen('git ls-files -z | git check-attr text eol --stdin -z 2>/dev/null')
tests/_kit/test_layout_cap.lua  trackedFiles   io.popen("git ls-files -z")
tests/_kit/test_prose.lua       trackedPaths   io.popen("git ls-files -z")
tests/_kit/toc_paths.lua        collect        io.popen("git -C '<root>' ls-files -z 2>/dev/null")
tests/_kit/glyphs.lua           tracked        io.popen("git ls-files -z -- '*.lua' 2>/dev/null")
tests/_kit/client_globals.lua   collect        io.popen("git -C '<root>' ls-files '*.lua' '*.toc' 2>/dev/null")
tests/_kit/skin_values.lua      collect        io.popen("git -C '<root>' ls-files <patterns> 2>/dev/null")
tests/_kit/foreverdb_loads.lua  collect        io.popen("git -C '<root>' ls-files '*.lua' 2>/dev/null")
```

So `lua tests/run.lua` is not green outside a git checkout, or on a machine without `git`.

The vendor-sync gate shells out to `git` to prove the vendored `libs/LibKa0s/` and
`tests/_kit/` payloads are byte-identical to the LibKa0s release `CLAUDE.md` claims to bundle.
`tests/test_vendor_sync.lua` is one line of adoption; the comparator is part of the payload it
checks, at `tests/_kit/vendor_sync.lua`:

```
tests/_kit/vendor_sync.lua  gitOut       io.popen(('git -C "%s" %s 2>/dev/null'):format(SIBLING, args), "r")
tests/_kit/vendor_sync.lua  gitShowMany  io.popen(('git -C "%s" cat-file --batch <"%s" 2>/dev/null'):format(SIBLING, listPath), "r")
```

It runs `git show`, `git cat-file --batch` (every payload blob from one process) and `git ls-tree` against a **sibling checkout at `../LibKa0s`**
(`tests/_kit/vendor_sync.lua`, `DEFAULT_SIBLING`, resolved in `resolveOpts`), and `git ls-files -s` against this repo
(its `rootGit`) to read the runner's recorded mode.

```sh
sudo apt install -y git
```

**Verify:** `git --version`

### A sibling `../LibKa0s` checkout — optional, and its absence is sanctioned

The two payload-comparison cases compare against `../LibKa0s`. When that directory is not there,
they report a **skip carrying its reason** — deliberately, and named in the run rather than hidden
(`tests/_kit/vendor_sync.lua`, `siblingTag`'s `T.skip("… the vendored payload was NOT compared")`). The third
vendor-sync case, *the automated-test runner is recorded executable (100755)* (kit revision 16),
reads this repo's own git index and needs no sibling, so it runs either way. An
earlier copy returned early instead, which registered as PASS for a comparison that never ran.
Since kit revision 67 a sibling that is present but cannot resolve the tag the provenance line names
skips the same way, carrying its reason. Where the tag resolves, a missing file, an extra file or any
content difference **fails**.

So this is not required to get a green suite, and it **is** required to get the answer those two
cases exist to give. Clone it beside this repo if you are touching `libs/` or re-vendoring:

```sh
git clone https://github.com/tusharsaxena/LibKa0s.git ../LibKa0s
```

**Verify:** `git -C ../LibKa0s rev-parse --short HEAD`

### A POSIX shell with `ls` and `find`

Lua 5.1 has no directory API and this repo deliberately does not depend on LuaFileSystem, so four
places list directories by shelling out:

```
tests/test_docs.lua         glob        io.popen("ls -1 " .. pattern .. " 2>/dev/null")
tests/_kit/vendor_sync.lua  localNames  collect(('cd "%s" 2>/dev/null && find . -type f 2>/dev/null'):format(dir))
tests/_kit/inventory.lua    listDir     collect(('ls -A "%s" 2>/dev/null'):format(dir))
tests/test_sample_names.lua files       collect("find . -type f -not -path './.git/*' 2>/dev/null")
```

The comparator recurses, so it lists with `find`, not `ls` — a vendored payload has subdirectories
(`libs/LibKa0s/media/fonts/`, `media/icons/`) and a flat listing would report every file in them as
missing. `tests/_kit/vendor_sync.lua`'s `localNames` falls back to `dir /b /s /a-d` for `cmd.exe`, so that suite
survives a Windows shell, and the kit's suite inventory (`tests/_kit/inventory.lua`'s `listDir`) likewise falls
back to `dir /b` for `cmd.exe`; `tests/test_docs.lua` does not, and needs a POSIX shell.
`tests/test_sample_names.lua` reads `git ls-files` first and lists with `find` only when that returns
nothing. Under WSL2 you
already have both and there is nothing to install.

The kit's runner also bounds every run through that shell: `tests/_kit/framework.lua`'s `guardedCommand` sets
`ulimit -v`, prefixes `timeout --foreground` when `command -v timeout` finds it, and
wraps the outermost run in `systemd-run --user --scope` when a user systemd answers. It
sizes `--jobs auto` with `nproc` (or `sysctl -n hw.ncpu`) in `cpuCount`. Every one of these is optional:
a missing tool drops only its own bound, and Ubuntu under WSL2 already has all but possibly
`systemd-run`.

**Verify:** `ls -1 docs/*.md | head -1` and `find docs -type f -name '*.md' | head -1`

### `diff` (diffutils)

`docs/testing.md` documents `diff -r --strip-trailing-cr ../LibKa0s/LibKa0s libs/LibKa0s` (and three
siblings) as the manual re-vendor check, and `diff <(lua tests/run.lua --list) docs/test-cases.md` as
the inventory sync check. Since LibKa0s v1.75.0 the library diff also prints an `Only in .../media/icons`
line for every icon the `CLAUDE.md` declaration does not name; that is the prune working, not drift, and
`tests/test_vendor_sync.lua` is the check that what ships equals what is declared. Ships in Ubuntu's base install; listed so the set is complete, not because
you are likely to be missing it. The second command uses process substitution, so run it in `bash` or
`zsh` rather than `sh`.

**Verify:** `diff --version`

### Not dependencies of this repo

Recorded so nobody installs them by mistake:

- **LuaFileSystem** — *not* used. `tests/_kit/vendor_sync.lua` says so explicitly (the comment above `localNames`) and shells out
  instead. `luacheck` pulls LFS in as its own dependency; that is LuaRocks' business, not this
  addon's.
- **A CI runner** — there is none. No GitHub Action, no dynamic badge; every gate is local and
  hand-run (`docs/testing.md`, `testing-§5`).
- **Ace3, LibStub, LibSharedMedia-3.0, LibDataBroker-1.1, LibDBIcon-1.0, LibKa0s** — vendored and
  committed under `libs/`. Listing them here does **not** license fetching them at build time
  (`library-stack`, `packaging`).
  Ace3: WoWUIDev/Ace3@ac3d1225 (untagged master; LibKa0s#76).

---

## Release / assets

**Nothing here is needed to build, run or test the addon.** If you are fixing a typo, stop reading at
the previous section.

And in this repo, the honest content of this section is short: **there is no local packaging or asset
toolchain at all.**

- **Packaging** is done by the **CurseForge packager**, remotely, driven by `.pkgmeta` (which sets
  `package-as: AbsorbTracker`, `enable-nolib-creation: no`, and the ignore list). No `Makefile`, no
  build script, no `*.py` exists anywhere in the repo — the addon folder *is* the deliverable, which
  is why libraries are vendored. The one `*.sh` in the tree is the vendored test runner
  `tests/_kit/run-automated-tests.sh`, which runs the four out-of-game suites and builds nothing.
- **Assets are committed, not generated here.** `media/logos/` is checked in as final files.
  `media/screenshots/` holds the CurseForge showcase: `showcase.json` (the shot list and slide copy),
  the in-game captures and their cleaned and cropped cuts under `captures/`, and the rendered deck
  under `showcase/` (the slides, the animated WebP and GIF and the social preview). The dev-copilot plugin's
  `/dev-copilot:wow-screenshot-showcase` builds the deck with its own toolchain, and `.pkgmeta`
  leaves the folder out of the package. No script in this repo reads, converts or regenerates any of
  these files, so **no image or font tooling is a dependency**.
- **The monospace face is no longer this addon's asset.** `media/fonts/JetBrainsMono-Regular.ttf`
  (with its `OFL.txt`) used to be committed here. It ships inside the vendored LibKa0s payload now
  (`libs/LibKa0s/media/fonts/`, with `JetBrainsMono-OFL.txt` beside it) and is reached through
  `core/MediaSetup.lua`, so the bytes, the license file and the LibSharedMedia registration are all
  upstream's — one copy for the whole collection instead of one per addon.
- **A `.tga` alongside the `.jpg` logo** (`media/logos/`) is the format WoW itself wants for in-game
  textures. Converting a new logo to `.tga` would need an image tool — but that is a one-off authoring
  step outside this repo, and no committed file or command depends on one. **Plausible, not
  evidenced**, and therefore not a dependency.

---

## Am I set up correctly?

Run these from the repo root. `docs/testing.md` is the doc that explains what they check and what to
do when one is red — this file only tells you what to install.

```sh
lua tests/run.lua                                       # the headless suite — all green
KA0S_KIT_CLIENT=forever lua tests/run.lua               # the same suite under the WoW Forever kit profile
~/.claude/dev-copilot/bin/ka0s-bounded luacheck .       # 0 warnings / 0 errors
bash tests/_kit/run-automated-tests.sh --suite complexity   # the `complexity` suite (sighted, kit 35)
lizard --version                                        # tool install check only; raw lizard is blind in Lua
```

The first three are the **green gate**: all three must pass before every commit (the addon serves
Retail and WoW Forever, so the suite runs under both kit profiles, `CLAUDE.md`), and the gate runs the
two suite lines again with `--jobs auto` (`docs/testing.md`). The fourth is a **report**
read at release time and is explicitly **not** a commit gate (`performance-§10`).

---

## Keeping this file honest

This list is checked at release alongside the rest of the doc set (`documentation-§5`). A new script,
a new `io.popen` call, a new import, or a tool that stops being used changes this file **in the same
commit** — not in a follow-up. A dependency list that is wrong is worse than one that is missing,
because a reader who installs three unnecessary things stops trusting the fourth entry, which is the
one that mattered.
