# Facts for the description of QubesOS/qubes-core-admin#1019

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4) on 16 Dec 2026, after the shape round said `ship` for the final tree 47280d1d (two commits on main d6f47cb4: the fix, then its tests). Sources: the final diff, the live run of 12 Dec (LIVE_URL below) and this lane's runs of CI's commands (PROOF_URL).

Placement: V visible, T in the bold Testing and verification fold, F in a plain fold below it, X leave out.

Title (new: the fix commit's subject plus the tag): `Allow empty payload in firewall.Set and notes.Set [bug:mid]`

Kind: `bug` (functional regression on main; no security claim).

## What breaks and why (V)

1. `qvm-firewall ... del` fails with "expected payload" when it deletes the last rule of a qube, and the rule stays.
2. Cloning a qube with an empty rule list fails, and restoring one from a backup reports a firewall error. Both leave the new qube with the default accept-all rule instead of an empty list. `qvm-notes --delete` fails with the same error.
3. Cause: on main, qubesd rejects an empty payload for `admin.vm.firewall.Set` and `admin.vm.notes.Set`, although an empty payload is how a client sets an empty rule list or clears the notes. The regression came with 0843cf91, so release4.3 is not affected.
4. Change: allow an empty payload for these two methods, as `admin.vm.feature.Set` does for a value that may be empty. Non-empty payloads, permissions and the other methods don't change.

## Testing and verification (T: these five short sentences, close to this wording; no semicolons)

5. The live test ran on Qubes OS 4.3.2 with qubes-core-dom0 built from main without and with this change, and the installed `qubes/api/admin.py` of the second build is the file of this branch.
6. Without the change, deleting the last rule, cloning and restoring a qube with an empty rule list, and clearing notes failed as described, and with it all four gave an empty list or empty notes.
7. Deleting a rule that isn't the last one and sending an invalid rule worked the same way on both builds.
8. The two new unit tests fail without the fix and pass with it, also on the branch merged into current main, and CI's commands on main and on each commit gave the same failing tests as main.
9. Only the command line tools were run, not Qube Manager or Salt, and the logs are on the [live test page](LIVE_URL) and the [commit checks page](PROOF_URL).

LIVE_URL is https://github.com/faycalbaklouti/qubes-os-security-lab/blob/41ee18b120dedbb91467188101b4c73139be144e/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md (write it as this full URL). PROOF_URL stays as the literal word PROOF_URL; the publisher replaces it.

## Decisive lines (F: one plain fold each, the lines verbatim)

10. Fold "Without this change: delete the only firewall rule":

```text
$ qvm-firewall test-qube del --rule-no 0
Traceback (most recent call last):
[...]
qubesadmin.exc.ProtocolError: expected payload
[exit 1]
$ qvm-firewall --raw test-qube list
action=accept
[exit 0]
```

11. Fold "With this change: the same":

```text
$ qvm-firewall test-qube del --rule-no 0
[exit 0]
$ qvm-firewall --raw test-qube list
[exit 0]
```

12. Fold "Unit tests test_587_firewall_set_empty and test_notes_set":

```text
main's code with the final tests:
2 failed, 302 deselected, 1 warning in 1.08s
the final tree:
2 passed, 302 deselected, 1 warning in 0.61s
the final tree with the fix commit reverted:
2 failed, 302 deselected, 1 warning in 1.13s
```

## Trailer (last lines, in this order)

13. `Fixes QubesOS/qubes-issues#11400`
14. Don't write an AI disclosure or a model list; the disclosure sentence is added after the text is written.

## Leave out (X)

- The PR's history and earlier body; the old test name.
- Lab, host, lane and model names; that the test machine was nested; KSM.
