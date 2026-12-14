# Calibration

Each row covers one phase attempt. `references/calibration.md` holds the columns, the collection
protocol and the rule this table is read against.

## Configuration notes

2026-12-10 — the `calibration-metrics` phase 2 and phase 3 rows were gathered in one session,
`0154e683-7aeb-4ecf-b178-244ef2827934`, which ran both phases. Their figures overlap and
neither isolates its phase. One phase per session takes effect from the next plan, the rule
having been written by phase 3 itself.

## Table

| Phase | Session | Orchestration | Band | Trigger | Outcome | Tokens by model | Round trips | Changed files |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| calibration-metrics phase 2 | 0154e683-7aeb-4ecf-b178-244ef2827934 | delegated | standard | default | gate | opus-5 in=52 out=23,200 cache_read=1,459,620 cache_create=135,682; sonnet-5-5 in=22 out=17,342 cache_read=133,699 cache_create=139,251 | 0 | 2 |
| calibration-metrics phase 3 | 0154e683-7aeb-4ecf-b178-244ef2827934 | delegated | standard | default | gate | opus-5 in=226 out=111,137 cache_read=10,499,836 cache_create=516,990; sonnet-5-5 in=132 out=61,660 cache_read=2,582,810 cache_create=341,643 | 0 | 4 |
| inline-arm-wording-and-cap phase 1 | f40d115a-cbfc-49bc-94e4-24e1b3ade8a4 | delegated | mechanical | enumerated | gate | haiku-5-5 in=34 out=22,984 cache_read=347,109 cache_create=165,132; opus-5 in=68 out=30,455 cache_read=2,001,922 cache_create=153,811 | 0 | 1 |
| inline-arm-wording-and-cap phase 2 | ded9eafe-fc0b-4c3a-a96c-dad6b299e946 | delegated | standard | default | gate | opus-5 in=88 out=34,653 cache_read=2,892,970 cache_create=152,908; sonnet-5-5 in=34 out=13,434 cache_read=408,280 cache_create=64,336 | 0 | 1 |
| weed-the-spec-skills-defects phase 1 | dfc32bec-5403-405c-8fff-1da68d848c65 | delegated | standard | default | gate | opus-5 in=96 out=39,851 cache_read=3,156,632 cache_create=177,339; sonnet-5-5 in=74 out=66,483 cache_read=1,784,357 cache_create=186,751; sonnet in=2 out=2,023 cache_read=60,814 cache_create=978 | 1 | 3 |
| fix-the-spec-skills-gate-advance phase 1 | 5ac1bb4b-bd59-49e4-bb39-cbb372ec6131 | delegated | mechanical | enumerated | gate | haiku-5-5 in=38 out=13,185 cache_read=372,080 cache_create=76,111; opus-5 in=104 out=45,647 cache_read=3,285,764 cache_create=172,345 | 0 | 1 |
