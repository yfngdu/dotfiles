---
name: maintaining-docs
description: Use when writing or editing a repo's docs (README, ARCHITECTURE.md, CLAUDE.md, docs/, docstrings, code comments, commit messages, PR descriptions or comments), when a code change alters behaviour, names, paths, flags or defaults that docs may describe, when turning measurements, notes or other sources into reference docs, before handing a repo to another team, or when asked to audit, scan or review a repo's docs for stale, wrong or inconsistent statements.
---

# Maintaining docs

## Overview

A doc is a list of claims. Each claim must be **true at HEAD, backed by a source you can point
to, in the one file that owns it, and written for the person who reads that file.**

A plausible wrong statement is worse than a missing one: nobody thinks to question it. So when
a claim can't be backed, cut it or turn it into a question. But wrong runs both ways: a doc
that hedges what was measured, or leaves out behaviour a reader will hit, misleads just as
much. Each claim should be exactly as strong as its evidence. Don't smooth a claim into something that
sounds right.

Two ways to use this skill:

- **While developing** (any change that touches code or docs): run *Change mode* before you
  commit.
- **Auditing a repo** ("scan the docs", "is this ready to hand over"): run *Scan mode*.

## The claim rules

| Rule | Means |
|---|---|
| **Stated, not derived** | Only figures the source states, written exactly as stated: "36.0%", not "~36%" or "about a third". No pooling two numbers into a range, and no new differences or totals. If the reader truly needs arithmetic, label it as arithmetic and show its inputs. |
| **Data is not advice** | Report what was measured. Don't turn it into rules the source doesn't make ("61 of 61 TIFFs were scanned" is not "TIFFs are always scanned"), and don't add how-to guidance ("vary around the median") unless a source or the user gave it. |
| **Right denominator** | "38% of PDF files" stays that. Never widen it to "of all files". |
| **Match strength both ways** | No stronger than the evidence: an inference gets "probably", "we think", or becomes a question, and is never stated as a measured fact. No weaker either: don't write "may retry" when the code always retries 3 times, "some invoices" when 22% was measured, or "accepts LETTER" when it also accepts A4. |
| **Nothing the reader will hit is missing** | A doc that describes a function, command or file covers what a reader would trip on: required env vars or setup, inputs it silently changes (clamps, defaults, drops), side effects, and how it fails. Each statement being true isn't enough if the omissions mislead. |
| **Newest source wins** | When sources disagree, use the newest one and name it ("Run B, 2025-11"). Keep the run label so a maintainer can re-measure. |
| **Unresolvable conflict is a question** | If you can't tell which source is right, don't pick one. Raise it with both sources linked. An older run disagreeing with a newer one is not a conflict: the newer one wins, and the old figure is just stale. |
| **Verified only** | Don't document what nobody has run: platforms CI doesn't cover, commands nobody executed, behaviour you didn't trace. |
| **Present tense, no history** | Say what the code does now. Keep the *why*. Drop dates, people's names, ticket IDs, internal codenames, "previously it…", and "changes from the last version" sections. What changed belongs in the commit or PR. |
| **Unknowns only where they matter** | Mention that something wasn't measured only when a reader would otherwise assume a value (for example, a rate given for one sender type). Don't add a "not measured" list to every section. |
| **Every pointer resolves** | Paths, links, anchors and section numbers point at things that exist in this repo. |
| **One home per fact** | A default value, flag list or figure lives in one place. Everywhere else links to it. Copies drift. |
| **Right file** | See the next table. |
| **No filler** | Cut sentences that say nothing ("No accounts needed") or repeat what CI already enforces. |

### What goes where

| File | Holds | Doesn't hold |
|---|---|---|
| README | what it is, install, the main usage path | internals, history |
| ARCHITECTURE.md | modules, data flow, contracts between parts | how-to steps, agent rules |
| CLAUDE.md / AGENTS.md | rules an agent must follow in this repo | descriptions already in ARCHITECTURE (link instead), one-off task instructions |
| docs/ | reference for a named audience | dev notes, run logs |
| docstring | the contract: inputs, outputs, raises | the history of the function |
| code comment | *why* the code is the way it is | what the next line does, who decided it, when |
| commit message | what changed and why, briefly | provenance, ticket chatter |
| PR description | what it does vs **main**, then concerns, worst first | a tour of every change, comparisons to earlier drafts |
| PR comment | a decision the reviewer may want to reverse, with a source link | inherited behaviour, internal notes, things the code already says |

**Sources of truth, in order:** the code and data at HEAD; the upstream repo at a pinned commit
on its main branch; the newest measurement or run notes. Plans, chat, unmerged branches and your
own earlier notes or drafts are **not** sources. Check claims against the source, not against
what you wrote last time.

## Change mode (while developing)

Run this before every commit that touches behaviour or docs.

1. **List the facts your change alters**: names, paths, flags, defaults, outputs, figures. For
   each one, `grep -rn` across the docs, comments, docstrings and config. Update the one home
   and fix or remove the copies. Don't add new copies (a default restated in three files is
   three future bugs).
2. **Trace the code before you describe it.** Before writing or changing a sentence about what
   code does, read the code path itself (not just the function name or docstring), or run it.
   Note what it accepts, what it silently changes, its side effects and how it fails. Then write
   the sentence at the strength the code supports.
3. **Re-check every claim in every line you edit.** Rewriting a line restates all of its
   claims, including the ones you didn't change. If one is false, unverified or weaker than
   the code, fix it or flag it.
4. **Touch only what the change needs.** Don't reword correct text, or merge, split or rename
   sections, or make "improvements" nobody asked for. If you spot an unrelated problem, list it
   in your report as a finding. Don't fix it silently.
5. **Write for the reader of that file**, in present tense, as before vs now when it's a
   behaviour change ("`--count` defaults to 25", not "changed the default from 10 to 25").
6. **Before you commit, read your own diff** as the reviewer would. Every doc line in it should
   be necessary, true and sourced. Revert edits that don't meet that bar.

Finish by reporting: what you updated, and the doc problems you saw but didn't fix (file:line,
one line each).

### Writing a doc from sources (notes, measurements, another repo)

1. **Build the ledger first.** List every fact you plan to use as
   `fact | source file:line | run/date | denominator`. Keep the facts exactly as the source
   words them.
2. **Write from the ledger only.** Each figure in the doc maps to a ledger row. If a sentence
   has no row, it's either an inference (label it), a question (ask it), or it goes.
3. **Keep it short.** Readers need the figures, which run each comes from, and the gaps they
   would trip on. Leave out confidence columns, changelogs and padding.
4. **Fact-check before you report it done. This step is required.** Re-open the source and read
   each claim in the finished doc against it, not against your ledger. For a long doc, dispatch
   the fact-checker in [reviewers.md](reviewers.md). In your report, say how many claims you
   checked and what changed.
5. **Offer the adversarial fact-check.** End your report with: "Want an adversarial
   fact-check? A fresh agent tries to disprove each claim." Run it if the user says yes, fix
   what it finds, and check again.

## Scan mode (auditing a repo)

**Scope:** claims made by docs, docstrings, comments and PR text. A code bug is in scope only
when a doc says otherwise. Note other code problems in one line at the end, at most.

1. **Inventory claims.** For each doc file, list its checkable claims: paths, commands, flags,
   defaults, figures, behaviour, platform support, links, "X is not done yet".
2. **Verify each claim against its source** and record a ledger row:
   `file:line | claim | source checked (file:line or command run) | verdict`. Verdicts:
   `true`, `false`, `stale` (was true, isn't now), `unsupported` (no source says it),
   `conflict` (sources disagree), `hygiene` (true but shouldn't be there: history, names,
   ticket IDs, internal links, filler, wrong file, duplicate).
3. **Size the work.** If there are about 10 doc files or fewer, do it in a single pass yourself.
   For more, dispatch the reviewers in [reviewers.md](reviewers.md) in parallel: fact-checkers
   split by file, plus one reader reviewer per audience.
4. **Report** in the format below, worst first. Edit nothing until the user picks which
   findings to fix.
5. **After fixing, re-verify on the final tree.** Fixes introduce new errors, and cleanup passes
   bring back old ones. Any edit after a clean check means checking again.
6. **Offer the adversarial fact-check** once the tree checks clean (see the report format). It
   attacks the claims you marked true, which is where plausible errors hide.

### Report format

```
## Doc scan: <repo> @ <short sha>

### Wrong (a reader would act on this and fail)
1. README.md:10: says `--out`; cli.py:8 defines `--output`.
   Fix: change the example to `--output`.

### Stale / unsupported
...
### Conflicts to resolve (needs you)
1. docs/profile.md:5: "about half have a cover page". Run A says 43.5%, Run B (newer) 36.0%.
   Fix: use Run B's 36.0% and label it, unless Run A is meant to be canon?

### Hygiene (true, but shouldn't ship)
...
### Not doc issues (FYI)
- <one line each, or omit>

Want me to fix 1–N? (Conflicts need your call first.)
Want an adversarial fact-check too? A fresh agent tries to disprove the claims I marked true.
```

Each finding gives the location, what the doc says, what the source says (with its location),
and the fix. If the doc is the side that's right and the code is wrong, say so.

**Findings are claims too.** "This command fails" or "this raises" needs the command run or the
code path traced. If you didn't verify it, say "not run", or describe only the mismatch you saw
(the doc says `--out`, the code defines `--output`).

## Common mistakes

| Mistake | Instead |
|---|---|
| Rounding, combining or re-basing figures to read better | Quote the stated figure, run and denominator |
| "~36%", "about 7.5 points apart", "roughly 38%" | The exact stated figure; no new arithmetic |
| "May retry", "some invoices", "roughly a third" when the code or data is exact | State it at the strength the evidence supports |
| Describing a function from its name or docstring | Trace the code path; include required setup, silent changes and failure modes |
| Turning a measurement into a rule or authoring advice | Report the measurement; advice only from a source or the user |
| A "changes from the previous version" section | Docs say what is true now; changes go in the commit or PR |
| Filling a gap between sources with a plausible guess | Ask, with both sources linked |
| Checking claims against your own notes or last draft | Check against the source at HEAD or a pinned commit |
| Restating a default or list "for convenience" in several files | One home, link to it elsewhere |
| Keeping an unverified claim because you only edited part of its line | Re-check every claim on lines you touch |
| Rewording correct text while you're in there | Leave it; minimal diff |
| Comments with "Per <name> (<date>)", ticket IDs, "previously" | State the reason in the present tense |
| Links to files, sections or repos the reader doesn't have | Remove the link, or bring the content over |
| PR text comparing against an earlier draft | Compare against main |
| Calling a scan done after fixing | Re-verify the final tree; fixes restart the check |
| Trusting a "true" verdict because the claim sounds right | Offer the adversarial fact-check; it must quote a source line for a claim to survive |
| Mixing code review into a doc scan | Docs claims only; code issues in one FYI line |
