# Detector precision (hand-checked)

Random sample: 50 maintainer and 50 of our sentences, plus 50 commit subjects from each group. Flags: 27 on maintainer sentences (7 actionable), 47 on ours (28 actionable). Sentences with no flag: 32 maintainer, 20 ours.

| Check | Random sample, maintainers (flags: construction ok / actionable) | Random sample, ours | Enriched, maintainers | Enriched, ours | Construction precision | Actionable precision |
|---|---|---|---|---|---|---|
| `agentless_passive` | 9: 9/0 | 12: 12/2 | 0: 0/0 | 0: 0/0 | 1.0 | 0.1 |
| `cleft_existential` | 0: 0/0 | 0: 0/0 | 5: 5/2 | 5: 5/3 | 1.0 | 0.5 |
| `commit_subject` | 3: 3/3 | 0: 0/0 | 0: 0/0 | 0: 0/0 | 1.0 | 1.0 |
| `dash_semicolon` | 0: 0/0 | 7: 7/7 | 0: 0/0 | 0: 0/0 | 1.0 | 1.0 |
| `discourse_marker` | 0: 0/0 | 0: 0/0 | 5: 5/3 | 4: 4/4 | 1.0 | 0.78 |
| `framing_opener` | 0: 0/0 | 0: 0/0 | 1: 1/0 | 5: 5/5 | 1.0 | 0.83 |
| `heavy_subject` | 2: 2/0 | 2: 2/1 | 5: 5/0 | 5: 4/2 | 0.93 | 0.21 |
| `hedge` | 0: 0/0 | 0: 0/0 | 5: 5/1 | 0: 0/0 | 1.0 | 0.2 |
| `identifier_density` | 1: 1/0 | 13: 13/8 | 0: 0/0 | 0: 0/0 | 1.0 | 0.57 |
| `intensifier` | 0: 0/0 | 0: 0/0 | 3: 3/1 | 5: 5/3 | 1.0 | 0.5 |
| `light_verb` | 1: 1/1 | 0: 0/0 | 5: 5/2 | 5: 2/2 | 0.73 | 0.45 |
| `long_sentence` | 5: 5/5 | 4: 4/4 | 0: 0/0 | 0: 0/0 | 1.0 | 1.0 |
| `nominalization` | 1: 1/0 | 0: 0/0 | 5: 5/3 | 1: 1/0 | 1.0 | 0.43 |
| `noun_stack` | 0: 0/0 | 0: 0/0 | 5: 5/1 | 2: 1/0 | 0.86 | 0.14 |
| `parenthetical` | 2: 2/1 | 4: 4/3 | 0: 0/0 | 0: 0/0 | 1.0 | 0.67 |
| `phatic` | 0: 0/0 | 0: 0/0 | 5: 5/0 | 5: 5/4 | 1.0 | 0.4 |
| `possessive` | 0: 0/0 | 2: 2/1 | 0: 0/0 | 5: 5/4 | 1.0 | 0.71 |
| `self_reference` | 0: 0/0 | 1: 1/1 | 5: 5/3 | 5: 5/3 | 1.0 | 0.64 |
| `unclear_anaphora` | 4: 4/0 | 2: 2/1 | 5: 5/0 | 5: 5/2 | 1.0 | 0.19 |
| `vague_quantifier` | 2: 2/0 | 0: 0/0 | 5: 5/0 | 5: 5/1 | 1.0 | 0.08 |
