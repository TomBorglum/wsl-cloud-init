# Band justification

## Context

A phase's `Complexity` band selects the model that implements it: `mechanical` runs Haiku,
`standard` Sonnet, `complex` Opus. It is the largest cost decision in the skill and the only one
with no counterweight. The sole tie-break is "where two bands both fit, take the higher one", which
ratchets upward, and nothing records what earned a band, so the approval gate cannot see whether
`complex` was justified.

Measured on the two phases this session ran: `complex` on a one-file prose edit cost 98,675
subagent tokens; `standard` on a three-region edit to the same file cost 31,398. The band is a
roughly 3× dial, set by judgement, unexamined at the gate. PR #148's band was mine, chosen on the
reasoning that a careless cut could drop a rule — defensible, and it reached the plan only because
I volunteered it in `Notes`.

Anthropic's model-selection guidance starts efficiency-first and upgrades only for a specific
capability gap, and names checkable outputs as what makes a smaller model safe. PR #149 made a
phase's verification mechanically checkable, so that precondition now holds.

Intended outcome: `standard` is the default band, a band above or below it is earned by a stated
reason visible at the gate, and an under-banded phase can still be rescued.

## Decisions

- **`standard` is the default.** `complex` is earned by naming which of the three triggers in its
  table row applies; `mechanical` is earned by the plan having enumerated the edits. This replaces
  "where two bands both fit, take the higher one", which is the ratchet.
- **The justification rides the `Complexity` field**: `Complexity: complex — touches a permission
  surface`. No new field, no new line in the phase block, and the clause sits on the field it
  justifies. The field list stays fixed in spelling and order, which the cold-read contract needs.
  A `standard` band carries no clause, because nothing is being claimed.
- **A band may be raised with the user's approval, as part of the question the repair stop puts to
  them.** The existing prohibition protects against a *silent* raise, which approval removes, and
  re-running a failure at a higher setting is the documented lever. Without this, lowering the
  default leaves an under-banded phase re-runnable only at the band that already failed it.
- **The line budget is paid from the last two donors plus the band examples.** Step 4's "costs one
  turn instead of an entire exploration and interview cycle", the parked-phase section's closing
  bullet, and the sentence "a long run of identical edits is mechanical, and a thirty-line change
  to a permission surface is complex", whose substance is already in the table rows. The donor pool
  is empty after this, and the next change to this file must find new cuts or raise the cap.
- Immaterial, recorded for visibility: the dead-id path keeps "the same band", because no approval
  is pending in a cleared session and the governing rule already covers it. The three
  `implement-*.md` agent files are untouched; the band selects which one is called, and none of
  them reads the band.
- Not attempted: `effort` is a second dial the band bundles with the model, and the agent files set
  both. Separating them is a different change.
- The step 10 review confirmed the shape rather than altering it: a stated default with a named
  escape hatch is the documented pattern, and a set of options with no default is the named
  anti-pattern, which is what the three bands plus "take the higher one" currently are.

## Approach

Three edits to `wsl/user/.claude/skills/spec/SKILL.md`, plus the donor cuts.

1. **The Complexity section's closing paragraph** (lines 304-306). Replace with: `standard` is the
   default; `complex` is earned by naming which of its triggers applies and `mechanical` by the
   plan having enumerated the edits; the phase block carries that clause on its `Complexity` field.
   Keep "Band the work, not its size" and the runbook sentence. Cut the two examples, which the
   table rows carry. The three table rows themselves do not change.
2. **Step 9's field paragraph** (line 346). `Complexity` is one of the three bands from step 8,
   and a band other than `standard` is followed by an em dash and the clause that earns it. The
   phase block fence is not touched: its example is `standard`, which carries no clause.
3. **The repair rule** (lines 460-463). Line 460's "delegated afresh at the same band" becomes the
   band the answer settles. The rule below it becomes: never raise the band without the user's
   approval, because raising it silently hides what it got wrong; a raise may be part of the
   question the repair stop puts to them.
4. **The donor cuts**, in the order Decisions lists them, until the body is 500 or under.

Write in the skill's register: the rule, then at most one clause of rationale where the rationale
is what makes it followed.

## Files

- `wsl/user/.claude/skills/spec/SKILL.md` — the only file edited. Body 499 lines, cap 500. Regions
  at 304-306, 346, 460-463; donors at 196-197 and 491.
- `plans/tighten-the-spec-skill.md` and `plans/mechanically-checkable-verification.md` — read only,
  as worked examples of a phase block and its `Complexity` field. Do not edit them.

## Verification

The phase authors markdown only, so `~/.claude/rules/authored-documents.md` governs it. Run from
`wsl/user/.claude/skills/spec/` unless a step says otherwise. Every command below was run against
the unchanged tree and its output recorded in the step.

1. `sed -n '15,$p' SKILL.md | wc -l` — 500 or under. Unchanged tree: 499.
2. ``grep -cF '`standard` is the default' SKILL.md`` — 1, in the Complexity section. Unchanged
   tree: 0.
3. `grep -cF 'Where two bands both fit' SKILL.md` — 0, the ratchet gone. Unchanged tree: 1.
4. `grep -cF 'a long run of identical edits' SKILL.md` — 0, and
   `grep -cF 'thirty-line change' SKILL.md` — 0, the two examples cut. Unchanged tree: 1 and 1.
5. `grep -cF 'Never re-delegate to a higher band' SKILL.md` — 0, replaced. Unchanged tree: 1.
6. `grep -cF "without the user's approval" SKILL.md` — 1, the new rule. Unchanged tree: 0.
7. `grep -c 'at the same band' SKILL.md` — 1, the dead-id path only, line 460 having been
   rewritten. Unchanged tree: 2, at lines 460 and 467.
8. `grep -cF 'the clause that earns it' SKILL.md` — 1, in step 9's field paragraph. Unchanged
   tree: 0.
9. `grep -cF 'one turn instead of an entire' SKILL.md` — 0, and
   `grep -cF 'Specification is its job' SKILL.md` — 0, the two donors cut. Unchanged tree: 1 and 1.
10. `grep -c 'implement-mechanical\|implement-standard\|implement-complex' SKILL.md` — unchanged at
    5, the band-to-agent mapping intact. Unchanged tree: 5.
11. From the repository root,
    `diff <(sed -n '1,14p' wsl/user/.claude/skills/spec/SKILL.md) <(git show HEAD:wsl/user/.claude/skills/spec/SKILL.md | sed -n '1,14p')`
    — no output. Unchanged tree: no output.
12. `git diff --numstat` from the repository root names only
    `wsl/user/.claude/skills/spec/SKILL.md`. Unchanged tree: no output.
13. `Judgement:` read the Complexity section, step 9's field paragraph, and the repair rule with
    the two paragraphs that follow it — those three regions only. Each must hold: the default and
    both earned bands are stated once; the `Complexity` field's two-part form is defined where the
    fields are defined; the approved raise does not contradict the dead-id path's "same band"; and
    no other sentence in those regions still implies the higher band wins a tie.

## Phases

### Phase 1 — Make the band earn itself
- Status: awaiting gate
- Kind: feature
- Deliverable: a plan written by `/spec` defaults to `standard` and states on the phase block what earns any other band, and an under-banded phase can be raised with the user's approval
- Complexity: standard
- Agent: implement-standard
- Gate: PR
- Branch: feat/band-justification-phase-1
- PR: #151 https://github.com/TomBorglum/wsl-cloud-init/pull/151
- Scope: The four edits of the Approach section, in that order. Verification steps 1 to 13 cover it.
- Notes: Body landed at 500, the cap exactly; the donor pool is empty. The Complexity paragraph was at lines 300-302, not the 304-306 this plan cited.

## Out of scope

- The three `implement-*.md` agent files, and the `effort` each sets alongside its model.
- Recording a delegation's token use so banding becomes empirical. That is measurement rather than
  justification, and it is the obvious next change if the band is still mis-set after this one.
- Retrofitting the `Complexity` field of the three plans already in `plans/`.
- The frontmatter, and the phase block fence.

## Open questions

None.
