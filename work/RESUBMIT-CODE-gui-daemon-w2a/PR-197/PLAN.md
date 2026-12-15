# Plan: QubesOS/qubes-gui-daemon#197 under the 14 Dec rules (author: Claude Opus 5.5)

## Problem

With the Xen vchan backend, dom0's `qubes-guid` asks the qube's GUI agent for a read event after every message it sends, so most pointer and key messages wake `qubes-guid` once more. The PR removes those extra wakeups; no CPU, latency or power saving was measured or claimed, and no user-visible difference was seen.

## Current PR head (aa2cd140, 6 files, 525+/8-)

A non-blocking flush in `write_data()` for the Xen backend (old logic kept for the socket backend), a `BACKEND_VMM_<backend>` define in `gui-daemon/Makefile`, an early return when nothing is queued, a changed path when the vchan is closed (return instead of `exit(0)`), and a 423-line unit test with a model of the vchan library behind a new `make -C gui-common check`.

## Options

A. Keep the head (new commit without the trailer). Test lines are about 8 times the code lines, above the 3 to 1 limit of qubes-code-quality C4.3 with no maintainer asking for tests; a perf change with no user-visible gain (C3.4).

B. Shrink to the `txrx-vchan.c` change and the Makefile define, without the harness (about 50 lines). Still a change of the main dom0 send path, with the closed-vchan behaviour change, for a gain nobody can see.

C. Withdraw: close the PR with one short comment; push nothing.

## Choice and evidence

C. Maintainers' words on gains of this kind: marmarek on our qubes-core-admin#999, "This looks like excessive micro-optimization"; marmarta on qubes-desktop-linux-manager#364, a start-up gain under 1 s, "not worth it, thanks"; marmarek, closing our qubes-vmm-xen#230 on 11 Dec, "please do not open minor pull request, as you are basically doing denial of service on our review" (https://github.com/QubesOS/qubes-vmm-xen/pull/230). qubes-code-quality C3.4 and C0.4 follow them. The same withdrawal was queued for qubes-core-admin#1007 ([perf:low], RESUBMIT-CODE-core-admin-w2a-1007-withdraw). The user stopped non-security submissions on 14 Dec; a withdrawal is not one.

What would change this: a measured CPU, latency or battery difference a user would notice. The PR's data has none, and I know of no user report about `qubes-guid` wakeups.

## What the judge does

Re-read the PR (no change since 11 Dec expected), close it with one comment of one or two sentences written by the prose step from FACTS.md, push nothing.
