# Calibration rows

`.spec/spec-calibration.md` holds the table, its columns and the rule it is read against. This file
specifies how a row's session and token figures are gathered.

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

Every other column comes from the plan, as `.spec/spec-calibration.md` states.

## `unavailable`

A figure the script cannot produce because a transcript is missing is recorded as `unavailable`,
with the reason in the phase's `Notes`. Never record an estimate, and never round a figure.

## Configuration notes

A change to an agent's effort or to the main session's effort is not a column. Record it as a dated
line under Configuration notes in `.spec/spec-calibration.md`, so rows either side of it stay
interpretable.

## Resuming

Each phase runs in its own session. The skill prints this pair at the approval gate and after each
verified merge, and the user runs it:

```
/clear
/spec plans/<slug>.md
```

`/clear` starts a new session and leaves the old transcript on disk, so each row covers one phase
from a fresh context.
