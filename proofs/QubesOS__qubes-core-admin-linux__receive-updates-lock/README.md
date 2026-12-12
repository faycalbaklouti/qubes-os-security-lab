# qubes-receive-updates: parallel calls get around the free-space limit

`qfile-dom0-unpacker` stops a dom0 update transfer at 90% of the free space it sees when it starts. The UpdateVM may
call `qubes.ReceiveUpdates` at any time (`90-default-linux.policy`: `qubes.ReceiveUpdates * @anyvm dom0 allow`;
the service only checks that the caller is the UpdateVM), and nothing stops it from making several calls at once.
Each call then gets its own 90% limit, so together they fill the disk, and they race on
`/var/lib/qubes/updates/rpm` (`FileNotFoundError` tracebacks in `dom0updates_fatal`).

The fix takes an exclusive, non-blocking `flock` on `/var/lib/qubes/updates` (already `0770 root:qubes`) before
anything else and refuses a second transfer while the first runs. No new file, path or permission is involved.

## What was run

| Run | 4 parallel unsolicited calls, 16 MiB each, held open 8 s | 4 KiB write to `/var/tmp` by dom0 |
|---|---|---|
| Before (stock `qubes-core-dom0-linux-4.3.26`) | 4 unpackers running, `/var/tmp` 64M used, 0 available (100%) | `No space left on device`, exit 1 |
| After (patched `qubes-receive-updates`) | 1 unpacker, 16M used, 48M available (25%); 3 calls logged `Another update transfer is in progress` | exit 0 |
| Regression (patched) | two normal `qubes-dom0-update --downloadonly` runs in a row | both exit 0, package received |

During the parallel runs `/var/tmp` is a 64 MiB tmpfs, so the 90% limit is 57.6 MiB and 4 x 16 MiB is more than one
call is allowed. dom0's real root filesystem was not filled (the lab is shared). On the default ext4 root, the calls
run as `user`, so they can use everything except the 5% that ext4 reserves for root: non-root dom0 processes would
get `ENOSPC` while root daemons keep the reserve. Btrfs and XFS have no such reserve. The space comes back when the
UpdateVM closes the connections, but it can hold them open.

Environment: Qubes OS 4.3.2 nested in KVM (KSM on at the host level; nothing here depends on timing or memory),
`qubes-core-dom0-linux-4.3.26-1.fc41`, UpdateVM `sys-firewall`, which runs the calls with `qrexec-client-vm`. The
patched script was installed over the package's `/usr/libexec/qubes/qubes-receive-updates` (the diff is in the log),
then the stock file was restored (`rpm -V qubes-core-dom0-linux` clean).

The last check in the log (second call refused while another holds the lock) uses a 1 MiB test stream as the first
call, not a real update.

## Files

- `live-e2e-lock.log`: before, after and regression run in the live dom0
- `qubes-receive-updates-lock.patch`: the change
- `e2e-lock.sh`, `sender.py`: the test script and the stream sender used in the UpdateVM
- `earlier-run-live-e2e.log`: an earlier live run of a previous version of the patch that used a lock file under
  `/run/qubes` (same before/after result; the current patch locks the existing directory instead)
