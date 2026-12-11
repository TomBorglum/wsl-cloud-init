# Weed the spec skill's defects

## Context

A `/spec` run reported eleven defects in the skill's own text, nine of which are genuine (the
reporter attributed three further mistakes to itself and asked that the fix not over-correct for
them). Two defects cost real work: contradictions inside an approved plan reached the implementing
subagent and were resolved by its silent judgement, and `.spec/spec-calibration.md` is an append
target nothing creates, so every phase run in a repository other than this one has appended
nothing.

Eight fixes land in one phase: the skill is one artefact, and splitting prose edits across gates
costs more in ceremony than it buys in review. The defects the fix does **not** address, because
the reporter owned them, are printing the resume pair at a phase gate, wrapping a one-phase plan in
gate ceremony, and gathering a calibration figure before establishing anywhere to put it.

Two things the run praised are preserved unchanged: the delegation section's "Verify in item 6
against the plan, never against the subagent's report", and the practice of naming exact line
ranges and specific facts in a `Judgement:` step. This plan's own Verification uses that pattern.

## Decisions

- **One phase.** All eight fixes, three files, one pull request.
- **`SKILL.md`'s body stays at or under 499 lines.** The house measure is `sed -n '15,$p' | wc -l`,
  excluding frontmatter. It is at 493. The fixes add 16 lines, so 14 named donor lines of
  narration are cut to pay for them, landing the body at 495. No new reference file: the body is where rules that must hold
  mid-task belong, and Claude Code renders `SKILL.md` once per session and never re-reads it.
- **Donors are narration only.** No rule is cut, and no rationale whose absence would stop a rule
  being followed. Every donor is named in the Approach with its replacement text.
- **Finding 1 resolves by dropping the prohibition.** A one-phase plan reports in the same form,
  with the same gate and the same ceremony, as any other.
- **Finding 6 resolves by deleting the line-based sizing rationale**, not by adding a line bound.
  The ten-file bound stays the only size check, and step 8 stops claiming a line standard the
  skill never enforced.
- **Finding 2 is a wording defect in the reference, not a missing rule.** `references/calibration.md`
  says "the approval gate", which a session read as the phase gate. It becomes "the plan-approval
  gate", and item 10 states that a phase gate prints no pair.
- **Finding 10 resolves by naming the measurement point**, not by moving it. The row's figures are
  the session's totals at the moment the row is written, exact at that point, and not revised if
  the session continues.
- **Finding 8 records overrides beside the rule paths in Verification**, the one place that already
  names rule files and that both item 4 and the delegation prompt already point at.
- **This phase declares `Kind: docs`**, the kind it introduces. The current skill does not yet
  define that value; a session implementing this phase will not find it in the Kind table. The
  phase's `Notes` says so. Division rules are moot for a single-phase plan.
- **Immaterial choices made without asking:** `Outcome` sits between `Trigger` and
  `Tokens by model`; its values are `gate`, `abandoned-thin` and `abandoned-repair`; the four
  existing rows take `gate`; a `docs` phase branches as `docs/<slug>-phase-<n>`, the prefix a
  runbook already uses; the re-baseline check lands in closing-order item 1 rather than item 6,
  because at item 1 the working tree still matches the base and no second checkout is needed.
- **Commit and PR type is `feat(spec):`**, the house precedent for this path: the skill is
  provisioned to users, so a change to it alters what they receive.

## Approach

All paths below are relative to `wsl/user/.claude/skills/spec/` unless stated. Line numbers are
against the unchanged tree at base `db00f08` and are a locator, not a contract.

### Donor cuts (14 lines)

| Lines | Cut | Replacement |
| --- | --- | --- |
| 25–29 | `in every later turn of the interview,` | Redundant with "from invocation until the plan is approved". Paragraph reflows to 4 lines |
| 31–36 | The exception index's six lines | One sentence listing all six rules, reflowed to 5 lines (below) |
| 150–151 | `The argument decides which path the skill takes.` | Announces what the table below covers. Paragraph becomes the one line `Never infer the path from anything else, and never go looking for a plan the user did not name.` |
| 166–169 | `An approved plan is `plans/<slug>.md` in the repository, so a resume argument is normally that path.` | Already stated by closing-order item 2 and step 12. Paragraph reflows to 3 lines |
| 182–185 | `Plan mode is what enforces this skill's restrictions, not frontmatter:` | Paragraph becomes `Call `EnterPlanMode` unless the session is already in it; if it already is, continue in it rather than re-entering. No write can be auto-approved while planning, and the mode supplies both the draft plan's path and the `ExitPlanMode` approval gate.` (3 lines) |
| 211–213 | `Query results inform the questions asked in the next step, so research precedes the interview.` | The step order already shows it. Paragraph reflows to 2 lines |
| 217–221 | `four questions in one call collect four answers for one model turn, where asking them separately costs four` | Becomes `batching costs one model turn where asking separately costs one each`. Paragraph reflows to 4 lines |
| 263–266 | `Roughly 100 changed lines reviews comfortably and 1000 does not, and the number of files touched weighs as much as the lines.` | Finding 6. Paragraph becomes `Size follows from the slice; it does not set it. Nothing caps the number of phases and nothing prefers fewer; where a feature slices into more than about five, ask whether to narrow the feature first.` (3 lines) |
| 337–338 | `Keep the plan scannable but detailed enough to execute without re-deriving the research.` | Step 10's new self-check mandates the same completeness. The paragraph reflows to 9 lines |
| 373–374 | `, so a session that dies mid-phase loses nothing` | The parked-phase section states the same case. Item 3 becomes one line |
| 409–414 | `The branch, the verification, the commits, the pull request and the plan edits are unchanged.` | Repeats the list in the paragraph above it. Becomes `Items 1 to 10 are unchanged.`; paragraph reflows to 5 lines |
| 443–446 | `The loop is implement, verify, repair once, re-specify, re-delegate.` | Recaps the two paragraphs above it. Paragraph reflows to 3 lines |
| 499–501 | `` `state` is the only strategy-independent signal.`` | Item 2 already acts on `state`. Item 4 reflows to 2 lines |
| 503–504 | `through the pull request step 11 opens` and `, and item 1's `gh pr view` call verifies it like any other phase's` | Both restate step 11 and item 1. The paragraph becomes the one line `A runbook phase reaches this step the same way: the merge confirms the steps ran.` |

Lines 31–36 become:

```
**A phase gate is a stop**, **A feature phase stays thin**, **A phase is reported as n of total**,
**An approved plan lives in the repository**, **A pull request is edited through the REST API** and
the second clause of **Explore is the only subagent before approval**, which governs which
subagent implements a phase, are the exception to the time limit: they hold after approval too, for
as long as the plan has an unfinished phase, and across a cleared session.
```

### 1. Finding 1 — one report form (lines 110–111)

In **A phase is reported as n of total**, `Do not report a one-phase plan in the vocabulary of
gates and phases.` becomes `A one-phase plan is no exception.` The rest of the rule stands.

### 2. Finding 2 — the gate prints no pair (item 10, lines 396–398)

Item 10 gains `print no `/clear` pair,` before `and end the turn`. In
`references/calibration.md` § Resuming, `The skill prints this pair at the approval gate and after
each verified merge` becomes `The skill prints this pair at the plan-approval gate of step 11 and
after each verified merge, and never at a phase gate`.

### 3. Finding 6 — the retired sizing rationale

Donor cut at lines 263–266, above. No line bound is added.

### 4. Finding 7 — the `docs` kind (lines 237–245)

The Kind table gains a third row, after `uniform`:

```
| `docs` | Ships prose: a document, a reference page, a skill, a README | By the document, or by a section a reader can act on alone |
```

The paragraph at 242–245 gains a closing sentence, reflowing to 6 lines:

```
A `docs` phase is judged by what a reader can do or know once it merges; it needs no caller and no
entry point, so **Slicing a feature** does not apply to it, and where a change ships prose and code
the `docs` phase follows the `feature` phase whose behaviour it documents.
```

In step 9 (line 329), `` `Kind` is `feature` or `uniform`, from step 8 `` becomes
`` `Kind` is `feature`, `uniform` or `docs`, from step 8 ``.

Closing-order item 1 carries the branch prefix, in the same edit as finding 11 below.

### 5. Findings 4 and 5 — the plan read against itself (step 10, after line 350)

A new paragraph, after the Verification-baseline paragraph and before `If the review surfaces a new
ambiguity`:

```
Then read the plan against itself. Every literal the Approach mandates must survive the patterns
Verification greps for; the plan's prose must obey the register rules its Decisions set; every
Verification assertion must hold of what the Approach fixes; and every artefact the phase writes
must have its content fixed here, not left to the implementer. A contradiction is a question for
step 7 where it is material, an edit where it is not.
```

### 6. Finding 8 — overrides beside the rule paths

The **Verification** bullet (lines 299–304) gains a closing sentence, reflowing to 7 lines:
`Where the plan departs from one of those rules, the departure is written beside the path it
departs from, naming what replaces it and where it applies.`

Closing-order item 4 (lines 375–378) gains `, and read any override the plan wrote beside the path`
after `both where the phase writes both`, reflowing to 5 lines.

The delegation prompt's rule-file bullet (lines 422–423) becomes:

```
- The rule files of item 4, by path, and verbatim any override the plan wrote beside a path. A
  subagent starts in its own context, so the item 4 read does not carry into it.
```

### 7. Finding 11 — a baseline that still means something

Step 10's baseline paragraph (line 347) gains `, with the base commit the tree was at` after
`record its output in the step`. The paragraph stays 4 lines.

Closing-order item 1 (lines 369–370) becomes:

```
1. Create the phase branch from the current remote base branch: `feat/<slug>-phase-<n>` for a
   `feature` or `uniform` phase, `docs/<slug>-phase-<n>` for a `docs` phase or a runbook. Where
   that base has moved since step 10 recorded the Verification outputs, re-run each of the phase's
   commands here, while the tree still matches the base, and write the refreshed output into its
   step: a baseline measured on a base that no longer exists proves nothing.
```

Item 6 is unchanged: it still compares against what the step records, which item 1 has refreshed.

### 8. Finding 3 — the table is created when absent (item 9, lines 393–395)

Item 9 becomes:

```
9. Write `Status: awaiting gate` and the PR number and URL into the phase block, append the
   phase's row to `.spec/spec-calibration.md` as `references/calibration.md` specifies, creating
   that file from the reference where it does not exist (a runbook phase appends none), commit both
   with the plan in one commit, and push.
```

`references/calibration.md` becomes the single source for everything about the table, gaining four
sections and losing nothing it already holds:

- **`## Creating the table`** — the skeleton written when `.spec/spec-calibration.md` is absent: an
  `# Calibration` heading, then this sentence verbatim:

  ```
  Each row covers one phase attempt. `references/calibration.md` holds the columns, the collection
  protocol and the rule this table is read against.
  ```

  then an empty `## Configuration notes` section, and a `## Table` section carrying only the header
  and separator rows:

  ```
  | Phase | Session | Orchestration | Band | Trigger | Outcome | Tokens by model | Round trips | Changed files |
  | --- | --- | --- | --- | --- | --- | --- | --- | --- |
  ```

- **`## Collection protocol`** — the seven bullets now in `.spec/spec-calibration.md`, moved
  verbatim, with the token-figures bullet gaining the measurement point of finding 10:

  ```
  - A row's figures are the session's totals at the moment the row is written: item 9 for a row
    that reached its gate, the stop for an abandoned one. They are exact at that point and are not
    revised if the session continues. `Never an estimate` binds the figure to what the script
    printed, not to the session's final total.
  ```

- **`## Decision rule`** — the four branches and the five limits now in `.spec/spec-calibration.md`,
  moved verbatim, plus one branch for finding 9:

  ```
  - Rows whose `Outcome` is not `gate` are the cost of a band set too low. They are excluded from
    the consumption comparisons above, which compare attempts that finished, and counted in the
    round-trip branch: an abandoned attempt weighs as a round trip on the band it ran at.
  ```

- **`## Columns`** — the nine column definitions now in `.spec/spec-calibration.md`, moved
  verbatim, plus:

  ```
  - `Outcome`: what became of the attempt this row covers. `gate` where it reached item 9,
    `abandoned-thin` where item 7's thin-phase check stopped it, `abandoned-repair` where the
    second verification failure stopped it. A phase that took two attempts has two rows.
  ```

  The existing `Tokens by model` definition keeps its text; its gathering stays in `## What each
  column takes`, which the file already carries.

`.spec/spec-calibration.md` (repository root) is rewritten to hold only data and a pointer: the
`# Calibration` heading, the same pointer sentence `## Creating the table` specifies, the existing
`## Configuration notes` verbatim, and the existing `## Table` with `Outcome` added to the header and separator and `gate` filled into all
four existing rows. Its `## Collection protocol`, `## Decision rule` and `## Columns` sections are
deleted, having moved to the reference.

### 9. Finding 9 — an abandoned attempt appends its row

Closing-order item 7 (lines 385–390) gains `append the attempt's row as `abandoned-thin`,` before
`commit the plan`, and `commit the plan alone and push` becomes `commit the plan and the row alone
and push`. It reflows to 7 lines.

The repair stop's second bullet (lines 450–453) gains `appends the attempt's row as
`abandoned-repair`,` before `then commits`, and `commits the plan alone and pushes` becomes
`commits the plan and the row alone and pushes`. It stays 4 lines.

## Files

- `wsl/user/.claude/skills/spec/SKILL.md` — the body goes from 493 to about 495 lines against the
  499 cap: +16 from the eight fixes, −14 from the named donors. Where the named donors
  leave the body over 499, the phase stops and reports it rather than cutting a rule to fit.
- `wsl/user/.claude/skills/spec/references/calibration.md` — gains `## Creating the table`,
  `## Collection protocol`, `## Decision rule` and `## Columns`; its § Resuming wording is fixed.
  No cap applies to a reference file.
- `.spec/spec-calibration.md` — rewritten to the table, the configuration notes and a pointer. The
  four existing rows keep every figure they carry.
- `scripts/calibration-row.sh` — not modified. `Outcome` comes from the plan, not the script.
- `wsl/user/.claude/skills/spec/references/bands.md` — not modified. A `docs` phase carries a band
  like any other.

## Verification

Run from `wsl/user/.claude/skills/spec/` except where a step names another path. Base commit
`db00f08`; every output below was recorded against the unchanged tree at that commit. Rule files
this phase authors under: `~/.claude/rules/authored-documents.md`, with no override.

1. `sed -n '15,$p' SKILL.md | wc -l` — at or under `499`; `495` is the expected figure. Unchanged
   tree: `493`.
2. `grep -c 'vocabulary of gates and phases' SKILL.md` — `0`. Unchanged tree: `1`.
3. `grep -c 'Roughly 100 changed lines' SKILL.md` — `0`. Unchanged tree: `1`.
4. `grep -cF '| `docs` |' SKILL.md` — `1`, the Kind table's third row. Unchanged tree: `0`.
5. `grep -ciF 'override' SKILL.md` — `3`: closing-order item 4, the delegation bullet, and the
   pre-existing `this rule overrides it` in **Explore is the only subagent before approval**.
   Unchanged tree: `1`.
6. `grep -cF 'abandoned-thin' SKILL.md` and `grep -cF 'abandoned-repair' SKILL.md` — `1` each.
   Unchanged tree: `0` each.

Steps 7 to 14 defeat line wrapping by joining the file into one line first, so each returns `1`
when the phrase is present whatever column it wraps at. Every one of them returns `0` against the
unchanged tree.

7. `tr '\n' ' ' < SKILL.md | grep -cF 'A one-phase plan is no exception'` — `1`.
8. `tr '\n' ' ' < SKILL.md | grep -cF 'print no `/clear` pair'` — `1`.
9. ``tr '\n' ' ' < SKILL.md | grep -cF '`Kind` is `feature`, `uniform` or `docs`, from step 8'`` —
   `1`.
10. ``tr '\n' ' ' < SKILL.md | grep -cF 'for a `docs` phase or a runbook'`` — `1`.
11. `tr '\n' ' ' < SKILL.md | grep -cF 'read the plan against itself'` — `1`.
12. `tr '\n' ' ' < SKILL.md | grep -cF 'departs from one of those rules'`,
    `tr '\n' ' ' < SKILL.md | grep -cF 'read any override the plan wrote beside the path'` and
    `tr '\n' ' ' < SKILL.md | grep -cF 'verbatim any override the plan wrote beside a path'` — `1`
    each, the three places finding 8 touches.
13. `tr '\n' ' ' < SKILL.md | grep -cF 'base commit the tree was at'` and
    `tr '\n' ' ' < SKILL.md | grep -cF 'while the tree still matches the base'` — `1` each.
14. `tr '\n' ' ' < SKILL.md | grep -cF 'where it does not exist'` — `1`, in item 9.
15. `grep -cF 'plan-approval gate' references/calibration.md` — `1`. Unchanged tree: `0`.
16. `grep -cF '## Creating the table' references/calibration.md`,
    `grep -cF '## Collection protocol' references/calibration.md`,
    `grep -cF '## Decision rule' references/calibration.md` and
    `grep -cF '## Columns' references/calibration.md` — `1` each. Unchanged tree: `0` each.
17. `grep -ciF 'outcome' references/calibration.md` — `3` or more: the column definition, the
    decision-rule branch, and the header row under `## Creating the table`. Unchanged tree: `0`.
18. From the repository root, `grep -c '^| ' .spec/spec-calibration.md` — `6`: header, separator
    and four data rows, none lost. Unchanged tree: `6`.
19. From the repository root, `grep -c '| gate |' .spec/spec-calibration.md` — `4`. Unchanged
    tree: `0`.
20. From the repository root, `grep -cF '## Decision rule' .spec/spec-calibration.md` and
    `grep -cF '## Columns' .spec/spec-calibration.md` — `0` each, both moved to the reference.
    Unchanged tree: `1` each.
21. From the repository root, `grep -cF 'references/calibration.md' .spec/spec-calibration.md` —
    `1` or more, the pointer. Unchanged tree: `0`.
22. From the repository root, `grep -cF '2026-12-10' .spec/spec-calibration.md` — `1`; the
    configuration note survives the rewrite. Unchanged tree: `1`.
23. From the repository root,
    `diff <(sed -n '1,14p' wsl/user/.claude/skills/spec/SKILL.md) <(git show db00f08:wsl/user/.claude/skills/spec/SKILL.md | sed -n '1,14p')`
    — no output; the frontmatter is untouched. Unchanged tree: no output.
24. From the repository root, `git diff --numstat` and `git status --short` name exactly
    `wsl/user/.claude/skills/spec/SKILL.md`,
    `wsl/user/.claude/skills/spec/references/calibration.md` and `.spec/spec-calibration.md`, and
    nothing else. Unchanged tree: no output from either.
25. `Judgement:` read these ranges of the edited `SKILL.md` and check the five facts in each:
    - **The exception index** (the paragraph after `## Standing rules`) — it names six rules, all
      six spelled exactly as their headings, and states one scope for all of them.
    - **The Kind table and the paragraph under it** (step 8) — three rows; the `docs` row's
      `Divided` cell names no vertical slice; the paragraph says **Slicing a feature** does not
      apply to `docs`; nothing in **Slicing a feature** mentions lines.
    - **Step 10** — three paragraphs: the Context7 query, the baseline with the base commit, the
      self-check; the self-check's four clauses each name a section of the plan; the
      ambiguity-return paragraph still closes the step.
    - **Closing-order items 1, 4, 7 and 9** — item 1 names three branch prefixes and the moved-base
      re-run; item 4 names both rule files and the override; item 7 appends `abandoned-thin` and
      commits the plan and the row; item 9 creates the table when absent.
    - **The delegation section and the repair stop** — the rule-file bullet carries the override
      verbatim; `Verify in item 6 against the plan, never against the subagent's report` is
      unchanged, word for word; the repair stop's second bullet appends `abandoned-repair`.

## Phases

### Phase 1 — Weed the eight defects
- Status: awaiting gate
- Kind: docs
- Deliverable: A plan's approval gate reads the plan against itself; a prose phase declares a kind
  whose rules fit it; a one-phase report has one unambiguous form; a phase gate prints no resume
  pair; a plan can record an override of a path-scoped rule where both the session and its subagent
  will read it; a phase's verification baseline is refreshed when its base has moved; and
  `.spec/spec-calibration.md` is created when absent and records every attempt, abandoned ones
  included.
- Complexity: standard
- Agent: implement-standard
- Gate: PR
- Branch: docs/weed-the-spec-skills-defects-phase-1
- PR: #161 — https://github.com/TomBorglum/wsl-cloud-init/pull/161
- Scope: Every edit in the Approach, in its order: the 14 donor cuts first, then fixes 1 to 9. All
  25 Verification steps cover it.
- Notes: One round trip. It was not a verification failure: all 25 steps passed on the first
  hand-back. Three sentences in `references/calibration.md` were left false by fix 8, which moves
  the columns and the decision rule out of `.spec/spec-calibration.md`, and the sentence stating
  what the table is for was dropped from the data file with nowhere left to live. The subagent
  flagged both and declined them as out of scope, so they went back to it rather than being
  edited here. Step 1 lands at 496, not the expected 495: the inline paragraph needs six lines at
  100 columns where the donor table predicted five. Two plan defects, neither blocking: the
  Approach miscounted the reference’s existing sections (6 collection-protocol bullets, not 7; 8
  column definitions, not 9; 4 limits, not 5), and the new exception index drops the REST-API
  rule’s narrower scope, “from invocation to the last merged phase”, in favour of the shared one,
  which follows from text the plan quoted verbatim. `Kind: docs` is the kind this phase introduces; the skill as it stands defines only
  `feature` and `uniform`, so the value will not be found in the Kind table until this phase
  merges. The branch takes the `docs/` prefix the same fix assigns to the kind.

## Out of scope

- The three mistakes the run attributed to itself: printing the resume pair at a phase gate,
  wrapping a one-phase plan in gate ceremony, and gathering a calibration figure before
  establishing anywhere to put it. Fixes 1 and 2 remove the text that misled; nothing is added to
  police the operator.
- Syncing the installed copy at `~/.claude/skills/spec/`. It is a plain copy that provisioning
  refreshes, so this session's own `/spec` keeps the old text until then.
- Extending the ten-file bound to `uniform` and `docs` phases. Neither is bounded today and the
  run reported no defect there.
- Reading the calibration table. It has four rows, all `standard`, and the decision rule needs rows
  across three bands before it answers anything.

## Open questions

None.
