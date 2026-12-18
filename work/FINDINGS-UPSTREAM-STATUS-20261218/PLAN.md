# PLAN: status page update of 18 Dec 2026 (FINDINGS-UPSTREAM-STATUS-20261218)

skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality, qubes-submission-council 2026-12-18T01:54Z

## Problem

`advisories/UPSTREAM-STATUS.md` was last checked at 17 Dec 23:05 UTC. Since then, our fix for the zfs report went out as QubesOS/qubes-zfs#5, and we answered ben-grande on QubesOS/qubes-core-admin#1044. The findings table behind the page (SUBMISSION-GAP-20261217/TABLE.md, the source of the page's first 98 rows) counts 105 findings since 18 Dec 02:00 UTC: it holds the Xen grant-table report and three forum guides (#35168, #3354, #13749) as unsent. The page counts only #35168 of these four.

## Options for the unsent items

1. Count all four as "not reported yet": the Xen report under Medium (its tag is Xen sec:mid), the three guides under Not rated (no tag). Total 104, which is the table's 105 minus the FRED report that the page already leaves out by the Xen team's ruling.
2. Count only the grant-table report (102, the number of the status room's pinned list, edited at 23:48 UTC, before the table added #3354 and #13749).
3. Count nothing new (101).

Choice: 1. The page's rule is "Written up here but not sent to the project". All four have a published write-up (proof page or advisory) and are unsent. The orchestrator's brief says to keep the grant-table report as unreported and to keep counting the forum guides by the page's rules. Option 2 would leave two live-confirmed guides out without a rule that excludes them. The pinned list is the orchestrator's to update (noted in SUMMARY.md).

## Options for the forum wording

1. One short paragraph under "Not rated: not reported yet (3)" says once that agents never post on the forum and that the audit's owner will post the drafted notes (their decision of 17 Dec); each row keeps only the finding and the thread's state.
2. The same two sentences repeated in each row, as the old single row had them.

Choice: 1. The fact is the same for all three rows, and a repeated sentence makes the list harder to scan. The page calls the person running the audit "the audit's owner", as docs/pr-999-duplication-root-cause.md does; "the user" could be read as a Qubes user.

## Other rows

- zfs (#11424): add qubes-zfs#5 and two sentences on its first CI run, which failed on a DNS error while pulling a container image (GitLab job 19099541445), with the proof link. The PR page shows a failed run, so a reader should learn it isn't the change. The state stays "no reaction yet".
- #6829: one sentence for our revision of #1044 and one for the question we asked ben-grande (23:20:13 UTC comment). The row stays "fix under review".
- #11423: the advisory page 92-LOW-OPTIN was published at 00:04 UTC; link it like the other rows. It links the same proof the row linked before.
- Wyng: the page linked github.com/tasket/wyng-backup/issues/311, which returns 404; the issue is on Codeberg (API: closed 13 Dec, last update 15 Dec).
- Intro: the check time from `date -u` after the last re-check (02:13 UTC); one sentence that the forum guides are not rated because they get courtesy notes, not tagged reports.
- "How this was checked": one sentence that the forum threads were checked.

## Left out

- No row for QubesOS/qubes-linux-kernel#1438 ([bug:mid]), #1045, #1046 and #1047 (not security) or the R4.4 `@releaseDomain` note (bug:low): the page lists security findings only.
- README.md's index row says "Checked on 17 December 2026". It is a date, not a count, and the brief limits index edits to counts that are wrong; follow-up for the orchestrator.

Maintainers' preference: the page is our own tracker page for maintainers and users. The tracker rule for user-facing docs keeps facts, links and counts exact and keeps file names stable, and marmarek asked for concise texts without narration; so the patch changes only the rows the facts change and keeps the page's structure.
