# PLAN: what happens to the trace folds when eleven of our comments are rewritten in place

Author: Claude Fable 5.2 (lane TIGHTEN-COMMENTS). This plan covers one decision that five of the eleven rewrites
share. The other six comments have no folds; each item has its own short plan next to its text.

## Problem

Five comments we posted on 13-14 Dec carry 8 to 55 KB of folded traces under 190 to 950 visible words. They are being
rewritten to the 14 Dec rules (qubes-description-quality D0, D5, D6). Nobody has replied to or quoted any of them
(threads read 14 Dec 15:51 UTC), so the whole text is free to change. The folds can't stay as they are: four of them
contain lab qube names (`e2e-...`, 14 to 74 times each), which D6 row 8 forbids "folds included" and the checker
fails; the fifth (qubes-issues#11369) mixes verbatim log lines with summary lines an earlier model composed.

| Comment | Thread | Asked by | Visible words | Folds |
|---|---|---|---|---|
| r02 | mirage/qubes-mirage-firewall#244 | palainp: "would you mind to try out the fixes againts #239?" | 696 | 4, 50 KB |
| r10 | mirage/qubes-mirage-firewall#243 | palainp: "would you mind to check whether this pull request correctly resolves #238 in your case?" | 328 | 3, 39 KB |
| r14 | palainp/qubes-mirage-dnshole#14 | palainp: "Would you mind to test it (or your LLM) and check whether the issue is now fixed?" | 229 | 2, 42 KB |
| r20 | QubesOS/qubes-issues#10754 (user report, needs diagnosis) | nobody; a diagnosis we posted | 192 | 3, 6.5 KB |
| r01 | QubesOS/qubes-issues#11369 (our own issue, labelled `security` by maintainers) | nobody; measurements for an issue whose text says "no live exploit or real-hardware benchmark was run" | 954 | 4, 9 KB |

Every run behind these comments is published at a commit permalink in our tracker (the "record"), with raw logs.

## Options

A. Keep every fold byte for byte (what the earlier lane did). Fails the checker on lab qube names in four comments.
B. Keep one fold per claimed result, with lab qube names mapped to role names (qubes-code-quality C4.4: "map them to
   role names in public excerpts"), and drop the regression folds. The comments stay 10 to 35 KB.
C. No folds. The few decisive verbatim lines stay in view (r02, r10 and r14 already show five or six), one table of at
   most three rows where the result is a comparison, and one link to the record that holds every run.

## Trade-offs

- B keeps the evidence on the thread, but the excerpt is no longer byte-verbatim (names mapped), and a 20 KB fold
  under a yes/no answer still reads as unfiltered output.
- C is the form maintainers use: none of the 4,630 norm PRs has a fold, replies that maintainers approve have a median
  of 13 words (prs-qubes.md section 5), and palainp's own PR texts here are 400 to 1,200 characters. The cost is that
  a reader must follow one link for the full runs.
- AGENTS.md rule 6a asks that "issues that claim a live result carry the observed trace" in a fold; rule 6b says full
  traces "stay reachable (folded or linked), but nothing is included just to tick a box". The three palainp comments
  are replies on his PRs, not issues, and their decisive lines are in view. r01 is the one comment that adds a live
  result to an issue of ours.

## What the maintainers would prefer, with evidence

- palainp asked a yes/no question on each PR and wrote that our PRs left "a lot of code lines that are very focused
  on issues" (Qubes forum, 44428/101). His own descriptions are short.
- marmarek: "AI-assisted is one thing, but unfiltered LLM output is another" (status room, 14 Dec); "it's really hard
  to read" (https://github.com/QubesOS/qubes-core-vchan-xen/pull/48).
- ben-grande: "reading descriptions feels like a burden, due to repetitiveness"
  (https://github.com/QubesOS/qubes-core-admin/pull/905).
- marmarta: "this is AI assisted, but perfectly concise" (https://github.com/QubesOS/qubes-manager/pull/470).

## Choice

- r02, r10, r14, r20: option C. Answer first, the decisive lines or the three-row table in view, one sentence on
  what wasn't tested, the record link. r20 loses its two screenshots as well: their captions need the lab qube names
  to say which menu entry is which, and the record shows them with captions.
- r01: one fold, rebuilt from the published raw logs: for each measured item the few verbatim lines that carry the
  number in the text, each under the name of its log file, nothing composed. It is the comment that turns an issue
  of ours from "source-level observations" into measured results, so rule 6a applies to it.

## Questions for the critics

1. Would palainp, and the Qubes maintainers on qubes-issues, prefer C over B for the four comments?
2. For r01, is one rebuilt fold right, or should it also be link-only?
3. Anything a reader relied on in the folds that C would lose and the record link doesn't cover?


## Decision after the council round (14 Dec 2026, RESPONSES.md in round-1)

All three critics chose C for r02, r10 and r14 and one rebuilt fold for r01. Two of three asked for observed lines
on r20, and our own rule for a diagnosis comment says the same (qubes-maintainer-review, section 3: "lead with the
answer in a few sentences, then the supporting trace in `<details>`").

| Comment | Example in view (one) | Fold | Links |
|---|---|---|---|
| r02 | three-row table, main against #244 | the five harness lines behind the answer on point 3 | 244.md (results), README.md (setup, builds, raw logs), question-239-point3.md (beside the answer) |
| r10 | two-row table, one row per protocol | none | 243.md, README.md |
| r14 | the capture lines README.md shows | none | README.md |
| r20 | three-row table, 4.3.24 against 4.3.26 | the widget's state lines for both versions, role names for qubes | README.md |
| r01 | three-row table, one row per boot option | raw lines per measurement under their file names | README.md and its logs directory |

Rules for all five: the answer first; nothing the posted comment doesn't say; quoted lines only from a linked page;
no lab qube names, host names or public addresses; cut lines marked; "I closed #242" and "I closed #13" instead of
"I'll close"; the parenthesised disclosure with the review scoped to the text.

Evidence for the preference: the three requests themselves (mirage/qubes-mirage-firewall#243 and #244,
palainp/qubes-mirage-dnshole#14: one question each, plus the design question on #244); replies that Qubes
maintainers approve have a median of 13 words (prs-qubes.md section 5, used here as a stand-in for the Mirage
repositories); https://github.com/QubesOS/qubes-core-admin/pull/905 ("reading descriptions feels like a burden,
due to repetitiveness"); https://github.com/QubesOS/qubes-core-vchan-xen/pull/48 ("it's really hard to read");
https://github.com/QubesOS/qubes-manager/pull/470 ("perfectly concise").
