# Calibration

Each delegated phase appends one row: the band it was given, the clause that earned the band, and
what the phase cost and needed. The table tests whether the bands track anything real.

## Decision rule

Written before any row exists, so the table is read against a stated test.

- Round trips near zero across most rows, with cost tracking changed-file count rather than band:
  the bands do not earn their keep. The answer is one model with an effort sweep.
- Round trips clustering in one band: that band's trigger is mis-set.
- The band predicting cost, with round trips spread evenly: the split works and stands.

Nothing reads this table automatically. It is reviewed when asked, against the rule above, and
the change the rule names is then specified as its own plan. Rows spread across all three bands
are what the rule needs; rows from one band answer nothing, however many there are.

## Table

| Phase | Band | Earning clause | Delegated tokens | Round trips | Changed files | Verification passed first run |
| --- | --- | --- | --- | --- | --- | --- |
| calibration-metrics phase 1 | standard | default | 42293 | 1 | 1 | no |

## Columns

- `Phase`: the plan's slug and the phase number.
- `Band`: the phase block's `Complexity` value.
- `Earning clause`: the clause on that `Complexity` field, or `default` where the band is
  `standard` and no clause was needed.
- `Delegated tokens`: the figure in the subagent's completion notification. Where the
  notification carries no figure the cell reads `unknown`, never an estimate.
- `Round trips`: the count the phase's `Notes` record, 0 where none.
- `Changed files`: the count item 7 of step 11's closing order takes, the plan file excluded.
- `Verification passed first run`: `yes` or `no`, whether every verification step passed before
  any round trip.

A runbook phase implements nothing, carries no band and appends no row.
