# Mechanically checkable verification

## Context

`/spec` tells a session to verify a phase against the plan rather than against the subagent's
report, and tells the plan to say "how to test the change end to end". It says nothing about the
form those steps take, so the cost of the gate is set by whoever wrote the plan.

Two failures followed in the run that produced PR #148. Its Verification step 6 was a judgement
check with no bound — read the result against `~/.claude/rules/authored-documents.md` — which
meant reading all 495 lines of the file and cost more tokens than the change itself saved. Its
step 1 carried a command, `awk 'f;/^---$/{f=1}'`, that was wrong: it sets its flag at the opening
`---` and counted the frontmatter into the body. Nothing had run it, because nothing required
running it, so the gate's own check was first exercised at the gate, by which point the phase was
already built.

Both existing plans in `plans/` already write command-based verification, 11 commands and 7, with
one judgement step each. The practice is established and unenforced, and a plan that regresses
from it is accepted.

Intended outcome: a phase's verification runs as commands whose output was checked before
approval, and any step that needs reading says in advance what it reads.

## Decisions

- **Each Verification step is a command, or one labelled judgement check per phase.** No command
  can check conformance with the writing rules, so a commands-only rule would make plans write
  checks they cannot run. The exception is capped at one per phase and must carry the label, so
  the expensive step is visible at the approval gate.
- **A judgement check names the sections or line ranges it reads, and what must hold in each.**
  "Read it back" is what cost 7k tokens; a short checklist over named regions is what replaces
  it. The step 10 review found that Anthropic's own guidance treats a reference document as a
  validator for a skill without code — the check is performed by reading and comparing against a
  checklist — which is why the exception is kept rather than banned, and why it carries a
  checklist rather than an instruction to read.
- **Step 10 runs every Verification command against the unchanged tree and records its output in
  the step.** The commands are read-only, so plan mode permits them. This catches a broken
  command before approval and gives the gate a baseline, so `grep` returning no match is
  distinguishable from a pattern that never matched.
- **Item 6 compares against the recorded baseline** and reads only what a judgement check names.
- **The addition is paid for by cuts, and the body lands at 500 lines or under.** Donors, in
  order: step 3's closing explanation that an `allowed-tools` list would grant nothing (the
  prohibition stays); step 2's "wrong for a resumed plan twice over" sentence; the parked-phase
  section's closing bullet, which restates the delegation rule; step 4's "costs one turn instead
  of an entire exploration and interview cycle". If the four together do not cover the addition,
  the phase stops at item 7 and proposes the next cut rather than breaching the cap.
- Immaterial, recorded for visibility: the three `implement-*.md` agent files already say "Run the
  phase's Verification steps and fix what your own edits broke", which the new format does not
  change, so they are untouched. The baseline reaches the subagent through the plan it reads.
- The three plans already in `plans/` are records of merged work and are not retrofitted.

## Approach

Four edits to one file, `wsl/user/.claude/skills/spec/SKILL.md`, plus the donor cuts.

1. **Step 9, the Verification bullet** (line 320). Replace with the required form: one numbered
   step per check; each step a command, what passing looks like, and the command's output against
   the unchanged tree; or, at most once per phase, a judgement check labelled `Judgement:`, naming
   the sections or line ranges it reads and what must hold in each. Keep the two rule-file paths
   it already carries.
2. **Step 10** (lines 357-361). Add the dry run: every Verification command is run against the
   unchanged tree and its output recorded in the step. A command that errors, or that already
   reports the post-change result, is wrong and is fixed before approval, because a check first
   run at the gate is a check the phase was never held to.
3. **Item 6 of step 11's closing order** (line 392). "Run the phase's verification steps" becomes
   running them and comparing each against the output step 10 recorded, reading only what a
   judgement check names.
4. **The donor cuts**, in the order Decisions lists them, until the body is 500 lines or under.

Write the new text in the skill's own register: the rule, then at most one clause of rationale
where the rationale is what makes it followed, per `~/.claude/rules/authored-documents.md` and
**What brevity never costs** in `~/.claude/CLAUDE.md`.

## Files

- `wsl/user/.claude/skills/spec/SKILL.md` — the only file edited. Body 495 lines, cap 500. The
  four regions are at lines 320, 357-361, 392, and the donors at 194-196, 181-182, 487, 200-202.
- `plans/spec-phase-delegation-contract.md` and `plans/spec-plans-in-repository.md` — read only,
  as the worked examples of the format being required. Their Verification sections are the
  pattern; do not edit them.
- `wsl/user/.claude/agents/implement-standard.md` — read only, the contract the subagent runs
  under.

## Verification

The phase authors markdown only, so `~/.claude/rules/authored-documents.md` governs it. Run from
`wsl/user/.claude/skills/spec/`, except where a path says otherwise. Each step records its output
against the unchanged tree, captured before approval.

1. `sed -n '15,$p' SKILL.md | wc -l` — 500 or under. Unchanged tree: 495.
2. `grep -c 'Judgement:' SKILL.md` — 1, the label defined in step 9. Unchanged tree: 0.
3. `grep -c 'against the unchanged tree' SKILL.md` — at least 1, in step 10. Unchanged tree: 0.
4. `grep -c 'one numbered step per check' SKILL.md` — 1, in step 9. Unchanged tree: 0.
5. `grep -n "Run the phase's verification steps" SKILL.md` — no match, item 6 having been
   rewritten to name the comparison. Unchanged tree: one match at line 392.
6. `grep -c 'grants nothing' SKILL.md` — 0, the first donor cut. Unchanged tree: 1.
7. From the repository root,
   `diff <(sed -n '1,14p' wsl/user/.claude/skills/spec/SKILL.md) <(git show HEAD:wsl/user/.claude/skills/spec/SKILL.md | sed -n '1,14p')`
   — no output, the frontmatter untouched. Unchanged tree: no output.
8. `git diff --numstat` from the repository root names `wsl/user/.claude/skills/spec/SKILL.md` and
   nothing else. Unchanged tree: no output.
9. `Judgement:` read step 9's Verification bullet, step 10, and item 6 of step 11's closing order
   — those three regions only. A plan author can produce the required format from them alone, the
   three agree on what a baseline is, and no other rule in the file now contradicts them.

## Phases

### Phase 1 — Require a checkable Verification section
- Status: awaiting gate
- Kind: feature
- Deliverable: a plan written by `/spec` carries verification that runs as commands whose output was checked before approval, and any reading step states in advance what it reads
- Complexity: standard
- Agent: implement-standard
- Gate: PR
- Branch: feat/mechanically-checkable-verification-phase-1
- PR: #149 https://github.com/TomBorglum/wsl-cloud-init/pull/149
- Scope: The four edits of the Approach section, in that order. Verification steps 1 to 9 cover it.
- Notes: Two of the four donors covered the +9 lines; the parked-phase bullet and step 4's "one turn" clause are untouched.

## Out of scope

- The three `implement-*.md` agent files.
- Retrofitting the three plans already in `plans/`.
- Any change to who runs the verification. The subagent runs it and this session runs it again
  against the plan, as now.
- The frontmatter.

## Open questions

None.
