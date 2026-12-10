# The test lab: a real Qubes OS 4.3.2 running on a cloud server

Everything labelled "live" in this repository was run on this lab. This page says what it is, what it can show, and what it cannot.

## What it is

| | |
|---|---|
| **Qubes version** | Qubes OS 4.3.2, installed from the official `Qubes-R4.3.2-x86_64.iso` after checking its PGP signature |
| **Updates** | `dom0`, `fedora-44-xfce`, and `debian-13-xfce` were updated from the `current` and `security-testing` (`trixie-securitytesting`) repositories (`sys-whonix` runs `whonix-firewall 3:18.9-1`, `onion-grater 3:14.1-1`, `sdwdate 3:28.5-1`, `qubes-whonix 1:25.0-1`). `dom0` still has Xen `4.19.6-6` and `qubes-gui-daemon` `4.3.18`: the newer QSB-126 Xen `4.19.6-7` and `qubes-gui-daemon` `4.3.20` packages are **not** installed (see the note below the package table). |
| **Host** | One AWS `m8i.4xlarge` instance (`Intel Xeon 6975P-C`, 16 virtual CPUs, 61 GiB RAM, 290 GiB disk) plus Podman Fedora 41 (`dom0`) and Fedora 44 (`VM`) C/Rust/Python build containers |
| **How Qubes runs on it** | As a virtual machine under QEMU/KVM with nested virtualisation (`-cpu host,+vmx,+invtsc`), so Xen `4.19.6-6` runs inside KVM with 10 virtual CPUs and 24 GiB RAM (`boot-qubes-vm.sh`). Destructive hypervisor and `dom0`-kernel boot tests ([Traces 32–35](../traces/README.md)) run on isolated copy-on-write (`qcow2` backing-file) clones so the primary VM is never put at risk. The Xen IO-APIC crash test ([Trace 40](../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt)) ran in a separate, throwaway nested-Xen 4.19.6 VM (`-m 512M -smp 2`), not in Qubes. |
| **Access** | SSH restricted by the cloud firewall; `dom0` commands are serialized over the `hvc1` virtconsole socket via `flock` (`dom0-exec-locked.sh`). |

Verified package versions on the live system. The newest record of the `dom0` packages is [Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt) (9 December 2026, 02:43 UTC), [Trace 44](../traces/44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt) (04:34 UTC), and [Trace 45](../traces/45-live-forum-guide-13749-sys-dns-and-3354-openvpn-tcpdump.txt) (08:05 UTC): still `xen-hypervisor-4.19.6-6.fc41` (a `security-testing` build; `current` lists up to `4.19.6-5`), kernel `6.18.64-1.qubes.fc41`, `qubes-gui-daemon-4.3.18-1.fc41`, `qubes-gui-dom0-4.3.18-1.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41` and `qubes-db-4.3.3-1.fc41`. The `qubes-guid` of `qubes-gui-daemon-4.3.20-1.fc41` and the binaries of `qubes-db-4.3.4-1.fc41` were run from temporary directories, not installed. [Trace 42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) (8 December 2026, 02:24 UTC) recorded the same Xen, kernel and GUI package versions. Before that: [Trace 39](../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt) (5 December 2026, 15:08 UTC) and a read-only `rpm -q` in `dom0` at 22:28 UTC the same day, with the same versions.

> **No longer the newest `security-testing` level:** R4.3 `security-testing` has since published `xen-hypervisor-4.19.6-7.fc41` ([QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt), XSA-543; repository index 4 December 2026 04:47) and `qubes-gui-daemon-4.3.20-1.fc41` / `qubes-gui-dom0-4.3.20-1.fc41` (5 December 2026 15:00; [QSB-127](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-127-2026.txt), [QSB-128](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-128-2026.txt)), and this lab has not installed them. No live test in this repository ran with those packages installed, except that [Trace 42](../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) ran the `qubes-guid` binary from the signed `qubes-gui-daemon-4.3.20-1.fc41` RPM in a temporary directory next to the installed 4.3.18 (`08-MEDIUM`, [report](../advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md); the source-level `v4.3.20` `Xvfb` checks and the Xen builds on `v4.19.6-7` are described in Advisories [47](../advisories/02-outside-threat-model-worth-fixing/47-MEDIUM-gui-daemon-icccm-titlebar-hide-race-and-workarea-crash.md) and [45](../advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md)), and the template package versions below were not re-checked for that 8 December note. [Trace 43](../traces/43-live-gui-v4320-qsb128-border-workaround-and-p402-workarea.txt) did the same temporary-directory run for the QSB-128 border fix, the `gui-override-redirect` workaround and the `_NET_WORKAREA` exit; `qubes-db-4.3.4-1.fc41` (in R4.3 `current-testing` only on 9 December 2026) is not installed either, and [Trace 44](../traces/44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt) ran its binaries from a temporary directory.

| Where | Installed packages (`current` + `security-testing`) |
|---|---|
| `dom0` | `xen-hypervisor-4.19.6-6.fc41`, `kernel-6.18.64-1.qubes.fc41`, `qubes-core-dom0-4.3.53-1.fc41`, `qubes-core-dom0-linux-4.3.26-1.fc41`, `qubes-core-admin-client-4.3.36-1.fc41`, `qubes-core-qrexec-dom0-4.3.15-1.fc41`, `qubes-gui-daemon-4.3.18-1.fc41`, `qubes-db-dom0-4.3.3-1.fc41`, `fwupd-qubes-dom0-2.0.16-3.fc41`, `qubes-notification-daemon-1.1.2-1.fc41`, `qubes-rpm-oxide-0.2.9-1.fc41`, `qubes-input-proxy-1.0.47-1.fc41`, `qubes-manager-4.3.25-1.fc41` |
| `fedora-44-xfce` template | `qubes-core-agent-4.3.48-1.fc44`, `qubes-core-agent-networking-4.3.48-1.fc44`, `qubes-core-qrexec-4.3.15-1.fc44`, `qubes-gui-agent-4.3.21-1.fc44`, `pipewire-qubes-4.3.21-1.fc44`, `qubes-notification-agent-1.1.2-1.fc44`, `fwupd-qubes-vm-2.0.16-3.fc44`, `qubes-pdf-converter-2.2.1-1.fc44`, `qubes-img-converter-1.2.19-1.fc44`, `qubes-gpg-split-2.0.87-1.fc44`, `nftables-1.1.6-2.fc44` |
| `debian-13-xfce` template | `qubes-core-agent 4.3.48-1+deb13u1`, `qubes-core-qrexec 4.3.15-1+deb13u1`, `qubes-gui-agent 4.3.21-1+deb13u1`, `qubes-notification-agent 1.1.2-1+deb13u1`, `qubes-input-proxy-sender 1.0.47-1+deb13u1`, `fwupd-qubes-vm 2.0.16-3+deb13u1`, `qubes-pdf-converter 2.2.1-1+deb13u1`, `linux-image-6.12.118+deb13-amd64` |
| `sys-whonix` (`whonix-gateway-18`) | `whonix-firewall 3:18.9-1`, `onion-grater 3:14.1-1`, `sdwdate 3:28.5-1`, `qubes-whonix 1:25.0-1` |

Qubes present: `sys-net`, `sys-firewall`, `sys-whonix`, `sys-usb`, `personal`, `work`, `untrusted`, `vault`, `anon-whonix`, and the default templates (`fedora-44-xfce`, `debian-13-xfce`, `whonix-gateway-18`, `whonix-workstation-18`).

> **Historical note on `/usr/sbin/qubesdb-daemon` (3–9 December 2026):** Between 3 December 2026 (`04:27 UTC`, when the restore step at the end of [Trace 26](../traces/26-live-qubesdb-11322-pre-and-post-fix-vchan.txt) failed) and 9 December 2026 (`04:31 UTC`), `/usr/sbin/qubesdb-daemon` in the lab `dom0` was a 97,880-byte lab build (`qubes-db` `4.3.3` plus this project's `#11322` header-zeroing change and compiler-warning fixes, SHA-256 `46b2bb70…`) rather than the `qubes-db-4.3.3-1.fc41` package's symlink to `../bin/qubesdb-daemon` (`fb0b4327…`), while `/usr/bin/qubesdb-daemon` and `/usr/lib64/libqubesdb.so` (`93bd2e90…`) had the packaged content. Because `qubesd` starts every qube's QubesDB daemon from `/usr/sbin/qubesdb-daemon`, qubes started in the lab during that window (including during Traces 27–43 and 45) ran that `4.3.3 + #11322` build unless a test started another binary by path; `rpm -V` lines that omitted `qubes-db` did not show it. Put right on 9 December 2026 at `04:31:00 UTC` by restoring `/usr/sbin/qubesdb-daemon -> ../bin/qubesdb-daemon` and packaged timestamps (`rpm -V qubes-db qubes-db-dom0 qubes-db-libs python3-qubesdb qubes-gui-daemon qubes-gui-dom0` clean with zero output before and after [Trace 44](../traces/44-live-qubesdb-v434-upstream-11322-and-s6-pass2-pre-and-post.txt)). The four system qubes that were already running (`sys-usb`, `sys-net`, `sys-firewall`, `sys-whonix`) keep the lab-built daemon until they are next restarted.

## How tests are run

- Qubes was installed unattended with a Kickstart file.
- `dom0` has a virtconsole (`hvc1.sock`) attached to the host. [`dom0-exec-locked.sh`](../scripts/dom0-exec-locked.sh) acquires an exclusive `flock` on `/srv/qubes-lab/vm/hvc1.lock` before calling [`dom0-exec.py`](../scripts/dom0-exec.py) so concurrent runners never interleave console output; scripts passed into `dom0` use 76-character `base64` chunks to stay well below the Linux 4,096-byte canonical TTY line limit.
- Commands inside qubes are run from `dom0` with `qvm-run` (redirecting `</dev/null` when stdin is unused so `qrexec-client` closes cleanly).
- Under nested KVM + Xen PV networking (`xen-netfront` ↔ `xen-netback`), TX checksum offload is disabled on bridge/VIF interfaces (`ethtool -K <iface> tx off`) when capturing TCP streams across NetVMs.
- Packet captures are taken with `tcpdump` inside `sys-net` (`eth0`).

The scripts in [`scripts/`](../scripts/):

| Script | Purpose |
|---|---|
| `prep-qubes-iso.sh` | Fetch and prepare the installer image |
| `install-qubes-vm.sh` | Unattended installation into a virtual disk |
| `boot-qubes-vm.sh` | Start the installed system under QEMU/KVM (`-smp 10 -m 24576`) |
| `dom0-exec-locked.sh` | Serialize `dom0` commands with `flock` around `dom0-exec.py` |
| `dom0-exec.py` | Run one command in `dom0` over `hvc1.sock` and return its exit code |
| `screendump.py` | Take a screenshot of the Qubes X11 display |
| `run-static-analysis.sh` | Run static analysis over the cloned source repositories (expanded on 9 December 2026 from [`124` repositories](../verification/maintainer-triage/upstream-refs-2026-12-04-124repos.json) to **[`204` synced Qubes OS, Whonix 18, Kicksecure, `QubesOS-contrib`, and Mirage repositories](../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json)** plus **[`34` top-used third-party Qubes community repositories](../verification/maintainer-triage/community-repos-2026-12-09-34repos.json)**) |

The scripts use fixed paths under `/srv/qubes-lab` and are published to show how the lab was built. They are not a turnkey installer.

## What the lab can and cannot show

**It can show** how Qubes software, policies, hypervisor page lifetimes, kernel backends, GUI borders, and firewall rules behave on real Qubes OS 4.3.2 packages — including isolated copy-on-write boots of patched `xen.gz`, `/usr/sbin/xenstored`, and `dom0`/VM `6.18.65` kernels ([Traces 26–56](../traces/README.md); Traces 40 and 48 ran in separate, isolated nested-Xen VMs, and Traces 49–50 ran compiled Win64/QEMU-master binaries).

**It cannot show:**

- **Anything about CPU side channels.** Xen runs nested inside KVM on one Intel server CPU, and the lab's installer profile boots Xen with `spec-ctrl=no`, which turns Xen's speculative-execution protections off. That setting belongs to the lab only; it is not what Qubes ships. The Xen microarchitectural notes in [`audit/tcb/`](../audit/tcb/README.md) come from reading source, not from this lab.
- **AMD behaviour, or real laptop hardware** such as physical Wi-Fi cards, physical USB controllers, Coreboot/Heads SPI flash, ACPI S3 suspend/resume, or GPU passthrough.
- **Public-Internet Tor circuit completion.** `sys-net` uses QEMU's built-in user-mode network (`-netdev user`, `10.0.2.15` -> gateway `10.0.2.2`). Direct HTTPS updates through `sys-net` work normally (`fedora-44-xfce`, `debian-13-xfce`, `dom0`), whereas `sys-whonix` Tor directory/ORPort circuits stop at `BOOTSTRAP PROGRESS=10` behind QEMU SLiRP (`whonix-gateway-18` therefore retains `qubes-core-agent 4.3.46-1+deb13u1` / `fwupd-qubes-vm 2.0.16-2+deb13u1` from the ISO while `debian-13-xfce` runs updated `4.3.48-1+deb13u1` / `2.0.16-3+deb13u1`).

Every advisory and trace states whether its proof comes from the live Qubes OS 4.3.2 VM, a real-source compiler/sanitizer build, or a unit test harness.
