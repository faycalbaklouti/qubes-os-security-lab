# Responses, prose round 1, PR 547 (RESULT: clean)

Final body: PR-547/body.md = cut-body-r1.md with trailing whitespace removed on one line ("`klass` now reads the requested qube's class from its own line." ended with two spaces, which would render a line break). No other change.

Cuts: all 7 taken. No fact restored: the two deleted sentences ("Other qubes still get a one-line reply..." and "The second commit adds a unit test...") carry no behaviour change, security ground or untested case.
Reader answer 5 asks whether the KeyError reaches the user as a traceback when policy hides dom0: it would, like the AssertionError before; the limitation sentence states the change, and the case was not tested (named in the visible text). No change.
Reader answer 6 quotes the disclosure, which always stays.
Title unchanged: "vm: fix klass of dom0 without a cached class [bug:low]" (same as the posted title, so not part of this round).
