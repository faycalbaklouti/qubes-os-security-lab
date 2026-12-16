# Round 1 responses (plan), QubesOS/qubes-issues#11388, author claude-opus-5-5

BLOCKING
1. Trace placement: accepted. Choice B, one fold under Additional information; Actual keeps both observed outcomes visible.
2. "no R4.3 package ships": accepted. The check covered only some repositories and isn't on a linked page, so the issue says only that the test used the compositor built from source in a Fedora 44 qube.
3. "paste-able steps": accepted. The shim needs compiling and the comparison is a script, so the steps now describe the actions and point to the proof page scripts (twl2.sh, l2e_wshim.c, l2e_clip.py) instead of claiming the lines paste as-is.

NON-BLOCKING
- Title: accepted: "Copying from a Wayland qube can corrupt the text or close its windows [bug:low]".
- Security wording: accepted; no security paragraph, and the plan reason now reads "clipboard corruption and a compositor crash, no access across qubes".
- Headings and Expected: agreed; Expected states contents and window behaviour; XWayland limitation once.
- Cause, fix and proof links: kept; harness, other fixes and canary wording out.
- Folds assertion: accepted; dropped.
- Disclosure and final checks: accepted; the prose round is read for facts too.
