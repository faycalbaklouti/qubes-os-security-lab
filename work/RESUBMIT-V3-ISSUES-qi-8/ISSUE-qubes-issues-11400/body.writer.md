### Qubes OS release

R4.4 development, qubes-core-dom0 built from core-admin main at d6f47cb4. R4.3 (qubes-core-dom0 4.3.53) is not affected.

### Brief summary

Deleting the last firewall rule of a qube fails with `ProtocolError: expected payload`, and the rule stays. `qvm-notes --delete` fails the same way, so a qube's notes can't be cleared. Cloning or restoring a qube with an empty rule list gives the new qube the default `action=accept` rule.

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

As on R4.3: the rule list is empty, and the notes are cleared.

### Actual behavior

Both deletions fail with `qubesadmin.exc.ProtocolError: expected payload`, the rule list still shows `action=accept`, and the notes still show `hello`.

### Additional information

qubesd [rejects an empty payload](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/api/admin.py#L2351-L2357) for `admin.vm.firewall.Set` and `admin.vm.notes.Set`. But the client sends an empty payload to ask for an empty rule list or empty notes. The fix is in QubesOS/qubes-core-admin#1019.

After clone and restore, I only read the rule lists. I didn't test network traffic, because the test qube had no net qube.

Full output and the before/after table are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md). In the fold below, I shortened qube names and paths and cut the tracebacks. I read the restored qube's rule list after dom0 was back on 4.3.53 (restore-check.txt on the proof page).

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

An AI found and reproduced this bug in dom0 with a qubes-core-dom0 package built from main, and it wrote this text. A maintainer hit the same bug independently (see the comment below). No person has re-run the steps by hand.
