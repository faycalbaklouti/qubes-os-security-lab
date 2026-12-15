# QubesOS/qubes-core-qrexec#261: facts for the PR text (D1 list)

Written from the final diff (`c84f5ab`, tree `9ad9ab15`) and the runs, by the lane RESUBMIT-CODE-core-qrexec-w2 on Claude Opus 5.5. Placement: V visible, F fold, P proof folder only, X leave out. The body now on the PR describes the old head and is replaced, not edited.

Title: the commit subject plus the tag, `Read and write long service requests in parts [bug:low]` (replaces `daemon, agent: chunk control-vchan payloads over 4 KiB [bug:low]`). Availability only; no security claim.

## Symptom, who, when (V)

- A qube that calls a service with an argument longer than about 4 KiB loses qrexec until it restarts: its own `qrexec-daemon` in dom0 exits. Seen live on stock 4.3.15 (12 Dec and LIVE-261-STOCK below). A long command line sent from dom0 with `qrexec-client` does the same to the target qube.
- Who: anyone whose qubes call services with long arguments. Arguments up to 65000 bytes are meant to work: Marek raised the limit of `policy.RegisterArgument` from 64 to 65000 in `662cbf0` ("The argument can be a lot longer nowadays").

## Cause (V, one sentence)

- The control vchan rings are 4096 bytes, and a single `libvchan_recv()` or `libvchan_send()` must fit in the ring. Since `dbc3ac84` the agent sends a long request in parts, but the daemon still reads it in one call, and the daemon and agent move a long command line in one call too.

## The change (V)

- `read_vchan_all()`/`write_vchan_all()`, which `dbc3ac84` already uses, at the five calls that move a variable-length control message: the daemon's reads of the `MSG_TRIGGER_SERVICE3`/`4` parameters, the daemon's two sends of the command line it forwards (explicit user and `DEFAULT:`), and the agent's read of that command line.
- Headers, the 8-byte `params` and the default user name stay on single calls: they always fit (F or X).

## Mixed versions (V: this changes the merge decision; keep it visible and short)

- A qube's agent comes from its template and the daemon from dom0, and they are updated separately. With only dom0 updated, a long call no longer kills the caller's daemon; it reaches the target, whose old agent still reads the command line in one piece and fails. LIVE-261-MIXED (to be filled: what the target's agent and daemon did in cases 4 and 5). Calls whose control messages fit in 4 KiB behave as before in every combination.
- The daemon can't tell an old agent from a new one (both announce protocol 4), so avoiding this needs a protocol change. Question for the maintainers, asked directly (V): "How should the daemon handle long requests to agents that still read the whole message at once?"

## Verification (V: one or two sentences; F: one fold per run; P: the proof folder)

- Unit (F): one test per converted call, four in `TestDaemon` and `test_large_exec_cmdline` in `TestAgentExecQubesRpc`, each with a 12,000-byte payload over the socket backend. Run one at a time with a 30 s cap: each blocks on `main` and with the change reverted, each passes with it. Suite: 408 passed, 1 deselected (the test that races on `main` under load, named in #256's tracker note); ASan/UBSan socket tests: 129 passed; black, vim and fuzz tests pass; pylint as on `main`.
- Live: LIVE-261 (to be filled from `e2e/results/run-dom0.log`, on Qubes OS 4.3.2 with the dom0 and qube RPMs built from `v4.3.15` plus the commit: case 1 stock both sides; case 1b stock daemon with the new agent; case 2 new on both sides with a 4,500-byte argument; case 3 `qrexec-client` with a 5,000-byte command line for an explicit user and `DEFAULT:`; cases 4 and 5 the mixed version above; short calls in every combination).
- Proof: PROOF_URL.

## Limits (V at most one; the rest F)

- If dom0 sends a command line over 4 KiB to a qube at the moment that qube's agent sends it a request over 4 KiB, both write loops wait for each other. Avoiding that needs non-blocking queues in both loops (F).
- The live run was on a nested lab, not bare metal (F; the claim is functional, not timing).

## References

- Commit to replace: `2e2737bf` (patch first written by Gemini 4 Carbon, which the rules no longer allow for submitted code; it also changed `txrx-vchan.c`, a type and whitespace, which the revision drops).
- Diff against `main`: posted head `5 files changed, 75 insertions(+), 16 deletions(-)`, revision `4 files changed, 66 insertions(+), 7 deletions(-)`.
- `dbc3ac84` "fix(agent): forward large trigger requests incrementally" (outside contributor, merged, in 4.3.15).
- `Fixes QubesOS/qubes-issues#11377` last. The issue body still says "Not a Qubes OS run"; the live runs on 12 Dec and 15 Dec make that line wrong (for the judge: a one-line issue edit by the prose step, or leave the issue as a pointer to the PR).

## Models (for the `Models used:` line)

- Finding: not recorded separately (attribution record).
- Verification: Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon (first runs and advisory); this revision's unit arms and live run: Claude Opus 5.5 (this lane).
- Patch (this revision): Claude Opus 5.5 (this lane; Fable 5.2 access constrained, 15 Dec rule). The replaced patch was Gemini 4 Carbon's.
- Review: council RESUBMIT-CODE-core-qrexec-w2-261 (round 1: GPT 6.3 Astra, Gemini 4 Neon; later rounds in the queue item).
- Text: the prose step.
