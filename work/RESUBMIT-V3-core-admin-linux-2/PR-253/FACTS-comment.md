# FACTS: closing comment on QubesOS/qubes-core-admin-linux#253

One top-level comment, posted right before the PR is closed without merging. Written from this list only. Two or three sentences; no headings, lists or folds; no offer or condition ("let me know", "happy to"), no apology formula, no history of the PR, no numbers.

| # | Fact | Place |
|---|---|---|
| 1 | Decision: I'm closing this pull request without merging it. | first sentence |
| 2 | Reason: raising dom0's grant limit won't stop unanswered clock requests from piling up; it would only move the point where they fill the pool. | one sentence |
| 3 | The cause, dom0's calls to the clock qube waiting without a bound, has a proposed lock and timeout in QubesOS/qubes-core-admin#1016 (open, not merged; give no number of seconds). | one sentence, with the reference written exactly as QubesOS/qubes-core-admin#1016 |
| 4 | I found no user report of dom0 running out of grant pages in normal use. | optional, one clause |
| 5 | The disclosure line is added after the writer: do not write one. | leave out |

Leave out: the page arithmetic, the three places the PR sets the limit, the tests, the design defects found in review, the search details, QubesOS/qubes-issues#11373 (it stays open and is linked in the PR's sidebar), our process and tools.
