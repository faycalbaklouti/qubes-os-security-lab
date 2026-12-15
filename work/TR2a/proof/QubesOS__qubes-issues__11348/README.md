# qubes-issues#11348: unnamed disposables left behind after a failed start, re-run 2026-12-12

Issue: https://github.com/QubesOS/qubes-issues/issues/11348 (fix: QubesOS/qubes-core-admin#1005).

The issue's steps on a stock Qubes OS 4.3.2 dom0 (`qubes-core-dom0-4.3.53-1.fc41`): every `qvm-run --dispvm=<dvm>`
that fails to start leaves a `Halted` `dispNNNN` with `auto_cleanup=True` in `qvm-ls` and `qubes.xml`. Its storage
volumes are listed by `qvm-volume list` but do not exist as LVM volumes; on disk only an empty
`/var/lib/qubes/appvms/dispNNNN` directory remains.

| Step | Result |
|---|---|
| `qvm-run -p --dispvm=e2e-tr2a-dvm-oom true`, twice (dvm has `memory=maxmem=999999`) | `QubesVMNotStartedError: Domain is powered off: 'disp6512'`, then `'disp6765'` |
| `qvm-ls --class DispVM` afterwards | `disp6512|DispVM|Halted|e2e-tr2a-dvm-oom`, `disp6765|DispVM|Halted|e2e-tr2a-dvm-oom` |
| `qvm-prefs <disp> auto_cleanup` / entry in `/var/lib/qubes/qubes.xml` | `True` / present (both) |
| what the leftover has on disk (`disk11348.log`, separate run, `disp6271`) | `qvm-volume list` shows root, private, volatile, kernel; `lvs qubes_dom0` has no `vm-disp6271-*`; `/var/lib/qubes/appvms/disp6271` exists and is empty |

## How it was run

- Nested lab: Qubes OS 4.3.2 in QEMU/KVM (dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6, 12 GiB), stock
  `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`,
  checked by `run11348.sh` before it starts (it aborts on any other version) and again at the end. Both scripts ran
  while holding the lab's package-swap lock, so no other test changed dom0 packages during the run. KSM was off in the
  lab dom0 and on in the host below it; nothing here depends on timing or memory accounting.
- Template `fedora-44-xfce` instead of the issue's `fedora-41-xfce` (not installed). The issue's `qvm-create` line was
  used otherwise unchanged. In `run11348.log` the header `grep -c 'dispvm-of-...' qubes.xml -> template of each:` is just
  a label; the lines under it are `qvm-prefs auto_cleanup`, a count of the qube's name in `qubes.xml` and a count of
  `lvs` names.
- All test qubes, including the leftovers, were removed at the end of each script (`removed ...` lines).

## Not covered

- The qrexec path from the issue (`qrexec-client-vm @dispvm:dvm-oom qubes.VMShell` from a qube): the caller qube
  `e2e-tr2a-c` did not boot within 120 s in the slow nested lab, so this path did not run.
- The fix: the end-to-end test of QubesOS/qubes-core-admin#1005 is in that PR's own record, not here.
- An earlier attempt on the same lab was cut short when another test swapped `qubes-core-dom0` in the middle of it; its
  log is not used.
