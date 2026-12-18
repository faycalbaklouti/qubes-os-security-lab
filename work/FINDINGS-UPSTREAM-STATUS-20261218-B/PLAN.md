# PLAN: status page refresh of 18 Dec 2026, 05:57 UTC (FINDINGS-UPSTREAM-STATUS-20261218-B)

skills loaded: qubes-description-quality and clear-human-communication about 2026-12-18T05:43Z, qubes-submission-council 06:01Z

## Problem

`advisories/UPSTREAM-STATUS.md` was last checked at 18 Dec 02:13 UTC. Since then the Xen grant-table report (EXP-U67-01) was mailed to the Xen security team alone at 05:28 UTC, so its row "not reported yet" is wrong, and QubesOS/qubes-core-admin#1042 got a revision at 03:30 UTC. The page must keep its structure, its state definitions and exact counts.

## Options for the grant-table row

1. Move it to "Medium: no reaction yet" with the wording of the other private Xen reports ("No reply yet. Private report to the Xen security team, 18 December"), keep its description, link the same proof, and drop the empty "Medium: not reported yet" sub-section.
2. The same, and add the affected range (Xen 4.17 to 4.20) to the description.
3. Keep it under "not reported yet" until the Xen team answers.

Choice: 1. The page's rule for "No reaction yet" is "Reported, and no maintainer has answered yet", which is the state of the 17 December Xen reports listed the same way. Option 3 contradicts the page's own rule. Option 2 adds a fact no sibling row carries (no Xen row states versions); the linked proof page already gives "Xen 4.20 and earlier", so the range is one click away. Empty sub-sections don't exist on the page (High and Low have none), so the heading goes.

## Options for #1042

1. One sentence on the revision and one that names where ben-grande raised the problem, after the existing sentences; the row stays "Low: no reaction yet" (no review, no maintainer comment on #1042).
2. Leave the row as it is ("No review of the fix yet" stays true).

Choice: 1. The row describes the PR's state, and the revision changes what the PR does for a default net qube change. The wording follows the #6829 row, which describes the matching change in #1044 ("an error on one qube no longer stops the loop").

## heads#2280

Our issue body now points to tlaurion's draft #2295. The row already says his draft is set to close our issue, has no review and is not merged; #2295 is unchanged since 15 Dec 16:10 UTC. No change.

## Intro

Only the check time changes. The sentence "Priority is the `[kind:priority]` tag of the report, or its planned tag when the report isn't sent yet" stays: it is a rule of the page and still true, even though no rated report is unsent now.

## Left out

- No index edits: README.md and advisories/README.md link the page without counts.
- No change to "How this was checked": it describes the page's method; this refresh re-checked the same public sources since 02:00 UTC and, like the last one, could not read the audit's private inbox.

Maintainers' preference: the tracker rule for user-facing docs keeps facts, links and counts exact and file names stable, and marmarek asked for concise texts without narration; the previous refreshes changed only the rows the facts changed (their delta rule), so this patch does the same.
