# Calibration recording

## Context

The `Complexity` band selects the model that implements a phase, and three changes have now tuned
how it is chosen — #151 made `standard` the default and the other bands earned — without a single
measurement of whether the bands track anything real. Anthropic's model-selection guidance is
explicit that this is backwards: an eval set is the most important step, comparison is on cost per
completed task rather than per token, effort is often a better lever than switching models, and a
multimodel configuration must beat the single model's whole curve. Three bands is a multimodel
configuration that has never been tested against one model at varying effort, and all three agents
sit at their model's own default effort, so that lever is untouched.

The outcome checks such a test needs already exist: #149 made a phase's Verification a set of
pass/fail commands, and `plans/` is a growing corpus of real tasks. What is missing is the cost and
the outcome recorded beside each phase.

Intended outcome: every delegated phase appends one row of prediction and outcome to a single
table, and banding consults that table once it holds enough rows to read.

## Decisions

- **One table at `plans/calibration.md`**, a row appended per phase at item 9, which already
  commits the plan. Comparing phases across plans is the entire purpose, and per-plan `Notes`
  scatter it.
- **Six columns**: the band and the clause that earned it, which are the prediction; delegated
  tokens, round trips and whether verification passed on the first run, which are the outcome; and
  changed files as the size control. Delegated tokens come from the subagent's completion
  notification; where it carries no figure the cell reads `unknown` rather than an estimate.
- **Nothing in the skill consults the table.** Reversed at phase 2's gate, after the rule was
  written and before it merged. The rule said to read the table before banding once it held ten
  rows, but never said what to conclude from it, so it would have spent context at every banding
  for an unspecified benefit. "The record needs a caller from the day it exists" was the original
  reason and it was a design smell: a consumer added so the table would not be write-only, not
  because the consumer did anything. The consumer is the review session, which reads the file
  directly.
- **The decision rule goes in `plans/calibration.md`'s header, written before any data exists**, so
  the table is read against a stated test rather than interpreted after the fact: round trips near
  zero across most rows with cost tracking file count rather than band means the bands are not
  earning their keep and the answer is one model with an effort sweep; round trips clustering in
  one band means that band's trigger is mis-set; the band predicting cost with round trips spread
  evenly means the split works and stands.
- **The Complexity section moves to `references/bands.md`.** The body is at its 500-line cap with
  no donors left, and this is the principled place to split: step 8 instructs the read, so it is
  one level deep and loaded exactly when banding happens. Standing rules stay in the body
  regardless, because a rule read "when needed" cannot constrain a session before it acts. That
  line — step-local reference material may move, standing rules may not — is what reverses the
  no-split decision taken in `plans/tighten-the-spec-skill.md` without contradicting its reason.
- A runbook phase implements nothing, carries no band and appends no row.
- `references/bands.md` is a reference file of the skill and sits one level deep from `SKILL.md`,
  which is what the guidance requires. `plans/calibration.md` is not a reference file: it lives in
  the repository being worked on, and the skill reaches it by path as data it writes and reads. The
  step 10 review found no guidance either endorsing or warning against a skill consulting its own
  accumulated output, so that part of this design is unsupported either way.
- Immaterial, recorded for visibility: the table is committed by the phase that appends to it and
  does not count toward the ten changed files of **A feature phase stays thin**, on the same
  footing as the plan file.
- Both phases branch off a `main` that carries #151, which edits the Complexity section and item 9
  region. Phase 1 does not open until #151 merges.

## Approach

### Phase 1 — move the bands out

Move lines 289-302 of `wsl/user/.claude/skills/spec/SKILL.md`, the whole `#### Complexity`
section, to `wsl/user/.claude/skills/spec/references/bands.md`, keeping its text as it stands.
Leave in its place a two-line pointer naming the file and what it decides. Change nothing else:
the band names, the three triggers, the agent names and every other reference to a band stay as
they are. Behaviour is identical because step 8 is where banding happens and step 8 is where the
read is instructed.

### Phase 2 — record and consult

1. Create `plans/calibration.md`: a header stating what the table is for and the decision rule
   above, then a markdown table with the six columns and no rows.
2. Item 9 of step 11's closing order also appends the phase's row and commits it with the plan.
3. The pointer written in phase 1 is left as phase 1 wrote it. Item 3 originally added a
   consult rule to it; see Decisions.

Write in the skill's register: the rule, then at most one clause of rationale where the rationale
is what makes it followed.

## Files

- `wsl/user/.claude/skills/spec/SKILL.md` — edited by both phases. Body 500 lines, cap 500; phase
  1 takes it to about 488.
- `wsl/user/.claude/skills/spec/references/bands.md` — created by phase 1, the first reference file
  this skill has. `wsl/user/.claude/skills/bash-install-script/references/` is the house precedent
  for the directory name.
- `plans/calibration.md` — created by phase 2, then appended to by every later phase.
- `wsl/distros/ubuntu/scripts/07-install-claude-code.sh` — read only. It copies
  `wsl/user/.claude/skills/` wholesale, so a new file under it needs no change there. Confirm that
  before phase 1 opens its pull request.

## Verification

Both phases author markdown only, so `~/.claude/rules/authored-documents.md` governs them. Run
from `wsl/user/.claude/skills/spec/` unless a step says otherwise.

Phase 1, every command run against the unchanged tree with its output recorded:

1. `sed -n '15,$p' SKILL.md | wc -l` — 490 or under. Unchanged tree: 500.
2. `grep -cF 'references/bands.md' SKILL.md` — 1, the pointer. Unchanged tree: 0.
3. `grep -cF '#### Complexity' SKILL.md` — 0, the section moved. Unchanged tree: 1.
4. `grep -c 'implement-mechanical\|implement-standard\|implement-complex' references/bands.md` — 3,
   the table rows. Unchanged tree: no such file.
5. `grep -c 'implement-mechanical\|implement-standard\|implement-complex' SKILL.md` — 2, the phase
   block fence's `- Agent: implement-standard` and step 9's field paragraph. Unchanged tree: 5, at
   lines 295-297, 333 and 349.
6. From the repository root, `diff <(sed -n '1,14p' wsl/user/.claude/skills/spec/SKILL.md) <(git
   show HEAD:wsl/user/.claude/skills/spec/SKILL.md | sed -n '1,14p')` — no output. Unchanged tree:
   no output.
7. `git diff --numstat` plus `git status --short` from the repository root name only `SKILL.md` and
   the new `references/bands.md`. Unchanged tree: no output.
8. `Judgement:` read step 8's `Gates` and pointer region, and the whole of `references/bands.md` —
   those two only. Each must hold: the three bands, their triggers and their agents are stated once
   and only in the reference file; the pointer names the file and what it decides; `standard` is
   still the default and the earning clauses survive; and no sentence left in `SKILL.md` defines a
   band.

Phase 2. Steps 9 and 10 are captured when phase 2 opens, because their unchanged tree is the
post-phase-1 tree, which does not exist while this plan is being written:

9. `grep -cF 'plans/calibration.md' SKILL.md` — 1, in item 9, the only place the skill names the
   table. Baseline captured at phase 2 open: 0.
10. `grep -cF 'ten rows' SKILL.md` — 0: no consult rule ships, per Decisions. Baseline captured at
    phase 2 open: 0, so this step holds either way and is kept for the record.
11. From the repository root, `head -20 plans/calibration.md` shows the decision rule and a table
    header carrying all six columns, and `grep -c '^|' plans/calibration.md` returns 2, the header
    and its separator, with no data rows. Unchanged tree: no such file.
12. From the repository root, `git diff --numstat` plus `git status --short` name only `SKILL.md`
    and the new `plans/calibration.md`. Unchanged tree: no output.
13. `Judgement:` read item 9 of step 11's closing order and the pointer region of step 8 — those
    two only. Each must hold: item 9 appends the row and commits it with the plan in one step;
    every one of the six columns has a stated source; no rule in `SKILL.md` instructs a read of
    the table; and nothing instructs a runbook phase to append a row.

## Phases

### Phase 1 — Move the bands to a reference file
- Status: awaiting gate
- Kind: uniform
- Deliverable: the skill body is back under its line cap with room to grow, and the band definitions are read from a reference file at the step that bands a phase
- Complexity: mechanical — the move is enumerated, its replacement text is given, and no design judgement is left
- Agent: implement-mechanical
- Gate: PR
- Branch: feat/calibration-recording-phase-1
- PR: #152 https://github.com/TomBorglum/wsl-cloud-init/pull/152
- Scope: The Phase 1 section of Approach. Verification steps 1 to 8 cover it.
- Notes: One round trip. The subagent stopped before editing rather than guessing: a
  column-width self-check in the delegation prompt would have failed on the three table
  rows, which are 122 to 142 columns in the file today. Markdown table rows are not
  wrapped, so the rows stay verbatim and the check skips table lines. The defect was in
  the delegation prompt, not in this plan. Two changed files, the plan excluded.

### Phase 2 — Record and consult the calibration table
- Status: awaiting gate
- Kind: feature
- Deliverable: every delegated phase appends its band, its earning clause and its cost to one table, and the table carries the rule it will be judged against
- Complexity: standard
- Agent: implement-standard
- Gate: PR
- Branch: feat/calibration-recording-phase-2
- PR: #153 https://github.com/TomBorglum/wsl-cloud-init/pull/153
- Scope: The Phase 2 section of Approach, items 1 to 3. Verification steps 9 to 13 cover it.
- Notes: No round trips. The consult rule was written, verified and then dropped at this phase's
  gate on the user's call: a rule that reads the table without saying what to conclude from it
  spends context for nothing. Approach item 3 and the Decisions entry above record the reversal.
  Two changed files, the plan excluded. The table ships empty: this phase's verification requires
  no data rows, so the first row lands on the next delegated phase.

## Out of scope

- Reading the table and acting on it. That is the review this recording exists to make possible.
  It happens when the user asks for it, against the decision rule the table's own header states,
  and the change that rule names is specified as its own plan.
- The three `implement-*.md` agent files, and the `effort` each sets alongside its model. If the
  table says the bands do not earn their keep, that is the change it points to.
- Backfilling rows for the five phases already merged. Their token figures are in this
  conversation, not in the repository, and a row reconstructed from memory is not evidence.
- Fixing the gap this plan exposed in the rule merged as #149: a later phase's verification
  baseline cannot be captured at plan time, because its unchanged tree is the post-earlier-phase
  tree. Worked around here by marking steps 9 and 10 as captured at phase 2 open.

## Open questions

None.
