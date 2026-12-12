# qubes-gui-daemon#191: `-p PROP=c:...` parsing, live on bare-metal Qubes OS 4.3.2

PR: https://github.com/QubesOS/qubes-gui-daemon/pull/191, head `c61820dec99913b896dd7e4c9efa5360d0129277` (tested unchanged).

`qubes-guid -p NAME=c:v1,v2,...` sets an X11 CARDINAL property on every window of the qube. Only a dom0 user or script passes `-p` (qvm-start-daemon itself only uses `-p` with `s:` for KDE), so this is a dom0-local robustness bug, not a security issue. On the PR's merge base, a list of 1000 values corrupts the heap and an empty element hits an `assert()`; both abort `qubes-guid`, so the qube's windows never appear. With the PR, 1000 values are set correctly and a bad list is refused with a clear message.

| `-p` argument | Merge base `9d1dc96` (RPM) | PR head `c61820de` (RPM) |
|---|---|---|
| `_L2E_CARD=c:1,2,...,1000` | `Fatal glibc error: malloc.c:2599 (sysmalloc): assertion failed`, core dump, exit 134, no window | window shown, `xprop` reads all 1000 values |
| `_L2E_CARD=c:1,,2` | `parse_cmdline_prop: Assertion 'i == nelements' failed`, core dump, exit 134 | `Invalid cardinal value in -p argument: ''`, exit 1 |
| `_L2E_CARD=c:7,8,9` | window shown, `7, 8, 9` | window shown, `7, 8, 9` |

Regression: with the PR build, `qubes-guid` started the normal way by `qvm-start-daemon` (no `-p`) shows the qube's xterm with its frame (`191-regression-gd191.png`).

## Environment

- Bare-metal Qubes OS 4.3.2, Xen `xen-hypervisor-4.19.6-7.fc41` (`xl info`: 4.19.6), dom0 kernel `6.18.64-1.qubes.fc41`, `xorg-x11-server-Xorg-21.1.23-3.fc41`, `xfwm4-4.18.0-4.fc41`. KSM is off in this dom0 (`/sys/kernel/mm/ksm/run` = 0).
- Throwaway qube `e2e-l2-app` (fedora-44-xfce, `qubes-gui-agent-4.3.21-1.fc44`, no network).
- Package freshness against `current` + `security-testing` was not checked in this run.

## How the builds were made and installed

- Both builds are RPMs from the repository's own `rpm_spec/gui-daemon.spec.in`, built in a Fedora 41 container with the Qubes R4.3 host repositories (`rpmb.sh`): merge base `9d1dc9648e7f` as `qubes-gui-daemon-4.4.0-1.gdmb9d1.fc41` and the PR head as `qubes-gui-daemon-4.4.0-1.gd191.fc41` (the branch is based on `main`, version 4.4.0, which installs on the 4.3 dom0). `qubes-gui-common-devel` 4.4.0 was built from `qubes-gui-common` main `f8237f66`.
- Each build was installed with `rpm -Uvh --oldpackage` over the stock `qubes-gui-daemon-4.3.20-1.fc41` set (`pkg.sh`), under the host's lock. Afterwards the official 4.3.20 RPMs were reinstalled; their RPM header SHA-256 matches what was installed before, and `rpm -V` is clean (end of `t191.log`).
- `qubes-guid` was started by hand as the desktop user with the same arguments `qvm-start-daemon` uses, plus `-f` and the `-p` option under test.

## Files

- `t191.log`: the full console log (package versions, binary hashes, every case, restore).
- `191-*.guid.log`: `qubes-guid` stderr per case.
- Screenshots (full dom0 screen, 1024x768): `191-gdmb9d1-valid.png` (no window: guid aborted), `191-gd191-valid.png` (window shown), `191-gdmb9d1-empty.png`, `191-gd191-empty.png`, `191-gdmb9d1-small.png`, `191-gd191-small.png`, `191-regression-gd191.png`. Other test lanes' windows share this screen.
- Scripts: `t191.sh`, `lib.sh` (the lane's current helper; its screen-recording and qube-shutdown parts were added after this run), `pkg.sh`, `rpmb.sh`.
- Before/after/regression excerpts of `t191.log`: `trace-1-before.txt`, `trace-2-after.txt`, `trace-3-regression.txt` (also in `traces.md`).

## Not covered

- Only dom0 `:0` with xfwm4; no KDE session (the only in-tree `-p` user, with `s:`).
- The heap corruption was observed as a glibc abort, not under ASan in dom0 (the PR body has the ASan harness).
