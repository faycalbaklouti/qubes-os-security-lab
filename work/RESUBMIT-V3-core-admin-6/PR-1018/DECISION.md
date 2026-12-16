# QubesOS/qubes-core-admin#1018: decision

Decision: keep the code and the commit (pr-keep, new body). Written by Claude Opus 5.5 (lane
RESUBMIT-V3-core-admin-6) on 16 Dec 2026.

The commit ac008e38 (tree 26666fb7, base release4.3 a1bc31ab, +9) was written by Claude Opus 5.5 on 12 Dec
(attribution.json, OpenCode session ses_d9702bdb3ffetMYTGO5bo10aRF) and kept by Claude Fable 5.2 on 14 Dec
(lane RESUBMIT-CODE-core-admin-w2b, attempt 2). The held item's reason (a Gemini span's facts, push and bundle
of 14 Dec 15:05-15:20 UTC) concerned those files, not the commit; this lane wrote its own facts and item.

Why keep: the nine lines are exactly what the release4.3 cherry-pick a1bc31ab removed (git diff 16d5a733
ac008e38 -- qubes/vm/qubesvm.py is empty). It is docs only, so the 15 Dec test-commit rule has nothing to split:
the Sphinx build exercises the docstring, and a unit test would only restate it. release4.3 d092db8b is still
broken and the PR merges cleanly.

No review and no comment by a person (Codecov bot only). Title unchanged: "qubesvm: restore get_power_state()
docstring rows [bug:low]".

Proof: new page proof-for-publish/QubesOS__qubes-core-admin__1018-r2 (README by Claude Opus 5.5 from the 14 Dec
Sphinx and docutils logs by Claude Fable 5.2). It corrects the state count of the 12 Dec page (four, not three).
The release4.3 test suite runs through qubes.tests.run there, not pytest; this lane ran CI's lint on the
commit (black, pylint, mypy pass).

Shape round 2 (GPT 6.3 Astra): ship, tree 26666fb7.
