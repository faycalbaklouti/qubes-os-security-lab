# QubesOS/qubes-core-qrexec#257: decision

Decision: **withdraw** (close the PR with one short comment, push nothing). Decided on 15 Dec 2026 by the lane RESUBMIT-CODE-core-qrexec-w2, running on Claude Opus 5.5 (the writer the 15 Dec rule names while Fable 5.2 access is constrained), subject to the council plan round.

## State of the PR when read (snapshot taken 15 Dec 11:00Z, identical to the 14 Dec copy)

- Open, not a draft. Title `qrexec-client-vm: retry with default buffers if allocation fails [bug:low]`. Label `Low priority`, set by a maintainer. One commit, `3f4e0451f6a05d207c8521e2e2ef2f38ed485b8c`, on `662cbf08`, one CI-only commit behind `main`.
- No review, no comment by a person; only Codecov. No linked issue.
- The commit carries `Co-authored-by: sisyphus-dev-ai`, which the 14 Dec rules forbid.

## What it changes

When `qrexec-client-vm --buffer-size=N` asks for vchan buffers larger than the default 64 KiB and they can't be allocated, it retries once with 64 KiB and logs a warning instead of failing with "Data vchan connection failed". +10 lines in `agent/qrexec-agent-data.c`, a usage line, three lines of manpage, three tests (+53 -2).

## Why withdraw

1. Nobody hits it. No user report names this failure. In the 205 audited QubesOS and community repositories, nothing calls `qrexec-client-vm --buffer-size` (search of `/srv/qubes-lab/repos` on 15 Dec; the only hit is the changelog line that added the option). The one caller is our own unmerged QubesOS/qubes-core-agent-linux#703, and it uses the 1 MiB buffers only when the qube's gntalloc limit was raised to 16384 pages or more. At that limit about 31 such calls fit at once, so it never reaches the failure this PR handles.
2. It doesn't help the user report that has the same error text. QubesOS/qubes-issues#11059 (alex-schose) fails with "Data vchan connection failed" at the default buffer size, because the xenstored transaction quota runs out. This PR retries only when the requested size is larger than the default, so it changes nothing there.
3. It changes what the option promises. The manpage calls `--buffer-size` a minimum; the PR makes it silently fall back below that minimum. A caller that asked for large rings for throughput gets slow rings without knowing it, except for a log line on stderr.
4. The maintainers already put it at the end of the queue (`Low priority`), and they have asked not to be sent minor changes users won't notice (code skill C0.4: qubes-vmm-xen#230; "This looks like excessive micro-optimization" on qubes-core-admin#999). The sibling lane withdrew our qubes-core-admin#1007 for the same reasons (`JUDGE-QUEUE/items/RESUBMIT-CODE-core-admin-w2a-1007-withdraw.json`).

## What would change the decision

A user report of the failure, or a maintainer asking for the fallback. Then the smaller form would be the retry (+10 lines) with one test instead of three, and no usage-line change.

## Records

- PR tests on unmodified `main` in the CI image: `logs/main-257.log` (the two fallback tests fail on `main`, the no-retry test passes).
- Earlier proof (bare-metal Qubes OS 4.3.2, 12 Dec): tracker `proofs/QubesOS__qubes-core-qrexec__257/`.
- Tracker note for the record: what fails and how to see it stays in the proof folder; nothing new is filed.
