# Context for the mail critique (XEN-KITS-<bug>, round 3)

What this is: a plain-text bug report to the Xen Project security team (security@xenproject.org), from an
anonymous contributor (faycalbaklouti, a Proton address), exactly as it would be sent. It is not a patch.
Xen asked for reports without patches (Stefano Stabellini, xen-devel 15 Dec 2026, archive msg01088: Xen can't
accept patches without a real person's Signed-off-by; bug reports without a patch, ideally with a short
description and a reproducer, are welcome). The reports therefore describe the fix in words and never offer,
quote or link a patch.

Route: security@xenproject.org alone (plan XEN-KITS-PLAN, option B, chosen by all three valid plan critiques:
GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon), per Xen's AGENTS.md rule 1 ("A possible security issue goes
to security@xenproject.org first, and nowhere else") and the owner's rule ("send to xen devel or specify in
security ml that it's public info"). Each mail says since when the finding is public in the tracker and that no
embargo is asked, and leaves the handling to Xen.

Links: each mail links one proof folder, proof-for-publish/xenproject__xen__kits-2026-12-15 (README attached),
which holds the logs of the 15 December runs, the test sources and run scripts, and unchanged copies of the
earlier runs the mails cite (logs/2026-12-12 and logs/2026-12-13, listed in the README under "Earlier runs").
It holds no patch or diff. The posting judge publishes the folder before sending and replaces the token
TRACKER_SHA with the 40-hex commit that the publishing tool prints, the existing convention of the judge queue.
Treat the token as that commit permalink; don't block on it.

Trees: the runs used staging e1b61f9f54f7 (14 Dec). The mails cite source lines at staging 217b999d4264 (15 Dec
12:16 UTC, the current head with that day's XSA fixes). Between the two, only xen/arch/x86/domain.c (XPTI, after
the cited lines) and xen/common/memory.c (XSA-537, above prepare_ring_for_helper()) changed among the cited files,
and none of the functions involved. The attached evidence files quote lines at 3ddf525d3708; those equal the
217b999d4264 lines for every cited file except common/memory.c.

Models used: the line comes from the records (EXP-U19 and EXP-U19-ver for stime2tsc and ioreq, XK-e2e and XK-e2e2
for vPIC and vcpu-time, EXP-U29 and EXP-U29-ver for libxl, this lane for the 14 and 15 December builds and runs).
Review names the critics that returned valid critiques; the judge rebuilds the line from the last clean round.
The line has to stay one physical line.

vcpu-time only: a list of Xen findings went to security@xenproject.org on 2 December 14:08 UTC; its body is not
available to this lane, but the tracker added this race 28 minutes earlier. The queue item makes the judge
confirm in the Sent folder that the list named it before sending.

Round 3: RESPONSES.md (attached) answers every round-2 point. The evidence file has a new section "Added for round
3" with the facts checked on 15 December at staging 217b999d4264 and the stable heads; the proof README has the
same stable comparison and the publication dates. Check that the answers were applied, that no number or claim goes
beyond the attached evidence, that the first lines give the security grounds (who, what they
control, the boundary, the precondition, what was shown and on which tree), that a Xen security team member could
act on it after one read, and the writing skills.
