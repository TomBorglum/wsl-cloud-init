# Spec plans in the repository

## Context

`/spec` plans survive a cleared session, so a multi-phase plan now lives for days across several
pull requests. The plan file lives at `~/.claude/plans/<fun-name>-of-<uuid>.md`, inside the home
directory `wsl-cloud-init` provisions. Reprovisioning the instance destroys every plan in it, so
no instance can be reprovisioned while any plan has an unfinished phase.

Two outcomes are wanted:

- An approved plan is durable. It is committed and pushed to the repository the work happens in,
  so reprovisioning loses nothing.
- A merged pull request carries the plan and the phase that produced its code, which makes the
  plan the record of why the feature exists.

The skill's behaviour is otherwise unchanged: the gates, the phase rules, the interview, the
research channel, the complexity bands and the dispatch rules keep their current semantics.

## Decisions

- **The draft stays outside the repository.** Before approval nothing is committed and no branch
  exists, so a plan abandoned during the interview is not worth preserving. Plan mode keeps
  writing the draft to the path it designates under `~/.claude/plans/`.
- **The plan moves on approval**, as the first act of phase 1, to `<repo-root>/plans/<slug>.md`.
- **`<slug>` is the kebab-case form of the plan's title**, with no date and no UUID: this plan is
  `plans/spec-plans-in-repository.md`. It is the slug the `Branch` fields already carry, so the
  file name and `feat/<slug>-phase-1` agree. Git history holds the date, so the name does not
  repeat it.
- **`plansDirectory` is not set.** Claude Code resolves that setting relative to the project root
  and would put drafts in the repository from the first write, which the first decision rejects.
- **Every phase pushes the plan at phase open**, before any implementation: branch, plan in place,
  `Status: in progress`, commit, push. A session that dies mid-phase, or an instance reprovisioned
  during a multi-day runbook, loses nothing. The squash merge collapses the extra commits.
- **No write follows a merge.** A phase's last written state is `awaiting gate` with its PR link.
  The plan file reaches the base branch only through a phase's pull request, so a squash commit
  always shows its own phase at `awaiting gate` and no mechanism can make it otherwise. `Status:
  complete` and `Verified` would restate what GitHub already records.
- **The `Verified` field is removed, and `complete` becomes a reported state only.** The written
  vocabulary is `not started`, `in progress`, `awaiting gate`. Step 12 still verifies
  `state MERGED` with `gh pr view` and still refuses to proceed on the user's assurance; it
  reports `complete` and writes nothing.
- **A runbook phase gets a branch and a pull request.** The plan goes on `docs/<slug>-phase-<n>`
  at phase open, and the user's confirmation that the steps are done turns that branch's updated
  plan into a plan-only pull request. `Gate` keeps its meaning — who performs the work — while
  both kinds close on a merge the same way.
- **Work outside a git repository keeps the plan at the draft path.**

## Approach

Name `<repo-root>/plans/<slug>.md` in every statement about where an approved plan lives, and fold
the plan's own commits into the steps that already own the branch, the commits and the `Status`
fields. One gate mechanic then covers both kinds of phase: branch, push the plan, do the work or
wait for the user, open the pull request, verify the merge.

Exiting plan mode ends the harness's plan-file bookkeeping. `ExitPlanMode` returns the draft path
as metadata only, and nothing in Claude Code parses a plan file after approval, so moving the file
and changing the phase block's fields break nothing. Re-entering plan mode designates a *new*
draft file and permits writes to that file alone, which is a second reason step 2 forbids
`EnterPlanMode` on a resumed plan.

## Files

### `wsl/user/.claude/skills/spec/SKILL.md`

- **Standing rules preamble** — add the new rule to those that outlive approval, beside the three
  phase rules and `A pull request is edited through the REST API`. It holds while any phase is
  unfinished.
- **New standing rule, `An approved plan lives in the repository`**, after `Nothing is built
  before approval`: the draft is plan mode's designated file under `~/.claude/plans/`; on approval
  the plan moves to `<repo-root>/plans/<slug>.md`; `<slug>` is the kebab-case plan title, carrying
  no date and no UUID, and is the slug the phase branches use; every phase commits and pushes the
  plan at phase open and again when its pull request goes up; no write to the plan follows a
  merge; work outside a git repository keeps the plan at the draft path.
- **`A phase is reported as n of total`** — the written values are `not started`, `in progress`
  and `awaiting gate`. `complete` is reported after step 12 verifies `state MERGED`, and is never
  written to the plan.
- **Step 2, dispatch** — a resumed plan is normally `plans/<slug>.md`. Keep the `[ -f ]` test and
  the `~` expansion note. Add the second reason not to call `EnterPlanMode`: a re-entry designates
  a new draft file and permits writes to it alone.
- **Step 8, `Gates`** — the `runbook` row: the user performs the numbered steps, then Claude
  commits the plan and opens the pull request that records them. Both gates close on a merge.
- **Step 9, phase block** — drop the `Verified` field from both block formats. The runbook block
  keeps `Steps` and gains `Branch: docs/<slug>-phase-<n>` and `PR`. Update the paragraph that
  lists the `Status` values and the fixed field order.
- **Step 11, gate order** — one list for both kinds:
  1. Create the phase branch from the current remote base branch: `feat/<slug>-phase-<n>` for a
     `feature` or `uniform` phase, `docs/<slug>-phase-<n>` for a runbook.
  2. Put the plan at `plans/<slug>.md` — on the first phase, `mkdir -p plans` and `mv` it from the
     draft path; later phases find it there.
  3. Write `Status: in progress`, commit the plan alone, and push the branch.
  4. Read the rule files whose globs match what this phase authors.
  5. A PR gate: implement, in this session or by the phase's agent. A runbook gate: report the
     numbered steps and end the turn; the phase resumes on the user's confirmation.
  6. Run the phase's verification steps.
  7. Count the changed files, the plan file excluded, and re-read `Deliverable`.
  8. Commit the work, push, and `gh pr create`. A runbook phase has no work to commit and its pull
     request carries the plan alone, titled `docs(plans): …`.
  9. Write `Status: awaiting gate` and the PR number and URL; commit the plan and push.
  10. Report under `Phase <n> of <total> — <name>: awaiting gate`.
- **Step 11, closing paragraph** — delete `The plan file lives under ~/.claude/plans/, outside the
  repository. It is never part of a phase commit.` Replace it with: the plan file is committed by
  the phase that writes it, and does not count toward the ten-file bound of **A feature phase
  stays thin**.
- **Step 11, `Delegating the implementation`** — the out-of-bounds list names the plan by its
  repository path, so an agent that can see `plans/<slug>.md` still does not edit it.
- **Step 12** — on `state MERGED`, report the phase `complete`, write nothing into the plan,
  `git fetch`, refresh the base branch, and start the next `not started` phase. Anything else is
  reported verbatim with the phase left at `awaiting gate`, as now. A runbook phase's confirmation
  is trusted for the steps themselves and opens its pull request; the merge of that pull request
  is verified exactly like any other.

### `README.md`

The `/spec` bullet at line 67 gains one sentence: the approved plan is committed to `plans/` in the
repository and pushed with every phase, so a merged pull request carries the plan that produced it.

### `plans/spec-plans-in-repository.md`

This plan, moved from its draft path by the phase it specifies.

## Verification

Authoring falls under `~/.claude/rules/authored-documents.md`. No code file changes, so
`~/.claude/rules/code-comments.md` does not apply.

1. `grep -n "claude/plans" wsl/user/.claude/skills/spec/SKILL.md` — the only matches left are the
   draft path in the new standing rule, in step 3's plan-mode note and in step 9.
2. `grep -n "Verified" wsl/user/.claude/skills/spec/SKILL.md` — no matches.
3. `grep -n "complete" wsl/user/.claude/skills/spec/SKILL.md` — every match is a report, never a
   write.
4. `grep -n "plans/<slug>.md" wsl/user/.claude/skills/spec/SKILL.md` — the path appears in the
   standing rule and in steps 2, 11 and 12, and they agree.
5. Read steps 2, 8, 9, 11 and 12 end to end. The gates, the phase rules, the bands, the
   delegation and the report formats are those in force before this change, and the runbook and PR
   paths both close on a verified merge.
6. `git ls-files plans/` lists `plans/spec-plans-in-repository.md` after the phase-open commit, and
   `ls ~/.claude/plans/radiant-churning-rain-of-55ff210c-1aac-4b4d-b4f3-3ee31ea46b72.md` reports no
   such file.
7. `gh pr view <number> --json files` includes the plan file.

The phase is its own end-to-end test: it moves, commits and pushes its own plan under the rules it
writes.

`07-install-claude-code.sh` copies `wsl/user/.claude/skills/` into `~/.claude/skills/`, so the
change reaches a running instance only on reprovision or a manual `cp`. The deployed copy is
already one release behind this repository.

## Phases

### Phase 1 — Plan in the repository
- Status: awaiting gate
- Kind: feature
- Deliverable: `/spec` keeps an approved plan at `plans/<slug>.md` in the repository, pushed from
  phase open and carried by every phase's pull request, so a merged pull request holds the plan
  and phase that produced its code.
- Complexity: complex
- Agent: main session
- Gate: PR
- Branch: feat/spec-plans-in-repository-phase-1
- PR: #143 https://github.com/TomBorglum/wsl-cloud-init/pull/143
- Scope: every edit in Files, verified by all seven Verification steps.
- Notes: the main session implements it because the skill governs that session's own behaviour,
  and the phase must move, commit and push its own plan while following the rules it is writing.

## Out of scope

- The nine plans in `~/.claude/plans/`. Which are still live is not derivable from the files.
- Any change to the phase rules, the interview, the research channel, the complexity bands or the
  token budget.
- A `plansDirectory` setting in `wsl/user/.claude/settings.json`.
- Syncing the deployed `~/.claude/skills/spec/SKILL.md` with this change.

## Open questions

None.
