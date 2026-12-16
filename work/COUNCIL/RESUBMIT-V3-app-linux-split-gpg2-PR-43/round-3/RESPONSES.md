# Round 3 (shape) responses, QubesOS/qubes-app-linux-split-gpg2#43

Author: Claude Opus 5.5. Critic: openai/gpt-6.3-astra (another family than the author), removal-only review, `RESULT: clean`, `VERDICT: ship`, no blocking points. Tree reviewed: `cebb9a7ef9a86da0a785fa02c7d4e98b763c670d` (`TREE.txt` in this folder), head `d7b8296d4c4f4c15f69a934abe446fdf36cb127e`, base `c72f19ce425e16f5120322422c52ad1568ffcbb2`.

`git diff --shortstat origin/main...` before and after this round: 3 files changed, 93 insertions(+), 1 deletion(-). Nothing was changed after the review, so the tree that ships is the reviewed tree.

## NON-BLOCKING

1. The diff does only the fix, with its config note and tests. No change.
2. `setkeydesc()` owns the selection for SIGKEY and SETKEY; `__init__` and RESET clear it; one filter with two callers. No change.
3. Existing helpers searched and kept; the two keygrip listings in the tests are justified. No change.
4. Neither test to delete; the mutations show both catch regressions. No change.
5. "every" in the comment of `refuse_wrong_key_usage()` overstates the evidence, "not a reason to change the tested implementation". Left as is, as answered in round 2, point 2: the comment stays byte for byte in the module that was built and tested end to end, and the commit message carries the precise wording.
6. No change beyond the bug; the error reply stays, since the `Filtered` variant breaks hidden-recipient decryption. No change.
