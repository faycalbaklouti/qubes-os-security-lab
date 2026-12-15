# R2-anaconda-addon-30-reply: done

Posted 2026-12-12T23:55:11Z by judge worker JQ-W1A (did not write the draft), as a reply in the existing review thread (in_reply_to 4900692425), not a top-level comment.

URL: https://github.com/QubesOS/qubes-anaconda-addon/pull/30#discussion_r4901337759

## Posted text

````
I'd keep them. On one line the assignment is 90 characters, over black's default limit of 88, so black puts the parentheses back. `disp_firewallvm_and_usbvm` a few lines up is wrapped the same way.

Written with AI assistance.
````

## Live state checked right before posting (23:46-23:55Z)

PR open, head 10761f1d, one commit, checks pending. One review: ryrona2 (author_association NONE), COMMENTED at 21:19:46Z, one unresolved thread at org_qubes_os_initial_setup/gui/spokes/qubes_os.py:759, "Unnecessary extra level of parentheses. Remove?". No maintainer comment or review, no issue comments, PR updatedAt equal to the review time. ACTIONS.md had no earlier reply from another session.

## Judgement

Posted rather than held or folded: the reviewer asked a direct question in an open thread, and a maintainer opening the PR would otherwise see it unanswered and wonder whether a change is coming. There is nothing to fold into a later revision: removing the parentheses means joining the line, and black puts them back. Not a maintainer review, so the 24 h rule does not apply; it went out about 2.5 h after the review, not instantly. The thread is left unresolved for the reviewer or a maintainer.

Facts checked: the joined line is 90 characters (counted at head 10761f1d). The repo was formatted with black in 2fca233 ("Apply python-black", fepitre, 2023-02-04) and has no black config, so black's default of 88 applies. Lines 746-748 wrap disp_firewallvm_and_usbvm the same way (pre-existing code). The lane's black-check.out (black 26.12.0) shows the one-line variant gets the parentheses back. The reply does not claim the whole file is black-clean (black-check.out shows 3 older hunks).

Changes to the draft: split into short sentences; "(over its 88 limit)" became "over black's default limit of 88", because the repo has no black config of its own. Kept the line-746 comparison and the disclosure line.

Priority/title: not applicable (reply only).

## Verification

GET /repos/QubesOS/qubes-anaconda-addon/pulls/comments/4901337759 (application/vnd.github.full+json): body byte-identical to the posted text, in_reply_to_id 4900692425, path qubes_os.py, line 759, commit 10761f1d; body_html renders the code span and the disclosure paragraph. Logged in ACTIONS.md (JQ-W1A, 23:55 UTC).
