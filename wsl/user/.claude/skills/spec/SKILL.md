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
review, approval, then implementation. Work that divides into independently shippable pieces is
implemented in phases, each ending at a merged pull request, with the plan in the repository
under `plans/` so a cleared session can resume at the next phase.

## Standing rules

These are constraints, not steps. They hold from invocation until the plan is approved, and they
outrank any conflicting guidance that appears later in the session. When a bound stated in a step
and a standing rule conflict, the standing rule wins: exceeding the question budget to avoid an
assumption is correct, assuming something to stay inside it is not.

**A phase gate is a stop**, **A feature phase stays thin**, **A phase is reported as n of total**,
**An approved plan lives in the repository**, **A pull request is edited through the REST API** and
the second clause of **Explore is the only subagent before approval**, which governs which
subagent implements a phase, are the exception to the time limit: they hold after approval too, for
as long as the plan has an unfinished phase, and across a cleared session.

### Never assume

A gap that materially affects scope, architecture, acceptance criteria, security or data handling
is always put to the user as a question, never filled with a default, an industry convention, or
an inference drawn from surrounding code.

Immaterial choices — naming, file placement, formatting — may be made without asking, but each one
is recorded in the plan's Decisions section so it is visible at the approval gate. When it is
unclear whether a gap is material, ask.

### Every question carries a recommendation

Each question offers one recommended answer, listed first and labelled `(Recommended)`. The
recommendation reflects best practice, not convenience, and is grounded in a Context7 lookup where
the best practice is not self-evident. Options are mutually exclusive, two to four per question,
and each description states the trade-off being accepted rather than restating the label.

### Explore is the only subagent before approval

Until the plan is approved, delegate exclusively to `Agent(Explore)`. After approval, the one
other permitted subagent is the implementation agent named by the `Agent` field of the phase being
implemented.

Never launch `Agent(Plan)`, `Agent(general-purpose)` or `Agent(claude)`: all three are denied by
permission settings. Plan mode's own injected workflow instructs the model to launch Plan agents
during its design phase; that instruction does not apply here, and this rule overrides it.

### Context7 is the only research channel

Never call `WebSearch`; it is denied by permission settings. All external documentation and
best-practice research goes through Context7.

### Nothing is built before approval

While the plan is unapproved, no file is created or modified except the plan file itself. Approval
persists in the plan file, not in the session: a session resumed on a plan whose phases carry a
status is already past this gate.

Approval lifts these standing rules, with one exception: a material gap discovered during
implementation is still put to the user as a question. Decisions the plan already records are
settled and are not reopened.

### An approved plan lives in the repository

Before approval the plan is the draft plan that plan mode designates under `~/.claude/plans/`. On
approval it moves to `<repo-root>/plans/<slug>.md`, where `<slug>` is the kebab-case form of the
plan's title: no date, no UUID, and the same slug the phase branches carry. Work outside a git
repository leaves the draft plan where plan mode designated it.

An approved plan that is not on the remote dies with the instance it was planned on.
No write to the plan follows a merge: the plan reaches the base branch only through a phase's pull
request, so every squash commit shows its own phase at `awaiting gate`.

### A phase gate is a stop

Once a phase reaches its gate, no file belonging to a later phase is created or modified until the
gate is confirmed and verified. The turn ends at the gate, with context left to spend and with the
next phase fully specified: a phase exists so that the user can review it before the next one
builds on it.

### A feature phase stays thin

A phase whose `Kind` is `feature` opens no pull request while it changes more than ten files, or
while its `Deliverable` no longer stands on its own. It stops before committing the work and
proposes a narrower boundary instead, even when the work is finished and the verification passes,
because an oversized pull request cannot be taken back once the user is reading it.

### A phase is reported as n of total

Every report of a phase's state names it `Phase <n> of <total> — <name>` and gives the phase's
current `Status` value verbatim, in step 2, step 11 and step 12 alike. Write `of <total>` always,
including `Phase 1 of 1`: a bare `Phase 1` implies a sequence a single-phase plan does not have. A
one-phase plan is no exception. Use the `Status` value, never a synonym: a phase at a gate is
`awaiting gate`, not "complete". `complete` is reported only after `gh pr view` reports
`state MERGED`, and is never written to the plan.

### A pull request is edited through the REST API

`gh pr edit` is never called. It fetches the pull request's metadata through the `projectCards`
GraphQL field, which GitHub sunset, so on any `gh` before v2.73.0 it aborts before writing,
printing:

```
gh: Projects (classic) is being deprecated in favor of the new Projects experience, see: https://github.blog/changelog/2024-05-23-sunset-notice-projects-classic/.
```

A push that preceded the edit has already landed, so the failure leaves the branch current while
the title and body stay stale. `gh pr create` and `gh pr view` do not query that field. An open
pull request's title and body are changed with:

```
gh api --method PATCH repos/{owner}/{repo}/pulls/<number> \
  -f title='<title>' \
  -F body=@<body-file>
```

Never add `--input` to that call. Field flags move to the query string whenever `--input` is
present, and the pull request is left unchanged.

## Workflow

### 1. Load deferred tools

`EnterPlanMode`, `ExitPlanMode` and both Context7 tools may be deferred. Load them in a single
`ToolSearch` call before anything else:

```
select:EnterPlanMode,ExitPlanMode,mcp__context7__resolve-library-id,mcp__context7__query-docs
```

### 2. Dispatch on the argument

Never infer the path from anything else, and never go looking for a plan the user did not name.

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

Expand a leading `~` before the test. A quoted `~` is not expanded, so `[ -f "~/x.md" ]` fails on a
file that exists. Report the exact path, as given, when the test fails: a typo in a plan path must
not become a feature request named after the typo.

To resume, do all of this before touching anything:

1. Read the whole plan file.
2. Run `git log --oneline -15` and `git status --short`.
3. State which phase is next, what its gate is, what implements it, and what the plan's `Status`
   fields say.
4. Do not call `EnterPlanMode`. Walk the phase blocks in order, verifying each phase at
   `awaiting gate` with `gh pr view <number> --json state`. State `MERGED` means the phase is
   finished: report it `complete` under **A phase is reported as n of total**, and continue the
   walk past it. Any other state goes to step 12. Once the walk has passed every gate, the first
   phase at `not started` or `in progress` goes to the selector in step 11, and where no phase
   remains the plan is finished and step 12's closing paragraph says how to report it. The walk
   writes nothing to the plan. A merged phase keeps `Status: awaiting gate` there permanently, so
   a session routing on that status alone re-verifies the same merge on every resume and never
   reaches the next phase.

### 3. Enter plan mode

Call `EnterPlanMode` unless the session is already in it; if it already is, continue in it rather
than re-entering. No write can be auto-approved while planning, and the mode supplies both the draft
plan's path and the `ExitPlanMode` approval gate.

Never pre-approve `ExitPlanMode`, whether through an `allowed-tools` entry here or an `allow` rule
in settings. The plan-approval dialogue **is** `ExitPlanMode`'s permission prompt, so granting it
replaces the plan review with a bare mode-switch confirmation and destroys the approval gate.

### 4. Confirm the request

Restate the request in one or two sentences and confirm it before spending anything on research.
If the request arrived as a bare `/spec` with no argument, ask what feature to specify.

### 5. Delegate exploration

Launch at most three `Explore` agents in one parallel fan-out, and only on genuinely independent
questions. Use one agent when the feature touches a known, narrow area. Ask them for file paths,
existing patterns and reusable utilities, not for design decisions or judgement calls.

Every agent prompt is:

- **Narrow** — one area of the codebase or one specific question.
- **Fully prescriptive** — the exact questions to answer and the exact output format required.
  Subagents run on a small model at low effort, so open-ended prompts return vague results.
- **Length-capped** — at most 20 lines; a long report consumes the context delegating it saved.

### 6. Research with Context7

Resolve and query only libraries, frameworks or tools the feature actually names, capped at roughly
three queries. Make no speculative lookups.

### 7. Interview

Collect the open questions, rank them by impact multiplied by uncertainty, and discard any that are
immaterial or already answered. Ask the independent ones in batches of two to four per
`AskUserQuestion` call: batching costs one model turn where asking separately costs one each.
Questions whose wording depends on an earlier answer go in a later round.

Re-assess the queue between rounds. Stop when nothing material remains, roughly five material
questions in the normal case. Honour explicit stop signals such as "stop", "done" or "proceed"
immediately, and record anything still unresolved under the plan's Open questions rather than
quietly deciding it. If a round reveals the request was misunderstood, return to step 4.

### 8. Propose phases

Judge whether the work divides into independently shippable pieces. A piece qualifies when merging
it on its own leaves the repository working, testable and no worse off than before. If it does not
divide, ask nothing and give the plan a single phase: size alone is not a boundary, and a long
change with no shippable midpoint is one phase.

Every phase declares a change kind, and the kind decides how the work divides:

| Kind | The phase | Divided |
| --- | --- | --- |
| `feature` | Brings new functionality | Into the thinnest vertical slices that each work alone |
| `uniform` | Repeats one known edit: a rename, a sweep, a refactor that preserves behaviour | By the edit, across as many files as it reaches |
| `docs` | Ships prose: a document, a reference page, a skill, a README | By the document, or by a section a reader can act on alone |

A change that is both is never one phase: split it, with the `uniform` phase ahead of the `feature`
phases that build on it, carrying the tests that prove the behaviour unchanged. Tests for existing
code and test-infrastructure work may be a phase of their own, ahead of the refactor whose behaviour
they pin. A `docs` phase is judged by what a reader can do or know once it merges; it needs no
caller and no entry point, so **Slicing a feature** does not apply to it, and where a change ships
prose and code the `docs` phase follows the `feature` phase whose behaviour it documents.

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

Size follows from the slice; it does not set it. Nothing caps the number of phases and nothing
prefers fewer; where a feature slices into more than about five, ask whether to narrow the feature
first.

If the work divides, ask once with `AskUserQuestion`. Each option names the phases in order and
what each delivers, the thin slicing first and a coarser split only where it is defensible. A
single-phase option belongs in the list only when the work has no shippable midpoint.

#### Gates

Each phase declares one gate:

| Gate | Meaning |
| --- | --- |
| `PR` | Claude implements the phase and opens a pull request. The user merges it |
| `runbook` | The user performs numbered steps Claude cannot or should not perform. Claude then opens the pull request that records them |

A runbook phase suits anything outside the repository: provisioning an instance, rotating a
credential, running a migration against real data. Both gates close on a merged pull request, and
a runbook's carries the plan alone.

Each phase also carries a complexity band, which selects the model that implements it. Read
`references/bands.md` and band the phase by it.

### 9. Write the plan

Write to the draft plan, using these sections. The plan's first heading names the feature, and
`<slug>` throughout the plan is that heading in kebab-case.

- **Context** — the problem, what prompted it, the intended outcome.
- **Decisions** — what the interview settled, and any immaterial choices made without asking.
- **Approach** — the recommended approach only, not a survey of alternatives.
- **Files** — the critical files to create or modify, naming existing functions and utilities
  that should be reused, with their paths. For a pattern repeated across many files, describe
  it once and list a few representative paths.
- **Verification** — one numbered step per check. Each step is a command, what passing looks like,
  and the command's output against the unchanged tree. At most once per phase, a step is instead a
  check labelled `Judgement:` that names the sections or line ranges it reads and what must hold in
  each. Also the rule-file paths the phase's own authoring falls under:
  `~/.claude/rules/authored-documents.md` for markdown, `~/.claude/rules/code-comments.md` for code.
  Where the plan departs from one of those rules, the departure is written beside the path it
  departs from, naming what replaces it and where it applies.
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

`Status` is one of `not started`, `in progress`, `awaiting gate`. `Kind` is `feature`, `uniform` or
`docs`, from step 8. `Deliverable` is one sentence naming what works once the phase merges, and is
what the gate is judged against. `Complexity` is one of the three bands from step 8, and a band
other than `standard` is followed by an em dash and the clause that earns it. `Agent` is
`implement-mechanical`, `implement-standard` or `implement-complex`, matching the band, or `inline`,
set only when the user asks at the approval gate for the main session to implement the phase.
Nothing in step 8 or elsewhere proposes `inline`, and it is not a missing agent name. Their spelling
and the order of the fields are both fixed, because a resumed session reads this block cold and
decides from it alone which phase runs next and what implements it.

### 10. Review against best practices

This gate is mandatory and cannot be skipped. Make one Context7 query that validates the
assembled approach **as a whole** — its architecture, its sequencing, its fit with the conventions
of the tools involved — rather than re-checking pieces already researched in step 6. Revise the
plan according to what comes back, and state plainly what the review checked and what it changed.

Run every Verification command against the unchanged tree and record its output in the step, with
the base commit the tree was at. The commands are read-only, so plan mode permits them. A command
that errors, or that already reports the post-change result, is wrong and is fixed before approval:
a check first run at the gate is a check the phase was never held to.

Then read the plan against itself. Every literal the Approach mandates must survive the patterns
Verification greps for; the plan's prose must obey the register rules its Decisions set; every
Verification assertion must hold of what the Approach fixes; and every artefact the phase writes
must have its content fixed here, not left to the implementer. A contradiction is a question for
step 7 where it is material, an edit where it is not.

If the review surfaces a new ambiguity, return to step 7 and ask about it. Never resolve a review
finding by assumption, and never suppress a finding to avoid another question.

### 11. Implement one phase on approval

Call `ExitPlanMode`. If the user approves, write nothing and end the turn by printing `/clear` and
then `/spec <draft plan path>`, so each phase runs in a cleared session. The resumed session
dispatches on that path through step 2 and runs the closing order from item 1, which moves the
plan into the repository. Nothing moves it earlier, so no write reaches the base branch.

Take the first phase whose `Status` is not `awaiting gate`. At `not started`, implement that phase
and only that phase, following the Approach and Files sections in the order the phase's Scope
names, judged by the plan's Verification section. At `in progress` the phase is not implemented in
this session: it goes to **A parked phase**, after **Delegating the implementation**.

A phase closes in this order, whatever its gate:

1. Create the phase branch from the base branch's remote-tracking ref: run `git fetch`, then
   `git switch -c <branch> origin/<base>`. `<branch>` is `feat/<slug>-phase-<n>` for a `feature`
   or `uniform` phase, `docs/<slug>-phase-<n>` for a `docs` phase or a runbook. `<base>` is the
   `baseRefName` of the previous phase's pull request, from
   `gh pr view <number> --json baseRefName`, and on the first phase the name
   `gh repo view --json defaultBranchRef --jq .defaultBranchRef.name` prints. Never check the base
   branch out. `git switch` refuses a branch another worktree holds, so the checkout aborts
   wherever the plan is worked in a worktree, while `git switch -c` never writes its start-point
   and so cuts from `origin/<base>` in a worktree and a primary checkout alike. Where that base
   has moved since step 10 recorded the Verification outputs, re-run each of the phase's commands
   here, while the tree still matches the base, and write the refreshed output into its step: a
   baseline measured on a base that no longer exists proves nothing.
2. Put the plan at `plans/<slug>.md`. On the first phase, `mkdir -p plans` and move it there from
   the draft plan's path; later phases find it there already.
3. Write `Status: in progress` into the phase block, commit the plan alone, and push the branch.
4. Read the rule files whose globs match what this phase authors, before any edit:
   `~/.claude/rules/authored-documents.md` for markdown, `~/.claude/rules/code-comments.md` for
   code, both where the phase writes both, and read any override the plan wrote beside the path. A
   path-scoped rule otherwise reaches the context window no earlier than the first `Write`, by which
   point that file's prose is composed.
5. A PR gate: implement the phase as the next section sets out, by delegating it or, where it is
   marked `Agent: inline`, in this session. A runbook gate: report the numbered steps and continue
   to item 8 in the same turn. Nothing in the pull request depends on the steps having been
   performed. Items 6 and 7 do not apply to it.
6. Run each of the phase's verification steps and compare it against the output step 10
   recorded. Read only what a judgement check names.
7. Count the changed files, the plan file excluded, and re-read the phase's `Deliverable`. A
   `feature` phase over ten changed files, or one whose deliverable no longer stands on its own,
   stops here under **A feature phase stays thin**: record the count in `Notes`, propose a narrower
   boundary and write it into `Notes` beside the count, in enough detail to act on in a session that
   no longer holds the report, append the attempt's row as `abandoned-thin`, commit the plan and the
   row alone and push, and end the turn with none of the phase's work committed and
   `Status: in progress`.
8. Commit the work, push, and open the pull request with `gh pr create`. A runbook phase has no
   work to commit, and its pull request carries the plan alone.
9. Write `Status: awaiting gate` and the PR number and URL into the phase block, append the
   phase's row to `.spec/spec-calibration.md` as `references/calibration.md` specifies, creating
   that file from the reference where it does not exist (a runbook phase appends none), commit both
   with the plan in one commit, and push.
10. Report under the heading `Phase <n> of <total> — <name>: awaiting gate`, give the PR number and
    URL and the count of changed files, state what passed and what did not in the phase's
    verification, print no `/clear` pair, and end the turn.

Never merge the pull request. The merge is the user's act and it is what the gate waits for.

#### Delegating the implementation

Every PR phase whose `Agent` names a subagent delegates the edits of item 5, and only those, to
it. This session implements nothing, and keeps the branch, the verification, the commits, the
pull request and every edit to the plan file. Name that subagent in the `Agent` call rather than
relying on the band to attract it.

A phase marked `Agent: inline` is implemented by this session and launches no subagent. Items 1 to
10 are unchanged. The round trip is delegation-only. An inline phase fixes its own verification
failure in place in one repair pass, and a second failure reaches the repair stop below without a
hand-back, because a second failure is evidence the plan is wrong. Its row's `Round trips` still
reads `—`, since the column counts hand-backs to a subagent, and the repair is recorded in the
phase's `Notes`.

Give the subagent a fully prescriptive prompt. It starts with no plan and no conversation, so
anything left implicit is left wrong:

- The plan file's absolute path, the phase number, and the phase's `Scope` verbatim.
- The Approach and Files entries that bear on this phase, with the paths, the existing functions
  and patterns to reuse, and the conventions to follow.
- The rule files of item 4, by path, and verbatim any override the plan wrote beside a path. A
  subagent starts in its own context, so the item 4 read does not carry into it.
- The absolute path of an overflow file under the session scratchpad directory, for verbatim
  output the report cannot carry.

Verify in item 6 against the plan, never against the subagent's report: a report is a claim about
the work, not the work.

Only a disagreement gets a round trip: the subagent claimed success and the item 6 verification
failed. The failure goes back to the same subagent with `SendMessage`, addressed by the id the
`Agent` call returned. This is triage, not a retry: this session forwards the verbatim failure
without diagnosing it, and the subagent, which holds the files and the reasoning, either fixes it
or reports the gap its contract already requires. A completed subagent resumes without a new
`Agent` invocation and keeps the tool set and prompt cache of its first run. Load `SendMessage`
with `ToolSearch` (`select:SendMessage`) at that point, because a resumed session never ran
step 1. Record the round trip in the phase's `Notes`.

A subagent that reports a blocker, or a material gap it refused to resolve by choosing, has
already answered; a message would ask it again, so its report goes straight to the stop below, as
for a second failure.

A phase gets one round trip, counting every verification failure rather than every failing step: a
second failure of a different step is still a second failure. A second failure is a gap in the plan,
not in the subagent, and this session does not implement the repair. At that stop:

- The turn ends with the verbatim failure reported, none of the phase's work committed and
  `Status: in progress`.
- This session writes the gap, as a question, and the verbatim text of the failing verification step
  into the phase's `Notes`, beside the round trip, appends the attempt's row as `abandoned-repair`,
  then commits the plan and the row alone and pushes. A cleared session no longer holds the report,
  so a question left only there cannot be put to the user.
- The working tree stays dirty. The failing edits are the evidence for what went wrong.
- The gap goes to the user as a question under **Never assume**. The answer is written into the
  plan's Decisions, Approach or Files, and the phase is then implemented afresh at the band the
  answer settles: by the subagent its `Agent` field names, or by this session where that field is
  `inline`.

Never raise the band without the user's approval, at the repair or afterwards: raising it silently
hides what it got wrong, and a raise may be part of the question the repair stop puts to them.

Never start a second subagent to work the same repair alongside the first. A dead id is a
different case: `SendMessage` reaches a subagent only inside the session that spawned it, so a
cleared session delegates the phase afresh at the same band with the failure in the prompt, which
starts the phase over rather than repairing it and runs nothing in parallel with it.

If the user rejects the plan or asks for changes, return to the step the feedback belongs to —
step 7 for a question it reopens, step 8 for the phase boundaries, step 9 for the plan's
wording — and reach the gate again.

#### A parked phase

A phase at `in progress` stopped inside item 3's window: item 7's thin-phase check, the repair
stop, or a session that died between items 3 and 9. A runbook phase is never found at this status.

- Report it as `Phase <n> of <total> — <name>: in progress`, with `git status --short` and
  `git log --oneline` on the phase's branch.
- Put the question the stop recorded in the phase's `Notes` to the user, under **Never assume**,
  with the substance the `Notes` carry rather than a bare request for instructions.
- Where the `Notes` record no question, the session died mid-phase. Say so, and implement the phase
  afresh on the existing working tree, as the repair stop prescribes.
- Write the answer into the plan, then resume at item 4 of the closing order and implement
  the phase afresh.
- `Status` is not rewritten. It was written at item 3 and the phase never left item 3's window.

### 12. Advance through the gates

Entered when the user reports a merge done, and from step 2's walk when a phase at `awaiting gate`
is not merged.
Never take the report at face value.

1. Run `gh pr view <number> --json state,mergedAt,mergeCommit`.
2. `state` is `MERGED`: report the phase `complete` and write nothing into the plan, which the
   merge has already carried onto the base branch. Leave the working tree on the phase branch and
   name that branch in the report, with the fact that its work is merged. Move no branch and reset
   nothing: step 11 item 1 cuts the next phase from `origin/<base>`, so the base branch needs no
   local checkout here, and a `git reset --hard` onto it rewrites whichever branch the tree is on.
   Print `/clear` then `/spec plans/<slug>.md`, and end the turn.
3. Anything else — `OPEN`, `CLOSED`, no such PR, a `gh` error: report the output verbatim, leave
   `Status: awaiting gate`, and end the turn. Do not proceed on the user's assurance that it
   merged.
4. Never check whether the phase branch is an ancestor of the base branch, and never require a merge
   commit. A squash merge replays the branch as one new commit, so a merged PR fails both checks.

A runbook phase reaches this step the same way: the merge confirms the steps ran.

When the last phase's merge is verified, report it as
`Phase <total> of <total> — <name>: complete`, say that no phase follows, print no pair, and stop.
