# OPS-LAB-REBOOT: main nested lab rebooted onto kernel 6.18.66-2

The main nested Qubes OS 4.3.2 lab on `aws` was rebooted from inside dom0 at 21:57 UTC on 12 Dec 2026.
dom0 now runs `6.18.66-2.qubes.fc41.x86_64` on Xen 4.19.6, with boot_id
`bc0c5942-3438-4f30-a797-90a308f0e0b7`. sys-net is no longer pinned to 6.18.64-1, and sys-net and
sys-firewall both run the 6.18.66-2 VM kernel. Both ways into dom0 work (the hvc1 console and SSH through
the LABMUX master). `rpm -Va` gives the same 43 lines as before the reboot.

sys-net reaches the internet (HTTPS `200`). sys-firewall could resolve names but couldn't open TCP
connections (22:05 and 23:30), and lanes E and D4-qw saw the same before the reboot. Turning off TX
scatter-gather on sys-net's uplink made it work: after `ethtool -K eth0 sg off` in sys-net (about 00:17 on
13 Dec), 5 of 5 HTTPS tries from sys-firewall got `200`. This is the lab-only problem INFRA-e2e1 found in
lab2 and lab3. The change is runtime only, so a sys-net restart loses it (open item 1).

The lab is very slow at the moment because the `aws` host is overloaded: load 30-40 on 16 vCPUs, 0% idle,
and KSM on at L0. In dom0 a bare `bash -c true` took 5.5 s, and sourcing root's `.bashrc` took 141 s. A
single mux login took 54-102 s, three at once up to 217 s, and many qrexec calls into the qubes timed out.

All times are UTC (12-13 Dec 2026). Numbers in the Evidence column are the file prefixes in this directory.

## Results

| Check | Result | Evidence |
|---|---|---|
| dom0 kernel and boot | `6.18.66-2.qubes.fc41.x86_64`, boot_id `bc0c5942-...`; first journal entry 21:59:14. The previous boot (`7f0f933a-...`) ran 6.18.64-1 and ended at 21:57:52. | 31, 32, 33 |
| Clean reboot | Orderly systemd shutdown. `qubes-core.service` stopped from 21:57:33 to 21:57:49, and in that window sys-firewall shut down at 21:57:38 and sys-net at 21:57:45, each after `systemd-shutdown` synced and detached its disks. qubesd stopped at 21:57:49-50. The 545 journal lines after 21:57 have no `timed out`, `killing process`, `SIGKILL` or `failed to stop` (the only matches of the search are systemd-shutdown keeping the hardware watchdog armed, which is normal). On the serial console the root filesystem was unmounted, then `reboot: Restarting system`. One oddity: qmemmand logged a Python traceback ending in `xen.lowlevel.xs.Error: (22, 'Invalid argument')` at 21:57:50, in the second its unit was stopped; systemd still reported `Deactivated successfully`. | 33, 71, 13 |
| No reset, no QEMU restart | The QEMU process is the same one (PID 3815263, started Dec 11 09:57:05), and so are its three chardev sockets. The reboot script used QMP only for `send-key` and `screendump`. | 30, 10 |
| GRUB default | `saved_entry=640e57badaf24c83868895f26d38b8bf-6.18.66-2.qubes.fc41.x86_64`. 6.18.64-1 and 6.18.51-1 are still installed. | 33 |
| sys-net kernel pin | Removed. `qvm-prefs` shows `kernel D 6.18.66-2.fc41` (D = default) for sys-net, sys-firewall, sys-usb and sys-whonix. `default_kernel` is `6.18.66-2.fc41`; `clockvm` is still `sys-net`. | 33 |
| hvc1 path (`dom0-exec-locked.sh`) | Works: returned the new boot_id and `6.18.66-2`, rc=0. It answered again at 00:25 and 00:32 on 13 Dec with the same boot_id and kernel. | 31, 70, 71 |
| SSH mux (virtio-serial) | Works: `Master running (pid=1326612)`, `MUX_OK` with the new boot_id, three concurrent logins all rc=0. It's slow under the current load: one login took 102 s and three at once 191-217 s. Five at once didn't finish within a 120 s limit. The final login, at 00:25 on 13 Dec, took 54 s (rc=0). | 32, 40, 70 |
| sys-net (HVM) | Running, `uname -r` inside is `6.18.66-2.qubes.fc41.x86_64`. HTTPS to deb.debian.org over IPv4: `http=200`. IPv6 has no working route out of the lab (`curl -6` rc=7). | 33, 71 |
| sys-net start | The first start missed the 120 s qrexec timeout. Its console stopped after `APIC: Switch to symmetric I/O mode setup` at 22:01:00, and qubesd gave up at 22:02:31. qubesd started it again at 22:02:42. That boot got past the same line at 10.3 s and reached multi-user.target at 32 s by the kernel clock. `qubes-vm@sys-net.service` finished at 22:03:47. | 41, 50 |
| sys-firewall (PVH) | Running on 6.18.66-2 since 22:04:26, `is-system-running: running`. DNS works (`getent` in 1.0 s), but `curl -4 https://deb.debian.org/` gave `Connection timed out after 20201 milliseconds` at 23:30 (and `curl-fail` at 22:05). The three tries planned right before the SG change didn't run, because their qrexec calls timed out. After SG was turned off in sys-net, 5 of 5 tries got `http=200` (00:18-00:22 on 13 Dec). | 00, 33, 41, 50, 71 |
| rpm -Va baseline | 43 lines before (written 21:56:04) and after (22:07:13). The files are identical, sha256 `d430198c6fc6d261879e3aa951e46b266a8b6d2f500b8228e555c3d04214bcbd`. | 33, 34, 35 |
| Lab lock | Nobody holds `/root/e2e/LOCK`. The last `SWAP.log` entry (18:12:47, lane L4) put back the stock `qubes-core-dom0`. | 33 |

## What this session changed in the lab

Only one thing: at about 00:17 on 13 Dec it ran `ethtool -K eth0 sg off` in sys-net (`50`). That is a
runtime setting: no file was written, and `ethtool -K eth0 sg on` undoes it, as does a sys-net restart.
At 00:25 sys-net still had domain ID 5, the same as at 23:29, so it hadn't restarted and the setting was
still on (`33`, `70`). Nothing else in dom0 or the qubes was changed. Apart from `dom0-sgfix.sh`, the
scripts in `scripts/` that ran in dom0 only read state. The ones that ran through the mux were copied to
`/root/e2e/` for the run and deleted afterwards, and the transient unit that ran the last two is gone.

## Open items for the orchestrator

1. sys-firewall's internet access now depends on that runtime setting, which a sys-net restart loses.
   sys-net's uplink in this lab is a Xen vif (`driver: vif`), and it had TX scatter-gather on (`50`).
   INFRA-e2e1 found that this drops forwarded traffic (measured from sys-firewall: SG on 0/7, SG off 12/12). Lab2 and the
   aws3/aws4 labs persist the fix as `/rw/config/rc.local.d/lab-e1000e-sg-off.rc` in sys-net. The script
   and INFRA4's dom0 install command (`labfix.sh` line 10) are quoted in `53`. This lane didn't persist it,
   because writing into a system qube's private volume is outside its brief. From aws, the same install
   through the mux would be (not run here):
   `ssh -F /srv/qubes-lab/vm/mux/ssh_config dom0 "qvm-run -p -u root sys-net 'mkdir -p /rw/config/rc.local.d && cat > /rw/config/rc.local.d/lab-e1000e-sg-off.rc && chmod +x /rw/config/rc.local.d/lab-e1000e-sg-off.rc'" < /srv/qubes-lab/runs/completion-20261212/INFRA4/lab-e1000e-sg-off.rc`

2. The aws host is overloaded, and that makes the nested lab slow. The load snapshot at 00:18 shows load 36
   with 0% idle. The lab's QEMU used 617% CPU (10 vCPUs), next to about 15 busy jobs from other sessions.
   Two of them look like leftovers that nobody is waiting for. PID 1957813,
   `grep -rl "comfortable taking" /srv/qubes-lab/runs/completion-20261212`, has run since 14:50 and used
   9.4 hours of CPU. PID 1213498, `grep -rn gd43p198 /srv/qubes-lab/runs/`, has run since 21:55. This lane
   didn't kill them, because they aren't its own. KSM is on at L0 (`run: 1`, `pages_sharing` 5.2 million),
   so every timing number here comes from a KSM-on host.

3. dom0 has 10 vCPUs in this boot (`33`, `50`). In the previous boot it had 4 (`00`, `xl list` at 21:53),
   from LABMUX's one-time GRUB edit (`dom0_max_vcpus=4`, quoted in `53`), which this reboot dropped. With 4
   vCPUs, LABMUX ran ten parallel logins in 34 s at 12:52 (host load then not recorded). Now a single login
   takes 54-102 s. Setting `dom0_max_vcpus=4` again (`GRUB_CMDLINE_XEN_DEFAULT` for later boots, or
   `xl vcpu-set Domain-0 4` now) might help. That's untested, and this lane didn't change it.

4. HVM qubes on the 6.18.66-2 VM kernel can stall early in boot under load and miss the 120 s qrexec
   timeout. In this lab sys-net and sys-usb are HVM; sys-firewall and sys-whonix are PVH (`71`). sys-net's
   first start stalled after the `APIC: Switch to symmetric I/O mode setup` line (the retry worked). sys-usb
   stalled after the `clocksource: hpet` line and failed in both of today's boots. Its previous start, on
   Dec 11 at 10:00, used 6.18.64-1. INFRA-e2e1 saw the same stall in its labs under load and moved lab2's
   sys-net to PVH. The aws3/aws4 labs also run sys-net as PVH, and both set `qrexec_timeout 600` for the
   system qubes (`53`). If sys-net doesn't come up after a later reboot, the known stopgap is
   `qvm-prefs sys-net kernel 6.18.64-1.fc41` (still installed). This lane didn't run a sys-net restart
   test, because at this load it would mostly measure host starvation and could leave the lab without
   sys-net.

5. sys-usb and sys-whonix fail to autostart, as in the previous boot. sys-whonix failed because
   its uplink (sys-net) wasn't up within 120 s.

6. `qubes-network-uplink@eth0.service` fails in sys-net (`status=2/INVALIDARGUMENT`), which is why sys-net
   reports `degraded`. It also failed on 6.18.64-1 at 13:09 (udev's restart of it exited 1). That's likely
   because the lab's uplink is a Xen vif, which udev hands to this unit; not verified. sys-net's own uplink
   (DHCP from the lab's QEMU user network) works.

## Who did what

- First session (OpenCode child `ses_d93c17624ffe9Y6m2hXL3W2bOX`; Claude Opus 5.5 through
  ai-gateway-anthropic, per its `session_message` rows in `01`), 21:52-22:07: idle check, GRUB check, unpinning
  sys-net, the `rpm -Va` baseline, the reboot with LUKS unlock, and the first checks after boot. It was cut
  off during a sys-firewall connectivity re-check.
- This resume session (omo; Claude Opus 5.5 through anthropic), 23:13 on 12 Dec to 00:35 on 13 Dec: recovered the first
  session's verbatim outputs, verified both access paths, dom0, the system qubes and `rpm -Va`, diagnosed the
  slow starts and logins and the sys-firewall uplink, ran the SG-off test, and wrote this summary. No model
  refused any step.
- Nothing was posted anywhere. No judge-queue manifest was written, because this lane has no public text.

## How the reboot was done (first session, 21:53-22:07)

Quotes come from `00-predecessor-transcript.txt`, the first session's commands with their verbatim outputs.
They were recovered read-only from the OpenCode database. The lab LUKS passphrase is redacted there and in
`10-reboot-watch.py`.

1. Idle check (21:53). dom0 was on `6.18.64-1.qubes.fc41.x86_64` with 4 vCPUs, boot_id
   `7f0f933a-f290-4341-8a73-911408f32757`, `load average: 0.00, 0.00, 0.00`. The only running domains were
   dom0, sys-firewall and sys-net (plus the sys-net-dm stubdomain). `fuser -v /root/e2e/LOCK` printed nothing.
2. GRUB default (21:53). `grub2-editenv list` gave the 6.18.66-2 `saved_entry`, and the default
   `Qubes, with Xen hypervisor` entry loads `/vmlinuz-6.18.66-2.qubes.fc41.x86_64` with its initramfs.
3. sys-net unpinned (21:54). `/var/lib/qubes/vm-kernels/6.18.66-2.fc41/` was present (vmlinuz, initramfs,
   modules.img). Then `qvm-prefs sys-net kernel --default`, after which `qvm-prefs sys-net kernel` printed
   `6.18.66-2.fc41`. Before that, sys-net was pinned to `6.18.64-1.fc41`: LABMUX's stopgap after five HVM starts
   on 6.18.66-2 stalled at `APIC: Switch to symmetric I/O mode setup` (quoted in `53-other-lanes-excerpts.txt`).
4. rpm -Va baseline (21:54-21:56). `rpm -Va | sort > /root/e2e/rpmVa-pre-reboot-20261212.txt`: 43 lines.
5. Reboot (21:57). `10-reboot-watch.py` sent `sync; (sleep 2; systemctl reboot) &` to dom0 over hvc1 (under
   `hvc1.lock`), so dom0 rebooted itself. It watched `com1-boot.log` and typed the LUKS passphrase with QMP
   `send-key`, as `scripts/boot-qubes-vm.sh` does. From `11-reboot-watch.log`: `REBOOT_CMD rc 0 7f0f933a-...` at
   +2 s, `Linux version 6.18.66-2.qubes.fc41.x86_64` at +101 s, passphrase sent at +138 s, root mounted at
   +141 s, and `DOM0_READY bc0c5942-... | 6.18.66-2.qubes.fc41.x86_64` at +209 s (about 22:00:45).
6. Serial console. `13-com1-key-lines.txt` holds the key lines of `12-com1-boot-from-reboot.log`, which is
   `com1-boot.log` from the byte offset the watcher recorded just before the reboot. They show root
   remounted read-only and unmounted, `reboot: Restarting system`, then Xen 4.19.6 and
   `Linux version 6.18.66-2.qubes.fc41.x86_64`.
7. Screens. `14-screen-luks-prompt.png` shows dom0's console at
   `Please enter passphrase for disk QEMU_HARDDISK (luks-40b2c296-...)` when the passphrase was typed.
   `15-screen-after-boot.png` shows the Qubes LightDM greeter at 22:00.
8. First checks after boot (22:03-22:07). dom0 on 6.18.66-2, mux `MUX_OK`, sys-net HTTPS `200`, sys-firewall
   `curl-fail`, and `RPMVA_UNCHANGED` for the post-reboot `rpm -Va`.

## How dom0 access comes back after a dom0 reboot (LABMUX)

- `hvc1.sock`, `dom0-ssh.sock` and `qmp.sock` are QEMU chardev server sockets. They live as long as the QEMU
  process (all three still date from 2026-12-11T09:57:06), so a reboot inside the guest doesn't touch them.
- hvc1: dom0 runs `serial-getty@hvc1` with root autologin (drop-in `autologin.conf`).
  `scripts/dom0-exec-locked.sh` talks to it under `flock /srv/qubes-lab/vm/hvc1.lock`.
- SSH: the user unit `dom0-mux.service` on aws (active since 11:46:59) runs `vm/mux/master.sh`. It keeps one
  SSH master on the `dom0-ssh` virtio-serial port and starts a new one 5 s after the old one exits. The dom0
  side is `lab-virtio-sshd.service`, an `sshd -i` on that port. From `master.log`: `22:00:04Z master exited
  rc=0`, then `22:00:09Z starting master`. Every other session is tunnelled through that master to dom0's
  sshd on 127.0.0.1:22. Nothing had to be restarted by hand.
- One trap: `ssh -O check dom0-master` without `-o ControlMaster=no -o ProxyCommand=/bin/false` starts a
  second `serial-proxy.py` that waits on the single-client port. The first session hit this at 22:04 and
  killed only its own stray processes (PIDs 1386879, 1386884, 1372899). The master (PID 1326612) was
  untouched. `master.sh` and `proxy.sh` already use the safe options.

## Files

| File | What it is |
|---|---|
| `00-predecessor-transcript.txt` | First session's commands and verbatim outputs (OpenCode DB, read-only; passphrase redacted) |
| `01-predecessor-session-info.txt` | First session's title, parent, time span and model, from the OpenCode database |
| `10-reboot-watch.py`, `11-reboot-watch.log` | The reboot and LUKS-unlock script the first session ran, and its log |
| `12-com1-boot-from-reboot.log`, `13-com1-key-lines.txt` | Serial console from just before the reboot, and its key lines |
| `14-screen-luks-prompt.png`, `15-screen-after-boot.png` | dom0 screen at the LUKS prompt and after boot |
| `30-aws-side-*.txt` | aws host, QEMU process, chardev sockets, mux unit and processes |
| `31-transport-hvc1-*.txt`, `32-transport-mux-*.txt` | Both dom0 access paths |
| `33-dom0-and-qubes-*.txt` | dom0, GRUB, prefs, domains, lock, systemd, journal, `rpm -Va` comparison, checks inside sys-net and sys-firewall |
| `34-rpmVa-pre-reboot-20261212.txt`, `35-rpmVa-post-reboot-20261212.txt` | Copies of the two `rpm -Va` lists |
| `40-mux-timing-*.txt`, `41-diag-*.txt` | Mux login timing; start timeline of the system qubes, guest-console boots, sshd logins |
| `50-diag2-and-sg-*.txt` | Where the first sys-net and sys-usb boots stalled, one login in the dom0 journal, dom0 CPU, and the SG-off test |
| `51-dom0-shell-startup-timing.txt` | `bash -c true` and `.bashrc` timing in dom0 |
| `52-aws-load-*.txt`, `54-aws-long-running-processes.txt` | Host load, the longest-running processes, and the KSM state |
| `53-other-lanes-excerpts.txt` | The lines from other lanes' notes (LABMUX, INFRA-e2e1, INFRA4, E, D4-qw) that this summary quotes |
| `70-final-check-*.txt` | Final state over both dom0 paths: boot_id, kernel, domains, sys-net kernel pref |
| `71-qube-shutdown-and-virt-mode.txt` | How dom0's shutdown stopped the qubes (journal, guest consoles), and the virt_mode of the system qubes |
| `scripts/` | Every script this session ran (`10-collect.sh` is stored with the passphrase redacted) |

The first session's original files (unredacted) stay in `/srv/qubes-lab/runs/ops-lab-reboot-20261212/`.
