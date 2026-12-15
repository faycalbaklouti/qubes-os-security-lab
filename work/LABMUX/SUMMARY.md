# LABMUX: concurrent SSH access to the nested lab dom0s (12 Dec 2026)

## What was wrong

Main lab (AWS host, `qubes-4.3.2-live`), seen 11:05-11:58 UTC:

1. The dom0 SSH path is one QEMU virtio-serial port (`/srv/qubes-lab/vm/dom0-ssh.sock`). Inside dom0,
   `lab-virtio-sshd.service` runs a single `sshd -i` on `/dev/virtio-ports/dom0-ssh` and restarts it
   (RestartSec=1) after each session. QEMU serves one client at a time; every other client waits in the
   socket backlog. At 11:13 there were 3-5 lanes queued (D4 `tail`+`journalctl`, L4 log reads, E's
   dom0-update poll loop) and one session (D4) held the port for over 23 minutes.
2. The port is a byte pipe with no connection boundaries. Bytes an old `sshd -i` wrote after its client
   went away reach the next client (observed: `kex_exchange_identification: banner line contains invalid
   characters`), and a banner written while no client is connected is lost, so the next client waits
   until `Connection timed out during banner exchange`. Many attempts failed this way even when they got
   the port. Orphaned `socat` processes (parent gone, ppid 1) also stayed connected or queued.
3. dom0 itself was crawling, not dead: host load 43-46 on 16 vCPUs, repeated soft lockups and RCU stalls
   in dom0 (`com1-boot.log`), one SSH login took about 4 minutes to give a shell, PID 1 didn't answer
   `systemctl` (`Transport endpoint is not connected`). Memory was fine (dom0 3.9 GB, 3.0 GB available;
   Xen free 14.6 GB). Lane E's `dnf install` of kernel 6.18.66 had been running 2h38m with
   `grub2-probe --device /dev/mapper/qubes_dom0-root` stuck for 36 min; dom0 journal showed repeated
   `xen-blkback: Scheduled work from previous purge is still busy`.
4. At about 11:51:50 UTC the main dom0 was reset abruptly (no shutdown messages in com1; Xen runs with
   `noreboot`, so it looks like an external QMP `system_reset`; not done by this lane, cause not found).
   The new boot froze in the initrd at 11:58:07: `systemd[1]: Failed to fork off sandboxing environment
   for executing generators: Protocol error` / `Freezing execution.` com1 has not grown since.
   **The main lab dom0 is down and needs a reset by whoever owns the lab.** This lane did not reset it
   (standing rule). The QEMU process (pid 3815263) is still running.

e2e1 labs (lab2, lab3): same single-port design, serialized with flock in
`/srv/e2e/scripts/dom0-ssh-proxy.sh` (waits up to 900 s), so lanes queued there too.

## What changed

One persistent SSH master per lab owns the virtio-serial port. Every other session is a separate SSH
connection to dom0's normal sshd on `127.0.0.1:22`, carried as a `direct-tcpip` channel inside the
master (`ssh -W`). Sessions no longer touch the port, so any number run at once.

In each dom0 (main lab, e2e1 lab2, e2e1 lab3):
- `/etc/ssh/sshd_config.d/10-labmux.conf`: `ListenAddress 127.0.0.1`, `AllowTcpForwarding local`,
  `MaxSessions 64`, `MaxStartups 64:30:128`, `LoginGraceTime 600`.
- `sshd.service` enabled (loopback only; dom0 has no network anyway). `lab-virtio-sshd` is unchanged.
- The lab's master public key appended to `/root/.ssh/authorized_keys`.
- Log: `/root/completion-20261212/LABMUX/setup.log`.

On the AWS host (main lab), `/srv/qubes-lab/vm/mux/`:
- `id_ed25519` (dedicated key), `known_hosts` (dom0 host keys), `ssh_config` (hosts `dom0-master` and `dom0`).
- `serial-proxy.py`: ProxyCommand for the port. Drops stale bytes until a fresh `SSH-2.0-` banner and
  holds the client's bytes until then, so a new `sshd -i` always sees a clean handshake. Exits if the
  client goes away before the handshake (no orphaned port holders).
- `master.sh`: keeps `ssh -M -N dom0-master` running (ControlPath `/srv/qubes-lab/vm/mux/dom0.cm`,
  ServerAliveInterval 30). Run by the systemd user unit `dom0-mux.service` (linger enabled for `ubuntu`).
  Log: `/srv/qubes-lab/vm/mux/master.log`.
- `proxy.sh`: ProxyCommand for sessions. Waits up to 300 s (`MUX_WAIT`) for the master, then
  `ssh -S dom0.cm -W 127.0.0.1:22`. It never opens the port itself.

On e2e1, `/srv/e2e/scripts/mux/` has the same `master.sh`, `proxy.sh` and `serial-proxy.py`, taking the
lab name; state per lab in `/srv/e2e/<lab>/vm/mux/`; units `dom0-mux@lab2`, `dom0-mux@lab3`.
`/srv/e2e/scripts/dom0-ssh-proxy.sh` now uses the mux when the lab's master is running and falls back to
the flock-serialized port (through `serial-proxy.py`) otherwise. Original saved as
`dom0-ssh-proxy.sh.pre-labmux`. The local aliases `e2e1-dom0`, `e2e1-lab2-dom0`, `e2e1-lab3-dom0` didn't
need changes.

Local `~/.ssh/config` (backup: `/tmp/opencode/completion-20261212/LABMUX/ssh_config.bak-before-labmux`):
- `dom0`, `dom0-raw`, `dom0-tmux`: `ProxyCommand ssh -T -o ClearAllForwardings=yes -o ControlMaster=no
  -o ControlPath=none aws /srv/qubes-lab/vm/mux/proxy.sh`.
- New `dom0-raw-direct` (emergency): straight to the port through `serial-proxy.py`. It queues behind the
  master, so stop the master first (see below).
- `ControlMaster=no -o ControlPath=none` on the inner `ssh aws` matters: the shared local `aws` master
  hit the AWS sshd's `MaxSessions` limit (`Session open refused by peer`) during the outage.

## Verified

| lab | 10 parallel `ssh ... 'sleep 20; uptime'` | scp 2 MB | `ssh ... 'cat > f' < file` | 150 s command |
|---|---|---|---|---|
| e2e1 lab2 | 10/10 rc=0 in 26 s | sha256 match | sha256 match | ok (151 s) |
| e2e1 lab3 | 10/10 rc=0 in 25 s | not run | not run | not run |
| main lab | blocked: dom0 frozen in initrd since 11:58 | | | |

The main lab's dom0 config (key, sshd drop-in, sshd enabled) was written at 11:36-11:38, before the
reset, so the mux should come up by itself once dom0 boots: the master keeps retrying (banner timeout
600 s, then restart). Not verified there yet.

## Operating it

```
# status / restart (main lab, on AWS)
systemctl --user status dom0-mux ; tail /srv/qubes-lab/vm/mux/master.log
ssh -F /srv/qubes-lab/vm/mux/ssh_config -O check dom0-master -S /srv/qubes-lab/vm/mux/dom0.cm -o ProxyCommand=/bin/false
systemctl --user restart dom0-mux
# from AWS itself
ssh -F /srv/qubes-lab/vm/mux/ssh_config dom0 'uptime'
# e2e1
systemctl --user status dom0-mux@lab2 dom0-mux@lab3 ; systemctl --user restart dom0-mux@lab3
```

Fallback if the mux is broken: `systemctl --user stop dom0-mux` on AWS (frees the port), then use
`ssh dom0-raw-direct` locally (one client at a time, as before), or the hvc1 serial script
(`dom0-exec-locked.sh`), which this lane didn't change. On e2e1: `systemctl --user stop dom0-mux@<lab>`;
`dom0-ssh-proxy.sh` then falls back to the flock-serialized port automatically.

If a lab dom0 reboots, nothing needs doing: `sshd.service` starts on 127.0.0.1 and the master
reconnects. If a lab is reinstalled, rerun `dom0-setup-generic.sh` with `MUXKEY` set to the lab's
`mux/id_ed25519.pub` (copies in this lane dir).

## Pending checks on the main dom0 (armed 12:05 UTC)

The main dom0 was still frozen in the initrd at 12:03, so two follow-up checks couldn't run yet. The
transient user unit `labmux-postboot-checks` on AWS waits for dom0 to answer through the mux, then runs
`postboot/dom0-checks.sh` once. Results land in `postboot/result.log`, with progress in `postboot/run.log`.
1. Remove `/tmp/lanei-wg.sh.gz` and `/tmp/lanei-wg.sh` if present (from lane I's hvc1 transfer, cut off
   around 11:59; hvc1 died with dom0, which is frozen since 11:58). dom0's /tmp is normally tmpfs, so
   the file should be gone after the reset; the log records the /tmp fstype and what it found.
2. Check `qubes-prefs clockvm` is `sys-net`; set it back if not (lane P's check, probably never run).

## Main lab restore (12:04-13:28 UTC)

### The two resets and the frozen boots
- First reset, about 11:51:50: com1 has no shutdown messages. Not done by LABMUX, and no QMP client or
  script mentioning `system_reset` could be found. The previous boot's journal (`journalctl -b -1`) ends
  at 11:44:28, so the last 7 minutes were never written to disk. The last entries are PID 1 failing
  (`Failed to fork off sandboxing environment for executing generators: Protocol error` at 11:42:47,
  during a daemon-reload) while the host load was 45-70. No sysrq, `reboot -f` or L4/L5 activity is in
  the kept journal. Xen runs with `noreboot`, so a dom0 panic would have hung, not rebooted. That leaves
  an external QMP reset or an L1 triple fault (QEMU without `-no-reboot` resets silently). Cause not
  confirmed.
- That boot froze in the initrd at 11:58:07 with the same `Protocol error` / `Freezing execution.`. It
  used Xen 4.19.6 + Linux 6.18.64-1 and its Dec 3 initramfs (38044K freed, matches the 38954562-byte
  file). It was not the half-installed 6.18.66-2: GRUB had no 6.18.66 entry, because lane E's
  `grub2-mkconfig` never finished. So the freeze came from host CPU starvation, not from a broken
  initramfs. Saved: `reset/com1-boot.before-reset-1204.log`, `reset/frozen-before-reset.png`.
- Reset 2 (12:09, by LABMUX via QMP, approved): booted 6.18.64-1 from GRUB > Advanced. The LUKS
  passphrase was typed at 12:15. The initrd then hung in `systemd-cryptsetup@` (udev queue timeout at
  889 s, job still running after 32 min).
- Reset 3 (12:47, LABMUX): GRUB > Advanced > 6.18.64-1, edited for this boot only: Xen
  `dom0_max_vcpus=4`, Linux `rd.udev.event_timeout=900 udev.event_timeout=900`. Passphrase typed at
  12:50:55; dom0 was up at about 12:53. dom0 now has 4 vCPUs until its next boot. These edits weren't
  saved to grub.cfg.
- How the lab gets unlocked: `scripts/boot-qubes-vm.sh` types the LUKS passphrase with QMP `send-key`
  (com1 is a write-only file, so there is no serial input). LABMUX used `reset/qmp.py`
  (`screendump`, `reset`, `keys`, `type`) and read the VGA screen with screendumps
  (`reset/*.png`).

### After boot
- Mux: the master connected at 12:52. Ten parallel `ssh dom0-raw 'sleep 20'` all ran, rc=0, in 34 s.
  A 2 MB scp and a 2 MB stdin pipe both arrived with a matching sha256, and a 150 s command finished.
- Post-boot checks (`postboot/result.log`): `/tmp` is tmpfs; `/tmp/lanei-wg.sh.gz` is absent;
  clockvm is `sys-net` (also in `qubes.xml`).
- Kernel 6.18.66-2: dnf transaction 4 (08:55) is in the rpmdb, but its history status is `Started`
  (never closed). `kernel-install add 6.18.66-2.qubes.fc41.x86_64 /boot/vmlinuz-...` finished in
  2m26s with rc=0 (`/root/completion-20261212/LABMUX/kernel-install.log`). It rebuilt the initramfs
  (38962291 bytes, 511 module files, lvm + systemd-cryptsetup present) and regenerated grub.cfg: the
  default entry and the first Advanced entry are now 6.18.66-2, with 6.18.64-1 and 6.18.51-1 kept.
  `rpm -V` shows only expected differences (initramfs ghost mtime, depmod-regenerated
  `modules.*.bin`). Removed lane E's `/root/completion-20261212/rpms/` (139M).
- **Not yet rebooted into 6.18.66-2.** Lane L4 has a pipeline running in this dom0 (session 49:
  `pipeline.sh`, `mktpl.sh e2e-l4-t704 rpms/rpm-pr704`, `runadmin.sh`). At 13:26:22 it installed a PR
  build, `qubes-core-dom0-4.3.53-1`, and restarted qubesd, and its `e2e-l4-*` qubes are running. A
  reboot would kill that run. Reboot once L4 has finished and put back the stock packages
  (`qvm-shutdown --all --wait; reboot`, then type the passphrase with `reset/qmp.py type qubeslab;
  qmp.py keys ret`), and check `uname -r` = 6.18.66-2.qubes.fc41.x86_64.
- qrexec `vchan connection error` for sys-net: the old errors (since 04:06) are gone with the reboot.
  But sys-net then didn't start at all with the new default VM kernel 6.18.66-2.fc41 (HVM): five
  attempts from 12:54 to 13:05 stopped after `APIC: Switch to symmetric I/O mode setup` and hit the
  120 s qrexec timeout. Its 6.18.64 boot on Dec 11 got past that line in 0.2 s. Test qube results:
  6.18.66 PVH booted in 73 s; 6.18.66 HVM reached systemd at 146 s but missed a 300 s qrexec timeout
  (the test was cut short by L4's qubesd restart). The evidence is mixed: it's slow at least, maybe a
  regression. As a stopgap, LABMUX set `qvm-prefs sys-net kernel 6.18.64-1.fc41`, and sys-net now runs
  (`uname -r` 6.18.64-1, qrexec works). Undo with `qvm-prefs sys-net kernel --default` once
  6.18.66 HVM is confirmed. The test qube `e2e-labmux-k` was removed.

### Wrong-alias (e2e1-dom0 -> main dom0) check
- The `qubes.xml` system qubes (sys-net, sys-firewall, sys-usb, sys-whonix) match the 2026-12-11
  backup. Only the global `default_kernel` differs, and that change came from lane E. sys-net has never
  had a PCI device assigned in this lab (every backup since 2026-12-03 has none; `00:03.0` is only
  pciback-hidden). It has no `no_timer_check`, `qrexec_timeout` is the default 120, memory is 1000
  (since Dec 11) and virt_mode is hvm. Nothing from lab2 was applied, so nothing was restored.
- The qubes `e2e-l4-*`, `e2e-l5-*`, `l1b-*`, `lanei-wg` and `e2e-d4-*` were created 10:17-10:55 UTC,
  before the alias mix-up. L4 is using them right now through `dom0-raw` on purpose (running
  pipeline), so they were kept. There is no `e2e-l5-runner.service`, and no L4/L5 files in
  `/etc/qubes/policy.d/` (newest change 2026-12-12 08:15). The `/root` lane dirs (L4, L5-e2e-whonix,
  D4, ...) predate 11:42 and were kept.
- L3 `t224d.sh`: no process (`pgrep -af t224d`), no `/root/*t224*`, no `e2e-l3*` qube.
  `xen-libs-4.19.6-7.fc41` passes `rpm -V` (installed 2026-12-09). Nothing to undo.
