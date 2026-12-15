# Responses to council round 4 (texts), EXP-U57-11369-FABLE

Author: Claude Opus 5.5. Critics: GPT 6.3 Astra (2 blocking), Gemini 4 Neon (ready, 0 blocking), Gemini 4 Carbon (ready, 0 blocking). Both blocking points are accepted and fixed, so none is open. Because the texts changed after the fourth round, the council skill's one arbiter round (round 5, `--question`) runs on the final bytes.

## GPT 6.3 Astra

Blocking
1. "no test for that exists yet" says more than the record shows (also Gemini 4 Neon and Gemini 4 Carbon, non-blocking). Fixed: "and I don't have a test for that yet."
2. README comparison row: "within" the stock ranges where the ranges only overlap. Fixed: "qrexec ranges overlap the ranges of both stock boots; qube-start ranges overlap both with the default HWP request and fall between them under `performance`".

Non-blocking
3. "The other results held on this machine". Accepted: "The other results were:".
4. "can see this way when another qube is busy". Accepted in a form without the repeated noun Gemini 4 Neon noted: "I didn't test whether a qube can tell from its own clock when another, non-cooperating qube is busy." The README's "Not covered" item uses the same words.
5. New paragraph at "Going by the source". Accepted: measured results and source findings are separate paragraphs now.
6. Disclosure semicolons and the first-version credit. Agreed, kept.
7. Evidence placement and tracker corrections. Agreed.

## Gemini 4 Neon

1. "comparing the fastest of seven runs per boot" reads as if it covered qrexec calls and qube starts. Accepted: "comparing the fastest of seven hypercall-loop runs per boot".
2. Repeated noun in the passive-case sentence. Fixed (as GPT 4).
3. "no test for that exists yet". Fixed (as GPT 1).
4. Possessive on the program name in the index row. Accepted: "topology detection in Xen reads leaf 0xB, not 0x1F (source)".
5. `0x0B` without backticks. Accepted, and the sentence drops the function name so it keeps two code names: "in `xen/arch/x86/cpu/common.c`, topology detection reads only leaf `0x0B`."

## Gemini 4 Carbon

1. "no test for that exists yet". Fixed (as GPT 1).
2. Fold legends: literal boot labels, run tags and field names as code, comma-joined clauses split. Accepted in all three legends, for example "The `-d` runs used the receiver that sleeps between short reads. The `-f` runs used the one that keeps its core busy through 150 ms windows."
