# Complexity bands

A phase's `Complexity` field takes one of three values, and the value selects the model:

| Complexity | The phase | Implemented by |
| --- | --- | --- |
| `mechanical` | Follows a pattern the plan states, with the edits enumerated and no design judgement left | `implement-mechanical` |
| `standard` | Adds new logic to one area along an existing pattern, with judgement in the wiring | `implement-standard` |
| `complex` | Cuts across areas, touches a security or permission surface, or needs the plan's own reasoning to finish | `implement-complex` |

Band the work, not its size. `standard` is the default. `complex` is earned by naming which of its
three triggers applies, `mechanical` by the plan having enumerated the edits; the phase block
carries that clause on its `Complexity` field. A runbook phase implements nothing and carries no
band.
