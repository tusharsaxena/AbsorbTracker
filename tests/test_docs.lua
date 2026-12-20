-- tests/test_docs.lua — the shipped prose is checkable, so it is checked.
--
-- Two rules about text that no code path can enforce and no reviewer reliably catches:
--
--   1. Angle-bracket argument placeholders must not appear in README.md. CurseForge's markdown
--      renderer treats `<path>` as an unknown HTML tag and strips it -- INSIDE backticks too --
--      so a command row that reads perfectly on GitHub ships to players with its argument
--      silently deleted. Real HTML (`<br>` in the Version History cells) is deliberate and stays.
--
--   2. US English is this collection's source dialect for every authored string and comment. A
--      repo where half the call sites say "color" is a repo that one `grep -r color` no longer
--      sweeps. The check runs over the addon's OWN files only.
--
-- Deliberately out of scope, and why:
--   * `libs/` -- vendored. A spelling there is an upstream fix in the LibKa0s repo; a local patch
--     is silently reverted by the next whole-folder re-vendor.
--   * `tests/_kit/` -- likewise vendored, from LibKa0s/testkit.
--   * `docs/audits/`, `docs/reviews/`, `docs/superpowers/`, `docs/investigations/` -- frozen dated
--     bundles. Rewriting them destroys the record of what was true on the day they were written.
--     `docs/perf-analysis/` is only PARTLY frozen: its dated `<YYYYMMDD-HHMMSS>/` capture bundles
--     are records, but the `README.md` beside them is living prose and IS checked.
--   * `docs/test-cases.md` -- generated from the suite; it inherits whatever the test names say.
--   * this file -- it has to name the words it forbids.
--
-- "canceled" is absent from the list on purpose: it never had a live site of its own here --
-- every occurrence quoted the library's output string, which was upstream's to change. LibKa0s
-- v1.27.0 changed it, so the quotes now read CANCELED and the word is gone from this repo.

local T = _G.AT_TEST
local test, assertEqual, assertTrue = T.test, T.assertEqual, T.assertTrue

local function readFile(path)
  local f = io.open(path, "r")
  assertTrue(f ~= nil, "cannot open " .. path .. " (tests run from the repo root)")
  local body = f:read("*a")
  f:close()
  return body
end

--- Shell glob -> sorted list of paths. `ls` is enough: the suite already runs from a POSIX shell.
local function glob(pattern)
  local out, p = {}, io.popen("ls -1 " .. pattern .. " 2>/dev/null")
  if not p then return out end
  for line in p:lines() do
    if line ~= "" then out[#out + 1] = line end
  end
  p:close()
  return out
end

-- ── README: no angle-bracket placeholders ──────────────────────────────────────────────────

-- The tags markdown genuinely wants in this README. Anything else between angle brackets is a
-- placeholder that CurseForge will eat.
local ALLOWED_TAGS = { br = true }

test("README.md carries no angle-bracket argument placeholders", function()
  local body = readFile("README.md")
  local lineNo, offenders = 0, {}
  for line in (body .. "\n"):gmatch("([^\n]*)\n") do
    lineNo = lineNo + 1
    for tag in line:gmatch("<([^<>]*)>") do
      if not ALLOWED_TAGS[tag:lower():match("^/?%s*(%a*)") or ""] then
        offenders[#offenders + 1] = "README.md:" .. lineNo .. " <" .. tag .. ">"
      end
    end
  end
  assertEqual(#offenders, 0,
    "CurseForge strips these even inside backticks; write the argument bare -- "
      .. table.concat(offenders, "; "))
end)

-- ── README: the Reporting a bug section is the standard's text ──────────────────────────────

-- documentation-§1 item 9 fixes this section's body word for word, with the addon's real slash.
-- It names no destination and carries no link: players send the report to the owner privately
-- with their bug report. The section sits between Troubleshooting and Issues and feature
-- requests, and a Troubleshooting row points at it.
local REPORTING_BODY = table.concat({
  "- Type `/at debug on` and reproduce the bug.",
  "- Type `/at diagnostics`.",
  "- If the debug window isn't open, open it with `/at debug`. Press **Copy**, copy the entire "
    .. "output, and include it with your bug report.",
  "",
  "The report is added after the debug trace in the same window, so one copy carries both.",
}, "\n")

local REPORTING_ROW =
  "| Something looks wrong and I want to report it | Follow [Reporting a bug](#reporting-a-bug) below. |"

test("README.md carries ## Reporting a bug with the standard's text, placed and pointed at", function()
  local body = readFile("README.md"):gsub("\r", "")
  local tIdx = body:find("\n## Troubleshooting\n", 1, true)
  local rIdx = body:find("\n## Reporting a bug\n", 1, true)
  local iIdx = body:find("\n## Issues and feature requests\n", 1, true)
  assertTrue(rIdx ~= nil, "README.md has no `## Reporting a bug` section")
  assertTrue(tIdx ~= nil and iIdx ~= nil and tIdx < rIdx and rIdx < iIdx,
    "`## Reporting a bug` must sit between Troubleshooting and Issues and feature requests")
  local section = body:match("\n## Reporting a bug\n\n(.-)\n+## ")
  assertEqual(section, REPORTING_BODY, "the section body must be the standard's text with /at")
  assertTrue(not section:lower():find("github", 1, true) and not section:find("](", 1, true),
    "the section names no destination and carries no link")
  assertTrue(body:sub(tIdx, rIdx):find(REPORTING_ROW, 1, true) ~= nil,
    "Troubleshooting carries the row that points at the section")
end)

-- ── README: bullets, never numbered lists ───────────────────────────────────────

-- documentation-§1 (standard v2.72.0): CurseForge's description page does not render a numbered
-- list, so every list in README.md is a `- ` bullet list and the words carry any order. Fenced
-- code blocks are skipped; the check is on the rendered prose.
test("README.md carries no numbered list", function()
  local body = readFile("README.md"):gsub("\r", "")
  local offenders, inFence, n = {}, false, 0
  for line in (body .. "\n"):gmatch("(.-)\n") do
    n = n + 1
    if line:match("^%s*```") then
      inFence = not inFence
    elseif not inFence and line:match("^%s*%d+[.)]%s") then
      offenders[#offenders + 1] = "line " .. n
    end
  end
  assertEqual(#offenders, 0, "numbered list lines in README.md: " .. table.concat(offenders, ", "))
end)

-- ── The Tier 2 documentation map says what docs/ actually holds ─────────────────

-- `documentation-§3` files a conditional doc as Present or as Not applicable, and Not applicable is
-- a valid state that MUST be stated rather than left to an empty directory listing. What it must not
-- be is wrong: a row reading Not applicable beside a trigger that has fired is indistinguishable, to
-- everything except a human re-deriving the trigger, from a doc nobody has written yet. That is
-- exactly what this repo carried -- seventeen verbs and a `PROFILE_VERBS` tree filed as "no
-- subcommand tree" -- and it survived three audits because nothing checked it.
--
-- So the two halves are checked against the disk. Present must name a file; Not applicable must not.
-- The trigger itself is prose and stays a human's to read; the status is not, and this is the half a
-- machine can hold.

test("every Tier 2 documentation-map row agrees with docs/", function()
  local body = readFile("docs/ARCHITECTURE.md")
  local section = body:match("### Conditional[^\n]*\n(.-)\n###")
  assertTrue(section ~= nil,
    "docs/ARCHITECTURE.md has no `### Conditional ... Tier 2` section to read")

  local rows, offenders = 0, {}
  for doc, status in section:gmatch("|%s*`([^`]+)`%s*|%s*([^|]-)%s*|") do
    if status == "Present" or status == "Not applicable" then
      rows = rows + 1
      local path = "docs/" .. doc
      local f = io.open(path, "r")
      local exists = f ~= nil
      if f then f:close() end
      if status == "Present" and not exists then
        offenders[#offenders + 1] = doc .. " is filed Present and does not exist"
      elseif status == "Not applicable" and exists then
        offenders[#offenders + 1] = doc .. " exists and is filed Not applicable"
      end
    end
  end

  assertTrue(rows >= 5, "read only " .. rows .. " Tier 2 rows -- the table shape changed")
  assertEqual(#offenders, 0, "the map and the directory disagree: "
    .. table.concat(offenders, "; "))
end)


-- ── The deviation register's own citations resolve ─────────────────────────────

-- `audit-review-history`'s third MUST: an id a register row cites in **Why** has to resolve -- a
-- deviation id into `docs/audits/`, a finding id into `docs/reviews/`, an issue number onto this
-- repo. An id that resolves to nothing is worse than no citation at all, because it reads as
-- evidence and leads to none, and it survives every re-read by a maintainer who knows the shape of
-- an id and never goes looking for what it names.
--
-- The check is deliberately NOT "the string appears somewhere under `docs/audits/`". A bundle that
-- REPORTS a dead citation quotes the dead id while doing so, so a substring search goes green on
-- the very defect it was written for -- `testing-§12`'s failure mode, sitting inside the gate for
-- it. What counts is the id being ASSIGNED: standing at the head of a markdown table cell, a
-- heading or a bullet, which is where every bundle in this repo puts a row's own id, and where
-- prose that merely mentions one never puts it.
--
-- Scope is the **deviation** id -- this repo's own audit-bundle prefix, which is what
-- `documentation-§3` puts in a row's Why cell and what a bundle under `docs/audits/` assigns.

local DEVIATION_ID = { "%f[%w]AT%-[%u%-]*%d+", "%f[%w]ABSORBTRACKER%-[%u%-]*%d+" }

--- Every `.md` under a dated bundle directory.
local function bundleFiles()
  return glob("docs/audits/*/*.md")
end

--- Does `id` head a table cell, a heading or a bullet anywhere in `files`?
local function isAssigned(id, files)
  local function heads(s)
    return s:sub(1, #id) == id and not s:sub(#id + 1, #id + 1):match("[%w%-]")
  end
  for _, path in ipairs(files) do
    for line in (readFile(path) .. "\n"):gmatch("([^\n]*)\n") do
      local trimmed = line:gsub("^%s+", "")
      local lead = trimmed:match("^#+%s*(.*)$") or trimmed:match("^[%-%*]%s+(.*)$")
      if lead and heads((lead:gsub("^[%s%*`%[]+", ""))) then return true end
      if trimmed:sub(1, 1) == "|" then
        for field in (trimmed .. "|"):gmatch("([^|]*)|") do
          if heads((field:gsub("^[%s%*`%[]+", ""))) then return true end
        end
      end
    end
  end
  return false
end

test("every deviation id the register cites is assigned by a bundle in docs/audits/", function()
  -- The sentinel is what lets the register be the file's LAST `##` section without the slice
  -- silently coming back nil and the case passing on an empty string.
  local body = readFile("docs/ARCHITECTURE.md") .. "\n## \n"
  local section = body:match("\n## Documented deviations\r?\n(.-)\r?\n## ")
  assertTrue(section ~= nil,
    "docs/ARCHITECTURE.md has no `## Documented deviations` section to read")

  local files = bundleFiles()
  assertTrue(#files > 0, "no bundle files under docs/audits/ -- nothing to resolve against")

  local seen, cited, offenders = {}, 0, {}
  for _, pattern in ipairs(DEVIATION_ID) do
    for pos, id in section:gmatch("()(" .. pattern .. ")") do
      -- A hyphen in front means this is the tail of a longer id (a work-item `M1-LK-11`), not a
      -- citation of a bundle row.
      if section:sub(pos - 1, pos - 1) ~= "-" and not id:find("%-R%-") and not seen[id] then
        seen[id] = true
        cited = cited + 1
        if not isAssigned(id, files) then offenders[#offenders + 1] = id end
      end
    end
  end

  assertTrue(cited > 0,
    "the register cites no deviation id at all -- either the rows changed or DEVIATION_ID did")
  assertEqual(#offenders, 0,
    "cited by a register row and assigned by no bundle under docs/audits/: "
      .. table.concat(offenders, ", "))
end)

-- ── The US-English gate is the KIT's now ──────────────────────────────────────────────
--
-- It used to live here: a BRITISH list, an ALLOWED list, a walk over the addon's own files, and
-- the cases over them. All of it is gone, replaced by one line in tests/run.lua declaring
-- `{ name = "test_prose", dir = "tests/_kit/" }` (LibKa0s kit revision 24). localization-§5 says
-- wire the kit's gate or your own and NEVER both, because two gates over one rule is two copies
-- of a list each required to be carried whole -- and the collection proved the cost: seven repos
-- had written this by hand under three different filenames before the kit shipped one.
--
-- COVERAGE WENT UP ON THE SWAP. This file's version walked a glob of the addon's own source. The
-- kit's reads the tracked set out of git, so the TOC, the docs, the locale files and .luacheckrc
-- are held to the same rule, and its exclusions are a named list rather than whatever the glob
-- happened to miss. Anything this repo must NOT correct would go in an optional tests/prose_waivers.lua (none today),
-- per file and per word, with the reason beside it.

-- ── The smoke suite's non-English-client section ───────────────────────────────

-- WHAT IT PROVES, AND WHAT IT DOES NOT. That `docs/smoke-tests.md` still carries a section
-- addressed to a non-English client, that the section names the locale to run it on, and that it
-- says what a failure looks like rather than only what a pass does. It proves nothing whatever
-- about that section having been RUN -- a checklist is a checklist, and this repository has no
-- client. What it stops is the section quietly disappearing, or shrinking to a heading with a
-- sentence under it, in a repository whose every other doc gate is about structure too.
--
-- WHY IT IS WORTH A CASE. The base mock's globals are enUS, so a path that keys off a localized
-- string is green in this suite whether it is right or wrong: the test and the bug agree. Six of
-- the collection's nine addons had no locale step at all when `M5-08` was written, and the header
-- of this very file says "Run on a live Retail ... English client" -- an instruction that was, on
-- its own, the whole locale policy. A section nothing reads is a section that goes.
--
-- The pass/fail vocabulary is matched loosely on purpose. This suite's sections say "the finding"
-- where others say "Fail", and pinning one spelling would redden the tree for a rewording.
local LOCALE_HEADING = "[Nn]on%-English client"
local FAILURE_WORDS = { "the finding", "Fail", "failure", "Failure" }

test("docs/smoke-tests.md carries a non-English-client section", function()
  local body = readFile("docs/smoke-tests.md")

  local capture, level, section = false, nil, {}
  for line in (body .. "\n"):gmatch("([^\n]*)\n") do
    local hashes = line:match("^(#+)%s")
    if hashes and capture and #hashes <= level then break end
    if hashes and not capture and line:match(LOCALE_HEADING) then
      capture, level = true, #hashes
    end
    if capture then section[#section + 1] = line end
  end
  assertTrue(capture, "docs/smoke-tests.md has no heading naming a non-English client. The step is "
    .. "unconditional (M5-08): where the addon reads nothing localized the section still ships and "
    .. "says what it checked and why it came back empty")

  local text = table.concat(section, "\n")
  assertTrue(text:find("deDE", 1, true) or text:find("frFR", 1, true),
    "the non-English-client section names no client to run it on -- deDE and frFR are the two the "
    .. "collection's other locale steps use")

  local named = false
  for _, word in ipairs(FAILURE_WORDS) do
    if text:find(word, 1, true) then named = true break end
  end
  assertTrue(named, "the non-English-client section says what passing looks like and never what "
    .. "failing looks like. A step whose only outcome is 'it works' is unfalsifiable in a client "
    .. "the operator booted specially")

  assertTrue(#section >= 10, "the non-English-client section is " .. #section .. " lines -- a "
    .. "heading with a sentence under it records the gap as coverage, which is the failure M5-08 "
    .. "was filed for")
end)

test("DEPENDENCIES.md's runtime section carries its Large data row, and the kit's load gate is wired", function()
  -- documentation-§7 (v2.136.0) and performance-§14: a `Large data` row per large data dependency,
  -- or `Large data: none`; and the kit's `test_foreverdb_loads` suite declared in tests/run.lua.
  -- red under: the row dropped, or the suite line missing from the runner.
  local f = assert(io.open("DEPENDENCIES.md", "r"))
  local deps = f:read("*a")
  f:close()
  local runtime = deps:match("\n## Runtime %(in%-game%)(.-)\n## ")
  assertTrue(runtime ~= nil, "DEPENDENCIES.md has a `## Runtime (in-game)` section")
  assertTrue(runtime:find("Large data: none", 1, true) ~= nil,
    "the runtime section says `Large data: none` (the addon loads no large data)")
  local r = assert(io.open("tests/run.lua", "r"))
  local runner = r:read("*a")
  r:close()
  assertTrue(runner:find('{ name = "test_foreverdb_loads", dir = "tests/_kit/" }', 1, true) ~= nil,
    "tests/run.lua declares the kit's test_foreverdb_loads suite")
end)
