# qubes-issues#11378: the steps of the issue, run as written

qrexec stops loading its policy, and refuses calls from qubes, once a qube registers an argument for a service name that contains a plus sign. This folder holds one run of the steps from [QubesOS/qubes-issues#11378](https://github.com/QubesOS/qubes-issues/issues/11378) on stock Qubes OS 4.3.2, made on 14 Dec 2026.

## Result

| Step | Output |
|---|---|
| 3: register `KEY1` for `test.Service` | `exit=0`; the new file is `-rw------- user:user` |
| 5: call `qubes.GetDate`, then register `KEY2` for `test.Service+x` | the date and `exit=0`; the registration gives `exit=0` and adds `test.Service+x +KEY2 frontend backend allow` to the file |
| 6: call `qubes.GetDate` again | `Request refused`, `exit=126` |
| after removing both policy files | the date and `exit=0` |

For the refused call, the policy daemon logs `service 'test.Service+x' contains invalid characters: ('+',)`. On the same system the policy files that packages install have mode 664 or 644 (`policy-file-modes.txt`).

## What ran

The commands are the ones in the issue, run as the dom0 user in the order of `steps.txt`. `runsteps.sh` prints each command and then runs it. The recovery removes both policy files and calls the time service again. It is in `steps-after.txt` and `after.log`.

The log marks the lines that are not part of the steps. Each new qube got `qrexec_timeout 1800` before its first start, because qubes start slowly in this test system. After step 6 the log shows the last lines of the policy daemon's journal and of `policy-register.log`, and a parse of the whole policy.

## Environment

- Qubes OS 4.3.2 (R4.3) in a virtual machine under KVM, used only by these tests. Memory merging (KSM) is on in the host. Nothing here depends on memory or fine timing.
- dom0: `qubes-core-qrexec-dom0` 4.3.15-1.fc41, `qubes-core-dom0` 4.3.53-1.fc41, Xen 4.19.6, kernel 6.18.64-1.qubes.fc41.
- Qubes: two new AppVMs on the default template `fedora-44-xfce`.

## Not covered

- The default policy, which denies `policy.RegisterArgument`: the steps add their own rule first.
- The fix, [QubesOS/qubes-core-qrexec#262](https://github.com/QubesOS/qubes-core-qrexec/pull/262).

## Files

- `steps.txt` and `steps-after.txt`: the commands, plus the one setup line.
- `runsteps.sh`: the runner.
- `run.log` and `after.log`: the commands and their output.
- `policy-file-modes.txt`: the modes of the packaged policy files.

Models used: finding by unknown, verification by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
