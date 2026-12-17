# PLAN: QubesOS/qubes-core-admin-linux#253, "dom0: raise default xen_gntalloc limit to 65536 pages [bug:mid]"

Written by Claude Opus 5.5 as the code author, applying the rules of 14 Dec 2026 (Fable 5.2 unavailable, writer gate chose Opus 5.5).

## Problem
dom0 loads `xen_gntalloc` with Linux's default limit of 1024 pages. Each dom0-to-qube qrexec-client data vchan holds 33 of them and each running qube's qubesdb-daemon 3, so about 31 concurrent dom0-to-qube calls fill the pool, after which new qubes and new dom0-to-qube calls fail. Our issue QubesOS/qubes-issues#11373 (open, P: default, "needs diagnosis") shows a clockvm that never answers `qubes.GetDate` filling it; no user has reported hitting the limit, and the effect is availability only.

PR today: one commit 6b501059 on f2120f6, 4 files, 150 insertions, merges cleanly with main 2532b67: `/usr/lib/modprobe.d/00-qubes-xen-gntalloc.conf` (`limit=65536`), a udev rule raising 1024 to 65536 on the module add event, a `%post` sysfs write, spec lines, and `vmupdate/tests/test_dom0_gntalloc.py` (130 lines that grep the conf file, the rule and the spec, and run the `%post` snippet against temp files). No trailer. No review; only the Codecov comment.

## Owner note (C1.2)
1. Owner of the value: dom0's module configuration. This repository ships dom0 modprobe config (`vaio-fixes/snd-hda-intel-sony-vaio.conf`) and dom0 udev rules; in qubes, qubes-gui-agent-linux (`qubes-gui-agent-pre.sh`) and the stubdomain (`rootfs/init`) each write the limit once at start (2^30).
2. Cause of #11373 is elsewhere: `qubes.GetDate` and `qvm-sync-clock` wait forever. Our QubesOS/qubes-core-admin#1016 (a revision queued on 15 Dec) makes both stop waiting after 20 s.
3. Places this PR sets the one value: three (modprobe.d, udev, `%post`), plus a test file in `vmupdate/tests`, which tests the updater (the guide: udev, dracut and packaging changes have no unit tests and are tested on a real dom0).

## Options
A. Keep as is; fix the commit message only (style-check: `dom0:` is not a prefix this repository uses, a 73-character line). Leaves one value set from three places (C3.7) and 130 test lines that restate the config (C4.5).
B. Shrink to one place: only the modprobe.d file and its two spec lines (about 6 lines); no udev rule, no `%post`, no test file. Takes effect after the next initramfs rebuild (each dom0 kernel install) and reboot. Needs a new end-to-end run with an initramfs rebuild and a dom0 reboot, which the 12 Dec run did not do.
C. Withdraw: close the PR with one short comment; the patch and the 12 Dec proof stay in our tracker.

## Maintainers' preference (evidence)
- User-reported problems before findings from code analysis (marmarek, qubes-devel, http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html); nobody reported this one.
- Fix the cause, not the symptom: "Passing this option will only hide the symptom, but not solve the actual issue." ([#201](https://github.com/QubesOS/qubes-core-admin-linux/pull/201)); the cause has its own PR (#1016).
- Mostly theoretical fixes go under low priority ([desktop-linux-manager#363](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363#issuecomment-7552501856)); "please do not open minor pull request, as you are basically doing denial of service on our review" ([vmm-xen#230](https://github.com/QubesOS/qubes-vmm-xen/pull/230#issuecomment-7637522476)).
- Availability only: the attacker is a compromised clockvm (sys-net by default); Qubes does not count denial of service as a security issue.
- My recommendation: C. If the council finds evidence that maintainers want the higher default now, B; A in no case.

## Must keep working (if B)
dom0 boot with hostonly and no-hostonly initramfs; qubes start; qrexec calls both ways; an admin's own `options xen_gntalloc limit=` in /etc/modprobe.d still wins.
