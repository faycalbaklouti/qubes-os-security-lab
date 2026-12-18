# Full-saturation patches: 133 files for 124 repositories (9 December 2026)

The Qubes OS R4.3 audit covered `100%` of the `109` official components in `qubes-builderv2/example-configs/qubes-os-r4.3.yml`, plus `15` Whonix 18 and Kicksecure repositories ([manifest of the 124 upstream heads](../../../verification/maintainer-triage/upstream-refs-2026-12-04-124repos.json), [coverage ledgers and hostile review reports](../../../verification/verified-patches/saturation/README.md)). Every file was compiled with `-Werror`, tested with sanitizers, `qtest` or containers, and reviewed adversarially.

None is a Qubes security bulletin issue. Their advisories, `37` to `44`, are in the [outside-threat-model folder](../../../advisories/02-outside-threat-model-worth-fixing/README.md). The most important fixes are a lock leak that stops qube shutdown when domain IDs run out, YubiKey login that skips the key, PCI options that turn on in dom0 when set to `False` (merged upstream), and qube popups above the lock screen.

## Folders

| Folder | What the patches fix |
|---|---|
| [s1-xen-boot](s1-xen-boot/)<br>`20` files | Xen on R4.3: running out of domain IDs freezes qube shutdown, a stubdomain can write past an interrupt table, plus hypervisor and boot fixes. Advisory: [`37-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/37-MEDIUM-xen-r43-domctl-lock-leak-pt-irq-bounds-and-boot-hardening.md). |
| [s2-qemu-stubdom](s2-qemu-stubdom/)<br>`8` files | QEMU 9.0.2 in R4.3 stubdomains lacks upstream device fixes, and the HVM GUI agent leaks grant pages. Advisory: [`38-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/38-MEDIUM-qemu-902-stubdom-xhci-rtl8139-ide-and-gui-grant-leak.md). |
| [s3-linux-kernel](s3-linux-kernel/)<br>`20` files | Linux 6.18: a USB client can make `sys-usb` use freed memory, a qube can stall its net qube, plus driver and module fixes. Advisory: [`39-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md). |
| [s4-dom0-wm-gui](s4-dom0-wm-gui/)<br>`22` files | Qube popups can show above the lock screen, plus window-manager, GUI and markup fixes in dom0. Advisory: [`43-LOW`](../../../advisories/02-outside-threat-model-worth-fixing/43-LOW-dom0-window-managers-xfwm4-i3-awesome-gui-daemon-and-qui-markup.md). |
| [s5-admin-salt-ansible-aem](s5-admin-salt-ansible-aem/)<br>`27` files | PCI options set to `False` turn on in dom0, backup restore corrupts device modes, plus Salt, Ansible, AEM and builder fixes. Advisory: [`42-MEDIUM`](../../../advisories/02-outside-threat-model-worth-fixing/42-MEDIUM-pci-permissive-truthiness-backup-device-modes-remote-support-salt-ansible-and-aem.md). |
| [s6-ipc-unpacker-usb-auth](s6-ipc-unpacker-usb-auth/)<br>`23` files | Opt-in YubiKey login skips the key when its secret file is empty or malformed, an IPv6 firewall change fails open, plus smaller IPC fixes. Advisory: [`41-MEDIUM-OPTIN`](../../../advisories/02-outside-threat-model-worth-fixing/41-MEDIUM-OPTIN-yubikey-pam-firewall-ipv6-rdnss-qfile-unpacker-qrexec-and-u2f.md). |
| [s7-windows-tools-pvdrivers](s7-windows-tools-pvdrivers/)<br>`6` files | Opt-in Qubes Windows Tools: URLs and files sent to a Windows qube can start programs, any local user can get SYSTEM, plus PV-driver fixes. Advisory: [`40-MEDIUM-OPTIN`](../../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md). |
| [s8-whonix-kicksecure](s8-whonix-kicksecure/)<br>`7` files | Whonix-Workstation lets IPv6 UDP and ICMPv6 out, `tirdad` breaks SYN cookies, and `replace-ips` follows a user's symlinks as root. Advisory: [`44-LOW`](../../../advisories/02-outside-threat-model-worth-fixing/44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md). |

Each folder has a `SHA256SUMS.txt`.

## Where they were sent

Status on 17 December 2026. Each advisory's upstream section has the full table.

| Folder | Upstream |
|---|---|
| s1 | The lock leak is [qubes-issues#11354](https://github.com/QubesOS/qubes-issues/issues/11354) (`P: default`) with the PGP-signed pull request [qubes-vmm-xen#226](https://github.com/QubesOS/qubes-vmm-xen/pull/226), both open. The interrupt-table bug went privately to the Xen security team on 10 December 2026 and as an RFC to xen-devel on 11 December, with no reply and no fix in Xen `staging`. The `pvgrub2` command-line fix was mailed to the GRUB development list on 12 December as patch 2 of an RFC. No submission is recorded for the rest. |
| s2 | The QEMU backports and an R4.3 backport pull request were not sent: QEMU needs human-written mail and a real-name sign-off, and nothing was shown escaping the qube's own stubdomain. `hw/usb/xen-usb.c` was reported to the Xen security team on 10 December 2026, with no reply. The bundled [qubes-issues#11326](https://github.com/QubesOS/qubes-issues/issues/11326) was closed by this audit on 4 December 2026 without a maintainer reaction. |
| s3 | Three USB/IP RFC series went to linux-usb on 11 and 12 December 2026, and the USB maintainer refused them. The `xen-netback` control-ring fix went to netdev and xen-devel on 12 December, with a copy to the Xen security team, and has no reply. [v4l2loopback#685](https://github.com/v4l2loopback/v4l2loopback/pull/685) is open. |
| s4 | The lock-screen fix is [qubes-gui-daemon#201](https://github.com/QubesOS/qubes-gui-daemon/pull/201), open since 13 December 2026. The window-manager patches were not sent: no user or security impact was shown, and marmarek asked that we not send minor pull requests. |
| s5 | For PCI, marmarek merged [qubes-core-admin#1009](https://github.com/QubesOS/qubes-core-admin/pull/1009) on 11 December 2026, and [qubes-issues#11357](https://github.com/QubesOS/qubes-issues/issues/11357) is closed; its labels show the fix in the R4.3 current-testing repository for dom0, not yet in stable. The AEM label check later went upstream as [qubes-issues#11382](https://github.com/QubesOS/qubes-issues/issues/11382) with [qubes-antievilmaid#49](https://github.com/QubesOS/qubes-antievilmaid/pull/49), both open. |
| s6 | The YubiKey fix is [qubes-app-yubikey#25](https://github.com/QubesOS/qubes-app-yubikey/pull/25), open since 12 December 2026, with no qubes-issues ticket. No submission is recorded for the rest, apart from `u2f` items that others had already reported. |
| s7 | See [`../qwt-win64-upstream/`](../qwt-win64-upstream/README.md), for the upstream versions. Issues and pull requests are open. The maintainer approved three pull requests. |
| s8 | The workstation firewall is [Whonix/whonix-firewall#21](https://github.com/Whonix/whonix-firewall/issues/21) with pull request [#22](https://github.com/Whonix/whonix-firewall/pull/22), and `replace-ips` is [Whonix/qubes-whonix#10](https://github.com/Whonix/qubes-whonix/issues/10) with pull request [#11](https://github.com/Whonix/qubes-whonix/pull/11), all open. The `anon-verify` fix is upstream in `anon-gw-anonymizer-config` `3:22.1-1`. `tirdad`, `sdwdate-gui`, `tor-ctrl` and the Kicksecure add-on were reported in an OpenPGP mail to the Whonix and Kicksecure lead developer on 10 December 2026. |

<details>
<summary>Folder details</summary>

### `s1-xen-boot/` (20 files)

The Xen `4.19.6-7` R4.3 `Patch 1011` `domctl_lock` leak (proof on a live nested Xen), the Ring -1 heap out-of-bounds bit write of `bind_pt_irq` `device` / `intx`, CPU-differential fixes of `x86_emulate`, `-Werror` builds for VT-d, AMD-Vi, `libelf`, `lz4` and `libxenguest`, `pvgrub2`, and TrenchBoot `grub2` ([`SHA256SUMS.txt`](s1-xen-boot/SHA256SUMS.txt)). Retire `xen-qemu/11327-01` when you rebase onto `4.19.6-7` in `security-testing`, which ships `0510-xsa543.patch` for [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt) / `XSA-543`. Followed by [`../post-saturation/p1-xen-419/`](../post-saturation/p1-xen-419/README.md) (`18` patches, [Trace 40](../../../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt)).

### `s2-qemu-stubdom/` (8 files)

Credited upstream backports for the QEMU `9.0.2` stubdomain (`CVE-2026-17588` + `CVE-2026-111819` xHCI re-entrancy, `rtl8139` / `net.c` loopback padding, IDE `nsector=0` `SIGFPE`, `host-libusb`), plus the grant-page leak of the R4.3 `qubes-gui.c` and `vchan-socket-proxy` (`[1551/1551]` with `--enable-werror` and `43/43` upstream `qtest`s: [`SHA256SUMS.txt`](s2-qemu-stubdom/SHA256SUMS.txt)). `01b` and `02` were refreshed on 5 December 2026 for a standalone `git am --whitespace=error` on `origin/main`. Followed by [`../post-saturation/p3-qemu-902/`](../post-saturation/p3-qemu-902/README.md) (`18` patches).

### `s3-linux-kernel/` (20 files)

The Linux `6.18.65` `usbip-host` use-after-free (crediting `djnn.sh`), the negative offset of `xen-pciback` (`-0xff0`), the control-ring spin and lockless Toeplitz bounce buffer of `xen-netback`, `gntdev-dmabuf` SG / `GFN 0`, `gntalloc`, `xenbus`, `xen-blkback`, `privcmd` `.mremap` / `.open`, `v4l2loopback v0.15.3` (a live KASAN `usercopy` BUG -> clean), `dummy-psu` (`D0`–`D6`), and the removal of `u2mfn` (`-Werror` Kbuild: [`SHA256SUMS.txt`](s3-linux-kernel/SHA256SUMS.txt)). Followed by [`../post-saturation/p2-linux-618/`](../post-saturation/p2-linux-618/README.md) (`13` patches, including `0006`, the `gntdev` `copy_to_user()` fix).

### `s4-dom0-wm-gui/` (22 files)

Fixes verified on the real components: `xfwm4` (`4.18` / `4.20`), `i3` (`4.25.1`, ASan `9 -> 0` errors), `i3-settings-qubes`, `awesome` (`4.3`), `qubes-gui-daemon` (`0` `-Wno-*` flags), `qubes-gui-agent-linux` (1:1 mouse with `Xorg 21.1.23` verified), the `event10+` sudoers of `input-proxy`, Pango markup in `qui`, `desktop-linux-menu`, `qubes-manager` and `video-companion` ([`SHA256SUMS.txt`](s4-dom0-wm-gui/SHA256SUMS.txt)). `qubes-desktop-linux-manager-main.patch` was refreshed on 5 December 2026 for `black -l88`, and `qubes-gui-daemon-{main,r43}.patch` are compatible with `v4.3.20`. Followed by [`../post-saturation/p4-gui-x11/`](../post-saturation/p4-gui-x11/README.md), [live Trace 39](../../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt) and [live Trace 42](../../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt).

### `s5-admin-salt-ansible-aem/` (27 files)

The truthiness of PCI `permissive="False"` in `qubes-core-admin`, restoring Qubes 4.3 `<device>` modes and `qvm-console` in `core-admin-client`, the `uid 0` fallback of `qfile-dom0-unpacker` (`--ignore-size-limit` `0` kept), `sshd` in `qubes-remote-support`, `qubes-ansible*`, `qubes-mgmt-salt*`, `qubes-salt`, `qubes-antievilmaid`, `tpm-extra`, `rpm-oxide`, `fwupd`, `infrastructure`, and `builder-{rpm,debian}` ([`SHA256SUMS.txt`](s5-admin-salt-ansible-aem/SHA256SUMS.txt)). Followed by [`../post-saturation/p5-ipc-userspace/`](../post-saturation/p5-ipc-userspace/README.md), [`p6-qubesd-net-whonix/`](../post-saturation/p6-qubesd-net-whonix/README.md) and [`pass2-unified/`](../post-saturation/pass2-unified/README.md).

### `s6-ipc-unpacker-usb-auth/` (23 files)

Fixes for the empty, malformed and NitroKey key cases of the opt-in `qubes-app-yubikey` PAM module, the fail-open of the `qubes-firewall` IPv6 `%iface` RDNSS, cross-device `umount2` and `chroot` hardening of `qfile-unpacker` (`0` leaked mounts), the `policy.sock` fallback of `qrexec` `RemoteVM` (`47/47` socket tests), `u2f` `CTAPHID.CBOR`, `split-gpg*`, `split-ssh`, `usb-proxy`, `qubesdb`, `vchan-xen`, `linux-utils`, the `pdf` / `img` converters, `snapd-helper` and `shutdown-idle` ([`SHA256SUMS.txt`](s6-ipc-unpacker-usb-auth/SHA256SUMS.txt)). `split-gpg`, the `mypy --strict` fix of `split-gpg2`, and `usb-proxy` `main` were refreshed on 5 December 2026. `qubes-app-linux-usb-proxy-main.patch` and `-r43-v438.patch` (`68031959...`, rebased on 9 December 2026 onto `v4.3.8` `ae8b6034f7`) are byte-identical to the files in [`../post-saturation/p5-ipc-userspace/`](../post-saturation/p5-ipc-userspace/README.md); apply them once.

### `s7-windows-tools-pvdrivers/` (6 files)

The opt-in QWT (`qubes-windows-utils`, `qubes-core-agent-windows`, `qubes-gui-agent-windows`): the local `SYSTEM` pipe escalation, filtering of `OpenURL` / `OpenInVM`, and a `%` format fix in the logger; apply with `git am --keep-cr`. Plus the Windows PV-driver submodules `pvdrivers-xenvif`, `pvdrivers-xenbus` and `pvdrivers-xeniface` (`llvm-mingw` `-Werror` and `15/15` ASan suites: [`SHA256SUMS.txt`](s7-windows-tools-pvdrivers/SHA256SUMS.txt)).

### `s8-whonix-kicksecure/` (7 files)

The `whonix-firewall` block of IPv6 traffic other than TCP on the workstation, and `iifname` of `EXTERNAL_*` on the gateway, the stateless SYN-cookie / PAWS fix of `tirdad`, a guard against `/home/user` symlinks and FIFOs in `replace-ips` of `qubes-whonix`, `sdwdate-gui` (`3b694602`), `0600` key permissions in `tor-ctrl` and `anon-gw-anonymizer-config`, and `qubes-core-admin-addon-kicksecure` ([`SHA256SUMS.txt`](s8-whonix-kicksecure/SHA256SUMS.txt)). `anon-gw-anonymizer-config` was rebased onto `3:22.1-1` `d498a4a`, where `anon-verify` `has.bsh` was merged upstream, and `qubes-whonix` and `whonix-firewall` were refreshed on 5 December 2026. Followed by [`../post-saturation/p6-qubesd-net-whonix/whonix-firewall.patch`](../post-saturation/p6-qubesd-net-whonix/README.md).

</details>

## Patch order

Every patch here was audited and tested **on top of** this project's earlier `102` verified replacement and frontier patches (`233` patches as of 4 December 2026). It now sits beneath **94 post-saturation and unified Pass-2 patch files** in [`../post-saturation/README.md`](../post-saturation/README.md) and **66 expansion and community patch files** in [`../expansion/README.md`](../expansion/README.md), for a repository total of **395 verified patch files** across **56 non-QSB advisories**: `37`–`44` here and `45`–`50` in `post-saturation/`, all under [`advisories/02-outside-threat-model-worth-fixing/`](../../../advisories/02-outside-threat-model-worth-fixing/README.md).

## Files refreshed from 5 to 8 December 2026

On **5 December 2026**, **9** patch files and their `SHA256SUMS.txt` manifests were refreshed in place to apply with `git am --whitespace=error` on `origin/HEAD` and pass CI lint: `01b` and `02` in `s2-qemu-stubdom/`; `qubes-desktop-linux-manager-main.patch` in `s4-dom0-wm-gui/`; `qubes-app-linux-split-gpg-main.patch`, the `mypy --strict` fix of `qubes-app-linux-split-gpg2-main.patch`, and `qubes-app-linux-usb-proxy-main.patch` in `s6-ipc-unpacker-usb-auth/`; and `anon-gw-anonymizer-config.patch` (rebased onto `3:22.1-1` `d498a4a`), `qubes-whonix.patch` and `whonix-firewall.patch` (`95/95` dry-run assertions) in `s8-whonix-kicksecure/`.

On **6 December 2026**, in [`s6-ipc-unpacker-usb-auth/`](s6-ipc-unpacker-usb-auth/), `qubes-core-qubesdb-main.patch` was rebased onto `qubes-core-qubesdb` `main` `ec67cc96a3`, which already contains the `#11322` header fix (upstream pull request `#86`). It applies there in two commits. Do **not** apply the `11322-*-main` files in [`userspace-c/`](../userspace-c/README.md) first. In [`s2-qemu-stubdom/`](s2-qemu-stubdom/) the descriptions in `01b-qubes-gui-agent-xen-hvm-stubdom-main.patch` and `02-qubes-vmm-xen-stubdom-linux-s2.patch` were corrected (commit messages, and in `02` also one comment in `rootfs/init`; no code change). In [`s4-dom0-wm-gui/`](s4-dom0-wm-gui/) the author line of `qubes-desktop-linux-manager-main.patch` was corrected.

On **7 December 2026**, three files in [`s5-admin-salt-ansible-aem/`](s5-admin-salt-ansible-aem/) were replaced. In `qubes-core-admin-s5b-main.patch`, only one 82-character line in commit 3/7 was wrapped for upstream's `black -l80` job, as part of the lint-cleaned `qubes-core-admin` `main` stack on `da440b65e2`. `qubes-core-admin-linux-s5b-main.patch` was rebased onto `qubes-core-admin-linux` `main` `062c87ba0d`, which merged upstream pull request `#238` (commit `cfea834`: `qfile-dom0-unpacker.c` now checks `UPDATES_MAX_BYTES` and `UPDATES_MAX_FILES` itself); commit 1/3 keeps only the user-name check because upstream rejects invalid limits. In `qubes-core-admin-linux-s5b-r43.patch` the code is unchanged: `release4.3` doesn't have `cfea834`, so commit 1/3 keeps its own limit check. In both `qubes-core-admin-linux` files one paragraph of the commit 2/3 message (`zvol_is_qubes_volume`) was corrected: the old script printed 0 for partitions p1 to p9, while for p10 and above it failed and left udev's default in place. Container builds, unit tests and sanitizer probes only. No live test. `SHA256SUMS.txt` is updated.

On **8 December 2026**, in [`s5-admin-salt-ansible-aem/`](s5-admin-salt-ansible-aem/), `qubes-core-admin-s5b-main.patch` was rebased onto `qubes-core-admin` `main` `73933dd1f5` (upstream pull requests `#929`, `#991`, `#993`). Only context and line numbers changed in two `qubes/ext/pci.py` hunks, with no `+`/`-` line; the stack tree is `035f75e8fb0c`, and the file no longer applies on `da440b65e2`. In [`s4-dom0-wm-gui/`](s4-dom0-wm-gui/), `qubes-manager-main.patch` was rebased onto `qubes-manager` `main` `55a87fe7ae` together with [`../frontiers/qubes-manager-main.patch`](../frontiers/qubes-manager-main.patch), on which it stacks; only offsets changed. Both `main` files and their `release4.3` twins (`qubes-manager-r43.patch` here and in `../frontiers/`) were re-authored to `faycalbaklouti <faycalbaklouti@users.noreply.github.com>`, with the trees `c60c200445db` and `5e43de682497` unchanged. In [`s6-ipc-unpacker-usb-auth/`](s6-ipc-unpacker-usb-auth/), the new `qubes-core-qubesdb-r43-v434.patch` carries the same 2 commits as `qubes-core-qubesdb-main.patch`, exported from `release4.3` `v4.3.4` (`ec6e82998c`); the older `qubes-core-qubesdb-r43.patch` stays for `v4.3.3` trees. Container builds and tests only. `SHA256SUMS.txt` is updated in all three folders.

<details>
<summary>Review records</summary>

The four files corrected on 6 December passed the [`claude-fable-5-2` P7 review](../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) (round 3: PASS for all four files).

The three files replaced on 7 December passed `claude-fable-5-2` ([P7 review](../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md), rounds 4–6) and `gemini-4-carbon` ([cross-signoff](../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md), Rounds 6–7).

All six rebased files of 8 December and both `r43` twins passed `claude-fable-5-2` ([`fable-5-2-dec08-rebases-review.md`](../../../verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1–R2 / [`fable-5-2-p7-pass2-and-rebases-review.md`](../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) R7–R8) and `gemini-4-carbon` ([`gemini-4-carbon-post-saturation-cross-signoff-review.md`](../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) R8–R9). Non-blocking notes from `claude-fable-5-2`: `verify_hdr()` against `sanitize_hdr()` in the message of `qubes-core-qubesdb` `s6` commit 2/2, and `rpm_spec/core-dom0.spec.in` `%files` if you build an RPM with `pass2-unified/qubes-core-admin-main.patch`.

</details>

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
