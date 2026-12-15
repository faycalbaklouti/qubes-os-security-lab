BLOCKING: none

NON-BLOCKING:
- W7 on "There it runs as the dom0 user" in paragraph 3 of `issue.md`: the previous sentence's main-clause location is the GUI domain of the qube, with dom0 in a trailing clause, so the opening adverb can read as stating that a non-dom0 GUI domain also runs as the dom0 user | Name dom0 explicitly at the start of that sentence instead of using the adverb, so the user-privilege statement clearly applies to the default dom0 case (matching `proof-page.md`, which ties the `qubes.UpdateAppMenusFor` user switch to `qubesd` running the refresh as root).
- T2 on "The proof page has its full rule." at the end of paragraph 4 of `issue.md`: the sentence about the three changed tests intervenes between the rule comparison and this pointer, separating the possessive pronoun from the rule discussion | Place the pointer to the proof page's full rule directly after the two sentences comparing the prototype rule with Qubes PR #84, ahead of the sentence on the three changed tests.

CHOICE: Validate both `menu-items` and `default-menu-items` in `svc_set_feature`, while keeping this issue-first report and its direct question to the maintainer. `dom0/qmcp/services.py` (lines 45-48) and `tests/test_dom0.py` (line 757) show the project intentionally allows setting menu entries on managed qubes, and validating the entries closes the path traversal on every supported Qubes version without removing that capability or waiting for `QubesOS/qubes-desktop-linux-common#84`; keeping the direct question fits `OPEN_QUESTIONS.md` and `CHANGELOG.md`, where the maintainer settles trust-boundary choices before shipping one commit per version.

VERDICT: ready
