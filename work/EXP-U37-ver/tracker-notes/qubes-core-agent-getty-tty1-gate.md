# qubes-core-agent: the `getty@tty` service switch does not gate the tty1 login prompt

Proposed tracker note (internal draft by the EXP-U37-ver verifier, Claude Opus 5.5). Non-security on its own, so it stays in the tracker. Found while verifying EXP-U37-04.

## What it is

qubes-core-agent-linux ships `vm-systemd/getty@tty.service.d/30_qubes.conf` with `ConditionPathExists=/var/run/qubes-service/getty@tty`, installs it as `/usr/lib/systemd/system/getty@tty.service.d/` (`debian/qubes-core-agent.install:94`, `rpm_spec/core-agent.spec.in:1267`), and advertises the service (`10-qubes-core-agent-features.sh:135`). So the intent is that VT gettys run only when the qube has the `getty@tty` service on.

systemd applies that directory only to a unit named `getty@tty.service`. The real unit is `getty@tty1.service`, which reads `getty@tty1.service.d/` and the template's `getty@.service.d/`, so the gate never applies. Debian and Fedora enable `getty@tty1` by default, and every kernel with `CONFIG_VT=y` has `/dev/tty0`. So a login prompt runs on tty1 in every such qube.

## Evidence

| Check | Result | Log |
|---|---|---|
| shipped `debian-13-minimal` 4.3.0-202607181310, read offline | `getty@tty1.service` in `getty.target.wants`; the drop-in only under `getty@tty.service.d` | `EXP-U37-ver/logs/lab/template-debian-13-minimal-offline.log` |
| live in a `debian-13-xfce` qube (nested lab) | `systemctl cat getty@tty1.service` shows only systemd's `getty@.service`; `/run/qubes-service/` has no `getty@tty`; `getty@tty1: active` | `EXP-U37-ver/logs/lab/f04b.log` |

## Why it matters little alone

tty1 only takes input from a keyboard attached to the qube, and attaching a USB device to a qube already means trusting it there. Combined with a tool that attaches untrusted devices automatically (EXP-U37-04, SecureDrop Workstation), the always-on prompt gives a keyboard on the device a login. The `user` account has a blank password by design once qubes-core-agent has been upgraded once (`debian/qubes-core-agent.preinst`, qubes-issues#1130), and Debian's `pam_unix.so nullok` accepts it. No existing qubes-issues report was found (search "getty", 15 Dec). A fix would rename the drop-in directory to `getty@.service.d` or `getty@tty1.service.d`, which only Qubes maintainers can weigh against current behaviour.
