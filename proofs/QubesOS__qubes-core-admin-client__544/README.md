# qubes-core-admin-client#544: audio-only qvm-start-daemon in an AudioVM, live on bare-metal Qubes OS 4.3.2

Each start of an HVM qube that uses a separate audio qube showed a "Denied" notification in dom0. The daemon in the audio qube asked for a GUI feature of the HVM, which the audio qube's policy denies. With the PR, the audio-only daemon skips that call, and the notification no longer appears. With both builds, the audio qube started the audio process for the HVM, and it connected to its sink. The runs were on Qubes OS 4.3.2 on physical hardware, and the full console log is [`t544.log`](t544.log).

The audio qube was set up like `qvm.sys-audio`, with the service `audiovm` only and the formula's admin policy. On each start of the HVM, the stock `qvm-start-daemon` called `admin.vm.feature.CheckWithTemplate+gui`. The policy denied it, so dom0 logged the denial and showed the notification "Denied: admin.vm.feature.CheckWithTemplate+gui from <audiovm> to <qube>".

This page tested the head `9b36a8a3d863c0791b70cabcb91929a39e2519b4` of [QubesOS/qubes-core-admin-client#544](https://github.com/QubesOS/qubes-core-admin-client/pull/544). The pull request was later rebased and split into three commits. Its fix is byte-identical to the commit tested here, as the [record of that branch](../QubesOS__qubes-core-admin-client__544-rework/README.md) shows.

## Result

Each column shows the AudioVM's `python3-qubesadmin` build when the HVM started.

| Check | stock 4.3.36 | 4.3.36 + PR |
|---|---|---|
| GUI feature denials in the dom0 policy log | 1 | 0 |
| the "Denied" notification in dom0 | shown | not shown |
| the audio feature checks | allowed | allowed |
| the audio process for the HVM | started | started |

The policy log line has the form `CheckWithTemplate+gui ... denied`. The audio feature checks are `CheckWithTemplate+audio` / `+audio-model`. The audio process is `pacat-simple-vchan`, and with both builds it logged "Connected to device qubes-sink". The screen after each start is in [`544-stock-denied-notification.png`](544-stock-denied-notification.png) and [`544-pr-no-notification.png`](544-pr-no-notification.png).

## Setup

In the logs, the names of the test qubes begin with `e2e-`.

- The AudioVM is an AppVM on a clone of fedora-44-xfce. It has `qubes-audio-daemon-4.3.20-1.fc44` and `qubes-core-admin-client-4.3.36-1.fc44`. That is what `qvm.sys-audio-template` installs.
- The AudioVM has the service `audiovm` turned on with `qvm-service`, and no network.
- The dom0 policy is the 16 rules of `qvm/sys-audio.sls`, with the qube name replaced. `t544.log` shows them, and the file was removed afterwards.
- The test qube is an AppVM with `virt_mode=hvm`, which runs a stubdomain. Its `audiovm` is the AudioVM, and it has `guivm=dom0`.
- In the AudioVM, `qvm-start-daemon --watch --all -v` runs as the user `user`.
- The PR build was installed into the AudioVM's non-persistent root with `rpm -Uvh --oldpackage`, and the daemon was restarted.

## Builds

The PR is against main (4.4.3). Its `python3-qubesadmin` conflicts with `qubes-core-dom0 < 4.4.1`. So the PR's single commit was cherry-picked onto `release4.3`, which is v4.3.36.

- Only `qubesadmin/tests/tools/qvm_start_daemon.py` conflicted, and it was kept from `release4.3`.
- The backport commit is `28a45aca5377`, and its code diff is identical to the PR.

The RPMs for Fedora 44 were built from `rpm_spec/qubes-core-admin-client.spec.in` in a Fedora 44 container, with the Qubes R4.3 VM repositories. The result is `python3-qubesadmin-4.3.36-1.cacvm544.fc44`. The "before" side is the official `python3-qubesadmin-4.3.36-1.fc44` from the template.

## Environment

- Qubes OS 4.3.2 on physical hardware, with Xen `xen-hypervisor-4.19.6-7.fc41`.
- dom0 ran kernel `6.18.64-1.qubes.fc41` and `qubes-core-dom0-4.3.53`. Its `qubes-core-qrexec-dom0` was the stock package.
- KSM is off in this dom0. This functional test measures no timing or memory.
- Package freshness against `current` + `security-testing` was not checked.

## Files

- [`t544.log`](t544.log): the full console log, with the policy, the versions, both runs, the dom0 policy log lines and the logs of the AudioVM daemon.
- [`544-stock-denied-notification.png`](544-stock-denied-notification.png) and [`544-pr-no-notification.png`](544-pr-no-notification.png): the full dom0 screen, a few seconds after each HVM start. They are frames of the screen recording, and windows of other tests share the screen.
- `544-screen-recording-4x.mp4` and `.gif`: the whole dom0 screen during both runs, at 4x speed. The stock run comes first, with the notification at about 0:01, and the PR run starts at about 0:15.
- `trace-*.txt` and [`traces.md`](traces.md): the traces.
- [`t544.sh`](t544.sh) and [`lib.sh`](lib.sh): the test scripts.
- [`rpmb.sh`](rpmb.sh): the RPM build script, run in the container.

Two earlier attempts are not counted. In the first, the AudioVM template lacked `qubes-core-admin-client`, so there was no `qvm-start-daemon`. In the second, another test restarted qubesd and broke the stock run.

## Not covered

- A real `sys-audio` with a PCI sound card. The AudioVM here has no device and plays to its `qubes-sink`.
- A qube with both the GUI and the audio service, which the PR leaves unchanged.

Models used: tests by Claude Opus 5.5, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
