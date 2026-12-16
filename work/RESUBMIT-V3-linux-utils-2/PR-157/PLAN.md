# Plan: QubesOS/qubes-linux-utils#157, code and text

## Problem
When the receiving qube refuses a symbolic link in a file copy, the sender's error names the link's target instead
of the link, so it points at a file that copied fine (QubesOS/qubes-issues#10936, reported by unman). The PR fixes
the one argument in the receiver; it has no review or comment yet and needs a body that meets the 15 Dec rules.

## Code: owner note (C1.2)
1. Owner: `process_one_file_link()` (qrexec-lib/unpack.c) picks the name each error reports; `do_exit()` sends it,
   and the sender's `wait_for_result()` (pack.c) sanitizes it and prints it as the link's location.
2. Existing helper: `do_exit(code, name)`; nothing new needed.
3. Siblings: every other `do_exit()` in that function and in `process_one_file_reg()` passes `untrusted_name`.
4. Places this patch changes: that one argument (unpack.c:318).

## Code options
A. Keep commit 3f04e1ca as is (pr-keep, body only). One argument, matches every sibling, no behaviour change in
   what is accepted or refused. Signed, unreviewed, on current main.
B. Re-commit with reworded message (W12 possessive, "Send the link's own path instead"). Same tree; replaces a
   signed commit for wording only; force-push on a PR nobody reviewed yet.
C. Add a unit test in its own commit. `make check` builds only validator-test for libqubes-pure; no fixture runs
   unpack.c, so it needs a new harness for one argument (C3.2, C4.3). The end-to-end official, fixed and reverted
   runs already cover it.
Preference evidence: guide sec. 7 "one way of doing a thing" (#150) and smallest change; guide sec. 5: 82% single
commit branches, body = commit message in 22 of 31 PRs. Choice: A.

## Text options
Reader: marmarek, package maintainer. Recent merged bodies here are short: #141 one sentence, #138 69 words, #134
one sentence plus issue link (guide sec. 6; median 26 words since Dec 2024).
T1. Visible: symptom (one sentence, no code names), the quoted wrong message as the one example, cause and fix in
    two sentences, "refusing the link is intended; only the name is wrong". Then the bold Testing and verification
    fold: three to five sentences (bare-metal Qubes OS 4.3.2, official/fixed/reverted receiver, same exit status, an
    allowed relative link still copies, CI tests pass, untested Debian receiver, PROOF_URL), with one block of the
    decisive lines (the three message lines and exit statuses). No separate raw folds beyond that block. Then
    `Fixes QubesOS/qubes-issues#10936` and the one disclosure sentence.
T2. Same as T1 plus separate plain folds for before, after, reverted, regression (the old body had 3 long folds).
    Rejected: the user chose "decisive lines only", full logs on the proof page.
T3. One sentence like #141. Rejected: the cause isn't obvious from the diff; a maintainer would ask why the target
    was wrong to send.
Choice (after round 1): T2 with decisive lines only: bold Testing and verification fold (three to five
sentences, proof link), then short plain folds for before, after, reverted (each with the allowed-link line) and
the CI commands. Title stays `qrexec-lib: name the refused symlink, not its target [bug:low]` (commit subject + tag).

## Kind
`[bug:low]`: an error message names the wrong file; no security claim; the refusal itself is unchanged.

## Proof
PROOF_URL = proof-for-publish/QubesOS__qubes-linux-utils__157 (bare-metal run, 15 Dec, lane
RESUBMIT-CODE-linux-utils-w2), which links the earlier nested-lab proof QubesOS__qubes-issues__10936.
