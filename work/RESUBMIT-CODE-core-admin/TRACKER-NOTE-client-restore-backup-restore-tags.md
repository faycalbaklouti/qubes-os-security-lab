# qvm-backup-restore sets `backup-restore-*` tags from a backup, and a refused tag stops a paranoid restore

Tracker note, not a submission. Found on 14 Dec 2026 while re-testing QubesOS/qubes-core-admin#1032. It matters for #1032: with that change alone, the restore described in QubesOS/qubes-issues#11358 no longer leaves the tag, but it fails.

## What the client does (qubes-core-admin-client 4.3.36 and `main` 1fa992e)

When the client restores the tags of a qube, it skips the four prefixes qubesd protects today: `created-by-`, `guivm-`, `audiovm-` and `relayvm-`. It does not skip `backup-restore-`. It adds every other tag, and when adding fails it asks whether the qube has the tag before it logs "Error adding tag". The code is in `qubesadmin/backup/restore.py`, lines 2186 to 2200 on `main`.

Two consequences:

1. A backup whose qube carries `backup-restore-mgmt` gives that tag to the restored qube. In paranoid mode the restore disposable sets it. In a normal restore dom0 would set it (read from the code, not run). The paranoid case is QubesOS/qubes-issues#11358. Shown again on 14 Dec with `qubes-core-dom0` 4.3.55-1: the restore exits 0, and the restored qube has the tag, lists all qubes (27) and creates a qube through the Admin API.
2. In paranoid mode a refused tag stops the whole restore. The question whether the qube has the tag is an `admin.vm.tag.Get` call, and `85-admin-backup-restore.policy` has no rule for it. So the error leaves the error handler. With #1032 installed this happens to a backup that carries such a tag:

```
qrexec-policy-daemon: qrexec: admin.vm.tag.Set+backup-restore-mgmt: disp-backup-restore -> test-src: allowed to dom0
qubesd: WARNING: permission denied for call b'admin.vm.tag.Set'+b'backup-restore-mgmt' (b'disp-backup-restore' -> b'test-src') with payload of 0 bytes
qrexec-policy-daemon: qrexec: admin.vm.tag.Get+backup-restore-mgmt: disp-backup-restore -> test-src: denied: no matching rule found
qvm-backup-restore: error: Service call error: Request refused        (restore exit 1)
```

The qube exists afterwards, with its other tags and without its data.

## What is needed

One more prefix in the skip list of the client, `backup-restore-`, so that the client never tries to set these tags. The client skips the four existing prefixes for the same reason: qubesd refuses them. With the skip, the backup of #11358 restores without the tag under #1032, and a normal restore in dom0 stops carrying such a tag over as well.

Our open client PR QubesOS/qubes-core-admin-client#543 does not contain this. It changes `qubesadmin/backup/dispvm.py`, where dom0 removes the restore tags at the end of a paranoid restore. A branch in our tracker clone (`fix/security-hardening`, 7912edc, 3 Dec, never submitted as such) skips the prefix and also catches the refused question. I did not test it.

No patch is written here. The change belongs to qubes-core-admin-client. It needs its own live run: a paranoid restore of a tagged backup against qubesd with #1032, with the stock client, the patched one and the stock one again.

## Open decisions

- Whether the skip goes into the revision of #543 or into its own client PR. The commit message of #1032 names the consequence: until the client skips these tags, a paranoid restore of such a backup stops at that tag.
- The title of QubesOS/qubes-issues#11358 carries `[bug:mid]` while #1032 carries `[sec:low]`. An issue and its fix PRs share one tag.

## One more observation, already fixed upstream

With the 4.3.36 client the qube that holds the backup keeps `backup-restore-storage` after every paranoid restore. `RestoreInDisposableVM.run()` never calls `invalidate_backup_access()` there. Client `main` calls it (line 378). Seen after the normal paranoid restore of 14 Dec, with and without #1032.

## Evidence

The logs are in the proof folder of the #1032 revision under `logs/`. The scripts are `scripts/s1032.sh` and `scripts/s1032n.sh` there. Evidence tier: live, one nested Qubes OS 4.3.2 system (Xen in KVM, KSM on in the host and off in dom0). These are functional observations and nothing here rests on timing. It was not run on real hardware.

Models used: finding and text by Claude Fable 5.2.
Written with AI assistance.
