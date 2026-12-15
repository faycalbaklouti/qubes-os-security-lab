# Paranoid mode restore skips named disposables and loses qube notes

Status: tracker only, nothing is sent. I found both in my own test runs. No user has reported either, and
neither is a security issue. They were part of the first version of QubesOS/qubes-core-admin#1026 and are no
longer in it, because the failure users reported in QubesOS/qubes-issues#8481 doesn't need them.

## What happens

`qvm-backup-restore --paranoid-mode` runs the restore in a disposable, `disp-backup-restore`. The policy file
`85-admin-backup-restore.policy` lists the calls that disposable may make. The restore makes two kinds of calls
that are not in the list, so the policy refuses them.

1. A named disposable in the backup is not restored. Creating a qube of class DispVM (`admin.vm.Create.DispVM`)
   is refused. The restore logs an error for that qube, goes on with the others and exits 0.
2. Qube notes are lost. Writing the notes of a restored qube (`admin.vm.notes.Set`) is refused. The qube is
   restored with empty notes and the restore exits 0.

## How to see it

Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53 and `qubes-core-admin-client` 4.3.36. The backup holds a named
disposable, `scan`, and an app qube, `keep`. From the log of that run (lines between the ones shown are left
out):

```
$ timeout 1500 qvm-backup-restore --verbose --paranoid-mode --auto-close --ignore-missing -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m2/qubes-backup-2026-12-14T200506
2026-12-14 20:10:42,912 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring keep...
2026-12-14 20:10:44,899 [MainProcess restore._restore_vms_metadata:2068] qubesadmin.backup: -> Restoring scan...
2026-12-14 20:10:44,965 [MainProcess restore._restore_vms_metadata:2103] qubesadmin.backup: Error restoring VM scan, skipping: Service call error: Request refused
2026-12-14 20:12:36,073 [MainProcess restore.restore_do:2031] qubesadmin.backup: -> Done.
exit code: 0
$ journalctl -u qubes-qrexec-policy-daemon --since '2026-12-14 20:09:08' | grep denied
2026-12-14T20:10:46+00:00 dom0 qrexec-policy-daemon[3872]: qrexec: admin.vm.Create.DispVM+default-dvm: disp-backup-restore -> dom0: denied: no matching rule found
```

The full log is `live-dispvm/03-rebuilt.log` in the proof folder of the #1026 revision. In that run the
disposable template of `scan` was missing and the restore replaced it by the default one. The creation is refused
in the same way when the disposable template exists. The first proof of #1026 (12 Dec, stock 4.3.53) shows that
case and the lost notes:
https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a5d03cf6dfeef5ae31f0475aaf9396a79b3d5913/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/README.md
(case 3, `live/before-case3.log`).

## Why it is not in the PR

The report in #8481 is about a restore that aborts. These two don't abort anything, and neither is in the
reporter's list of the rules they had to add.

No design question stands in the way. QubesOS/qubes-issues#11414 asked whether a restored qube may point at an
existing disposable template. marmarek answered on 14 Dec: "I'd say currently it works as intended". That issue
and QubesOS/qubes-core-admin#1033 were closed the same day. So the only reason to leave
`admin.vm.Create.DispVM` out is that nobody has asked for it.

## The rules that were dropped

```
admin.vm.Create.DispVM                     *   @tag:backup-restore-mgmt dom0                 allow target=dom0
admin.vm.CreateInPool.DispVM               *   @tag:backup-restore-mgmt dom0                 allow target=dom0
admin.vm.notes.Set              *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
admin.vm.tag.Get                *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
```

The first proof of #1026 tested them on 12 Dec, on 4.3.53 rebuilt with all of them. The named disposable and
the notes were restored in paranoid mode, and a normal restore in dom0 still worked.

`admin.vm.tag.Get` is a different case. The reporter of #8481 saw it refused in 2023. The client makes that call
only after a failed `admin.vm.tag.Set`, and since client 4.3.36 (`c619222`) the restore no longer sets the tags
that used to fail. No run on 4.3.2 called it, so it needs no rule.

## Also seen, not a failure

Every paranoid mode restore that succeeds logs "Restored domain ... was not tagged with restored-from-backup-*
tag" in dom0, with the stock package too. dom0 then adds the tag itself. Nothing is lost.

## If a maintainer wants them

`admin.vm.notes.Set` is the smaller one: it writes only to qubes tagged `backup-restore-in-progress`. Disposable
creation takes the two `DispVM` rules above, one for the default pool and one for `--pool`.

Models used: analysis by Claude Fable 5.2, verification by Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
