# Rounds 11 and 12: first runs stopped and run again (2026-12-14T21:45Z)

council.py changed on the host at 21:10:50Z: the limit on critics running at once went from 16 to 24, and a critic's answer is no longer taken from a turn that ended in an error or that the provider was about to retry. A council run keeps the code it started with. Rounds 11 (started 20:32:22Z) and 12 (started 20:59:55Z) still ran the old code, so their critics could start only while fewer than 16 critic sessions ran on the host, which almost never happened once newer runs used the limit of 24. Round 14, started at 21:30Z with the new code, had its three critics running within a minute.

State when the two runs were stopped at 21:44Z:

| Round | Artifact | Waited | What it had |
|---|---|---|---|
| 11 (shape, commit e725f833, tree f35a6e23) | the patch | 72 minutes | Claude Opus 5.5: `ship`, no blocking point. Gemini 4 Neon: `ship`, no blocking point. GPT 6.3 Astra: one status line and no critique (the old code took it as the answer). The spare critic never got a slot. No `SUMMARY.md`. |
| 12 (reply) | `reply.md` | 44 minutes | GPT 6.3 Astra: an empty answer. The other two critics never got a slot. No `SUMMARY.md`. |

Neither run finished, so neither counts as a round. Their files are kept in `round-11.attempt1-stopped-old-council-two-critiques/` (the two critiques, the answers written to them, `TREE.txt`, the prompt and inputs) and `round-12.attempt1-stopped-old-council-no-critique/`. Both rounds were started again under the same numbers with the same artifacts (`cmp` against the stopped runs' inputs: identical patch, identical `reply.md`) and the current council.py. No critic was chosen or dropped by this: the tool picks the critics, and the two finished critiques of round 11 agreed with each other.
