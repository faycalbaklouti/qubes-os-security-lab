# perf2 bare-metal Qubes host (shared brief for every test lane)

## The machine
- OVH dedicated server RISE-1, datacenter rbx8, public IPv4 <host-ip>, rented 2026-12-10 for the perf review's
  real-hardware tests (paid month to 2027-01-10, renewal manual, terminates then).
- Board GIGABYTE MX33-BS1-V1 (BIOS F14), Intel Xeon E-2386G (6 cores; Xen runs with the Qubes default `smt=off`, so 6 CPUs),
  32 GiB DDR4 ECC, 2x Samsung PM9A1 512 GB NVMe (Qubes on the disk with serial ending W107202, which dom0 currently names
  nvme1n1; the other NVMe is empty and unused), Intel X550 10 GbE (enp3s0f0 is the uplink), ASPEED AST2500 BMC VGA.
- UEFI boot via OVH iPXE -> `\efi\qubes\grubx64.efi`. VT-d with interrupt remapping, EPT/HAP.
- This is bare metal: Xen runs directly on the hardware (no nested virtualization). Label results "REAL HW (bare metal,
  rented server)". It is a server board, not a laptop or desktop: no real GPU (dom0 X draws on the BMC VGA), no S3 suspend.

## Software (verify before each lane with `rpm -q`, `xl info`, `uname -r`)
- Qubes OS R4.3.2 installed from the ISO, then dom0 updated 2026-12-10 to current + security-testing: Xen 4.19.6-7,
  dom0 kernel 6.18.64-1.qubes.fc41, qubes-core-dom0 4.3.53, qubes-gui-daemon 4.3.20. VM kernel default 6.18.64-1.fc41.
- Template fedora-44-xfce updated to current + security-testing (log: dom0 /root/perf2bm/template-update-fedora-44-xfce.log;
  wait until `systemctl is-active perf2bm-tplupdate` is inactive and /root/perf2bm/tplupdate.out shows TEMPLATE_UPDATE_RC=0).
- Qubes: dom0, fedora-44-xfce, default-dvm (disposable template, default_dispvm). No sys-net/sys-firewall/sys-usb:
  the NIC stays in dom0, so qubes have no network (netvm none). default_pool vm-pool (LVM thin, ~384 GiB).
- Lab deviations from a stock install: no disk encryption; NetworkManager + sshd in dom0 with root key login;
  generic initramfs; serial console (Xen com1, dom0 hvc0); lightdm autologin of `user` (an XFCE session runs on seat0).

## Access
- From the AWS lab host (ssh alias `aws`), as ubuntu:
  `ssh -i /srv/qubes-lab/runs/perf2-bm-20261210/install/secrets/perf2bm-push -o IdentitiesOnly=yes -o UserKnownHostsFile=/srv/qubes-lab/runs/perf2-bm-20261210/install/secrets/known_hosts.dom0 root@<host-ip>`
  (dom0 root). SSH to port 22 is only allowed from the AWS host and the workstation (OVH network firewall).
- The server reboots back into Qubes on its own (`systemctl reboot`, about 2 minutes). Never change GRUB, Xen, the dom0
  kernel package set, firmware/BIOS settings or the OVH boot settings.

## Rules for every lane
- One lane at a time owns the host; do not start measurements while another lane's qubes or swaps are active
  (`qvm-ls --running` must show only dom0 and what you started).
- Record exact versions and sha256 of anything you install or swap; restore the host to stock at the end and prove it
  (`rpm -V` on swapped packages, stock services running, your throwaway qubes removed, `qvm-ls` back to the list above).
- Raw logs and results stay on AWS under /srv/qubes-lab/runs/perf2-bm-20261210/<lane>/. Write RESULTS.md (plain English,
  tables, run counts and min-max spreads, what it does and does not show) and HANDOFF.md there.
- Evidence tiers stay distinct; nothing here is published by you. No git push, PR, issue or comment. Never touch other
  projects' machines (AWS Alutd*, virtgpu-*, expansion-*, qubes-4.3.2-live, OVH ovhamd/ovhgpu).

## dom0 screen saver (found 2026-12-10)
- The dom0 autologin XFCE session runs xfce4-screensaver, xss-lock and xfce4-power-manager. After about 5 minutes idle
  the screen saver blanks the screen (it does not lock it); it was active from 11:36:44 UTC through the whole first GUI run
  (confirmed by the GUI rerun, 2026-12-10 16:35-16:48). `pgrep` needs `-f` (process names are cut
  to 15 characters); `xset s off -dpms` does NOT deactivate xfce4-screensaver.
- Any lane that reads the dom0 screen or times window appearance: record the screen-saver state
  (`xfce4-screensaver-command --query` on the session bus, loginctl LockedHint), deactivate it, prove the root grab shows
  more than one colour, and restore it afterwards (list it in the restore proof).
- How the GUI rerun kept it off: `xfce4-screensaver-command --deactivate`, then `--poke` every 30 s for the whole test (the
  `org.freedesktop.ScreenSaver` inhibit is not available on this session bus); its restore put the screen saver back as
  found (same pids). The GUI kit's `kit/dom0/preflight.sh` reports the screen-saver state.
