# DOCS-ADV-01-A2-1, round 1: answers

Critic: GPT 6.3 Astra (`openai/gpt-6.3-astra`), for the cut pass and the reader test. Result: clean, 0 open reader points. Cuts: 1, applied; none changed or rejected.

The artifact was the netback page (`06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md`) with the one sentence that changed after DOCS-ADV-01-A2 round 3, so that the tracker's push gate finds its exact text. The delivered page is byte for byte this round's cut text. `git diff --shortstat` of `docs.patch` is the same before and after the round: 14 files changed, 2921 insertions(+), 883 deletions(-).

| # | Cut | Outcome |
|---|---|---|
| 1 | REPLACE "For patch 16, the earlier “10,000 clean post-fix rounds” statement is withdrawn too." WITH "For patch 16, the “10,000 clean post-fix rounds” statement is withdrawn." | applied: the gate's text `10,000 clean post-fix rounds” statement is withdrawn` stays, and no fact goes, since "withdrawn" already says that the statement was made before. `check_index.py` passes on the result. |

## Reader

Answers 1 to 3 restate the page correctly. Only answer 1 gates on this repository, so the round is clean.

Answer 5 asks three things. All three concern text that rounds 1 to 3 reviewed and that this fix leaves alone, because the orchestrator's resume note says "Don't touch any other text". They go to SUMMARY.md as follow-ups:

- The restart instruction of "What to do" comes before the paragraph (line 17) that says the fixed kernels were only in security-testing and current-testing on 18 December.
- The row for the race in "The three defects" says "a live pass after it" next to "fixed by QSB-129". The live pass of Trace 27 was with this repository's split patches, as the "What was shown" table below it says.
- Line 218 calls the standalone harnesses a separate user-space model, while lines 106, 107 and 307 name ASan/UBSan harnesses on the real source for the XDP and hash cache fixes. Both kinds exist, but the page doesn't say which harness is which in one place.

Answer 6 lists ten sentences the reader would skip. None is deleted, for the same reason of scope, and all but one carry a fact kept from `main`:

| Line | Sentence | Why it stays |
|---|---|---|
| 19 | "QSB-129 says the same." | names the bulletin as the source of the advice about distribution kernels |
| 40 | "The comments in the block say the same with the labels of this audit." | explains the audit labels in the comments of the verbatim command block, which can't be edited |
| 63 | "Nothing from this repository went to the Qubes or Linux security teams before it met full verification standards." | reporting history |
| 71 | "The file was renamed from `00d-CRITICAL` to `06-MEDIUM` on 12 December 2026." | tells readers with old links what changed |
| 95 | "Older versions of this page rated the first defect CRITICAL and the other two HIGH." | rating history |
| 97 | "Two related findings were moved to folder 02 after the hostile review." | says where the other two findings went |
| 118 | "The functions and lines are listed in the fold ..." | a pointer with no fact of its own; left for the next docs refresh |
| 323 | "The analysis classifies the defects as Class A1 / Class C ..." | the result of the code-execution check |
| 359 | "The hostile verifier gave one verdict per defect." and "It places all three in ..." | the verifier's verdicts |

Answer 7: a tracker page has no "Testing and verification" fold, which belongs to pull requests. This page keeps its evidence in the "What was shown" table and the trace folds.
