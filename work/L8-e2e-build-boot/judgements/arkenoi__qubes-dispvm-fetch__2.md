# Clarity judgement: arkenoi/qubes-dispvm-fetch#2

SIMPLIFIED: led with "Fixes #1: restricts ... receive()" and had a 130-word test sentence. Now opens with what breaks, shows the decisive verbatim lines (stock: "received 2 file(s)" plus planted-extra.txt in dom0; PR: "REJECTED ...") above the folds, and keeps the test paragraph short. Removed the duplicate "Fixes #1". Added the README's own untested-scope note (no public HTTPS remotes).

BLOCKER before PATCH: the regression trace header prints `PR #2 head SHA: 76afb7860b98bf435da0278349d5611a08415241`, but the PR head (and both other traces) is `76afb7860b98b67553ed4c795ea07cd170785c23`. The prefix matches; the rest doesn't. A maintainer would ask which code the --git regression ran on. Fix the log header if it's a typo (and say so in the proof README), or re-run the --git regression on 76afb78. Not changed in the body because the trace is verbatim.

Three folds kept (before, after, regression); each is one distinct run.

Final body: arkenoi__qubes-dispvm-fetch__2.final-body.md (not PATCHed by this reviewer).
