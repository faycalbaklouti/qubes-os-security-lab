### Qubes OS release

R4.4 development, qubes-core-dom0 built from core-admin main at d6f47cb4. R4.3 (qubes-core-dom0 4.3.53) is not affected.

### Brief summary

Deleting a qube's last firewall rule fails. `qvm-notes --delete` also fails to clear its notes. Cloning or restoring a qube with an empty rule list gives the new qube the default `action=accept` rule.

### Steps to reproduce

In dom0, with a throwaway qube `test-vm`:

```
qvm-firewall test-vm reset
qvm-firewall test-vm del --rule-no 0
qvm-firewall --raw test-vm list
qvm-notes --set hello test-vm
qvm-notes --force --delete test-vm
qvm-notes --print test-vm
```

### Expected behavior

As on R4.3, the rule list and notes are empty.

### Actual behavior

Both deletions fail with `qubesadmin.exc.ProtocolError: expected payload`, the rule list still shows `action=accept`, and the notes still show `hello`.

### Additional information

qubesd [rejects an empty payload](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/api/admin.py#L2351-L2357) for `admin.vm.firewall.Set` and `admin.vm.notes.Set`. The client sends that payload to clear the rule list or notes. QubesOS/qubes-core-admin#1019 lets both methods accept an empty payload again.

After clone and restore, I checked only the rule lists. The qube had no net qube, so I couldn't test traffic.

Full output and the before/after table are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md). Qube names and paths are shortened and tracebacks cut below. I read the restored qube's rule list after dom0 was back on 4.3.53 (`restore-check.txt`).

<details><summary>Clone and restore of a qube with an empty rule list, main d6f47cb4</summary>

```
$ qvm-firewall --raw src list
$ qvm-clone src new
...
qubesadmin.exc.ProtocolError: expected payload
[exit 1]
$ qvm-check new
qvm-check: new: exists
$ qvm-firewall --raw new list
action=accept

$ echo y | qvm-backup-restore -p PASSFILE --rename-conflicting BACKUP   # 4.3 backup of src
src-1: Failed to set firewall
...
qubesadmin.exc.ProtocolError: expected payload
src-1: Failed to set notes
...
qubesadmin.exc.ProtocolError: expected payload
[exit 0]
$ qvm-firewall --raw src-1 list
action=accept
```

</details>

Written with AI assistance: an AI reproduced the bug and wrote this text, but no person re-ran the steps.
