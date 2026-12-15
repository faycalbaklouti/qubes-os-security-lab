# QubesOS/qubes-issues#11371: a new disposable keeps the GUI and audio tags of the system defaults

This is the record of one run of the steps in [QubesOS/qubes-issues#11371](https://github.com/QubesOS/qubes-issues/issues/11371) on Qubes OS 4.3.2 with the stock `qubes-core-dom0` 4.3.53-1, on 14 Dec 2026.

## Result

The default GUI qube and the default audio qube of the system were dom0. A named disposable got the tags `guivm-dom0` and `audiovm-dom0` in both cases. In case 1 its disposable template used no GUI or audio qube, in case 2 another qube.

| Disposable template | Tags of the template | Tags of its new disposable |
|---|---|---|
| Case 1: `guivm` and `audiovm` empty | `created-by-dom0` | `audiovm-dom0`, `created-by-dom0`, `guivm-dom0` |
| Case 2: `guivm` and `audiovm` set to the qube `tags-gui` | `audiovm-tags-gui`, `created-by-dom0`, `guivm-tags-gui` | `audiovm-dom0`, `audiovm-tags-gui`, `created-by-dom0`, `guivm-dom0`, `guivm-tags-gui` |

In both cases the `guivm` and `audiovm` properties of the disposable had the values of its disposable template. Only the tags were wrong.

## What ran

`steps.sh` holds the commands and `run.log` their complete output, written by the script itself. The qubes of this run:

- `tags-dvm`: the disposable template
- `tags-disp` and `tags-disp2`: the named disposables
- `tags-gui`: an ordinary qube that stands in for a GUI and audio qube

All four were created for this run, never started, and removed at its end. The last command counts the qubes left over. It prints 0, and `grep -c` then exits with status 1, which the log shows as `[rc=1]`.

## Environment

- Qubes OS 4.3.2 (R4.3), `qubes-core-dom0` 4.3.53-1, `qubes-core-admin-client` 4.3.36-1, Xen 4.19.6, dom0 kernel 6.18.66-2. The system runs in a virtual machine.
- Before the run, `rpm -V qubes-core-dom0` reported one difference, the mode of `/var/run/qubes`.
- KSM (kernel samepage merging of memory) was off in dom0 and on in the host that runs the virtual machine. This result doesn't depend on memory sharing or timing.

## Not covered

- A system whose default GUI or audio qube is not dom0, for example one with `sys-gui` or `sys-audio`.
- Unnamed and preloaded disposables. The test of the proposed fix, [QubesOS/qubes-core-admin#1014](https://github.com/QubesOS/qubes-core-admin/pull/1014), covers unnamed ones on the main branch.
- Any qrexec call that a policy rule allows through one of these tags.

Models used: testing by Claude Fable 5.2, text by Claude Fable 5.2.
