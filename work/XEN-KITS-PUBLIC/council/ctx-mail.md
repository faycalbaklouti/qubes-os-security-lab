# Context for the mail critique (XEN-KITS-<bug> round 1)

What this is: a plain-text bug report to the Xen Project security team (security@xenproject.org), from an
anonymous contributor (faycalbaklouti, a Proton address), exactly as it would be sent. It is not a patch.
Xen asked for reports without patches (Stefano Stabellini, xen-devel 15 Dec 2026, archive msg01088: Xen can't
accept patches without a real person's Signed-off-by; bug reports without a patch, ideally with a short
description and a reproducer, are welcome). The reports therefore describe the fix in words and never offer,
quote or link a patch.

Route: security@xenproject.org alone (plan XEN-KITS-PLAN, option B; chosen by both valid plan critiques), per
Xen's AGENTS.md rule 1 ("A possible security issue goes to security@xenproject.org first, and nowhere else") and
the owner's rule ("send to xen devel or specify in security ml that it's public info"). Each mail says the
finding is already public in our tracker, so there is nothing to embargo.

TRACKER_SHA: the logs of today's runs are in a proof folder that the posting judge publishes to our public
tracker before sending (proof-for-publish/xenproject__xen__kits-2026-12-15, README attached). The judge then
replaces the token TRACKER_SHA in the mail with the 40-hex commit that the publishing tool prints, the existing
convention of our judge queue (about 40 queued items carry such a token). Treat the token as that commit
permalink; don't block on it. Every other link is an existing commit permalink.

What to check: every number and claim against the attached evidence file (log lines and source lines at staging
3ddf525d3708) and VERDICTS.md; that the first lines give the security grounds (who, what they control, the
boundary, the precondition, what was shown and on which tree); that nothing claims more than was shown; that a
Xen security team member could act on it after one read; and the writing skills. Model names appear only in the
final disclosure line, which has to stay one physical line.
