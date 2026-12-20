Thread: QubesOS/qubes-issues#11425 "Arch Linux template updates fail with xorg-server 26.1.0-4 [bug:mid]", opened by us. besendorf (community, Arch template contributor) wrote on 19 Dec: "This is fixed upstream now".

Facts (all checked on 20 Dec 2026, about 20:30-20:40 UTC):
- Arch fixed the xorg-server ABI provides in 26.1.0-2 (18 Dec). The current xorg-server 26.1.0-4 in [extra] provides X-ABI-VIDEODRV_VERSION=28.0, X-ABI-XINPUT_VERSION=26.0, X-ABI-EXTENSION_VERSION=11.0.
- QubesOS/qubes-gui-agent-linux#282 was merged into main on 20 Dec (main is version 4.4.2). That fixes the qubes-vm-gui package dependencies on main.
- The release4.3 branch of qubes-gui-agent-linux is unchanged (version 4.3.21). Both R4.3 Arch repositories (current and current-testing) still have qubes-vm-gui 4.3.21-1, which depends on X-ABI-VIDEODRV_VERSION<=25.2, X-ABI-XINPUT_VERSION<=24.4 and X-ABI-EXTENSION_VERSION=10.0.
- So on R4.3, pacman -Syu in an Arch Linux template still fails today. It was re-run on a Qubes OS 4.3.2 system in a throwaway clone of an Arch Linux template, against the Arch and R4.3 repositories as of 20 Dec 20:30 UTC. Output, the decisive lines:
  :: unable to satisfy dependency 'X-ABI-VIDEODRV_VERSION<=25.2' required by qubes-vm-gui
  :: unable to satisfy dependency 'X-ABI-XINPUT_VERSION<=24.4' required by qubes-vm-gui
  :: unable to satisfy dependency 'X-ABI-EXTENSION_VERSION=10.0' required by qubes-vm-gui
  error: failed to prepare transaction (could not satisfy dependencies)
- Proof page with those lines: PROOF_URL (write exactly the token PROOF_URL where the link goes; a publisher replaces it).
- Plan: we (the issue author) will close the issue once a fixed qubes-vm-gui reaches the R4.3 repositories.
- Do NOT ask for a backport or a rebuild: that is the maintainers' decision.
- Do NOT repeat the IgnorePkg workaround; it is already in the issue body.
- The comment must end with exactly this line: Written with AI assistance (checked the repositories and re-ran the update with Claude Opus 5.5, reply drafted by Claude Opus 5.5, reviewed by REVIEWER).
  (Keep the token REVIEWER; it is filled in after the review.)

Thread so far (verbatim):
- Issue body (ours) already says Arch fixed the provides in 26.1.0-2, explains that qubes-vm-gui pins the old ABI, and gives an IgnorePkg workaround.
- besendorf, 18 Dec: "see https://github.com/QubesOS/openqa-tests-qubesos/pull/69#issuecomment-7802092354"
- besendorf, 19 Dec: "This is fixed upstream now"
The comment below is the reply we plan to post as a top-level comment. PROOF_URL is replaced by a tracker permalink to a page with the failing pacman lines.
# PLAN: reply to besendorf on QubesOS/qubes-issues#11425

Problem: besendorf wrote "This is fixed upstream now" (19 Dec 20:29Z). The fix is on main only (Arch's corrected provides in xorg-server 26.1.0-2, and qubes-gui-agent-linux#282 merged into main on 20 Dec 14:48Z), so R4.3 users still can't run `pacman -Syu`. Without an answer the issue may be closed while R4.3 is still broken.

Options:
1. Stay silent (the earlier lane's choice). Cost: the comment reads like a reason to close, and nobody records that R4.3 still fails.
2. Short state reply: the fix is on main, but R4.3 still ships qubes-vm-gui 4.3.21-1, so the update still fails there today. We'll close once a fixed build reaches R4.3. One proof link with the failing lines.
3. Same as 2 plus a request for a backport to release4.3. Rejected: a backport is the maintainers' call (orchestrator note), and asking would pressure them.

Maintainers' preference: replies get the answer first, a median of 13 words, one reference and no recap (description skill D5.1, from approved replies). marmarek's own style, e.g. on qubes-issues#11350: one or two plain sentences stating the status ("FYI community templates are not covered ... But (if correct) this definitely want fixing.").

Choice: option 2, two sentences plus the disclosure line. The proof link points at the folder with today's three failing lines, so the claim "still fails today" is visible on the linked page.
