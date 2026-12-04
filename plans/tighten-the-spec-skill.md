# Tighten the spec skill

## Context

`wsl/user/.claude/skills/spec/SKILL.md` has grown through nine feature commits to 611 lines, of
which 597 are body. Anthropic's skill best-practice cap is 500 body lines, and the file is read in
full at every `/spec` invocation, so the overflow is paid on every run.

The growth is rationale, not rules. Each commit added a rule and the argument for it, and the
arguments now outweigh the rules: four paragraphs justify the one-line `Phase <n> of <total>`
format, a closing **Token budget** table restates caps already stated in the steps that impose
them, and the delegation prompt restates the report contract that all three `implement-*.md`
agent files already carry.

Two precision defects came with it. "The three phase rules" names no rules. "Step 8" means both
workflow step 8 and item 8 of step 11's closing order, in adjacent sentences.

Intended outcome: the same rules and gates, stated once each, in a body under 500 lines.

## Decisions

- **Cut prose, do not split into reference files.** A reference file is read "when needed", so a
  standing rule moved out of the body stops constraining the session that must obey it before it
  acts. The cuts below reach ~450 lines without a split.
- **Drop the skill's side of the agent-file duplication.** The delegation prompt keeps what only
  the delegating session knows — plan path, phase number, `Scope`, the bearing Approach and Files
  entries, the rule file paths, the overflow path. The report contract and the out-of-bounds list
  go, because `implement-mechanical.md`, `implement-standard.md` and `implement-complex.md` each
  state both to the agent that reads them.
- **Delete the Token budget section.** Every row restates a cap stated in its own step; only
  "when a bound and a standing rule conflict, the standing rule wins" is a rule, and it moves
  into Standing rules.
- **Reserve "step" for the workflow.** The ten entries of step 11's closing order become "item
  N". Three cross-references change with them.
- **Name the three phase rules** in the time-limit exception, replacing the count.
- **One term per thing**: "draft plan" for the file plan mode designates (now "draft file",
  "draft path", "designated plan file"); "subagent" throughout (now mixed with "agent" where the
  delegated implementer is meant).
- Immaterial, recorded for visibility: the `Kind` taxonomy offers only `feature` and `uniform`,
  and this plan's own phase is a documentation edit that fits `uniform` only by analogy. Not
  fixed here.
- Rationale survives wherever it is what makes a rule followed, per **What brevity never costs**
  in `~/.claude/CLAUDE.md`: the plan-mode counter-instruction under **Explore is the only
  subagent**, the `gh pr edit` verbatim error, the `--input` warning, the squash-merge reason in
  step 12, and the reason a gate is a stop. One clause each, not a paragraph.

## Approach

One editing pass down the file, section by section, cutting restatement and compressing rationale
to a single clause per rule. No rule, gate, bound, path, command, flag or verbatim error text is
removed. Section order, heading text and the frontmatter stay as they are; the frontmatter is not
touched at all.

The budget, by section, against the current 597-line body:

| Section | Cut | What must survive verbatim in substance |
| --- | --- | --- |
| Intro, before Standing rules | ~9 | The one-sentence purpose and the phase/plan-in-repo fact |
| Standing rules preamble | ~5 | Outranks later guidance; the named exceptions to the time limit |
| Never assume | ~3 | Material gaps asked, immaterial ones recorded in Decisions, ask when unsure |
| Explore is the only subagent | ~2 | The whole rule, including the plan-mode counter-instruction |
| Nothing is built before approval | ~2 | The bar, the resumed-session carve-out, the post-approval carve-out |
| An approved plan lives in the repository | ~4 | `plans/<slug>.md`, two commits per phase, no write after a merge, non-repo fallback |
| A phase gate is a stop | ~3 | The stop, and that context left to spend does not lift it |
| A feature phase stays thin | ~3 | Ten files, deliverable stands alone, stops before committing |
| A phase is reported as n of total | ~8 | `of <total>` always, verbatim `Status`, `complete` only after step 12 and never written to the plan |
| A pull request is edited through the REST API | ~6 | The PATCH command, the `--input` prohibition, the verbatim `gh` error |
| Step 2, dispatch | ~5 | The table, the path-shaped test, `~` expansion, the four resume actions |
| Step 3, plan mode | ~10 | Never pre-approve `ExitPlanMode`, no `allowed-tools` list |
| Steps 4-7 | ~9 | Every cap: 3 Explore agents, 20-line reports, ~3 queries, batches of 2-4, ~5 questions |
| Step 8, phases and slicing | ~25 | Both tables, the four slice conditions, the ten-file re-slice, the gate and complexity tables |
| Step 9, the plan format | ~6 | Every section name, the phase block verbatim, the field list, spelling and order fixed |
| Step 10 | ~3 | The gate is mandatory, one whole-plan query, return to step 7 on a new ambiguity |
| Step 11, implement and delegate | ~25 | The ten-item order, branch names, never merge, one round trip, never a higher band, never a second subagent, the parked-phase rules |
| Token budget | ~13 | The conflict rule, moved into Standing rules |

## Files

- `wsl/user/.claude/skills/spec/SKILL.md` — the only file edited. Body 597 lines to ~450.
- `/home/tombo/.claude/skills/spec/SKILL.md` — the installed copy, a plain file that provisioning
  writes. Copied over by the user after the merge; not part of the phase.
- `wsl/user/.claude/agents/implement-{mechanical,standard,complex}.md` — read only, to confirm
  each states the report contract and the out-of-bounds list before the skill drops them.
- `~/.claude/rules/authored-documents.md` — the rules the edit applies and the edit obeys.

## Verification

The phase authors markdown only, so `~/.claude/rules/authored-documents.md` governs it.

1. Body under the cap: `sed -n '15,$p' SKILL.md | wc -l`, under 500. The frontmatter is 14 lines,
   and `awk 'f;/^---$/{f=1}' SKILL.md` counts from line 2 because it sets its flag at the opening
   `---`, overstating the body by the frontmatter.
2. Frontmatter byte-identical: `sed -n '1,14p'` matches `git show HEAD:...` for the same range.
3. Every rule still present. Grep the file for each heading and each load-bearing string:
   `Never assume`, `(Recommended)`, `Agent(Explore)`, `Agent(Plan)`, `WebSearch`,
   `plans/<slug>.md`, `awaiting gate`, `not started`, `in progress`, `ten files`,
   `Phase <n> of <total>`, `--method PATCH`, `--input`, `projectCards`,
   `select:EnterPlanMode`, `implement-mechanical`, `implement-standard`, `implement-complex`,
   `feat/<slug>-phase-`, `docs/<slug>-phase-`, `gh pr view`, `state,mergedAt,mergeCommit`,
   `MERGED`, `SendMessage`, `ToolSearch`.
4. Both tables of step 8, the three complexity bands, the gate table and the phase block fence
   are unchanged in content.
5. No occurrence of `step 8` or `steps 6 and 7` refers to the closing order; `item` is used
   there instead.
6. `~/.claude/rules/authored-documents.md` read against the result: no section opens by
   announcing itself, no closing recap, no superlatives, no second-person tour framing.

## Phases

### Phase 1 — Tighten the skill
- Status: awaiting gate
- Kind: uniform
- Deliverable: `/spec` loads a skill body under the 500-line cap that states every rule it already enforced, and no rule is stated twice
- Complexity: complex
- Agent: implement-complex
- Gate: PR
- Branch: feat/tighten-the-spec-skill-phase-1
- Scope: Edit `wsl/user/.claude/skills/spec/SKILL.md` per the Approach table and the Decisions above. All six Verification steps cover it.
- PR: #148 https://github.com/TomBorglum/wsl-cloud-init/pull/148
- Notes: Banded `complex` because every cut risks silently dropping an enforced rule, and the plan cannot enumerate each wording choice. Landed at 495 body lines, not the ~450 the Approach table budgeted: five sections came in under their line target because what remained in them was rules rather than restatement, and reaching 450 would have meant either dropping load-bearing content or re-wrapping the file past its 98-column width.

## Out of scope

- The three byte-identical `implement-*.md` agent bodies.
- The `Kind` taxonomy's missing fit for a documentation-only phase.
- Any change to what the skill enforces: no rule is added, removed or relaxed.
- The frontmatter, including the `description` and `disable-model-invocation`.

## Open questions

None.
