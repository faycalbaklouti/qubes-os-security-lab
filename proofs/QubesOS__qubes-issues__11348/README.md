# qubes-issues#11348: a disposable that fails to start is left behind, halted

A disposable that fails to start is not deleted. It stays in the list of qubes as a halted qube, although it is marked for automatic cleanup. In this run on a stock dom0 on 12 December 2026, both attempts to start a disposable from dom0 failed, and each left one such halted disposable.

The storage volumes of a leftover `dispNNNN` are listed but don't exist. On disk only an empty `/var/lib/qubes/appvms/dispNNNN` directory remains. The run was on Qubes OS 4.3.2 inside QEMU/KVM. The full log is [`run11348.log`](run11348.log), and the disk check is in [`disk11348.log`](disk11348.log).

Issue: [QubesOS/qubes-issues#11348](https://github.com/QubesOS/qubes-issues/issues/11348). The fix, [QubesOS/qubes-core-admin#1005](https://github.com/QubesOS/qubes-core-admin/pull/1005), was merged on 12 December 2026. This run did not test the fix. The [record of that pull request](../QubesOS__qubes-core-admin__1005/README.md) does.

## Result

The dom0 package is the stock `qubes-core-dom0-4.3.53-1.fc41`. The disposable template has `memory=maxmem=999999`, so none of its disposables can start.

| Step | Result |
|---|---|
| start a disposable from that template, twice | both starts fail |
| list the disposables afterwards | two halted disposables remain |
| read `auto_cleanup` of each | `True` |
| look for each in `qubes.xml` | present |
| look at a leftover on disk, in a separate run | volumes listed, none exist, one empty directory |

- The start command is `qvm-run -p --dispvm=<dvm> true`. It fails with `QubesVMNotStartedError: Domain is powered off: 'disp6512'`, then `'disp6765'`.
- `qvm-ls --class DispVM` then lists both. Each is in state `Halted`, on that template.
- `qvm-prefs <disp> auto_cleanup` gives `True` for both. Both also have an entry in `/var/lib/qubes/qubes.xml`.
- The disk check is in [`disk11348.log`](disk11348.log), with the leftover `disp6271`. `qvm-volume list` shows root, private, volatile and kernel. `lvs qubes_dom0` has no `vm-disp6271-*`. `/var/lib/qubes/appvms/disp6271` exists and is empty.

These lines are from `run11348.log`:

```text
qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp6512'
rc=1
[...]
disp6512: auto_cleanup=True in qubes.xml: 1 volumes: 0
disp6765: auto_cleanup=True in qubes.xml: 1 volumes: 0
```

## How it was run

- The template is `fedora-44-xfce` instead of `fedora-41-xfce` from the issue, which is not installed. The `qvm-create` line from the issue was used otherwise unchanged.
- [`run11348.sh`](run11348.sh) checks the three package versions below before it starts, and it aborts on any other version. It checks them again at the end.
- Both scripts ran while holding the test system's package-swap lock. So no other test changed dom0 packages during the run.
- All test qubes, including the leftovers, were removed at the end of each script. The `removed ...` lines show it.

One header in `run11348.log` is just a label: `grep -c 'dispvm-of-...' qubes.xml -> template of each:`. The lines under it hold three values. They are the output of `qvm-prefs auto_cleanup`, a count of the qube's name in `qubes.xml`, and a count of LVM names from lvs.

## Environment

- Qubes OS 4.3.2 in QEMU/KVM with 12 GiB, dom0 kernel 6.18.64-1.qubes.fc41 and Xen 4.19.6.
- Stock dom0 packages: `qubes-core-dom0-4.3.53-1.fc41` and `qubes-core-admin-client-4.3.36-1.fc41`.
- Also stock: `qubes-core-qrexec-dom0-4.3.15-1.fc41`.
- KSM was off in dom0 and on in the host below it. Nothing here depends on timing or memory accounting.

## Files

- [`run11348.log`](run11348.log) and [`run11348.sh`](run11348.sh): the main run and its script.
- [`disk11348.log`](disk11348.log) and [`disk11348.sh`](disk11348.sh): the disk check and its script.

## Not covered

- The qrexec path from the issue, `qrexec-client-vm @dispvm:dvm-oom qubes.VMShell` from a qube. The caller qube did not boot within 120 s on this slow test system, so this path did not run.
- The fix. The end-to-end test of QubesOS/qubes-core-admin#1005 is in the record of that pull request, not here.
- An earlier attempt on the same system was cut short when another test swapped `qubes-core-dom0` in the middle of it. Its log is not used.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
