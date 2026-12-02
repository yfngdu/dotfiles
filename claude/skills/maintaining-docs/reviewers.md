# Reviewer prompts for maintaining-docs

Dispatch these as parallel subagents in Scan mode on larger repos, or after writing a doc from
sources. Fill in the `<...>` parts. Each reviewer reports findings and **edits nothing**.

Give every reviewer the repo path and the commit (`git rev-parse --short HEAD`) so they all
check the same tree.

## Fact-checker (one per group of doc files)

```
You are fact-checking docs in <repo> at commit <sha>. Files: <list>.
Sources of truth: the code and data in this repo at that commit<, plus <upstream repo> at
<pinned sha> on its main branch>. Plans, chat, unmerged branches and earlier drafts are not
sources.

For every checkable claim in those files (paths, commands, flags, defaults, figures, behaviour,
platform support, links, "not done yet" items), read the source and record one row:
  file:line | claim (quoted) | source checked (file:line or command run) | verdict
Verdicts: true, false, stale, unsupported, conflict, hygiene.
- A figure must match its source exactly: same number, same denominator, newest run. Rounding,
  ranges and new arithmetic are "unsupported".
- An inference stated as fact is "unsupported".
- A path, link, anchor or section reference that doesn't resolve is "false".
- History, dates, people's names, ticket IDs, internal links and filler are "hygiene".
Return only the rows that aren't "true", plus a count of the claims you checked.
```

## Reader reviewer (one per audience)

```
You are <audience: e.g. a new engineer setting this repo up / an engineer authoring new test
data / a maintainer debugging a failure / an agent working in this repo per CLAUDE.md>.
Read <repo>'s docs at commit <sha> as that person.
1. List the questions you'd come to these docs with, and where each one is answered (or "not
   answered").
2. Flag anything ambiguous enough that you'd likely do the wrong thing, and say what you'd do.
3. Flag anything in the wrong file for its reader (see the "What goes where" table in
   SKILL.md), duplicated across files, or not needed by you.
Don't check facts against code; another reviewer does that. Report findings only.
```

## Trim pass (after fixes, before commit)

```
Diff: `git diff <base>...HEAD` in <repo>. For every changed doc or comment line, keep it only
if it fixes a wrong claim, adds something a reader needs, or is required by the code change.
List every other change (rewording correct text, restyling, new duplicates, extra caveats) as
"revert" with file:line. Don't revert anything yourself.
```

## Gate

A doc change is done when the fact-checker returns no rows that aren't "true" **and** the
reader reviewers raise nothing blocking, both on the same commit. Any edit after that means
running both again.
