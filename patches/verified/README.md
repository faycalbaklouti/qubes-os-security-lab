# Verified patch suite (10 December 2026)

The 405 verified patch files cover all 204 audited official Qubes OS, Whonix, Kicksecure, contrib and Mirage repositories and all 34 audited community repositories. Each was compiled with `-Werror` or tested with `pytest` or `cargo test`, and reviewed by models of more than one family. The traces show live Qubes OS 4.3.2 runs for some patches. [docs/submissions.md](../../docs/submissions.md) lists upstream submissions and their current state.

## What is in this folder

- [`core-python/`](core-python/README.md), [`userspace-c/`](userspace-c/README.md), [`linux-kernel/`](linux-kernel/README.md), [`xen-qemu/`](xen-qemu/README.md): 82 patch files. Replacements, each fixing one problem, for all 18 withdrawn third-pass and fourth-pass bundles in [`../WITHDRAWN.md`](../WITHDRAWN.md)
- [`frontiers/`](frontiers/README.md): 20 patch files. Patch series for 15 Qubes OS 4.3, Whonix and Kicksecure repositories.
- [`saturation/`](saturation/README.md): 133 patch files. The remaining repositories and the TCB subsystems, line by line, across all 124 official Qubes OS R4.3 and Whonix and Kicksecure repositories.
- [`post-saturation/`](post-saturation/README.md): 94 patch files. The completion of the line-by-line coverage (100%) and of the stateful fuzzing, plus the unified Pass-2 commits.
- [`expansion/`](expansion/README.md): 76 patch files. The 80 repositories added in the expansion to 204, and the 34 top community repositories.

The first group targets `main` and `release4.3`, plus the Qubes R4.3 builds `xen-4.19.6-6`, `qemu-9.0.2` and `linux-6.18.65`. The frontier patches are explained in [Advisories `32` to `36`](../../advisories/02-outside-threat-model-worth-fixing/README.md).

The saturation patches cover the 124 repositories of `qubes-os-r4.3.yml` and Whonix and Kicksecure ([124-repo ref manifest](../../verification/maintainer-triage/upstream-refs-2026-12-04-124repos.json), Advisories `37` to `44`, [coverage ledgers and 16 hostile reviews](../../verification/verified-patches/saturation/README.md)).

The post-saturation patches are explained in Advisories `45` to `50` and [`08-MEDIUM`](../../advisories/01-in-qubes-threat-model-qsb/08-MEDIUM-gui-daemon-override-redirect-three-side-frame-clip-and-qube-name-cover.md), with [Traces 39 to 44](../../traces/README.md) and the [post-saturation review ledger](../../verification/verified-patches/post-saturation/README.md).

### The expansion folders

The expansion covers all 80 newly audited QubesOS, Whonix 18, Kicksecure, `QubesOS-contrib` and Mirage repositories, 204 in all. It also covers all 34 top-used Qubes community repositories and 2 development branches on Codeberg, 238 repositories in all ([34-repo community manifest](../../verification/maintainer-triage/community-repos-2026-12-09-34repos.json), [expansion review ledger](../../verification/verified-patches/expansion/README.md)).

- [`c1-top-community/`](expansion/c1-top-community/README.md): `wyng-backup` `main` and `09alpha`, `wyng-util-qubes` `main` and `10alpha`, `maqp/tfc`, `securedrop-client`, `securedrop-workstation`, `Qubes-Community/Contents`. 8 patches, advisory [`55-HIGH-COMMUNITY`](../../advisories/02-outside-threat-model-worth-fixing/55-HIGH-COMMUNITY-wyng-backup-plaintext-downgrade-wyng-util-qubes-securedrop-and-tfc.md), Round 3, both reviewers 8/8 PASS.
- [`c2-community-vpn-mirage-hardening/`](expansion/c2-community-vpn-mirage-hardening/README.md): community VPN, `mirage-qubes`, `Qubes-VM-hardening` and NixOS. 11 patches, advisory [`54-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/54-MEDIUM-community-vpn-support-mirage-qubes-vm-hardening-and-nixos.md), Round 3, both 11/11 PASS.
- [`e4-qubes-extra/`](expansion/e4-qubes-extra/README.md): `QubesOS`. 12 patches, advisory [`53-HIGH-OPTIN`](../../advisories/02-outside-threat-model-worth-fixing/53-HIGH-OPTIN-qubes-archlinux-template-pacman-master-secret-key-builderv2-and-extra-repos.md), both reviewers 12/12 PASS.
- [`e1-whonix-priv-browser/`](expansion/e1-whonix-priv-browser/README.md): 7 patches, advisory [`51-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/51-MEDIUM-whonix-kicksecure-setup-wizard-tor-control-panel-tb-starter-tb-updater-and-bindp.md).
- [`e2-whonix-net-system/`](expansion/e2-whonix-net-system/README.md): 15 patches, advisory [`52-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/52-MEDIUM-whonix-kicksecure-apparmor-pam-helpers-corridor-hardened-kernel-kloak-and-live-config.md).
- [`c3-community-salt-split-tools/`](expansion/c3-community-salt-split-tools/README.md): community Salt and Ansible, and split `qrexec`. 12 patches, advisory [`56-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/56-MEDIUM-community-shared-folders-shaker-qusal-ansible-qubes-pass-and-split-tools.md), Round 3, both 12/12 PASS.
- [`e3-contrib-mirage/`](expansion/e3-contrib-mirage/README.md): Mirage firewall and `QubesOS-contrib`. 10 patches, advisory [`57-MEDIUM`](../../advisories/02-outside-threat-model-worth-fixing/57-MEDIUM-mirage-firewall-split-git-qubes-tunnel-and-contrib-packages.md), both reviewers 10/10 PASS.
- [`v3-windows-gui/qubes-gui-agent-windows-gw1.patch`](expansion/v3-windows-gui/README.md): `GW-1`. 1 patch, advisory [`40-MEDIUM-OPTIN`](../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md).

### Companion `.diff` folders and later bundles

Separate folders and `.diff` files prevent double counting in the `.patch` totals:

- [`xen-upstream-staging/`](xen-upstream-staging/README.md): 5 diffs on `xen.git` `staging` and `stable-4.19` ([Trace 48](../../traces/48-booted-xen-staging-vtd-bind-pt-irq-ring-minus1-gp.txt)).
- [`qemu-upstream-master/`](qemu-upstream-master/README.md): 3 diffs on QEMU `master` `7223ad1c9ba3` ([Trace 50](../../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt)).
- [`qwt-win64-upstream/`](qwt-win64-upstream/README.md): 8 diffs for the Win64 QWT and the `xenbits` PV drivers, checked with Wine 10.0 ([Trace 49](../../traces/49-wine10-win64-qwt-openurl-openinvm-pipe-and-gui.txt)).
- [`full-tcb-20261210/`](full-tcb-20261210/README.md): 19 diffs for `split-gpg2#43`, `core-admin#1011`, `core-admin-addon-whonix#32`, `desktop-linux-manager#365`, the Mirage OpenBSD-flip v2 and `shared-memory-ring`, the `#9717` `/dev/xen` Stage-1 prototype, the `6.18.66-2` backports and `securedrop-workstation` `3adb253708` ([Traces 51 to 56](../../traces/README.md)).
- [`baremetal-and-community-20261211/`](baremetal-and-community-20261211/README.md), 11 December 2026: 8 diffs and 1 template hardening script checked with `sh -n`. They cover the microphone detach of `qubes-gui-daemon#198` (`#11368`), the GuiVM `ask` scoping of `qubes-core-qrexec#260` (`#11367`, closed as intended behaviour: don't apply it), `qubes-core-wg` v2, the Devuan 6 template builder, qports and in-place hardening, and QWT `xencrsh` v2 (bare-metal Traces 57 to 62).
- [`ecosystem-xenstored-20261211/`](ecosystem-xenstored-20261211/README.md), 11 December 2026: 54 patches for Heads, Xen `xenstored` and `xenconsoled`, Qubes core and dom0 tools, and sibling or community projects. Another 11 Qubes core patches prepared as pull requests are in [`qubes-core-pr-queue/`](ecosystem-xenstored-20261211/qubes-core-pr-queue/README.md) (Advisories [`59`](../../advisories/02-outside-threat-model-worth-fixing/59-HIGH-SIBLING-linuxboot-heads-boot-media-eval-cpio-and-restricted-boot.md) to [`62`](../../advisories/02-outside-threat-model-worth-fixing/62-HIGH-SIBLING-alpine-qports-gentoo-whonix-kicksecure-rust-vmm-mirage-qubsd-qusal-ansible.md)). Where review found a bug in a first patch, only the revised `v2` is published.
- [`final-completion-20261212/`](final-completion-20261212/README.md), 12 December 2026: 24 diffs. They cover the template signature check of the Qubes ISO builder ([#11391](https://github.com/QubesOS/qubes-issues/issues/11391)), `qvm-create-windows-qube` ([#11392](https://github.com/QubesOS/qubes-issues/issues/11392)), the community `qubes-os-helper`, `qubes-formulas` and `arkenoi` QWT-NG tools, the Whonix installer, Kicksecure `tor-control-panel` and `systemcheck`, bounds fixes for GRUB, TrenchBoot and TrouSerS, and four C QA fixes kept only in this tracker (Advisories [`63`](../../advisories/02-outside-threat-model-worth-fixing/63-MEDIUM-qubes-builderv2-iso-template-sigcheck-and-qvm-create-windows-qube.md) to [`65`](../../advisories/02-outside-threat-model-worth-fixing/65-MEDIUM-whonix-installer-kicksecure-remaining-trenchboot-grub-trousers-and-c-qa.md)). 18 of them were dry-run with zero fuzz against their bases on 12 December 2026.
- `linux-usbip-v2/`, 12 December 2026: version 2 of the `usbip` `[RFC PATCH 0/4]` series, after review. It was mailed to the Linux USB list on 12 December 2026, as the [submission manifest](../../docs/audit-completion-and-submission-manifest-2026-12-11.md) records.

On 18 December 2026, [#11391](https://github.com/QubesOS/qubes-issues/issues/11391) is closed as completed and [#11392](https://github.com/QubesOS/qubes-issues/issues/11392) is open. The pull requests named in `full-tcb-20261210/` are open: [qubes-app-linux-split-gpg2#43](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/43), [qubes-core-admin#1011](https://github.com/QubesOS/qubes-core-admin/pull/1011), [qubes-core-admin-addon-whonix#32](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32) and [qubes-desktop-linux-manager#365](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/365).

## Before you apply

Every patch passes `git apply --check --whitespace=error` and `git am --whitespace=error` against its documented upstream baseline ([204-repo 9 Dec ref manifest](../../verification/maintainer-triage/upstream-refs-2026-12-09-204repos.json), [124-repo 4 Dec ref manifest](../../verification/maintainer-triage/upstream-refs-2026-12-04-124repos.json), and the historical [47-repo ref check](../../verification/maintainer-triage/upstream-refs-2026-12-03-47repos.json)). When you apply them yourself, two kinds of repository need an option:

- Use `git am --keep-cr` on the CRLF Windows repositories in [`saturation/s7-windows-tools-pvdrivers/`](saturation/s7-windows-tools-pvdrivers/).
- Use `git am --whitespace=nowarn` on the 3 packaging patches that carry the context lines of upstream inner `.patch` files: `frontiers/qubes-fwupd-main.patch`, `saturation/s5-admin-salt-ansible-aem/qubes-fwupd-s5b-main.patch` and `saturation/s1-xen-boot/qubes-grub2-r43-1120-1121-txt-acm-processor-list.patch`.

Some repositories have moved since the patches were made, and some patches overlap.

### qubes-core-qubesdb

In [`userspace-c/`](userspace-c/README.md), apply either `11322-qubes-core-qubesdb-zero-hdr-{main,r43}.patch` or `11322-01` with `11322-02`, not both.

On `main` at or after `ec67cc96a3`, apply none of the `11322-*-main` files, because upstream merged the fix as pull request #86. The same holds for `release4.3` at or after `v4.3.4` (`ec6e82998c`, 8 December 2026), where the `r43` files no longer apply and the `main` files do. Use the rebased [`saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-main.patch`](saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-main.patch), then [`post-saturation/pass2-unified/qubes-core-qubesdb-pass2-main.patch`](post-saturation/pass2-unified/README.md), directly on `ec67cc96a3`. On a `release4.3` checkout, use instead the byte-equivalent [`saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-r43-v434.patch`](saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-r43-v434.patch), then [`post-saturation/pass2-unified/qubes-core-qubesdb-pass2-r43-v434.patch`](post-saturation/pass2-unified/qubes-core-qubesdb-pass2-r43-v434.patch): the same commits, exported from `release4.3`.

### qubes-core-admin

On `main` at `73933dd1f5`, after upstream pull requests #929, #991 and #993, use these files together: the lint-cleaned (7 December 2026) `core-python/11317c`, `11318` and `11319`, `saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch`, `post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch` and `pass2-unified/qubes-core-admin-main.patch`. With `11317a`, they apply cleanly there, with the final tree `035f75e8fb0c`. They passed container builds, lint and unit tests, and both review families passed them ([review records](#review-records)). The `s5b` and P6 files were rebased onto `73933dd1f5` on 8 December 2026, and they no longer apply on the older `da440b65e2`. The `main` `11319` needs `11317c` and `11318` before it.

On `release4.3` at `16d5a73334`, apply `11318-r43` before `11319-r43`. That stack was lint-cleaned and checked with `rpmbuild` on 9 December 2026, and gives the final tree `f1d31c5f0c6d`. On `main`, `cbc49fc803` gives `a2bc660ff749`.

In [`core-python/`](core-python/README.md), deploy `11317c` together with `11317d`.

### qubes-core-admin-linux

On `main` at or after `062c87ba0d` (upstream pull request #238, commit `cfea834`), use the rebased `saturation/s5-admin-salt-ansible-aem/qubes-core-admin-linux-s5b-main.patch`, because the older file no longer applies there. Then apply `pass2-unified/qubes-core-admin-linux-main.patch`.

### qubes-gui-daemon

Apply `11316-*` and `w2-5-05-*` only on `qubes-gui-daemon` v4.3.18 or older, which R4.3 `current` had on 5 December 2026. On that day upstream released v4.3.20 (`0542143` / `4d8c251`, `4.3.20-1.fc41` in `current-testing` and `security-testing`) with its own fixes. On v4.3.20, the 5 remaining patches and [`post-saturation/p4-gui-x11/*-v4320-stack.patch`](post-saturation/p4-gui-x11/README.md) apply. v4.3.20 reached `current` on 16 December 2026 ([updates-status#7078](https://github.com/QubesOS/updates-status/issues/7078)).

### qubes-manager

On `main` at `55a87fe7ae` (8 December 2026), apply the rebased and re-authored `frontiers/qubes-manager-main.patch`, then `saturation/s4-dom0-wm-gui/qubes-manager-main.patch`, which stacks on it. Their `release4.3` twins on `15f8d8e193` were re-authored to match, and both review families passed them ([review records](#review-records)).

### Xen

In [`xen-qemu/`](xen-qemu/README.md), skip `11327-01` on `xen-4.19.6-7`, which ships `0510-xsa543.patch` for [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt) and XSA-543. On 5 December 2026 that package was in `security-testing`, and by 15 December it had reached `current`. Deploy `11327-xen-419-xenstored-domain-uaf.patch` together with [`post-saturation/p1-xen-419/{0010,0017,0018}`](post-saturation/p1-xen-419/README.md).

### qubes-app-linux-usb-proxy

At `v4.3.8` (`ae8b6034f7`, 8 December 2026), upstream pull request #64 (`b59e15d`) merged the caching of `_serial` on both `main` and `release4.3`. There, [`post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch`](post-saturation/p5-ipc-userspace/README.md), `qubes-app-linux-usb-proxy-r43-v438.patch` and their two twins in [`saturation/s6-ipc-unpacker-usb-auth/`](saturation/s6-ipc-unpacker-usb-auth/) are all byte-identical (`68031959...`). Apply one file only. Keep `-r43.patch` only for `release4.3` trees up to `v4.3.7`.

### Linux kernel

Qubes `stable-6.18` moved to 6.18.66 on 5 December 2026, and the 37 in-tree kernel patches here target 6.18.65. On 6.18.66, `linux-kernel/11331c`, `saturation/s3-linux-kernel/0004` and `post-saturation/p2-linux-618/0006` no longer apply. Only applicability was checked. None were rebased. 6.18.66 has the upstream fix of `gntdev` for the deadlock that `p2/0006` fixes.

## How the patches were built and tested

The component, Rust, Python, kernel and hypervisor builds used `-Werror` with no suppressed warnings.

- Core Python and `nftables` ([`core-python/`](core-python/README.md), 25 patches): `pytest`, `nft -c -f`, Linux kernel `ip netns`, a real Qubes `--paranoid-mode` restore of a format-v4 `scrypt` backup that keeps the real Whonix tags while it strips forged `whonix-*` and `kicksecure` features, and compatibility with `python-fido2` `1.1.0` to `2.2.1`. Live verification after the fix on Qubes OS 4.3.2 is in [Traces 28](../../traces/28-live-firewall-11318-11319-11320-11321-post-fix.txt), [30](../../traces/30-live-qrexec-11331a-h02-pre-and-post-fix.txt) and [31](../../traces/31-live-admin-restore-appicons-11317-11324-pre-and-post-fix.txt).
- C userspace and toolstack ([`userspace-c/`](userspace-c/README.md), 25 patch files): built into real binaries on Fedora 41 (`gcc 14.3.1`, `clang 19.1.7`) and Fedora 44 (`gcc 16.2.1`, `clang 22.1.8`) under `-Wall -Wextra -Werror`. The ASan, UBSan, MSan and LSan tests fail before each fix and pass after it, including the stream reconnect after 100 ms of `PA_ERR_KILLED` in `11330c` and the QubesDB persistence of `/dom0-mic-attached/<vm>` in `h03`. Live verification after the fix on Qubes OS 4.3.2 is in [Traces 26](../../traces/26-live-qubesdb-11322-pre-and-post-fix-vchan.txt), [29](../../traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt) and [30](../../traces/30-live-qrexec-11331a-h02-pre-and-post-fix.txt).
- Linux 6.18.65 kernel drivers ([`linux-kernel/`](linux-kernel/README.md), 14 patches): built into all 12 `.ko` modules and `events_base.o` under strict Kbuild `-Werror`. The ASan, UBSan and LSan tests on the real source fail before each fix and pass after it, including the repaired `live_grants` accounting in `11331c`. A booted kernel on live Qubes OS 4.3.2 and 10,000 rounds after the fix are in [Traces 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt), [34](../../traces/34-live-kernel-11315-blkback-uaf-post-fix.txt) and [35](../../traces/35-live-kernel-11329-11331-netfront-blkfront-gntdev.txt).
- Xen 4.19.6-6 and 4.19.6-7 hypervisor, C `xenstored` and the QEMU 9.0.2 stubdomain ([`xen-qemu/`](xen-qemu/README.md), 18 patches): built into the real `xen/xen.gz`, `xen/xen.efi`, `tools/xenstored/xenstored` and `qemu-9.0.2/qemu-system-i386` (`--enable-werror`), with ASan, UBSan and LSan tests before and after. The patched `xen.gz` (`#11325`, `PROBE_MAPPED=0`) and `/usr/sbin/xenstored` were booted and checked live in [Traces 32](../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt) and [33](../../traces/33-live-xen-11325-ioreq-p2m-uaf-post-fix.txt). See the Xen rule above for `11327-01` and `11327`.
- Frontier Qubes 4.3, Whonix and Kicksecure repositories ([`frontiers/`](frontiers/README.md), 20 patch series): `fwupd` (`contrib/qubes` and `qubes-fwupd`), `qubes-core-admin-linux` (`qubes-pciback.sh`), `qubes-app-linux-input-proxy`, `qubes-app-linux-split-ssh`, `qubes-app-linux-pdf-converter`, `qubes-linux-utils`, `qubes-video-companion`, `onion-grater`, `sdwdate`, `qubes-whonix`, `qubes-notification-proxy`, `qubes-gui-agent-linux` (`pipewire`), `qubes-rpm-oxide` and `qubes-manager`. Live Qubes 4.3.2 runs are in [Traces 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt) to [38](../../traces/38-live-notification-agent-panic-and-pipewire-domid0.txt), with container and sanitizer suites.
- Full saturation suite of 124 repositories ([`saturation/`](saturation/README.md), 133 patch files): `s1-xen-boot` (20), `s2-qemu-stubdom` (8), `s3-linux-kernel` (20), `s4-dom0-wm-gui` (22), `s5-admin-salt-ansible-aem` (27), `s6-ipc-unpacker-usb-auth` (23), `s7-windows-tools-pvdrivers` (6) and `s8-whonix-kicksecure` (7). It includes the rebases onto `origin/HEAD` of 5 December 2026 and the `mypy`, `black` and dry-run fixups ([coverage ledgers and 16 hostile reviews](../../verification/verified-patches/saturation/README.md)).
- Post-saturation and unified Pass-2 suite ([`post-saturation/`](post-saturation/README.md), 94 patch files): Xen `4.19.6-7` (`p1-xen-419`, 19), Linux `6.18.65` (`p2-linux-618`, 13), QEMU `9.0.2` stubdomains (`p3-qemu-902`, 20), `qubes-gui-daemon` `v4.3.18` and `v4.3.20` (`p4-gui-x11`, 6), IPC, unpacker, U2F and proxies (`p5-ipc-userspace`, 15), `qubesd`, NetVM and Whonix (`p6-qubesd-net-whonix`, 6), and the unified Pass-2 series that don't overlap (`pass2-unified`, 15). The live runs are the dom0 GUI tests of [Trace 39](../../traces/39-live-gui-p401-p402-icccm-titlebar-and-workarea.txt) and [Trace 42](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) (lab-assisted), the isolated nested Xen `4.19.6` run of [Trace 40](../../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt), and the dom0 run of `P6-2` in [Trace 41](../../traces/41-live-preload-dispvm-p602-firewall-expire-and-tags-pre-and-post.txt) ([post-saturation ledger and 26 review records](../../verification/verified-patches/post-saturation/README.md)).

### Rebased and re-authored on 8 December 2026

Both review families passed all six files ([review records](#review-records)). This is container evidence, not a live test.

- [`saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch`](saturation/s5-admin-salt-ansible-aem/qubes-core-admin-s5b-main.patch) and [`post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch`](post-saturation/p6-qubesd-net-whonix/qubes-core-admin-main.patch), onto `qubes-core-admin` `main` `73933dd1f5`. The stack tree is `035f75e8fb0c`, with 0 `pylint` messages, clean `black -l80`, and no new failing unit test at any of the 18 states.
- [`frontiers/qubes-manager-main.patch`](frontiers/qubes-manager-main.patch) and [`saturation/s4-dom0-wm-gui/qubes-manager-main.patch`](saturation/s4-dom0-wm-gui/qubes-manager-main.patch), onto `qubes-manager` `main` `55a87fe7ae`. The upstream suite gives 422 passed and 1 skipped, and 80 of 80 lab regression tests pass, 50 of which fail without the patches. They were re-authored together with [`frontiers/qubes-manager-r43.patch`](frontiers/qubes-manager-r43.patch) and [`saturation/s4-dom0-wm-gui/qubes-manager-r43.patch`](saturation/s4-dom0-wm-gui/qubes-manager-r43.patch) on `release4.3` `15f8d8e193`.
- The new [`saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-r43-v434.patch`](saturation/s6-ipc-unpacker-usb-auth/qubes-core-qubesdb-r43-v434.patch) and [`post-saturation/pass2-unified/qubes-core-qubesdb-pass2-r43-v434.patch`](post-saturation/pass2-unified/qubes-core-qubesdb-pass2-r43-v434.patch), for `qubes-core-qubesdb` `release4.3` `v4.3.4` (`ec6e82998c`). They hold the same commits as the `main` files, and they pass the builds, the regression tests (3 of 10 before, 10 of 10 after) and the sanitizers.

The non-blocking review notes on `verify_hdr()` in the `qubesdb` `s6` file and on the `%files` of `rpm_spec/core-dom0.spec.in` were resolved on 9 December 2026.

## Review records

Models from multiple families reviewed the patches over several rounds. Reviews blocked by provider outages or output filters count as incomplete.

<details>
<summary>Reviewers, rounds and results for each batch</summary>

The reviewers were direct `gemini-4-carbon` and `gemini-4-neon#xhigh`, direct `claude-opus-5-5`, and direct `claude-fable-5-2` where it was available ([80-patch ledger](../../verification/verified-patches/80-patch-neon-and-fable-review-2026-12-03.md), [frontier ledgers](../../verification/verified-patches/frontiers/), [124-repo saturation ledgers](../../verification/verified-patches/saturation/README.md), and the [post-saturation ledger with the cross-signoff of rounds 1 to 9](../../verification/verified-patches/post-saturation/README.md)).

`claude-fable-5-2` and `gemini-4-carbon` completed these post-saturation reviews on 6 to 9 December 2026:

- P1: Fable `19/19` PASS, and `gemini-4-carbon` `18/18` PASS across `0001` to `0011` and `0012` to `0018`.
- P2: `13/13` PASS from each.
- P3: Fable round 2 `18/18` PASS on the round-2 series, with its one-sentence correction of the `0017` message applied, plus `gemini-4-carbon`.
- P4: Fable round 2 PASS on the code of the six revised files, and `gemini-4-carbon` round 4 `6/6` PASS, lab-assisted. The revised `-r43-upstream` file was then run live, lab-assisted, in [Trace 42](../../traces/42-live-gui-p401-stock-border-clip-and-titlebar-pre-and-post.txt) on `v4.3.20`: 5 of 5 faulty before, 0 of 5 after.
- P5 and P6, plus 4 earlier regression harnesses.
- P7: Fable rounds 1 to 8 and the [Dec-08 rebases review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1 and R2 passed `23/23` Pass-2 and refreshed files. That includes the lint-cleaned `qubes-core-admin` `main` stack, both `qubes-core-admin-linux` `s5b` files after a text-only correction in round 5, all six files rebased on 8 December, and both re-authored `qubes-manager` `r43` twins. `gemini-4-carbon` rounds 5 to 9 passed ([record](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md)).

The 9 December work, the lint-cleaned `release4.3` `qubes-core-admin` stack, the `%files` fixes for Fedora 41 `rpmbuild -bb` and the `usb-proxy` `v4.3.8` rebase, passed both reviews: [Fable review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-dec09-v2-rebases-lint-and-rpm-review.md) and [Gemini review](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-dec09-v2-rebases-lint-and-rpm-review.md), `20/20` PASS.

The `qubes-core-admin` `main` stack on `73933dd1f5` passed the `claude-fable-5-2` [Dec-08 review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1 and [P7 review](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) R7, and the `gemini-4-carbon` [cross-signoff](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) R8. The `qubes-manager` files passed Fable R1 to R2 and P7 R7 to R8, and Gemini R8 to R9. The six files rebased on 8 December 2026 and the two re-authored `qubes-manager` `r43` twins passed `claude-fable-5-2` ([`fable-5-2-dec08-rebases-review.md`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-dec08-rebases-review.md) R1 to R2, [`fable-5-2-p7-pass2-and-rebases-review.md`](../../verification/verified-patches/post-saturation/reviews/fable-5-2-p7-pass2-and-rebases-review.md) R7 to R8) and `gemini-4-carbon` ([`gemini-4-carbon-post-saturation-cross-signoff-review.md`](../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-post-saturation-cross-signoff-review.md) R8 to R9).

Other rounds blocked by outages or output filters count as incomplete, not as Fable sign-off.

</details>

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
