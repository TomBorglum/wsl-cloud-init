# Fix the spec skill's gate advance

## Context

Two defects in `/spec`'s gate-advance path, both seen on
`/home/tombo/projects/stock-picker/plans/unsupervised-feature-engineering.md` after Phase 1's
PR #317 merged.

**The loop.** Step 2's resume routing sends any phase at `awaiting gate` to step 12. Step 12
verifies the merge, reports the phase `complete`, writes nothing to the plan — the standing rule
**An approved plan lives in the repository** forbids a post-merge write — and prints `/clear` then
`/spec plans/<slug>.md`. The resumed session reads the same `awaiting gate`, re-enters step 12, and
repeats. Nothing ever records that a gate closed, so Phase 2 at `not started` is unreachable. The
plan file confirms it: `plans/unsupervised-feature-engineering.md:338` holds
`Status: awaiting gate` against a PR whose state is `MERGED`. Step 12's own opening sentence
("Entered when the user reports a merge done") contradicts step 2 item 4, which enters it from
status alone with no report.

**The worktree.** Step 12 item 2 instructs the session to "put the base branch back at its
refreshed remote tip". In a linked worktree the base branch is held by the primary checkout and
git refuses it:

```
fatal: 'main' is already used by worktree at '/home/tombo/projects/stock-picker'
```

The command the session improvised piped each step to `tail`, so `&&` read tail's exit status 0
and `git reset --hard origin/main` ran after the failed checkout, rewriting the phase branch
`feat/unsupervised-feature-engineering-phase-1` to `origin/main`. The work was already merged, so
nothing was lost that time.

Outcome: a resumed session advances past a merged gate to the next phase, and no step in the skill
ever checks out or resets the base branch.

## Decisions

- The loop is broken by verification, not by a new status. Step 2's resume walks the phase blocks
  and calls `gh pr view` on each phase at `awaiting gate`, passing over the merged ones. The
  standing rule against writing to the plan after a merge is untouched, and `Status` keeps its
  three values.
- The base branch is never checked out. Every phase branch is cut from `origin/<base>`, which
  behaves identically in a worktree and a primary checkout.
- `<base>` comes from `gh pr view <number> --json baseRefName` on the previous phase's pull
  request, and on the first phase from
  `gh repo view --json defaultBranchRef --jq .defaultBranchRef.name`. Both were run against this
  repository on `gh` 2.46.0 and returned `main`; `baseRefName` and `state` are both documented
  `gh pr view --json` fields, and requesting them does not query the sunset `projectCards` field
  that **A pull request is edited through the REST API** warns about.
- Step 2's walk requests `state` and step 11 item 1 requests `baseRefName`, in two calls rather
  than one combined call. A resumed session reads either block cold, and step 11 is reachable
  without a walk, so each block states its own source.
- The merged phase branch is left in place. Step 12's report names it and says its work is merged.
  The next phase cuts from `origin/<base>` regardless, so the stale branch changes nothing and the
  skill deletes no branch unsupervised.
- No rule is added about piping a git command whose exit status gates a later command. Removing
  the branch movement removes the only destructive `&&`-chained git step the skill had.
- Step 12 item 2 loses its `git fetch`. Step 11 item 1 fetches before cutting the branch, so the
  gate's fetch is redundant.
- The skill is one phase, at the user's direction at step 8, rather than one phase per defect.
- The Verification fold squeezes runs of spaces. `tr '\n' ' '` alone leaves a wrapped line's
  indent, so four spaces stand where the phrase has one and a literal `grep -F` misses it. Steps 6
  and 7 both wrap across an indented continuation and both read `0` against the finished text until
  `tr -s ' '` is in the pipe. Corrected during Phase 1 against the base values, which are `0` for
  both either way, so the fold's defect could not show until the text landed. The phrases the steps
  assert and their Pass values are unchanged.

## Approach

Six replacements in `wsl/user/.claude/skills/spec/SKILL.md`. The replacement text is fixed here;
nothing is left to the implementer's wording. Line numbers are against base `d69114a` and are a
locator, not an instruction — match on the quoted text.

### Edit 1 — step 2, resume item 4 (lines 173–174)

Replace:

```markdown
4. Do not call `EnterPlanMode`. The `Status` of the phase the session lands on decides the step:
   `not started` and `in progress` go to the selector in step 11, `awaiting gate` goes to step 12.
```

With:

```markdown
4. Do not call `EnterPlanMode`. Walk the phase blocks in order, verifying each phase at
   `awaiting gate` with `gh pr view <number> --json state`. State `MERGED` means the phase is
   finished: report it `complete` under **A phase is reported as n of total**, and continue the
   walk past it. Any other state goes to step 12. Once the walk has passed every gate, the first
   phase at `not started` or `in progress` goes to the selector in step 11, and where no phase
   remains the plan is finished and step 12's closing paragraph says how to report it. The walk
   writes nothing to the plan. A merged phase keeps `Status: awaiting gate` there permanently, so
   a session routing on that status alone re-verifies the same merge on every resume and never
   reaches the next phase.
```

### Edit 2 — step 12, opening sentence (line 496)

Replace:

```markdown
Entered when the user reports a merge done, whether in the implementing session or a resumed one.
```

With:

```markdown
Entered when the user reports a merge done, and from step 2's walk when a phase at `awaiting gate`
is not merged.
```

### Edit 3 — step 11, closing-order item 1 (lines 370–374)

Replace:

```markdown
1. Create the phase branch from the current remote base branch: `feat/<slug>-phase-<n>` for a
   `feature` or `uniform` phase, `docs/<slug>-phase-<n>` for a `docs` phase or a runbook. Where
   that base has moved since step 10 recorded the Verification outputs, re-run each of the phase's
   commands here, while the tree still matches the base, and write the refreshed output into its
   step: a baseline measured on a base that no longer exists proves nothing.
```

With:

```markdown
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
```

### Edit 4 — step 12, item 2 (lines 498–500)

Replace:

```markdown
2. `state` is `MERGED`: report the phase `complete` and write nothing into the plan, which the
   merge has already carried onto the base branch. Run `git fetch`, put the base branch back at
   its refreshed remote tip, print `/clear` then `/spec plans/<slug>.md`, and end the turn.
```

With:

```markdown
2. `state` is `MERGED`: report the phase `complete` and write nothing into the plan, which the
   merge has already carried onto the base branch. Leave the working tree on the phase branch and
   name that branch in the report, with the fact that its work is merged. Move no branch and reset
   nothing: step 11 item 1 cuts the next phase from `origin/<base>`, so the base branch needs no
   local checkout here, and a `git reset --hard` onto it rewrites whichever branch the tree is on.
   Print `/clear` then `/spec plans/<slug>.md`, and end the turn.
```

### Edit 5 — standing rule **A phase is reported as n of total** (line 109)

The walk of edit 1 verifies a merge outside step 12, which the rule's current wording excludes.
Replace `after step 12 verifies `state MERGED`` with ``after `gh pr view` reports `state MERGED```,
leaving the rest of the sentence as it stands.

### Edit 6 — same rule, step list (line 106)

Replace `in step 11 and step 12 alike` with `in step 2, step 11 and step 12 alike`, so the walk's
own report is held to the rule.

## Files

- `wsl/user/.claude/skills/spec/SKILL.md` — the only file edited. Six replacements, all quoted
  above.
- `/home/tombo/.claude/skills/spec/SKILL.md` — the installed copy, which
  `wsl/distros/ubuntu/scripts/07-install-claude-code.sh:42` writes with `cp` at provisioning time.
  Identical to the repository copy at base `d69114a`. Copied over by the user after the merge; not
  part of the phase, as in `plans/tighten-the-spec-skill.md` and
  `plans/weed-the-spec-skills-defects.md`.
- `~/.claude/rules/authored-documents.md` — the rules this phase's prose obeys. No departure from
  them.
- `~/.claude/CLAUDE.md`, **What brevity never costs** — the clause that protects the verbatim
  command text and the rationale clauses in edits 3 and 4 from being cut as narration.

## Verification

Steps 1–9 run from the repository root with
`S=wsl/user/.claude/skills/spec/SKILL.md`, the file folded to one line and its runs of spaces
squeezed, so a phrase that wraps across an indented continuation still matches:

```
tr '\n' ' ' < "$S" | tr -s ' ' | grep -cF -- '<phrase>'
```

Outputs below are against the unchanged tree at base `d69114a`. Each step passes on the value in
the Pass column.

| Step | Phrase | Base `d69114a` | Pass |
| --- | --- | --- | --- |
| 1 | `` `awaiting gate` goes to step 12 `` | 1 | 0 |
| 2 | `Walk the phase blocks in order` | 0 | 1 |
| 3 | `put the base branch back at` | 1 | 0 |
| 4 | `git switch -c <branch> origin/<base>` | 0 | 1 |
| 5 | `defaultBranchRef` | 0 | 1 |
| 6 | `Never check the base branch out` | 0 | 1 |
| 7 | `Move no branch and reset nothing` | 0 | 1 |
| 8 | ``Entered when the user reports a merge done, whether in the implementing session or a resumed one.`` | 1 | 0 |
| 9 | ``after step 12 verifies `state MERGED` `` | 1 | 0 |

10. `tr '\n' ' ' < "$S" | tr -s ' ' | grep -cF -- 'in step 2, step 11 and step 12 alike'` — base `d69114a`
    prints `0`; passes on `1`.

11. **Judgement:** read the final text of step 2 item 4, step 11 closing-order item 1, step 12's
    opening sentence and step 12 item 2, and the standing rule **A phase is reported as n of
    total**. All of these must hold:
    - The walk states three outcomes: a merged gate is passed over, any other state goes to
      step 12, and a plan with no phase left is reported by step 12's closing paragraph.
    - No instruction anywhere in the file checks out, resets or otherwise moves the base branch.
      `git reset --hard` appears once, in edit 4, as a prohibition.
    - Step 11 item 1 names a source for `<base>` on the first phase and on every later phase.
    - The numbered lists still number continuously and the fenced blocks still close.
    - The prose obeys `~/.claude/rules/authored-documents.md`.

## Phases

### Phase 1 — Fix the gate advance
- Status: awaiting gate
- Kind: docs
- Deliverable: A resumed `/spec` session advances past a merged phase gate to the next phase, and
  every phase branch is cut from `origin/<base>` without the base branch being checked out, so the
  skill works in a git worktree.
- Complexity: mechanical — the six replacements are enumerated with their text fixed
- Agent: implement-mechanical
- Gate: PR
- Branch: docs/fix-the-spec-skills-gate-advance-phase-1
- PR: #164 — https://github.com/TomBorglum/wsl-cloud-init/pull/164
- Scope: All six edits in the Approach section, applied to
  `wsl/user/.claude/skills/spec/SKILL.md` in the order they are written. Verification steps 1–11
  cover it.
- Notes: Verification steps 6 and 7 read `0` against the finished text under the fold as the
  approved plan wrote it. Both phrases are present once; `tr '\n' ' '` cannot match a phrase that
  wraps across an indented continuation. The fold now squeezes spaces, as Decisions records. No
  round trip: the text needed no repair.

## Out of scope

- Syncing the installed copy at `~/.claude/skills/spec/`. Provisioning writes it with `cp`, so this
  machine keeps the old text until the user copies it over.
- Repairing `feat/unsupervised-feature-engineering-phase-1` in the stock-picker worktree. Its work
  is merged and the branch is stale either way; the next phase cuts from `origin/main`.
- A rule against piping a git command whose exit status gates a later command, declined at step 7.
- Deleting merged phase branches, declined at step 7.
- A terminal `merged` or `complete` value for `Status`, declined at step 7.
- Supporting a base branch that is not the previous phase's `baseRefName` or the repository's
  default branch. The skill has never supported a stacked base and no defect reported one.

## Open questions

None.
