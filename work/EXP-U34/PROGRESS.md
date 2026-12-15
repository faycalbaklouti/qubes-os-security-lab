# EXP-U34 progress notes (working file, newest last)

- 06:58 UTC attempt 1: unattended install of `Qubes-devel.202612061907-x86_64.iso` into `/srv/e2e/u34/vm/u34.qcow2` on aws4 (finished 09:46, attempt 1 then died on provider errors).
- 09:52 first boot (`boot-lab-r44dev.sh u34`); LUKS passphrase typed over QMP because com1 stayed silent.
- 09:55-10:31 graphical initial setup (QUBES OS spoke, Finish Configuration); templates installed; setup aborted at
  "Setup networking": `systemctl start qubes-vm@sys-usb.service` failed (R4.4 default `qrexec_timeout` 60 s, nested HVM boot slower).
  Skipped steps: start sys-whonix, `qubes-prefs default-dispvm default-dvm` (applied by hand 10:43).
- 10:36 lab fixes (`labfix-u34.sh`): hvc1 getty and lab-virtio-sshd re-enabled (both disabled after `%post`), `console=none`
  removed from the Xen command line so com1 works, `qrexec_timeout` 600 for sys-net/sys-usb/sys-firewall/sys-whonix,
  `default_qrexec_timeout` 600.
- 10:38-10:42 dom0 update from `rdevel/current-testing` (rc 0, 49 packages): xen 4.22.0-1.18, kernel 6.18.66-2.qubes.33,
  qubes-core-dom0 4.4.1-1.96, python3-qubesadmin 4.4.3-1.64, openssh-server.
- 10:44 LABMUX for u34: `ssh -F /srv/e2e/u34/vm/mux/ssh_config dom0`, user unit `dom0-mux@u34` on aws4.
- 10:45-10:58 template update (Qubes packages from the devel testing repos): fedora-44-xfce agent 4.4.2-1.42, gui-agent
  4.4.2-1.19; debian-13-xfce agent devel43, gui-agent devel19.
- 11:00 dom0 reboot: com1 now carries Xen/dom0 output, unlock-wait-r44dev.py typed the LUKS passphrase itself,
  dom0 ready after 172 s (boot_id 1b18f194-5aac-4767-bac7-7fdd2aba80ce), Xen 4.22.0-1.18, kernel 6.18.66-2.qubes.33.
- 11:02 bring-up checks running (`bringup-u34.sh`); dom0 desktop logged in over QMP (Xfce + Qubes widgets visible).
- Regression kit for R4.4 ready on aws2 in `/srv/lanes/EXP-U34/scratch/r44kit/` (lane names, installed = main).
- 11:41 bring-up pass 2 clean; 12:06-12:09 base image saved: /srv/e2e/base/base-r44dev-20261214.qcow2
  sha256 bba5bd4beff5cdb84ec065417e5159522a4083bb9e9114b6d6421305249eff1b; lab disk is now an overlay on it.
- 12:10-13:06 overlay boot under ~60% host CPU steal: first attempt hung (all vCPUs idle in Xen, no keyboard),
  second timed out in the initrd waiting for the LUKS disk (90 s), third booted with
  systemd.default_device_timeout_sec=900 systemd.default_timeout_start_sec=900 rd.timeout=0 typed in GRUB
  (dom0 ready after 678 s, boot_id d8fb6da3-e4e7-4b07-b7b4-7b2107b82a6d); timeouts made permanent in the overlay.
- sys-net (HVM) does not boot under this load (kernel stops at APIC setup); PVH test qubes boot in ~20 min each.
- 13:31 XSA check on the running hypervisor done (build ID match, changelog: no 524/525/535/543); #255 initramfs
  check done (no system.devices in either image, use_devicesfile=1, module-setup.sh = main).
- 13:43 firewall batch started (run-net-r44.sh: 1000, 999, 704, 710, 711, 705); 13:53 #546 started (case A reproduced);
  14:28 #193 and #198/#200 started; 14:32 dom0 chain started (254, 262, 545, 66, 1022, 715).
- Source facts so far: rpmdb of the R4.4 dom0 trusts the R4.3 release, R4.3 unstable and both community-template keys
  (relevant to core-admin-linux#254); R4.4 initramfs has no etc/lvm/devices/system.devices (core-admin-linux#255);
  xen 4.22.0-1.18 changelog lists XSA-523/515 only, SRPM check: XSA-524/525/535/543 fixes missing (EXP-U16 01).
