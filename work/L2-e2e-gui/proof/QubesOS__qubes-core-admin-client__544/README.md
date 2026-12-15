# qubes-core-admin-client#544: audio-only qvm-start-daemon in an AudioVM, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/544, head `9b36a8a3d863c0791b70cabcb91929a39e2519b4`.

In an AudioVM set up like `qvm.sys-audio` (service `audiovm` only, the formula's admin policy), starting an HVM qube that uses this AudioVM makes the stock `qvm-start-daemon` call `admin.vm.feature.CheckWithTemplate+gui`. The policy denies it, dom0 logs the denial and shows a "Denied: admin.vm.feature.CheckWithTemplate+gui from <audiovm> to <qube>" notification on every such start. With the PR, the audio-only daemon skips that call. Audio still works in both cases: the AudioVM starts `pacat-simple-vchan` for the HVM and connects it to its sink.

| HVM qube `e2e-l2-hvm` started (audiovm = `e2e-l2-saud`) | stock `python3-qubesadmin` 4.3.36 in the AudioVM | 4.3.36 + this PR |
|---|---|---|
| dom0 policy log: `CheckWithTemplate+gui ... denied` | 1 | 0 |
| dom0 notification "Denied: admin.vm.feature.CheckWithTemplate+gui" | shown (`544-stock-denied-notification.png`) | not shown (`544-pr-no-notification.png`) |
| `CheckWithTemplate+audio` / `+audio-model` | allowed | allowed |
| `pacat-simple-vchan` for the HVM in the AudioVM | started, "Connected to device qubes-sink" | started, "Connected to device qubes-sink" |

## Setup

- AudioVM `e2e-l2-saud`: AppVM on a clone of fedora-44-xfce with `qubes-audio-daemon-4.3.20-1.fc44` and `qubes-core-admin-client-4.3.36-1.fc44` (what `qvm.sys-audio-template` installs), `qvm-service e2e-l2-saud audiovm on`, no network.
- dom0 policy: the 16 rules of `qvm/sys-audio.sls` with the qube name replaced, in `/etc/qubes/policy.d/29-e2e-l2.policy` (shown in `t544.log`, removed afterwards).
- Test qube `e2e-l2-hvm`: AppVM, `virt_mode=hvm` (stubdomain), `audiovm=e2e-l2-saud`, `guivm=dom0`.
- In the AudioVM, `qvm-start-daemon --watch --all -v` runs as `user` (enabled services: `audiovm` only). The PR build was installed into the AudioVM's root with `rpm -Uvh --oldpackage` (non-persistent AppVM root), and the daemon restarted.

## Builds

The PR is against `main` (4.4.3), whose `python3-qubesadmin` conflicts with `qubes-core-dom0 < 4.4.1`. The PR's single commit was cherry-picked onto `release4.3` (= v4.3.36): the code hunk applied unchanged, only `qubesadmin/tests/tools/qvm_start_daemon.py` conflicted and was kept from `release4.3` (backport commit `28a45aca5377`, code diff identical to the PR). RPMs for Fedora 44 were built from `rpm_spec/qubes-core-admin-client.spec.in` in a Fedora 44 container with the Qubes R4.3 VM repositories (`python3-qubesadmin-4.3.36-1.cacvm544.fc44`). The "before" side is the official `python3-qubesadmin-4.3.36-1.fc44` from the template.

## Environment

Bare-metal Qubes OS 4.3.2, Xen `xen-hypervisor-4.19.6-7.fc41`, dom0 kernel `6.18.64-1.qubes.fc41`, `qubes-core-dom0-4.3.53`, `qubes-core-qrexec-dom0` stock. KSM is off in this dom0. Package freshness against `current` + `security-testing` was not checked.

## Files

- `t544.log`: full console log (policy, versions, both runs, dom0 policy log lines, the AudioVM daemon logs).
- `544-stock-denied-notification.png`, `544-pr-no-notification.png`: full dom0 screen, a few seconds after each HVM start (frames of the screen recording; other test lanes' windows share the screen).
- `544-screen-recording-4x.mp4` / `.gif`: the whole dom0 screen during both runs at 4x speed (stock run first, notification at about 0:01; the PR run starts at about 0:15).
- `trace-*.txt`, `traces.md`; scripts `t544.sh`, `lib.sh`, `rpmb.sh`.
- Two earlier attempts are not counted: the first AudioVM template lacked `qubes-core-admin-client` (no `qvm-start-daemon`), and in the second a concurrent qubesd restart from another test broke the stock half.

## Not covered

- A real `sys-audio` with a PCI sound card; the AudioVM here has no device and plays to its `qubes-sink`.
- A combined GUI+audio qube (both services), which the PR leaves unchanged.
