# PLAN: XEN-QI-1-edit, hold fix 2 (issue-edit of QubesOS/qubes-issues#11325)


## Hold fix 2 (21 Dec, after the pre-judge hold of 11:51 UTC)

The judge held the edit because two events of 21 Dec postdate the body: our follow-up to security@xenproject.org went out at 08:52 UTC, and the XEN-QI item 2 issue was filed as #11435. The orchestrator checked the mailbox at 11:59 UTC and found no reply to the 2 Dec report or the 10 Dec and 21 Dec follow-ups (ORCHESTRATOR-DECISIONS.md). That record stands in for the fact sheet's report-status line, which said the follow-up was only queued.

What the reader must learn: the report history as it stands now (reported on 2 Dec, follow-ups on 10 and 21 Dec, no reply as of 21 Dec), and that #11435 tracks a related second ioreq path that this patch doesn't fix.

Changes, and nothing else in the body:
1. The report-history paragraph in Additional information becomes: "The bug was reported to security@xenproject.org on 2 Dec, with a boot-tested patch in a follow-up on 10 Dec and another follow-up on 21 Dec. It was also posted on xen-devel on 11 Dec (msg00877). As of 21 Dec, neither the security team nor xen-devel has replied."
2. One new line at the end of Additional information, after the workaround line and before the disclosure: "Related: #11435, a second ioreq path that the patch above doesn't fix." (fact sheet item 5, and the decision's words "a second ioreq path that this report's fix doesn't cover").

Options:
- A (chosen): change only those two places, as the judge and the orchestrator decided.
- B: also name the content of the 21 Dec follow-up. Rejected: the fact sheet and the decision don't give it, and the decision says to mention no other thread.
- C: put the Related line in the Brief summary. Rejected: the decision places it under Additional information, and the summary is about this bug's grounds.

What the text leaves out: any other mail thread, private reply or detail of #11435 beyond the one clause.

Council: round 3 (kind plan) on this section, then round 4 (kind issue) on the changed body with the live body as context. Round 4 is past the cap of 3 and runs under the orchestrator's written grant of 11:59 UTC ("one council round on the changed sentences is granted past the round cap"), recorded as GRANT-ROUND-4 in the council folder.
