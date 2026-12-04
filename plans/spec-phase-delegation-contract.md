# Spec phase delegation contract

## Context

`/spec` delegates a phase's edits to `implement-mechanical` or `implement-standard` and keeps a
`complex` phase in the main session. Two defects follow from that split.

The handoff back is under-specified. The skill asks the delegation prompt for "a report cap, and
what the report must state — the files changed, what changed in each, and anything left undone",
naming no number, and both agent files say only "Report within the length the delegation prompt
sets". The file list and the per-file description restate the diff the main session already holds,
and the skill elsewhere forbids trusting them: "Verify in step 6 against the plan, never against
the agent's report". Verification is unmentioned in either agent file, so whether the test suite
runs inside the delegation — and whether its output arrives in the report — is decided afresh each
phase.

A `complex` phase runs in the main session, which is the band most likely to exhaust the context
the main session exists to protect. The skill also claims a plan is resumable from a cleared
session, which asserts the plan file is self-sufficient; if that holds, a cold agent can implement
any band, and if it does not, the resumability claim is the thing that is wrong.

Intended outcome: no subagent returns an uncapped report, every PR phase is delegated, and the
main session keeps only the conversation, the plan, the branch, the gate and the pull request.

## Decisions

- **The report carries exceptions only, capped at 15 lines.** Verdict first, then only what `git`
  cannot show: work left undone, work that could not be done as specified, deviations and their
  reasons, material gaps needing the user's decision, and verification steps still failing. The
  file list and the file-by-file description are dropped; `git status --short` and the diff are
  the work rather than a claim about it.
- **Overflow goes to a file, the report to the response.** A report file plus a pointer was
  rejected: it adds a write surface outside the plan's Files entries, can be committed into the
  phase, and costs a read round trip for five lines. Verbatim output over five lines goes to an
  overflow file under the session scratchpad whose absolute path the delegation prompt names.
- **The agent runs the phase's Verification steps** and fixes what its own edits broke, reporting
  pass or fail and the verbatim text of what still fails. The main session re-runs them regardless.
- **A failed re-run goes back to the same agent** through `SendMessage`, addressed by the id the
  `Agent` call returned. A completed subagent resumes without a new `Agent` invocation, keeping
  the tool set of its first run and reading the prompt cache that run warmed. Not to the main
  session, and not to a higher band.
- **The background run is not mentioned.** Reversed after review: every delegation runs in the
  background, the step 5 delegation included, and the skill states it nowhere. Saying it only of
  the resume implies a difference that does not exist.
- **A reported blocker and a failed re-run are different events.** An agent that reports a blocker
  or a material gap goes straight to the question-and-re-specify path. No `SendMessage`: it has
  already answered. Only a disagreement — the agent claimed success and step 6 failed — gets the
  round trip.
- **The round trip is triage, not a retry.** A step 6 failure after a reported success has four
  possible causes: the prompt listed the wrong verification, the plan's verification is wrong or
  out of the phase's reach, the agent claimed a pass it did not earn, or the check is flaky. Only
  the third is fixed by trying again. Forwarding the failure without diagnosing it buys the
  diagnosis from the agent that holds the files, and the agent either fixes it or reports the gap
  the contract already requires.
- **Resume beats a fresh delegation on cost, not on backgroundness.** The prompt cache is warm and
  the files are read, where a fresh delegation would make this session re-compose a fully
  prescriptive prompt — the cost the delegation exists to avoid.
- **`omitClaudeMd` stays unset on all three agents.** It would drop
  `wsl/user/.claude/CLAUDE.md` from the agent's context, and that file plus the rule files the
  delegation prompt names are where the authoring rules come from.
- **`maxTurns` is not used to bound the repair.** The bound is the one stated round trip, not a
  turn ceiling that can cut an agent off mid-edit.
- **A second failed re-run is a specification defect, not an implementation one.** A subagent has
  no choice but to hand control back; the question is what this session does once it has control.
  It does not implement, because specification is its job and implementation is not. The gap goes
  to the user as a question under **Never assume**, the answer is written into the plan, and the
  phase is then delegated afresh at the same band. The loop is implement, verify, repair once,
  re-specify, re-delegate.
- **One round trip per phase**, counting every verification failure, not one per failing
  verification step. A second failure of a different step is still a second failure.
- **The working tree is left dirty at that stop.** The failing edits are the evidence for what
  went wrong, and discarding them destroys it. The skill says so, because a resumed session
  otherwise cannot tell a stopped phase from a session that died mid-phase.
- **An unreachable agent is not a plan gap.** `SendMessage` reaches a subagent only inside the
  session that spawned it, so a cleared session leaves the id dead. The phase is then delegated
  afresh at the same band with the failure in the prompt. Taken without asking, because the
  orchestration was delegated: the implementor is replaceable, the band and the plan are not.
  This is not the banned move, which is a second agent working the same repair alongside the
  first.
- **Semantic equivalence is scoped.** The five approved decisions change behaviour as approved and
  the identified gaps gain behaviour the skill does not currently define. Everything else keeps
  its semantics — the gates, the phase rules, the interview, the research channel, the bands, the
  dispatch rules, the thin-phase stop and the merge verification — however the wording and
  structure move.
- **`complex` is implemented by a new `implement-complex` agent**, Opus 5 at `high` effort.
  `high` matches the main session's own `effortLevel`, so delegating moves where the work happens
  without changing what it would have been, and the escalation across the three bands is carried
  by the model alone: Haiku/medium, Sonnet/high, Opus/high.
- **`Agent(fork)` was rejected.** A fork inherits the conversation and shares the parent's prompt
  cache, but `Agent: fork` means nothing in a resumed session, where the conversation holds only
  the plan. The phase would behave differently depending on which session reached it.
- **`main session` is removed as an `Agent` value.** Every PR phase delegates.
- **Step 5's Explore cap gets a number**, 20 lines. It is the one remaining uncapped report and it
  runs up to three times in parallel.
- **The three agent files stay near-duplicates.** Agent frontmatter has no include mechanism, and
  a shared rule file would add a path dependency and a read to every delegation to save twenty
  lines.
- **A runbook phase opens its pull request at once.** Nothing in that pull request depends on the
  steps having been performed: step 8 already states it carries the plan alone, and the plan holds
  the numbered steps. So the phase reports its steps and opens the pull request in the same turn,
  then rests at `awaiting gate`. The merge becomes the single confirmation that the steps ran, and
  it is verified with `gh pr view` rather than taken at face value. A runbook phase can then never
  be found at `in progress`, which removes one of the four producers of a resting `in progress`.
- **Each stop writes its own question into the plan.** A stop that ends a turn at `in progress`
  previously left its substance in that turn's report alone — the proposed narrower boundary, or
  the gap and the verbatim failure — so a cleared session could ask only what the stop was waiting
  on. The phase-block format claims the opposite: a resumed session "reads this block cold and
  decides from it alone". Each stop therefore writes the question into the phase's `Notes`, with
  enough substance to answer without the lost report.
- **One rule covers every parked phase.** The three remaining producers — step 7's thin-phase
  stop, the repair stop, and a session that died between steps 3 and 9 — all mean a PR phase owes
  the user an answer. The resumed session reports the phase and its branch state, puts the plan's
  recorded question to the user, writes the answer into the plan, and resumes at step 4. It never
  implements the phase, because specification is its job and implementation is not.
- **No new field and no new `Status` value.** `Notes` already exists and both stops already write
  to it. A fourth `Status` value would name that a phase stopped, where `awaiting gate` shows the
  skill prefers naming what a phase waits for.
- **A phase at `in progress` keeps that status through the resume.** It was written at step 3 and
  the phase never left step 3's window, so there is nothing to write.
- **The repository is the source of truth.** `wsl/distros/ubuntu/scripts/07-install-claude-code.sh`
  lines 42-44 copy `wsl/user/.claude/{skills,agents,rules}` into `~/.claude/` at provision time, so
  the installed skill in this session predates commits `ef10afd` and `04f5630`. Edits land in the
  repository; this plan's own phases follow the repository copy's gate mechanic, which persists the
  plan to `plans/<slug>.md` and edits a pull request with `gh api --method PATCH`.

## Approach

State the handoff contract once in the skill's delegation prompt list and once in each agent file,
in the same vocabulary, then make the `complex` band name an agent like the other two.

The contract is subtractive. Each agent file gains three rules — run the verification, cap the
report at 15 lines and lead with the verdict, never list the changed files — and the skill's
delegation bullet is replaced by the same contract plus the overflow path it must supply. The
clause that sends a failed verification to the main session is replaced by a `SendMessage` round
trip to the same agent, bounded at one and stated as a background run the turn may end on.

The `complex` band then becomes a two-line change in the skill plus a copy of
`implement-standard.md` with `name`, `description`, `model` and `effort` changed, and the
statements that still route a phase to the main session are removed.

## Files

### Phase 1

| Path | Change |
| --- | --- |
| `wsl/user/.claude/skills/spec/SKILL.md` (second amendment) | Cut `A resumed subagent runs in the background, so the turn may end at the `SendMessage` call with `Status: in progress`, and the phase closes when the task notification arrives`. Separate the two hand-back events: a reported blocker or material gap goes straight to the question-and-re-specify path with no `SendMessage`, and only a disagreement between the agent's claimed success and step 6 gets the round trip. State that the round trip is triage rather than a retry, and that the resume is chosen for the warm prompt cache and the files already read |
| `wsl/user/.claude/skills/spec/SKILL.md` | Step 5's **Length-capped** bullet gains "at most 20 lines". In **Delegating the implementation**, the `A report cap, and what the report must state` bullet is replaced by the 15-line exceptions-only contract and a bullet naming the overflow file's absolute path. The sentence `Where the work fails verification, fix it in this session` is replaced by the `SendMessage` round trip to the id the `Agent` call returned, its one-round bound, and the instruction to load `SendMessage` with `ToolSearch` (`select:SendMessage`) at that point, because a resumed session never ran step 1. The same section states the terminal case: one round trip per phase counting every verification failure; a second failure is a gap in the plan, so the turn ends with the verbatim failure reported, the working tree left dirty as evidence, `Status: in progress`, and the gap put to the user as a question whose answer is written into the plan before the phase is delegated afresh at the same band; and `SendMessage` reaching a subagent only inside the session that spawned it, so an unreachable id means the phase is re-delegated at the same band rather than repaired here |
| `wsl/user/.claude/agents/implement-mechanical.md` | Replace the final `Report within the length the delegation prompt sets` bullet with the three contract rules: run the phase's Verification steps and fix self-inflicted breakage, reporting pass or fail and the verbatim text of what still fails; report in at most 15 lines, verdict first, then only what `git` cannot show; never list the changed files or describe the change file by file, and send verbatim output over five lines to the overflow file the delegation prompt names |
| `wsl/user/.claude/agents/implement-standard.md` | The same three rules, worded identically |
| `README.md` | In the paragraph beginning `The two `implement-*` agents take one approved plan phase each`, the clause listing `the verification` among what is left to the delegating session becomes the two-sided arrangement: the agent runs the phase's verification, the delegating session re-runs it and owns the gate |

### Phase 2

| Path | Change |
| --- | --- |
| `wsl/user/.claude/agents/implement-complex.md` | New. `implement-standard.md` with `name: implement-complex`, `model: claude-opus-5`, `effort: high`, the same `tools` line, the same body including Phase 1's contract rules, and a `description` naming `Complexity: complex` and the band's definition from the skill's table. No other frontmatter field, and `omitClaudeMd` in particular is not set |
| `wsl/user/.claude/skills/spec/SKILL.md` | The Complexity table's `complex` row: `the main session` becomes `` `implement-complex` ``. The `Agent` field's allowed values become `implement-mechanical`, `implement-standard` or `implement-complex`. Step 5's `implement the phase, by delegation or in the main session` becomes delegation alone. **Delegating the implementation** opens with every PR phase delegating rather than with `Agent: main session` implements in place, and states that this session implements nothing |
| `README.md` | `Three subagent definitions` becomes `Four`; a table row for `implement-complex` (Opus 5, high effort); `The two `implement-*` agents` becomes `The three` |

### Phase 3

| Path | Change |
| --- | --- |
| `wsl/user/.claude/skills/spec/SKILL.md`, step 5 and step 12 | A runbook gate no longer rests at `in progress`. Step 5's runbook clause reports the numbered steps and continues to step 8 in the same turn; steps 6 and 7 still do not apply to it, while step 4's rule-file read still does, because a runbook phase authors the plan and the pull request body. Step 12's runbook paragraph drops `once the user confirms the steps` and the sentence beginning `The confirmation is taken at face value`: the merge is the confirmation, and `gh pr view` verifies it |
| `wsl/user/.claude/skills/spec/SKILL.md`, step 7 and the repair stop | Each stop writes the question the user must answer into the phase's `Notes` before ending the turn, with enough substance to answer it in a session that no longer holds the report. Step 7 writes the proposed narrower boundary beside the file count it already records. The repair stop writes the gap as a question and the verbatim text of the failing verification step, beside the round trip it already records |
| `wsl/user/.claude/skills/spec/SKILL.md`, step 11's opening and both stops (amendment) | Two defects the first delegation surfaced. Step 11 opens `Call `ExitPlanMode``, and step 2's new routing sends a resumed session there, which never entered plan mode and is forbidden to call it: that line carries the exception, and step 2 names the selector rather than the step. Both stops write a question into `Notes` under a bullet reading `nothing further committed`, so the question never reaches the remote: each stop commits the plan alone and pushes, as steps 3 and 9 already do, and the bullet says that none of the work is committed rather than nothing at all |
| `wsl/user/.claude/skills/spec/SKILL.md`, step 11 and step 2 | Step 11's selector currently reads `Implement the first phase whose `Status` is `not started`, and only that phase`, and step 12 advances a phase at `awaiting gate`. A phase at `in progress` matches neither. The selector takes the first phase not at `awaiting gate`, implements it only at `not started`, and at `in progress` sends it to a new parked-phase rule: report it as `Phase <n> of <total> — <name>: in progress` with `git status --short` and `git log --oneline` on its branch, put the plan's recorded question to the user under **Never assume**, write the answer into the plan, and resume at step 4, delegating afresh at the phase's band. Where the plan records no question the session died mid-phase: say so and re-delegate at the band on the existing tree, which is the repair stop's own dirty-tree behaviour. The status is not rewritten. The phase is never implemented in this session. Step 2's resume path replaces `Go to step 12` with the status deciding it: `not started` and `in progress` go to step 11, `awaiting gate` to step 12 |

## Verification

All three phases author markdown only, so the authoring falls under
`~/.claude/rules/authored-documents.md`.

1. `git diff` names no path outside the phase's Files table.
2. `awk 'length>100' <file>` returns nothing for prose lines in the agent files; tables and code
   blocks in `SKILL.md` and `README.md` already exceed it and are left alone.
3. `grep -n 'main session' wsl/user/.claude/skills/spec/SKILL.md` returns no line that assigns
   implementation to the main session. After phase 1 it still returns the step 5 and delegation
   lines; after phase 2 it returns only lines about what the main session keeps.
4. `grep -c 'at most 15 lines' wsl/user/.claude/skills/spec/SKILL.md wsl/user/.claude/agents/implement-*.md`
   reports one per file: two files after phase 1, three after phase 2.
5. `head -12 wsl/user/.claude/agents/implement-complex.md` shows `name: implement-complex`,
   `model: claude-opus-5`, `effort: high`, and a `tools` line identical to
   `implement-standard.md`.
6. `grep -n 'in progress' wsl/user/.claude/skills/spec/SKILL.md` shows, after phase 3, a rule that
   selects a phase at that status. Before phase 3 it shows only the writers of the status.
8. `grep -n 'confirms the steps' wsl/user/.claude/skills/spec/SKILL.md` and
   `grep -n 'taken at face value' wsl/user/.claude/skills/spec/SKILL.md` both return nothing after
   phase 3: no clause makes a runbook phase wait for the user's confirmation before its pull
   request opens. Do not grep the bare string `face value`, which also matches step 12's
   pre-existing `Never take the report at face value`.
10. `grep -n 'ExitPlanMode' wsl/user/.claude/skills/spec/SKILL.md` shows the step 11 call carrying
    the exception for a resumed session.
11. `grep -n 'commit the plan' wsl/user/.claude/skills/spec/SKILL.md` returns a line for step 3,
    step 9, step 7's stop and the repair stop.
9. Read step 2, step 5, step 7, step 11 and step 12 back in order and confirm each status a phase
   can carry has exactly one rule that acts on it, and that no path leaves a phase at
   `in progress` with no recorded question.
7. End to end, performed by the user because it writes outside the repository: run the three `cp`
   commands of `wsl/distros/ubuntu/scripts/07-install-claude-code.sh` lines 42-46 against the
   working tree, start a fresh `claude` session, and confirm `/agents` lists `implement-complex`
   and that `/spec` on a throwaway feature proposes a `complex` phase naming it.

## Phases

### Phase 1 — Handoff contract
- Status: awaiting gate
- Kind: feature
- Deliverable: a delegated phase verifies itself and hands back a 15-line exceptions-only report, and a failed re-run returns to the same agent instead of the main session
- Complexity: standard
- Agent: implement-standard
- Gate: PR
- Branch: feat/spec-phase-delegation-contract-phase-1
- PR: #145 https://github.com/TomBorglum/wsl-cloud-init/pull/145
- Scope: the four Phase 1 rows of Files. Verification steps 1 to 4
- Notes: banded `standard`, not `complex`: the edits are enumerated above and confined to the delegation contract, and no permission surface is touched. No repair round trip was needed; the delegating session removed one redundant phrase from step 5's cap bullet after verification passed. Reopened from `awaiting gate` after review found the repair path's terminal case undefined: PR #145 is amended rather than followed up, because nothing is merged yet. Reopened a second time: review found the background-run sentence true of every delegation and stated nowhere else, and the round trip applied to a reported blocker the agent had already answered. No repair round trip was needed on either amendment; the delegating session split one dense paragraph after verification passed

### Phase 2 — The complex band
- Status: awaiting gate
- Kind: feature
- Deliverable: a `complex` phase is delegated to `implement-complex` on Opus 5, and no plan phase routes implementation to the main session
- Complexity: standard
- Agent: implement-standard
- Gate: PR
- Branch: feat/spec-phase-delegation-contract-phase-2
- PR: #146 https://github.com/TomBorglum/wsl-cloud-init/pull/146
- Scope: the three Phase 2 rows of Files. Verification steps 1, 2, 4 and 5
- Notes: `implement-complex` cannot implement its own introduction — `~/.claude/agents/` is populated by `cp` at provision time, so the first phase able to use it is one planned after reprovisioning. No repair round trip was needed; the delegating session re-wrapped the `Agent` field paragraph to 100 columns after verification passed, because the longer value list pushed one line to 101. The agent's report listed its changed files, which its own contract forbids; the work is unaffected

### Phase 3 — The parked phase
- Status: awaiting gate
- Kind: feature
- Deliverable: a session resumed on a phase at `Status: in progress` reads its next action and the question it stopped on from the plan, instead of matching neither step 11's selector nor step 12's gate
- Complexity: standard
- Agent: implement-standard
- Gate: PR
- Branch: feat/spec-phase-delegation-contract-phase-3
- PR: #147 https://github.com/TomBorglum/wsl-cloud-init/pull/147
- Scope: the four Phase 3 rows of Files. Verification steps 1, 2, 6, 8, 9, 10 and 11
- Notes: this gap predates the plan. Step 7's thin-phase stop already produces an unselectable phase, and phase 1's repair stop adds a second producer. Kept out of phase 1 so that pull request stays inside its own deliverable. Widened during specification from one Files row to three: the user settled that a runbook phase opens its pull request at once, which removes it as a producer, and that each stop writes its own question into the plan, without which a cleared session cannot ask a specific question. One round trip used: the first delegation implemented the three rows as specified and reported two defects in the specification — step 2 routing a resumed session into step 11's `ExitPlanMode` call, and the question written to `Notes` never being committed — plus one error in this plan's own Files row about step 4. The round trip carried the fixes and verification then passed; the delegating session changed one bullet from a noun phrase to the active voice afterwards

## Out of scope

- The stale installed copy at `~/.claude/skills/spec/`. Reprovisioning or the `cp` of verification
  step 6 is the user's act.
- `Agent(fork)` as a phase implementer.
- Factoring the three agent files' shared body into one file.
- The `Explore` agent file itself. Only the skill's step 5 cap changes; `explore.md` keeps its
  frontmatter-only form.
- `CLAUDE_CODE_SUBAGENT_MODEL` and the `modelSettings` block in
  `wsl/user/.claude/settings.json`. `implement-complex` carries its own `model` and `effort`, so
  neither needs changing.
