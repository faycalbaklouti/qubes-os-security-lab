# qubes-gui-daemon#197: the reduced revision that was prepared, and why the PR was withdrawn

The GUI daemon in dom0 asks the qube's GUI agent for a notification after nearly every message it sends. QubesOS/qubes-gui-daemon#197 removed those notifications. It was withdrawn, because nobody reported a problem and no difference a user would notice was measured. This page keeps the reduced revision that was prepared before that decision, so the work can be picked up again.

The measurements on real hardware are on the page of the first run: [proofs/QubesOS__qubes-gui-daemon__197](../QubesOS__qubes-gui-daemon__197/README.md). For 3000 pointer moves `qubes-guid` took 3073, 3100 and 2997 event-channel interrupts with `main` and 0, 0 and 0 with the change. For 500 key presses it took 1060 and 113.

## The reduced revision

The PR head `aa2cd1409908` changed 6 files, with 525 insertions and 8 deletions. 455 of those lines were a model of the two vchan libraries with a `make check` target. The reduced revision keeps only the two files that ship, unchanged: `gui-common/txrx-vchan.c` and `gui-daemon/Makefile`, with 50 insertions and 7 deletions. Its commit is `ef0757c34026d89e2b3308478505957ccd302612`, with tree `d62ec930e44b7e8a951b69186d144d9adced5bf1`. It was never pushed.

Built at the same path in the Qubes `host-fc41` CI image ([`build/check.log`](build/check.log), script [`build/check.sh`](build/check.sh)):

| Tree | `make all BACKEND_VMM=xen` | `black` | Python unit tests | `qubes-guid` sha256 |
|---|---|---|---|---|
| `main` 4d8c2519 | 12 compiler calls with `-Werror`, 0 warnings | 4 files unchanged | 9 tests, OK | `3bc079e4d9c49321` |
| PR head aa2cd140 | the same | the same | the same | `c50997b16adfaee1` |
| reduced revision | the same | the same | the same | `c50997b16adfaee1` |

So the reduced revision builds the same `qubes-guid` as the PR head that ran on hardware.

## The model, out of tree

The model is in [`harness/`](harness/), as the PR head had it. Run with its files copied into each tree ([`harness/harness.log`](harness/harness.log)):

- On `main` it stops at its first check, with UBSan: `double-buffer.c:82:5: runtime error: null pointer passed as argument 2, which is declared to never be null`. The flush call `write_data(vchan, NULL, 0)` passes NULL to `memcpy()`.
- With the change, all 6 cases pass on the Xen and on the socket model. One of them sends 1000 messages to an agent that keeps up: `1000 messages: 0 event requests, 0 events from the agent`.

## What the change would still need

- A live test of a full ring and of an agent that closes the vchan. The model covers them, but the hardware run covered pointer and key traffic only.
- A decision on the closed-vchan path. With the change, `write_data()` leaves the EOF to the poll path, which restarts `qubes-guid`. `main` calls `exit(0)` there when the ring had room.
- A measured effect a user would notice, such as CPU time or power.

Written with AI assistance: the AI prepared the revision, ran the builds and the model and wrote this page, and no step was checked by hand.
