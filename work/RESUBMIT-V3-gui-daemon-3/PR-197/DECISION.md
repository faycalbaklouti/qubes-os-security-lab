# QubesOS/qubes-gui-daemon#197: decision

Decision: withdraw. Close the PR with one short comment and push nothing (queue kind `pr-withdraw`, as for qubes-core-admin#1007 in RESUBMIT-V3-core-admin-5). Written by Claude Opus 5.5 (this lane), 16 Dec 2026, after council round 1.

## The PR as it is

Head `aa2cd1409908dd4fc2906e67ff3aab35441396ef` (tree `84709b92`) on `main` `4d8c2519`, branch `vchan-read-events-full-ring`, one commit, no comment, no review, no label (GitHub snapshot 2026-12-16T06:16:18Z). `git diff --shortstat`: 6 files changed, 525 insertions(+), 8 deletions(-), of which 455 lines are a model of the two vchan libraries with a `make check` target. The commit carries a `Co-authored-by: sisyphus-dev-ai` trailer. Code by Claude Opus 5.5 (RESUBMIT-ATTRIB, DEEP-ATTRIB transcript match, session ses_dabe71675ffepHId8W2fymFh4e).

## What it does and what was measured

With the Xen backend, `libvchan_buffer_space()` asks the agent to signal after its next read, and `write_data()` calls it for every message dom0's `qubes-guid` sends, so the agent sends an event back after nearly every message. The PR flushes with a non-blocking `libvchan_write()`, which asks for the event only when the data doesn't fit. On bare-metal Qubes OS 4.3.2 (proofs/QubesOS__qubes-gui-daemon__197): 3000 pointer moves gave 3073, 3100 and 2997 event-channel interrupts with `main` and 0, 0, 0 with the PR; 500 key presses gave 1060 and 113; all keys arrived with both. No CPU, latency or power difference was measured.

## Why withdraw

- Nobody reported a problem, and the measurements show no difference a user would notice (qubes-code-quality C0.2, C0.4, C3.4; marmarek on "excessive micro-optimization", https://github.com/QubesOS/qubes-core-admin/pull/999; marmarta on a sub-second gain, "not worth it", https://github.com/QubesOS/qubes-desktop-linux-manager/pull/364).
- The smallest working form (the shipped files only, 2 files, 50+ 7-, built and checked in this lane: commit `ef0757c3`, tree `d62ec930`, the same `qubes-guid` binary as the tested head) still changes the main dom0 send path for every qube, and changes behaviour on a closed vchan (restart instead of `exit(0)` when the ring had room). Keeping `main`'s behaviour there would grow it further. The 12 Dec run (`main` RPMs) covers pointer and key traffic; the 11 Dec run (4.3.20 rebuilds, in the PR body) also checked a clipboard paste to a paused qube, agent restarts and shutdown. Neither tests the closed-channel branch on purpose; only the out-of-tree model does.
- Three independent critiques chose withdrawal: GPT 6.3 Astra in this lane's round 1, and GPT 6.3 Astra and Gemini 4 Neon in lane w2a's council of 15 Dec. Today's precedent: our `[perf:low]` qubes-core-admin#1007 is queued as `pr-withdraw` for the same reason.
- The 16 Dec instruction brings submitted PRs to the current standard without pacing; for a change that fails C0.4 the standard outcome is withdrawal.

## What stays

The prepared revision (branch `r197` in this lane's checkout, commit `ef0757c34026d89e2b3308478505957ccd302612`) and the measurements stay in the tracker (proof-for-publish/QubesOS__qubes-gui-daemon__197-revision: build logs, binary identity, the model with its results). Reconsider only if a user reports a practical effect or a maintainer asks.

## Size

`git diff --shortstat origin/main`: PR head 6 files changed, 525 insertions(+), 8 deletions(-); withdrawal: nothing pushed.
