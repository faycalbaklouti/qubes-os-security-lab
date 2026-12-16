### Qubes OS release

R4.4 development, qubes-core-dom0 built from core-admin main at d6f47cb4. R4.3 (qubes-core-dom0 4.3.53) is not affected.

### Brief summary

Deleting a qube's last firewall rule fails, as does clearing its notes with `qvm-notes --delete`. Cloning or restoring a qube with an empty rule list gives the new qube the default `action=accept` rule.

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

Both deletions fail with `qubesadmin.exc.ProtocolError: expected payload`. The rule remains `action=accept` and the notes remain `hello`.

### Additional information

qubesd [rejects an empty payload](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/api/admin.py#L2351-L2357) for `admin.vm.firewall.Set` and `admin.vm.notes.Set`. The client sends that payload to clear the rule list or notes. QubesOS/qubes-core-admin#1019 restores support for empty payloads in both methods.

After clone and restore, I checked only the rule lists. Without a net qube, I couldn't test traffic.

Full output and the before/after table are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md). Below, qube names and paths are shortened and tracebacks cut; I read the restored qube's rules after dom0 returned to 4.3.53 (`restore-check.txt`).

[collapsed: Clone and restore of a qube with an empty rule list, main d6f47cb4]

Written with AI assistance: an AI reproduced the bug and wrote this text, but no person re-ran the steps.
