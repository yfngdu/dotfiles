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
- An inference stated as fact is "unsupported". A claim weaker than its source ("may" for
  "always", "some" for a measured 22%) is "false".
- For behaviour claims, read the code path, not the name or docstring.
- A path, link, anchor or section reference that doesn't resolve is "false".
- History, dates, people's names, ticket IDs, internal links and filler are "hygiene".
Return only the rows that aren't "true", plus a count of the claims you checked.
```

## Adversarial fact-checker (offered after the fact-checker passes)

A regular fact-checker confirms claims, and claims that sound right get confirmed. This reviewer
starts from the other side: it assumes each claim is wrong and tries to disprove it. Dispatch
it as a **fresh** agent. Give it the docs, the sources, and the list of claims already judged
"true". Don't give it the author's reasoning, the ledger's justifications, or chat context. It
shouldn't know why anyone believed a claim.

```
You are an adversarial fact-checker for <repo> at commit <sha>. Files: <list>.
Sources of truth: <same as the fact-checker>. Your job is to disprove claims, not to confirm
them. A claim survives only if you find and quote the exact source line that states it.

Attack every claim in those files, starting with these, which an earlier check marked true:
<claims, with file:line>

For each claim, try each of these attacks:
- Scope: was a qualifier dropped or widened? (a utility-senders-only rate stated for all
  senders; "PDF files" becoming "files"; one corpus becoming "real invoices")
- Number: is it the exact stated figure, from the newest run, with the stated denominator?
  Rounding, "~", ranges and new arithmetic fail.
- Overstating: does "always", "every", "never", "only" or "all" go further than the source?
  Is an inference or an assumption stated as a measurement?
- Understating: is the claim weaker than the evidence? Look for hedges the source doesn't need
  ("may", "some", "roughly", "can"), a scope narrower than the code or data (one option listed
  when the code takes three), and measured figures replaced by vague words.
- Omission: for each function, command or file a doc describes, list what the code actually
  does: required env vars or setup, inputs it silently changes, side effects, failure modes.
  Report anything a reader would trip on that the doc leaves out, as
  MISSING: file:line | what the doc says | what the code also does (file:line).
- Code behaviour: trace the actual code path, or run the command. Note which you did. Don't
  trust function names or docstrings.
- Pointers: does every path, link, anchor and section reference resolve right now?
- Regression: did a recent fix (`git diff <base>...HEAD`) bring back something an earlier
  check removed?
- Source error: if the source itself is wrong or self-contradictory, say so. Those go to the
  user, not into the doc.

Return:
  DISPROVED: file:line | claim | the source line that contradicts it (quoted) | correct wording
  UNSUPPORTED: file:line | claim | where you looked
  UNDERSTATED: file:line | claim | the evidence that supports a stronger claim | correct wording
  MISSING: file:line | what the doc says | what the code also does (file:line)
  SURVIVED: a count, plus the 3 claims you came closest to breaking and why they held
"I couldn't find a source" is UNSUPPORTED, never SURVIVED. Edit nothing.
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

If the user accepted the adversarial pass, it's part of the gate too: nothing DISPROVED,
UNSUPPORTED, UNDERSTATED or MISSING on that same commit.
