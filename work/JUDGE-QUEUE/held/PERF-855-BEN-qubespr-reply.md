# held: waiting for shape round 4 of PERF-855-BEN-qubespr

Lane PERF-855-BEN, 17 Dec 2026. This reply goes on the pull request that PERF-855-BEN-qubespr opens, and that item
waits for shape round 4 of tree d6eadb989b99e0d3e7f2784daaeaf1605f21d5c7 (see held/PERF-855-BEN-qubespr.md for the
unblock steps).

Unblock: when held/PERF-855-BEN-qubespr.md is removed and the PR is open (done/PERF-855-BEN-qubespr.md has its URL),
set this item's "target" to QubesOS/qubes-core-admin#<that number>, remove this file, and judge and post the reply.
links_step.py fills placeholders only inside files, not the target, so the number has to be set by hand.


## 2026-12-17T21:59Z orchestrator
Shape round 4 said ship for tree d6eadb98 (GPT 6.3 Astra, 0 blocking points). Still held for the signing step only: post_apply.py must first get the reviewed carried_commits change (candidate in ledger/.post-apply-carry-20261217/, Gemini review next). After it is installed, the lane adds carried_commits to this item and the one-sentence signing note to the reply, the pre-judge requeues, and the orchestrator removes this file and held/PERF-855-BEN-qubespr-reply.md. Don't release it before that.
