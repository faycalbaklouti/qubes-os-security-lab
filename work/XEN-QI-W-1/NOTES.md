# NOTES: XEN-QI-W-1 (issue-edit of QubesOS/qubes-issues#11325)

WORKING: XEN-QI-W-1 - setup
skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-21T07:56:34Z
(no repository code is edited in this lane, so no references/repos guide applies; templates.md of the description skill was read for the issue headings)

Host check: aws2 hostname qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host <cloud-host>, boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88.
Lane model: anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5; family.note: Fable unavailable at start, writer gate chose Opus 5.5).

Facts: FACTS.md is FACTS-1.final.md of XEN-QI-PRIO-20261221, unchanged (sha256 719ae9e75d1b39d2c7c346bd5d5b349d6f3cb2bbfa7e52db6df84aa0e40c647c, cmp identical).
Read only the fact sheet, the skills, the queue README and tool usage; no proof pages, logs, sources, advisories or other issues.

Duplicate check (2026-12-21T07:56:34Z): no item in JUDGE-QUEUE items, claimed, done, held, parked, prejudge or held-released targets QubesOS/qubes-issues#11325; the items that mention 11325 are mails (XEN-11325-followup-mail, XEN-11325-RFC, EXP-U19-ver-01-ioreq-alloc-pages-rfc) or another issue (EXP-U70-F01, a new issue). docs/submissions.md line 248 lists #11325 as our own issue (sec:high). This item edits that issue in place, so it is not a duplicate.

Current title (GITHUB-SNAPSHOT INDEX.json, taken 2026-12-21T07:41:04Z): "xen-hypervisor: ioreq legacy GFN P2M re-insertion after XENMEM_decrease_reservation leaves freed host page mapped R/W [sec:high]". Its tag is [sec:high], the same as the brief's tag, so no tag note is needed.

Title conflict, for the judge: the brief says "The title is the issue's current title, unchanged", but also "Keep the judge's title unless the council cuts a word. It has no component prefix and ends with the tag", and the fact sheet's [corrected] Decision and Title lines say to edit the title in place and replace the current one, which carries the xen-hypervisor: prefix. The current title has a component prefix, so it can't be the title the brief describes. I used the judge's corrected title and put it in the item's "title" key. To keep the current title instead, drop "title" from the item and the verdict.

Related line: fact sheet item 5 says to add "Related: #<new number>" if item 2 is filed first. At 2026-12-21T07:56:34Z no XEN-QI item is queued, held or done and lane XEN-QI-W-2 is still running, so body.md has no Related line. If item 2 is posted first, the judge adds the one line under Additional information, and that edit needs its own review.
