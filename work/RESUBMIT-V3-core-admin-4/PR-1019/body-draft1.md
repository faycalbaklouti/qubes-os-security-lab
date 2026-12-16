On main, `qvm-firewall <qube> del` fails with "expected payload" when it deletes the last rule of a qube, and the rule stays. Cloning a qube with an empty rule list also fails, and restoring one from a backup reports a firewall error. Both leave the new qube with the default accept-all rule instead of an empty list. `qvm-notes --delete` fails with the same error.

The cause is that qubesd rejects an empty payload for `admin.vm.firewall.Set` and `admin.vm.notes.Set`. An empty payload is how a client sets an empty rule list or clears the notes. The regression came with 0843cf91, so release4.3 is not affected.

This change allows an empty payload for these two methods, as `admin.vm.feature.Set` does for a value that may be empty. Non-empty payloads, permissions and the other methods don't change.

<details><summary><strong>Testing and verification</strong></summary>

The live test ran on Qubes OS 4.3.2 with qubes-core-dom0 built from main without and with this change, and the installed `qubes/api/admin.py` of the second build is the file of this branch. Without the change, deleting the last rule, cloning and restoring a qube with an empty rule list, and clearing notes failed as described, and with it all four gave an empty list or empty notes. Deleting a rule that isn't the last one and sending an invalid rule worked the same way on both builds. The two new unit tests fail without the fix and pass with it, also on the branch merged into current main, and CI's commands on main and on each commit gave the same failing tests as main. Only the command line tools were run, not Qube Manager or Salt, and the logs are on the [live test page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/41ee18b120dedbb91467188101b4c73139be144e/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md) and the [commit checks page](PROOF_URL).

</details>

<details><summary>Without this change: delete the only firewall rule</summary>

```text
$ qvm-firewall e2e-fw44-b del --rule-no 0
Traceback (most recent call last):
[...]
qubesadmin.exc.ProtocolError: expected payload
[exit 1]
$ qvm-firewall --raw e2e-fw44-b list
action=accept
[exit 0]
```

</details>

<details><summary>With this change: the same</summary>

```text
$ qvm-firewall e2e-fw44-d del --rule-no 0
[exit 0]
$ qvm-firewall --raw e2e-fw44-d list
[exit 0]
```

</details>

<details><summary>Unit tests test_587_firewall_set_empty and test_notes_set</summary>

```text
main's code with the final tests:
2 failed, 302 deselected, 1 warning in 1.08s
the final tree:
2 passed, 302 deselected, 1 warning in 0.61s
the final tree with the fix commit reverted:
2 failed, 302 deselected, 1 warning in 1.13s
```

</details>

Fixes QubesOS/qubes-issues#11400
