Prose round (round 8), BEN-11415-FIX: the PR text exactly as it would be posted (pr-body.md) and the final
commit message (commit-msg.txt) of the commit on tree 448417784ed0aec99668919ade69992e9e74c1d7 (the shape round 4
said ship for this tree; only the commit message changed after it).

Round 7 was incomplete: GPT 6.3 Astra found nothing blocking and its non-blocking points are applied here, and
both Gemini critics timed out. Every point of rounds 5 to 7 is answered in
/srv/lanes/council/BEN-11415-FIX/round-5/RESPONSES.md, round-6/RESPONSES.md and round-7/RESPONSES.md. The folds
hold transcripts that print each command and its complete output; the folds drop two terminal color codes,
nothing else.

Planned PR title: "Stop using deprecated GRUB version_find_latest [bug:low]" (the commit subject plus the tag;
the priority is a proposal for the pre-judge). Target QubesOS/qubes-antievilmaid, base main. PROOF_URL is replaced
by the publisher with the permalink of the proof folder, whose README.md is attached here for checking facts:
every number in the PR text must appear in the folds or on that page.

The issue QubesOS/qubes-issues#11415 was filed by a maintainer (ben-grande), whose title names linux-pvgrub2;
the warnings come from this repository. The maintainer asked us to fix it without bumping GRUB.
