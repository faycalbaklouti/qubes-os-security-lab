# Responses, council FINDINGS-HELD-EVIDENCE-A2 round 3 (prose, author anthropic/claude-opus-5-5)

Critic and reader: openai/gpt-6.3-astra for all four texts. Result: clean (every reader restated the page). This was the
last round allowed. The final texts are the cut texts, except for the rejected or adjusted cuts below and three fixes the
readers asked for. After the edits, style-check reports 0 FAIL and 0 WARN on all four pages, and render_md --check 0 errors.

## held-findings-evidence-2026-12-12.md (20 cuts)

1. "showed security impact": rejected; "a security impact" is the usual idiom on the tracker's pages.
2. "U8-03 is documented design except for a reported hang like one already tracked": rejected, as in round 2 (keeps "The
   sixth" and "an open issue", which the reader needs).
3. Accepted. Reader point 5 said the precedence rule needs a qualification for U8-03, so the text adds "For U8-03, the later
   submission review takes precedence over the verifier."
4. "otherwise the finder did": rejected; kept "or the finder where no verifier ran".
5. "the U8-03 symlink behavior is documented": rejected; "documented design" is the verdict.
6. Accepted.
7. Delete "See below": accepted (the table links the section).
8. Accepted, with "the raw output".
9 and 10: accepted.
11. "all three reviewers' notes": rejected again; the finder isn't a reviewer.
12 to 18: accepted.
19. "Two checks in Table 2 ... relate to these findings": rejected. The two checks are not in table 2; they come from the U7
    runs. Kept "Table 2 lists the other checks that held up. Two relate to these findings:".
20. Accepted.

Reader point 5 also asked why the findings table states the backup hang as established: fixed. The table cell now says
that `--verify-only` "was reported to write through a symlink and to hang on a FIFO header".

## harden-network-interfaces-ipv6-limits.md (13 cuts)

1. Adjusted: took the shorter wording but kept "the opt-in network hardening service", because "network hardening" alone
   doesn't say which setting the reader should look for.
2. Accepted, with "The net qube" as the subject.
3 and 4: accepted.
5. "qubes-core-agent-linux's": rejected again (possessive on a program name, D0 W12).
6. Accepted, with "Commit" before each hash and "into the optional file, behind the prefix filter".
7. Drop the line numbers: rejected again (the anchor only works in the GitHub file view).
8. "[finder's report][work]": adjusted; the link goes to the work mirror README, so it isn't labelled as the report.
9 and 10: accepted.
11. Rejected: the reworded sentence makes the linked audit "list versions on Qubes OS 4.3.2, bare metal, KSM off", which
    reads as a version list instead of the setup.
12 and 13: accepted.

Reader point 5 (system-wide limits on all interfaces, a packaged test, kept logs, independent verification): the page states
each of these as open; no change.

## preload-keeps-old-features.md (15 cuts)

1. "the next request still gets the old settings": rejected; the waiting disposable is the mechanism and stays in the lead.
2. "Confirmed on bare metal on 12 December 2026.": rejected (sentence fragment).
3 to 9: accepted.
10. Accepted, with "the Whonix extension" (the bare "the extension" has no antecedent in the item).
11 to 13: accepted.
14. Accepted. Reader point 5 said the lead claims each change alone but the test changed both together, so the item adds
    "The code compares neither, so each should behave the same, but the test made both changes at once."
15. Delete the scripts line from Files: accepted (How to reproduce links the folder and describes each script).

## initialize-home-chown-and-nautilus-recent.md (9 cuts)

1 and 2: accepted.
3. Delete "The function moved its owner to UID 1000.": rejected. The move from UID 1002 to 1000 is the condition the test
   creates, and the table shows only owners, not that change.
4 and 5: accepted.
6. Accepted, with the two facts as a short list under "On main (573c5c05, 16 December):".
7 to 9: accepted.

Reader point 5 (separate patches, the #684 overlap, real end-to-end tests): stated on the page; no change.
