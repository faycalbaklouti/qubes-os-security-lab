# PLAN r27: our inline comment 4908161024 on crass's draft QubesOS/qubes-core-admin-linux#246

## Problem
The inline comment of 14 Dec 03:57 UTC reports the one regression we found in the draft (the new rule marks every
loop partition for export) and offers a two-token suggestion. Two of its sentences carry three code identifiers each,
one joins two changes with "and with", and it has no disclosure line. Nobody has replied; the suggestion wasn't
applied or dismissed.

## Options
A. Add the disclosure line only.
B. Split the dense sentences, name the directory in words, keep the suggestion block byte for byte, add the line.
C. B, and drop the last paragraph (the marker-file case that the suggestion doesn't fix).

## Trade-offs
C hides the one case that stays open after the suggestion, which the author must know before applying it. A keeps
the sentences the D0 checks flag (W11, S6).

## What the maintainers would prefer, with evidence
- qubes-maintainer-review section 2: an inline comment is the finding in a few lines plus a suggestion block.
- marmarek asks for the edge case in the same place: "I'm not sure what happens if cancel is done during the above"
  (https://github.com/QubesOS/qubes-core-admin/pull/867): keep the open case with the suggestion.

## Choice
B. The suggestion block is unchanged (checked byte for byte against the posted comment).

## Claims, each with the place a reader can check it (record.md is the page the review body links)
| # | Sentence (short) | Where |
|---|---|---|
| 1 | a loop partition has no loop/backing_file attribute, so the rule marks every loop partition for export | "What follows from this", second point |
| 2 | after losetup -P on an image in a qube's directory, the partition shows up in qvm-block while the whole device stays hidden | "Partitions", case D4 |
| 3 | with ATTRS a partition follows its whole device; with the DEVTYPE check the rule covers whole devices only; nine tests pass (test_003 with the settle) | Result table, last row |
| 4 | a partition of an image in a directory marked .qubes-exclude-block-devices is still listed; the helper reads a path a partition doesn't have; not tested | Result table, last row, last column; "What follows from this", third point; "Not covered" |

## Model record for the last line
The tests: lane EXP-U25-ver, whose own model note says the three-arm run was Gemini 4 Neon's (a refusal fallback,
reworked from Claude Fable 5.2's first script) and that finding and building #246, the #805 tests, the variants, the
verdict and the planned text were Claude Fable 5.2's (session mix: Fable 58.5%, Gemini 4 Neon 41.5%). The posted text
was edited by the judge JQ-EXP-U25-ver on Claude Opus 5.5. This text: Claude Fable 5.2.

## After round 1 (answers in RESPONSES-round-1.md)
The path condition from the posted comment is back (`*/appvms/*/*.img*`), the two rule changes are described in
the order new rule, existing rule, and the disclosure names the finding and the suggested change (both Claude Fable
5.2 per the lane's model note).
