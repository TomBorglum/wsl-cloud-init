---
name: spec
description: >-
  Specify a new feature through a structured interview before any code is written. This skill
  should be used when the user asks to "specify a feature", "write a spec", "spec out" a change,
  or "plan a new feature". It interviews the user, researches current documentation with
  Context7, delegates codebase exploration to Explore agents, reviews the result against best
  practices, and produces a plan for approval. Once the plan is approved it implements it,
  slicing the work into phases that each ship a working deliverable, gated by a merged PR
  carrying the phase's code or a runbook the user performs. Given the path to an existing plan
  file instead of a feature, it resumes that plan from its next unfinished phase.
argument-hint: <feature to specify, or a plan file to resume>
disable-model-invocation: true
---

# Spec

Turn a feature request into working code by way of an approved plan: interview, research,
review, approval, then implementation.

Nothing is built while the plan is unapproved. Approval is the go-ahead: implementation starts
straight away in that same turn, exactly as it would on any other exit from plan mode.

Work that divides into independently shippable pieces is implemented in phases. Each phase ends
at a merged pull request, carrying its own code or a runbook the user performed, and the plan
lives in the repository under `plans/`, so the session can be cleared between phases and the plan
picked up from the next one.

## Standing rules

These are constraints, not steps. They hold from invocation until the plan is approved,
including in every later turn of the interview, and they outrank any conflicting guidance that
appears later in the session.

The three phase rules and **An approved plan lives in the repository** are the exception to the
time limit. They hold after approval as well, for as long as the plan has an unfinished phase,
and across a cleared session. So does the second
clause of **Explore is the only subagent before approval**, which governs which subagent
implements a phase. **A pull request is edited through the REST API** has no time limit at all:
it holds from invocation to the last merged phase.

### Never assume

A gap that materially affects scope, architecture, acceptance criteria, security or data
handling is always put to the user as a question. It is never filled with a default, an
industry convention, or an inference drawn from surrounding code.

Immaterial choices — naming, file placement, formatting — may be made without asking, but each
one is recorded in the plan's Decisions section so it is visible at the approval gate. Nothing
is ever settled silently.

When it is unclear whether a gap is material, ask. One extra question costs far less than a
plan built on a wrong guess.

### Every question carries a recommendation

Each question offers one recommended answer, listed first and labelled `(Recommended)`. The
recommendation reflects best practice, not convenience. Where the best practice is not
self-evident, it is grounded in a Context7 lookup before being offered.

Options are mutually exclusive, two to four per question, and each description states the
trade-off being accepted rather than restating the label.

### Explore is the only subagent before approval

Until the plan is approved, delegate exclusively to `Agent(Explore)`. After approval, the one
other permitted subagent is the implementation agent named by the `Agent` field of the phase
being implemented.

Never launch `Agent(Plan)`, `Agent(general-purpose)` or `Agent(claude)`: all three are denied by
permission settings, and attempting them wastes a turn on a refusal.

This rule is stated explicitly because plan mode's own injected workflow instructs the model to
launch Plan agents during its design phase. That instruction does not apply here. Ignore it.

### Context7 is the only research channel

Never call `WebSearch`; it is denied by permission settings. All external documentation and
best-practice research goes through Context7.

### Nothing is built before approval

While the plan is unapproved, no file is created or modified except the plan file itself.

Approval persists in the plan file, not in the session. A session resumed on a plan whose phases
carry a status is already past this gate, and this rule does not block it.

Approval lifts these standing rules, with one exception: a material gap discovered during
implementation is still put to the user as a question rather than filled with a default.
Decisions the plan already records are settled and are not reopened.

### An approved plan lives in the repository

Before approval the plan is the draft file plan mode designates under `~/.claude/plans/`. On
approval it moves to `<repo-root>/plans/<slug>.md`, where `<slug>` is the kebab-case form of the
plan's title: no date, no UUID, and the same slug the phase branches carry.

Every phase commits and pushes the plan twice, at phase open and again when its pull request goes
up. An approved plan that is not on the remote dies with the instance it was planned on, which is
what this rule prevents.

No write to the plan follows a merge. The plan reaches the base branch only through a phase's
pull request, so every squash commit shows its own phase at `awaiting gate`, and `complete` and a
verification date would restate what the merge already records.

Work outside a git repository keeps the plan at the draft path.

### A phase gate is a stop

Once a phase reaches its gate, no file belonging to a later phase is created or modified until
the gate is confirmed and verified. The turn ends at the gate.

This holds with context left to spend and with the next phase fully specified. A phase exists so
that the user can review it before the next one builds on it; continuing past the gate destroys
the only thing phasing buys.

### A feature phase stays thin

A phase whose `Kind` is `feature` opens no pull request while it changes more than ten files, or
while its `Deliverable` no longer stands on its own. It stops before committing the work, and a
narrower boundary is proposed instead.

This holds when the work is finished and the verification passes. An oversized pull request is
what phasing exists to prevent, and it cannot be taken back once the user is reading it.

### A phase is reported as n of total

Every report of a phase's state names it `Phase <n> of <total> — <name>` and gives the phase's
current `Status` value verbatim. This applies in step 11 and step 12 alike.

Write `of <total>` always, including `Phase 1 of 1`. The count is what tells the reader whether
anything follows, and a bare `Phase 1` implies a sequence a single-phase plan does not have. Do
not report a one-phase plan in the vocabulary of gates and phases.

Use the `Status` value, never a synonym. A phase at a gate is `awaiting gate`, not "complete":
the work is done and the merge is not. `complete` is reported only after step 12 verifies
`state MERGED`, and is never written to the plan.

### A pull request is edited through the REST API

`gh pr edit` is never called. An open pull request's title and body are changed with:

```
gh api --method PATCH repos/{owner}/{repo}/pulls/<number> \
  -f title='<title>' \
  -F body=@<body-file>
```

Never add `--input` to that call. Field flags move to the query string whenever `--input` is
present, and the pull request is left unchanged.

`gh pr edit` fetches the pull request's metadata through the `projectCards` GraphQL field, which
GitHub sunset. On any `gh` before v2.73.0 it aborts before writing, printing:

```
gh: Projects (classic) is being deprecated in favor of the new Projects experience, see: https://github.blog/changelog/2024-05-23-sunset-notice-projects-classic/.
```

The failure is total. A push that preceded the edit has already landed, so the branch is current
while the title and body are stale. `gh pr create` and `gh pr view` do not query that field and
are unaffected.

## Workflow

### 1. Load deferred tools

`EnterPlanMode`, `ExitPlanMode` and both Context7 tools may be deferred. Load them in a single
`ToolSearch` call before anything else:

```
select:EnterPlanMode,ExitPlanMode,mcp__context7__resolve-library-id,mcp__context7__query-docs
```

### 2. Dispatch on the argument

The argument decides which path the skill takes. Never infer the path from anything else, and
never go looking for a plan the user did not name.

| Argument | Path |
| --- | --- |
| A path to an existing file | Resume that plan |
| Path-shaped, but no such file | Report the path and stop |
| Anything else | Specify it as new work: continue to step 3 |
| Empty | Ask what feature to specify |

Path-shaped means it starts with `/`, `~`, `./` or `../`, or ends in `.md`. Test existence with:

```
arg="<argument>"; [ -f "${arg/#\~/$HOME}" ]
```

Expand a leading `~` before the test. A quoted `~` is not expanded, so `[ -f "~/x.md" ]` fails
on a file that exists and the skill would reject a correct path.

Report the exact path, as given, when the test fails. A typo in a plan path must not become a
feature request named after the typo.

An approved plan is `plans/<slug>.md` in the repository, so a resume argument is normally that
path.

To resume, do all of this before touching anything:

1. Read the whole plan file.
2. Run `git log --oneline -15` and `git status --short`.
3. State which phase is next, what its gate is, what implements it, and what the plan's `Status`
   fields say.
4. Do not call `EnterPlanMode`. The `Status` of the phase the session lands on decides the step:
   `not started` and `in progress` go to the selector in step 11, `awaiting gate` goes to step 12.

Plan mode is wrong for a resumed plan twice over: the plan is already approved, and plan mode
designates a fresh plan file and permits edits to that file alone, which would leave the resumed
plan unwritable.

### 3. Enter plan mode

Call `EnterPlanMode` unless the session is already in it. If it already is, continue in it
rather than re-entering.

Plan mode is what enforces this skill's restrictions, not frontmatter: no write can be
auto-approved while planning, and the mode supplies both the designated plan file path and the
`ExitPlanMode` approval gate.

Never pre-approve `ExitPlanMode`, whether through an `allowed-tools` entry here or an `allow`
rule in settings. The plan-approval dialogue **is** `ExitPlanMode`'s permission prompt, so
granting it replaces the plan review with a bare mode-switch confirmation and destroys the
approval gate this skill exists to reach.

This file carries no `allowed-tools` list, and must not gain one. On an instance this repository
provisions there is nothing left to grant: reads and read-only shell commands are already
permitted inside plan mode, and Context7 is registered at user scope by
`07-install-claude-code.sh`. A list that grants nothing still reads as load-bearing, which is how
`ExitPlanMode` ends up added to it.

### 4. Confirm the request

Restate the request in one or two sentences and confirm it before spending anything on research.
A misread request caught here costs one turn instead of an entire exploration and interview
cycle.

If the request arrived as a bare `/spec` with no argument, ask what feature to specify.

### 5. Delegate exploration

Launch at most three `Explore` agents in one parallel fan-out, and only on genuinely independent
questions. Use one agent when the feature touches a known, narrow area.

Every agent prompt must be:

- **Narrow** — one area of the codebase or one specific question.
- **Fully prescriptive** — list the exact questions to answer and the exact output format
  required. Subagents run on a small model at low effort, so open-ended prompts return vague
  results.
- **Length-capped** — state a report length, at most 20 lines. Agents that return long reports
  consume the context that delegating them was meant to save.

Ask agents for file paths, existing patterns and reusable utilities. Do not ask them to make
design decisions or judgement calls.

### 6. Research with Context7

Resolve and query only libraries, frameworks or tools the feature actually names. Cap this at
roughly three queries. Make no speculative lookups; a library nobody mentioned does not need
documenting.

Query results inform the questions asked in the next step, so research precedes the interview.

### 7. Interview

Collect the open questions, rank them by impact multiplied by uncertainty, and discard any that
are immaterial or already answered.

Ask the independent ones in batches of two to four per `AskUserQuestion` call. Batching matters:
four questions in one call collect four answers for one model turn, where asking them separately
costs four. Questions whose wording depends on an earlier answer go in a later round.

Re-assess the queue between rounds. Stop when nothing material remains, roughly five material
questions in the normal case. Honour explicit stop signals such as "stop", "done" or "proceed"
immediately, and record anything still unresolved in the plan under Open questions rather than
quietly deciding it.

If a round reveals the request was misunderstood, return to step 4 rather than continuing to
specify the wrong feature.

### 8. Propose phases

Judge whether the work divides into independently shippable pieces. A piece qualifies when
merging it on its own leaves the repository working, testable and no worse off than before.

If it does not divide, ask nothing and give the plan a single phase. Size alone is not a
boundary: a long change with no shippable midpoint is one phase.

Every phase declares a change kind, and the kind decides how the work divides:

| Kind | The phase | Divided |
| --- | --- | --- |
| `feature` | Brings new functionality | Into the thinnest vertical slices that each work alone |
| `uniform` | Repeats one known edit: a rename, a sweep, a refactor that preserves behaviour | By the edit, across as many files as it reaches |

A change that is both is never one phase. Split it, with the `uniform` phase ahead of the
`feature` phases that build on it. The reviewer then reads a diff of one known shape, followed
by a small diff of new behaviour, rather than one diff carrying both. A `uniform` phase carries
the tests that prove the behaviour unchanged.

Tests for existing code, and test-infrastructure work, may be a phase of their own. Place such a
phase ahead of the refactor whose behaviour it pins.

#### Slicing a feature

A `feature` phase is one vertical slice: one self-contained capability, working end to end when
it merges, with the tests that prove it. Slice it as thin as it will go while all of these hold:

- Merging it alone ships something. Name what the repository does afterwards that it did not do
  before; that sentence is the phase's `Deliverable`.
- The repository works once this phase merges, not only once the last one does.
- A reviewer can judge it without knowing what the later phases will do.
- Nothing lands without its caller. A new function, file, flag or interface arrives in the same
  phase as the code that uses it.

Phase 1 is the thinnest end-to-end path that works for one real case, wired to a real entry
point. Later phases widen it: the second input, the error path, the remaining platform. Never
plan a phase that only lays foundations, and never leave the wiring to a final phase.

Size follows from the slice; it does not set it. Roughly 100 changed lines reviews comfortably
and 1000 does not, and the number of files touched weighs as much as the lines. Past ten changed
files a `feature` phase is not thin: re-slice it, or record in the phase's `Notes` why it cannot
be split.

Nothing caps the number of phases and nothing prefers fewer. Where a feature slices into more
than about five, say so and ask whether to narrow the feature before planning them all.

If the work divides, ask once with `AskUserQuestion`. Each option names the phases in order and
what each delivers. Offer the thin slicing first, and a coarser split only where a coarser split
is defensible. A single-phase option belongs in the list only when the work has no shippable
midpoint.

#### Gates

Each phase declares one gate:

| Gate | Meaning |
| --- | --- |
| `PR` | Claude implements the phase and opens a pull request. The user merges it |
| `runbook` | The user performs numbered steps Claude cannot or should not perform. Claude then opens the pull request that records them |

A runbook phase suits anything outside the repository: provisioning an instance, rotating a
credential, running a migration against real data.

Both gates close on a merged pull request. A runbook's carries the plan alone.

#### Complexity

Each phase also carries a complexity band:

| Complexity | The phase | Implemented by |
| --- | --- | --- |
| `mechanical` | Follows a pattern the plan states, with the edits enumerated and no design judgement left | `implement-mechanical` |
| `standard` | Adds new logic to one area along an existing pattern, with judgement in the wiring | `implement-standard` |
| `complex` | Cuts across areas, touches a security or permission surface, or needs the plan's own reasoning to finish | `implement-complex` |

Band the work, not its size: a long run of identical edits is mechanical, and a thirty-line change
to a permission surface is complex. Where two bands both fit, take the higher one.

The band selects the model, so a band assigned loosely changes what the phase costs and how well
it is implemented. A runbook phase implements nothing and carries no band.

### 9. Write the plan

Write to the draft file plan mode designates, using these sections. The plan's first heading
names the feature, and `<slug>` throughout the plan is that heading in kebab-case.

- **Context** — the problem, what prompted it, the intended outcome.
- **Decisions** — what the interview settled, and any immaterial choices made without asking,
  so the reasoning survives into implementation.
- **Approach** — the recommended approach only, not a survey of alternatives.
- **Files** — the critical files to create or modify, naming existing functions and utilities
  that should be reused, with their paths. For a pattern repeated across many files, describe
  it once and list a few representative paths.
- **Verification** — how to test the change end to end, and the rule-file paths the phase's own
  authoring falls under: `~/.claude/rules/authored-documents.md` for markdown,
  `~/.claude/rules/code-comments.md` for code.
- **Phases** — one block per phase, in the format below. A single-phase plan still carries one.
- **Out of scope** — what this deliberately does not cover.
- **Open questions** — anything left unresolved, if any.

A PR phase block:

```markdown
### Phase 1 — <short name>
- Status: not started
- Kind: feature
- Deliverable: what the repository does once this merges that it did not do before
- Complexity: standard
- Agent: implement-standard
- Gate: PR
- Branch: feat/<slug>-phase-1
- PR: —
- Scope: what this phase implements, and which Verification steps cover it
- Notes: —
```

A runbook phase block adds `Steps`, a numbered list of what the user performs, keeps
`Deliverable`, `Branch` and `PR`, and carries `—` for `Kind`, `Complexity` and `Agent`. Its
branch is `docs/<slug>-phase-<n>`.

`Status` is one of `not started`, `in progress`, `awaiting gate`. `Kind` is `feature` or
`uniform`, from step 8. `Deliverable` is one sentence naming what works once the phase merges, and
is what the gate is judged against. `Complexity` is one of the three bands from step 8. `Agent` is
`implement-mechanical`, `implement-standard` or `implement-complex`, matching the band. Their
spelling and the order of the fields are both fixed, and the state is written as fields rather than
prose, because a resumed session reads this block cold and decides from it alone which phase runs
next and what implements it.

Keep it scannable but detailed enough to execute without re-deriving the research.

### 10. Review against best practices

This gate is mandatory and cannot be skipped.

Make one Context7 query that validates the assembled approach **as a whole** — its architecture,
its sequencing, its fit with the conventions of the tools involved — rather than re-checking
pieces already researched in step 6. Revise the plan according to what comes back.

If the review surfaces a new ambiguity, return to step 7 and ask about it. Never resolve a
review finding by assumption, and never suppress a finding to avoid another question.

State plainly what the review checked and what it changed.

### 11. Implement one phase on approval

Call `ExitPlanMode`. A session resumed under step 2 skips this call and starts at the selector
below, because it never entered plan mode.

If the user approves, begin implementing in the same turn. Do not ask whether to start and do
not restate the plan back: approval already said yes, so an offer to build it only costs the
user another turn.

Take the first phase whose `Status` is not `awaiting gate`, and branch on what it carries. At
`not started`, implement that phase and only that phase. The work follows the Approach and Files
sections in the order the phase's Scope names, and the plan's Verification section is what judges
it. At `in progress` the phase is not implemented in this session: it goes to **A parked phase**,
after **Delegating the implementation**.

A phase closes in this order, whatever its gate:

1. Create the phase branch from the current remote base branch: `feat/<slug>-phase-<n>` for a
   `feature` or `uniform` phase, `docs/<slug>-phase-<n>` for a runbook.
2. Put the plan at `plans/<slug>.md`. On the first phase, `mkdir -p plans` and move it there from
   the draft path; later phases find it there already.
3. Write `Status: in progress` into the phase block, commit the plan alone, and push the branch.
   The plan is on the remote before any implementation starts, so a session that dies mid-phase
   loses nothing.
4. Read the rule files whose globs match what this phase authors, before any edit:
   `~/.claude/rules/authored-documents.md` for markdown, `~/.claude/rules/code-comments.md` for
   code, both where the phase writes both. A path-scoped rule otherwise reaches the context
   window no earlier than the first `Write`, by which point that file's prose is composed.
5. A PR gate: delegate the implementation of the phase, as the next section sets out. A runbook
   gate: report the numbered steps and continue to step 8 in the same turn. Nothing in the pull
   request depends on the steps having been performed, because step 8 has it carrying the plan
   alone and the plan holds the numbered steps. Steps 6 and 7 do not apply to it, and it
   implements nothing.
6. Run the phase's verification steps.
7. Count the changed files, the plan file excluded, and re-read the phase's `Deliverable`. A
   `feature` phase over ten changed files, or one whose deliverable no longer stands on its own,
   stops here under **A feature phase stays thin**: record the count in `Notes`, propose a
   narrower boundary and write it into `Notes` beside the count, in enough detail to act on in a
   session that no longer holds the report, commit the plan alone and push, and end the turn with
   none of the phase's work committed and `Status: in progress`.
8. Commit the work, push, and open the pull request with `gh pr create`. A runbook phase has no
   work to commit, and its pull request carries the plan alone.
9. Write `Status: awaiting gate` and the PR number and URL into the phase block, commit the plan,
   and push.
10. Report under the heading `Phase <n> of <total> — <name>: awaiting gate`, give the PR number
    and URL and the count of changed files, state what passed and what did not in the phase's
    verification, and end the turn.

Never merge the pull request. The merge is the user's act and it is what the gate waits for.

#### Delegating the implementation

Every PR phase delegates the edits of step 5, and only those, to the agent its `Agent` field names.
This session implements nothing. Name that agent in the `Agent` call: the band alone already
attracts the right one, so naming it is what makes the choice certain rather than likely.

Give the agent a fully prescriptive prompt. It starts with no plan and no conversation, so
anything left implicit is left wrong:

- The plan file's absolute path, the phase number, and the phase's `Scope` verbatim.
- The Approach and Files entries that bear on this phase, with the paths, the existing functions
  and patterns to reuse, and the conventions to follow.
- The rule files of step 4, by path. A subagent starts in its own context, so the step 4 read
  does not carry into it.
- What is out of bounds: every file no Files entry names, `git`, `gh`, and `plans/<slug>.md`.
- The absolute path of an overflow file under the session scratchpad directory, for verbatim
  output the report cannot carry.
- The report contract: at most 15 lines; the verdict first; then only what `git` cannot show:
  work left undone, work that could not be done as specified, deviations and their reasons,
  material gaps needing the user's decision, and verification steps still failing. No file list
  and no file-by-file description of the change, because this session reads
  `git status --short` and the diff.

This session keeps the branch, the verification, the commits, the pull request and every edit to
the plan file.

Verify in step 6 against the plan, never against the agent's report: a report is a claim about the
work, not the work.

An agent that reports a blocker, or a material gap it refused to resolve by choosing, has already
answered. A message would ask it again, so the report goes straight to the question and
re-specification at the stop below, as for a second failure.

Only a disagreement gets a round trip: the agent claimed success and the step 6 verification
failed. The failure goes back to the same agent with `SendMessage`, addressed by the id the `Agent`
call returned. This is triage, not a retry. This session forwards the verbatim failure without
diagnosing it, and the agent, which holds the files and the reasoning, either fixes it or reports
the gap the contract already requires.

A completed subagent resumes without a new `Agent` invocation and keeps the tool set and prompt
cache of its first run. The files are already read, and a fresh delegation would make this session
re-compose a fully prescriptive prompt, which is the cost delegation exists to avoid. Load
`SendMessage` with `ToolSearch` (`select:SendMessage`) at that point, because a resumed session
never ran step 1. Record the round trip in the phase's `Notes`.

A phase gets one round trip, counting every verification failure rather than every failing step: a
second failure of a different step is still a second failure. A second failure is a gap in the
plan, not in the agent, and this session does not implement the repair, because specification is
its job and implementation is not. The loop is implement, verify, repair once, re-specify,
re-delegate. At that stop:

- The turn ends with the verbatim failure reported, none of the phase's work committed and
  `Status: in progress`.
- This session writes the gap, as a question, and the verbatim text of the failing verification
  step into the phase's `Notes`, beside the round trip, then commits the plan alone and pushes. A
  cleared session no longer holds the report, so a question left only there, or only in the working
  tree, cannot be put to the user.
- The working tree stays dirty. The failing edits are the evidence for what went wrong, and
  discarding them destroys it.
- The gap goes to the user as a question under **Never assume**. The answer is written into the
  plan's Decisions, Approach or Files, and the phase is then delegated afresh at the same band.

Never re-delegate to a higher band, at the repair or afterwards: the band is a decision the user
approved, and raising it silently hides what it got wrong.

Never start a second agent to work the same repair alongside the first. A dead id is a different
case. `SendMessage` reaches a subagent only inside the session that spawned it, so a cleared
session leaves the id unreachable. The phase is then delegated afresh at the same band with the
failure in the prompt. That is not the banned second agent: the phase starts over rather than being
repaired, and nothing runs in parallel with it.

The plan file is committed by the phase that writes it, and does not count toward the ten changed
files of **A feature phase stays thin**.

If the user rejects the plan or asks for changes, return to the step the feedback belongs to —
step 7 for a question it reopens, step 8 for the phase boundaries, step 9 for the plan's
wording — and reach the gate again.

#### A parked phase

A phase at `in progress` stopped inside step 3's window. Three things produce one: step 7's
thin-phase check, the repair stop, and a session that died between steps 3 and 9. A runbook phase
is never found at this status.

- Report it as `Phase <n> of <total> — <name>: in progress`, with `git status --short` and
  `git log --oneline` on the phase's branch.
- Put the question the stop recorded in the phase's `Notes` to the user, under **Never assume**,
  with the substance the `Notes` carry rather than a bare request for instructions.
- Where the `Notes` record no question, the session died mid-phase. Say so, and delegate the phase
  afresh at its band on the existing working tree, which is the dirty-tree behaviour the repair
  stop already prescribes.
- Write the answer into the plan, then resume at step 4 of the closing order and delegate the
  phase afresh at its band.
- `Status` is not rewritten. It was written at step 3 and the phase never left step 3's window.
- This session never implements the phase. Specification is its job and implementation is not.

### 12. Advance through the gates

Entered when the user reports a merge done, whether in the implementing session or a resumed one.
Never take the report at face value.

1. Run `gh pr view <number> --json state,mergedAt,mergeCommit`.
2. `state` is `MERGED`: report the phase `complete` and write nothing into the plan, which the
   merge has already carried onto the base branch. Run `git fetch`, put the base branch back at
   its refreshed remote tip, and start the next `not started` phase under the step 11 rules.
3. Anything else — `OPEN`, `CLOSED`, no such PR, a `gh` error: report the output verbatim, leave
   `Status: awaiting gate`, and end the turn. Do not proceed on the user's assurance that it
   merged.
4. Never check whether the phase branch is an ancestor of the base branch, and never require a
   merge commit. A squash merge replays the branch as one new commit, so a merged PR fails both
   checks. `state` is the only strategy-independent signal.

A runbook phase reaches this step the same way, through the pull request step 11 opens. The merge
is the confirmation that the steps ran, and the `gh pr view` call of item 1 verifies it like any
other phase's.

When the last phase's merge is verified, report it as
`Phase <total> of <total> — <name>: complete`, say that no phase follows, and stop.

## Token budget

The bounds that keep this skill economical, in priority order:

| Stage | Bound |
| --- | --- |
| Exploration | At most 3 Explore agents, one fan-out, capped report length |
| Research | About 3 Context7 queries, named libraries only |
| Interview | Batches of 2-4 questions, about 5 material questions total |
| Phase proposal | 1 question, and only when the work divides |
| Review | 1 Context7 query on the whole plan |
| Implementation | 1 delegation per phase, to the agent the phase names |

When a bound and a standing rule conflict, the standing rule wins. Exceeding the question budget
to avoid an assumption is correct; assuming something to stay inside it is not.
