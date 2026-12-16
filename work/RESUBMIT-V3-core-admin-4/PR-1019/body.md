On main, `qvm-firewall <qube> del` fails with "expected payload" when only one rule remains. The rule stays. Cloning a qube with an empty rule list also fails, and restoring one from a backup reports a firewall error. Both leave the new qube with the default accept-all rule instead of an empty list. `qvm-notes --delete` fails with the same error.

qubesd rejects empty payloads for `admin.vm.firewall.Set` and `admin.vm.notes.Set`. Clients send an empty payload to set an empty rule list or clear notes. The regression came with 0843cf91, so release4.3 is not affected.

Both methods now accept empty payloads, as `admin.vm.feature.Set` does for empty values. Non-empty payloads, permissions and the other methods don't change.

<details><summary><strong>Testing and verification</strong></summary>

The live test ran on Qubes OS 4.3.2 with qubes-core-dom0 built from main without and with this change, and the second build's installed `qubes/api/admin.py` matched this branch. All four operations failed as described without the fix. With it, each gave an empty rule list or empty notes. Both builds behaved alike when deleting a non-final rule or sending an invalid rule. The two new unit tests fail without the fix and pass with it, also on the branch merged into current main, and CI's commands showed the same failures on main and each commit. Only the command line tools were run, not Qube Manager or Salt, and the logs are on the [live test page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/41ee18b120dedbb91467188101b4c73139be144e/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md) and the [commit checks page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-admin__1019-commits/README.md).

</details>

<details><summary>Without this change: delete the only firewall rule</summary>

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

</details>

<details><summary>With this change: the same</summary>

```text
$ qvm-firewall test-qube del --rule-no 0
[exit 0]
$ qvm-firewall --raw test-qube list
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

Written with AI assistance: AI models found the regression, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in a container, with no check by hand.
