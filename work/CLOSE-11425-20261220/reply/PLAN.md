# PLAN: reply to besendorf on QubesOS/qubes-issues#11425

Problem: besendorf wrote "This is fixed upstream now" (19 Dec 20:29Z). The fix is on main only (Arch's corrected provides in xorg-server 26.1.0-2, and qubes-gui-agent-linux#282 merged into main on 20 Dec 14:48Z), so R4.3 users still can't run `pacman -Syu`. Without an answer the issue may be closed while R4.3 is still broken.

Options:
1. Stay silent (the earlier lane's choice). Cost: the comment reads like a reason to close, and nobody records that R4.3 still fails.
2. Short state reply: the fix is on main, but R4.3 still ships qubes-vm-gui 4.3.21-1, so the update still fails there today. We'll close once a fixed build reaches R4.3. One proof link with the failing lines.
3. Same as 2 plus a request for a backport to release4.3. Rejected: a backport is the maintainers' call (orchestrator note), and asking would pressure them.

Maintainers' preference: replies get the answer first, a median of 13 words, one reference and no recap (description skill D5.1, from approved replies). marmarek's own style, e.g. on qubes-issues#11350: one or two plain sentences stating the status ("FYI community templates are not covered ... But (if correct) this definitely want fixing.").

Choice: option 2, two sentences plus the disclosure line. The proof link points at the folder with today's three failing lines, so the claim "still fails today" is visible on the linked page.
