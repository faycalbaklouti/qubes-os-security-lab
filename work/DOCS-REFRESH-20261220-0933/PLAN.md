# DOCS-REFRESH-20261220-0933: plan

## Problem

Two things changed after the last refresh (20 December 2026, 03:31 UTC) that make tracker pages incomplete. At 06:29 to 06:32 UTC Zrubi force-pushed a reworked QubesOS/qubes-core-admin#1013 (head `2a475361`, an extension on the existing `domain-create-on-disk` event) and wrote that our paranoid-restore point is "Not addressed in this update". At 08:24 UTC Kicksecure merged into sdwdate `master` its own fix for the `url_to_unixtime` bug of advisory 34 (`stream=True, allow_redirects=False`), which no tag carries yet.

## Options

A. Edit only the status pages: advisory 67, the upstream-status row, advisory 34, and the frontiers "Where they were sent" table. The #1013 defects record and the summary rows stay as they are.

B. A, plus the #1013 defects record: its first paragraph gets the rework, and its "announced move" bullet gets the 20 December state. That record is the only page for those nine problems, and it still says the move was "announced".

C. B, plus the summary rows: README rank rows 67 and Whonix, and folder 02 rows 67 and 34.

D. B, plus a re-test claim, for example "the rework still has the flaw". The author's comment supports the claim, but we ran nothing on `2a475361`.

## Trade-offs

- A leaves one page that a reader can take for the current pull request. It names the head, but it ends on a forward-looking "announced" line that is now history.
- C repeats each fact in up to four places. The README and folder rows mention an upstream fix only once a release has it (the `anon-gw-anonymizer-config` `3:22.1-1` note on the same rows), and sdwdate has no release with its fix. Rows 67 carry no pull-request state. So C adds churn and doesn't follow the rows' own convention.
- D claims more than we showed (evidence tiers): we have the author's words, not a run.

## Choice: B

- Advisory 67, status table. "Shown": the tested commit `b4f3f4ce`. "Not shown": the reworked code of 20 December. "Fix": the rework leaves the point open, in the author's words. "## Fix" section: one short paragraph with the rework, two quotes of the author and "This audit hasn't tested the reworked code."
- Upstream-status page: one sentence on the #1013 row, and the GitHub check time "and on 20 December at 09:53 UTC" in the opening. The row's state ("maintainer reaction, no fix") and the counts don't change.
- #1013 defects record: one sentence in the opening (the rework, not re-tested), and the 20 December state on the "announced move" bullet, as the author describes it.
- Advisory 34: status date 18 to 20 December, the onion-grater check date 17 to 20 December (snapshot of 08:41 UTC: no comment or review from anyone else), and the sdwdate fix in the Upstream row and the "## Upstream" section, with a commit permalink. Kept: "The other findings are not reported", which is still true, because upstream fixed sdwdate on its own.
- Frontiers patch index: split "sdwdate, qubes-whonix" into two rows and give the sdwdate row the upstream fix. One sentence in the opening next to "The Heads fix is merged upstream."
- Not changed: README, the folder 02 index, the paranoid-restore proof README (its first paragraph already names `b4f3f4ce`, and advisory 67 carries the status), and the dated pages `docs/audits/exp-u41-2026-12-14.md` and `docs/coverage-status-2026-12-18.md`.

Evidence for the readers' preference: the workspace rules (section 4) ask for the current state first, with no claims beyond what was shown. The refresh of 19 December 21:28 UTC set the precedent: status rows and dated "State on" lines get updated, dated audit records don't.
