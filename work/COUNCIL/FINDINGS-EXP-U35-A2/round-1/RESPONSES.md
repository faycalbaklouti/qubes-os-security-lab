# Round 1 answers (FINDINGS-EXP-U35-A2, author Claude Opus 5.5)

Result: clean. GPT 6.3 Astra made the cut pass (28 cuts, all applied) and the reader test (lead restated). I took the cut text as my text, with the changes below, and run round 2 on the exact final text because two facts were restored and two sentences were corrected after this round.

## Cuts

All 28 cuts are accepted as applied, with two restorations of a required fact:

- Cut 1 deleted "What QEMU does with the mismatch comes from reading its source." from the second paragraph of the advisory. That paragraph states the QEMU precondition, which comes only from reading the QEMU source, so its evidence basis has to stay next to it. Restored, shorter: "The QEMU details come from reading its source."
- Cut 26 turned "All runs are harness runs on a build host..." into "All harness runs took place on 14 December 2026 on a build host..." in the finding 5 README. The new form drops that every run there is a harness run, which is the evidence tier. Restored: "All runs were harness runs, on 14 December 2026 on a build host without a GPU, with KSM on."

The cuts left leading and double spaces where they removed the start of a sentence. Those were tidied outside code blocks only; every quoted log line still matches its log byte for byte (check_quotes.py, 0 misses).

## Reader, answer 6 (sentences skipped)

Deleted: "This audit has no account on the GitLab of the project." (advisory; the next sentence now starts "On 16 December 2026"), "The table lists the security issue first and keeps the original finding numbers.", "The heads didn't move during the audit." and "It ran nothing new." (audit notes), the clause "and models of two families made them: ..." (finding 1), the two sentences about the `Co-authored-by` trailer (findings 1 and 5), and "A fix for the project would be written and tested again." (findings 2 to 4 and 5; the finding 1 sentence that carried it is now "It isn't a proposed patch.").

Kept, with the reason:

- "The audit's fix adds 11 lines." It carries the link to the patch and its size.
- "The logs are unchanged apart from these replacements: ..." The proof rules require each README to say how host and qube names were replaced in the published raw files.
- "The audit notes cover the other findings." It is the only link from a proof page back to the audit page.
- "Written with AI assistance.", the models lines and the file lists: the required disclosure and the file index of each folder.

## Reader, answer 5 (questions before merging)

1. The QEMU precondition came from source reading only. Answered by the restored sentence above; the QEMU paragraph under "What goes wrong" already starts "From reading the QEMU source".
2. The audit notes said the code of the five bugs "isn't released", but rutabaga_gfx 0.1.85 and virglrenderer 1.3.0 are releases. Corrected: "...and Qubes OS doesn't ship the device server that reaches them."
3. Finding 6 was called a non-security note only because main has the fixes. Corrected: the paragraph now says that finding 6 reports nothing new, that upstream fixed both bugs on main in June and July 2026, that no release has the fixes yet, and that it matters to anyone who builds the device server against 1.3.0. The heading is now "Why the other six aren't security findings", and the lead of the page says "two upstream fixes that no virglrenderer release has yet" instead of calling it a packaging note that isn't a security issue.
4. Three main commits in the advisory. The evidence lead now says that the harness ran on 15 December 2026 with main at `00f0626ffb5f`; the audit's main (`9dd17211`, 14 December) and the check of 18 December (`b8fcefb9`) were already dated where they appear.

## Models lines

Each of the nine pages now ends its models line with "text review by GPT 6.3 Astra", the critic and reader of this round.
