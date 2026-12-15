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


## Edited in place (judge JQ-11352-EDIT, 2026-12-14)

- Edited through the API at 2026-12-14T11:39:46Z (GitHub `updated_at`; the ACTIONS.md line says 11:37 UTC, the workstation clock), as the user decided ("Edit in place"). Fetched back: body identical to the new text below. Nothing new was posted: the thread still has 10 comments, 6 of them ours, the same set as before.
- Hold check right before the edit (API): no comment created or edited after 10:31:40 UTC, no comment quoting ours, our comment unchanged since posting, issue open and not locked. The only later timeline events were GitHub's automatic "mentioned" and "subscribed" for ryrona2 at 10:31:42 UTC, caused by our own @-mention.

### Why

The user caught three defects in the posted text:

1. Its run counts (10 shutdown runs, 2 normal starts, 6 forced failed starts) came from the lane log `EXP-U27-ver/logs/startup-shutdown-counts.txt`, while its link went to the README of a fix we never submitted, whose tables show other runs.
2. "everything passes" reads like tests passing; it meant that every packet the client's rules forbid got through.
3. The link sent readers to the unsubmitted fix, which this thread doesn't need.

### Counts page (new; the comment's only link)

https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fbb956ee0e376111928daf8846df87b2138a1038/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/startup-shutdown-counts.md

Published with gate_push.py under .tracker.lock: one new file, tracker commit fbb956ee0e376111928daf8846df87b2138a1038, index checks and both secret scans passed, checkout clean afterwards. No public file showed the 10 / 2 / 6 split before: `logs/shutdown-and-boot-phases.txt` at c890846c gives "0 in 22 runs" over all file sets, and `all-runs.md` has the per-run rows without the split. The page's tables were generated from those two published files and cross-checked against the lane log (all 8 start windows and all 10 shutdown rows match). It shows the summary table (shutdown 10 runs, normal start 2, failing on every start 6), the per-run rows, how the failure was injected (`import qubesdb` made to fail by a `sitecustomize.py`), the window edge in `f2-reverted-always` (.77: 425 + 8, .78: 424 + 9 across the window and the next phase), the unit ordering at v4.3.48 (e1cf5585, identical on `main` 573c5c05) and the start-order log. Logged out: HTTP 200, the rendered summary cells 10, 2 and 6 present, raw bytes identical to the published file.

### Old text (as posted 10:31 UTC)

~~~~markdown
@ryrona2, following up on start-up and shutdown: we kept a client qube sending while its firewall qube was shut down and started again. With the released packages, nothing its rules forbid got through during shutdown (10 runs) or a normal start (2 runs). The exception is a failed start: `qubes-network.service` is only ordered after `qubes-firewall.service`, so forwarding comes up anyway and everything passes (6 runs with a forced failure). That's the corner case where failing closed matters, and it's tracked in #2248; no qube behind the firewall qube can cause the failure. Runs and captures: [proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c890846c360b84232450759091c5d70cbf8b5130/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/README.md)

Written with AI assistance.
~~~~

### New text (as edited 11:39 UTC)

~~~~markdown
@ryrona2, with a client qube sending, nothing forbidden got through while its firewall qube shut down (10 runs) or started normally (2 runs). When we made `qubes-firewall.service` fail at start (broken Python import, 6 runs), every forbidden packet got through: `qubes-network.service` is ordered after it but doesn't require it. That's the fail-closed request #2248; no connected qube can cause that failure. [Per-run counts](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fbb956ee0e376111928daf8846df87b2138a1038/proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall/startup-shutdown-counts.md)

Written with AI assistance.
~~~~

### Checks on the new text

- 80 visible words by the description skill's counter, link path segments included (71 without the link; the old text had 113 by the same counter); 656 characters (old 819).
- Every number in it (10, 2, 6, #2248) is on the linked page, and so are its other claims: every forbidden packet got through in the failing starts, the broken Python import (`import qubesdb`), the ordering without a requirement, and that no connected qube can cause the failure.
- One link, no link to the unsubmitted fix, addressed to ryrona2 only (emanruse is not addressed), "Written with AI assistance." last; no em dashes, bold or internal names.
