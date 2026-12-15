# L1: PR body edits that still need the independent clarity judgement (rule 6b / PROOF-RULES 5c)

This lane has no subagent tool, so it cannot run the separate Opus 5.5 clarity reviewer itself. Before the rule
arrived it edited these PR bodies with add_traces.py (Tested paragraph + 5 folded trace blocks each: build,
setup/versions, before, after, restore). They need a clarity pass by a separate reviewer (likely: keep the Tested
paragraph and the decisive verbatim lines visible, fold only before/after runs, link the rest):

| PR | edited | tracker sha used |
|---|---|---|
| QubesOS/qubes-core-admin#1017 | Tested + 5 blocks; fixed "QubesValueError" -> "ProtocolError" (matches the code and the live run); dropped "Not tested on a live dom0." | c049dbb |
| QubesOS/qubes-core-admin#1010 | Tested + 5 blocks | d07a6ff |
| QubesOS/qubes-core-admin#1014 | Tested + 5 blocks; dropped "Not run live for this exact commit." | 993fe4e |
| QubesOS/qubes-desktop-linux-common#84 | Tested + 2 full-screen screenshots + 5 blocks | 0dc2a69 |
| QubesOS/qubes-core-admin-client#542 | CI paragraph + 4 CI excerpt blocks | ae0668f |

Published proofs whose PR bodies were NOT edited (planned add_traces specs are in this directory as add-*.json or
can be generated with mkadd.py; they need the clarity judgement before posting):
QubesOS/qubes-notification-proxy#24 (f2c4e6f), QubesOS/qubes-desktop-linux-common#83 (9e5f72f), and later ones listed in
SUMMARY.md.

## QubesOS/qubes-core-admin#1005: head changed, body line now stale

The live test found a deadlock in our commit 3 (original head d2474612): `qvm-run --dispvm` hung in cleanup
because the domain-shutdown handler waited for `_domain_stopped_future`, which was waiting for that handler.
The branch now has a signed amend, head 5e6c1d25 (tree 8f47b737, the tree that was retested live). The PR body
bullet below is stale and should change in the next (clarity-reviewed) body edit:

old: "- Wait for any in-flight `_domain_stopped_future` in `DispVM._delete_domain()` (when called from outside that task) so `remove_from_disk()` cannot race `storage.stop()` when `kill()` raises `QubesVMNotStartedError`."
new: "- Wait for any in-flight `_domain_stopped_future` in `DispVM._delete_domain()` so `remove_from_disk()` cannot race `storage.stop()` when `kill()` raises `QubesVMNotStartedError`. The `domain-shutdown` handler skips that wait: it runs in its own task while that future waits for it."

(ben-grande asked earlier to keep his two commits verbatim and put our changes in a separate commit on top; that
is unchanged: only our commit 3 was amended.)
Proof: proofs/QubesOS__qubes-core-admin__1005 at tracker bc1ba05.
