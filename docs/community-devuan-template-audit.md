# Community audit: Devuan 6 (excalibur) Qubes template (`waterfish/allinone` and `Lk5tdFo3sg9PmT7/devuan-qports`)

Nothing was added to this template. Every bundled upstream source tarball matches a signed Qubes OS git tag byte for byte, and every shipped binary is either identical to the official Qubes build or was rebuilt bit for bit from those sources plus the published `devuan-qports` overlay.

The port does have real defects. The OpenRC port mis-applies several Qubes hooks, the template ships unlocked `root` and `user` passwords, `/rw` is mounted without `nodev`, and there is no update channel for the Qubes agent packages. None of these was shown to let one qube attack another, so nothing here belongs in the Qubes security bulletin folder.

When a Devuan `sys-firewall` loses its `qubes-firewall` daemon, it can keep forwarding. **Corrected 12 Dec:** this paragraph used to compare 5 of 5 packets leaked before the fix (daemon stopped cleanly) with 0 of 5 after (daemon killed with `SIGKILL`), two different ways of stopping it. A same-build test on bare-metal Qubes OS 4.3.2 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/waterfish__allinone__mail-series/README.md)) shows the patch doesn't change either case: a clean stop leaks 5 of 5 with and without it, the same as upstream Linux templates, and `SIGKILL` leaks 0 of 5 with and without it. What the patch fixes is the case where `qubes-network` (re)starts while `qubes-firewall` isn't running: stock packages turn on forwarding and leaked 5 of 5, the patched ones refuse (`ip_forward=0`) and leaked 0 of 5. In every case the test stopped the daemon by hand, so this shows a fail-open state, not a way for a qube to cause it.

Audited releases: `R4.3-0.0.7` (`allinone.tar.xz` and `allinone-R4.4-dev.tar.xz`), all earlier tarballs back to `0.0.1`, and the signed `R4.3-0.0.5` template RPM. The `Lk5tdFo3sg9PmT7/devuan-qports` fork (2 commits, 2026-10-16) was compared with the `0.0.7` overlay.

## Was anything added?

No. Here is what was checked.

| Check | Result |
|---|---|
| Release signatures, all 8 tarballs | All good, key `5D02 5B36 3774 F244 B5B3 7E17 CFAE 4982 F643 9F05` |
| 28 bundled source archives vs `git archive <tag>` (contents, modes, symlinks, embedded commit ID) | All identical |
| Qubes git tags used | All 25 signed by the Qubes OS signing key `0064428F455451B3EBE78A7F063938BA42CFA724` |
| Alpine `qports` (`c90d379d`) and `qubes-builder-alpine` (`59a01937`) archives | Identical (60/60 and 21/21 files). Not Qubes-signed. |
| `qubes-builder` and its keys | Identical to official `mm_571f0cd1`, no extra keys |
| 151 unique `.deb` files vs the official `+deb13u1` package of the same version | Only overlay changes, plus ELF differences explained below |
| ELF files in `0.0.7` with an official counterpart | 44 of 48 byte-identical, including setuid `qfile-unpacker`, `qrexec-agent` and `qubes-gui` |
| Rebuild of `0.0.7` in `devuan/devuan:excalibur` with `debuild -uc -us` | 24 of 26 `.deb` files byte-identical, 2 explained |
| `0.0.5` template RPM, all 12,587 packaged files vs dpkg md5sums | 0 unexplained mismatches; no extra keys, SSH keys, cron jobs, setuid files or `ld.so.preload` |
| `Lk5tdFo3sg9PmT7/devuan-qports` | Small build tweaks plus per-package `build.sh` downloaders. Nothing malicious. It ships no binaries. |

The four differing ELF files are `qubesdb-daemon` (two versions, built with `SYSTEMD=0` and a pidfile patch) and `qubes-gui-runuser` (two versions, linked on Devuan). Both were rebuilt from the official tag plus the overlay into byte-identical `.deb` files.

The two rebuild differences are explained too. `xserver-xorg-video-dummyqbs_4.3.18-1` differs only in a `DEBIAN/control` version taken from today's Devuan archive. In `qubes-core-agent_4.3.46-1` the rebuilt `qfile-unpacker` differs by 61 bytes with identical code. The shipped copy is byte-identical to the official Qubes 4.3.46 binary (sha256 `3c1eb7a4...4400e`), so the shipped file is the one to trust.

One line of drift was found. `/etc/init.d/qubes-setup-minimal-vm` in the shipped `4.3.46-1` deb has an extra `ret=${PIPESTATUS[0]}` line that matches the `R4.4-dev` overlay, not the `0.0.7` one. It is an unused bashism, not an injection.

### Release hashes

| Release | File | SHA-256 |
|---|---|---|
| 0.0.1 | `allinone.tar.xz` | `0870e65da9476ae74b7e0f33974c44660d04db9b7ada9769970814ec39e96587` |
| 0.0.2 | `allinone.tar.xz` | `2f9553a2d9a80b4b744a8146fb8d3da394077cd4f060d2dd424f9a2e957431f1` |
| 0.0.3 | `allinone.tar.xz` | `58ac4758b07868dac40eae83a3466e64b8e158f086aede841f2429b03ad601ab` |
| R4.3-0.0.4 | `allinone.tar.xz` | `4c78e0f3e9e0633e44375f9e98b670ee613c3a15e14ba4e741154a96a59b35aa` |
| R4.3-0.0.5 | `allinone.tar.xz` | `6e7f8003666579708e550d11f496ae1e1662610e89d912cf258beff0333777e5` |
| R4.3-0.0.6 | `allinone.tar.xz` | `cbc7382fe274a2959852f65fcf32861cb04b6ab23f1b7906770690fbf261b7d3` |
| R4.3-0.0.7 | `allinone.tar.xz` | `c9ca23c388606fa9156984c122f2e09485c0a409619d277c5d7722f0ae76bfc0` |
| R4.3-0.0.7 | `allinone-R4.4-dev.tar.xz` | `4bb9d850e05a63e713cbabfa606702fe92e6026cf57c6ada18d7b8e9f20dca2a` |
| R4.3-0.0.5 | `qubes-template-devuan6-minimal-4.3.0-202605220010.noarch.rpm` | `6cc88d96c0fdb4c4b429bb0c56b612828928504f14b1743dd7093441786fe016` |
| R4.3-0.0.5 | `root.img` inside that RPM | `b9fb81567b1784cce405541276b76b30af951e16815f90d83ca7dc47e40c7522` |

Two limits apply. The signing key is only published in the author's own repository (`pub.asc`, sha256 `e50b460b17131ed4a232774d5814480b509228bc3a2fe8075b7bc69e5f09361b`) and has no outside certification. A good signature proves the releases come from the same key holder, not who that person is. Also, the install docs use `qvm-template install --nogpgcheck`, so you have to check the detached `.asc` yourself.

## Defects in the port

The "Proven on" column keeps evidence tiers apart. "Bare-metal Xen" means [`Trace 62`](../traces/62-baremetal-devuan6-openrc-template-audit-and-hardening.txt) unless [`Trace 64`](../traces/64-baremetal-devuan6-sys-firewall-failopen-and-fix.txt) is named. "Container" means a Devuan excalibur OpenRC container or network namespaces on the lab host. "Code reading" means nothing was executed.

| # | What breaks | Proven on | Security effect |
|---|---|---|---|
| 1 | `root` and `user` both have the password `devuan`, and a getty runs on `hvc0` | Bare-metal Xen: `root P` / `user P` before, `root L` / `user L` after | Root inside a qube isn't a Qubes boundary, but any PAM service you add (sshd, VNC, a screen locker) accepts it |
| 2 | `/dev/xvdb` is mounted on `/rw` without `nodev` (`rw,relatime,discard`). The `fstab` line for `/rw/home` also lacks `nosuid,nodev`, but **corrected 12 Dec:** a running stock AppVM already has `/home` mounted `rw,nosuid,nodev` because the Qubes mount scripts add the flags, so only `/rw` is really affected | Bare-metal Qubes OS 4.3.2, stock template ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/waterfish__allinone__mail-series/README.md)): `/rw rw,relatime,discard`, `/home rw,nosuid,nodev,relatime,discard`. With [`05`](../patches/verified/baremetal-and-community-20261211/05-devuan-builder-security-hardening.diff) or [`07`](../patches/verified/baremetal-and-community-20261211/07-devuan-harden-existing-template.sh): `/rw rw,nodev,relatime,discard` | Weakens an upstream default. Not a boundary break. |
| 3 | No Qubes update channel. Agent packages only change when the author ships a new build. | Code reading and package versions | Upstream fixes are missing, see the next table |
| 4 | `alldeb` `qubes-core-agent-networking 4.3.45-1` can't install next to `localdeb` `qubes-core-agent 4.3.46-1` | Bare-metal Xen: `depends on qubes-core-agent (= 4.3.45-1)` | Following the forum steps downgrades core packages |
| 5 | `qubes-setup-dnat-to-ns` has a missing comma: `"qubes-firewall" "restart"` becomes `qubes-firewallrestart`, so the firewall daemon never reloads after a DNS change | Container: `service 'qubes-firewallrestart' does not exist` | DNS rules in a firewall qube go stale |
| 6 | `qubes-firewall` starts in the background with no `need qubes-sysinit` and no supervisor, while the base forward policy is `accept`. `qubes-network` turns on forwarding even when the firewall table is missing. | Container and namespaces: a "drop" client reached upstream with the daemon down. Bare-metal Xen, boot race ([`Trace 62`](../traces/62-baremetal-devuan6-openrc-template-audit-and-hardening.txt)): did not reproduce, 0 leaked. **Corrected 12 Dec:** [`Trace 64`](../traces/64-baremetal-devuan6-sys-firewall-failopen-and-fix.txt) compared a clean stop before the fix (5 of 5 leaked) with `kill -9` after it (0 of 5). Same-build runs on bare-metal Qubes OS 4.3.2 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/waterfish__allinone__mail-series/README.md)), packets from a "drop" client that reached upstream, stock / patched: clean stop 5 of 5 / 5 of 5; `kill -9` 0 of 5 / 0 of 5; `qubes-network` restarted with the daemon down 5 of 5 / 0 of 5 (`Refusing to enable ip_forward`, so allowed traffic stops too until the firewall is back). With the daemon running, 3 of 3 allowed packets got through on both. | Fail-open when the daemon is not running. The test stopped it by hand; no way for a qube to stop it was shown. Upstream Linux templates behave the same way after a clean stop ([`Trace 01`](../traces/01-live-qubes-firewall-stop-and-restart-race-tcpdump.txt)); for upstream that is a mismatch with the documentation, not a leak (corrected 14 Dec, [advisory 05](../advisories/02-outside-threat-model-worth-fixing/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md)) |
| 7 | `qubes-updates-proxy` can't create its PID directory, and the forwarder takes `127.0.0.1:8082` in the firewall qube itself | Container: `Could not create file /var/run/tinyproxy-updates/tinyproxy.pid`, `FORWARDER_INTERCEPTED_8082` | Template updates through that qube break |
| 8 | `10-qubes-core-agent-features.sh` calls `systemctl` and reports `qubes-firewall=0` to dom0 | Container | Wrong feature report |
| 9 | `vif-route-qubes` calls `/usr/lib/systemd/systemd-sysctl` under `set -e` when `harden-network-interfaces` is on, and `setup-ip` drops the per-interface sysctl step | Container and code reading | Downstream vif setup aborts with exit 127 when that service is enabled |
| 10 | `bind-dirs.sh` never runs, and `qubes-early-vm-config.sh` runs before `/rw` is mounted | Container | `qubes-bind-dirs.d`, `rc.local-early` and `protected-files.d` are ignored |
| 11 | USB and input devices present at boot aren't registered, a keyboard+mouse combo maps to `qubes.InputMouse`, and `input-proxy-arg` is skipped | Container and code reading | Lost keyboard input, device-scoped dom0 input policies don't match |
| 12 | `pipewireset.sh` tests `$EUID`, which `dash` doesn't set, so root gets `XDG_RUNTIME_DIR` under world-writable `/tmp/xdg` | Container | Inside the qube only |
| 13 | `qubes.WaitForRunningSystem` and `qubes.WaitForSession` call `systemctl` (exit 127); `/var/run/qubes-gpg-split` is missing | Container | Functional |

One earlier claim was wrong and is withdrawn here. With IPv6 disabled, the firewall qube loads `table ip6 qubes` with `policy accept` instead of `qubes-ipv6-disabled.nft`, and [`Trace 62`](../traces/62-baremetal-devuan6-openrc-template-audit-and-hardening.txt) shows that live. The cause isn't the Devuan port. The same line, `if [ "$ipt" = "ip6tables" ]`, is in upstream `qubes-core-agent-linux` `network/qubes-iptables` on `main` (`573c5c05`, checked 2026-12-11) and has been since 2023. The script is called with `ipv6`, so the disabled ruleset is never loaded on any template. No security effect has been demonstrated for that upstream behavior.

### Upstream fixes the frozen packages don't have

| Package | Shipped (`localdeb`) | Current R4.3 | Examples of what's missing | Proven on |
|---|---|---|---|---|
| `qubes-core-agent` | 4.3.46-1 | 4.3.48-1 | `qopen-in-vm` format-string crash; `firewall.py` port ranges compared as strings | Container: shipped `qopen-in-vm` exits 139 (SIGSEGV), patched exits 0; port 100 in range 80-443 not blocked before, blocked after |
| `qubesdb` | 4.3.3-1 | 4.3.4-1 | uninitialized `struct qdb_hdr` padding sent over vchan ([#11322](https://github.com/QubesOS/qubes-issues/issues/11322)) | Code reading |
| `qubes-core-qrexec` | 4.3.12-1 | 4.3.15-1 | incomplete trigger-socket writes stall `qrexec-agent` | Code reading |
| `qubes-gui-agent` | 4.3.18-1 | 4.3.21-1 | `DestroyPixmap` hook crash fix | Code reading |
| `qubes-usb-proxy` | 4.3.6 (`alldeb` only) | 4.3.8 | `sys-usb` panic on detach | Code reading |
| `qubes-gpg-split` | 2.0.84-1 (`alldeb` only) | 2.0.89-1 | out-of-bounds write in `process_in()` | Code reading |

## Am I affected?

Run these as root inside a qube based on the Devuan template.

```sh
passwd -S root user                 # "P" means the password is set and unlocked
findmnt -no OPTIONS /rw /home       # /rw missing nodev or /home missing nosuid,nodev means affected
dpkg-query -W -f '${Package} ${Version}\n' qubes-core-agent qubesdb qubes-core-qrexec qubes-gui-agent
grep -n '"qubes-firewall"$' /usr/lib/qubes/qubes-setup-dnat-to-ns   # a hit means the missing-comma bug
```

The template is affected if the first command shows `P`, `/rw` lacks `nodev` or `/home` lacks `nosuid,nodev`, the versions are below the "Current R4.3" column, or the last command prints a line.

## Hardening

Run as root in the Devuan TemplateVM, then shut it down and restart the qubes based on it.

1. Run [`07-devuan-harden-existing-template.sh`](../patches/verified/baremetal-and-community-20261211/07-devuan-harden-existing-template.sh). It locks both passwords, moves APT to `https://mirrors.dotsrc.org/devuan/merged` (the mirror the template already ships with) with `-security` and `-updates`, clears the baked `machine-id`, adds `nodev` to `/dev/xvdb /rw` (matching upstream `qubes-builder-debian` while preserving `/usr/local` bind execution) and `nosuid,nodev` to `/rw/home`, fixes the OpenRC runlevels, and rewrites the broken init scripts and RPC helpers. Note on evidence scope: [`Trace 62`](../traces/62-baremetal-devuan6-openrc-template-audit-and-hardening.txt) ran the pre-update version of this script before the `/dev/xvdb /rw` `nodev` `sed` line was added. [`Trace 64`](../traces/64-baremetal-devuan6-sys-firewall-failopen-and-fix.txt) ran the current version (`8e4137bf...`) on bare-metal Xen, and the booted qube's `/proc/mounts` then showed `/dev/xvdb /rw ext4 rw,nodev,relatime,discard` and `/dev/xvdb /home ext4 rw,nosuid,nodev,relatime,discard`. **Corrected 12 Dec:** the earlier version of this script used `https://deb.devuan.org/merged`. That name is a round robin of volunteer mirrors, and none of them has a certificate for it, so `apt-get update` failed afterwards (exit 100, `certificate verify failed`). The current script was run on bare-metal Qubes OS 4.3.2 and `apt-get update` then exits 0 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/waterfish__allinone__mail-series/README.md)). If you ran the old version, run the current one again, or replace `deb.devuan.org/merged` with `mirrors.dotsrc.org/devuan/merged` in `/etc/apt/sources.list`. The resulting `fstab` lines are:

   ```text
   /dev/xvdb		/rw			auto	noauto,defaults,discard,nodev	1 2
   /rw/home /home none noauto,bind,defaults,nosuid,nodev 0 0
   ```

2. To fix the init-system bugs at the source and get current upstream code, rebuild the Qubes packages with [`06-devuan-qports-security-hardening.diff`](../patches/verified/baremetal-and-community-20261211/06-devuan-qports-security-hardening.diff) on the latest signed R4.3 tags, and build new templates with [`05-devuan-builder-security-hardening.diff`](../patches/verified/baremetal-and-community-20261211/05-devuan-builder-security-hardening.diff).

## Verify after hardening

Restart a qube based on the template and check again:

```sh
passwd -S root user                 # expect "L" for both
findmnt -no OPTIONS /rw             # expect nodev in the list
findmnt -no OPTIONS /home           # expect nosuid and nodev in the list
```

## Patches

| File | SHA-256 | Checked |
|---|---|---|
| [`05-devuan-builder-security-hardening.diff`](../patches/verified/baremetal-and-community-20261211/05-devuan-builder-security-hardening.diff) | `b302cb67fe552585e99774ca50efb949cd38ff2affe2ef4aac32387fe62b087a` | **Replaced 12 Dec with v2** (`git am` or `patch -p1` from the root of the unpacked `allinone` release; paths start with `builder-devuan/`). The first version used `https://deb.devuan.org/merged`, which fails over HTTPS; the build only finished because `distribution.sh` fell back to the next mirror. v2 keeps the mirrors the release already uses and adds only `-updates` (stock already has `-security`). v2 was built into a `devuan6-minimal` template and run on bare-metal Qubes OS 4.3.2: passwords `L`, `/rw` `nodev`, `apt-get update` exit 0, firewall chain and file copy work ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/waterfish__allinone__mail-series/README.md)) |
| [`06-devuan-qports-security-hardening.diff`](../patches/verified/baremetal-and-community-20261211/06-devuan-qports-security-hardening.diff) | `3c0ddd73d5d3aa8c42f06b7ee83373feb6d5cadcbec849839f92620f69e1509b` | `patch -p1 --dry-run` on the `0.0.7` `devuan-qports` tree; all 7 patched source packages built with `dpkg-buildpackage` in a Devuan container and passed the post-fix checks |
| [`07-devuan-harden-existing-template.sh`](../patches/verified/baremetal-and-community-20261211/07-devuan-harden-existing-template.sh) | `6096b12087738da1990194063f2adc878d93bf0101bb33fea5543b3c5aaf5bd7` | **Replaced 12 Dec with v2**, which differs only in the APT mirror (`https://mirrors.dotsrc.org/devuan/merged` instead of `https://deb.devuan.org/merged`). The previous version (`8e4137bf...`, run in [`Trace 64`](../traces/64-baremetal-devuan6-sys-firewall-failopen-and-fix.txt); an earlier one in [`Trace 62`](../traces/62-baremetal-devuan6-openrc-template-audit-and-hardening.txt)) left `apt-get update` failing with exit 100. On bare-metal Qubes OS 4.3.2, v2 followed by `apt-get update` exits 0 on both the stock and the v2-built template ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/waterfish__allinone__mail-series/README.md)) |

## What was tested and what wasn't

| Evidence | Scope |
|---|---|
| Hash, signature and reproducibility work | Every tarball, tag, `.deb` and the `0.0.5` RPM, as listed above |
| Bare-metal Xen 4.19.6 ([`Trace 62`](../traces/62-baremetal-devuan6-openrc-template-audit-and-hardening.txt)) | Stock vs hardened template as a three-qube firewall chain: passwords, `/rw` and `/home` flags, OpenRC runlevels, the `alldeb`/`localdeb` version clash, the IPv6 table, and a fail-open attempt (0 leaked before and after) |
| Bare-metal Xen 4.19.6 ([`Trace 64`](../traces/64-baremetal-devuan6-sys-firewall-failopen-and-fix.txt)) | Unpatched `sys-firewall` with the daemon stopped: 5 of 5 leaked. Rebuilt packages plus the current hardening script: `/rw` `nodev` and `/home` `nosuid,nodev` live, 0 of 5 after `kill -9`, 0 of 5 with the table missing (`qubes-network` refused to forward), 3 of 3 allowed packets delivered |
| Devuan excalibur containers and network namespaces | Every container row above, before and after the patches |
| Bare-metal Qubes OS 4.3.2, 12 Dec ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6cc675df5f28264c829184c2385d64a8cc78043d/proofs/waterfish__allinone__mail-series/README.md)) | Three templates built with `builder-devuan` from the `0.0.7` release (stock; the mailed patches; `05` v2 with the `06` packages), each run as a `sys-firewall` in a three-qube chain: firewall running, `kill -9`, clean stop, `qubes-network` restarted with the daemon down, normal use after restart (qrexec, file copy, `apt-get update` through `qubes.UpdatesProxy`), and the `07` script old and new |

Not tested: physical USB passthrough in a Devuan `sys-usb`, and the `0.0.1`, `0.0.3` and `0.0.4` RPM downloads. The boot-time start race was never reproduced on real Xen; Trace 64 stopped the daemon by hand. In the patched port a clean `SIGTERM` stop of `qubes-firewall` still deletes its table while forwarding stays on, the same as upstream Linux templates; only a restart of `qubes-network` then refuses to forward.
