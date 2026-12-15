### Qubes OS release

R4.4 development (`qubes-core-dom0` built from core-admin `main` at d6f47cb4). R4.3 (`qubes-core-dom0` 4.3.53) isn't affected.

### Brief summary

Deleting a qube's last firewall rule fails on the R4.4 development branch of core-admin, and so does clearing its notes. Both end with `ProtocolError: expected payload`. A clone or a restored backup of a qube that has no firewall rules gets the default accept rule instead.

### Steps to reproduce

In dom0, with any qube (here `test-vm`):

1. `qvm-firewall test-vm reset`
2. `qvm-firewall test-vm del --rule-no 0`
3. `qvm-notes --set hello test-vm`
4. `qvm-notes --force --delete test-vm`
5. Read both back: `qvm-firewall --raw test-vm list` and `qvm-notes --print test-vm`

### Expected behavior

The rule list is empty and the notes are cleared, as on R4.3.

### Actual behavior

Steps 2 and 4 fail, and the rule and the note stay (tracebacks shortened, test qube renamed):

```
$ qvm-firewall test-vm del --rule-no 0
Traceback (most recent call last):
  ...
qubesadmin.exc.ProtocolError: expected payload
[exit 1]
$ qvm-firewall --raw test-vm list
action=accept
[exit 0]
$ qvm-notes --force --delete test-vm
Traceback (most recent call last):
  ...
qubesadmin.exc.ProtocolError: expected payload
[exit 1]
$ qvm-notes --print test-vm
hello
[exit 0]
```

### Additional information

Both calls are declared with `wants_payload=True` since QubesOS/qubes-core-admin@0843cf914472b296d2d32dc2f5bc734a074ae005 (QubesOS/qubes-core-admin#751), and qubesd then rejects an empty payload. But the client sends an empty payload for an empty rule list and for empty notes.

Fix: QubesOS/qubes-core-admin#1019.

I tested on an R4.3.2 dom0 with only `qubes-core-dom0` replaced by the `main` build. I didn't test network traffic: the clone and the restored qube show the accept rule in their rule list. [Test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/19e5bebabf5ae3c9e7f31ae73afb4b4c6f660f6d/proofs/QubesOS__qubes-core-admin__empty-payload-set/README.md)

<details><summary>Clone and restore of a qube with an empty rule list (tracebacks and paths shortened, test qubes renamed src, src-clone and src-1)</summary>

```
$ qvm-firewall --raw src list
[exit 0]
$ qvm-clone src src-clone
Traceback (most recent call last):
  ...
qubesadmin.exc.ProtocolError: expected payload
[exit 1]
$ qvm-check src-clone
qvm-check: src-clone: exists
[exit 0]
$ qvm-firewall --raw src-clone list
action=accept
[exit 0]
$ echo y | qvm-backup-restore -p bk.pass --rename-conflicting bk/qubes-2026-12-12T130132
app: Checking backup content...
app: The above VMs will be copied and added to your system.
app: Existing VMs will NOT be removed.
qubesadmin.backup: -> Restoring src...
qubesadmin.backup: Extracting data: 4.0 KiB to restore
...
src-1: Failed to set firewall
Traceback (most recent call last):
  ...
qubesadmin.exc.ProtocolError: expected payload
src-1: Failed to set notes
Traceback (most recent call last):
  ...
qubesadmin.exc.ProtocolError: expected payload
qubesadmin.backup: -> Done.
qubesadmin.backup: -> Please install updates for all the restored templates.
[exit 0]

Read after the run, when dom0 was back on 4.3.53:
$ qvm-firewall --raw src-1 list
action=accept
[exit 0]
```

</details>

Models used: finding by unknown, verification by unknown, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Fable 5.2.

Written with AI assistance.
