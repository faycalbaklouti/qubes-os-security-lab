# PLAN: reply to ben-grande on QubesOS/qubes-core-admin#1051, issuecomment-7860767830

Problem: ben approved #1051, then quoted the restart fold and asked what the arm "sk2" ("a package of the final head") means and
what it includes. He also wrote that pr1046sk is #1051 + #1046, which is right.

Options:
A. Two or three sentences: yes on pr1046sk; sk2 is a package of the PR head as approved, which differs from sk only by one
   unused import removed after the restart runs, and its 10 restarts (2478 ms) are in line with sk; link the proof section. Chosen.
B. A also saying pr1046sk carries that import too. It answers "what it includes" for every arm in one clause and keeps the
   "yes" exact. Take it if it fits one short clause; drop it if the critic finds it distracting.
C. Edit the PR body to explain sk2. Rejected: ben quoted that line (D2.9: never rewrite quoted text).

Maintainers' preference: replies maintainers approve are short and answer first (description skill D5.1, median 13 words);
ben's own replies on core-admin are one or two plain sentences (#1029 issuecomment-7773044561, #1044 issuecomment-7821201640).
No thanks, no restating his numbers, no reply to the openQA remark (it is a note for the maintainers, not a question to us).

Process: FACTS.md -> prose_writer.py --kind reply -> council round 1 (--kind reply: cut pass and reader test, GPT 6.3 Astra)
-> RESPONSES.md -> style-check --kind reply -> queue comment item with priority maintainer.


## Hold fix, round 1 (pre-judge, 19 Dec)

Hold: sentence 3 says the only change from sk was removing the unused import, but the sk and sk2 packages also differ in
qubes/tests/api_admin.py (test_003_vm_list_filter_order folded into test_002, test_004 renumbered, the vm_mock __lt__
replaced by sort_key). Only the non-test code differs by just the import (pkgdiff.txt; PERF-QUBESD-START-MORE NOTES.md line 88-89).

Options:
A. Qualify sentence 3 with "Apart from the unit tests", as the judge suggests, and change nothing else. Chosen: it makes the
   claim exact, keeps the answer first, and the unit tests are not what the restart numbers measure.
B. Say "In qubesd's code" instead. Rejected: it hides that the packages differ elsewhere, which is what the judge flagged.
C. List the test changes. Rejected: ben asked what sk2 is, not for a test diff; the PR's commits already show the tests.

The qualifier is backed by pkgdiff.txt (own extraction of the RPMs whose sha256 match ab.log) and by the PERF lane notes; the
proof page says the import was "removed from the change" and lists the test commits, so nothing in the reply goes beyond it.
The edit is one clause by Claude Opus 5.5 (this lane), so the disclosure line stays as it is. Then one reply council round
(GPT 6.3 Astra), style-check --kind reply, and the item file updated in place with priority maintainer.
