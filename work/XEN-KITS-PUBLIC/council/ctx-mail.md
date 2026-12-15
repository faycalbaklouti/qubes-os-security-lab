# Context for the mail critique (XEN-KITS-<bug>, round 4)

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

Trees: the runs used staging e1b61f9f54f7 (14 Dec). The mails cite source lines at staging 63ff34b475b8 (15 Dec
19:24 UTC, the current head, with that day's XSA fixes and XSA-552). Between the two, only xen/common/domain.c
(XSM hooks and XSA-552; the VCPUOP_set_singleshot_timer case is now at line 2263, with an unchanged body) and
xen/common/memory.c (XSA-537, above prepare_ring_for_helper()) changed among the cited files, and none of the
functions involved. The attached evidence files quote lines at 3ddf525d3708 or 217b999d4264; those equal the
63ff34b475b8 lines for every cited file except common/memory.c (3ddf525d3708 quotes only) and common/domain.c (one
line lower since XSA-552).

Models used: the line comes from the records (EXP-U19 and EXP-U19-ver for stime2tsc and ioreq, XK-e2e and XK-e2e2
for vPIC and vcpu-time, EXP-U29 and EXP-U29-ver for libxl, this lane for the 14 and 15 December builds and runs).
Review names the critics that returned valid critiques; the judge rebuilds the line from the last clean round.
The line has to stay one physical line.

The fifth report (vcpu-time) is withdrawn: Xen published the same race as XSA-552 on 15 Dec 19:21 UTC (xen-devel
msg01167, fix in staging 0f55dac2b9 and 63ff34b475), so four reports remain. The proof README says so.

Round 5 (libxl-eject only) is the arbiter round after four rounds: RESPONSES.md (attached) answers every round-4
point, and the author's question names the points the text keeps. Round 4: RESPONSES.md answered every round-3 point. The evidence file has sections "Added for round 3" and
"Added for round 4" with the facts checked on 15 December (source lines at staging 217b999d4264, rechecked at 63ff34b475b8, stable heads,
commit ids checked with git, hypercall tables, run results); the proof README has the stable comparison and the
publication dates. Check that the answers were applied, that no number or claim goes beyond the attached evidence,
that the first lines give the security grounds (who, what they control, the boundary, the precondition, what was
shown and on which tree), that a Xen security team member could act on it after one read, and the writing skills.

Time: please read only the files listed in PROMPT.md. You don't need council.py or other lane files, and the facts
are in the attached evidence. Open the Xen source (/srv/lanes/XEN-KITS-PUBLIC/xen-work/xen, commit 63ff34b475b8)
only to settle a specific doubt, and return the review within about ten minutes.
