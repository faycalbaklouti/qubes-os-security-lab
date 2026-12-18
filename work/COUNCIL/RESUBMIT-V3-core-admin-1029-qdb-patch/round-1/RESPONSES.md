# Responses to patch round 1 (critic GPT 6.3 Astra), author Claude Opus 5.5

Tree reviewed: eef8d9d6 (head 23b0e6aa). After this round only the messages of commits 1 and 3 changed (the non-blocking wording points below); the tree is still eef8d9d6, head c1b5feb2. `git diff --shortstat fb2b66d8`: 3 files changed, 144 insertions(+), 33 deletions(-), before and after the round.

BLOCKING 1, a failed direct netvm disconnect can't be retried: confirmed, not changed in this revision, recorded as its own item.
- Reproduced by this lane. Scratch arm `test_6_direct_set_retry_after_failed_detach` (qdb-loop/out-scratch2/, detach fails once): main fb2b66d8 "attempt 1: libvirtError, netvm=netvm1, detach calls 1; attempt 2: ok, netvm=None, detach calls 2"; the posted tree 6ffe600d and this revision "attempt 1: libvirtError, netvm=None, detach calls 1; attempt 2: ok, netvm=None, detach calls 1". Live run R on the built packages (logs/live/run-h.log, `qvm-prefs qube-2 netvm ''` twice while libvirt's detach fails): stock 4.3.53 exits 1 both times and keeps netvm at the default net-a, so the second attempt retries the detach; the posted package and the revision exit 1 with netvm now none and the interface still in libvirt's XML, then exit 0 with nothing logged and the interface still there.
- Why it stays out of this revision: it comes from the posted move commit (`Detach the old net qube in property-set:netvm`, unchanged here byte for byte, reviewed in patch rounds 1-2 and shape round 1 of RESUBMIT-V3-core-admin-1029-ben3), not from the loop change this revision folds in. The posted body's Draft paragraph already names the state ("a failed libvirt detach now leaves `netvm` changed but the old vif attached ... Reapplying the default doesn't retry the detach"). ben-grande's 21:15 UTC comment ("I don't like how it was and neither how it is now") and our 23:20 UTC question (whether a failed detach should block traffic through the old net qube) leave the policy for a failed detach open with him. The proposed fix (detach whenever the qube runs, relying on `detach_network()`'s own interface lookup) also changes an existing expectation: test_145's "connecting netvm again" subtest asserts that `detach_network()` isn't called, so it is a behaviour change for the revision that answers ben, not a fold-in to this one.
- Recorded: TRACKER-NOTES.md note 1 (reproduction, options: detach whenever the qube runs; fail closed; document) and the held item's notes, as a point the revision that answers ben must settle before #1044 leaves draft. It isn't on main, so it can't wait past that revision.

BLOCKING 2, the outcome of a persistent shared failure: done. Runs H and H2 on both packages (logs/live/run-h.log):

| Run, package | Exit | Default in qubesd / qubes.xml | Clients |
|---|---|---|---|
| H (qube-2's QubesDB daemon stopped), posted | 1, unhandled `DisconnectedError` at the client write | net-b / net-a | qube-1 on net-b; qube-2 no vif; qube-3 keeps its net-a vif and reaches only net-a while its netvm shows net-b |
| H, revision | 0, one warning for qube-2 | net-b / net-b | qube-1 and qube-3 on net-b, reaching only net-b; qube-2 no vif |
| H2 (net-b's QubesDB daemon stopped), posted | 1, unhandled `DisconnectedError` at net-b's connected-ips write; the loop stops at the halted default-dvm | net-b / net-a | all three keep their net-a vif and reach net-a; netvm shows net-b |
| H2, revision | 0, warnings for default-dvm and the three clients | net-b / net-b | all three without a vif, reaching neither net qube |

So with a persistent shared failure the revision disconnects every running qube that follows the default and saves a consistent default; the posted package leaves them on the old net qube while netvm and qubes.xml disagree. Which is preferable is the fail-open against fail-closed question already put to ben.

The revision stays held at maintainer priority, with no push or comment. H2's result and option E (connected-ips before the detach) go into the held item's notes for ben's decision.

NON-BLOCKING:
- app.py: function-local import, specific tuple, per-qube warning with traceback: kept.
- net.py move, deferred disconnect, removed guard: kept unchanged.
- The missing-connection case: kept separate (TRACKER-NOTES.md note 2; scratch arm 5 shows it on main, the posted tree and this revision).
- tests: kept; the shape warnings (size, test-ratio) get their sentences in SUMMARY.md.
- Commit 1, S2/W7: accepted. The body now opens "A failed network update for one qube leaves the later qubes disconnected when default_netvm changes." and says "The qubes after it stay without network. Their netvm already shows the new default." I kept "for one qube", because the message is about one qube's failure.
- Commit 3, T7: accepted, "A failure on one qube must not stop updates to later qubes."
- Commit split: kept (two production commits, one tests commit).

Both reworded messages: style-check `--kind commit-msg`, 0 failures, 0 warnings.
