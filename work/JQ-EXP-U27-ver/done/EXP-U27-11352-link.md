# EXP-U27-11352-link: posted (judge JQ-EXP-U27-ver, senpi child st_01a2740c, 2026-12-14)

- Comment: https://github.com/QubesOS/qubes-issues/issues/11352#issuecomment-7695607994 (id 7695607994, created 2026-12-14T10:31:40Z, author faycalbaklouti).
- Verified through the API right after posting: body identical to the text below, last line "Written with AI assistance.", 100 visible words, no fold.
- Thread just before posting (API, 10:31 UTC): open, not locked, 9 comments, the last one emanruse's at 07:30:19 UTC, no maintainer comment, no comment of ours after 7688371138 (05:13 UTC), which promised this link. Nobody asked us to stop commenting there.
- Logged in ACTIONS.md (its line says 10:29 UTC, the workstation clock; GitHub's time above is the right one).
- Released for posting by the orchestrator's update of about 10:30 UTC (the user's decision of about 10:15 UTC, "stop non security only": replies we owe continue).

## Final text (as posted)

~~~~markdown
@ryrona2, following up on start-up and shutdown: we kept a client qube sending while its firewall qube was shut down and started again. With the released packages, nothing its rules forbid got through during shutdown (10 runs) or a normal start (2 runs). The exception is a failed start: `qubes-network.service` is only ordered after `qubes-firewall.service`, so forwarding comes up anyway and everything passes (6 runs with a forced failure). That's the corner case where failing closed matters, and it's tracked in #2248; no qube behind the firewall qube can cause the failure. Runs and captures: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c890846c360b84232450759091c5d70cbf8b5130/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md)

Written with AI assistance.
~~~~

## Change from the earlier judge's held text

The held text (`st_01a27402/final/11352-comment.md`, 96 words) got one clarity fix: "(6 runs)" became "(6 runs with a forced failure)". The six failed starts were injected on purpose (a `sitecustomize.py` that makes `import qubesdb` fail in the firewall qube, README "What is tested"). Without those words a reader could take them for failures that happened on their own, which would overstate how often the start fails. Nothing else changed.

## Facts re-checked before posting

- Released files (qubes-core-agent-networking 4.3.48-1): 10 runs shut the firewall qube down under a sending client with 0 forbidden packets; 2 normal starts with 0 forbidden; 6 forced failed starts in which every forbidden packet passed. Sources: the verifier's `logs/startup-shutdown-counts.txt` and, in the published proof at c890846c, `logs/shutdown-and-boot-phases.txt` (0 forbidden during shutdown in all 22 runs) and the README tables ("fails on every start", "No failure injected").
- `qubes-network.service` is only ordered after `qubes-firewall.service` (no `Requires=`): checked by the earlier judge on qubes-core-agent-linux `main`.
- The proof link answers HTTP 200 without login.
- The text says what was measured (a client sending while its firewall qube was shut down and started again), so it doesn't claim the untested case of a client that starts behind an already running firewall qube.

## Kind and priority

None: a reply we owed, not a new submission.

## Duplicate decision

Not a duplicate: our link had not been posted (API re-read twice, the second time seconds before the POST; ACTIONS.md had no #11352 entry after 05:13 UTC). The comment addresses only ryrona2, as the brief asks: no reply to emanruse, no apology, no restating of the thread.

## History

Held at 10:25 UTC by judge st_01a27402 under the orchestrator's earlier hold; that record is kept unchanged at `JQ-EXP-U27-ver/st_01a27402/held-EXP-U27-11352-link.md`. The identical copy in `JUDGE-QUEUE/held/` was replaced by this file in `JUDGE-QUEUE/done/`.
