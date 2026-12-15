# qubes-gui-daemon#191: with the PR, a long or malformed `-p` list no longer aborts qubes-guid

The GUI daemon aborts when a dom0 user starts it with a list of 1000 property values or a list with an empty element, so that qube's windows never appear. With the pull request it sets all 1000 values and refuses the malformed list with a clear message. Both builds ran as installed RPMs in dom0 of Qubes OS 4.3.2 on physical hardware.

Only a dom0 user or script passes this option, so this is a robustness bug in dom0 and not a security issue. The full console log is [`t191.log`](t191.log).

Pull request: [QubesOS/qubes-gui-daemon#191](https://github.com/QubesOS/qubes-gui-daemon/pull/191), for issue [QubesOS/qubes-issues#11330](https://github.com/QubesOS/qubes-issues/issues/11330). The test used its head `c61820dec99913b896dd7e4c9efa5360d0129277` unchanged.

## Result

`qubes-guid -p NAME=c:v1,v2,...` sets an X11 CARDINAL property on every window of the qube. The Qubes tools use this option only for KDE, with string values (`s:`). Three arguments were tested with RPMs of the merge base `9d1dc96` and of the PR head `c61820de`.

### 1000 values: `_L2E_CARD=c:1,2,...,1000`

| Build | What happened |
|---|---|
| Merge base | `Fatal glibc error: malloc.c:2599 (sysmalloc): assertion failed`, core dump, exit 134, no window |
| PR head | window shown, `xprop` reads all 1000 values |

### Empty element: `_L2E_CARD=c:1,,2`

| Build | What happened |
|---|---|
| Merge base | `parse_cmdline_prop: Assertion 'i == nelements' failed`, core dump, exit 134 |
| PR head | `Invalid cardinal value in -p argument: ''`, exit 1 |

### Three values: `_L2E_CARD=c:7,8,9`

Both builds show the window, and `xprop` reads `7, 8, 9`.

On the merge base the 1000 values corrupt the heap and the empty element hits an `assert()`. Both abort `qubes-guid`. The lines are in [`trace-1-before.txt`](trace-1-before.txt) and [`trace-2-after.txt`](trace-2-after.txt).

With the PR build, a normal start by `qvm-start-daemon`, without the option, shows the qube's xterm with its frame ([`191-regression-gd191.png`](191-regression-gd191.png)).

## How the test was run

1. Both builds are RPMs made from `rpm_spec/gui-daemon.spec.in` in a Fedora 41 container with the Qubes R4.3 host repositories ([`rpmb.sh`](rpmb.sh)). The merge base `9d1dc9648e7f` became `qubes-gui-daemon-4.4.0-1.gdmb9d1.fc41`. The PR head became `qubes-gui-daemon-4.4.0-1.gd191.fc41`. The branch is based on `main`, version 4.4.0, which installs on the 4.3 dom0.
2. The build used `qubes-gui-common-devel` 4.4.0. That package was built from `qubes-gui-common` main `f8237f66`.
3. Each build was installed with `rpm -Uvh --oldpackage` over the stock `qubes-gui-daemon-4.3.20-1.fc41` set. [`pkg.sh`](pkg.sh) did this while holding the machine's package lock.
4. `qubes-guid` was started by hand as the desktop user. It got the arguments that `qvm-start-daemon` uses, plus `-f` and the option under test.
5. Afterwards the official 4.3.20 RPMs were reinstalled. Their RPM header SHA-256 matches what was installed before, and `rpm -V` is clean (end of `t191.log`).

## Environment

- Qubes OS 4.3.2 on physical hardware. Xen is `xen-hypervisor-4.19.6-7.fc41`, and `xl info` reports 4.19.6. The dom0 kernel is `6.18.64-1.qubes.fc41`.
- dom0 display: `xorg-x11-server-Xorg-21.1.23-3.fc41` with `xfwm4-4.18.0-4.fc41`.
- Test qube: a throwaway qube on the `fedora-44-xfce` template with `qubes-gui-agent-4.3.21-1.fc44` and no network.
- Kernel samepage merging (KSM) was off in dom0: `/sys/kernel/mm/ksm/run` = 0. Nothing in this test depends on timing or memory accounting.
- This run did not check the dom0 packages against the `current` and `security-testing` repositories.

## Files

- [`t191.log`](t191.log): the full console log, with package versions, binary hashes, every case and the restore.
- [`trace-1-before.txt`](trace-1-before.txt): the merge-base part of that log.
- [`trace-2-after.txt`](trace-2-after.txt): the part with the PR head.
- [`trace-3-regression.txt`](trace-3-regression.txt): the normal start and the restore. [`traces.md`](traces.md) holds the same three parts.
- `191-*.guid.log` in [this folder](./): the `qubes-guid` stderr of each case.
- [`t191.sh`](t191.sh): the test script.
- [`pkg.sh`](pkg.sh) and [`rpmb.sh`](rpmb.sh): the package install and the RPM build.
- [`lib.sh`](lib.sh): the shared helper in its current version. Its screen recording and qube shutdown parts were added after this run.

The screenshots show the full dom0 screen at 1024x768. Windows of other tests share this screen.

- [`191-gdmb9d1-valid.png`](191-gdmb9d1-valid.png): merge base, 1000 values. There is no window, because `qubes-guid` aborted.
- [`191-gd191-valid.png`](191-gd191-valid.png): PR head, 1000 values. The window is shown.
- [`191-gdmb9d1-empty.png`](191-gdmb9d1-empty.png) and [`191-gd191-empty.png`](191-gd191-empty.png): the empty element.
- [`191-gdmb9d1-small.png`](191-gdmb9d1-small.png) and [`191-gd191-small.png`](191-gd191-small.png): the three values.
- [`191-regression-gd191.png`](191-regression-gd191.png): the normal start with the PR build.

## Not covered

- Only dom0 `:0` with xfwm4 was tested. A KDE session was not, and KDE is the only in-tree user of `-p`, with `s:`.
- The heap corruption was observed as a glibc abort, not under ASan in dom0. The PR body has the ASan harness.

Models used: tests by Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
