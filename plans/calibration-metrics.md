# Calibration metrics

## Context

`plans/calibration.md` collects a row per delegated phase to test whether the three complexity
bands track anything real. It cannot answer either question it is kept for.

The orchestration question — is delegating cheaper than running everything in the main session —
is a comparison, and every row the current design produces comes from the delegated arm. No column
added to a one-arm log recovers the counterfactual.

The band question is answerable, but the cost column cannot support it. `Delegated tokens` is one
number from the subagent's completion notification, which admits `unknown` cells, and the bands
select models an order of magnitude apart in rate, so equal token counts are unequal consumption
and unequal counts can be equal. A single total also hides the cache split, which is most of every
run and the cheapest part of it.

Rows are not comparable for a second reason: a phase implemented inside a session that has already
planned the plan and run earlier phases re-reads a large context on every request, so a row's
consumption depends on when in a session the phase ran rather than on the phase.

Intended outcome: each phase runs in its own cleared session, a phase can be marked for the main
session instead of a subagent when the user asks for it at the approval gate, and each row carries
the session's consumption grouped by the model that produced it — enough to weigh both arms and
both bands at review time, and nothing more.

## Decisions

- **One phase per session.** The skill ends every phase by printing `/clear` and the command that
  resumes the plan, so each row covers exactly one phase from a fresh context. `/clear` starts a
  new session and leaves the old transcript on disk. This removes the window, the main-versus-
  delegated split and the context-position confound in one move: the session *is* the phase.
- **Approval also stops and clears.** Step 11's "begin implementing in the same turn" is reversed,
  so no phase runs in the session that planned it and no row needs excluding.
- **The skill never proposes an inline phase.** `Agent: inline` is set only when the user asks for
  it while reading the plan at the approval gate; step 11 already routes a change asked for there
  back to step 9, so the skill needs no new path, only for `inline` to be a legal `Agent` value.
  A user who is not measuring anything is never offered the choice.
- **No cadence is prescribed.** The record states which arm each row came from and nothing about
  how often an inline row should occur, because the choice is made per plan at the gate.
- **The main session stays at its planning model and effort in both arms.** Matching it to the
  phase's band would measure an orchestration that is never run. Model and orchestration cannot be
  varied independently — delegating is what changes the model — so the bundle is the decision, not
  a confound.
- **An inline phase keeps its `Complexity` band.** The band is the prediction under test; `Agent`
  is the arm. The main session verifies the work in both arms, as item 6 already requires, so
  verification is paid symmetrically.
- **The row is: phase, session, orchestration, band, trigger, tokens by model, round trips,
  changed files.** Consumption is weighted at review from the then-current per-model rates. No
  price or allowance figure is recorded, because none is needed to compare two arms or two bands.
- **Dropped: the hindsight band judgement.** Too low shows as round trips and the repair stop; too
  high shows as a `complex` row with no round trips, few changed files and high consumption. The
  case neither catches — work that passed verification but took a shortcut — is not improved by a
  self-assessment from the session that produced it. It surfaces in the pull request review that
  precedes the merge, and in the phase's `Notes`.
- **Dropped: `Verification passed first run`.** Zero round trips means it passed first run.
- **Dropped: the repair-outcome column.** The phase's `Notes` already record whether a round trip
  ended in a fix or at the repair stop.
- **The earning clause becomes a trigger tag**: `cross-area`, `security`, `plan-reasoning`,
  `enumerated` or `default`. It says which trigger mis-fires when a band goes wrong. The full
  clause stays on the phase block, where it already lives.
- **Effort is not a column.** It is constant per executor. A change to an agent's effort or to the
  session's is recorded as a dated configuration note above the table, so rows either side of it
  stay interpretable.
- **The script is POSIX `sh` and `awk` only.** The skill is copied into provisioned distros, and
  python3, jq and node are each absent on some systems.
- **The `usage` object is scanned at its top level, nested objects and arrays skipped.** It carries
  an `iterations` array repeating `input_tokens` and `output_tokens`, and an
  `output_tokens_details` object. Summing every match of a key double-counts; taking the first
  match depends on key order the API does not promise.
- Immaterial, recorded for visibility: the script is
  `wsl/user/.claude/skills/spec/scripts/calibration-row.sh`, and
  `wsl/distros/ubuntu/scripts/07-install-claude-code.sh` copies the skill directory wholesale, so
  a new `scripts/` subdirectory ships without a change there, as `references/` did. Token figures
  are recorded as exact integers, never rounded. A figure cell reads `unavailable` with the reason
  in the phase's `Notes` when a transcript is missing; never an estimate. Protocol and gathering
  detail go in a reference file: the skill body stands at 489 lines against a 500 cap.
- **This plan's phase 1 runs in this planning session, and no phase of it can be inline.** The
  approval stop and the inline exception are both phase 3 of this plan, and a standing rule in
  force cannot be waived by the plan that removes it. Phase 1's row carries `(planning)` on the
  session id; the first inline row comes from a later plan where you ask for one.
- **The record moves to `.spec/spec-calibration.md`, in phase 3.** The name says which skill
  the record belongs to, and the folder keeps it out of `plans/`, where `/spec` resumes any
  path it is given: a record read as a plan has no `Phases` section and no `Status` field, so
  step 2 reports nothing and the behaviour is undefined. A plan also finishes, while the
  record is appended to by every later phase of every later plan. The move, the three
  mentions in `references/calibration.md` and the path in item 9 of step 11 go in one pull
  request, so no merged state names a file that is not there: a phase closing in that window
  would append its row to the old path and recreate the file.
- **The `cell=` line is labelled and thousands-separated**, keeping the script's own key names:
  `cell=opus-5 in=52 out=23,200 cache_read=1,459,620 cache_create=135,682`. A person reads the
  cell at review, and four bare integers divided by slashes are not read. The separators are
  the only change to the digits, which stay exact integers.
- **The per-model lines keep their current format.** They are the script's working output and
  the cell is what reaches the table, so separating their digits would restate phase 1's
  verification fixture for nothing.
- **Both land in phase 3**, which already edits the skill body, so phase 2 stays inside the
  boundary its own Files list states.

## Approach

### Phase 1 — the gathering script

`wsl/user/.claude/skills/spec/scripts/calibration-row.sh`, two modes.

Both share one scan. For each line of a JSONL file: locate `"usage":{`, brace-match to that
object's close, then walk only its top level — tracking `{}` and `[]` depth and skipping anything
nested — reading `input_tokens`, `output_tokens`, `cache_read_input_tokens` and
`cache_creation_input_tokens`. The model is the last `"model":"<value>"` match occurring before
`"usage":{` on that line. Totals are grouped by model and printed in lexicographic model order:

```
claude-haiku-5-5 in=6 out=57 cache_read=3000 cache_create=100 messages=2
claude-opus-5 in=2 out=5 cache_read=4 cache_create=3 messages=1
```

`--totals <file>` scans one named file. With no argument the script scans the whole session:

1. Config dir `${CLAUDE_CONFIG_DIR:-$HOME/.claude}`, session id `CLAUDE_CODE_SESSION_ID`.
2. Project dir: the directory under `<config>/projects/` holding `<session-id>.jsonl`.
   `CLAUDE_CODE_PROJECT_DIR_NAME` can rename it, so it is found by that file and never by
   transforming the working directory.
3. Scans `<project>/<session-id>.jsonl` and `<project>/<session-id>/subagents/*.jsonl`, so the
   main session and its subagents land in one grouped total.
4. Prints the per-model lines, then a `cell=` line formatted for the table:
   `cell=opus-5 2103/31204/1204881/84002; haiku-5-5 40/9120/310442/52001`.

A missing file or unset session id exits non-zero naming what was missing.

### Phase 2 — the record and the protocol

1. `plans/calibration.md` columns become `Phase | Session | Orchestration | Band | Trigger |
   Tokens by model | Round trips | Changed files`, with each column's source stated and no data
   rows. `Round trips` counts verification failures handed back to a subagent, so an inline row
   records `—`: the session that implemented the phase fixes it in place and hands nothing back.
2. Its header states the collection protocol: one phase per session; the main session at planning
   model and effort in both arms; an inline phase keeps its band; an inline row exists only where
   the user asked for one at the approval gate, and the skill never proposes it.
3. Its decision rule becomes four branches. A delegated row's weighted consumption not materially
   below the inline rows' means delegation is not paying and the answer is to stop delegating.
   Consumption tracking changed-file count rather than band, across delegated rows, means the
   bands do not earn their keep and the answer is one model with an effort sweep. Round trips
   clustering in one band means that band's trigger is mis-set, and the trigger column says which;
   that branch reads delegated rows only, inline rows carrying no round-trip count.
   The band predicting consumption with round trips spread evenly means the split works and
   stands. The rule states its limits: weighting is applied at review from then-current rates;
   inline rows are chosen deliberately rather than at random, so a gap between arms partly
   reflects which phases were picked; a band that looks right on the counters may still have been
   too low, with that evidence in the pull request and in `Notes`; a round-trip cluster cannot be
   told from plans underspecified in that band.
4. New `wsl/user/.claude/skills/spec/references/calibration.md`: the script's path and modes, what
   each column takes from its output, the `unavailable` rule, the configuration-note rule for
   effort changes, and the `/clear` and resume pair the skill prints.

### Phase 3 — the skill body

1. Step 11, on approval: write nothing and print the pair, ending the turn.

   ```
   /clear
   /spec <draft plan path>
   ```

   The resumed session dispatches on that path through step 2 and runs the closing order from item
   1, which is where the plan moves into the repository. Nothing moves it earlier, so no write
   reaches the base branch.
2. Step 12, after a verified merge: report the phase `complete`, run the `git fetch` and
   base-branch refresh it already specifies, then print the same pair with `plans/<slug>.md` and
   end the turn, in place of starting the next phase in the same session.
3. A standing-rule exception: a phase whose `Agent` is `inline` is implemented by the session
   itself and launches no subagent, and the rule that this session implements nothing applies to a
   phase whose `Agent` names a subagent. The branch, the verification, the commits, the pull
   request and every write to the plan are unchanged. The round trip and the repair stop are
   delegation-only, so an inline phase fixes its own verification failures in place and its row's
   `Round trips` reads `—`.
4. Step 9's `Agent` field paragraph: `inline` is a fourth value, set only when the user asks for
   it at the approval gate. That paragraph is what a cleared session reads to know the value is
   not a missing agent name. Nothing in step 8 or anywhere else proposes it, so a user who is not
   measuring never meets it.
5. Item 9 of step 11's closing order: append the row with the columns
   `references/calibration.md` names, gathered by the script. The body carries the pointer; the
   column detail stays in the reference file.
6. Move `plans/calibration.md` to `.spec/spec-calibration.md`, and change every mention of
   the old path: three in `references/calibration.md` and one in item 9 of step 11.
7. The script's `cell=` line becomes labelled and thousands-separated, keeping its key names:

   ```
   cell=opus-5 in=52 out=23,200 cache_read=1,459,620 cache_create=135,682; sonnet-5-5 in=22 out=17,342 cache_read=133,699 cache_create=139,251
   ```

   The per-model lines above it are unchanged. The `Tokens by model` definition in
   `.spec/spec-calibration.md` and the example in `references/calibration.md` follow the new
   format, and the one row already in the table is reformatted to match.

Write in the skill's register: the rule, then at most one clause of rationale where the rationale
is what makes it followed. If an edit would take the body past 499 lines, stop and propose what
moves to the reference file instead of trimming a rule.

## Files

- `wsl/user/.claude/skills/spec/scripts/calibration-row.sh` — created by phase 1, its `cell=`
  formatting changed by phase 3.
- `plans/calibration.md` — rewritten by phase 2: protocol, decision rule, table, column
  sources. Moved to `.spec/spec-calibration.md` by phase 3, out of the folder `/spec` resumes
  plans from.
- `wsl/user/.claude/skills/spec/references/calibration.md` — created by phase 2, updated by
  phase 3 for the rename and the cell format.
  `references/bands.md` is the house precedent for a reference file of this skill.
- `wsl/user/.claude/skills/spec/SKILL.md` — edited by phase 3 only. Body 489 lines, cap 500.
- `wsl/distros/ubuntu/scripts/07-install-claude-code.sh` — read only, to confirm the wholesale
  copy before phase 1 opens its pull request.

## Verification

Phase 1 authors shell, so `~/.claude/rules/code-comments.md` governs it. Phases 2 and 3 author
markdown, so `~/.claude/rules/authored-documents.md` governs them. Run every command from the
repository root.

Phase 1:

1. `test -f wsl/user/.claude/skills/spec/scripts/calibration-row.sh && echo exists` — `exists`.
   Unchanged tree: no output, exit 1.
2. `sh -n wsl/user/.claude/skills/spec/scripts/calibration-row.sh` — no output. Unchanged tree:
   `sh: 0: cannot open wsl/user/.claude/skills/spec/scripts/calibration-row.sh: No such file`.
3. Write this fixture to `$SCRATCH/fixture.jsonl`, one JSON object per line, `$SCRATCH` being the
   session scratchpad directory:

   ```
   {"type":"assistant","message":{"model":"claude-haiku-5-5","usage":{"input_tokens":5,"cache_creation_input_tokens":100,"cache_read_input_tokens":1000,"output_tokens":50,"output_tokens_details":{"thinking_tokens":40},"iterations":[{"input_tokens":5,"output_tokens":50}]}}}
   {"type":"assistant","message":{"model":"claude-haiku-5-5","usage":{"input_tokens":1,"cache_creation_input_tokens":0,"cache_read_input_tokens":2000,"output_tokens":7}}}
   {"type":"assistant","message":{"model":"claude-opus-5","usage":{"input_tokens":2,"cache_creation_input_tokens":3,"cache_read_input_tokens":4,"output_tokens":5}}}
   {"type":"user","message":{"content":[{"type":"tool_result","content":"\"usage\":{\"output_tokens\":9999}"}]}}
   ```

   `sh wsl/user/.claude/skills/spec/scripts/calibration-row.sh --totals $SCRATCH/fixture.jsonl` —
   exactly these two lines, in this order:

   ```
   claude-haiku-5-5 in=6 out=57 cache_read=3000 cache_create=100 messages=2
   claude-opus-5 in=2 out=5 cache_read=4 cache_create=3 messages=1
   ```

   Line 1's nested `iterations` and `output_tokens_details` are not counted, and line 4 is not
   counted. Unchanged tree: `sh: 0: cannot open ...: No such file`.
4. `sh wsl/user/.claude/skills/spec/scripts/calibration-row.sh` in this session prints a line for
   this session's model and one for the subagent that implemented this phase, plus a `cell=` line
   naming both. Each model line's `messages=` total equals that model's usage-object count:
   `grep -c '"usage":{'` over `<project>/<session-id>.jsonl` and over each file in
   `<project>/<session-id>/subagents/`, attributed by model. Unchanged tree: no such file.
5. `git diff --numstat` plus `git status --short` name only the new script. Unchanged tree: no
   output.
6. `Judgement:` read `scripts/calibration-row.sh` only. Each must hold: the scan walks the top
   level of the `usage` object and skips nested objects and arrays, so no key is read by position
   or by first match; the model is read from before `"usage":{` on the same line; the config
   directory honours `CLAUDE_CONFIG_DIR`; the project directory is found by locating
   `<session-id>.jsonl`, never by transforming the working directory; a missing file or unset
   session id exits non-zero naming what was missing.

Phase 2:

7. `grep -c 'Orchestration' plans/calibration.md` — 1 or more. Unchanged tree: 0.
8. `grep -cF 'Delegated tokens' plans/calibration.md` — 0. Unchanged tree: 2.
9. `grep -cF 'completion notification' plans/calibration.md` — 0. Unchanged tree: 1.
10. `grep -cF 'Verification passed first run' plans/calibration.md` — 0. Unchanged tree: 2.
11. `grep -cF 'Earning clause' plans/calibration.md` — 0, replaced by the trigger tag. Unchanged
    tree: 2.
12. `grep -c '^|' plans/calibration.md` — 2, the header and its separator, no data rows. Unchanged
    tree: 2, so this step holds either way and is kept as a guard against invented rows.
13. `grep -cF 'calibration-row.sh' wsl/user/.claude/skills/spec/references/calibration.md` — 1 or
    more. Unchanged tree: no such file.
14. `git diff --numstat` plus `git status --short` name only `plans/calibration.md` and the new
    `wsl/user/.claude/skills/spec/references/calibration.md`. Unchanged tree: no output.
15. `Judgement:` read the whole of `plans/calibration.md` and of `references/calibration.md` —
    those two only. Each must hold: four branches, each naming what it concludes and the change it
    points to; the four stated limits present; every column with a stated source; the protocol
    stating one phase per session, the main session at planning model and effort, and that an
    inline row arises only from a request at the approval gate; no cadence prescribed for inline
    rows; no price, dollar or allowance figure anywhere; nothing instructing a runbook phase to
    append a row.

Phase 3:

16. `grep -cF '/clear' wsl/user/.claude/skills/spec/SKILL.md` — 2, the approval stop and the step
    12 ending. Unchanged tree: 0.
17. `grep -cF 'Agent: inline' wsl/user/.claude/skills/spec/SKILL.md` — 1 or more. Unchanged
    tree: 0.
18. `grep -cF 'references/calibration.md' wsl/user/.claude/skills/spec/SKILL.md` — 1, the item 9
    pointer. Unchanged tree: 0.
19. `sed -n '15,$p' wsl/user/.claude/skills/spec/SKILL.md | wc -l` — 499 or under. Unchanged
    tree: 489.
20. `git diff --numstat` plus `git status --short` name only
    `wsl/user/.claude/skills/spec/SKILL.md`,
    `wsl/user/.claude/skills/spec/scripts/calibration-row.sh`,
    `wsl/user/.claude/skills/spec/references/calibration.md` and the rename of
    `plans/calibration.md` to `.spec/spec-calibration.md`. Unchanged tree: no output.
21. `Judgement:` read step 9's field paragraph, step 11's approval paragraph and item 9, and the
    whole of step 12 — those only. Each must hold: approval writes nothing and ends the turn with
    the pair; step 12 reports `complete`, refreshes the base branch and ends with the pair rather
    than starting the next phase; a phase whose `Agent` is `inline` is implemented by the session
    and the no-implementation rule is restricted to phases naming a subagent; `inline` is
    documented as a value the user sets at the gate and nothing in the skill proposes it; item 9
    names the reference file and no column detail moved into the body.
22. `test -f .spec/spec-calibration.md && test ! -f plans/calibration.md && echo renamed` —
    `renamed`. Unchanged tree: no output, exit 1.
23. `grep -rlF 'plans/calibration.md' wsl/user/.claude/skills/spec/ | wc -l` — 0. Unchanged
    tree: 2, `SKILL.md` and `references/calibration.md`.
24. `grep -cF '.spec/spec-calibration.md' wsl/user/.claude/skills/spec/SKILL.md` — 1, in
    item 9. Unchanged tree: 0.
25. In this phase's own session, `sh wsl/user/.claude/skills/spec/scripts/calibration-row.sh |
    grep -cE '^cell=.* in=[0-9,]+ out=[0-9,]+ cache_read=[0-9,]+ cache_create=[0-9,]+'` — 1.
    Unchanged tree: 0, the cell line carrying no labels.
26. `sh wsl/user/.claude/skills/spec/scripts/calibration-row.sh |
    grep -cE 'cell=.*[0-9],[0-9][0-9][0-9]'` — 1, a figure over 999 carrying its separator.
    Unchanged tree: 0.

## Phases

### Phase 1 — Total a session's consumption by model
- Status: awaiting gate
- Kind: feature
- Deliverable: one command prints a session's token consumption grouped by the model that produced it, across the main transcript and its subagents', formatted as the table's cell
- Complexity: standard
- Agent: implement-standard
- Gate: PR
- Branch: feat/calibration-metrics-phase-1
- Scope: The Phase 1 section of Approach. Verification steps 1 to 6 cover it.
- PR: #155 — https://github.com/TomBorglum/wsl-cloud-init/pull/155
- Notes: Ran in a session cleared after planning, not the planning session, so its row carries a real session id rather than `(planning)`. One round trip: the first implementation grouped a usage object with no `"model":"..."` earlier on its line under the model name `unknown`, which put an `unknown in=0 out=0 cache_read=0 cache_create=0 messages=1` line in the output and an `unknown 0/0/0/0` segment in the `cell=` line, failing verification step 4. It was fixed by skipping any `"usage":{` object that carries none of the four token keys and any with no model on its line. Left unspecified by the plan and chosen by the subagent: a usage object that carries token keys but has no model earlier on its line is dropped rather than attributed. None occurs in the transcripts tested; if one ever does, consumption is undercounted silently.

### Phase 2 — Record and the protocol it is read against
- Status: awaiting gate
- Kind: feature
- Deliverable: the table carries the columns, the collection protocol and the four-branch rule it will be judged against, and the reference file states how a row is gathered
- Complexity: standard
- Agent: implement-standard
- Gate: PR
- Branch: feat/calibration-metrics-phase-2
- Scope: The Phase 2 section of Approach, items 1 to 4. Verification steps 7 to 15 cover it.
- PR: #157 — https://github.com/TomBorglum/wsl-cloud-init/pull/157
- Notes: No round trips. Phase 1's row went with the old columns rather than being converted, because its figure came from a completion notification. Left unspecified by the plan and chosen by the subagent: the reference file states that the script's output does not carry the session id and does not name where the id is read from, because the rule files forbid documenting the harness's own environment variables. The figures in this phase's row were gathered before the closing commits of the phase, so they undercount the session by those turns.

### Phase 3 — One phase per session
- Status: awaiting gate
- Kind: feature
- Deliverable: the skill ends every phase and the approval gate by clearing the session and naming the resume command, implements a phase the user marked `Agent: inline` itself, and appends the row the reference file specifies
- Complexity: standard
- Agent: implement-standard
- Gate: PR
- Branch: feat/calibration-metrics-phase-3
- Scope: The Phase 3 section of Approach, items 1 to 7. Verification steps 16 to 26 cover it.
- PR: #158 — https://github.com/TomBorglum/wsl-cloud-init/pull/158
- Notes: No round trips. Items 6 and 7 were added after phase 2 reached its gate, at the user's request: the record is renamed `.spec/spec-calibration.md` and the `cell=` figures are labelled and thousands-separated. The band stayed `standard`. The body landed at exactly 499 lines against the 500-line cap, reached by tightening the new wording rather than trimming a rule, so three wordings were left as they stood and are recorded in the pull request: closing-order item 5 still says the implementation is delegated, the parked-phase paragraph still says the phase is delegated afresh, and `plans/calibration.md` still appears in `plans/calibration-metrics.md` and `plans/calibration-recording.md`. Fixing the first two needs something moved to the reference file first. Left unspecified by the plan and chosen by the subagent: the resume pair is printed as inline text, a fenced block having put the body at 507 lines, and step 12's last-phase sentence gained `print no pair`. This phase's row and phase 2's come from one session, which is recorded as a configuration note above the table. The destination of item 6's move changed from `plans/spec-calibration.md` to `.spec/spec-calibration.md` while this phase was at its gate, at the user's request, and #158 was amended rather than a fourth rename opened: `plans/` is where `/spec` resumes any path it is given.

## Out of scope

- Any price, dollar or allowance figure in the repository. Weighting is applied at review.
- Changing the band-to-model mapping, or the `effort` the three `implement-*.md` files set. That
  is the change this record exists to inform.
- Backfilling rows for the phases merged as #152 and #153. Their sessions' transcripts are swept
  after `cleanupPeriodDays`, 30 by default, and an estimate is not evidence.
- A `turn.step` mod hook, which observes every model request's usage including subagents'. Exact
  and live, but it adds a persistent plugin where a script reads what the harness already writes.
- Reading the table and acting on it, unchanged from `plans/calibration-recording.md`.

## Open questions

None.
