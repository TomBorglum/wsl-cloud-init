# Inline arm wording and cap

## Context

`Agent: inline`, merged as #158, lets the user mark a phase for the main session to implement
instead of a subagent. Two places in `wsl/user/.claude/skills/spec/SKILL.md` still tell a session
to delegate such a phase, and the arm has no stop.

Closing-order item 5 reads "A PR gate: delegate the implementation of the phase". An inline phase
is a PR phase, so a session following that sentence spawns a subagent for work the user asked it
to do itself. The correction exists one section later, in **Delegating the implementation**. Both
sentences are in the session's context at once and they disagree, which is the failure the skill's
own wording is most exposed to.

The parked-phase bullets have the same defect on two live routes. A phase parks at `in progress`
through item 7's thin-phase check or a dead session, and both reach an inline phase: item 7 runs
whatever the arm, and a session can die in either. Both bullets say the phase is "delegated afresh
at its band", which is wrong for an inline phase and, on the item 7 route, would also discard the
unanswered thin-phase question.

The cap is missing rather than wrong. A delegated phase gets one round trip, after which the
repair stop treats a second failure as a gap in the plan and hands it to the user. The inline
exception lifts that whole mechanism — "an inline phase fixes its own verification failures in
place" — and puts nothing in its place, so a wrong plan can consume a session with no stated
point at which the session stops and asks.

The body stands at 499 lines against a 500 cap, so the fixes cannot be written until the lines
exist. They exist in the body already, as rules stated at two or three sites where only one site
is acted on.

Intended outcome: item 5 and the parked-phase bullets name the inline case, an inline phase stops
after one repair pass exactly as a delegated phase stops after one round trip, and the body ends
under the cap without a rule or a rationale having been dropped.

## Decisions

- **The headroom comes from deduplication, not from a new reference file.** The alternative was
  moving a step-local section such as "Slicing a feature" to `references/`, which Context7's
  skills guidance endorses in general. It is not needed here: six sites restate a rule that
  another site already carries, and `39dad8b` is the house precedent for recovering lines this
  way.
- **An inline phase gets one repair pass, then the existing repair stop.** Symmetric with the
  delegated arm and for the same stated reason: a second failure is evidence the plan is wrong,
  not that the executor needs another go. It reaches the stop without a hand-back — the gap
  written as a question into `Notes`, the plan committed alone and pushed, the working tree left
  dirty as evidence, the turn ended at `Status: in progress`.
- **`Round trips` stays `—` for an inline row, and the repair goes in `Notes`.** The column counts
  hand-backs to a subagent and an inline phase makes none. The decision rule's round-trip branch
  in `.spec/spec-calibration.md` already reads delegated rows only, so the column keeps one
  meaning and that file needs no edit.
- **The deduplication ships ahead of the fixes, as its own phase.** Phase 1 is `uniform` and
  preserves behaviour; phase 2 is `feature` and spends what phase 1 freed. Step 8 of the skill
  forbids combining them, and a reviewer of one pull request carrying both could not tell which
  diff changed a rule.
- **Each cut keeps the concrete site and drops the restatement.** The rendered body enters the
  conversation as one message and stays there, and Claude Code does not re-read the file, so no
  site is read before another and the harm in a duplicated rule is that the two can conflict —
  which is the item 5 bug itself. Where two sites differ, the survivor is the one that states the
  rule at the point of action: item 7 counts the files, so item 7 keeps the exclusion; step 2
  routes a resumed session, so step 2 keeps the routing.
- Immaterial, recorded for visibility: phase 1 is banded `mechanical` because this plan gives the
  replacement text for all six sites; no judgement is left. Phase 2 is `standard`. Neither phase
  touches `.spec/spec-calibration.md`, `references/calibration.md` or the script.

## Approach

### Phase 1 — six sites, stated once

Each edit replaces the quoted text with the quoted replacement, in
`wsl/user/.claude/skills/spec/SKILL.md`. Line numbers are against the unchanged tree and are a
locator, not the match.

1. Line 267, in "Slicing a feature". The ten-file limit is carried by the standing rule **A
   feature phase stays thin** and applied by closing-order item 7.

   Replace:

   ```
   Size follows from the slice; it does not set it. Roughly 100 changed lines reviews comfortably and
   1000 does not, and the number of files touched weighs as much as the lines. Past ten changed files
   a `feature` phase is not thin: re-slice it, or record in the phase's `Notes` why it cannot be
   split. Nothing caps the number of phases and nothing prefers fewer; where a feature slices into
   more than about five, ask whether to narrow the feature first.
   ```

   With:

   ```
   Size follows from the slice; it does not set it. Roughly 100 changed lines reviews comfortably and
   1000 does not, and the number of files touched weighs as much as the lines. Nothing caps the
   number of phases and nothing prefers fewer; where a feature slices into more than about five, ask
   whether to narrow the feature first.
   ```

2. Lines 471 to 472, the last paragraph before "If the user rejects the plan". Item 7 states the
   exclusion where the count is taken, and items 3 and 9 are what commit the plan.

   Delete the paragraph and the blank line that follows it:

   ```
   The plan file is committed by the phase that writes it, and does not count toward the ten changed
   files of **A feature phase stays thin**.
   ```

3. Lines 361 to 366, the opening of step 11. Step 2 item 4 routes a resumed session and is read
   first by any session that resumes.

   Replace:

   ```
   Call `ExitPlanMode`. A session resumed under step 2 skips this call and starts at the selector
   below, because it never entered plan mode. If the user approves, write nothing and end the turn
   by printing `/clear` and then `/spec <draft plan path>`, so each phase runs in a cleared session.
   The resumed session dispatches on that path through step 2 and runs the closing order from item 1,
   which moves the plan into the repository. Nothing moves it earlier, so no write reaches the base
   branch.
   ```

   With:

   ```
   Call `ExitPlanMode`. If the user approves, write nothing and end the turn by printing `/clear` and
   then `/spec <draft plan path>`, so each phase runs in a cleared session. The resumed session
   dispatches on that path through step 2 and runs the closing order from item 1, which moves the
   plan into the repository. Nothing moves it earlier, so no write reaches the base branch.
   ```

4. Lines 87 to 88, in **An approved plan lives in the repository**. Items 3 and 9 each state their
   own commit and push; the rationale is what must survive.

   Replace:

   ```
   Every phase commits and pushes the plan twice, at phase open and again when its pull request goes
   up, because an approved plan that is not on the remote dies with the instance it was planned on.
   ```

   With:

   ```
   An approved plan that is not on the remote dies with the instance it was planned on.
   ```

5. Lines 385 to 388, closing-order item 5. Item 8 states what a runbook phase's pull request
   carries.

   Replace:

   ```
   5. A PR gate: delegate the implementation of the phase, as the next section sets out. A runbook
      gate: report the numbered steps and continue to item 8 in the same turn. Nothing in the pull
      request depends on the steps having been performed: item 8 has it carrying the plan alone and
      the plan holds the numbered steps. Items 6 and 7 do not apply to it.
   ```

   With:

   ```
   5. A PR gate: delegate the implementation of the phase, as the next section sets out. A runbook
      gate: report the numbered steps and continue to item 8 in the same turn. Nothing in the pull
      request depends on the steps having been performed. Items 6 and 7 do not apply to it.
   ```

6. In step 3, the standalone line after the pre-approval paragraph. Its first sentence already
   forbids an `allowed-tools` entry in this file.

   Delete the line and the blank line before it:

   ```
   This file carries no `allowed-tools` list, and must not gain one.
   ```

The six save ten lines, leaving the body at 489. Nothing else in the body changes, and no rule
loses the rationale that makes it followed.

### Phase 2 — the inline case, named and bounded

1. Closing-order item 5: the PR-gate sentence names the inline case, so a session reading item 5
   alone does not delegate a phase the user marked for it. One clause, pointing at the same next
   section.
2. The inline paragraph in **Delegating the implementation** gains the cap: an inline phase fixes
   its own verification failures in place once, and a second failure reaches the repair stop
   below without a hand-back. State that the row's `Round trips` still reads `—` and the repair
   is recorded in the phase's `Notes`, so the counter keeps one meaning.
3. The repair stop's last bullet, which ends "the phase is then delegated afresh at the band the
   answer settles", covers the inline arm: the phase is implemented afresh, by the subagent its
   `Agent` names or by the session where that field is `inline`.
4. The two parked-phase bullets that say "delegate the phase afresh at its band" do the same. The
   bullet for a dead session and the bullet that resumes at item 4 both apply to either arm.
5. Nothing new is said about which phases may be inline, where the value is set, or what the
   record holds. Those are settled by #158 and are not reopened.

Write in the skill's register: the rule, then at most one clause of rationale where the rationale
is what makes it followed. If an edit would take the body past 499 lines, stop and report it
rather than trimming a rule.

## Files

- `wsl/user/.claude/skills/spec/SKILL.md` — the only file either phase changes. 503 lines, 489
  from line 15 after phase 1, cap 500.
- `.spec/spec-calibration.md` — read only, to confirm the `Round trips` definition still holds
  for an inline row. No edit.
- `wsl/user/.claude/skills/spec/references/calibration.md` — read only, same reason.

## Verification

Both phases author markdown only, so `~/.claude/rules/authored-documents.md` governs them. Run
every command from the repository root. `$S` below is
`wsl/user/.claude/skills/spec/SKILL.md`; write the path out in full when running them.

Phase 1:

1. `sed -n '15,$p' $S | wc -l` — 490 or under. Unchanged tree: 499.
2. `grep -cF 'Past ten changed files' $S` — 0. Unchanged tree: 1.
3. `grep -cF 'does not count toward the ten changed' $S` — 0. Unchanged tree: 1.
4. `grep -cF 'skips this call and starts at the selector' $S` — 0. Unchanged tree: 1.
5. `grep -cF 'commits and pushes the plan twice' $S` — 0. Unchanged tree: 1.
6. `grep -cF 'item 8 has it carrying the plan alone' $S` — 0. Unchanged tree: 1.
7. `grep -cF 'This file carries no `allowed-tools` list' $S` — 0. Unchanged tree: 1.
8. The surviving site of each cut is still there, one command per rule:
   `grep -cF 'the plan file excluded' $S` — 1; `grep -cF 'A feature phase stays thin' $S` — 3,
   edit 2 deleting one of the unchanged tree's four;
   ``grep -cF 'Do not call `EnterPlanMode`' $S`` — 1;
   `grep -cF 'dies with the instance it was planned on' $S` — 1;
   ``grep -cF 'Never pre-approve `ExitPlanMode`' $S`` — 1. Unchanged tree: 1, 4, 1, 1, 1. This
   step is the guard that a cut did not take the rule with it.
9. `git diff --numstat` plus `git status --short` name only `wsl/user/.claude/skills/spec/SKILL.md`.
   Unchanged tree: no output.
10. `Judgement:` read the six edited passages and nothing else. Each must hold: the rule the cut
    text carried is still stated once, at the site that acts on it; no rationale was dropped
    where the rationale is what makes the rule followed; no sentence was shortened for length
    alone.

Phase 2:

11. `grep -cF 'one repair pass' $S` — 1 or more. Unchanged tree: 0.
12. ``grep -c '^5\. A PR gate: delegate the implementation of the phase, as the next section sets out\.' $S``
    — 0, item 5's sentence having been rewritten. Unchanged tree: 1.
13. `grep -cF 'afresh at its band' $S` — 0, both parked-phase bullets having been rewritten.
    Unchanged tree: 2.
14. `grep -cF 'Agent: inline' $S` — 2 or more, item 5 and the delegation section. Unchanged
    tree: 1.
15. `sed -n '15,$p' $S | wc -l` — 499 or under. Unchanged tree: 499.
16. `git diff --numstat` plus `git status --short` name only `wsl/user/.claude/skills/spec/SKILL.md`.
    Unchanged tree: no output.
17. `Judgement:` read closing-order item 5, the inline paragraph and the repair stop in
    **Delegating the implementation**, and the whole of **A parked phase** — those only. Each
    must hold: item 5 names the inline case without restating the exception that follows it; an
    inline phase gets exactly one repair pass and then the existing stop, with no second
    mechanism invented for it; the inline row's `Round trips` still reads `—` and the repair is
    recorded in `Notes`; neither parked-phase bullet now tells a session to delegate a phase
    marked `inline`; nothing was added about where `inline` is set or which phases may use it.

## Phases

### Phase 1 — State each duplicated rule once
- Status: awaiting gate
- Kind: uniform
- Deliverable: the skill body stands at 489 lines with every rule stated once, at the site that acts on it, leaving room for a rule to be added
- Complexity: mechanical — this plan gives the replacement text for all six sites and leaves no design judgement
- Agent: implement-mechanical
- Gate: PR
- Branch: feat/inline-arm-wording-and-cap-phase-1
- Scope: The Phase 1 section of Approach, edits 1 to 6. Verification steps 1 to 10 cover it.
- PR: #159 — https://github.com/TomBorglum/wsl-cloud-init/pull/159
- Notes: Verification step 8 expected `A feature phase stays thin` to stay at 4. Edit 2 deletes a paragraph carrying that phrase, so 3 is the only possible result and the step now reads 3. The rule survives at the standing-rules list, its own heading and item 7. No round trip.

### Phase 2 — Name the inline case and bound it
- Status: awaiting gate
- Kind: feature
- Deliverable: a session reading closing-order item 5 or the parked-phase bullets implements an `Agent: inline` phase itself instead of delegating it, and stops after one repair pass
- Complexity: standard
- Agent: implement-standard
- Gate: PR
- Branch: feat/inline-arm-wording-and-cap-phase-2
- Scope: The Phase 2 section of Approach, items 1 to 5. Verification steps 11 to 17 cover it.
- PR: #160 — https://github.com/TomBorglum/wsl-cloud-init/pull/160
- Notes: The body landed at 493 of the 500-line cap, six of the ten lines phase 1 freed. The parked-phase bullets no longer name a band: the repair stop they point at carries it, and verification step 13 required the phrase out. No round trip.

## Out of scope

- Moving any section of the body to `references/`. The lines come from deduplication.
- `.spec/spec-calibration.md` and `references/calibration.md`. The `Round trips` column keeps its
  definition, so neither file changes.
- Which phases may be marked `inline`, and where the value is set. Settled by #158.
- The band-to-model mapping and the `effort` the three `implement-*.md` files set.

## Open questions

None.
