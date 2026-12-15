# Template notes: reply comment with a revision

`resubmit_apply.py` now posts one short reply comment with a revision when the queue item names one. Two new keys:

| key | in | meaning |
|---|---|---|
| `reply_file` | queue item (`items/<id>.json`) | absolute path on the lab host of `reply.txt`, the comment to post after the push and body PATCH |
| `reply_sha256` | verdict (`verdicts/<id>.json`) | sha256 of the exact bytes of `reply_file` that the pre-judge approved |

Both are optional, but they come together: the executor refuses an item that has one without the other, or whose
reply file's sha256 differs from the verdict's. It also holds the item if the reply fails `style-check --kind reply`,
if on QubesOS/* the reply's last line doesn't start `Written with AI assistance`, or if we already posted a comment
with exactly that body on the PR.

## Sentences for the RESUBMIT code template

Add these sentences to the rework lane's brief, after the part about the PR body:

> If a maintainer asked for this change in a review or comment, write the short reply that goes with the revision
> as `reply.txt` in your lane dir and set `"reply_file"` in the queue item to its absolute path. The reply is one
> comment: a few plain sentences that say what changed in answer to their request (and, if you didn't do something
> they asked, why), with no repeat of the PR body. On QubesOS/* its last line starts `Written with AI assistance`
> and names the models for each step, for example `Written with AI assistance (patch by Claude Fable 5.2, text by
> Claude Fable 5.2).` Run `style-check --kind reply --repo <owner/name> reply.txt` and fix every FAIL. Leave
> `"reply_file"` out when nobody asked for the change.

## Sentences for the pre-judge template

Add these sentences to the pre-judge brief, after the part about judging the body:

> If the item has `"reply_file"`, judge the reply text with the same checks as a body: run `style-check --kind
> reply --repo <owner/name> <reply_file>` (no FAIL allowed), check that it answers what the maintainer asked
> without repeating the body, and on QubesOS/* that its last line starts `Written with AI assistance`. If you
> approve it, put `"reply_sha256"` in the verdict: the sha256 of the exact bytes of the reply file you read. If the
> item has no `"reply_file"`, leave `"reply_sha256"` out; the executor refuses a verdict that has one without the
> other.
