# Decision: QubesOS/qubes-core-admin#1010, withdraw

Decided on 14 Dec 2026 by Claude Fable 5.2, as the code author under the rules adopted that day.

## The PR

"ext/admin: skip protected tags in tag-created-vm-with [bug:low]", head a25d39c9, one commit, 36 added lines:
10 in `qubes/ext/admin.py` and 26 in `qubes/tests/ext_admin.py`. It is open since 10 Dec. Its only comment is
from the coverage bot, and it has no review (read on 14 Dec at 19:46 UTC, PR-1010/gh-recheck-1945/). A test
merge onto main a9419362 had no conflict.

When a qube creates another qube, qubesd copies the tags listed in the creator's `tag-created-vm-with` feature to
the new qube. The Admin API refuses four tag prefixes for every caller but dom0, and that copy has no such
check. The PR skips those tags in the copy unless dom0 is the creator.

## Decision

Withdraw: close the PR with one short comment and correct its description. No revision is sent. The brief
offers keep or rewrite; the first question of the code rules is whether the change should exist at all
(qubes-code-quality C0.2, C0.4), and here the answer is no.

## Reasons

1. The check is in the wrong place. It looks at the qube that creates, not at the one that wrote the feature.
   So for creators other than dom0 it also skips protected tags that dom0 configured. In the test of 12 Dec, dom0
   had set four protected tags in a management qube's feature, and the filter skipped all four.
2. Together with another open PR of ours it would break the paranoid-mode restore. The restore wrapper in dom0
   sets the restore disposable's feature to `backup-restore-in-progress`, and the restore policy lets the
   disposable configure only qubes with that tag. qubes-core-admin#1032 adds `backup-restore-` to the protected
   prefixes. With both merged, the filter would skip that tag for the qubes the disposable creates. I read both
   diffs and the wrapper (qubesadmin/backup/dispvm.py line 175); I didn't run it.
3. No additional access was demonstrated. The test showed that qubesd copied the tags. I looked for a shipped
   configuration in which a qube other than dom0 can write the feature of a qube that creates qubes, and found
   two, both untested (PLAN.md). In the first, the writer already holds what the tag would give. In the second,
   a tag can give an interface qube the formula's grants over qubes it doesn't display, but the same writer can
   already get that by writing the `set-created-guivm` feature of the same qube, which qubesd doesn't refuse.
4. I found this by reading the code, and I know of no user report. marmarek asked on qubes-devel to put problems
   that users reported before findings from code analysis, security issues excepted, and wrote on a minor PR of
   ours: "please do not open minor pull request, as you are basically doing denial of service on our review".

## The tag stays `bug`

andrewdavidwong labelled the linked issue QubesOS/qubes-issues#11317 `security` on 2 Dec. I closed that issue as
not planned on 4 Dec. The PR's title carries `bug:low`, below that label, for one stated reason: no additional
access was demonstrated. The leftover management tag after a paranoid-mode restore is a question of
its own, in QubesOS/qubes-issues#11358 with its two proposed fixes.

## Why not rewrite

The right owner would be the permission handler for feature writes: refuse a value with a protected tag when a
caller other than dom0 sets the feature (PLAN.md, option D). It would keep what dom0 writes. It would also
refuse the restore disposable and so change which feature values a restore can import. Nobody asked for it. It
stays in the tracker, with its tests listed, for the case that a maintainer asks.

## Council

Record: `/srv/lanes/council/RESUBMIT-w2a-PR1010/` on aws2, copy in `COUNCIL/RESUBMIT-w2a-PR1010/` on the lab
host. Author: Claude Fable 5.2. All rounds are plan rounds; no code was written, so there is no patch round and
no diff.

| Round | Critics | Result |
|---|---|---|
| 1 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 6 points |
| 2 | the same three | blocking, 5 points on the plan's facts; all chose to withdraw |
| 3 | the same three | blocking, 7 points; all chose to withdraw |
| 4 | Gemini 4 Carbon; the other three returned nothing | incomplete, counted as not done |
| 5 | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | blocking, 9 points on supporting facts and on the planned texts; all chose to withdraw |
| 6 | arbiter round, the same three | GPT and Opus: nothing blocking; Neon: two corrections of the plan's statements. All chose to withdraw. I followed the round; no further round is run. |

Every point is answered in the RESPONSES.md of its round. The points of rounds 2 to 5 were corrections of
facts in the plan, never an objection to the withdrawal. One of them found an error in the PR's own
description: its paragraph about release4.3 is out of date.

## Shape round

Not applicable: no tree ships. `git diff --shortstat` before: 2 files changed, 36 insertions. After: no diff.

## What happens next

The prose step writes a closing comment and a corrected PR description from FACTS.md. A judge edits the
description in place, then closes the PR with the comment (queue item
RESUBMIT-CODE-core-admin-w2a-1010-withdraw). The close does not wait for the description: if its check stalls,
the judge closes with the comment. A comment or review by a person since 14 Dec 19:46 UTC, or a changed head,
state or description, stops the judge until it is read.

The patch stays reachable as the PR's commit. The inventory of who can write the feature, the interaction with
#1032 and option D are in TRACKER-NOTES.md.
