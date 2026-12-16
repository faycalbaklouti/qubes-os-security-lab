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
