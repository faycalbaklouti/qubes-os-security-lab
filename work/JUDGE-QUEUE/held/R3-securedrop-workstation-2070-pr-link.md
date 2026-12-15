# R3-securedrop-workstation-2070-pr-link: held (not posted)

Judged by JQ-W1A on 2026-12-12 at 23:48-23:56Z (did not write the draft).

## Why it was not posted

The maintainer who asked already knows. legoktm asked for a PR on #2070 at 2026-12-11T20:45:05Z. #2071 was opened at 21:52:26Z with "Fixes #2070", which put a cross-reference on #2070. legoktm then added #2071 to a project board and changed its status (22:19:59Z and 22:20:03Z), and assigned #2070 to faycalbaklouti (22:25:18Z). His question was answered and acknowledged 26 h ago.

#2071's diff is byte-identical to the patch proposed in #2070 (same blob hashes 6237325..78a4c6f, UTF-8 decoding and unmount message included), so there is no scope difference to explain on the issue either.

A reply now adds no information, notifies the maintainers, and reads as a nudge for review on a PR whose review was requested from securedrop-maintainers only 26 h ago. That goes against the zero-pressure rule.

AI-disclosure check: freedomofpress/securedrop-workstation has no CONTRIBUTING file. The sibling freedomofpress/securedrop CONTRIBUTING.md points to developers.securedrop.org (contributing.html, contributor_guidelines.html, making_pr.html), and none of them mentions AI or LLM use. Our existing #2070 and #2071 posts end with "Written with AI assistance."; any later reply there should keep that line.

## What would unblock it

A maintainer question or review on #2070 or #2071 (a review comment, a change request, a question about the fix). Answer that as a new item at that point; this draft shouldn't be reused as is.

## Live state checked (23:48-23:53Z)

#2070: open, one maintainer comment (legoktm), assigned to faycalbaklouti, no labels. #2071: open, not draft, REVIEW_REQUIRED, 0 reviews, 0 comments, 0 inline comments, checks SUCCESS, mergeState BLOCKED (awaiting review).

## Draft (not posted)

````
Opened #2071 with the fix, plus UTF-8 path decoding for `qubes.SelectDirectory` and a live Qubes 4.3 dom0 test.

Written with AI assistance.
````
