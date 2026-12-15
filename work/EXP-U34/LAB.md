# Nested Qubes OS R4.4 development lab (EXP-U34, 14 Dec 2026)

A Qubes OS R4.4 development system ("4.4.1 (Rdevel)") in a nested QEMU/KVM VM on `aws4`, for testing code from the
`main` branches on the release where it lands. It was installed from the signed weekly development ISO
`Qubes-devel.202612061907-x86_64.iso` and then updated from `rdevel/current-testing`; no package in it was built by
us. KSM is on at L0 (`mem-merge=on`), so every proof from it says "nested lab, KSM on at L0", and timing or memory
accounting tests belong on the bare-metal hosts.

## Image

| | |
|---|---|
| Base image (read-only) | `/srv/e2e/base/base-r44dev-20261214.qcow2` on `aws4` (28,890,103,808 bytes, virtual 160 GiB), sha256 `bba5bd4beff5cdb84ec065417e5159522a4083bb9e9114b6d6421305249eff1b` (also in `/srv/e2e/base/base-r44dev-20261214.sha256`) |
| Next to | `/srv/e2e/base/base-20261212.qcow2` (Qubes OS 4.3.2, INFRA4), unchanged |
| Boot scripts | `/srv/e2e/scripts/boot-lab-r44dev.sh <lab>` + `/srv/e2e/scripts/unlock-wait-r44dev.py` |
| Helper files | `/srv/e2e/scripts/r44dev/{ui.py,hvc1-login.py,known_hosts,ssh_config.u34}` |
| Machine | q35, 8 vCPU / 16 GiB by default (`LAB_SMP`, `LAB_MEM`), emulated VT-d (`intel-iommu`), e1000e at 00:03.0 passed to sys-net, xHCI at 00:04.0 passed to sys-usb (`no-strict-reset`), virtio-scsi disk, virtio tablet, hvc1 console and `dom0-ssh` virtio-serial port |
| Passwords | LUKS and `root`/`user` in dom0: `qubeslab` (lab only) |

State at save time (`bringup/dom0/EXP-U34/bringup.log` has the full record):

| Component | Version |
|---|---|
| Xen | `xen-hypervisor-4.22.0-1.18.fc41` (running build ID `0996e8ad9f9b3b3cc52d4f59fe29404eec3576d5`) |
| dom0 kernel | `6.18.66-2.qubes.33.fc41` (default VM kernel `6.18.66-2.33.fc41`) |
| Core | `qubes-core-dom0-4.4.1-1.96`, `qubes-core-dom0-linux-4.4.1-1.30`, `qubes-core-qrexec-dom0-4.4.2-1.23`, `python3-qubesadmin-4.4.3-1.64`, `qubes-gui-daemon-4.4.0-1.14`, `qubes-audio-daemon-4.4.0-1.14`, `qubes-usb-proxy-dom0-4.3.8-1.13` |
| Templates | `fedora-44-xfce` (`qubes-core-agent-4.4.2-1.42`, `qubes-gui-agent-4.4.2-1.19`), `debian-13-xfce` (`4.4.2-1+deb13u1+devel43`), `whonix-gateway-18`, `whonix-workstation-18` |
| Qubes | `sys-net` (HVM), `sys-firewall` (disposable), `sys-usb` (disposable, HVM), `sys-whonix`, `anon-whonix`, `personal`, `work`, `untrusted`, `vault`, `default-dvm` (preloaded disposables on), `default-mgmt-dvm` |

Lab-only settings (not Qubes defaults, all logged in dom0 `/root/completion-20261212/EXP-U34/labfix.log`):

| Setting | Why |
|---|---|
| `qrexec_timeout` 600 for `sys-net`, `sys-usb`, `sys-firewall`, `sys-whonix`; `qubes-prefs default_qrexec_timeout 600` | R4.4's default is 60 s; nested HVM boots take longer (`sys-usb` failed during initial setup because of it) |
| `serial-getty@hvc1` (root login) and `lab-virtio-sshd` enabled | lab transport (they were enabled in the kickstart `%post` but ended up disabled by first boot) |
| `console=none` removed from `GRUB_CMDLINE_XEN_DEFAULT` | anaconda's default silenced `com1`, so the boot script could not see the boot log |
| `/etc/ssh/sshd_config.d/10-labmux.conf`, `sshd` on `127.0.0.1`, mux keys in `/root/.ssh/authorized_keys`, `openssh-server` installed in dom0 | LABMUX shared access (same design as INFRA4) |
| `qubes-prefs default-dispvm default-dvm` | the last initial-setup step, skipped when setup stopped at the `sys-usb` failure |
| dom0 user session: screensaver, lock and DPMS off (`xfconf`) | GUI tests and screenshots need an unlocked, non-blank display |

## Use it from another lane (overlay, never write the base)

On `aws4`, as `ubuntu`:

    L=<lab>                                   # e.g. u36
    mkdir -p /srv/e2e/$L/vm
    qemu-img create -f qcow2 -b /srv/e2e/base/base-r44dev-20261214.qcow2 -F qcow2 /srv/e2e/$L/vm/$L.qcow2
    LAB_SMP=8 LAB_MEM=16384 BOOT_TIMEOUT=2400 /srv/e2e/scripts/boot-lab-r44dev.sh $L

`boot-lab-r44dev.sh` launches QEMU and calls `unlock-wait-r44dev.py`, which types the LUKS passphrase over QMP
(retrying every 30 s, up to 40 times, because Plymouth's passphrase prompt is VGA-only) and waits for `hvc1` to
answer.

Then set up shared SSH for the new lab (one-time per overlay):

    D=/srv/e2e/$L/vm/mux; mkdir -p $D; chmod 700 $D
    ssh-keygen -q -t ed25519 -N "" -C "$(hostname)-$L-mux" -f $D/id_ed25519
    sed -e "s|/srv/e2e/u34/|/srv/e2e/$L/|g" -e "s|proxy.sh u34|proxy.sh $L|" /srv/e2e/scripts/r44dev/ssh_config.u34 > $D/ssh_config
    cp /srv/e2e/scripts/r44dev/known_hosts $D/known_hosts      # same dom0 host key in every overlay
    /srv/e2e/scripts/dom0-exec-locked.sh $L "echo '$(cat $D/id_ed25519.pub)' >> /root/.ssh/authorized_keys" 60
    systemctl --user start dom0-mux@$L
    ssh -F $D/ssh_config dom0 'cat /proc/sys/kernel/random/boot_id; qvm-ls'

The `hvc1` console works without SSH: `/srv/e2e/scripts/dom0-exec-locked.sh <lab> '<cmd>' <timeout>` (log in first
with `python3 /srv/e2e/scripts/r44dev/hvc1-login.py <lab>` if the getty shows a login prompt). Screen and input over
QMP: `python3 /srv/e2e/scripts/r44dev/ui.py <lab> shot <png> | click X Y | key ctrl+alt+f2 | type 'text\n'`.

Every overlay of this image shares the same dom0 host key, LUKS key and hostname; record `boot_id` in every log.

## Update

    ssh -F /srv/e2e/<lab>/vm/mux/ssh_config dom0 'qubes-dom0-update -y --enablerepo=qubes-dom0-current-testing < /dev/null'
    # templates: their own repo files already enable the devel testing repositories
    qvm-run -p -u root fedora-44-xfce 'dnf -y upgrade'
    qvm-run -p -u root debian-13-xfce 'apt-get update && apt-get -y upgrade'

`rdevel/current` and `rdevel/security-testing` are empty; everything is in `current-testing`. Run dom0 updates with
stdin not a terminal (as above): `qubes-dom0-update` on `main` then never restarts by itself.

## Reboot, stop, reset

- dom0 reboot with QEMU running: `qvm-shutdown --all --wait; systemctl reboot` in dom0, then on `aws4`
  `VMDIR=/srv/e2e/<lab>/vm LOG_OFFSET=$(stat -c %s /srv/e2e/<lab>/vm/com1-boot.log) python3 /srv/e2e/scripts/unlock-wait-r44dev.py`.
- Clean stop: `qvm-shutdown --all --wait; systemctl poweroff` in dom0, then `systemctl --user stop dom0-mux@<lab>`.
- Reset: stop it, `rm /srv/e2e/<lab>/vm/<lab>.qcow2`, create the overlay again (above). The base never changes.

## Known differences from R4.3 and host-load notes

- R4.4's default `qrexec_timeout` is 60 s; under nested load `sys-usb` and `debian-13-xfce` did not answer in time.
- Under heavy L0 host CPU steal (~60% on `aws4`), two things can happen:
  1. The initrd's default 90 s device timeout can expire while waiting for the LUKS partition. Workaround: stop GRUB, press `e`, append `systemd.default_device_timeout_sec=900 systemd.default_timeout_start_sec=900 rd.timeout=0` to the `module2 /vmlinuz` line, boot with `Ctrl+x`, and make it permanent inside your overlay via `regression/persist-timeouts.sh` (appends to `/etc/default/grub` and runs `grub2-mkconfig`).
  2. HVM qubes (`sys-net`) can hang at `APIC: Switch to symmetric I/O mode setup` during boot; PVH qubes still boot cleanly. When testing without external network, turning off `sys-whonix`/`sys-usb` autostart and `preload-dispvm-max 0` in the overlay reduces dom0 memory/CPU contention.
- Initial setup stops at the first failing step: after the `sys-usb` start failure it skipped starting `sys-whonix` and setting `default_dispvm` (the error dialog doesn't say so).
- A preloaded disposable (`dispNNNN`, paused) of `default-dvm` runs once `default_dispvm` is set.
- `fedora-44-xfce` on the devel ISO still enables the R4.3 VM repository (`qubes-r4.repo`) next to `qubes-devel-vm.repo`.
- `qubes-core-agent-linux` `main` (`network/vif-route-qubes`) creates `table inet qubes-nat-accel` (`flowtable qubes-accel`), so forwarded TCP/UDP flows appear as `[OFFLOAD]` in `conntrack -L` and bypass `postrouting` counters once offloaded.
- `qvm-backup-restore` on R4.4 does not accept `--yes` (answer the confirmation prompt on stdin instead).
