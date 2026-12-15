# Lane E: lab freshness and new advisories (2026-12-12)

The lab is NOT fully at `latest + security-testing`, and dom0 is currently down. The only dom0 update
available was the QSB-129 kernel 6.18.66-2; it is in the RPM DB but its initramfs was never finished,
and dom0 is stuck at the LUKS prompt after another session hard-reset it (~11:50 UTC). This lane did not
reboot or reset anything.

## Versions (dom0, captured 06:53 UTC before any change; live = dom0 shell)

| Package | Version |
|---|---|
| xen-hypervisor (installed and running) | 4.19.6-7.fc41 (QSB-126 / XSA-543; running build "Fri Dec 4 04:44:15 UTC 2026") |
| kernel running | 6.18.64-1.qubes.fc41 (also after both resets) |
| kernel installed | 6.18.51-1, 6.18.64-1, and 6.18.66-2 (in RPM DB, %posttrans/dracut interrupted) |
| kernel-qubes-vm | 6.18.64-1 + 6.18.66-2 (VM kernel files built: "--> Done."); `default_kernel` still 6.18.64-1.fc41 |
| qubes-core-dom0 | 4.3.53-1 |
| qubes-core-dom0-linux | 4.3.26-1 |
| qubes-core-qrexec-dom0 | 4.3.15-1 |
| qubes-gui-daemon | 4.3.20-1 (QSB-127/128) |
| qubes-audio-daemon | 4.3.20-1 |
| qubes-db / qubes-db-dom0 | 4.3.3-1 (4.3.4 only in current-testing) |
| qubes-core-admin-client | 4.3.36-1 |
| qubes-desktop-linux-manager | 4.3.26-1 |
| qubes-manager | 4.3.25-1 |

Template side: fedora-44-xfce and debian-13-xfce have qubes-core-agent 4.3.48-1, qubes-gui-agent 4.3.21-1,
qubes-core-qrexec 4.3.15-1 (newest in current + security-testing; both templates updated, Qubes packages
unchanged, distro packages upgraded). whonix-gateway-18 is stale (core-agent 4.3.46-1, gui-agent 4.3.18-1,
core-qrexec 4.3.12-1) and whonix-workstation-18 could not be read or updated: Whonix updates go over Tor,
which never bootstraps behind the lab's QEMU SLiRP network. VM kernel in use: 6.18.64-1.

Reboot pending: yes. dom0 needs 6.18.66-2 (QSB-129) to take effect, and the kernel install must first be
completed (see "Needs fixing").

## What failed

1. `qubes-dom0-update -y --enablerepo=qubes-dom0-security-testing` failed 3/3 at the copy step:
   `qrexec-client-vm[...]: vchan_timeout.c:46: vchan connection timeout` /
   `'/usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates ...' failed with exit code 1!`
   (dom0 side: `qrexec-daemon: vchan_timeout.c:61: vchan connection error ... run_qrexec_to_dom0: qrexec
   connection timeout`, 14 times in `qrexec.sys-net.log` since 04:06 UTC; sys-net had been up ~22 h and the
   host load was 35-167). A try with `updatevm=sys-firewall` could not download (curl timeouts); updatevm
   was set back to `sys-net`.
2. Fallback install (`dom0-manual-install.sh`): RPMs copied from sys-net by dom0, SHA-256 equal to the copies
   downloaded on the AWS host, `rpm -K` signatures OK, `dnf --disablerepo='*' install` started 08:53 UTC.
   dracut for 6.18.66-2 was still running at ~11:40 UTC (host overload) when dom0 was hard-reset by another
   session (com1 log: no shutdown, straight to a new Xen boot; second reset ~12:12).
3. Template "before" snapshots hit the 120 s qrexec timeout (guest soft lockups under host load); retried with
   `qrexec_timeout` 900. whonix-workstation-18 failed even at 900 s. The "after" snapshot run was cut by the
   reset, so `templates-after.txt` is derived from the update logs, not captured.

## Needs fixing (orchestrator / lab owner)

- dom0 is waiting at systemd-cryptsetup (LUKS) since ~12:13 UTC; nobody is running `boot-qubes-vm.sh`'s
  auto-unlock. All live lanes are blocked until it is unlocked.
- After dom0 is up: finish the interrupted kernel install, e.g. `kernel-install add 6.18.66-2.qubes.fc41.x86_64
  /boot/vmlinuz-6.18.66-2.qubes.fc41.x86_64` (or `dracut -f --kver 6.18.66-2.qubes.fc41.x86_64` then
  `grub2-mkconfig -o /boot/grub2/grub.cfg`), check `rpm -V kernel-6.18.66-2.qubes.fc41`, then reboot when allowed.
  Do not boot 6.18.66-2 before its initramfs exists.
- Lab settings this lane changed and did not restore: `qrexec_timeout` 120 -> 900 on fedora-44-xfce,
  debian-13-xfce, whonix-gateway-18 and 1800 on whonix-workstation-18. Leftover: `/root/completion-20261212/rpms/`
  (145 MB) in dom0.

## New advisories (details: advisories-since.md)

- QSB-129 (11 Dec): XSA-544 + XSA-546, dom0 kernel 6.18.66-2 / 7.3.7-2 / 6.12.120-2. Covers tracker `01-HIGH`
  blkback UAF (#11315) and `00d` netback multicast race (#11328). Not #11329 (frontend items), #11325 or #11326.
- XSA-549/550/551 (11 Dec 20:40 UTC, after the tracker's last pass) match tracker items: XSA-549 = advisory
  `02/45` vIOAPIC MMIO straddle (`0012`); XSA-550 = #11327 `11327-03` (compat increase_reservation BUG);
  XSA-551 = #11327 `11327-05` (PV emulation NULL cpu_policy). All host DoS; credited upstream to AMD's scan /
  Anthropic OSS-Scanner. No Qubes Xen package with them yet (newest is 4.19.6-7); the Qubes XSA tracker
  doesn't list them yet. XSA-540/541 are embargoed until 15 Dec 12:00 UTC.

Evidence tier: live (lab dom0 shell) for versions and errors; read-only for advisories.
