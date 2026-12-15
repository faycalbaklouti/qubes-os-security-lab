# EXP-U27-11352-link: held pending the user's decision on submissions

Status: **held**. The orchestrator's hold (received 14 Dec about 10:15 UTC; the user is deciding whether to stop
submissions) stops all posting. Nothing was posted. If the user says to continue, a later judge can post the text below
unchanged after the checks at the end.

Judge: JQ-EXP-U27-ver, senpi child st_01a27402 (anthropic/claude-opus-5-5), 2026-12-14T10:21Z. I did not write the planned text.

## Final text (one comment on QubesOS/qubes-issues#11352)

Visible words: **96**, no fold (visible = text above the first <details> (the whole text when there is no fold); link URLs and table rules removed; tokens that contain a letter or digit; the disclosure line counts).
File: `/srv/qubes-lab/runs/completion-20261212/JQ-EXP-U27-ver/st_01a27402/final/11352-comment.md`, sha256 `1903d90eeb600688cf8240866b257bc7cc4a429a11fb4fbe67e9c7c62201088e`.

~~~~markdown
@ryrona2, following up on start-up and shutdown: we kept a client qube sending while its firewall qube was shut down and started again. With the released packages, nothing its rules forbid got through during shutdown (10 runs) or a normal start (2 runs). The exception is a failed start: `qubes-network.service` is only ordered after `qubes-firewall.service`, so forwarding comes up anyway and everything passes (6 runs). That's the corner case where failing closed matters, and it's tracked in #2248; no qube behind the firewall qube can cause the failure. Runs and captures: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c890846c360b84232450759091c5d70cbf8b5130/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md)

Written with AI assistance.
~~~~

## Judgement

- Live thread, re-read at 10:1x UTC: 9 comments. Last activity is emanruse at 07:30 UTC, and no maintainer has
  commented. The follow-up we promised ryrona2 in comment 7688371138 (05:13 UTC) has not been posted, so posting it is not
  a duplicate.
- Changes from the verifier's draft (about 140 words). I cut it to 96 words and address only ryrona2: no reply to
  emanruse, no apology, no argument, no restating of the thread. It still says exactly what was measured (a client
  sending while its firewall qube was shut down and started again), so it doesn't widen the claim to the untested case of
  a client that starts behind a firewall qube that is already running. It ties the result to ryrona2's own point that
  failing closed matters, and to #2248. I dropped "a 13-line fix", because that PR is held and naming it invites a
  question we can't answer yet.
- Facts checked:
  - Counts, against the verifier's `logs/startup-shutdown-counts.txt` (shipped files): 10 shutdowns with 0 forbidden
    packets, 2 normal starts with 0 forbidden, and 6 failed starts in which every forbidden kind passed.
  - Unit ordering, against qubes-core-agent-linux `main`: `qubes-firewall.service` has `Before=qubes-network.service`
    and no `Requires=`, and `qubes-network.service` has no dependency on it.
  - The proof README at c890846c exists and describes the method ("the client is sending; the firewall qube is shut
    down and started again").
- Kind and priority: none. This is a reply we owe, not a new submission.

## Before posting (later judge)

1. Re-read #11352. If a maintainer asked us to stop commenting there, or the link is already posted, don't post.
2. If the PR of item EXP-U27-ver-forwarding-waits-for-firewall-pr is open by then, replace the proof link with that PR's
   link (the PR links the proof), so one comment is enough. Otherwise post unchanged.
3. Post once, check through the API that the last line is "Written with AI assistance.", and log it with `log_action.sh`.

## Queue bookkeeping

I claimed this item at 10:08 UTC (mkdir). Someone else removed that claim dir before 10:20 UTC, and a second judge
session on this lane re-claimed the item at 10:20:40 UTC. I did not touch its claim or its files.
