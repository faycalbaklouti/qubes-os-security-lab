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


# Responses, round 1 (plan), TIGHTEN-COMMENTS-plan

Author of the plan: Claude Fable 5.2. Three valid critiques (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5), 9 blocking
points. All three choose option C for r02, r10 and r14 and one rebuilt fold for r01. They differ on r20: GPT and Opus
want observed lines on the page, Gemini wants the table alone. The decision is at the end of PLAN.md.

## openai/gpt-6.3-astra

| Point | Answer |
|---|---|
| B1 r20: a diagnosis comment keeps the supporting trace in a fold | Accepted. r20 keeps the three-row table in view and gets one fold with the widget's own state lines for both versions, qube names replaced by role names and the replacement stated. The record link stays for screenshots and full logs. |
| B2 r02: the question on point 3 of #239 needs its answer in view, the support reachable, no measured probability | Accepted. r02 keeps the correction ("the leak goes the other way"), says it was checked in a harness and not on a live firewall, links question-239-point3.md beside the answer, and gives "very low probability" as an opinion with its reason. |
| B3 r01: derived figures need their operands; stock and forced settings, configuration checks and hardware measurements stay apart; drop "a conservative lower bound" | Accepted. The fold lists raw lines per measurement under their file names, with the setting named outside the code block. 674,916,958 is shown as the five run totals it sums. "Lower bound" goes; the text says what was measured (shared L3 on the Xeon) and what wasn't (an E-core L2 cluster). |
| N1 "C is the form maintainers use" overstates | Accepted. The decision cites the three requests and treats the Qubes reply norms as a stand-in for the Mirage repositories. |
| N2 show the comparison once, annotations outside output, mark omissions | Accepted: one example per comment (see the decision). Comment lines inside output blocks become sentences before each block; cut lines are marked. |
| N3 r10: one row per protocol with the positive control; "I tested point 1 only" | Accepted in substance: r10 uses a two-row table taken from 243.md, DNS answered on both builds in each row, and says point 2 of #238 wasn't tested. |
| N4 r14: name the removed destination check as untested | Rejected. The posted comment names three untested items (notification popup, `--subdomains=true`, a real uplink) and doesn't mention the removed check; the brief allows no statement the posted comment doesn't make, and the judge who posted it chose not to bring the removal up. The three posted items stay as posted. |
| N5 r20: link the screenshots, use the project terms, lead with what the widget did | Accepted. Lead: the widget listed a new disposable template right away on both versions. "Devices widget", "disposable template". |
| N6 r01: lead with the strongest result and its hardware scope; say what wasn't read | Accepted. |
| N7 the snapshot isn't permanent | Accepted. Every queue item tells the judge to read the thread again right before the edit and to hold if a person replied or quoted. |

## ai-gateway/gemini/gemini-4-neon

| Point | Answer |
|---|---|
| B1 r02, r10: the linked pages must carry what the comment says | Accepted. r02 links 244.md for the results and README.md for setup, builds and raw logs, and question-239-point3.md beside the answer. r10 links 243.md and README.md. Each sentence is checked against those pages in the item's claims table. |
| B2 public IPv4 addresses fail the checker; r14 quotes a line that isn't on its linked page | Accepted. r14's text no longer prints 93.184.215.14, and its quoted lines are the capture lines that README.md shows. Without folds the other public addresses are gone too. |
| B3 r01 fold: no lab qube names, file names checked at the commit, commands | Accepted. Lines with `e2e-11369-*` are left out (the benchmark header lines); every file name was read at 99b92ef5 with git; the fold says which setting each block belongs to and points to the record for the build and run commands, which are in src/ and the README section "Reproducing From Source". |
| B4 Options C and Choice disagree on "one example" | Accepted. One example per comment: a table for r02, r10 and r20, capture lines for r14. For r02 and r10 this differs from the critic's proposal (lines): the r02 lines show only point 1, the table shows both points palainp asked about, and for r10 the table rows are on 243.md while the capture lines are only in the raw files. D1.3 allows either form. |
| N1 evidence for the preference; palainp's second question; issue norms for r20 and r01 | Accepted. See the decision. |
| N2 the disclosure trailer | Accepted. All eleven texts end with the parenthesised form; the review it names is scoped to the text. |
| N3 re-read before the edit | Accepted, as GPT N7. |
| N4 fold sizes; why r20's screenshots go | Accepted. The fold totals are 6.5 to 50 KB. r20 is a diagnosis that points to a merged fix, not a GUI change, and the images show entries from other steps. |
| N5 D0 faults in PLAN.md and in the five originals | Accepted for the texts that are sent out. PLAN.md is an internal note and stays as the critics read it, with the decision appended. |

## anthropic/claude-opus-5-5

| Point | Answer |
|---|---|
| B1 r02: keep the answer and its evidence | Accepted, as GPT B2. The five harness lines stay as r02's one fold; they have no lab names and are on question-239-point3.md. |
| B2 r20 and r01 under the same rule | Accepted, as GPT B1: rule 6a applies to both. r20 gets one small fold built the same way. |
| N1 the linked records carry lab qube names too | Out of scope for this lane, recorded as its own item in SUMMARY.md: the proof READMEs behind these comments name lab qubes; a pass over the published proof pages would fix that for every item that links them. This lane can't publish, and the permalinks in the comments stay valid. |
| N2 r01 fold content | Accepted, as Gemini B3. The published log headers were checked: they say "bare-metal host 2" or "dom0", not a host name, except four files under bare-metal-a whose first line has a host tag; those first lines are not quoted. |
| N3 r01's visible text | Accepted. No five-column table; the lines a decision depends on (eager FPU cost, hdc=no not closing the frequency channel, lock hardening cost); file and line references leave the visible text. |
| N4 the cost of B | Accepted. |
| N5 links for the preference evidence | Accepted. See the decision. |
| N6 trailer | Accepted. |
| N7 stale future tense in r10 and r14 | Accepted. #242 and #13 were closed on 13 Dec 16:56 UTC; the texts say "I closed". |
| N8 r02 table has four rows | Accepted. Three rows; the two rows for DNS not answering are merged. |
| N9 keep the checksum sentence | Accepted. |
| N10 the link sentence | Accepted. No "verbatim"; the link sentence names what the page holds. |
| N11 dropping r20's screenshots | Noted. |
