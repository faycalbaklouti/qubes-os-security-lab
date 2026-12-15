# Bring-up of the R4.4 development lab (u34 on aws4)

Nested lab, KSM on at L0. dom0 boot after the updates: `boot_id 1b18f194-5aac-4767-bac7-7fdd2aba80ce` (14 Dec 2026).
Full record: `dom0/EXP-U34/bringup.log` (second pass, settled system, 11:34-11:41 UTC).

| Check | Result |
|---|---|
| Release | `Qubes release 4.4.1 (Rdevel)`, `qubes-release-4.4-0.1.9` |
| Xen | 4.22.0, `xen-hypervisor-4.22.0-1.18.fc41` running (`xl info`), command line from grub with com1 |
| dom0 kernel | `6.18.66-2.qubes.33.fc41`; default VM kernel `6.18.66-2.33.fc41` |
| Core packages | `qubes-core-dom0-4.4.1-1.96`, `qubes-core-dom0-linux-4.4.1-1.30`, `qubes-core-qrexec-dom0-4.4.2-1.23`, `qubes-gui-daemon-4.4.0-1.14`, `python3-qubesadmin-4.4.3-1.64`, `qubes-usb-proxy-dom0-4.3.8-1.13` |
| Freshness | `qubes-dom0-update --enablerepo=qubes-dom0-current-testing --check-only`: `No new updates available`, exit 0 |
| Services | qubesd, qubes-qmemman, qubes-db-dom0, qubes-meminfo-writer-dom0, lightdm active |
| Templates | fedora-44-xfce (agent 4.4.2-1.42), debian-13-xfce (agent devel43), whonix-gateway-18, whonix-workstation-18 |
| sys-net | running (HVM), e1000e 00:03.0 attached by passthrough, `qrexec-ok` |
| sys-firewall | running (disposable of default-dvm), `qrexec-ok` |
| sys-usb | running (disposable, HVM), xHCI 00:04.0 attached (`no-strict-reset=True`), `qrexec-ok` |
| Network from an AppVM | `untrusted` -> sys-firewall -> sys-net: HTTPS to yum.qubes-os.org `200` 3/3 |
| Disposable | `qvm-run --dispvm=default-dvm` ran in the preloaded `disp1466` in 24 s, exit 0 |
| GUI on the lab's display | `screenshots/gui-qube-window.png`: whole dom0 screen (QMP screendump of the lab's VGA output), Xfce with the Qubes widgets, a terminal of `personal` with the yellow frame and `[personal]` title |

## What went wrong on the way (all recorded in the logs)

| Observation | Cause | What was done |
|---|---|---|
| Initial setup error dialog: `systemctl start qubes-vm@sys-usb.service` failed (`screenshots/fb-error-sys-usb-start.png`) | R4.4's default `qrexec_timeout` is 60 s; the nested HVM sys-usb took longer | lab fix: `qrexec_timeout` 600 for the system qubes, `default_qrexec_timeout` 600; sys-usb then started |
| `default_dispvm` was `None` after setup | initial setup stops at the first failing step; it skipped "start sys-whonix" and "set default_dispvm" (`ConfigureNetworkTask`, `CreateDefaultDVMTask` in `qubes-anaconda-addon` `d19b7de`) | applied `qubes-prefs default-dispvm default-dvm` by hand |
| com1 log empty, hvc1 getty silent | anaconda's own Xen command line ends in `console=none` (overrides `console=vga,com1`); the getty and sshd units enabled in `%post` were disabled again by the time of first boot | lab fixes in `labfix-u34.sh` |
| First bring-up pass right after the reboot (`bringup-pass1-early-boot.log`): qrexec to sys-net and sys-firewall timed out; the first `qvm-start untrusted` failed (`unable to add vif devices`, libxl rc -9 = timeout) while sys-firewall was still starting; the disposable took 341 s | timing: checks ran while the autostarted qubes were still booting, and no preloaded disposable was ready yet | second pass on the settled system: all checks passed (table above) |
| Whonix systemcheck window: `whonix_firewall failed to load!` | systemcheck ran during a 25 s reload of `whonix-firewall` (11:20:49-11:21:14); the service is `active (exited)`, log `Whonix firewall loaded.` | none needed |

The kickstart, install and first-boot screenshots are in `screenshots/`; the install console is `aws4/vm/install-serial.log`.
