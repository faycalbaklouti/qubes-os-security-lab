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
