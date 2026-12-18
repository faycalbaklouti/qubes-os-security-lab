# qubes-receive-updates: parallel calls get around the free-space limit

dom0 stops an update transfer from the UpdateVM at 90% of the free space it sees when the transfer starts. `qfile-dom0-unpacker` sets that limit. The UpdateVM may call `qubes.ReceiveUpdates` at any time, and nothing stops it from making several calls at once. Each call then gets its own 90% limit, so together they fill the disk, and they race on `/var/lib/qubes/updates/rpm`. In a live run on Qubes OS 4.3.2 on 12 December 2026, four parallel calls filled a 64 MiB test file system in dom0, and with the fix only one transfer ran. The effect shown is a full file system in dom0, a denial of service. The log is [`live-e2e-lock.log`](live-e2e-lock.log).

The policy allows the call from any qube (`90-default-linux.policy`: `qubes.ReceiveUpdates * @anyvm dom0 allow`), and the service only checks that the caller is the UpdateVM. The race shows as `FileNotFoundError` tracebacks in `dom0updates_fatal`.

The fix takes an exclusive, non-blocking `flock` on `/var/lib/qubes/updates` (already `0770 root:qubes`) before anything else, and refuses a second transfer while the first runs. No new file, path or permission is involved. The change is [`qubes-receive-updates-lock.patch`](qubes-receive-updates-lock.patch).

[QubesOS/qubes-core-admin-linux#254](https://github.com/QubesOS/qubes-core-admin-linux/pull/254) started as a lock-only commit, `fd8c3383`, titled "qubes-receive-updates: accept one transfer at a time". After marmarek's review on 12 December 2026 it was replaced by a commit that verifies the packages with the keys of the enabled repositories and still lets only one transfer run. That commit was merged on 15 December 2026, and its [record](../QubesOS__qubes-core-admin-linux__254-keyring/README.md) shows the one-transfer check as case S3.

## Result

| Run | 4 parallel calls | 4 KiB write to `/var/tmp` by dom0 |
|---|---|---|
| before, stock 4.3.26 | 4 unpackers, `/var/tmp` full | `No space left on device`, exit 1 |
| after, patched | 1 unpacker, 25% of `/var/tmp` used | exit 0 |
| regression, patched | two normal update downloads | both exit 0 |

The UpdateVM sent 4 unsolicited calls of 16 MiB each and held them open 8 s. On stock, 4 unpackers ran, and `/var/tmp` had 64M used and 0 available (100%). With the patch, 1 unpacker ran, with 16M used and 48M available (25%), and the other 3 calls logged `Another update transfer is in progress`. The regression check was two normal `qubes-dom0-update --downloadonly` runs in a row: both exited 0, and the package was received.

Stock, lines 15 to 24 of [`live-e2e-lock.log`](live-e2e-lock.log):

```text
[before] unpackers running in dom0 (4 calls, 16 MiB each, held open 8 s):
  36802 /usr/libexec/qubes/qfile-dom0-unpacker 1000 /var/tmp/qubes-updates-tmp9mctczdi.UNTRUSTED --only-regular-files
  36806 /usr/libexec/qubes/qfile-dom0-unpacker 1000 /var/tmp/qubes-updates-tmpzxfg8biv.UNTRUSTED --only-regular-files
  36810 /usr/libexec/qubes/qfile-dom0-unpacker 1000 /var/tmp/qubes-updates-tmp0wyydxae.UNTRUSTED --only-regular-files
  36814 /usr/libexec/qubes/qfile-dom0-unpacker 1000 /var/tmp/qubes-updates-tmphmqdha9y.UNTRUSTED --only-regular-files
[before] df -h /var/tmp:
  Filesystem      Size  Used Avail Use% Mounted on
  tmpfs            64M   64M     0 100% /var/tmp
  dd: error writing '/var/tmp/dom0-write-probe': No space left on device
[before] 4 KiB write to /var/tmp by dom0: exit 1
```

With the patch, lines 160 to 169:

```text
[after] unpackers running in dom0 (4 calls, 16 MiB each, held open 8 s):
  37132 /usr/libexec/qubes/qfile-dom0-unpacker 1000 /var/tmp/qubes-updates-tmpnqx6bm44.UNTRUSTED --only-regular-files
[after] df -h /var/tmp:
  Filesystem      Size  Used Avail Use% Mounted on
  tmpfs            64M   16M   48M  25% /var/tmp
[after] 4 KiB write to /var/tmp by dom0: exit 0
[after] dom0 /var/log/qubes/qrexec.sys-firewall.log (new lines, notification noise removed):
  Another update transfer is in progress
  Another update transfer is in progress
  Another update transfer is in progress
```

The last check in the log, a second call refused while another holds the lock, uses a 1 MiB test stream as the first call, not a real update.

## Disk space

The parallel runs used a 64 MiB tmpfs as `/var/tmp`. There 4 x 16 MiB exceeds the 90% limit of one call, 57.6 MiB. dom0's real root file system was not filled, because other tests used the same system. On the default ext4 root the calls run as `user`, so they can use everything except the 5% that ext4 reserves for root. Non-root dom0 processes would then get `ENOSPC`, while root daemons keep the reserve. Btrfs and XFS have no such reserve. The space comes back when the UpdateVM closes the connections, but it can hold them open.

## Environment

Qubes OS 4.3.2 ran nested in KVM, with KSM on at the host level, and nothing here depends on timing or memory. dom0 had `qubes-core-dom0-linux-4.3.26-1.fc41`, and the UpdateVM `sys-firewall` ran the calls with `qrexec-client-vm`. The patched script was installed over the package's `/usr/libexec/qubes/qubes-receive-updates` (the diff is in the log), and then the stock file was restored, with `rpm -V qubes-core-dom0-linux` clean.

## Files

| File | What it holds |
|---|---|
| [live-e2e-lock.log](live-e2e-lock.log) | the before, after and regression runs in the live dom0 |
| [qubes-receive-updates-lock.patch](qubes-receive-updates-lock.patch) | the change |
| [e2e-lock.sh](e2e-lock.sh), [sender.py](sender.py) | the test script, and the stream sender used in the UpdateVM |
| [earlier-run-live-e2e.log](earlier-run-live-e2e.log) | an earlier live run of a previous version of the patch, which used a lock file under `/run/qubes`, with the same before and after result; the current patch locks the existing directory instead |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
