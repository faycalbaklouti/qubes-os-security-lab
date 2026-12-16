# Responses to council round 1 (XEN-11369-REVIEW-comment, kind reply, cut-only)

Critic and reader: GPT 6.3 Astra (`openai/gpt-6.3-astra`), another family than the author (Claude Fable 5.1). Record: `/srv/lanes/council/XEN-11369-REVIEW-comment/round-1/` (SUMMARY.md, cut-comment.md, cut-1/, reader-1/). Result: clean, 13 cuts applied, 0 open reader points.

Input to the round: `out/comment.pre-council.md` (the writer's text after three factual corrections by the same model, see NOTES.md). Output: `out/comment.md`.

## Cuts

| # | cut | taken? | why |
|---|---|---|---|
| 1 | opening two sentences merged into "None of the four areas in this issue matches a published CPU side-channel attack shown to work between qubes with SMT off and current microcode." | yes | shorter, same claim |
| 2 | "Turning the three remaining mitigations on ..." -> "Enabling the other three mitigations by default would stop no demonstrated attack." | yes | same claim |
| 3 | "Eager FPU switching stays the one default change I'd make:" -> "I'd change only the FPU default to eager switching:" | yes | plainer |
| 4 | LazyFP sentence reworded to "In 2018, LazyFP exploited lazy switching to read ..." | yes | same facts |
| 5 | AMD sentence split into "Xen still switches lazily on AMD. AMD and the Xen advisory say those CPUs aren't affected." | yes | shorter sentences |
| 6 | 2012-2015 cache sentence split into two, with "attacks" instead of "cache attacks" and the libraries sentence separate | partly | the first L1, then LLC order is kept; "cache attacks" restored because "attacks between Xen VMs" alone is too broad, and the libraries clause rejoined so the reader doesn't skim it as a separate sentence (reader answer 6) |
| 7 | cluster L2 sentence -> "a smaller shared cache of the kind the data-leaks page says Qubes can't protect against" | yes | plainer |
| 8 | "The clock channel I measured is a cooperative covert channel." -> "The measured clock channel is cooperative and covert." | no | "cooperative and covert" changes the meaning; "cooperative covert channel" is the term the data-leaks page uses |
| 9 | "the vendors answered it with guidance ..." -> "vendors issued guidance for crypto developers, not microcode" | yes | shorter |
| 10 | delete "What Qubes already does works." | yes | the next sentence says it |
| 11 | bulletins clause -> "Qubes published its 2025 and 2026 CPU bulletins within three days of Xen's" | yes | active voice |
| 12 | residual-risk sentence -> "Risks remain: CPUs past microcode support, shared caches and frequency effects no vendor mitigates, and two to four new hardware bugs a year." | yes | shorter, same list |
| 13 | "Sources, the per-attack details, and the options with a cost" -> "Sources, attack details and options with a cost" | yes | shorter |

## Reader points

- Answer 5 asked whether eager switching was benchmarked on AMD, where the default would change: it wasn't. Added one sentence: "I haven't measured it on AMD, where the default would change." (a required fact: the one case a reviewer would assume was tested).
- Answer 5 asked for the evidence behind "block every cross-domain CPU attack in the Xen advisories": the cut had dropped the precondition. Restored "on CPUs that still receive microcode"; the per-advisory evidence is the review page's tables, linked.
- Answer 5 asked whether the Xeon used eager switching in the baseline: yes, it is Xen's default on that CPU, and the earlier comments in the thread say so; not repeated.
- Answer 6 listed four sentences a maintainer would skim. Dropped the "Not affected lists also change" sentence (it is on the review page). Kept the 2012-2015 cache evidence and the Hertzbleed sentence because each is the reason for one conclusion in the first paragraph, merged the libraries clause into the cache sentence.
- Answer 7 (no testing section): this comment reports a review of the public record, not a test; the review page has the sources. Nothing added.

## Trailer

The disclosure trailer names the models that did each step: review and comment by Claude Fable 5.1 (the lane's session model and the writer model recorded by prose_writer.py in `/srv/prose-writer/XEN-11369-REVIEW-comment/MODEL.txt`), cut review by GPT 6.3 Astra (council record).


# Page (docs/audits/xen-cpu-mitigations-review-2026-12-16.md), council XEN-11369-REVIEW round 1

Kind prose, author anthropic/claude-fable-5-1, critic and reader GPT 6.3 Astra (openai/gpt-6.3-astra), record /srv/lanes/council/XEN-11369-REVIEW/round-1 and aws:/srv/qubes-lab/runs/completion-20261212/COUNCIL/XEN-11369-REVIEW/round-1. RESULT: clean (0 open reader points). The input was the page after the live-check section was added (17:1x UTC).

## Cuts (20 applied by the critic; fate of each)

1. DELETE "The residual risk sits elsewhere." Taken.
2. REPLACE the status-room questions with one sentence. Taken, then deleted with cut 3's neighbour (reader answer 6 would skim it); the page no longer explains the status-room origin, which the comment and the lane record do.
3. REPLACE "adds no new measurement, only one read-only check ..." with "cites each attack's requirements and results, omits attack steps and adds no new measurements". Taken; the live check is a configuration read, not a measurement, and has its own section.
4. DELETE "For each area this review collected ...". Taken.
5. REPLACE "Each attack was then judged ... Those are" with "The review compared each attack with Qubes OS defaults:". Taken, then split into two sentences for the style-check (S6 long sentence).
6. REPLACE the "sources were read, not run" sentences with "The review also covered ... No attacks were run." Taken in part: "No attacks were run" replaced by "The sources were read, not run: <list>" in one sentence, because the methods list is the reader's only way to see what was and wasn't consulted (claim bar); the critic's "also covered" had lost its antecedent after cut 4.
7. DELETE "So on the hardware where the content leak was shown, Qubes OS has switched eagerly since 2018." Taken: the previous sentence already says Qubes shipped it in QSB-041.
8. REPLACE the activity-signal sentences with "With lazy switching forced on an Intel Xeon, the issue measured only whether the previous qube on that core used AVX registers. It didn't test AMD." Taken.
9. REPLACE "... and one search found none." with the shorter sentence. Taken; NOTES.md keeps the "one search" caveat.
10. DELETE "Cache attacks between VMs on Xen were shown in 2012." Taken (the next sentence carries the fact with its reference).
11. REPLACE "The E-core cluster L2 is a smaller and faster shared level ..." with "Four E-cores share a smaller, faster L2 with the same kind of risk." Taken.
12. REPLACE the CPU-pools sentence with "To keep selected qubes on separate clusters, use Xen CPU pools or pinning manually with `xl`." Taken; "supported" stays in the options table.
13. REPLACE "The 5 bit/s channel in the issue is a cooperative covert channel" with "The issue measured a 5 bit/s covert channel between two cooperating qubes." Taken.
14. REPLACE "The paper's point is that code written to be constant-time can still leak this way." with "The paper shows that even constant-time code can leak this way." Taken.
15. REPLACE heading "What Qubes OS already does, and how much of it works" with "What Qubes OS blocks and what remains". Taken.
16. DELETE "Two design properties help as well." Taken.
17. REPLACE "Against the public record ... The residual risk:" with "The remaining risks are:". Taken; the claim lives in the lead, now scoped (reader point 1).
18. REPLACE the live-check opening with "Read-only checks ran on one bare-metal Qubes OS 4.3.2 host on 16 December 2026 at 17:12 UTC." Taken.
19. REPLACE "The kernel's vulnerability files read the same ... line for line." with "The kernel vulnerability files were identical in dom0 and a running PVH qube." Taken.
20. REPLACE "They report a mitigation in place for" with "They report mitigations for". Taken.

## Reader (answers 5 and 6)

- 5a, what supports "blocks every cross-domain CPU attack in the public Xen record" given the cache attacks: the lead now says "every cross-domain CPU attack that has a Xen security advisory, on a CPU that still receives microcode. The cache and clock channels, which have no advisory and no vendor fix, remain." That is what REVIEW.md part 2 shows (XSA-254 to XSA-552 read; the 2012 to 2015 cache papers have no XSA).
- 5b, constant-time software as "the fix" for clock and power attacks contradicts the Hertzbleed section: the options row now reads "the fix the cache papers point to; for clock and power, the vendors' guidance for crypto developers, since Hertzbleed showed constant-time code alone isn't enough".
- 5c, evidence for eager switching on AMD: the lead now says Linux adopted eager mode in 2016 on every x86 CPU, AMD included, and that the cost on AMD, where the Qubes default would change, is unmeasured. No AMD measurement exists; the page doesn't claim one.
- 6, sentences the reader would skim: the status-room sentence, the "also covered" sentence and "No attacks were run" are gone or merged (see cuts 2 and 6); the detailed bulletin-timing sentence is gone (the three-day sentence stays, the per-bulletin dates are in REVIEW.md); "This confirms the defaults as read from the packaging. SMT is off." merged into the next sentence. Kept: the 2014 to 2015 citation sentence (the brief says keep every reference) and the 2023 to 2026 list of bugs (it is the evidence for "two to four a year").
- 7, no Testing and verification fold: the page is a docs page, not a PR; the "Live check" and "Not covered" sections carry that role, as the reader found.

## After the round

Edits after the cut text, all by Claude Fable 5.1: the seven replacements above (lead scope, AMD sentence, constant-time row, three skim deletions, one merge), the leading-space cleanup the cut left, one sentence split for the style-check. Final style-check: 0 failures, 6 warnings (citation parentheticals and two enumerations at lines 24, 52, 62, 68, 85, unchanged in kind from before the round). render_md.py --check against tracker main 1229df2: 0 errors, 0 warnings. The final bytes differ from the round-1 cut text by these edits; a judge who wants the council to see the final bytes can run round 2.


## Comment, round 2 (16 Dec, after the user's "still chunky to read", comment 7780262763)

Rewrite by Claude Opus 5.5, cut-only from the published page (tracker 7d2a4d7c1, md5 bc36cd5e matches main): 370 words to 233 visible words. No new claims: every row and sentence is in the page's lead, findings table and options table (lines 3, 5, 30-33, 48, 105, 108, 112). The previous text is kept as comment.v1-370w.md.

Council XEN-11369-REVIEW-comment round 2, kind reply, author anthropic/claude-opus-5-5, critic and reader GPT 6.3 Astra: RESULT clean, 6 cuts, 0 open reader points.

| Point | Answer |
|---|---|
| Cuts 1-6 (shorter wording for the lead, the FPU sentence, microcode, advisory coverage, the FPU row, the link sentence) | all taken as written |
| Reader 5: what is COUNCIL_CRITIC? | placeholder for this round's critic, replaced with GPT 6.3 Astra in the disclosure |
| Reader 5: AMD benchmarks before changing the default | already said in the lead (cost on AMD unmeasured); the page says the same; no new number exists, so nothing added |
| Reader 5: evidence for "blocks every cross-domain CPU attack covered by a Xen advisory" | on the page (lead and per-advisory findings); the link carries it |
| Reader 6: the residual-risk sentence | kept: the brief asks for the real residual risk; reworded from "What's left is" to "The residual risk is" (style-check S9) |
| Reader 6: the disclosure sentence | kept: the AI disclosure always stays |
| Reader 7: no testing section | a comment on a review of published work; the page's "How" and "Live check" sections hold it |

style-check --kind comment --repo QubesOS/qubes-issues: 0 failures, 0 warnings (out/style-check-comment.txt).
