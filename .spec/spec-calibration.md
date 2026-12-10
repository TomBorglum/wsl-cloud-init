# Calibration

Each phase that carries a band appends one row: the arm it ran in, the band it was given, the
trigger that earned the band, the session's token consumption by model, and what the phase needed.
The table tests whether delegating pays and whether the three complexity bands track anything real.

Rows are appended by the `/spec` skill at `wsl/user/.claude/skills/spec/`, one at the close of
each phase, and their token figures are gathered by its `scripts/calibration-row.sh`.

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

## Configuration notes

2026-12-10 — the `calibration-metrics` phase 2 and phase 3 rows were gathered in one session,
`0154e683-7aeb-4ecf-b178-244ef2827934`, which ran both phases. Their figures overlap and
neither isolates its phase. One phase per session takes effect from the next plan, the rule
having been written by phase 3 itself.

## Table

| Phase | Session | Orchestration | Band | Trigger | Tokens by model | Round trips | Changed files |
| --- | --- | --- | --- | --- | --- | --- | --- |
| calibration-metrics phase 2 | 0154e683-7aeb-4ecf-b178-244ef2827934 | delegated | standard | default | opus-5 in=52 out=23,200 cache_read=1,459,620 cache_create=135,682; sonnet-5-5 in=22 out=17,342 cache_read=133,699 cache_create=139,251 | 0 | 2 |
| calibration-metrics phase 3 | 0154e683-7aeb-4ecf-b178-244ef2827934 | delegated | standard | default | opus-5 in=226 out=111,137 cache_read=10,499,836 cache_create=516,990; sonnet-5-5 in=132 out=61,660 cache_read=2,582,810 cache_create=341,643 | 0 | 4 |
| inline-arm-wording-and-cap phase 1 | f40d115a-cbfc-49bc-94e4-24e1b3ade8a4 | delegated | mechanical | enumerated | haiku-5-5 in=34 out=22,984 cache_read=347,109 cache_create=165,132; opus-5 in=68 out=30,455 cache_read=2,001,922 cache_create=153,811 | 0 | 1 |
| inline-arm-wording-and-cap phase 2 | ded9eafe-fc0b-4c3a-a96c-dad6b299e946 | delegated | standard | default | opus-5 in=88 out=34,653 cache_read=2,892,970 cache_create=152,908; sonnet-5-5 in=34 out=13,434 cache_read=408,280 cache_create=64,336 | 0 | 1 |

## Columns

- `Phase`: the plan's slug and the phase number.
- `Session`: the id of the session the row was gathered in.
- `Orchestration`: `delegated` or `inline`, the arm the phase ran in.
- `Band`: the phase block's `Complexity` value.
- `Trigger`: one of `cross-area`, `security`, `plan-reasoning`, `enumerated` or `default`. It
  names the clause on that `Complexity` field, or `default` where the band is `standard` and no
  clause was needed. It says which trigger mis-fires when a band goes wrong. The full clause stays
  on the phase block.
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
