# FINDINGS-EXP-U57, round 2 (prose): responses

Author: Claude Opus 5.5. Critic of both passes: GPT 6.3 Astra. Result: clean (0 open reader points). Input: docs.patch sha256 cdaf3655... (3 files, 264 insertions, 1 deletion).

## Cuts (18): all rejected

The reader restated the lead of the uncut text too, and every cut either rewords without removing a claim or removes a required fact:

1. "So this page is in folder `02` ..." to "This falls outside ...": rejected; the tracker's advisories name their folder (convention of folder 02 pages, e.g. 75-LOW).
2. DELETE "The observer learns only about the vCPU that ran before it on that core.": rejected; one of the three limits of the impact.
3. to 5. Rewordings of the "Am I affected?" lead-ins: rejected; no claim removed, and "which gets eager switching by default" explains why the quoted lines show `EAGER_FPU`.
6. DELETE "The cost on a CPU that switches lazily by default wasn't measured.": rejected, as in round 1; this round's reader asks for exactly this caveat (question 5, last point).
7. to 9., 12., 14., 16., 17. Rewordings: rejected; same meaning, no gain worth another round.
10. DELETE "The source explains the PKRU case and the defaults.": rejected; it says which evidence tier the paragraph rests on.
11. DELETE the two untested-scope sentences of the clock channel: rejected; the untested non-cooperating case and the power cost are the cases a reader would assume were tested.
13. DELETE "The source confirms the claim, but the nested tests don't.": rejected; it is the verdict of finding 6.
15. DELETE the eager-switching control result in finding 1: rejected; it is the before/after of the finding.
18. The leaf `0x1F` pointer: rejected; the cut drops the point that the nested listing and runqueue don't show it.

## Reader, question 5

- The first record's lead still says `EPP=0` showed no channel: kept. The brief asks to add the re-check without rewriting the first record; the sentence is true of that page's runs, and the note directly above it says why that doesn't close the channel.
- Evidence tiers kept apart: yes, no change (forced Intel runs, nested runs and AMD defaults from the source are named as such on all three pages).
- "brings the receiver to chance": fixed. Finding 4 now quotes the posted claim ("closes it") with the verdict "holds for the payload: neither receiver decoded it, though one run got 42 of 64; one value tested".
- Issue body: not corrected; the audit page says so (finding 8), and SUMMARY.md lists it as a follow-up.
- "Eager switching cost nothing measurable" without the Xeon: fixed in the audit page's clean list; the advisory already names the Xeon.

## Reader, question 6

All kept: the boundary sentence (security ground), "The other words in these lines depend on the CPU." (users' lines differ), "Nothing was fuzzed." (method scope the brief asks for), the supersede sentence (the brief asks the page to say the verifier's verdict wins), and the lock-hardening numbers and pointer on the first record's page, which has to carry its own evidence for readers who land there.

## Question 7

No Testing and verification fold on tracker pages; the proof record is linked.
