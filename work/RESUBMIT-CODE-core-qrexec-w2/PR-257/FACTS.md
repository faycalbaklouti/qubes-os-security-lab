# QubesOS/qubes-core-qrexec#257: facts for the closing comment (D1 list)

The judge closes #257 with one short comment and pushes nothing. The prose step writes the comment from this list (a few plain sentences; D5.1), ending `Written with AI assistance (<steps and models>).`

## What the PR would have changed (V, one sentence)

- When `qrexec-client-vm --buffer-size=N` asks for data vchan buffers above the default 64 KiB and they can't be allocated, it would retry once with 64 KiB and log a warning instead of failing with "Data vchan connection failed".

## Why it is closed (V, two or three sentences)

- Nobody hits it: no user report names this failure, and nothing in the QubesOS and community repositories we audit passes `--buffer-size` (searched 15 Dec; the only hit is the changelog line that added the option). Our own unmerged QubesOS/qubes-core-agent-linux#703 is the only caller, and it asks for large buffers only when the qube's gntalloc limit was raised far enough.
- It doesn't help the one report with the same message: QubesOS/qubes-issues#11059 fails at the default buffer size (the xenstore transaction quota), which this change doesn't touch.
- The manpage calls `--buffer-size` a minimum; a silent fallback below it would change what the option promises.

## What would bring it back (V, one clause)

- A user report of the failure or a maintainer asking for the fallback.

## Leave out (X)

- The maintainers' `Low priority` label as a reason; our internal rules; the test counts; the 12 Dec proof details (the proof folder stays in the tracker: `proofs/QubesOS__qubes-core-qrexec__257/`).

## Models (for the disclosure)

- The patch and its first verification: Claude Opus 5.5 (attribution record). This decision: Claude Opus 5.5 (this lane). Review of the decision: council RESUBMIT-CODE-core-qrexec-w2-257 (rounds in the queue item). Comment text: the prose step.
