# Round 2 responses (author: anthropic/claude-opus-5-5)

The reader read the cut text (`reader-1/rendered-docs.patch` has the cut wording), so the cut text is the base. Cuts are numbered in the order of SUMMARY.md; 1-18 are in advisory 92, 19-53 on the audit page.

## Accepted as written

1, 2, 4, 5, 6, 8, 10, 11, 12, 13, 14, 15, 16, 18, 21, 23, 25, 26, 27, 28, 30, 31, 33, 34, 35, 36, 37, 38, 39, 41, 45, 46, 47, 49, 50, 51, 52, 53 (deleted, the reader skipped it and it holds no required fact). After the cuts, style-check found three possessive chains (W12) in cuts 1, 7 and 44; those sentences now use "of" phrases with the same meaning.

## Adjusted

| # | Cut | What I did and why |
|---|---|---|
| 9 | "uses that file for all device calls" | Corrected, not only cut: the policy sends only the device calls that change something (assign, attach, set assignment, unassign, detach) to `admin-local-rwx`; the read-only device calls go to `admin-local-ro`. My round-2 text was wrong here too. Same fix on the audit page (29). |
| 17 | "The maintainers must decide which local rights the formula should remove" | Reworded: "No fix exists yet, because the maintainers first have to choose which local rights a limited GUI domain keeps." "Must" tells maintainers what to do, and the formula grants rights, it doesn't remove them. This is the one sentence that says why there is no fix, so it stays (reader answer 6 listed it). |
| 19, 20 | lead scope list deleted | The lead keeps the critic's first sentence and gets the area list back after a colon, in eleven words. The brief asks the page to say what was audited, and the lead is where a reader looks first. |
| 24 | verification paragraph | "In each area, a second pass tried to refute every claim. For the GUI, audio and input area, it was still running when this page was written." The page refers to that pass throughout, so one sentence about its role stays. The status clause changes when that pass ends. |
| 29 | L1 cause | "All device calls use that file" corrected as in 9. The `ro` setup is now separated as an open question, matching the advisory (round 1 reader point 4, round 2 reader point 2). |
| 32 | semicolon | Joined with "and" (S6). |
| 40, 43 | "Other source findings:", "Other Xen findings:" | "Smaller notes, all from source reading:" and "Smaller notes from the Xen review:". These items are notes, and calling them findings would make readers look for them in the results table. |
| 42 | semicolon | Joined with "and" (S6). |
| 48 | DELETE "A smaller note from this area:" | The paragraph then read as part of the microphone finding and started in lower case. It now starts "Another note:". |

## Rejected

| # | Cut | Why |
|---|---|---|
| 3 | "The maintainers haven't decided whether `ro` should also limit local rights." | It implies they weighed it. Nothing shows that; it is an open question. Kept: "Whether `ro` should also limit local rights is an open question for the maintainers." |
| 22 | "Both security findings were rated low." | Same as round 1: nothing before it gives the count. Kept "Two security findings came out, both rated low." |

## Reader, question 5

1. Workaround in a real GUI session: not tested, and the advisory says so ("No GUI session was tested, so other GUI domain tools may also fail."). No change.
2. `ro` in the check: added to "Am I affected?": "If the first command prints `ro`, the same calls work, but whether they should is the open question above."
3. Panel menus: fixed. The results table now says the overflow menu was shown live and the group menu rests on the source (same function). The section says the group menu was not tested.
4. The two qrexec services the verification found are not in the 377; the counts note now says so and that both are clean. The second-family review of the 4.4 finding is still pending, as the verdict cell and the section say.

## Reader, question 6

- "The setup is opt-in." and "The boundary is dom0's hardware ...": kept, they are the precondition and the boundary of the security grounds.
- "Which local rights a limited GUI domain keeps is for the maintainers to decide." (summary table): removed; the table cell is now "None." and the Fix state keeps one sentence (17).
- "Each initial review was followed by an attempt to refute every claim.": shortened into 24.
- "The verification pass then checked the claims, reran the live tests ...": shortened to "A verification pass then reran the live tests where it could and searched the tracker and GitHub for duplicates." It is the method section, and the duplicate search is a method fact.
- "These entry points had no earlier line-by-line review.": deleted.
