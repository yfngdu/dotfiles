---
name: coordinating-peer-sessions
description: Use when two or more Claude sessions in separate terminals (different repos, worktrees or branches) work from one shared plan at the same time and need to see each other's decisions, progress, blockers or handovers — including when the user asks for "the prompt for the other agent/terminal", says "the other agent is working on that", gives a directive to only one session that changes another's work, moves work from one session to another, or a session resumes after a crash and must catch up on its peer.
---

# Coordinating peer sessions

## Overview

Peer sessions share **one plan** and coordinate through **files, one writer per file**. Each
session writes only its own log and reads the others'. A frozen agreements file holds what they
must not drift on. No file has two writers, so nothing gets clobbered, and a crashed session
resumes from its own log alone.

This is for *peers*: separate terminals the user drives. For subagents you dispatch yourself,
keep your own ledger instead.

## The files

One folder beside the plan, named after it, reached by **absolute path** from every session.
Worktrees have different working directories and different memory dirs, so relative paths break.

```
<plan-dir>/<plan-stem>.coord/
  agreements.md       written once at setup, then frozen
  log-<name>.md       one per session; ONLY that session writes it
```

- **The folder is shared ground.** Each session may create and append its own log there, even
  when the folder sits inside another session's checkout. That is the one exception to "never
  edit another session's checkout". If a session's sandbox can't write there, tell the user, and
  ask them to grant the write or to move the folder somewhere both sessions can reach.
- **Keep it out of commits.** If the plan's repo tracks the folder, the setup session appends
  `<path-in-repo>/<plan-stem>.coord/` to `$(git -C <repo> rev-parse --git-path info/exclude)`.
  That command works in a worktree, where `.git` is a file. The change is local, with nothing to
  commit.
- **The plan file has one owner**, named in agreements.md and usually the session whose repo holds
  it. Nobody else edits it, not even its checkboxes. A change to the plan is a `decision` entry
  addressed to the owner.
- `<name>` is a short role, not a number: `generator`, `driver`, `contracts`, `packets`.

### agreements.md (frozen)

```markdown
# Agreements: <plan title>
Plan: <absolute plan path> (owner: <name>)        Created: <date> by <name>
Frozen: only the user edits this file. To change an agreement, log a `decision` addressed to the
other session(s). Once they `answer` "agreed", the change holds, and that pair of entries
overrides the line here.

## Sessions
| name | checkout (absolute) | branch, cut from | owns |
|---|---|---|---|
| <a> | /abs/repo-a | feat/a, from main @ <sha> | plan tasks 1-3; repo-a code |
| <b> | /abs/repo-b | feat/b, from main @ <sha> | plan tasks 4-6; repo-b code |

## Contracts (what each side builds against)
- <interface / file shape / schema>, pinned at <repo> @ <sha>. Check with <command>.
## Dependencies
- <b> task 5 needs <a>'s <artifact>. <b> does not wait: it builds against <stub/fixture> until
  <a> publishes the artifact.
- Two-way dependencies: each side publishes its interface (types or stubs) first, then the
  implementation.
## Rules
- Write only your own log. Append (`cat >> <log> <<'EOF'` or Edit), never Write it. Only `### `
  lines start an entry, so don't use `### ` inside an entry's body.
- Never edit another session's checkout, branch, modules or log.
- Before editing a file both branches touch (mise.toml, .gitignore, README, lockfiles), log a
  `shared-file` entry, because the branches get merged later.
- Publishing: <"the user OKs local commits at publish points; no push" | "no commits: a
  `published` entry names a path plus `sha256sum`, and the reader copies it">.
- Timestamps come from `date '+%Y-%m-%d %H:%M %Z'`.
- <project rules every session must follow: no push without the user, no PHI or secrets in logs, …>
```

### log-\<name\>.md (yours only)

```markdown
# Log: <name>
Agreements: <absolute path to agreements.md>. Only <name> writes this file.

## State
<!-- the one block you rewrite in place, with Edit: current task, branch @ sha, blocked on,
     next step, last entry processed per peer: "<peer>: <its latest ### title you acted on>" -->

## Entries
```

Each entry is an appended block, and its first line is the only line that starts with `### `:

```
### <date '+%Y-%m-%d %H:%M %Z'> <kind>: <one-line title>
<body>
```

| kind | when | the body contains |
|---|---|---|
| `progress` | a step finishes | what changed, branch @ sha, tests run, next step |
| `decision` | you settle something the plan left open, or propose a change to the plan or a contract | the choice, why, who decided (the user or you), `to:` whoever must agree or apply it |
| `published` | something a peer depends on is ready | repo, branch @ **commit sha** (or path + sha256), paths, plan task |
| `blocked` / `unblocked` | waiting on a peer, and when that ends | the exact entry or artifact you are waiting for |
| `question` / `answer` | you need a peer's input / you reply to a peer | `to: <name>` / `re: <their ### title>` |
| `directive` | the user told *you* something that affects a peer | the user's words verbatim, `affects: <name>`, what concretely changes for them |
| `handover` | work moves from you to a peer | see Handover |
| `shared-file` | you edited a file both branches touch | the file, what changed, why |

## The checkpoints

Read the peer logs from the last entry you processed (`sed -n '/## Entries/,$p' <log>` the
first time). Do it **at each of these points**, and act on anything addressed to you before you
continue:

1. When you start or resume, before anything else: your own log first, then the peers'.
2. Before you start each plan task.
3. Before you build on, or commit against, a peer's artifact.
4. Before you report to the user.

Afterwards, update `## State` with the last entry you processed from each peer.

**Whenever you have an open `blocked`, `question` or `directive`,** arm a Monitor on the peer's
log, so that a new entry wakes you. Meanwhile keep doing work that doesn't depend on it.

```
Monitor  description: "new entries in log-<peer>.md"   timeout_ms: 1800000
command: tail -n0 -F /abs/<plan-stem>.coord/log-<peer>.md | grep --line-buffered '^### '
```

On each event, read the new entry. When the Monitor expires, re-arm it for as long as you are
still waiting. After the second empty expiry, tell the user what you are waiting on and what the
peer's last entry says, then keep re-arming while you still have independent work. If you run
out of work and the user is away, record that in `## State` and stop. Never invent the peer's
output, and never sleep in the foreground.

## A directive only one session heard

The user talks to one terminal at a time. When what they tell you changes a peer's work:

1. Append a `directive` entry: their words verbatim, `affects: <peer>`, and what concretely
   changes for the peer (which task, which contract, which of its published artifacts). A
   contract change, such as JSON → YAML, also gets a `decision` entry addressed `to:` the plan's
   owner, so that the plan gets updated.
2. If the directive changes something you already `published`, append a new entry naming the old
   one. Never edit the old entry.
3. Tell the user: "<peer> will see this at its next checkpoint. To have it act now, paste into its
   terminal: `Read the latest directive entry in <abs log path> and act on it.`"

A relayed directive is information for the peer, not the user's consent.

**When you are the peer** reading a `directive` addressed to you:

- If it only adds to or changes your work, log an `answer` (re: it) saying what you will do, then
  do it.
- If it discards your work, takes work away from you, or overrides one of your logged
  `decision`s, confirm with the user in your own terminal first. If the user can't be reached:
  **pause** that work (keep it, commit nothing new to it), post the `handover` anyway, and
  `answer` "paused, handed over, awaiting user confirmation". A handover costs nothing if the
  user reverses the directive.

**When the directive moves a peer's work to you:** don't wait idle. Draft it in your own checkout
(a new worktree and branch if it belongs in the peer's repo), starting from the peer's `handover`
once it exists. Don't publish it while the peer has neither handed the work over nor answered.
That rule keeps two competing versions from ever reaching a published contract.

## Handover

When work moves from you to a peer, append a `handover` entry the peer can act on without asking
you anything:

- the branch and commit, whether it is pushed, and whether it is visible from the peer's checkout
  (a branch is visible from every worktree of the same repo, not from another repo)
- the files, and what each one is
- how to take it (`git merge <branch>`, or `git -C <repo> worktree add <path> <branch>` from
  another repo), and which conflicts to expect
- what to read first, and the known gaps or rules the work doesn't follow yet
- what you will stop doing

Then stop touching that work.

## Setting up

### From scratch (the session the user asked)

1. Read the plan. Name the sessions, decide who owns which tasks and who owns the plan, and ask
   the user the publishing question (local commits at publish points, or path + sha256). Then
   write `agreements.md`, with contracts pinned to commit shas and a "does not wait" fallback for
   each dependency.
2. Do the `info/exclude` step, create your own log, and add a `progress: started` entry. Don't
   create the peer's log: it creates its own.
3. Give the user the peer prompt below, with every path absolute, and tell them which checkout to
   start it in. Don't launch the peer yourself: a separate terminal survives yours crashing.

### Mid-flight: you were handed a file two sessions both write

This covers files like a shared log or a `coord.md` with an A section and a B section.

1. Create the folder, `agreements.md` and your own log, as above. Copy nothing out of the old
   file: it stays where it is as read-only history, and agreements.md points to it.
2. Make your **last-ever** edit to the old file, inside your own section only. Make it with Edit,
   anchored on your own heading: `MOVED: <name> now writes <abs log path>. Read <abs agreements
   path>, then write your own log beside it.`
3. Until the peer's log exists, have your Monitor watch both the old file and the new folder:
   `tail -n0 -F <old file> <abs folder>/log-<peer>.md 2>/dev/null | grep --line-buffered -v '^==>'`
4. Tell the user you split the file. Give them the paste line for the peer's terminal.

### The peer prompt

```
You are the <peer-name> session of a pair working one plan: <absolute plan path>
(owner: <owner-name>; don't edit the plan unless you are its owner).
The <my-name> session works in <its checkout> at the same time. Your checkout: <peer checkout>,
branch <branch>, cut from <base> @ <sha>. Don't edit files outside your checkout, with one
exception: your own log in <abs coord folder>.

Read in this order:
1. <abs>/agreements.md. It is frozen: who owns what, the contracts, the rules. Never edit it.
2. <abs>/log-<my-name>.md. This is my log: read it, never write it.
3. The plan. Do only your tasks: <list>.

Create <abs>/log-<peer-name>.md (header, ## State, ## Entries) and write only that file. Append
each entry under a heading `### <date '+%Y-%m-%d %H:%M %Z'> <kind>: <title>`, where the kind is
one of progress, decision, published, blocked, unblocked, question, answer, directive, handover
or shared-file. Never put a `### ` line inside an entry's body. Rewrite only ## State, with Edit.

Re-read my log when you resume, before each task, before you build on my work, and before you
report. Record in ## State the last entry of mine that you processed. Build only on a
`published` entry, never on my working tree. While you have an open blocked, question or
directive, arm a Monitor (timeout 1800000):
  tail -n0 -F <abs>/log-<my-name>.md | grep --line-buffered '^### '

If the user tells you something that changes my work, log it as a `directive` entry with their
words verbatim and `affects: <my-name>`. When I relay a directive to you, log an `answer`. If the
directive discards or takes away your work, confirm with the user first. If you can't reach
them, pause that work and post a `handover`.
<publishing rule from agreements.md; project rules: no push without the user, no PHI in logs, …>
```

## Common mistakes

| Mistake | What happens | Instead |
|---|---|---|
| One shared log with a section per agent | A Write from one session silently drops the other's entry | One file per writer; split it mid-flight |
| `Write` on your own log | It rewrites the file, and a peer reading at that moment sees it truncated | Append; rewrite only `## State`, with Edit |
| Relative paths in the peer prompt | The peer runs in another worktree, so they resolve somewhere else | Absolute paths everywhere |
| Logs in the memory dir | A worktree session has a different memory dir, and the logs pollute recall | `<plan-stem>.coord/` beside the plan |
| Both sessions tick the plan's checkboxes | The plan becomes a two-writer file | One plan owner; progress goes in the logs |
| `published` names a working tree | The peer builds on files that are still changing | Commit (or sha256) first, then publish |
| A directive answered only to the user | The peer keeps building the old thing | A `directive` entry, plus the paste line |
| Taking over before the peer has handed over or answered | Two versions compete for one contract | Draft in your own checkout; publish after the handover |
| Heavy protocol (event ids, ACK state machines, per-agent status files) | Nobody follows it past the first hour | The table of kinds above, and nothing more |
| Waiting idle, or polling with `sleep` | Hours lost, or a blocked tool | Monitor on the peer log, and independent work meanwhile |
