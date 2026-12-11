# Calibration rows

`.spec/spec-calibration.md` holds the table. This file holds how a row's session and token figures
are gathered, how the table is created, the collection protocol, the decision rule and the columns.
The table tests whether delegating pays and whether the three complexity bands track anything real.

## Gathering

Run `sh wsl/user/.claude/skills/spec/scripts/calibration-row.sh` in the session that implemented
the phase. It has two modes:

| Invocation | Scans |
| --- | --- |
| no argument | the whole session: the main transcript and its subagents' transcripts, grouped into one total |
| `--totals <file>` | the one named JSONL transcript |

The output is one line per model in lexicographic model order, then a `cell=` line:

```
claude-haiku-5-5 in=6 out=57 cache_read=3000 cache_create=100 messages=2
cell=opus-5 in=52 out=23,200 cache_read=1,459,620 cache_create=135,682; sonnet-5-5 in=22 out=17,342 cache_read=133,699 cache_create=139,251
```

The `cell=` figures are labelled and carry thousands separators. The per-model lines above it carry
bare digits. Both are exact integers.

A missing file or an unset session id exits non-zero and names what was missing.

## What each column takes

- `Tokens by model`: the text after `cell=`, pasted as it is. Each model's group is its name,
  then `in`, `out`, `cache_read` and `cache_create`, in that order.
- `Session`: the id of the session the script ran in. The output does not carry it.

Every other column comes from the plan, as the Columns section below states.

## `unavailable`

A figure the script cannot produce because a transcript is missing is recorded as `unavailable`,
with the reason in the phase's `Notes`. Never record an estimate, and never round a figure.

## Configuration notes

A change to an agent's effort or to the main session's effort is not a column. Record it as a dated
line under Configuration notes in `.spec/spec-calibration.md`, so rows either side of it stay
interpretable.

## Creating the table

Where `.spec/spec-calibration.md` does not exist, create it with this skeleton before appending the
first row:

````markdown
# Calibration

Each row covers one phase attempt. `references/calibration.md` holds the columns, the collection
protocol and the rule this table is read against.

## Configuration notes

## Table

| Phase | Session | Orchestration | Band | Trigger | Outcome | Tokens by model | Round trips | Changed files |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
````

## Collection protocol

- One phase per session. A row covers exactly one phase from a cleared context.
- The main session runs at its planning model and effort in both arms.
- An inline phase keeps its `Complexity` band. The band is the prediction under test;
  `Orchestration` is the arm.
- An inline row exists only where the user asked for one at the approval gate. The skill never
  proposes it.
- Effort is not a column. A change to an agent's effort or to the main session's is recorded under
  Configuration notes as a dated line, so rows either side of it stay interpretable.
- Token figures are exact integers, never rounded. A cell reads `unavailable` when a transcript is
  missing, with the reason in the phase's `Notes`, never an estimate.
- A row's figures are the session's totals at the moment the row is written: item 9 for a row
  that reached its gate, the stop for an abandoned one. They are exact at that point and are not
  revised if the session continues. `Never an estimate` binds the figure to what the script
  printed, not to the session's final total.

## Decision rule

Written before any row exists, so the table is read against a stated test.

- A delegated row's weighted consumption not materially below the inline rows' means delegation is
  not paying. The answer is to stop delegating.
- Consumption tracking changed-file count rather than band, across delegated rows, means the bands
  do not earn their keep. The answer is one model with an effort sweep.
- Round trips clustering in one band means that band's trigger is mis-set, and the `Trigger`
  column says which. This branch reads delegated rows only, inline rows carrying no round-trip
  count.
- The band predicting consumption, with round trips spread evenly, means the split works and
  stands.
- Rows whose `Outcome` is not `gate` are the cost of a band set too low. They are excluded from
  the consumption comparisons above, which compare attempts that finished, and counted in the
  round-trip branch: an abandoned attempt weighs as a round trip on the band it ran at.

Limits:

- Weighting is applied at review from the then-current per-model rates. The table records none.
- Inline rows are chosen deliberately rather than at random, so a gap between arms partly reflects
  which phases were picked.
- A band that looks right on the counters may still have been too low. That evidence is in the
  pull request and in the phase's `Notes`, not in the table.
- A round-trip cluster cannot be told apart from plans underspecified in that band.

Nothing reads this table automatically. It is reviewed when asked, against the rule above, and the
change the rule names is then specified as its own plan. Rows spread across all three bands are
what the second to fourth branches need; rows from one band answer nothing, however many there are.
The first branch needs inline rows.

## Columns

- `Phase`: the plan's slug and the phase number.
- `Session`: the id of the session the row was gathered in.
- `Orchestration`: `delegated` or `inline`, the arm the phase ran in.
- `Band`: the phase block's `Complexity` value.
- `Trigger`: one of `cross-area`, `security`, `plan-reasoning`, `enumerated` or `default`. It
  names the clause on that `Complexity` field, or `default` where the band is `standard` and no
  clause was needed. It says which trigger mis-fires when a band goes wrong. The full clause stays
  on the phase block.
- `Outcome`: what became of the attempt this row covers. `gate` where it reached item 9,
  `abandoned-thin` where item 7's thin-phase check stopped it, `abandoned-repair` where the
  second verification failure stopped it. A phase that took two attempts has two rows.
- `Tokens by model`: the implementing session's token totals, grouped by the model that
  produced them, across its own transcript and its subagents'. One group per model: the model
  name, then `in=`, `out=`, `cache_read=` and `cache_create=` followed by that count with
  thousands separators. Groups are separated by `; `. The four are recorded apart because
  they bill at different rates, and cache reads are most of a session's volume and the
  cheapest part of it. Gathered by `calibration-row.sh`, run in that session.
- `Round trips`: the count the phase's `Notes` record, 0 where none. An inline row records `—`: the
  session that implemented the phase fixes failures in place and hands nothing back.
- `Changed files`: the number of files the phase changed, the plan file excluded.

A runbook phase implements nothing, carries no band and appends no row.

## Resuming

Each phase runs in its own session. The skill prints this pair at the plan-approval gate of step 11
and after each verified merge, and never at a phase gate. The user runs it:

```
/clear
/spec plans/<slug>.md
```

`/clear` starts a new session and leaves the old transcript on disk, so each row covers one phase
from a fresh context.
