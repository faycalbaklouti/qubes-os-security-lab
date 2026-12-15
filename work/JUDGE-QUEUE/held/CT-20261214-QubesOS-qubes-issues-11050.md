# CT-20261214-QubesOS-qubes-issues-11050: held (not processed in this run; left unclaimed on purpose)

Judge: JQ-COMMENTS-20261214 (I didn't write the planned text), 14 Dec 2026 04:41-04:42Z. Matrix inbox checked: no invisiblethingslab.com message after 2026-12-13T00:25Z.

Why: the item is a followup-brief with not_before 2026-12-16T00:00:00Z. The judge task says not to execute follow-up briefs, and the queue README says to skip items whose not_before is in the future. I didn't claim it, so the judge after 16 Dec 00:00Z can still claim it with mkdir and handle it as the manifest says. That judge replaces this file with its own done/ or held/ record.

What would unblock it:
1. The orchestrator decides on lane T11050-UNLOCK (brief: COMMENTS-20261214/planned/11050-test-brief.md). If it runs, it queues T11050-UNLOCK-reply, which supersedes this item.
2. From 16 Dec 00:00Z a judge claims this item. If T11050-UNLOCK-reply exists, it marks the item done without posting. If there's no T11050-UNLOCK lane dir, or its STATUS says the unlock problem couldn't be reproduced, it posts planned/11050-fallback-reply.md as the one reply, after re-reading the thread. The skeleton file is never posted.

Live state at 04:3xZ: 2 comments, the last two by faycalbaklouti 2026-12-13T15:34:09Z, marmarek 2026-12-13T15:52:57Z.
