# Qubes OS and friends security audit: coverage-gap plan (14 December 2026)

Executable audit coverage plan for Qubes OS R4.3.2, upcoming R4.4 features (including the 17 Qubes OS Summit 2026 talks), and sibling/community projects. Internal planning artifact: strip lab host aliases (`aws`, `aws2`, `aws3`, `aws4`, `perf2bm`, `perf3bm`) before quoting anything publicly. State checked 14 Dec 2026 05:42-06:20 UTC against `aws` (`/srv/qubes-lab/runs/completion-20261212/`: 296 lane dirs, 219 `SUMMARY.md`; 204 upstream + 34 community clones fetched 14 Dec 04:45 UTC; tracker `66e9f8a0`).

| Status | Components | Next action |
|---|---:|---|
| `covered` | 59 | No new lane (Section 3 lists one line of evidence each) |
| `partly` | 26 | Covered by ranked briefs `EXP-U31` to `EXP-U53`, except 1 waiting on `EXP-11369-SIDECHAN` and 1 hardware-blocked (coreboot/Dasharo boards) |
| `uncovered` | 8 | Covered by ranked briefs `EXP-U31` to `EXP-U53`, plus carry-over fix lanes `IF11` and `IF12` (Section 2.5) |
| **Total** | **93** | **23 new audit/verification briefs (`briefs/EXP-U31.md` to `EXP-U53.md`) + 2 carried-over fix lanes** |

## 1. Component and trust-boundary coverage table

| # | Area | Component and trust boundary | Status | Deepest evidence | Lanes and documents | Residual gap | Brief |
|---:|---|---|---|---|---|---|---|
| 1 | Hypervisor and virtual hardware | Guest (HVM, PVH) to Xen: instruction emulation, VMX and SVM exits, p2m, grants, event channels, memory operations | covered | source line by line; nested Xen before and after; XTF; facts from bare metal | ledgers s1, s1b (4 Dec); `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`; EXP-U4, EXP-U4-ver, EXP-U4-xen-e2e (12 Dec); EXP-U19, EXP-U19-ver (13 Dec); XK-e2e2, H3-xen-boundary (12 Dec) | none new; MSI and IOMMU teardown are row 3 | - |
| 2 | Hypervisor and virtual hardware | Device-model stubdomain (PV) to Xen: PV hypercalls, dm_op, xenoprof, vMCE, compat paths | covered | source; every gate checked live on the shipped binary, nested and bare metal | EXP-U26 (13 Dec); EXP-U19 (13 Dec); QSB-folder advisory 00a; advisory 37 | none new | - |
| 3 | Hypervisor and virtual hardware | Xen MSI, MSI-X and IOMMU code for passed-through devices (VT-d, AMD-Vi, quarantine, teardown) | partly | source for parts; PCI attach and detach live on emulated VT-d | ledger s1 (passthrough: staging deltas only, "quarantine/teardown not line-reviewed"); EXP-U26 `SUMMARY.md`, "Still open" (`arch/x86/msi.c` not line-reviewed); EXP-U18 (13 Dec); H3-xen-boundary (MSI-X patch built, not run) | `xen/arch/x86/msi.c`; quarantine and teardown in `xen/drivers/passthrough/`; no AMD-Vi run | EXP-U39 |
| 4 | Hypervisor and virtual hardware | Xen and kernel security fixes (XSA-1 to XSA-551) and default mitigation settings | covered | patch content checked on the exact build tree; installed versions read on bare metal | EXP-U24, EXP-U24-ver (13 Dec); EXP-U16, EXP-U16-ver (13 Dec); N1-xen-fresh (12 Dec) | XSA-533, 534 and 536 to 541 are embargoed until 15 Dec 12:00 UTC; EXP-U24 gives the re-check script and the orchestrator has it scheduled | - |
| 5 | Hypervisor and virtual hardware | CPU side channels and microarchitectural isolation | partly | source analysis; one live bare-metal lane running | `audit/tcb/novel-microarchitectural-flaws-qubes-xen.md` (second pass: no security impact shown); EXP-U24 (13 Dec: `smt=off`, no mitigation switched off except the documented `ept=exec-sp`); EXP-11369-SIDECHAN (running on `perf2bm`/`perf3bm`, no SUMMARY yet) | no measured result yet | none: wait for EXP-11369-SIDECHAN |
| 6 | Hypervisor and virtual hardware | dom0 toolstack: xenstored, xenconsoled, libxl, libvirt, libxenguest | covered | source; ASan harness; live nested lab | H1-xenstored, H1-e2e (12 Dec); sub-x1, sub-x2, sub-x3 (11 Dec); EXP-U4, EXP-U4-lv-e2e (12 Dec); EXP-U29, EXP-U29-ver (13 Dec); ledger s1 (`libxenguest` only parses dom0-owned kernel files) | none new (`libxenguest` decompressors unread; kernels are dom0 files in R4.3) | - |
| 7 | Hypervisor and virtual hardware | Stubdomain QEMU device models | partly | fuzzing (42.5 million inputs) and source; no run in a live HVM | ledger s2; EXP-U16 (13 Dec); EXP-U20 (13 Dec); QSTUB02-REPRO (13 Dec, `blocked`); advisories 30, 38, 46 | IDE jobs ran only 3.6 to 23 minutes; `xen_pt` and `xen-platform` not fuzzed; QSTUB-02 has no baseline crash run | EXP-U47 |
| 8 | Hypervisor and virtual hardware | Stubdomain Linux kernel (6.6.44) and its glue: init script, bridge, qrexec, usbproxy, pulseaudio | partly | patch queue read; XSA mapping; topology checked live | EXP-U16 (13 Dec; submodules "not audited here"); EXP-U24 finding 01 (13 Dec: 138 CVE fixes in the bridged network path, "Nobody checked"); `audit/phase2/stubdom-virt.md` (submodule directories not reviewed) | which of the 6.6.45 to 6.6.164 network fixes are built into the stubdomain kernel and reachable from the net qube | EXP-U31 |
| 9 | Hypervisor and virtual hardware | HVM firmware and boot inside the qube (SeaBIOS, OVMF, pvgrub2) | covered | source and configuration | EXP-U3 (12 Dec: no network boot path, no option ROMs); ledger s1 (the Qubes patches of pvgrub2) | Fedora's GRUB patches in pvgrub2 are unread; they run inside the qube | - |
| 10 | Kernels and buses | Linux Xen back ends and front ends: blkback, netback, pciback, gntdev, evtchn, privcmd, netfront, blkfront | covered | 33 driver files line by line; fixes run before and after on bare metal | ledgers s3a, s3b; GX-blk, GX-misc, GX-privcmd, GX-net (12 Dec); QSB-folder advisories 01, 06 | none new | - |
| 11 | Kernels and buses | USB/IP path behind qvm-usb (usbip host and vhci) | covered | KVM guests with an emulated gadget, before and after | G-e2e-usbip2 (12 Dec); advisories 39, 48; USBIP-YL (started 14 Dec, no output yet) | no physical xHCI controller | - |
| 12 | Kernels and buses | Buses dom0 keeps: PCI SD card readers, PCIe hotplug (Thunderbolt, USB4, ExpressCard), FireWire | uncovered | one source note | `EXP-U3/covered-clean.md` line 38 only lists the open user reports (qubes-issues #2055, #7886, #2454, #4353, #6620, #1673) | nobody inserted a card or hot-added a device and watched dom0's kernel, udev and desktop | EXP-U32 |
| 13 | Kernels and buses | SR-IOV virtual functions given to qubes (Summit talk; `qubes-core-admin` pull request #1013) | uncovered | none as audit | tracker search: no audit document; `runs/sriov-design-20261211` and `runs/sriov-bed-20261212` are a feature prototype and a test bed, not a review | `qubes/ext/sriov.py` of #1013, VF handling in Xen and pciback, messages from a VF to dom0's `xe` driver | EXP-U41 |
| 14 | Kernels and buses | Third-party kernel module shipped with the Qubes kernel (v4l2loopback) | covered | KVM guest before and after | K1b-e2e-community-kits (12 Dec); advisory 39; proof `v4l2loopback__v4l2loopback__qbuf-bytesused` | none | - |
| 15 | Core control plane | qrexec daemon, agent and protocol | covered | source; fuzzing (824.5 million executions); live | `audit/phase1/qrexec.md`; ledger s6; EXP-U21 (13 Dec); L3-e2e-ipc (12 Dec) | none new | - |
| 16 | Core control plane | qrexec policy and its parser | covered | all 331,936 policy combinations with the real engine; live | EXP-U7, EXP-U7-ver (12 Dec); EXP-U17, EXP-U17-ver, EXP-U17-REV2 (13 Dec); ADV20-REMOTEVM (13 Dec) | none new | - |
| 17 | Core control plane | The ask prompt in dom0: focus, timing, and what a qube can put in front of it | partly | target-list logic tested; window behaviour read only | `EXP-U7/covered-clean.md` (internal qubes are dropped from prompts); ADV20-REMOTEVM (13 Dec: the prompt offers a target a deny rule excludes); ledger s6 | no run on a real X session with a qube racing or covering the prompt | EXP-U50 |
| 18 | Core control plane | Admin API, qubesd, core extensions, `qubes-core-admin-client` CLI tools | covered | 13,631 live calls from scoped qubes; source; unit tests | `audit/phase1/core-admin.md`; ledger s5b; EXP-U2 (12 Dec); EXP-U23 (13 Dec; EXP-U23-ver running); EXP-U18 (13 Dec); IF1, IF8 (13 Dec); L1-e2e-dom0 (12 Dec) | a GUI domain in the default `rwx` mode was not fuzzed; by design it has global write | - |
| 19 | Core control plane | QubesDB | covered | fuzzing; live | `audit/phase1/qubesdb.md`; EXP-U21 (13 Dec); L3-e2e-ipc (12 Dec, `qubes-core-qubesdb#88`) | none new (`vm-config` tree is row 33) | - |
| 20 | Core control plane | libvchan | covered | ring fuzzing with a hostile peer; source | EXP-U21 harness H6 (13 Dec); `runs/fable-vchan-audit-20261211`; UPSTREAM-DELTA-REVIEW-20261214 (running) | none new | - |
| 21 | Core control plane | qmemman and memory reporting | covered | source; pytest; bare metal | advisory 06; EXP-U17 finding 06 (13 Dec); L1-1006 (12 Dec) | none new | - |
| 22 | Core control plane | Device API (version 2): PCI, block, USB and microphone assignment | covered | live, nested and bare metal | EXP-U2, EXP-U2-ver (12 Dec); EXP-U18 (13 Dec); IF4 (13 Dec) | live PCI detach from an HVM qube is unsupported (EXP-U18), known | - |
| 23 | Core control plane | Storage: LVM thin pool | covered | live on bare metal | EXP-U2, EXP-U2-ver (12 Dec) | none | - |
| 24 | Core control plane | Storage: file-reflink pool on Btrfs | covered | live nested labs installed from the signed ISO | EXP-U25, EXP-U25-ver (13 Dec) | an upgraded Btrfs install was not run | - |
| 25 | Core control plane | Storage: ZFS pool driver | partly | one functional fix tested on a nested ZFS pool | IF7, IF7-fix (13 Dec: `TC_10_ZFSPool` before and after for qubes-issues#9855); coverage ledger: `qubes-zfs` "no-cross-boundary-code" | `qubes/storage/zfs.py` (2,871 lines) and the zvol udev rule were never tested against data a qube writes | EXP-U49 |
| 26 | Core control plane | Backups and restore | covered | live nested; harness | EXP-U8 (12 Dec); IF7 (13 Dec); EXP-U23 finding 01, EXP-U17 finding 01 (13 Dec); EXP-U28 finding 02; advisories 02, 12 | none new | - |
| 27 | Core control plane | dom0 updates and template installation | covered | 31,500 mutated packages through the real pipeline; librpm under ASan | EXP-U1, EXP-U1-ver, EXP-U1b, EXP-U1b-ver (12 Dec); R1-254-REWORK (running) | the scripts on the UpdateVM side were not audited (`EXP-U1/covered-clean.md`, "Not checked") | - |
| 28 | Core control plane | dom0's third-party packages from the Fedora 41 base (X server, GTK and text layout, PipeWire, systemd, Python, tar, GnuPG and others) | uncovered | none | `EXP-U1/covered-clean.md` line 85: "Fedora 41 still receives updates was not checked"; `audit/tcb/dom0-bom-remaining-tcb.md` covers the seven Qubes-owned packages; EXP-U24 covers Xen, the kernel and QEMU | no list of dom0 packages that touch data from qubes, and no check of which published fixes they lack | EXP-U38 |
| 29 | Core control plane | In-place upgrade from R4.2 (`qubes-dist-upgrade`) | covered | live upgrade of a 4.2.4 install, stock and patched tool | EXP-U25, EXP-U25-ver (13 Dec) | none new | - |
| 30 | Core control plane | Preloaded disposables | covered | source plus live | EXP-U7 (12 Dec); advisories 01, 49 | not exercised on main (EXP-U36) | - |
| 31 | Core control plane | RemoteVM and relay qubes | covered | live, two nested systems | ADV20-REMOTEVM (13 Dec); advisory 20 | none new | - |
| 32 | Core control plane | The R4.4 development branches run live (Xen 4.22, kernel 7.x, QEMU 11.1.3, `qubes-core-admin` main: 478 commits ahead of `release4.3`) | uncovered | source and harness only | N1-xen-fresh, N2-core-fresh (12 Dec: "Nothing was tested live"); EXP-U16 (13 Dec: patch queues read); `IF1/SUMMARY.md` (main packages conflict with an R4.3 dom0) | no lab runs the next release, so no finding or fix was ever checked on it | EXP-U34 |
| 33 | Core control plane | Newer features on main and QubesDB config: deferred templates, the `qubes.Log` service (sys-log), QubesDB `vm-config` | partly | source | `EXP-U12/covered-clean.md` 1.2 (`vm-log.c` lines 1 to 319 read); N2-core-fresh (12 Dec, harness tier) | never run: `apply_deferred_template()`, `admin.vm.feature.CheckWithTemplate` with `+deferred`, the log path end to end, `/vm-config/` propagation and limits | EXP-U36 |
| 34 | GUI, audio and devices | GUI daemon, shmoverride, clipboard, tray, icons, notifications | covered | fuzzing against a real X server (12.9 million runs); bare metal | `audit/phase1/gui-daemon.md`; ledger s4; EXP-U5, EXP-U10 (12 Dec); EXP-U22 (13 Dec); L2-e2e-gui, UNBLOCK-TRAY (12 Dec) | none new | - |
| 35 | GUI, audio and devices | dom0 GUI management tools (`qubes-manager`, `qubes-desktop-linux-manager`, `qubes-desktop-linux-menu`, `qubes-desktop-linux-common`) | covered | all 68 modules line by line; GTK3/PyQt6 Xvfb pytest suites; bare metal | EXP-U14 (13 Dec; EXP-U14-ver); EXP-U5 (12 Dec); IF3 (13 Dec); L2-e2e-gui (12 Dec, `#363`, `#365`, `#366`, `#484`); advisories 36, 43 | none new | - |
| 36 | GUI, audio and devices | GUI agent in Linux qubes and in the stubdomain | covered | fuzzing; source | EXP-U22 (13 Dec); `audit/phase1/gui-agent.md`; advisories 09, 29, 30, 38 | none new | - |
| 37 | GUI, audio and devices | Screen lock, suspend and resume | covered | live, nested S3 | EXP-U5 (12 Dec, source); IF9 (13 Dec); EXP-U27 (13 Dec) | several monitors and display hotplug need hardware (qubes-issues#8225 not reproduced) | - |
| 38 | GUI, audio and devices | Other dom0 desktops: KDE, i3, AwesomeWM | partly | source | ledger s4; advisory 43 | never run with qube windows on a real X session | EXP-U50 |
| 39 | GUI, audio and devices | GUI domains: sys-gui, sys-gui-vnc, sys-gui-gpu | partly | sys-gui (`ro`) Admin API and sys-gui-vnc listener live; sys-gui-gpu policy only | EXP-U23 (13 Dec); UNBLOCK-VNC (12 Dec); EXP-U17 finding 03 (13 Dec) | what a qube can do to a GUI domain's own `qubes-guid` and session; sys-gui-gpu needs a GPU (no hardware) | EXP-U50 |
| 40 | GUI, audio and devices | VirtIO-GPU and the Wayland guest stack (Summit talk): `qubes-virtgpu-host`, `qubes-vhost-frontend`, `vhost`, `rust-vmm-xen` | partly | source; unit harness | sub-a1 (11 Dec); N3-rust-vhost-fresh, N3v-verify (12 Dec); ledger e4 (`qubes-virtgpu-host` patched at `b81683f`); advisory 62 | command stream never fuzzed; the renderer and GPU driver behind the server never opened; no live run | EXP-U35 |
| 41 | GUI, audio and devices | Wayland agent and `qubes-gui-rust` (not shipped in 4.3) | covered | bare metal for one fix; harness | sub-a2 (11 Dec); EXP-U10 (12 Dec); ledger e4; proof `QubesOS__qubes-gui-agent-wayland__1` | none while unshipped | - |
| 42 | GUI, audio and devices | Audio: pacat-simple-vchan, PipeWire, sys-audio | covered | bare metal | QSB-folder advisory 05-HIGH; EXP-U5 (12 Dec); L2-e2e-gui (12 Dec, `qubes-gui-daemon#198`, `#200`); `docs/community-forum-audio-qube-policy-audit.md`; EXP-U23 (13 Dec) | none new | - |
| 43 | GUI, audio and devices | Input proxy (keyboard, mouse, tablet from the USB qube) | covered | ASan harness; real install | EXP-U10 (12 Dec); I3-e2e (12 Dec) | none new | - |
| 44 | GUI, audio and devices | CTAP and U2F proxy | partly | source; unit harness; container | `audit/phase2/usb-u2f.md`; ledger s6; L1c-qubes-apps (12 Dec: "harness/container tier"); `audit/tcb/historical-qsb-gap-components.md` finding 04 | never run end to end with a token; the `ctap.ClientPin` claim rests on source reading | EXP-U44 |
| 45 | GUI, audio and devices | USB proxy (qvm-usb) | covered | bare metal | EXP-U2 finding 01 (12 Dec); IF4 (13 Dec); advisory 13 | none new | - |
| 46 | GUI, audio and devices | Video companion (webcam sharing) | covered | bare metal | L2-e2e-gui (12 Dec, `qubes-video-companion#48`, `#49`); EXP-U10 (12 Dec); advisory 33 | none new | - |
| 47 | Networking | Firewall, sys-net, sys-firewall, DNS, IPv6 | covered | every chain of the live rulesets; packet captures | `audit/phase2/vpn-netvm-leaks.md`; EXP-U6 (12 Dec); L4-e2e-net (12 Dec); IF5 (13 Dec); QSB-folder advisories 04, 05, 07 | none new on Fedora; Debian net qubes are row 69 | - |
| 48 | Networking | Network path while the system changes state | covered | live matrix with captures | EXP-U27 (13 Dec; EXP-U27-ver running); IF10, IF10-6829-REWORK (13 Dec) | HVM clients through net-qube restarts and Whonix time sync against a clock jump were not run | - |
| 49 | Networking | Updates proxy | covered | live | EXP-U6 (12 Dec) | none | - |
| 50 | Networking | VPN qubes and the forum's VPN and network guides | covered | live traces and models | advisories 03/01 to 03/03; ledger e5 (23 topics); L3a-community-vpn, L4-wg2 (12 Dec) | none new | - |
| 51 | Networking | Whonix and Kicksecure | covered | live sys-whonix; harness | ledgers s8, e1, e2; D-onion-grater-hsdesc to D5-review-fable (12 Dec); L5b (13 Dec); EXP-U8 (12 Dec); EXP-U15, EXP-U15-ver (13 Dec) | none new | - |
| 52 | Networking | Mirage firewall, dnshole, miragevpn, ssh-agent | covered | bare metal | ledger e3; EXP-U8 (12 Dec); Q-mirage, L6-e2e-mirage (12 Dec); MV2, MV2-T (13 Dec) | none; the maintainers asked for issues first | - |
| 53 | Boot, installer and firmware | Installer and first boot | covered | real install from the signed ISO | EXP-U9, EXP-U9-ver (12 Dec); I3-e2e (12 Dec); EXP-U25 (13 Dec) | none new on BIOS boots | - |
| 54 | Boot, installer and firmware | dom0 initramfs, dracut and GRUB on BIOS boots | covered | KVM VM with the shipped Xen and dom0 kernel | EXP-U3, EXP-U9 lead L-01 (12 Dec); proofs `QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices*` | none new | - |
| 55 | Boot, installer and firmware | UEFI boot: `xen.efi`, the unified image, kernel-install plugins | partly | one plugin tested on Fedora 41, not on an R4.3.2 dom0 | EXP-U3 finding 01, EXP-U3-ver (12 Dec); ledger e4 (`qubes-pecheck`); `EXP-U25/SUMMARY.md` ("Not covered: ... UEFI"); REV-255-UKI (running) | no lab record of a UEFI-booted install | EXP-U42 |
| 56 | Boot, installer and firmware | Anti Evil Maid and TrenchBoot | partly | emulated-TPM VM for the AEM package; QEMU and harness for TrenchBoot's GRUB | sub-a5, sub-f3 (11 Dec); proofs `QubesOS__qubes-antievilmaid__49`, `TrenchBoot__grub__issue-49-qemu`; advisory 65; EXP-U28 (13 Dec: AEM page "not run") | AEM never booted Xen in a test; a measured launch needs Intel TXT or AMD SKINIT hardware | EXP-U48 (the part that needs no such hardware) |
| 57 | Boot, installer and firmware | Heads | partly | QEMU board with an emulated TPM, for the boot-media fix | sub-a5, sub-v1 (11 Dec); advisory 59; proof `linuxboot__heads__2280` | Heads booting an installed Qubes was not run; the `unpack_initramfs.sh` item is open | EXP-U48 |
| 58 | Boot, installer and firmware | coreboot and Dasharo | partly | scoped source review | sub-f3 (11 Dec: measured boot, TPM, verified boot) | needs the boards | none: hardware |
| 59 | Boot, installer and firmware | fwupd's Qubes plugin | covered | bare metal: real metadata accepted, forged refused | EXP-U3, EXP-U3-ver (12 Dec); advisory 32 | the `update-heads` path was not run (part of EXP-U48) | - |
| 60 | Boot, installer and firmware | Firmware and microcode packaging | covered | configuration and package facts | EXP-U24 (13 Dec, "Default configuration": `ucode=scan`); coverage ledger (`qubes-linux-firmware`, `qubes-intel-microcode`) | none | - |
| 61 | Management | Salt | covered | source; pytest; live | `audit/phase2/admin-salt.md`; ledger s5a; EXP-U17 and its verifier lanes (13 Dec); EXP-U7 (12 Dec) | user-reported Salt bugs: row 93 | - |
| 62 | Management | qubes-ansible (modules, connection plugin) | covered | container with real ansible | ledger s5a row 15; advisory 42 | user-reported Ansible bugs: row 93 | - |
| 63 | Management | The qubesos Ansible collection: playbooks that write qrexec policy (Summit talk) | partly | source; two fixes checked with ansible-playbook in a container | ledger s5a row 16 (`71aa2456e238`); N2-core-fresh (12 Dec: "The Ansible playbook and the i3 binding were not executed") | never run on Qubes; the policy it writes was never evaluated | EXP-U45 |
| 64 | Build and release | qubes-builderv2, its executors and plugins | partly | nested lab and containers for the copy-out fix | ledger s5b; N4-builder-github-qubsd (12 Dec); EXP-U13, EXP-U13-ver (12 Dec); L8-e2e-build-boot (12 Dec); advisories 53, 63 | `qubesbuilder/jobs.py`, `cli_list_deps.py`, `cli_cleanup.py`, the cache directory and `executors/windows.py` appear in no review record | EXP-U46 |
| 65 | Build and release | ISO build and template signature checks | covered | container runs | sub-f1, sub-vf1 (11 Dec); advisory 63; L8-e2e-build-boot (12 Dec, `qubes-builderv2#273`) | none new | - |
| 66 | Build and release | CI and infrastructure code: GitLab CI templates, openQA tests, builder GitHub plugin | partly | scoped source review | sub-f1 (11 Dec: "CI TOCTOU hardening note"); N4-builder-github-qubsd (12 Dec); `NEXT-PLAN/next-phase-plan.md` section 5 (looked at, put off) | `qubes-continuous-integration`'s templates, used by 121 repositories, were never reviewed as a whole | EXP-U46 |
| 67 | Build and release | Release verification instructions and `qubes-secpack` key handling | covered | real gpg and the real ISO | EXP-U28 finding 06 (13 Dec); EXP-U1 (12 Dec); EXP-U9 (12 Dec) | none | - |
| 68 | Templates | Fedora templates at run time (`fedora-44-xfce`) | covered | live | EXP-U6, EXP-U7, EXP-U12 (12 Dec) | none new | - |
| 69 | Templates | Debian templates (13, 12), minimal and GNOME flavours | partly | one finding reproduced on `debian-13-xfce` | EXP-U12 finding 01 (12 Dec); `EXP-U7/covered-clean.md` line 14 ("Not inspected: `debian-13-xfce` and `whonix-18` template file systems"); K2-e2e-apps (12 Dec) and EXP-U27 (13 Dec) list Debian as not tested | fixes and clean results were shown on Fedora 44 only | EXP-U40 |
| 70 | Templates | Flatpak and GNOME Software in templates (`qubes-gnome-software-plugin`; Summit talk) | partly | source review only | ledger e4 (`qubes-gnome-software-plugin` `13c83e0`, clean, `Architecture: all` packaging note); EXP-U30 (13 Dec, forum guide #20984 source-only) | never run live with GNOME Software and Flatpak over the updates proxy and `qubes.PostInstall` menu sync; the GSoC 2026 app-install GUI code is not yet in the lab clones | EXP-U40 |
| 71 | Templates | Arch template and its builder | covered | container | ledger e4; advisory 53; proof `QubesOS__qubes-builder-archlinux__83` | none new | - |
| 72 | Templates | Gentoo template and overlay | covered | bare metal with the official template | sub-a2 (11 Dec); L8-e2e-build-boot (12 Dec); advisory 62 | none new | - |
| 73 | Templates | NixOS templates (community) | covered | module evaluation; source | ledger c2; advisory 54; L3a-community-vpn (12 Dec) | none new | - |
| 74 | Templates | Devuan template (community) | covered | bare metal | `docs/community-devuan-template-audit.md` | none | - |
| 75 | Templates | Kali and other template recipes users follow | uncovered | none | tracker search for "kali": two incidental mentions; the 4.3 community repository holds Kicksecure and Whonix only | no recipe was run | EXP-U52 |
| 76 | Windows | Qubes Windows Tools: agents, utilities, installer | covered | bare metal, Windows 11 qube | ledger s7; EXP-U11, EXP-U11-ver (12 Dec); L7-e2e-windows, L7b (12 Dec); advisory 40 | Windows 10 and Server not tested | - |
| 77 | Windows | Xen Windows PV drivers: xenbus, xenvif, xennet, xenvbd, xeniface | partly | two files read; one harness | ledger s7 lines 296 to 300 (five submodules "NOT AUDITED"); EXP-U11 (12 Dec: `wmi.c`, `parse.c`; "the PV network and block paths were read, not run") | most driver code unread; no hostile back end against a loaded driver | EXP-U33 |
| 78 | Windows | QWT-NG (Summit talk) | partly | source; its dom0 part on bare metal | sub-f6, sub-vf6 (11 Dec); advisory 64; proof `arkenoi__qubes-win-idd-driver__11` ("no Windows guest or win-idd driver was involved") | driver and updater never run in Windows | EXP-U33 |
| 79 | Windows | qvm-create-windows-qube | covered | bare metal | sub-f7 (11 Dec); advisory 63; proof `QubesOS__qvm-create-windows-qube__102` | none new | - |
| 80 | Cross-qube applications | File copy, open in qube, open URL, converters | covered | live | ledger s6; EXP-U12, EXP-U13 (12 Dec); K2-e2e-apps (12 Dec); IF2 (13 Dec) | none new on Fedora | - |
| 81 | Cross-qube applications | Split GPG, Split GPG2, Split SSH | covered | live; harness | `audit/phase2/split-gpg.md`; advisories 07, 14, 58; K2-e2e-apps, K4-final (12 Dec) | none new | - |
| 82 | Cross-qube applications | YubiKey login | covered | real PAM stack on bare metal | L1a-yubikey-remote-splitgpg (12 Dec); proof `QubesOS__qubes-app-yubikey__empty-key-login` | screen locker and login manager not run (`VS/gaps.md`) | - |
| 83 | Cross-qube applications | split-browser | partly | script tests | ledger e3; EXP-U8 finding 05, EXP-U8-ver (12 Dec); `EXP-U8-05-e2e/` (builds, no SUMMARY) | the browser-side check was started and never reported | EXP-U53 |
| 84 | Cross-qube applications | Smaller Qubes and contrib apps: notification proxy, thunderbird, shutdown-idle, snapd helper, gpg-sign, remote-support (not built for R4.3), and the 18 `QubesOS-contrib` repositories | covered | source; harness | `audit/tcb/dom0-bom-remaining-tcb.md`; ledgers e3, e4; EXP-U12, EXP-U13 (12 Dec); L1a-yubikey-remote-splitgpg (12 Dec); advisories 35, 42, 57 | none new | - |
| 85 | Friends and community tools | SecureDrop Workstation | partly | source with regression tests; one dom0 tool on bare metal | ledger c1 (9 Dec); sub-v3 (11 Dec); advisory 55; proof `freedomofpress__securedrop-workstation__2071`; SDW-2070 (`blocked`: duplicate) | never provisioned; its policy and Salt states never evaluated as installed | EXP-U37 |
| 86 | Friends and community tools | shared-folders (Rudd-O) | covered | bare metal | K1b-e2e-community-kits (12 Dec); advisory 56; proof `Rudd-O__qubes-shared-folders__symlink-escape` | none new | - |
| 87 | Friends and community tools | The other community tools in the lab (34 repositories: qusal, shaker, qubes-pass, qubes-keepass, wyng, liteqube, split-dm-crypt, quBSD, TFC and others) | covered | source with tests; several live | ledgers c1, c2, c3; L3b-community-misc, L3c-community-13 (12 Dec); advisories 54 to 57, 62, 64 | none new | - |
| 88 | Friends and community tools | qubes-mcp (Summit talk) | uncovered | none | tracker and lane search: no mention; not in `/srv/qubes-lab/repos` or `community-repos` | dom0 wrapper services and policy for an untrusted caller | EXP-U43 |
| 89 | Friends and community tools | RF Swift, the Terraform provider, qubes-air, unman's qubes-task repository | uncovered | none | tracker and lane search: no mention of any (the key name "3isec" appears only in the shaker audit) | all of it | EXP-U52 |
| 90 | Documentation and guides | Official documentation recipes | partly | run as written on 4.3.2 | EXP-U28 (13 Dec; EXP-U28-ver running) | eight pages not run, plus `anti-evil-maid.rst` | EXP-U51 (AEM page: EXP-U48) |
| 91 | Documentation and guides | Forum guides on networks and VPNs | covered | live traces and models | ledger e5 (23 topics); advisories 03/01 to 03/03 | none new | - |
| 92 | Documentation and guides | Forum guides that change dom0 | partly | the ten most-viewed, live in a nested lab | EXP-U30 (13 Dec) | guides ranked 11 and below were never opened | EXP-U51 |
| 93 | User-reported issues | User-reported bugs in Salt, Ansible, input proxy, CTAP, split-gpg, video companion and fwupd (lanes IF11 and IF12 of the 13 Dec plan) | uncovered | none | no `IF11` or `IF12` directory under `completion-20261212`; no claim by either in `ISSUE-FIX-CLAIMS.txt` (EXP-U17-ver took qubes-issues#9279) | both fix lanes never started | IF11, IF12 (carried over) |

## 2. Ranked lane briefs (EXP-U31 to EXP-U53)

Ranked by expected security value for real Qubes OS users (default reachability, attacker realism under the Qubes threat model, whether the code ships today or lands in R4.4, and existing user reports). Note that `EXP-U34` (rank 4) is an infrastructure enabler for R4.4 testing and should start in the first wave so `EXP-U36` and the live halves of `EXP-U35` and `EXP-U41` are not delayed. Every brief also exists as a self-contained dispatch file under `briefs/EXP-U<NN>.md`.

### 2.1 Ranking summary

| Rank | Lane | Title | Category | Hosts | Effort | Depends on | Table rows |
|---:|---|---|---|---|---|---|---|
| 1 | `EXP-U31` | The stubdomain kernel's network path: which fixes since Linux 6.6.44 matter | `architect` | aws2 (kernel build), aws3 private lab `u31`, perf3bm for a short confirmation | 7 to 9 hours | nothing | 8 |
| 2 | `EXP-U32` | Cards and devices that land in dom0: PCI SD readers, PCIe hotplug, FireWire | `unspecified-high` | aws4 private lab `u32` | 6 to 8 hours | nothing | 12 |
| 3 | `EXP-U33` | Windows qubes: PV drivers under a hostile back end, and QWT-NG in a real guest | `architect` | aws2 (clone, harness, driver build), perf2bm (Windows qube) | 9 to 12 hours | nothing; must not share perf2bm's display lock with EXP-U50 | 77, 78 |
| 4 | `EXP-U34` | A nested lab that runs the R4.4 development packages, and the regression set on it | `unspecified-high` | aws4 private lab `u34` (16 GiB, 8 vCPUs), aws2 for package builds if needed | 8 to 12 hours | nothing. EXP-U36 and the live parts of EXP-U35 and EXP-U41 wait for it, so start it first | 32 |
| 5 | `EXP-U35` | VirtIO-GPU and the Wayland guest stack: the device server and what stands behind it | `architect` | aws2 (build and fuzzing, 8 cores, 4 hours of fuzzing), aws4 (the EXP-U34 lab, for the live part) | 10 to 14 hours | EXP-U34 for the live part only. The source review and the fuzzing can start now | 40 |
| 6 | `EXP-U36` | What is new on main, run live: deferred templates, the log service, vm-config, preloads | `architect` | aws4 (an overlay of the EXP-U34 lab), aws2 (harness) | 8 to 10 hours | EXP-U34 | 33 |
| 7 | `EXP-U37` | SecureDrop Workstation, installed and checked as a whole | `gemini-neon` | aws4 private lab `u37` (20 GiB) | 9 to 12 hours | nothing | 85 |
| 8 | `EXP-U38` | dom0's Fedora 41 base: which third-party packages see qube data, and which fixes they lack | `unspecified-high` | aws2 (containers, source packages), perf3bm read-only for the package list | 6 to 8 hours | nothing | 28 |
| 9 | `EXP-U39` | Xen's MSI, MSI-X and IOMMU teardown code for passed-through devices | `gemini-neon` | aws3 (nested Xen in its own work directory, emulated VT-d), aws2 (builds) | 7 to 9 hours | nothing. EXP-U41 reads this lane's results | 3 |
| 10 | `EXP-U40` | Debian, minimal and GNOME templates: Fedora parity, Flatpak and GNOME Software | `unspecified-high` | aws4 private lab `u40` | 7 to 9 hours | nothing | 69, 70 |
| 11 | `EXP-U41` | SR-IOV virtual functions for qubes | `architect` | aws3 (emulated SR-IOV bed, lab `u41`), aws2 (kernel source) | 8 to 10 hours | nothing for the review and the bed. The EXP-U34 lab if the pull request only applies on main. Reads EXP-U39's results | 13 |
| 12 | `EXP-U42` | A UEFI-booted install, and the xen.efi and unified-image paths | `unspecified-high` | aws3 private lab `u42` | 7 to 9 hours | nothing. Read `REV-255-UKI/` first | 55 |
| 13 | `EXP-U43` | qubes-mcp: an untrusted AI client behind dom0 wrapper services | `architect` | aws3 private lab `u43`, aws2 (clone) | 7 to 9 hours | nothing | 88 |
| 14 | `EXP-U44` | The CTAP and U2F proxy, run end to end with an emulated security key | `unspecified-high` | aws3 private lab `u44` | 5 to 7 hours | nothing | 44 |
| 15 | `EXP-U45` | The qubesos Ansible collection on a real system: what policy it writes | `unspecified-high` | aws4 private lab `u45` | 6 to 8 hours | nothing | 63 |
| 16 | `EXP-U46` | qubes-builderv2's job graph and caches, and the CI templates around it | `gemini-neon` | aws2 (containers), aws4 private lab `u46` for the Qubes executor | 7 to 9 hours | nothing | 64, 66 |
| 17 | `EXP-U47` | Stubdomain QEMU follow-up: the IDE targets, xen_pt and xen-platform, and the open QSTUB-02 run | `unspecified-high` | aws2 (8 cores, 6 hours of fuzzing), perf3bm for one live confirmation | 8 to 10 hours including the campaign | nothing | 7 |
| 18 | `EXP-U48` | Heads booting an installed Qubes, the fwupd Heads path, and the AEM page | `unspecified-high` | aws3 (QEMU with an emulated TPM; lab `u48` for the Qubes disk) | 8 to 10 hours | nothing | 56, 57, 90 |
| 19 | `EXP-U49` | The ZFS storage pool | `architect` | aws4 private lab `u49` | 6 to 8 hours | nothing | 25 |
| 20 | `EXP-U50` | GUI domains, other desktops and the ask prompt on a real X session | `unspecified-high` | perf2bm (real X session, display lock), aws4 private lab `u50` | 8 to 10 hours | nothing. Must not hold perf2bm at the same time as EXP-U33 | 17, 38, 39 |
| 21 | `EXP-U51` | The rest of the recipes: doc pages not yet run and forum guides ranked 11 to 30 | `unspecified-high` | aws4 private lab `u51`, aws2 (clone, documentation build) | 7 to 9 hours | nothing. Keep to the one-pull-request-a-day pacing on qubes-doc that EXP-U28 queued | 90, 92 |
| 22 | `EXP-U52` | Community tools and template recipes nobody has opened: RF Swift, the Terraform provider, qubes-air, qubes-task, Kali | `gemini-neon` | aws2 (clones), aws3 private lab `u52` | 7 to 9 hours; can be split in two (tools, Kali) | nothing | 75, 89 |
| 23 | `EXP-U53` | split-browser: finish the live check of the bookmarks finding | `unspecified-high` | aws3 private lab `u53`, or throwaway qubes on perf3bm | 3 to 4 hours | nothing | 83 |

### 2.2 Parallel schedule and host capacity

Each private nested lab uses 14 to 20 GiB RAM on `aws3` or `aws4` (32 vCPU / 123 GiB each, KVM with `nested=Y`, KSM on at L0). Keep at most 4 to 5 private labs up per host alongside `lab1`. `aws2` (16 shared AMD vCPU, 30 GiB, no KVM) runs builds, containers and fuzzers; pin concurrent fuzz campaigns to disjoint core ranges (e.g. cores 0-7 for `EXP-U35`, cores 8-15 for `EXP-U47`). `perf2bm` and `perf3bm` (bare-metal Xeon E-2386G, 32 GiB, KSM off, no qube uplink) serialize dom0 swaps under `/root/e2e/LOCK` and display tests under `/root/e2e/LOCK.display`. Give the overloaded main `aws` host no new VMs. If `architect` or `gemini-neon` hits a provider refusal on any step, rerun that step under the standing refusal-fallback rule (`ai-gateway/gemini/gemini-4-neon:xhigh` or `unspecified-high`); never treat a refusal as a verification result.

| Wave | Can run in parallel | Notes and shared locks |
|---|---|---|
| Wave 1 (highest value + R4.4 enabler) | `EXP-U31` (aws2 + aws3), `EXP-U32` (aws4), `EXP-U33` (aws2 + perf2bm), `EXP-U34` (aws4), `EXP-U35` source/fuzzing half (aws2 cores 0-7), `EXP-U38` (aws2 + perf3bm read-only), `EXP-U39` (aws3 nested Xen) | Start `EXP-U34` immediately so Wave 2 is unblocked. `EXP-U33` holds `perf2bm` (Windows qube); `EXP-U31`'s short bare-metal confirmation uses `perf3bm` under `LOCK`. Also dispatch carry-over `IF11`/`IF12` as user-reported fixes per `qubes-devel` steer. |
| Wave 2 (after Wave 1 labs clear; `EXP-U34` image ready) | `EXP-U36` (aws4 overlay of `u34`), `EXP-U35` live half (aws4 overlay of `u34`), `EXP-U37` (aws4, 20 GiB), `EXP-U40` (aws4), `EXP-U41` (aws3 emulated SR-IOV bed), `EXP-U42` (aws3 OVMF), `EXP-U43` (aws3) | `EXP-U41` reads `EXP-U39`'s MSI-X/IOMMU results. Stagger `EXP-U36`, `EXP-U37` and `EXP-U40` on `aws4` so live labs stay within RAM budget. |
| Wave 3 (remaining audits and follow-ups) | `EXP-U44` (aws3), `EXP-U45` (aws4), `EXP-U46` (aws2 + aws4), `EXP-U47` (aws2 cores 8-15 + perf3bm), `EXP-U48` (aws3 QEMU+swtpm), `EXP-U49` (aws4), `EXP-U50` (perf2bm display lock + aws4), `EXP-U51` (aws4), `EXP-U52` (aws2 + aws3), `EXP-U53` (aws3 or perf3bm) | `EXP-U50` waits until `EXP-U33` releases `perf2bm`. `EXP-U44`/`EXP-U45` coordinate with `IF12`/`IF11` via `ISSUE-FIX-CLAIMS.txt`. Keep `EXP-U51` to one `qubes-doc` PR per day behind `EXP-U28`. |

### 2.3 Common rules for all EXP-U31 to EXP-U53 lanes

Every standalone file in `briefs/EXP-U<NN>.md` carries its own copy of these rules verbatim:

- Read `/srv/qubes-lab/runs/completion-20261212/EXP-RULES.md` and `/srv/qubes-lab/runs/completion-20261212/BRIEF.md` on `aws` (and `/home/user/AGENTS.md` on the workstation) before starting.
- Defensive audit under the Qubes OS threat model only. A security finding must name a realistic attacker, the affected setup (default or opt-in), and a demonstrated confidentiality, integrity, or isolation break. Frame reliability, functional, and hardening bugs honestly.
- Keep evidence tiers distinct (bare metal, nested Qubes lab, KVM VM, harness/ASan/UBSan, container, source reading). Record the host, `/proc/sys/kernel/random/boot_id`, KSM state (`KSM on at L0` for nested labs, `KSM off` on `perf2bm`/`perf3bm`), and exact package versions or commit SHAs in every log.
- Search `/srv/qubes-lab/tracker` (`advisories/`, `proofs/`, `docs/`) and upstream issues/PRs before writing up any finding. Link existing user reports (`existing-issue`); non-security bugs found only by code analysis stay `tracker-only` under the `qubes-devel` steer, while verified security findings are exempt.
- Never post, push, comment, send mail, edit `/srv/qubes-lab/tracker`, start subagents, or post on Matrix. Do not touch `amd2` or unrelated AWS instances.
- On shared hosts (`perf2bm`, `perf3bm`, `aws3`/`aws4` `lab1`), use throwaway qubes (`e2e-exp-u<nn>-*`), take `flock /root/e2e/LOCK` and log to `/root/e2e/SWAP.log` for any dom0 package swap, and restore stock packages with `rpm -V` clean before releasing the lock. Destroy private nested labs and scratch clones when finished.
- Lane directory on `aws` (`ssh -o BatchMode=yes -o ControlMaster=no -o ControlPath=none aws`): `/srv/qubes-lab/runs/completion-20261212/EXP-U<NN>/`. Write `SUMMARY.md`, `findings.json`, `covered-clean.md`, `finding-NN/{report.md,poc/,patch/}`, and a one-line `STATUS` (`done` or `blocked: <reason>`) last.

### 2.4 Full lane briefs

#### EXP-U31: The stubdomain kernel's network path: which fixes since Linux 6.6.44 matter

| Field | Value |
|---|---|
| Rank | 1 |
| Category | `architect` |
| Hosts | aws2 (kernel build), aws3 private lab `u31`, perf3bm for a short confirmation |
| Effort | 7 to 9 hours |
| Depends on | nothing |
| Coverage table rows | 8 |

##### Why it matters

Every HVM qube has a small Linux stubdomain that runs QEMU for it. In R4.3.2 that stubdomain's kernel is Linux 6.6.44 (`xen-hvm-stubdom-linux` 4.3.4-1, built in March 2025; `Makefile.vars`: `LINUX_VERSION := 6.6.44`). When the HVM qube has a net qube, the stubdomain holds the network front end and bridges the qube's traffic (`rootfs/init` lines 74 to 88: `brctl addbr br0`, `udhcpd`).

The attacker is a compromised net qube (sys-net or sys-firewall), which the Qubes threat model expects to happen, or the HVM guest itself. The boundary is net qube to stubdomain kernel. A stubdomain is a PV domain with device-model rights over its HVM, so code running there stands on the hypervisor interfaces that EXP-U19 and EXP-U26 audited. Affected setups: Windows qubes, standalone HVMs and every other HVM-mode qube with networking.

Lane EXP-U24 (13 Dec) found the kernel 28 months behind and counted 138 CVE fixes in the bridged network path of 6.6.y after 6.6.44. It left them unread: "Nobody checked which of them are built into the stubdomain kernel or reachable."

##### Already covered (read first, don't repeat)

- `EXP-U24/finding-01/report.md`, `EXP-U24/evidence/perf3bm/live-stubdom-vif.log` and `evidence/aws2/logs/sd1.log`, `sd2.log`: XSA-522 and XSA-465 reach the stubdomain's netfront (denial of service only), XSA-544 does not.
- `EXP-U16/SUMMARY.md` and `covered-clean.md`: the stubdomain patch queue, `rootfs/init`, QEMU's sandbox flags, `evidence/stubdom-xsa544.txt`. Lines 218 to 221 list the submodules it did not audit.
- EXP-U20 (QEMU device models), EXP-U19 and EXP-U26 (what a stubdomain can do to Xen), GX-net (netfront and netback fixes already mailed).

##### Scope

1. `QubesOS/qubes-vmm-xen-stubdom-linux`, `release4.3` at `45b6b8687b08` (Linux 6.6.44, QEMU 9.0.2) and `main` at `33cfacfd50a1` (Linux 6.18.62, QEMU 11.1.3): `linux/config/05-base`, `10-xen`, `20-qemu`, `30-boot-img`, `40-mem`, `50-full`, `linux/patches/`, `rootfs/init`, `rootfs/qemu-ifup`, `rootfs/qemu-ifdown`, `Makefile.stubdom`, `Makefile.vars`.
2. The network path inside the stubdomain: `drivers/net/xen-netfront.c`, `net/bridge/`, `net/core/` (skb, GRO and GSO handling), `net/ipv4/`, `net/ipv6/`, netfilter if it is built, the TAP device QEMU uses, and busybox 1.36.1 `udhcpd`, which answers the guest.
3. Upstream `linux-6.6.y`, `v6.6.44..v6.6.164`, limited to files the stubdomain configuration compiles.
4. The submodules `qrexec`, `usbproxy` and `pulseaudio/gui-agent` at the pinned commits, only for what the stubdomain build compiles and who can talk to it.

##### Method

1. Build the stubdomain kernel on aws2 exactly as the spec does. Keep the final `.config` and the object list. From them, work out which fixed files are built. The first deliverable is a table: fix, file, built or not, who can reach it (net qube, guest, dom0 only).
2. For each built and reachable fix, read the fix and the 6.6.44 code and say what the unfixed bug gives a net qube. Use upstream's own reproducers and selftests where they exist. Don't write a new crash trigger for a memory-safety bug unless a fixed build is there to compare with.
3. Live check in the private nested lab: a throwaway HVM qube behind a throwaway net qube. Confirm the topology (`xl list`, the stubdomain's `device/vif` in XenStore). Run the net-qube side tests against the stock package and against a stubdomain package rebuilt with a newer kernel (6.6.164, and the 6.18.62 that `main` uses if the `release4.3` tree takes it).
4. Regression with the rebuilt package: an HVM boots with and without PV drivers, its network works, audio and USB passthrough to the HVM work, and sys-net and sys-usb (HVM by default) start.
5. Repeat the topology check and the regression set once on bare metal (perf3bm, throwaway qubes, package swap under the lock).
6. If nothing reachable turns up, the result is still an update request with evidence: the fix table and a tested kernel bump.

##### Expected proof

The fix table. For each reachable item, a stock and a rebuilt run in the nested lab with the stubdomain console log. The regression runs. A tested change to `Makefile.vars` and the kernel configuration for `release4.3`. A security claim needs a shown effect of the net qube on the stubdomain beyond a crash of that one qube's device model; otherwise the item is a reliability or hardening item.

Standalone brief file: `briefs/EXP-U31.md` (includes full standard lane rules).

---

#### EXP-U32: Cards and devices that land in dom0: PCI SD readers, PCIe hotplug, FireWire

| Field | Value |
|---|---|
| Rank | 2 |
| Category | `unspecified-high` |
| Hosts | aws4 private lab `u32` |
| Effort | 6 to 8 hours |
| Depends on | nothing |
| Coverage table rows | 12 |

##### Why it matters

Qubes puts USB controllers into sys-usb so that a hostile stick meets a qube that can be thrown away. Other buses stay in dom0. Many laptops have a PCI SD card reader (`sdhci-pci`, `rtsx_pci`), and a card put into it is a block device in dom0. Thunderbolt and USB4 can add PCIe devices while the machine runs, and FireWire controllers allow DMA.

The attacker is someone who can insert a card or plug in a device, the same attacker sys-usb exists for, or a user who trusts a card they were given. The boundaries are physical port to dom0 kernel drivers, and card contents to dom0's udev, blkid, LVM, udisks and desktop session.

Users reported this years ago and the reports are open: qubes-issues #2055 and #7886 for SD readers, #2454, #4353, #6620 and #1673 for FireWire and Thunderbolt. The audit has one sentence on it (`EXP-U3/covered-clean.md` line 38: "PCI SD card readers stay in dom0 ... PCIe hotplug disabled in dom0") and no test.

##### Already covered (read first, don't repeat)

- EXP-U2 and EXP-U2-ver: dom0's udev ignore rules for qube volumes (dm and loop devices). They say nothing about physical cards.
- EXP-U25 and EXP-U25-ver: the LVM devices file on Btrfs and upgraded systems; scripts for planting hostile volume contents are in `EXP-U25/raw/bin/`.
- EXP-U9 lead L-01 and `qubes-core-admin-linux#255`: the dom0 initramfs ignores the LVM devices file.
- EXP-U3: `qubes-pciback.sh` and usbguard for USB. I3-e2e and EXP-U25 show how an install is driven in a nested VM.

##### Scope

1. What decides dom0's behaviour: `QubesOS/qubes-core-admin-linux` `system-config/00-qubes-ignore-devices.rules`, `12-qubes-ignore-lvm-devices.rules`, `qubes-usbguard.conf`, `qubes-usb-rules.conf`, `dracut/modules.d/90qubes-pciback/qubes-pciback.sh`, `dracut/dracut.conf.d/qubes-disable-block-scan.conf`; the kernel command line the installer writes (`rd.qubes.hide_all_usb`, `rd.qubes.hide_pci`); `QubesOS/qubes-linux-kernel` `config-base` (`CONFIG_MMC_SDHCI_PCI`, `CONFIG_MISC_RTSX_PCI`, `CONFIG_HOTPLUG_PCI_PCIE`, `CONFIG_USB4`, `CONFIG_FIREWIRE_OHCI`, `CONFIG_FIREWIRE_SBP2`); udisks2, the Thunar volume manager and the Xfce settings as installed in dom0.
2. What an installed 4.3.2 system does when a card is inserted, when a PCIe device is hot-added, and when a FireWire controller is present.

##### Method

1. Boot the private lab from a private copy of the boot script with extra emulated hardware: `-device sdhci-pci` with an `sd-card` drive, and a spare `pcie-root-port` for hot-add through QMP `device_add` (try `e1000e`, `nvme`, `qemu-xhci`, `sdhci-pci`). QEMU has no Thunderbolt or FireWire controller. For those two, read the kernel configuration and module autoload rules and say plainly what was and was not shown.
2. Baseline with nothing inserted: which dom0 drivers are bound, `lsblk`, `udevadm monitor`.
3. Insert cards (medium change or hot-add of the reader) that carry: a partition table with many partitions; ext4, vfat, exfat and Btrfs file systems with dom0's own root label and UUID; an LVM PV with a volume group named `qubes_dom0`; an md superblock; a LUKS header. Record in dom0 which programs open the card, the `ID_FS_*` properties, whether LVM lists or activates it, whether udisks or the desktop mounts it or offers to, what a kernel update (`dracut`, `grub2-mkconfig`) does with the card present, and what the next boot does with the card left in.
4. Hot-add a PCIe network card, an NVMe disk and a USB controller while dom0 runs. Do drivers bind? Does a network interface come up in dom0? Does usbguard apply to the new USB controller?
5. Fixes, smallest first, each with a before and after run plus normal use (boot, sys-usb start, `qvm-block`): hide SD host controllers (PCI class 0805) from dom0 the way USB controllers are hidden and give them to the USB qube, or keep them and stop the probing and mounting.

##### Expected proof

One table per bus: what dom0's kernel, udev and desktop did. Logs with boot_id and the QMP commands. Whole-screen dumps if a mount prompt or an automount shows. A finding is a security finding only if card contents made dom0 act on them (mount, activate, boot from) or a hot-added device got a bound driver and a usable path into dom0. Link #2055 and #7886 as `existing-issue`; a fix for a user-reported issue may go upstream through the judge queue.

Standalone brief file: `briefs/EXP-U32.md` (includes full standard lane rules).

---

#### EXP-U33: Windows qubes: PV drivers under a hostile back end, and QWT-NG in a real guest

| Field | Value |
|---|---|
| Rank | 3 |
| Category | `architect` |
| Hosts | aws2 (clone, harness, driver build), perf2bm (Windows qube) |
| Effort | 9 to 12 hours |
| Depends on | nothing; must not share perf2bm's display lock with EXP-U50 |
| Coverage table rows | 77, 78 |

##### Why it matters

A Windows qube with Qubes Windows Tools runs the Xen PV drivers in its kernel. Their peers are the net qube (xenvif and xennet), dom0 or a storage qube (xenvbd) and xenstored (xenbus). The attacker is a compromised net qube. The boundary is back end to Windows guest kernel: in the Qubes model a net qube must not be able to take over the qubes behind it.

Most of this code has no review record. The lab clone of `qubes-vmm-xen-windows-pvdrivers` never had its submodules initialised, so ledger s7 (lines 296 to 300) marks `xenbus`, `xeniface`, `xennet`, `xenvbd` and `xenvif` "NOT AUDITED". EXP-U11 (12 Dec) then read two files (`xeniface` `wmi.c`, `xenvif` `parse.c`), found one receive-path bug in a harness (mailed as an RFC to win-pv-devel) and wrote: "the PV network and block paths were read, not run".

QWT-NG (the Summit talk "QWT-NG") was reviewed in source on 11 Dec. Its one live proof says "no Windows guest or win-idd driver was involved".

##### Already covered (read first, don't repeat)

- Ledger s7, advisory 40, `EXP-U11/SUMMARY.md` and `covered-clean.md`, EXP-U11-ver: `file-receiver.exe` against 36 hostile names live, the GUI agent's `capture.c`, `send.c`, `main.c`, xeniface ACLs listed live.
- L7-e2e-windows and L7b: how a Windows 11 qube was created on perf2bm and how drivers and agents were built with the EWDK through qubes-builderv2's Windows build script.
- sub-f6 and sub-vf6 (QWT-NG source review), advisory 64, proofs `xenproject__xenvif__gso-rx-length-validation` and `arkenoi__qubes-win-idd-driver__11`.

##### Scope

1. `QubesOS/qubes-vmm-xen-windows-pvdrivers` `master` at `b3a10ee` (version 4.2.1, 8 Dec 2026) with its submodules at their pins: `xenbus` `1647577` (github.com/omeg/xenbus), `xeniface` `7b8732c`, `xennet` `cea8572`, `xenvbd` `db1af4d`, `xenvif` `94853a0` (xenbits `pvdrivers/win/*`). Clone on aws2 with `--recurse-submodules` and record the commits.
2. Peer-facing code first: xenvif receiver and transmitter rings, front-end state handling, checksum and segmentation offload; xennet's NDIS glue; xenvbd ring, front end, grant handling and indirect descriptors; xenbus store (replies from xenstored), event channels, grant table, suspend and resume; xeniface IOCTLs and who may call them.
3. The Windows vchan library and QWT components, only where a peer controls the input.
4. QWT-NG: `arkenoi/qubes-win-idd-driver`, `arkenoi/qubes-core-agent-windows`, `arkenoi/qubes-gui-agent-windows`, and the update subsystem the Summit talk names. Find it in those repositories and record which commit you read.

##### Method

1. Line-by-line review with the back end as the attacker. Record every file with the line ranges read.
2. ASan and UBSan harnesses on aws2 for the ring and packet parsers, as EXP-U11 did for the GSO path.
3. Live on perf2bm: a Windows 11 qube with QWT 4.3.0-1 behind a throwaway net qube (no uplink is needed). Drive the guest from that net qube with short and oversized frames, bad checksum and segmentation metadata, ring index jumps and front-end state flaps. Attach a block device from a throwaway storage qube with odd sector sizes and state changes. Turn on Driver Verifier for the Xen drivers in the guest and collect any bugcheck.
4. Where a fix is written, build the driver test-signed, install it in the throwaway guest and repeat. Don't write crash inputs beyond what the stock and fixed comparison needs.
5. QWT-NG: install it in a second throwaway Windows qube and run its display driver and update paths the same way.
6. perf2bm rules apply: throwaway qubes only, no reboot, package swaps under the lock.

##### Expected proof

The file list with line ranges. Harness logs. For each live item the guest's result on the stock driver and on the fixed one. Fixes for upstream drivers are prepared as `[RFC PATCH]` kits for win-pv-devel through the judge queue (security fixes only), and as an issue for the xenbus fork.

Standalone brief file: `briefs/EXP-U33.md` (includes full standard lane rules).

---

#### EXP-U34: A nested lab that runs the R4.4 development packages, and the regression set on it

| Field | Value |
|---|---|
| Rank | 4 |
| Category | `unspecified-high` |
| Hosts | aws4 private lab `u34` (16 GiB, 8 vCPUs), aws2 for package builds if needed |
| Effort | 8 to 12 hours |
| Depends on | nothing. EXP-U36 and the live parts of EXP-U35 and EXP-U41 wait for it, so start it first |
| Coverage table rows | 32 |

##### Why it matters

Every live result of this audit comes from R4.3.2. The next release already exists as code: `qubes-vmm-xen` `main` is Xen 4.22.0 (`rdevel` build `xen-4.22.0-1.18`), `qubes-linux-kernel` `main` is 7.3.7, the stubdomain on `main` is QEMU 11.1.3 with Linux 6.18.62, and `qubes-core-admin` `main` (`e4f81ba1`, 14 Dec) is 478 commits ahead of `release4.3` (`d092db8b`, v4.3.55).

The lanes that looked at `main` say what they could not do. N2-core-fresh: "Nothing was tested live". IF1: the main packages "conflict with R4.3 dom0". ADV20-REMOTEVM: "Not covered: a 4.4 system". EXP-U16 finding 01 (the R4.4 development builds miss four XSA fixes that R4.3 has) rests on source and a hypervisor build.

This lane is tooling plus verification. It has no attacker of its own. It makes every boundary testable on the release where new code lands, and it shows which of our open fixes are still needed there.

##### Already covered (read first, don't repeat)

- `INFRA4/SUMMARY.md` and `/srv/e2e/README.md` on the lab hosts: how labs are built from the base image.
- I3-e2e and EXP-U25: unattended installs from a signed ISO in a nested VM, and an in-place upgrade.
- EXP-U16 (versions and patch queues on `main`), N1-xen-fresh, N2-core-fresh.

##### Scope and method

1. Find out how the development release can be installed today: the `r4.4` or `rdevel` repositories on yum.qubes-os.org, any development ISO or openQA image, the repository files in `qubes-release` for it, and `qubes-builderv2` `example-configs`. Write down what exists, with URLs, and check every signing key against `QubesOS/qubes-secpack`.
2. Build the lab. First choice: install from a signed development ISO. Second: a fresh 4.3.2 install moved to the development repositories the way the project documents. Third: build the dom0 and VM packages from the `main` branches with builderv2 on aws2 and install them. Say which path was used. A lab built from our own packages is labelled so in every later proof.
3. Bring-up checks: Xen and kernel versions, qubesd running, a template installed, sys-net, sys-firewall and sys-usb start, qrexec works, the GUI is visible on the lab's display, a disposable starts.
4. Regression set. Take the open security-tagged and `[bug:mid]` items from the tracker's `docs/submissions.md` whose proof has a script. Candidates are the pull requests that are still open among `qubes-core-admin` #997, #999, #1000, #1011, #1022, #1023; `qubes-core-agent-linux` #703 to #715; `qubes-core-qrexec` #256 to #262; `qubes-core-qubesdb` #88, #89; `qubes-gui-daemon` #190 to #200; `qubes-core-admin-client` #545, #546; `qubes-app-linux-usb-proxy` #66; `qubes-core-admin-linux` #254, #255. Check each one's state first. For each, run the proof's script and record one of: still reproduces on main, already fixed on main (name the commit), does not apply.
5. Check EXP-U16 finding 01 on the running hypervisor: are the fixes for XSA-524, 525, 535 and 543 in the installed build (package changelog and the SRPM's patch list)?
6. Save the lab as a base image that other lanes can overlay, under a new name next to the existing base image (never overwrite it), and write `LAB.md`: how to boot, update and reset it.

##### Expected proof

`LAB.md`, the bring-up log, the image's sha256, and one table for the regression set with a log per item. Any regression on main that is a security problem goes to `finding-NN/` like in any other lane.

Standalone brief file: `briefs/EXP-U34.md` (includes full standard lane rules).

---

#### EXP-U35: VirtIO-GPU and the Wayland guest stack: the device server and what stands behind it

| Field | Value |
|---|---|
| Rank | 5 |
| Category | `architect` |
| Hosts | aws2 (build and fuzzing, 8 cores, 4 hours of fuzzing), aws4 (the EXP-U34 lab, for the live part) |
| Effort | 10 to 14 hours |
| Depends on | EXP-U34 for the live part only. The source review and the fuzzing can start now |
| Coverage table rows | 40 |

##### Why it matters

The Summit talk "VirtIO-GPU is coming to Qubes OS" announces a beta preview with GPU-accelerated rendering through paravirtualization. Today a qube sends pixels and window metadata to dom0. With VirtIO-GPU a qube sends GPU command streams to a device server (`qubes-virtgpu-host`, a fork of `vhost-device-gpu`), which hands them to a renderer and, with native contexts, on to the host's kernel graphics driver.

The attacker is any qube that is given the device. The boundary is qube to device server, and through it to the renderer libraries and the GPU driver of dom0 or the GUI domain. It is the largest new guest-facing surface of the next release.

So far the audit has source reviews and unit harnesses: sub-a1 (11 Dec), N3-rust-vhost-fresh (12 Dec) and ledger e4, which patched a guest-triggerable 64 GiB allocation and several reply-size bugs in `qubes-virtgpu-host` at `b81683f`. The coverage ledger lists `qubes-vhost-frontend` as partial after its history was rewritten. Nothing was fuzzed, nothing ran with a guest, and the renderer side was never opened.

The directories `runs/virtgpu.9xi0drYu`, `runs/allgpu` and `runs/test-release-20261213` on the lab host belong to a separate feature project (AMD native context on its own machine). They are not audit coverage. Read them to see how a guest and a fake back end were wired. Don't change them, and don't use that project's machine: audit lanes never touch it.

##### Already covered (read first, don't repeat)

- `runs/master-completion-20261211/sub-a1-rust-vmm-xen-vhost/REPORT.md` and `sub-v10-adversarial-a1-rust-vmm/REPORT.md`.
- `N3-rust-vhost-fresh/SUMMARY.md`, `N3v-verify/`: `qubes-vhost-frontend` `xenbus` at `890f069`, three availability-only bugs confirmed with a harness.
- Ledger e4 rows 5 and 6 (`qubes-gui-rust`, `qubes-virtgpu-host`), advisory 62, proofs `QubesOS__rust-vmm__1` (live two-domain grant mapping) and `rust-vmm__rust-vmm__issue-221`.
- EXP-U10 and EXP-U22 for today's GUI protocol.

##### Scope

1. `QubesOS/qubes-virtgpu-host` `main` at `b81683f` (`vhost-device-gpu/src/{protocol,device,renderer,gpu_types,lib,main}.rs`, 4,122 lines); `QubesOS/qubes-vhost-frontend` `xenbus` at `890f0694` (`src/mmio.rs`, `xs.rs`, `xdm.rs`, `frontend.rs`); `QubesOS/vhost` `xen-frontend` (`479090d4`); `QubesOS/rust-vmm-xen` `virtio-pvh` (`96695ad2`); `QubesOS/rust-vmm` `os-handle` (`f811a5d`). These branches get force-pushed: fetch all heads first and record them.
2. What the device server links and calls: the renderer it selects (read `renderer.rs` and `Cargo.lock`), the capability sets it offers by default (virgl, venus, DRM native context, cross-domain), the process it runs in (dom0 or a GUI domain, which user) and any sandbox around it.
3. The guest-visible protocol: every `VIRTIO_GPU_CMD_*` the server accepts, the life of resources and blobs, attaching and detaching backing memory through Xen grants (who maps what, and for how long), fences, and the cross-domain channel for Wayland if it is enabled.
4. Upstream work in progress: open pull requests and branches in these repositories and in `qubes-core-admin`, `qubes-gui-daemon`, `qubes-gui-agent-linux` and `qubes-core-agent-linux` that wire the device to qubes. List them as "not merged". Review only what is merged or linked from the Summit talk.

##### Method

1. A one-page trust map first: processes, sockets, who runs as root, which memory is shared, and which host kernel calls a guest command can lead to.
2. Line-by-line review of the server and the front end against a hostile guest: lengths, counts, resource ids, use after detach, grant lifetime when the guest revokes or dies, reply sizes, and blocking calls that let one qube stall others.
3. Fuzzing on aws2, which needs no GPU: one target on command decoding and the command loop with a stub renderer; a second with the real renderer on a software stack where it builds. ASan and UBSan on the C side. Report executions, coverage, every crash with a minimised input, and whether ledger e4's patches already cover it.
4. Live part, only as far as a lab can go: on the EXP-U34 lab, install the preview packages if the development repositories have them and run a guest with software rendering on the host side. Record what was possible. A run on a real GPU needs hardware this lane doesn't have. List it under "not covered"; don't simulate it.

##### Expected proof

The trust map. The list of files read. Fuzzing statistics and the triage of every crash. For each finding, the stock and the fixed result under the harness, and live where the lab allows. The triage is worth a second look by a `gemini-neon` verifier lane before anything is sent.

Standalone brief file: `briefs/EXP-U35.md` (includes full standard lane rules).

---

#### EXP-U36: What is new on main, run live: deferred templates, the log service, vm-config, preloads

| Field | Value |
|---|---|
| Rank | 6 |
| Category | `architect` |
| Hosts | aws4 (an overlay of the EXP-U34 lab), aws2 (harness) |
| Effort | 8 to 10 hours |
| Depends on | EXP-U34 |
| Coverage table rows | 33 |

##### Why it matters

R4.4 changes how a qube is tied to its template and where its logs go.

Deferred templates (Summit talk "Quality of life improvements in Qubes OS") let the template of a running qube be changed; the change is applied at shutdown. The code is on `qubes-core-admin` `main` only: `qubes/vm/appvm.py` `apply_deferred_template()`, `qubes/vm/dispvm.py`, and the Admin API argument `admin.vm.feature.CheckWithTemplate+<feature>+deferred` (`qubes/api/admin.py`, `_get_template_feature_options`).

sys-log (Summit talk "sys-log") adds a qrexec service, `qubes.Log`, through which qubes write into a log qube. The receiver is `qubes-rpc/vm-log.c` on `qubes-core-agent-linux` `main` (318 lines, absent on `release4.3`). Its back end is chosen by the QubesDB key `/vm-config/log-backend`.

The attackers are a qube that sends log lines, a qube whose template is switched while it runs, and a compromised template. The boundaries are qube to log qube, and the trust a qube carries over from its old template to its new one (features, tags, firewall, policy rules that match on tags). All of this was read in source only: `EXP-U12/covered-clean.md` section 1.2 for `vm-log.c`, N2-core-fresh for core-admin `main`. None of it ever ran.

##### Already covered (read first, don't repeat)

- `EXP-U12/covered-clean.md` 1.2: `vm-log.c` lines 1 to 319 (name check, 4096-byte line limit, display sanitising, `"%s"` format).
- `EXP-U13/covered-clean.md`: Whonix features are read from the active template until shutdown (`qubes/features.py:193-200`).
- `EXP-U7/covered-clean.md` section 4 (life cycle of preloaded disposables on 4.3.2), advisory 49, and the coverage page's row U7-02 (a preload keeps old features; the patch was rejected).
- `EXP-U27/covered-clean.md`: deferred netvm changes on paused qubes (`qubes/vm/mix/net.py`).
- EXP-U23: the Admin API call matrix and its property-test harness, `lab-host-aws3/proptest.py`, which can be reused.
- `UPSTREAM-DELTA-REVIEW-20261214/leads/`: today's leads on new core-admin commits.

##### Scope

1. `qubes-core-admin` `main` (record the head) against `release4.3`: `qubes/vm/appvm.py`, `qubes/vm/dispvm.py`, `qubes/vm/mix/dvmtemplate.py`, `qubes/vm/mix/net.py`, `qubes/features.py`, `qubes/api/admin.py`, `qubes/ext/vm_config.py`, `qubes/ext/admin.py` (protected features such as `deferred-netvm-original`), and the tests `qubes/tests/integ/basic.py` `test_300_deferred_template` and `qubes/tests/integ/dispvm.py` from line 1340.
2. `qubes-core-agent-linux` `main`: `qubes-rpc/vm-log.c` and its packaging (`/etc/qubes-rpc/qubes.Log`). Search every `QubesOS/*` main branch and the open pull requests for `qubes.Log` and `log-backend` to find the sender side and the policy. Write down what exists and what does not.
3. Other main-only changes the Summit talks name that touch a boundary: qubesd's caches and their invalidation (the MCP talk mentions a cache-invalidation bug fixed upstream: find that commit), API-call tracing, and per-qube memory reporting.

##### Method

On an overlay of the EXP-U34 lab:

1. Deferred template. For an AppVM, a named disposable, and a disposable template with running and preloaded disposables: change the template while the qube runs, then check before and after shutdown. Check the effective features (active against deferred), tags, firewall, `default_dispvm`, policy decisions that depend on template-derived tags (Whonix `anon-vm`), which template the root volume really comes from, what `admin.vm.feature.CheckWithTemplate` answers with and without `+deferred`, and whether a qube with limited Admin API rights can set or see deferred state it should not. Rerun EXP-U23's matrix for the new and changed methods.
2. `qubes.Log`. Who may call it under the default policy. A flood of lines: does it fill the log qube's disk, can one qube starve the others. Control characters and forged identities in lines (the service takes the name from `QREXEC_REMOTE_DOMAIN`: confirm it). The `file://` back end's path handling. What senders do when the log qube is down. Add an ASan and UBSan build of `vm-log` with a small harness.
3. vm-config. Which features reach `/vm-config/`, the size limits, and whether a qube can influence another qube's `/vm-config/`.
4. Preloaded disposables on main: rerun EXP-U7's life-cycle checks.

##### Expected proof

For each feature a table (case, expected, observed) with logs from the lab, plus the harness output. A patch with a before and after run for anything found.

Standalone brief file: `briefs/EXP-U36.md` (includes full standard lane rules).

---

#### EXP-U37: SecureDrop Workstation, installed and checked as a whole

| Field | Value |
|---|---|
| Rank | 7 |
| Category | `gemini-neon` |
| Hosts | aws4 private lab `u37` (20 GiB) |
| Effort | 9 to 12 hours |
| Depends on | nothing |
| Coverage table rows | 85 |

##### Why it matters

SecureDrop Workstation turns a Qubes machine into a newsroom tool. It creates its own qubes (sd-app, sd-proxy, sd-gpg, sd-devices, sd-viewer, sd-log, sd-whonix), installs dom0 policy files (`files/31-`, `32-` and `36-securedrop-{admin,journalist}.policy`) and applies its own Salt states (`securedrop_salt/*.sls`, `admin_salt/*.sls`). Its users are high-value targets. It also leans on the newest Qubes features: the Summit talk "Making Qubes and SecureDrop better, together" names preloaded disposables and QubesDB vm-config.

The attackers are a malicious submission opened in sd-viewer, a compromised sd-proxy (it talks to the server over Tor) and a compromised sd-devices (USB export). The boundaries are those qubes to sd-app and sd-gpg, which holds the submission key, and any of them to dom0.

The audit read the code (ledger c1, 9 Dec: every file, patches with unit tests) and tested one dom0 tool on bare metal (proof `freedomofpress__securedrop-workstation__2071`). It never installed the workstation. So the policy as installed, next to Qubes' own policy, was never evaluated, and no qube of it was ever attacked from the inside.

##### Already covered (read first, don't repeat)

- `runs/expansion-20261209/lane-c1-top-community/SUMMARY.md` and `coverage.md`, rounds 2 and 3; ledger `c1-top-community-coverage.md`.
- `runs/master-completion-20261211/sub-v3-adversarial-p6b-qubes-and-securedrop/REPORT.md`, advisory 55.
- Proofs `freedomofpress__securedrop-workstation__2071` and `__issue-2070`; lane SDW-2070 is blocked as a duplicate of that PR. Don't open anything on #2070.
- EXP-U7: the policy matrix tool (`EXP-U7/policy-matrix/policy_matrix.py`) and its method.

##### Scope

`freedomofpress/securedrop-workstation` `main` (lab clone at `0b340c0`, 7 Dec 2026; read `VERSION`): `files/*.policy`, `securedrop_salt/`, `admin_salt/`, `securedrop_shared/`, `sdw_updater`, `sdw_notify`, `sdw_util`, `securedrop_manage`, `rpm-build/`. `freedomofpress/securedrop-client` `main` (`72630be6`): client, export, log and proxy. The RPMs and Debian packages built from them, and the project's package repositories and keys.

##### Method

1. Provision the workstation in the private lab with the project's documented development or staging setup (its `Makefile` targets and `docs/`); record which one. Use a throwaway submission key and a stand-in server: the SecureDrop development server in a container on the lab host, or the project's test fixtures. Never use a real SecureDrop instance.
2. Dump the installed policy and evaluate it with EXP-U7's matrix tool: every service, every source, every target, with the SecureDrop qubes and tags present. List every allow that goes from a less trusted SecureDrop qube to a more trusted one or to dom0, and compare the list with the project's own threat model (`docs/`, `architecture-decisions/`).
3. Live checks from each attacker position, as root in a throwaway copy of sd-viewer, sd-proxy and sd-devices: which qrexec calls succeed; what reaches sd-gpg and how the caller is checked; the export flow to USB; the logging path into sd-log (flood, forged lines); the vm-config values each qube sees; preloaded sd-viewer disposables (does a viewer ever see a second submission, is state left between sources); and `sdw_updater`, a dom0 GUI that reads output from qubes.
4. Read the project's `SECURITY.md` before proposing how anything is reported. A public issue is prepared only if their policy allows it and the claim bar is met.

##### Expected proof

The installed versions. The policy matrix result files. For each attacker position a log of calls and results. For each finding a patch with a before and after run in the lab.

Standalone brief file: `briefs/EXP-U37.md` (includes full standard lane rules).

---

#### EXP-U38: dom0's Fedora 41 base: which third-party packages see qube data, and which fixes they lack

| Field | Value |
|---|---|
| Rank | 8 |
| Category | `unspecified-high` |
| Hosts | aws2 (containers, source packages), perf3bm read-only for the package list |
| Effort | 6 to 8 hours |
| Depends on | nothing |
| Coverage table rows | 28 |

##### Why it matters

dom0 is Fedora 41 plus the Qubes packages. The audit checked the Qubes-owned dom0 packages (`audit/tcb/dom0-bom-remaining-tcb.md`), checked Xen, the kernel and QEMU against every XSA (EXP-U24), and tested librpm and dnf for the update path (EXP-U1b). It did not ask the same question about the rest of dom0: the X server and its libraries, GTK and text shaping (window titles, notifications and menu entries come from qubes), the notification daemon, PipeWire and PulseAudio (audio streams come from qubes), systemd, Python, tar, gzip, scrypt, GnuPG and OpenSSL.

`EXP-U1/covered-clean.md` says so in one line: "Fedora 41 still receives updates was not checked."

The attacker is any qube, through data dom0 already accepts from it. The boundary is qube to dom0's user-space libraries. The result is a list, like EXP-U24's XSA table. It may well end with "nothing reachable is missing". That is worth knowing too.

##### Already covered (read first, don't repeat)

- `audit/tcb/dom0-bom-remaining-tcb.md` (the seven Qubes-owned packages) and `audit/tcb/historical-qsb-gap-components.md` (the component classes of past QSBs).
- EXP-U24: the method and scripts for a per-advisory table (`EXP-U24/scripts/`).
- EXP-U1 and EXP-U1b: rpm, dnf5, libsolv, the order of checks in `qubes-receive-updates`; 55 of the 124 Qubes-signed package names in dom0 also exist in Fedora 41.
- `EXP-U5/covered-clean.md`: dom0 never runs an image library on bytes from a qube; how notification and menu text is sanitised.
- EXP-U22 (what `qubes-guid` passes on to the X server), EXP-U2 (udev, blkid, lvm2 on qube volumes), EXP-U3 (fwupd's libraries).

##### Scope

The installed package set of a current R4.3.2 dom0 with vendor, build time and source package (take it read-only from perf3bm and from a nested lab). Fedora 41's update history and end-of-life date, from Fedora's own announcement and repository metadata. The Qubes r4.3 repositories (`current`, `security-testing`) for Fedora packages that Qubes rebuilds or patches.

##### Method

1. Sort every non-Qubes dom0 package into one of three classes: (a) it parses or renders data a qube controls in a default setup, (b) only in an opt-in setup, (c) never. For (a) and (b) name the path, for example window title, `qubes-guid`, X property, window manager, text layout. Mark each path "shown in <lane>" or "by reading". This table is the first deliverable.
2. For classes (a) and (b), list the CVEs and upstream security fixes published after the installed build: later Fedora releases' changelogs and update notices, upstream advisories, distribution trackers. Decide per item: fixed in the installed build, not fixed, or not applicable to how Qubes uses the package. Keep the evidence (changelog line, patch present in the source package).
3. For "not fixed" items in class (a): can a qube reach the affected code with the data it controls? Read the path. If upstream has a regression test or a public test file, run it against the installed binary in a container with the same package. No new exploit work.
4. Report the table, the reachable-and-unfixed list (it may be empty) and a proposed action for each entry. Search qubes-issues for an existing issue about dom0's base release and link it.

##### Expected proof

The package list with hashes. The classification table. For each CVE row the evidence behind the verdict. Container runs for the few items that have tests. Whether an advisory is "DoS only" is taken from upstream; say so.

Standalone brief file: `briefs/EXP-U38.md` (includes full standard lane rules).

---

#### EXP-U39: Xen's MSI, MSI-X and IOMMU teardown code for passed-through devices

| Field | Value |
|---|---|
| Rank | 9 |
| Category | `gemini-neon` |
| Hosts | aws3 (nested Xen in its own work directory, emulated VT-d), aws2 (builds) |
| Effort | 7 to 9 hours |
| Depends on | nothing. EXP-U41 reads this lane's results |
| Coverage table rows | 3 |

##### Why it matters

sys-net and sys-usb hold PCI devices on every default install. Their kernels, and the stubdomains that model those devices, reach Xen's MSI and interrupt-remapping code. Two records name that code as unread. EXP-U26 (13 Dec): "`arch/x86/msi.c` (MSI-X table handling behind `map_pirq`) was not line-reviewed; it is the largest piece of stubdomain-reachable code left without a record." Ledger s1: for `xen/drivers/passthrough/`, "staging deltas" only, "quarantine/teardown not line-reviewed". Lane H3-xen-boundary holds an MSI-X descriptor patch that was built and never run.

The attacker is a compromised net or USB qube, or its stubdomain. The boundary is a qube with a PCI device to Xen.

##### Already covered (read first, don't repeat)

- Ledgers s1 and s1b; `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`.
- `EXP-U19/covered-clean.md`: `vmsi.c` table read and write bounds, `irq.c` `hvm_inject_msi`.
- `EXP-U26/covered-clean.md` and `reachable-hypercalls.md`: `physdev.c`, the permission paths in `irq.c`, and what a stubdomain may call.
- EXP-U18 (qubesd, libxl and libvirt PCI attach and detach), EXP-U24 (XSA-509 and XSA-510 status), advisory 37, `H3-xen-boundary/` (patch p1/0013), `XK-review-carbon/verdicts.json` (the test plan for the MSI-X patch).
- `runs/sriov-bed-20261212/REPORT.md`: Xen on QEMU's emulated VT-d needed `snoop-control=on` before a guest with a passed-through device booted.

##### Scope

Xen 4.19.6 with the `QubesOS/qubes-vmm-xen` `release4.3` patch queue (`9a0e6ec`), and upstream `staging` for drift: `xen/arch/x86/msi.c`; the parts of `xen/arch/x86/hvm/vmsi.c` and `xen/arch/x86/irq.c` that EXP-U19 and EXP-U26 did not list; `xen/drivers/passthrough/pci.c` (assign, deassign, quarantine, release on domain destroy, MSI-X teardown); `xen/drivers/passthrough/vtd/` (`iommu.c`, `intremap.c`, `qinval.c`, `quirks.c`); `xen/drivers/passthrough/amd/` (`iommu_intr.c`, `iommu_map.c`, `pci_amd_iommu.c`, `iommu_cmd.c`); `xen/drivers/passthrough/x86/` (`hvm.c`, `iommu.c`).

##### Method

1. An entry-point table first: which guest or stubdomain action reaches each function (physdev operations, MSI-X table writes through QEMU and directly, interrupt delivery, device reset, domain destroy with interrupts pending).
2. Line-by-line review with that table as the guide. Check each candidate against published XSAs and `staging`.
3. Nested Xen on aws3 with emulated VT-d (`intel-iommu,intremap=on,caching-mode=on,snoop-control=on`) and an emulated network card passed to an HVM guest and to a PV guest. Run mask and unmask races, table writes during teardown, destroy under interrupt load, and repeated attach and detach, on a debug and a release build of the hypervisor. Use XTF where a test fits. Run H3's MSI-X patch stock against patched.
4. AMD: source review. If Xen boots under QEMU's software emulation with `amd-iommu` (EXP-U16-ver ran SVM under it), run the same set there and label every result "emulated CPU, not hardware".

##### Expected proof

The entry-point table. `covered-clean.md` with line ranges and the guard that holds for each function. For each candidate a stock and a patched run on nested Xen. Nothing is written publicly about an XSA that is still under embargo.

Standalone brief file: `briefs/EXP-U39.md` (includes full standard lane rules).

---

#### EXP-U40: Debian, minimal and GNOME templates: Fedora parity, Flatpak and GNOME Software

| Field | Value |
|---|---|
| Rank | 10 |
| Category | `unspecified-high` |
| Hosts | aws4 private lab `u40` |
| Effort | 7 to 9 hours |
| Depends on | nothing |
| Coverage table rows | 69, 70 |

##### Why it matters

Most live checks of this audit ran on `fedora-44-xfce`. The same repository ships Debian 13 and 12 templates, minimal templates and a GNOME flavour (`templates-itl`: `debian-13`, `debian-13-xfce`, `debian-13-minimal`, `debian-12*`, `fedora-44-minimal`, `fedora-44-gnome`), and Whonix and Kicksecure are built on Debian.

Several lanes say they did not run Debian. `EXP-U7/covered-clean.md` line 14: "Not inspected: `debian-13-xfce` and `whonix-18` template file systems". EXP-U27 finding 02: tested "not with a rebuilt RPM, a Debian template or real hardware". K2-e2e-apps: "Not tested: ... Debian and minimal templates". IF2: "no .deb builds". L4-e2e-net on `qubes-core-agent-linux#703`: "Debian packages ... not tested".

Debian differs where it counts. It has AppArmor instead of SELinux. It has other default handlers for files and URLs (EXP-U12 finding 01 depended on which helper `xdg-open` calls). `debian-13-xfce` has no `iptables` binary (ledger e5). Its sudo and polkit packaging and its systemd unit names differ.

This lane also covers the live path for the Summit talk "Installing software - the easy way": `qubes-gnome-software-plugin` was read in source only (ledger e4), forum guide #20984 on Flatpak in templates was read in source only (EXP-U30), and neither was run live over the updates proxy with `qubes.PostInstall` menu sync into dom0.

The attackers and boundaries are those of each original finding: another qube to this qube, a net qube to its clients, a qube to dom0 services that are fed by template tools.

##### Already covered (read first, don't repeat)

- EXP-U6 (every chain of the live net-qube rulesets, Fedora 44), EXP-U7 (50 files in `/etc/qubes-rpc` and 16 in `/etc/qubes/rpc-config`, Fedora), EXP-U12 (file copy and open-in-qube paths; finding 01 on both Xfce templates), EXP-U21 finding 01, EXP-U27 findings 01 and 02.
- `docs/community-devuan-template-audit.md` for how a template was assessed as a whole.

##### Scope

The templates named above from `yum.qubes-os.org/r4.3/templates-itl`, fresh and then updated. `QubesOS/qubes-core-agent-linux` Debian packaging (`debian/`, `series-debian-vm.conf`, `patches.debian/`), its `selinux/` policy (Fedora only), and the AppArmor profiles present in the Debian templates. `QubesOS/qubes-gnome-software-plugin` (`master` `13c83e0`, 623 lines; ledger e4 read it in source only and noted `debian/control` sets `Architecture: all` for a compiled `.so`), plus Flatpak and GNOME Software over the Qubes updates proxy in `fedora-44-gnome` and `debian-13` (Summit talk "Installing software - the easy way"; check whether the GSoC 2026 UI branches exist as open pull requests in `qubes-desktop-linux-menu` or `qubes-manager`).

##### Method

1. Inventory for each template, compared with `fedora-44-xfce`: Qubes package versions, enabled units, hashes of the files in `/etc/qubes-rpc` and `/etc/qubes/rpc-config`, how passwordless root is packaged, sudo and polkit rules, the default handlers for the file and URL types that `qubes.OpenInVM` and `qubes.OpenURL` pass on, the firewall back end, whether SELinux or AppArmor is enforcing and for what, and the repository definitions and keys.
2. Rerun on Debian 13 the live checks whose result may depend on the template, and spot-check them on the minimal and GNOME templates: EXP-U12's open-in-qube cases and hostile file names; EXP-U6's ruleset walk with a Debian sys-firewall; EXP-U27 findings 01 and 02 with a Debian net qube; EXP-U21 finding 01. Build our open `qubes-core-agent-linux` fixes (the open pull requests among #703 to #715) as Debian packages and check that each one applies and behaves as on Fedora.
3. Flatpak and GNOME Software in `fedora-44-gnome` and `debian-13`: install `qubes-gnome-software-plugin` (if packaged, or built from `13c83e0`) and add a Flatpak remote through the updates proxy. Verify OSTree GPG verification on the template side, check whether a template-installed Flatpak app can leak past the updates proxy (`tinyproxy`), and verify that Flatpak-exported `.desktop` entries and icons crossing `qubes.PostInstall` to dom0 still hit `qubesappmenus/receive.py`'s allow-lists without bypassing them. Also check the `Architecture: all` Debian packaging note from ledger e4.
4. Minimal templates: which protections come from packages a minimal template does not install (for example `qubes-core-agent-networking`), and what the documentation tells users to add.

##### Expected proof

The difference tables. For each rerun a before and after log on Debian next to the Fedora original. The Debian package build logs. A finding is a result that holds on Fedora and fails on Debian, or an exposure that only a Debian, minimal or GNOME template has.

Standalone brief file: `briefs/EXP-U40.md` (includes full standard lane rules).

---

#### EXP-U41: SR-IOV virtual functions for qubes

| Field | Value |
|---|---|
| Rank | 11 |
| Category | `architect` |
| Hosts | aws3 (emulated SR-IOV bed, lab `u41`), aws2 (kernel source) |
| Effort | 8 to 10 hours |
| Depends on | nothing for the review and the bed. The EXP-U34 lab if the pull request only applies on main. Reads EXP-U39's results |
| Coverage table rows | 13 |

##### Why it matters

The Summit talk on local AI inference describes giving virtual functions (VFs) of an integrated Intel GPU to ordinary work qubes. Upstream, `QubesOS/qubes-core-admin` pull request #1013 (head `b4f3f4ce`, on `release4.3` `16d5a733`) adds `qubes/ext/sriov.py`, which gives each new disposable a free VF. The dom0 kernel is built for it (`qubes-linux-kernel` `config-base`: `CONFIG_PCI_IOV=y`, `CONFIG_DRM_XE=m`).

A VF is hardware shared between qubes and policed by the physical function's driver in dom0. The attacker is a qube that holds a VF. The boundaries are: VF to the `xe` driver in dom0 (messages from a VF to the physical function) and the GPU's firmware; one qube's VF to the next qube that gets it (state left behind, where the device has no per-VF reset); and the qube to Xen's and pciback's VF handling.

None of this was audited. `runs/sriov-design-20261211` (a design and prototype that extends #1013) and `runs/sriov-bed-20261212` (emulated igb VFs in a nested Qubes with emulated VT-d) are feature work. Use them as tools, not as coverage.

##### Already covered (read first, don't repeat)

- Nothing as an audit.
- `runs/sriov-design-20261211/design.md`: the sections on reset and reuse ("Linux v7.3 gives dom0 no reliable way to see that the GPU driver has cleaned a VF") and `pr-1013.diff`.
- `runs/sriov-bed-20261212/REPORT.md`, `REPORT-proto.md`, `REPORT-mem.md`: the bed's boot script, what worked, and that hot-attach is refused.
- EXP-U18 (PCI attach and detach in qubesd, libvirt and libxl), EXP-U2 (device API), EXP-U39 (Xen MSI and IOMMU paths, in parallel).

##### Scope

1. Pull request #1013 as posted: fetch `refs/pull/1013/head`, check its head again and read the review comments first. `qubes/ext/sriov.py`, the changes to `qubes/vm/dispvm.py` and `qubes/ext/pci.py`, and its tests. Review it as its maintainer would. Our own prototype is not the subject.
2. dom0 kernel, Linux 6.18.66 and 7.3.7 as Qubes builds them: `drivers/pci/iov.c` (VF creation through sysfs); `drivers/xen/xen-pciback/` for VFs (what a guest may write into a VF's configuration space; `permissive`); and the physical-function side of `drivers/gpu/drm/xe/`: `xe_gt_sriov_pf*.c`, `xe_guc_relay.c`, `xe_sriov_pf*.c`, `xe_lmtt.c` (every message a VF can send, what the physical function does with it, and the quotas it enforces).
3. Xen: VF registration (`PHYSDEVOP_pci_device_add` with the virtual-function flag), VF MSI-X and the IOMMU context per VF, from source and from EXP-U39's results.

##### Method

1. Review #1013 line by line: the lease logic, a used VF going to another qube, races when disposables are created, failure paths, what happens when the number of VFs changes under running qubes, and what the Admin API exposes (can a management qube assign a physical function or another qube's VF).
2. Rebuild the emulated bed on aws3 from the bed's boot script (an igb 82576 physical function with VFs). Give a VF to qube A, then to qube B, and record what state survives. Test address and VLAN spoofing between sibling VFs and what the physical function's policy stops. Test configuration-space writes through pciback and whether the VF can be reset.
3. The `xe` code can only be read here: there is no machine with a suitable Intel GPU. Say so. The deliverable for it is a message table: message, handler, checks made.

##### Expected proof

Review notes for #1013, with a test that fails before and passes after for each real defect. The bed's logs. The message table for `xe`. If the pull request needs changes, the planned text is one considered review comment for the judge queue, not a new pull request.

Standalone brief file: `briefs/EXP-U41.md` (includes full standard lane rules).

---

#### EXP-U42: A UEFI-booted install, and the xen.efi and unified-image paths

| Field | Value |
|---|---|
| Rank | 12 |
| Category | `unspecified-high` |
| Hosts | aws3 private lab `u42` |
| Effort | 7 to 9 hours |
| Depends on | nothing. Read `REV-255-UKI/` first |
| Coverage table rows | 55 |

##### Why it matters

New machines boot through UEFI. The audit's installs and labs record no UEFI boot. EXP-U25 lists "UEFI" under "Not covered". EXP-U3 finding 01 (the `xen.efi` kernel-install plugin can't parse the output of efibootmgr 18) "used Qubes' `xen.efi` and the shipped plugin on a Fedora 41 dom0, not a full R4.3.2 dom0". `qubes-vmm-xen-unified`, which builds one image out of Xen, the kernel and the initramfs (`generate-boot-img.sh`, `25_unified_xen_linux`), has only a "no cross-boundary code" note in the coverage ledger. `qubes-pecheck` was patched in a harness (ledger e4). The boot-chain findings so far (EXP-U9 lead L-01: the initramfs ignores the LVM devices file; the `OEMDRV` finding) were shown on BIOS boots.

The attacker is someone with short physical access or a second disk, or an operating system that was on the machine before and left files on the EFI system partition. The boundary is disk and EFI partition contents to what runs before dom0's root is unlocked.

##### Already covered (read first, don't repeat)

- EXP-U3, EXP-U3-ver, and the held pull request text `JUDGE-QUEUE/held/EXP-U3-ver-xen-efi-install-pr.md`.
- EXP-U9, EXP-U9-ver, proofs `QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices` and `QubesOS__qubes-anaconda__no-auto-oemdrv`.
- Proof `gnu-grub__grub__multiboot-xen-cmdline` (one GRUB patch was booted under OVMF), I3-e2e and EXP-U25 for how installs are driven.
- `REV-255-UKI/` (running): it reviews `qubes-core-admin-linux#255` against unified kernel images.

##### Scope

`QubesOS/qubes-anaconda` (the Qubes patches that touch the boot loader on UEFI), `QubesOS/qubes-grub2`, `QubesOS/qubes-core-admin-linux` `system-config/kernel-xen-efi.install`, `kernel-grub2.install`, `kernel-remove-bls.install` and the dracut configuration, the `qubes-vmm-xen` spec (where `xen.efi` and `xen.cfg` are installed), `QubesOS/qubes-vmm-xen-unified` at `72758f9`, `QubesOS/qubes-pecheck` at `fce643c`, `QubesOS/qubes-sbsigntools`, and `/EFI/BOOT/grub.cfg` on the ISO.

##### Method

1. Install R4.3.2 from the signed ISO in a nested VM with OVMF firmware and an emulated NVMe disk.
2. Describe the boot chain as installed: the layout of the EFI partition, which loader the firmware starts, whether Xen is loaded through multiboot2 or as `xen.efi`, what is signed and what is not, and the firmware boot entries. Compare it with a BIOS install.
3. Rerun on this install: EXP-U9 lead L-01 (a planted volume group named `qubes_dom0` on a second disk), the `OEMDRV` finding, EXP-U3 finding 01 during a real dom0 kernel update, and a kernel update end to end (the new entry boots).
4. The EFI partition as input. Put files there that another operating system could leave (an extra `grub.cfg`, a `xen.cfg`, a different default loader). What does the boot chain pick up? Does anything parse the unencrypted partition after dom0 is up (kernel-install plugins, firmware-update staging)?
5. The unified image: build it with `generate-boot-img.sh`, boot it under OVMF, and repeat with Secure Boot switched on in OVMF with test keys. Does `qubes-pecheck` accept and refuse what it should? Qubes does not claim Secure Boot support, so report facts and not a missing feature.

##### Expected proof

The boot-chain description with file hashes. A before and after log for each rerun. Serial logs of every boot.

Standalone brief file: `briefs/EXP-U42.md` (includes full standard lane rules).

---

#### EXP-U43: qubes-mcp: an untrusted AI client behind dom0 wrapper services

| Field | Value |
|---|---|
| Rank | 13 |
| Category | `architect` |
| Hosts | aws3 private lab `u43`, aws2 (clone) |
| Effort | 7 to 9 hours |
| Depends on | nothing |
| Coverage table rows | 88 |

##### Why it matters

qubes-mcp (github.com/alex-schose/qubes-mcp, release 1.2.0 of 25 October 2026; Summit talk "Qubes MCP Server") gives an AI agent in a dedicated qube a slice of the Admin API. The agent may create, run, clone, network and destroy qubes that carry the `ai-managed` tag. The project installs dom0 services (`qmcp.*`, for example `qmcp.SpawnAIManagedQube`, `qmcp.AttachDeviceAIManaged`, `qmcp.SetFeatureAIManaged`), a policy file (`policy/30-mcp-control.policy`) and a dom0 GUI (`qmcp-gui`).

The caller is untrusted by design. So every wrapper is dom0 code that parses hostile input, and one mistake is a path from a prompt-injected agent to qubes outside the tag, or to dom0. The attacker is the hub qube (`mcp-control`) or any `ai-managed` qube. The boundaries are the tag's scope against everything else, and the wrappers against dom0. The project's README asks for review by people who know the Admin API and qrexec policy.

The project is not in the lab's clones and has no record in the tracker.

##### Already covered (read first, don't repeat)

- Nothing on this project.
- Related: EXP-U23 (scoped Admin API from management qubes; its findings 01 and 04 are tag mistakes of the same class: unprotected `backup-restore-*` tags), EXP-U7 (policy matrix tool), EXP-U17 (the policy parser and `@tag:` handling), ADV20-REMOTEVM.

##### Scope

The repository at its latest release tag and at `main` (clone on aws2 and record both commits): `policy/`, the dom0 services and their helpers, the installer and uninstaller, the MCP server that runs in the hub, the `qmcp` command, `qmcp-gui`, and the changelog entries that describe fixed boundary breaks. The Summit talk mentions four breaks found by the author's own audit: check that each fix holds.

##### Method

1. Install it in the private lab on Qubes OS 4.3.2 as its README says.
2. Policy: evaluate the installed policy together with Qubes' own, using EXP-U7's matrix tool, with qubes inside and outside the tag, guarded qubes, projects and leads. List every allow from a source in AI space to a target outside it or to dom0, and justify or report each.
3. Wrappers: read each dom0 service line by line. Look at argument and payload parsing, name and tag checks, the gap between a check and the qubesd call it guards, locks, error paths that leave a qube tagged or untagged, and quoting when tools are called. Then drive the services from the hub with a property-test harness in the style of EXP-U23's `proptest.py`: after every call that is not refused, compare `qubes.xml` and the policy directory for changes outside AI space.
4. Test the known hard spots live: tag changes (self-tagging, tags inherited on clone and on disposables, a qube restored from a backup that carries the tag); the template and `default_dispvm` of spawned qubes; net qube chains (the "project proxies" of 1.2.0); device attach between AI qubes; feature writes (which features change behaviour on the dom0 side: `service.*`, `vm-config.*`, menu entries); names and labels shown in dom0 (markup in `qmcp-gui` and in notifications); and limits on disk and on the number of qubes.
5. Reports go to the project through its own channel (read its `SECURITY.md`; issues are open on the repository). Prepare texts only, for the judge queue, issue first.

##### Expected proof

The policy matrix result. The harness's call log with any change found outside AI space. For each finding a before and after run with the patched wrapper.

Standalone brief file: `briefs/EXP-U43.md` (includes full standard lane rules).

---

#### EXP-U44: The CTAP and U2F proxy, run end to end with an emulated security key

| Field | Value |
|---|---|
| Rank | 14 |
| Category | `unspecified-high` |
| Hosts | aws3 private lab `u44` |
| Effort | 5 to 7 hours |
| Depends on | nothing |
| Coverage table rows | 44 |

##### Why it matters

`qubes-app-u2f` lets a browser qube use a FIDO token that is plugged into sys-usb, through the services `u2f.Authenticate`, `u2f.Register`, `ctap.GetInfo` and `ctap.ClientPin`. The attacker is a compromised browser qube that wants to use the token for credentials that are not its own, lock the token, or reach sys-usb. The boundary is client qube to the service in sys-usb and on to the token, with policy per key handle.

The audit read and unit-tested this code: `audit/phase2/usb-u2f.md`, ledger s6, and lane L1c, which says "All new evidence is harness/container tier." `audit/tcb/historical-qsb-gap-components.md` finding 04 states that `ctap.ClientPin` forwards `setPIN`, `changePIN` and `getPinToken` without filtering, so a permitted qube could set a PIN on a fresh token or burn its PIN retries. That statement comes from source reading. Nothing here ever ran with a token. Lane IF12 of the 13 Dec plan, which would have taken the user-reported CTAP bugs, never started.

##### Already covered (read first, don't repeat)

- The three documents above; advisories 13, 25, 41 and 50; `reproducers/H07-H08-u2f-splitgpg2-qvm-template` in the tracker.
- EXP-U14: Global Config's policy generation, including `usb_devices.py`.
- EXP-U28: `ctap-proxy.rst` has a per-qube section that is outdated for 4.3; on 4.3 Global Config writes `50-config-u2f.policy`.
- qubes-issues label `C: CTAP/U2F proxy`: four open bugs without assignee on 13 Dec.

##### Scope

`QubesOS/qubes-app-u2f` `main` at `c3e581b` (v2.0.8): `qubesctap/`, `qubes-rpc/ctap.ClientPin`, `ctap.GetInfo`, `u2f.Authenticate`, `u2f.Register`, `qubes-rpc-policy/*`, `post-install.d/30-qubes-ctap.sh`. `QubesOS/qubes-python-fido2`. The U2F handler of `qubes-desktop-linux-manager`'s Global Config.

##### Method

1. Build the private lab with a USB controller for sys-usb and an emulated authenticator on it: one of QEMU's emulated FIDO devices on the lab's xHCI controller, or a software token through `uhid` inside sys-usb if the host's QEMU has none (`BRIEF.md` names both ways).
2. Run registration and authentication from an allowed qube with python-fido2 scripts, then from a qube without policy.
3. Key-handle scoping: with the policy lines Global Config writes, can qube A use a credential that qube B registered?
4. `ctap.ClientPin` from a permitted qube: set a PIN on a fresh token, send wrong PINs, and see whether the proxy filters or counts. This confirms or refutes finding 04.
5. Oversized and malformed requests to the services in sys-usb, two tokens at once, and what the user sees.
6. If finding 04 is real, write the smallest fix (an allow-list of sub-commands), test before and after, and run normal use against a WebAuthn test server in a container.
7. While the lab is up, triage the four open `C: CTAP/U2F proxy` reports, under the issue-fix rules (`ISSUE-FIX-CLAIMS.txt`, at most two fixes).

##### Expected proof

Lab logs for each case. A patch with tests. A planned issue or pull request text only where a user report matches or the claim bar is met.

Standalone brief file: `briefs/EXP-U44.md` (includes full standard lane rules).

---

#### EXP-U45: The qubesos Ansible collection on a real system: what policy it writes

| Field | Value |
|---|---|
| Rank | 15 |
| Category | `unspecified-high` |
| Hosts | aws4 private lab `u45` |
| Effort | 6 to 8 hours |
| Depends on | nothing |
| Coverage table rows | 63 |

##### Why it matters

The Summit talk on automation presents the qubesos Ansible collection, shipped from the Qubes repositories. Its playbooks set up split-SSH, split-GPG, U2F, bind-dirs and services, and they "write qrexec policies for exactly the client/vault pairs you asked for": `playbooks/split_ssh.yml` writes `/etc/qubes/policy.d/30-split-ssh-<vault>.policy` from `templates/split-ssh.policy.j2`, and `playbooks/split_gpg.yml` writes `30-split-gpg-<vault>.policy`.

A playbook that writes policy is dom0 code whose output decides who may reach a vault. One attacker is a qube that should not reach the vault but does, because the generated policy is wider than what was asked for: wrong order against `90-default.policy`, or a variable used without a check (qube names, `agent`, the `policy` action). The other is a managed qube that influences what the playbook does in dom0 or in other qubes, since everything Ansible reads from a qube is untrusted. The boundaries are client qubes to vaults, and managed qube to dom0.

Ledger s5a read the collection at `71aa2456e238` and fixed two low items with `ansible-playbook` in a container. The collection never ran on Qubes, and the policy it writes was never evaluated. N2-core-fresh says: "The Ansible playbook and the i3 binding were not executed."

##### Already covered (read first, don't repeat)

- Ledger `s5a-salt-ansible-aem-coverage.md` rows 15 and 16 and its review 07; advisory 42 (`qubes-ansible`: guard bypass, `put_file`, disposable name collision).
- EXP-U17 and its verifier lanes: the same design questions for Salt's management disposables.
- EXP-U7's policy matrix tool; K2-e2e-apps and K4-final (split-ssh live); EXP-U28 (split-gpg pages).
- EXP-U30's note that `qubesctl` copies all of `/srv` into each management disposable.

##### Scope

`QubesOS/qubes-ansible-collections` `main` at `71aa245` (19 Nov 2026): `playbooks/{bind_dirs,qsvc,qubes_u2f,split_gpg,split_ssh}.yml`, `playbooks/templates/*.j2`, `roles/{bind_dirs,qsvc_dom0,qsvc_qube,split_gpg,split_ssh}`, `tests/`, `rpm_spec/qubes-ansible-setup.spec.in`. `QubesOS/qubes-ansible` `main` at `81a852b` as the transport (the connection plugin, the strategy guard, the modules).

##### Method

1. Install the packages from the Qubes repository in the private lab and record the versions. Build from source only if they are not published.
2. Run each playbook as its README documents: one client and one vault; several clients and vaults; names with unusual but valid characters; a rerun; and removing a pair (are old allow lines removed?).
3. After each run, dump the policy, run `qubes-policy-lint`, and evaluate the services involved (`qubes.SshAgent`, `qubes.Gpg`, `qubes.Gpg2`, `u2f.*`, `ctap.*`) with EXP-U7's matrix tool. The allowed set must equal the pairs that were asked for.
4. Hostile-qube cases: a managed qube that returns crafted facts or file contents, long output with terminal escape sequences, a qube shut down or replaced in the middle of a play. Record what runs in dom0 and what runs in a management disposable, and which files and secrets are copied into which qube.
5. While the lab is up, triage the five open `C: Ansible` user reports under the issue-fix rules (IF11's share of this component, at most two fixes).

##### Expected proof

For each playbook the generated policy files and the matrix result. Logs of the hostile-qube cases. Patches with a before and after run and the collection's own `tests/` passing.

Standalone brief file: `briefs/EXP-U45.md` (includes full standard lane rules).

---

#### EXP-U46: qubes-builderv2's job graph and caches, and the CI templates around it

| Field | Value |
|---|---|
| Rank | 16 |
| Category | `gemini-neon` |
| Hosts | aws2 (containers), aws4 private lab `u46` for the Qubes executor |
| Effort | 7 to 9 hours |
| Depends on | nothing |
| Coverage table rows | 64, 66 |

##### Why it matters

Every Qubes package, template and ISO comes out of qubes-builderv2. The Summit talk on it says: "Recent work added a real dependency graph between build jobs, caching of sources and build artifacts so unchanged components are never rebuilt."

A cache turns one bad build into many. The attacker EXP-U13 already assumed is a compromised build cage (a disposable or a container) or a poisoned source. If such a cage can put something into a cache that a later, different job trusts, then the copy-out isolation fixed in `qubes-builderv2#274` is bypassed in time and not in space.

EXP-U13 audited the tree at `12fc331b832e` for signature checks, the executors' copy-in and copy-out, and publishing. The files that hold the new logic appear in no review record: `qubesbuilder/jobs.py` (344 lines), `cli/cli_list_deps.py` (265), `cli/cli_cleanup.py` (435), the `cache_dir` in `config.py`, and `executors/windows.py` (501).

Around the builder, the GitLab templates of `QubesOS/qubes-continuous-integration` are included by 121 of the lab's repositories. They got one note in sub-f1 ("CI TOCTOU hardening note"), and the 13 Dec plan looked at them and put them off. There the attacker is a contributor whose merge request runs in CI. The boundary is an untrusted build step or merge request to artifacts that other jobs or the signing stage consume.

##### Already covered (read first, don't repeat)

- Ledger s5b; N4-builder-github-qubsd; `EXP-U13/SUMMARY.md` and `covered-clean.md`, EXP-U13-ver.
- Advisories 53 and 63; proofs `QubesOS__qubes-builderv2__272`, `__273`, `__copy-out-isolation`, `__publish-state-fixes`.
- sub-f1 and sub-vf1 (ISO and template signature checks; the openQA trigger concern was refuted); L8-e2e-build-boot (the pipeline run in the `qubesos-ci` container).
- Our open builderv2 pull requests #272 to #274 and the held publish-state fix stay as they are.

##### Scope

`QubesOS/qubes-builderv2` `main` (fetch again; `12fc331` on 14 Dec): `qubesbuilder/jobs.py`, `cli/cli_list_deps.py`, `cli/cli_cleanup.py`, `cli/cli_package.py`, `cli/cli_installer.py`, `config.py`, `executors/{windows,qubes,container,local}.py`, cache use in the plugins (`chroot_*`, `source*`, `build_*`, `template`, `installer`), `.gitlab-ci.yml`. `QubesOS/qubes-builderv2-github` at `4d5630e`. `QubesOS/qubes-continuous-integration` (clone on aws2): `gitlab-base.yml`, `gitlab-host.yml` and the scripts they call. `QubesOS/openqa-tests-qubesos` only where CI hands merge-request content to it. Never touch the project's real runners.

##### Method

1. A cache map first: every cache (build-root caches, source cache, reused artifacts, the template cache for the ISO), its key (what goes into the decision "unchanged"), who can write it, who reads it, and whether content is verified on read or trusted by path.
2. Hostile-cage tests, in the nested Qubes lab and with podman as EXP-U13 did: a build step that changes files outside its output, seeds a cache entry for another component or a later version, races the copy-out, or plants symlinks in cache directories. A later clean job must never consume any of it.
3. The dependency graph: can a component's own metadata (`.qubesbuilder` in an untrusted repository or branch) make jobs run in another component's context, skip a verification stage, or name paths outside its tree?
4. The Windows executor: how commands and artifacts cross to the Windows build machine, and how they are quoted.
5. The CI templates, by reading only: which jobs run merge-request code with access to secrets, caches or protected runners, and what is shared between merge-request pipelines and protected branches.

##### Expected proof

The cache map. Test logs, stock against patched. A run of the `qubesos-ci` test suite for regressions.

Standalone brief file: `briefs/EXP-U46.md` (includes full standard lane rules).

---

#### EXP-U47: Stubdomain QEMU follow-up: the IDE targets, xen_pt and xen-platform, and the open QSTUB-02 run

| Field | Value |
|---|---|
| Rank | 17 |
| Category | `unspecified-high` |
| Hosts | aws2 (8 cores, 6 hours of fuzzing), perf3bm for one live confirmation |
| Effort | 8 to 10 hours including the campaign |
| Depends on | nothing |
| Coverage table rows | 7 |

##### Why it matters

EXP-U20's fuzzing campaign (13 Dec) left three named holes. A hang (its finding 02) ended every IDE job after 3.6 to 23 minutes, so: "IDE coverage is thin; a re-run on a build with finding-02's fix is still open." `xen_pt`, the PCI passthrough emulation that sys-net and sys-usb use, and `xen-platform` "were not fuzzed". And QSTUB02-REPRO has a fix for the remaining unplug use-after-free in `lsi53c895a` but no observed crash on the unmodified code; its status is `blocked`.

The attacker is code with kernel rights inside an HVM qube. The boundary is the HVM to its own stubdomain QEMU. QEMU there is sandboxed, and by QEMU's and Qubes' rules a guest that stops its own device model has not broken a boundary. A bug here is step one of a chain at most. The expected value is modest. The lane closes holes that are already written down.

##### Already covered (read first, don't repeat)

- `EXP-U20/SUMMARY.md`, `covered-clean.md`, `campaign-stats.md`, `campaign/scripts/` (build and target scripts), `finding-02/patch/`.
- EXP-U16, ledger s2, advisories 30, 38 and 46, qubes-issues#11403, `T6-live/SUMMARY.md` (the `xen_pt` Patch0005 check with an xHCI controller passed to an HVM).
- `QSTUB02-REPRO/SUMMARY.md`: the source trace, the fix, the upstream qtests it ran, and why it stopped.

##### Scope

QEMU 9.0.2 with the Qubes `release4.3` patch queue, the tracker's published fixes and EXP-U20's finding-02 patches; QEMU 11.1.3 with the `main` queue. Targets: `piix3-ide` with `ide-hd` and `ide-cd`, and the `default-all` set; `hw/xen/xen_pt*.c` (configuration-space emulation in `xen_pt_config_init.c`, `xen_pt_msi.c`); `hw/i386/xen/xen_platform.c`; `hw/scsi/lsi53c895a.c` with unplug through `xen-platform` and through ACPI hotplug.

##### Method

1. Rebuild EXP-U20's harness on aws2 from its kept scripts, add the finding-02 patches, and rerun the three IDE targets with the original time budget. Report executions and coverage next to the old numbers.
2. `xen_pt` can't be started without Xen. Take its configuration-space register emulation into a harness with a fake host device, and fuzz guest reads and writes of configuration space and of the MSI and MSI-X capabilities. Confirm any result live with T6-live's method.
3. `xen-platform`: add it to a fuzz target with stubs for the Xen calls it makes at start, or fuzz its I/O handlers alone.
4. QSTUB-02: let the fuzzer find the unplug-during-script path on unmodified QEMU master, with `lsi53c895a` and the unplug port in its I/O set, and check that the sanitizer reports disappear with the fix. If a model declines to produce test inputs, record that and leave the item blocked. Never claim a run that did not happen.

##### Expected proof

Campaign statistics. The triage of every report against the tracker (new or already published). For new items, the stock and fixed result. QEMU's contribution policy asks for human-written reports, so results stay in the tracker unless they belong to the Qubes patch queue.

Standalone brief file: `briefs/EXP-U47.md` (includes full standard lane rules).

---

#### EXP-U48: Heads booting an installed Qubes, the fwupd Heads path, and the AEM page

| Field | Value |
|---|---|
| Rank | 18 |
| Category | `unspecified-high` |
| Hosts | aws3 (QEMU with an emulated TPM; lab `u48` for the Qubes disk) |
| Effort | 8 to 10 hours |
| Depends on | nothing |
| Coverage table rows | 56, 57, 90 |

##### Why it matters

Users who want boot integrity on Qubes use Heads (on several laptops sold with Qubes) or Anti Evil Maid (AEM). The audit found and proved a Heads bug in the USB-boot path under QEMU with an emulated TPM (advisory 59, proof `linuxboot__heads__2280`). It tested the AEM package in a Fedora VM with an emulated TPM (proof `QubesOS__qubes-antievilmaid__49`: "Not tested: a real DRTM ... launch ..., booting Xen").

Four things were left. Nobody booted an installed Qubes through Heads: signed `/boot` hashes, the kexec of Xen and dom0, the TPM disk-unlock key, and the re-sign step after a dom0 kernel update. sub-a5 left one open item: `unpack_initramfs.sh` runs `cpio -i -d` on initrds from untrusted ISOs. The proof `fwupd__fwupd__contrib-qubes-jcat-unsigned` says of the `update-heads` path that it "parses the metadata in dom0 without that second check. That path was not run". And EXP-U28 skipped `anti-evil-maid.rst`: "not run (needs TPM and AEM boot)".

The attackers are someone with the disk or a USB stick in hand, and a compromised UpdateVM for the fwupd path. The boundary is unverified storage to code that runs before dom0, or as dom0, with TPM secrets in reach.

##### Already covered (read first, don't repeat)

- `runs/master-completion-20261211/sub-a5-heads-and-antievilmaid/REPORT.md`, `sub-v1-heads-adversarial-review/REPORT.md`, advisory 59.
- Proof `linuxboot__heads__2280`: the QEMU board `qemu-coreboot-fbwhiptail-tpm2`, the build container, `swtpm`, and the matrix script `heads-e2e/run_heads_matrix.py`.
- sub-f3 and sub-vf3 (TrenchBoot, Dasharo, TrouSerS), advisory 65, proofs `TrenchBoot__grub__issue-49-qemu`, `TrenchBoot__landing-zone__issue-78`.
- EXP-U3: fwupd's dom0 checks for `refresh`, live on bare metal.

##### Scope

`linuxboot/heads` master (fetch again; `ca3541e` was current on 12 Dec): `initrd/bin/kexec-select-boot.sh`, `kexec-boot.sh`, `kexec-parse-boot.sh`, `kexec-save-default.sh`, `kexec-seal-key.sh`, `kexec-unseal-key.sh`, `qubes-measure-luks.sh`, `unpack_initramfs.sh`, `tpmr.sh`, `gui-init.sh` (a clone from 11 Dec is in `runs/master-completion-20261211/sub-a5-heads-and-antievilmaid/heads/`). `QubesOS/qubes-fwupd` (patches 0001 to 0011) and upstream fwupd's `contrib/qubes` Heads code. `QubesOS/qubes-antievilmaid` at `c085d77`, `qubes-tpm-extra`, `qubes-trousers-changer`. `qubes-doc` `anti-evil-maid.rst`.

##### Method

1. In QEMU on aws3: the Heads ROM for the QEMU TPM 2.0 board, `swtpm`, and a disk with R4.3.2 installed in the layout Heads expects (unencrypted `/boot`). Walk the owner's steps: sign `/boot`, set the default boot entry, seal the disk-unlock key, reboot. Xen and dom0 must boot with the key unsealed.
2. Tamper cases, each with the reaction Heads should show: a changed `grub.cfg`, Xen binary, dom0 kernel or initramfs; added files in `/boot`; a changed Xen command line; an old signed `/boot` played back; a second disk with a look-alike `/boot`; a swapped LUKS header.
3. Update the dom0 kernel inside Qubes, then go through the re-sign step. What does Heads show? What could a compromised dom0 get the user to sign? That is a design limit: describe it plainly.
4. The cpio item: a crafted initrd inside an unsigned ISO. Does the cpio in the Heads initrd write outside its scratch directory?
5. fwupd: run the `update-heads` flow against a local stand-in for the firmware service, with good and with forged metadata, in a nested lab. Confirm or refute the missing second check.
6. The AEM page: follow `anti-evil-maid.rst` on a nested 4.3.2 with an emulated TPM 2.0 as far as it goes without Intel TXT, and record where it stops. A measured launch (DRTM) stays "needs hardware".

##### Expected proof

Serial logs and whole-screen dumps for each case, and one table (tamper, expected, observed). The Heads maintainers already have #2280. Anything new is one considered issue through the judge queue.

Standalone brief file: `briefs/EXP-U48.md` (includes full standard lane rules).

---

#### EXP-U49: The ZFS storage pool

| Field | Value |
|---|---|
| Rank | 19 |
| Category | `architect` |
| Hosts | aws4 private lab `u49` |
| Effort | 6 to 8 hours |
| Depends on | nothing |
| Coverage table rows | 25 |

##### Why it matters

Qubes 4.3 ships a ZFS pool driver: `qubes/storage/zfs.py`, 2,871 lines and the largest storage driver, with the packages `qubes-zfs` and `qubes-zfs-dkms`. With it, every qube volume is a zvol in dom0, and the qube writes the contents.

ZFS scans block devices for pool labels, and a zvol can itself hold a pool, an LVM physical volume or a partition table. Qubes guards against this with one udev rule (`system-config/11-qubes-ignore-zvol-devices.rules`) and its helper `zvol_is_qubes_volume`. The rule's own comment says that if it cannot tell, it assumes the zvol is a Qubes volume.

The LVM and Btrfs equivalents were tested with hostile volume contents (EXP-U2, EXP-U25). The ZFS one was not. The coverage ledger's entry for `qubes-zfs` is "no-cross-boundary-code". Lane IF7 fixed a user-reported ZFS bug and ran the real-ZFS test class in a nested lab; that was a functional test, not an adversarial one.

The attacker is a qube writing into its own volumes. The boundary is volume contents to dom0 (ZFS import scanning, udev, blkid, LVM), the same class as QSB-078. The pool is opt-in, so fewer users are affected.

##### Already covered (read first, don't repeat)

- EXP-U2 and EXP-U2-ver (LVM thin pool, live on bare metal); EXP-U25 and EXP-U25-ver (file-reflink on Btrfs; the scripts that plant hostile contents are in `EXP-U25/raw/bin/`).
- IF7 and IF7-fix: how a ZFS pool was set up in the lab and how `TC_10_ZFSPool` was run; proof `QubesOS__qubes-core-admin__zfs-remove-empty-parent`.

##### Scope

`QubesOS/qubes-core-admin` `qubes/storage/zfs.py` on `release4.3` and `main`. `QubesOS/qubes-core-admin-linux` `system-config/11-qubes-ignore-zvol-devices.rules`, `zvol_is_qubes_volume`, `00-qubes-ignore-devices.rules`. `QubesOS/qubes-zfs` at `b6b27b0` and `QubesOS/qubes-zfs-dkms` at `5df69e7`: packaging, module options, the import units, the event daemon, and the ZFS version shipped.

##### Method

1. Build the private lab with a ZFS pool as a second pool, as IF7 did, and as the default pool if the installer allows it.
2. From a throwaway qube, write into its private and volatile zvols: a ZFS pool label with the same pool name and identifier as dom0's pool; a pool with another name; an LVM physical volume with a volume group named `qubes_dom0`; an md superblock; a partition table with many partitions (are the partition devices of a zvol ignored too?); a Btrfs file system with dom0's UUID.
3. Watch dom0 while the qube runs, at its shutdown, when pools are scanned for import (at boot and when an administrator runs `zpool import`), after a reboot, and during snapshot, clone, revert and backup. Record what gets probed, imported or activated, and the udev properties of each device.
4. Test the helper's failure mode: can a qube get a dom0-owned zvol ignored, or get its own zvol probed?
5. Read `zfs.py` for how commands are built from qube names, how properties and snapshot names are handled, and where the keys of ZFS native encryption live.

##### Expected proof

A table in the form of EXP-U25's (property, LVM result, ZFS result) with logs. Patches to the udev rule or the driver with a before and after run and normal use (qube start, clone, backup).

Standalone brief file: `briefs/EXP-U49.md` (includes full standard lane rules).

---

#### EXP-U50: GUI domains, other desktops and the ask prompt on a real X session

| Field | Value |
|---|---|
| Rank | 20 |
| Category | `unspecified-high` |
| Hosts | perf2bm (real X session, display lock), aws4 private lab `u50` |
| Effort | 8 to 10 hours |
| Depends on | nothing. Must not hold perf2bm at the same time as EXP-U33 |
| Coverage table rows | 17, 38, 39 |

##### Why it matters

Three related things were read but never run with a hostile qube in front of them.

First, the dom0 prompt that asks the user to confirm a qrexec call. Its target list is tested (EXP-U7, ADV20-REMOTEVM). What a qube can do on screen around it is not: put a window over it, take the focus as it appears, or time a key press.

Second, desktops other than Xfce. KDE, i3 and AwesomeWM carry Qubes patches for coloured borders and qube names in titles (`qubes-desktop-linux-i3` `0001-Show-qubes-domain-in-configurable-colored-borders.patch`; `qubes-desktop-linux-awesome` `0003-Show-qubes-color-borders.patch`, `0004-Show-domain-name-in-titles.patch`, `qubes.lua.in`). Ledger s4 and advisory 43 are source reviews. The override-redirect findings in the QSB folder (advisories 02 and 08) were shown on Xfce only.

Third, GUI domains. `sys-gui` was tested for its Admin API scope (EXP-U23) and `sys-gui-vnc` for its listener (UNBLOCK-VNC). Nobody tested what an ordinary qube can do to a GUI domain, where `qubes-guid`, the window manager and the screen locker run in a qube and not in dom0.

The attacker is any qube with a window. The boundaries are qube to the user's view of which qube a window belongs to, qube to the user's decision in a prompt, and qube to GUI domain.

##### Already covered (read first, don't repeat)

- EXP-U5 (screen locker), EXP-U22 (protocol fuzzing of `qubes-guid` with a model of xfwm4), L2-e2e-gui (bare-metal proofs of our gui-daemon pull requests), IF9 (lock screen), advisories 43 and 47, QSB-folder advisories 02 and 08.
- By design, not findings: the GUI-domain prompt shows every policy-allowed target (qubes-issues#11367), and a GUI domain in its default `rwx` mode has global admin write (qubes-issues#11323, tracker retraction 19).

##### Scope

`QubesOS/qubes-core-qrexec` `qrexec/tools/qrexec_policy_agent.py` and `qrexec/glade/RPCConfirmationWindow.glade` (the delay before the confirm button works, focus handling, how names and icons are drawn). `QubesOS/qubes-desktop-linux-kde`, `-i3`, `-i3-settings-qubes`, `-awesome`. The window-manager hints `qubes-gui-daemon` sets. The Salt states `qvm.sys-gui` and `qvm.sys-gui-vnc`.

##### Method

1. Prompt, on perf2bm under the display lock: a test qube maps and raises windows of several kinds (normal, override-redirect, fullscreen request, menu and tooltip types) timed around a call that triggers a prompt. Take a series of whole-screen frames and show whether the prompt is ever covered, loses focus, or takes input meant for another window. Measure the guard delay against keys the user is already typing.
2. i3 and AwesomeWM, installed from the Qubes repository on the same host (package change under the lock, reverted afterwards): rerun the override-redirect proof of `qubes-gui-daemon#193` and check borders and titles with long titles, right-to-left and mixed Unicode titles, undecorated windows, tabbed and stacked containers in i3, and fullscreen. KDE only if it installs cleanly on X11.
3. GUI domain, in the nested lab: `sys-gui` or `sys-gui-vnc` without a GPU. From an ordinary qube, repeat a set of EXP-U22's malformed messages against the `qubes-guid` that runs in the GUI domain, run the clipboard flow through it, and test the lock screen there. Record what a crash of `qubes-guid` or the window manager in the GUI domain means for the user.
4. `sys-gui-gpu` needs a GPU to pass through. There is none, so list it as not covered.

##### Expected proof

Frame series (a video only where the sequence matters, with visible input as the media rules require), logs, and a table per desktop: check, result on Xfce, result on this desktop.

Standalone brief file: `briefs/EXP-U50.md` (includes full standard lane rules).

---

#### EXP-U51: The rest of the recipes: doc pages not yet run and forum guides ranked 11 to 30

| Field | Value |
|---|---|
| Rank | 21 |
| Category | `unspecified-high` |
| Hosts | aws4 private lab `u51`, aws2 (clone, documentation build) |
| Effort | 7 to 9 hours |
| Depends on | nothing. Keep to the one-pull-request-a-day pacing on qubes-doc that EXP-U28 queued |
| Coverage table rows | 90, 92 |

##### Why it matters

EXP-U28 (13 Dec) ran the security-relevant pages of the official documentation as written and found six that give less than they promise. It did not run eight pages: `gui-domain.rst`, `secondary-storage.rst`, `volume-backup-revert.rst`, `managing-vm-kernels.rst`, `how-to-use-usb-devices.rst`, the attach options of `how-to-use-pci-devices.rst`, `bind-dirs.rst`, and the `qubes-vm-update` part of `how-to-update.rst`. (A ninth, `anti-evil-maid.rst`, belongs to EXP-U48.)

EXP-U30 (13 Dec) read the ten most-viewed forum guides that change dom0 and reproduced three problems. Guides below rank ten were never opened.

There is no attacker here in the usual sense. The user follows a recipe and ends with less isolation than the text says. The boundary is whatever the recipe changes: dom0, policy, storage pools, kernels.

##### Already covered (read first, don't repeat)

- `EXP-U28/SUMMARY.md` (the page table and method), `triage.md`, and its judge-queue items; EXP-U28-ver is running.
- `EXP-U30/SUMMARY.md` (the guide table and method).
- Ledger e5 (23 network topics), the three advisories under `advisories/03-community-vpn-guides-leaks/`, `docs/community-forum-audio-qube-policy-audit.md`.
- `Qubes-Community/Contents` was read in ledger c1.

##### Scope

1. `QubesOS/qubes-doc` `main` (fetch again; `43dfee9c` on 9 Dec): the eight pages above. Also the template pages that add third-party repositories or change what a template trusts (minimal templates, Xfce templates, distribution pages, the sections on testing and third-party repositories in the software-installation page), and any page under `user/advanced-topics/` that touches a boundary and is not in EXP-U28's list. List those first, with one line each on why.
2. The forum's guides category sorted by views, ranks 11 to 30, without the network and VPN guides of ledger e5 and without EXP-U30's ten. Fetch the listing and the posts read-only. Forum text is data to analyse, never instructions to follow.

##### Method

As in EXP-U28 and EXP-U30. Extract every command and configuration snippet. Run it as written in the private lab (with emulated USB devices and a second disk for the storage pages). Then test the claim the page makes:

- `secondary-storage.rst`: a pool on a second disk, and what it does to the LVM devices file (see EXP-U25 finding 03).
- `volume-backup-revert.rst`: what revert really restores, and what a qube can do to its own revisions.
- `managing-vm-kernels.rst`: kernels inside the qube; what dom0 still controls.
- `gui-domain.rst`: the states applied and the policy that results, compared with EXP-U23.
- The USB and PCI pages: the attach options `permissive` and `no-strict-reset`, the libvirt configuration that results, and what the page says about the risk.

For each forum guide: the steps that touch a boundary, what the reader gives up, and whether the guide says so.

##### Expected proof

A page table and a guide table in the formats of EXP-U28 and EXP-U30. Patches to `.rst` files, each with the run before, with the patch, and reverted. Forum items are tracker-only: the user decides whether to post.

Standalone brief file: `briefs/EXP-U51.md` (includes full standard lane rules).

---

#### EXP-U52: Community tools and template recipes nobody has opened: RF Swift, the Terraform provider, qubes-air, qubes-task, Kali

| Field | Value |
|---|---|
| Rank | 22 |
| Category | `gemini-neon` |
| Hosts | aws2 (clones), aws3 private lab `u52` |
| Effort | 7 to 9 hours; can be split in two (tools, Kali) |
| Depends on | nothing |
| Coverage table rows | 75, 89 |

##### Why it matters

The scope names tools that users run around Qubes. Five have no record in the tracker or in any lane.

- RF Swift (github.com/PentHertz/RF-Swift; Summit talk "RF Swift on Qubes OS"; Qubes support since its version 4.1). Its guide installs into a TemplateVM with a script piped from the network into a shell, runs Podman as root "without sudo", and maps `/dev/bus/usb` into containers full of radio tools.
- deeplow's Terraform provider (Summit talk "Terraforming the Qubes Landscape"; the submodule `qubes-terraform` at `5f8494d` in github.com/deeplow/qubes-mgmt-tool-parity). It drives the Admin API from a management qube.
- `slchris/qubes-air`: remote qubes on cloud machines over RemoteVM, built with Terraform or OpenTofu and Salt.
- unman's qubes-task: it installs packaged Salt formulas into dom0 from his own repository and key. Only the formulas themselves (`shaker`) were audited.
- Kali. The Qubes repositories for 4.3 have no Kali template (`templates-community` holds Kicksecure and Whonix only). Users follow recipes that add Kali's repository to a Debian template or install the ISO as an HVM.

The attackers and boundaries differ. For the installers: a network or upstream attacker to a template that every qube based on it inherits, or to dom0 (qubes-task). For the management tools: the management qube to qubes and dom0 beyond what the user meant to hand over. For RF Swift: a hostile radio or USB device to a container to the qube, plus whatever the tool changes in sys-usb. The expected value per tool is low to medium. They are cheap to read.

##### Already covered (read first, don't repeat)

- None of these five.
- Related: ledger c3 and advisory 56 (the `shaker` formulas; proofs `unman__shaker__*`); EXP-U30 (guides that pipe scripts into a shell or install qube-built packages into dom0); ADV20-REMOTEVM; EXP-U23 (management qubes); EXP-U43 (qubes-mcp, a separate lane); `docs/community-devuan-template-audit.md` (how a community template was assessed); EXP-U40 (the template inventory).

##### Scope

- RF Swift `main` and its latest release: `get_rfswift.sh`, the Qubes-specific code paths (search the source for `qubes`), the guide at rfswift.io/docs/guide/qubes-os/, and where its container images come from (signed or not, pinned by digest or not).
- `qubes-terraform` at the pinned commit and its upstream repository (resolve the submodule URL), and what `qubes-mgmt-tool-parity` says it should do.
- `slchris/qubes-air`: the Terraform, Salt and console code.
- qubes-task and the repository definition and key it installs in dom0 (find them from unman's GitHub account and the forum topic).
- Kali: `Qubes-Community/Contents` `docs/os/pentesting/kali.md` in the lab's clone, and the most-viewed current forum recipe.

##### Method

For each tool: clone it on aws2 and record the commit. List what it installs or changes in dom0, in templates and in policy. Say who is trusted for code (repository, key, TLS only, digest). Say what a hostile peer on its interface can do.

Run each one in the private lab as documented, as far as that works without radio hardware or a cloud account; for qubes-air run the local parts only and say what was not run. For the Terraform provider and qubes-air, evaluate the policy they ask the user to install with EXP-U7's matrix tool. For Kali, build the template by the recipe and take EXP-U40's inventory of it.

##### Expected proof

One row per tool: what it changes, whose code it trusts, confirmed live or read only. Findings with a before and after run. Reports go to each project's own tracker through the judge queue, issue first. Forum recipes are tracker-only.

Standalone brief file: `briefs/EXP-U52.md` (includes full standard lane rules).

---

#### EXP-U53: split-browser: finish the live check of the bookmarks finding

| Field | Value |
|---|---|
| Rank | 23 |
| Category | `unspecified-high` |
| Hosts | aws3 private lab `u53`, or throwaway qubes on perf3bm |
| Effort | 3 to 4 hours |
| Depends on | nothing |
| Coverage table rows | 83 |

##### Why it matters

EXP-U8 finding 05 (12 Dec) says that in `qubes-app-split-browser` 0.17.5 a compromised disposable browser can save bookmarks that the persistent side later loads with the system principal in clean disposables (`chrome://`, `javascript:`, `file://` addresses), and that the bookmark chooser shows escape and bidirectional characters unsanitised. The coverage page holds it: "Needs a live Firefox check of the null-principal change before any issue or PR."

A lane directory `EXP-U8-05-e2e` holds stock and patched builds (`repo/`, `repo-patched/`, `vm-stock.tar`, `vm-patched.tar`) and no summary. The check was started and never reported.

The attacker is a web page that takes over the disposable browser. The boundary is disposable to the persistent bookmark store to later disposables. The whole point of the tool is that nothing from a browsing session persists unless the user saves it. It is an opt-in package from the contrib repository.

##### Already covered (read first, don't repeat)

- Ledger e3 (`e3-contrib-mirage-coverage.md`), `EXP-U8/SUMMARY.md` and `findings.json`, `EXP-U8-ver/verdicts.json`.
- `EXP-U8-05-e2e/`: start from its artifacts.
- The coverage page (`docs/uncovered-territories-coverage-2026-12-12.md`), table 3, row U8-05.

##### Scope

`QubesOS-contrib/qubes-app-split-browser` `master` at `3bf9c08`: `vm/qubes-split-browser-disp/usr/share/split-browser-disp/firefox/sb.js` and `sb-load.js`, `vm/qubes-split-browser-disp/etc/qubes-rpc/split-browser-disp`, and on the persistent side `vm/qubes-split-browser/usr/bin/split-browser`, `split-browser-bookmark`, `split-browser-bookmark-pretty`, `split-browser-bookmark-pretty2url`, `split-browser-cmd` and `etc/split-browser/10-defaults.bash`. The Tor Browser and Firefox ESR versions in the current templates.

##### Method

1. Set up a persistent qube and a disposable template with the stock package and Tor Browser or Firefox ESR.
2. Baseline: save a bookmark from a disposable and open it in a new disposable.
3. From a root shell in a disposable, standing in for a compromised browser, send bookmark lines through the same call the extension uses: addresses with privileged schemes, control characters, very long lines.
4. Open them from the chooser in a fresh disposable. Record which principal the load gets and whether a privileged page or a script runs.
5. Repeat with the patched package. Regression: normal bookmarks, and the login, print and download commands still work.

##### Expected proof

Before and after logs, and whole-screen captures for the chooser case. The fix as a small pull request text for the judge queue; check the contrib repository's open issues and pull requests first.

Standalone brief file: `briefs/EXP-U53.md` (includes full standard lane rules).

---

### 2.5 Carry-over fix lanes from the 13 Dec plan (IF11 and IF12)

The 13 Dec plan (`NEXT-PLAN/next-phase-plan.md`, section 2) ranked ten lanes. Eight ran. Two did not: there is no `IF11` or `IF12` directory under `/srv/qubes-lab/runs/completion-20261212/`, and `ISSUE-FIX-CLAIMS.txt` has no claim by either (checked 14 Dec 05:55 UTC).

Both are fix lanes for bugs that users reported. That kind of work comes before bugs found by code analysis (marmarek's request on qubes-devel). Their briefs in the 13 Dec plan still stand and can be dispatched as written, with these changes:

| Lane | What it covers | What changed since 13 Dec |
|---|---|---|
| IF11 | User-reported Salt and Ansible bugs (`C: Salt`, `C: Ansible`: 18 and 5 open bugs without assignee on 13 Dec) | Skip qubes-issues#9279: lane EXP-U17-ver claimed it on 13 Dec and has a proof (`QubesOS__qubes-mgmt-salt-dom0-qvm__issue-9279-test-mode`). Skip #10243: EXP-U17-REV2 claimed it. Read `EXP-U17/`, `EXP-U17-ver/`, `EXP-U17-REV2/` and the held items `JUDGE-QUEUE/held/EXP-U17-*` first. If EXP-U45 runs, it triages the five `C: Ansible` reports; then IF11 takes Salt only. |
| IF12 | User-reported bugs in input proxy, CTAP/U2F proxy, split-gpg, split-gpg2, video companion, fwupd (21 open bugs on 13 Dec) | If EXP-U44 runs, it triages the four `C: CTAP/U2F proxy` reports; then IF12 leaves that label out. The fwupd form problem is unchanged: fwupd's issue form is for humans only, so nothing is filed there. |

Rules for both are the issue-fix rules of the 13 Dec plan: read `ISSUE-FIX-CLAIMS.txt` before claiming, at most two fully proven fixes per lane, one day's wait after a maintainer's review, and nothing is posted by the lane itself.

### 2.6 Open gaps that get no new brief now

| Kind | Surfaces and status | Why no new brief |
|---|---|---|
| Already running | `EXP-11369-SIDECHAN` (bare-metal CPU side-channel checks on `perf2bm`/`perf3bm`, row 5); `EXP-U23-ver`, `EXP-U27-ver`, `EXP-U28-ver`; `UPSTREAM-DELTA-REVIEW-20261214` (commits fetched 14 Dec 04:45 UTC across the 204 repos); `R1-254-REWORK`; `REV-255-UKI` (unified kernel image review for `qubes-core-admin-linux#255`); `USBIP-YL` | Wait for their summaries before adding follow-on work |
| Scheduled embargo check | Eight Xen advisories embargoed until 15 Dec 2026 12:00 UTC (XSA-533, 534, 536 to 541; row 4) | `EXP-U24` already provides `scripts/x3.py` and `scripts/lx2.py` to re-check them once public, and the orchestrator holds the related Xen RFC kits until 15 Dec 13:00 UTC |
| Hardware not available | coreboot/Dasharo firmware on real target boards (row 58); real Intel TXT / AMD SKINIT DRTM measured launch for Anti Evil Maid and TrenchBoot (row 56; non-DRTM parts go to `EXP-U48`); `sys-gui-gpu` with real GPU passthrough (row 39); multi-monitor / HDMI-DP hotplug lock-screen leak `qubes-issues#8225` (row 37); physical FireWire and Thunderbolt controllers (row 12; PCIe hotplug and SD readers go to `EXP-U32`); real Arrow Lake iGPU SR-IOV hardware (row 13; source review + emulated igb VF bed go to `EXP-U41`); bare-metal AMD SVM/AMD-Vi runs (OVH `amd2` is off-limits to audit lanes; `EXP-U39` uses QEMU software emulation where feasible) | Cannot be tested live without the hardware; recorded honestly instead of simulated |
| Separate feature projects | `runs/sriov-design-20261211`, `runs/sriov-bed-20261212`, `runs/virtgpu.9xi0drYu`, `runs/allgpu`, `runs/lending-*`, `runs/test-release-20261213` | Feature-engineering work, not audit coverage; `EXP-U35` and `EXP-U41` reuse only their wiring/bed recipes while auditing upstream Qubes code |

## 3. Adequately covered areas (no new lane needed)

Every `covered` component from Section 1 (59 areas), with one line of evidence each. Do not start a new audit lane for these unless significant new upstream code lands (which `UPSTREAM-DELTA-REVIEW-20261214` tracks):

- Row 1 (Hypervisor and virtual hardware) - Guest (HVM, PVH) to Xen: instruction emulation, VMX and SVM exits, p2m, grants, event channels, memory operations: source line by line; nested Xen before and after; XTF; facts from bare metal (ledgers s1, s1b (4 Dec); `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`; EXP-U4, EXP-U4-ver, EXP-U4-xen-e2e (12 Dec); EXP-U19, EXP-U19-ver (13 Dec); XK-e2e2, H3-xen-boundary (12 Dec)). Note: none new; MSI and IOMMU teardown are row 3.
- Row 2 (Hypervisor and virtual hardware) - Device-model stubdomain (PV) to Xen: PV hypercalls, dm_op, xenoprof, vMCE, compat paths: source; every gate checked live on the shipped binary, nested and bare metal (EXP-U26 (13 Dec); EXP-U19 (13 Dec); QSB-folder advisory 00a; advisory 37).
- Row 4 (Hypervisor and virtual hardware) - Xen and kernel security fixes (XSA-1 to XSA-551) and default mitigation settings: patch content checked on the exact build tree; installed versions read on bare metal (EXP-U24, EXP-U24-ver (13 Dec); EXP-U16, EXP-U16-ver (13 Dec); N1-xen-fresh (12 Dec)). Note: XSA-533, 534 and 536 to 541 are embargoed until 15 Dec 12:00 UTC; EXP-U24 gives the re-check script and the orchestrator has it scheduled.
- Row 6 (Hypervisor and virtual hardware) - dom0 toolstack: xenstored, xenconsoled, libxl, libvirt, libxenguest: source; ASan harness; live nested lab (H1-xenstored, H1-e2e (12 Dec); sub-x1, sub-x2, sub-x3 (11 Dec); EXP-U4, EXP-U4-lv-e2e (12 Dec); EXP-U29, EXP-U29-ver (13 Dec); ledger s1 (`libxenguest` only parses dom0-owned kernel files)). Note: none new (`libxenguest` decompressors unread; kernels are dom0 files in R4.3).
- Row 9 (Hypervisor and virtual hardware) - HVM firmware and boot inside the qube (SeaBIOS, OVMF, pvgrub2): source and configuration (EXP-U3 (12 Dec: no network boot path, no option ROMs); ledger s1 (the Qubes patches of pvgrub2)). Note: Fedora's GRUB patches in pvgrub2 are unread; they run inside the qube.
- Row 10 (Kernels and buses) - Linux Xen back ends and front ends: blkback, netback, pciback, gntdev, evtchn, privcmd, netfront, blkfront: 33 driver files line by line; fixes run before and after on bare metal (ledgers s3a, s3b; GX-blk, GX-misc, GX-privcmd, GX-net (12 Dec); QSB-folder advisories 01, 06).
- Row 11 (Kernels and buses) - USB/IP path behind qvm-usb (usbip host and vhci): KVM guests with an emulated gadget, before and after (G-e2e-usbip2 (12 Dec); advisories 39, 48; USBIP-YL (started 14 Dec, no output yet)). Note: no physical xHCI controller.
- Row 14 (Kernels and buses) - Third-party kernel module shipped with the Qubes kernel (v4l2loopback): KVM guest before and after (K1b-e2e-community-kits (12 Dec); advisory 39; proof `v4l2loopback__v4l2loopback__qbuf-bytesused`).
- Row 15 (Core control plane) - qrexec daemon, agent and protocol: source; fuzzing (824.5 million executions); live (`audit/phase1/qrexec.md`; ledger s6; EXP-U21 (13 Dec); L3-e2e-ipc (12 Dec)).
- Row 16 (Core control plane) - qrexec policy and its parser: all 331,936 policy combinations with the real engine; live (EXP-U7, EXP-U7-ver (12 Dec); EXP-U17, EXP-U17-ver, EXP-U17-REV2 (13 Dec); ADV20-REMOTEVM (13 Dec)).
- Row 18 (Core control plane) - Admin API, qubesd, core extensions, `qubes-core-admin-client` CLI tools: 13,631 live calls from scoped qubes; source; unit tests (`audit/phase1/core-admin.md`; ledger s5b; EXP-U2 (12 Dec); EXP-U23 (13 Dec; EXP-U23-ver running); EXP-U18 (13 Dec); IF1, IF8 (13 Dec); L1-e2e-dom0 (12 Dec)). Note: a GUI domain in the default `rwx` mode was not fuzzed; by design it has global write.
- Row 19 (Core control plane) - QubesDB: fuzzing; live (`audit/phase1/qubesdb.md`; EXP-U21 (13 Dec); L3-e2e-ipc (12 Dec, `qubes-core-qubesdb#88`)). Note: none new (`vm-config` tree is row 33).
- Row 20 (Core control plane) - libvchan: ring fuzzing with a hostile peer; source (EXP-U21 harness H6 (13 Dec); `runs/fable-vchan-audit-20261211`; UPSTREAM-DELTA-REVIEW-20261214 (running)).
- Row 21 (Core control plane) - qmemman and memory reporting: source; pytest; bare metal (advisory 06; EXP-U17 finding 06 (13 Dec); L1-1006 (12 Dec)).
- Row 22 (Core control plane) - Device API (version 2): PCI, block, USB and microphone assignment: live, nested and bare metal (EXP-U2, EXP-U2-ver (12 Dec); EXP-U18 (13 Dec); IF4 (13 Dec)). Note: live PCI detach from an HVM qube is unsupported (EXP-U18), known.
- Row 23 (Core control plane) - Storage: LVM thin pool: live on bare metal (EXP-U2, EXP-U2-ver (12 Dec)).
- Row 24 (Core control plane) - Storage: file-reflink pool on Btrfs: live nested labs installed from the signed ISO (EXP-U25, EXP-U25-ver (13 Dec)). Note: an upgraded Btrfs install was not run.
- Row 26 (Core control plane) - Backups and restore: live nested; harness (EXP-U8 (12 Dec); IF7 (13 Dec); EXP-U23 finding 01, EXP-U17 finding 01 (13 Dec); EXP-U28 finding 02; advisories 02, 12).
- Row 27 (Core control plane) - dom0 updates and template installation: 31,500 mutated packages through the real pipeline; librpm under ASan (EXP-U1, EXP-U1-ver, EXP-U1b, EXP-U1b-ver (12 Dec); R1-254-REWORK (running)). Note: the scripts on the UpdateVM side were not audited (`EXP-U1/covered-clean.md`, "Not checked").
- Row 29 (Core control plane) - In-place upgrade from R4.2 (`qubes-dist-upgrade`): live upgrade of a 4.2.4 install, stock and patched tool (EXP-U25, EXP-U25-ver (13 Dec)).
- Row 30 (Core control plane) - Preloaded disposables: source plus live (EXP-U7 (12 Dec); advisories 01, 49). Note: not exercised on main (EXP-U36).
- Row 31 (Core control plane) - RemoteVM and relay qubes: live, two nested systems (ADV20-REMOTEVM (13 Dec); advisory 20).
- Row 34 (GUI, audio and devices) - GUI daemon, shmoverride, clipboard, tray, icons, notifications: fuzzing against a real X server (12.9 million runs); bare metal (`audit/phase1/gui-daemon.md`; ledger s4; EXP-U5, EXP-U10 (12 Dec); EXP-U22 (13 Dec); L2-e2e-gui, UNBLOCK-TRAY (12 Dec)).
- Row 35 (GUI, audio and devices) - dom0 GUI management tools (`qubes-manager`, `qubes-desktop-linux-manager`, `qubes-desktop-linux-menu`, `qubes-desktop-linux-common`): all 68 modules line by line; GTK3/PyQt6 Xvfb pytest suites; bare metal (EXP-U14 (13 Dec; EXP-U14-ver); EXP-U5 (12 Dec); IF3 (13 Dec); L2-e2e-gui (12 Dec, `#363`, `#365`, `#366`, `#484`); advisories 36, 43).
- Row 36 (GUI, audio and devices) - GUI agent in Linux qubes and in the stubdomain: fuzzing; source (EXP-U22 (13 Dec); `audit/phase1/gui-agent.md`; advisories 09, 29, 30, 38).
- Row 37 (GUI, audio and devices) - Screen lock, suspend and resume: live, nested S3 (EXP-U5 (12 Dec, source); IF9 (13 Dec); EXP-U27 (13 Dec)). Note: several monitors and display hotplug need hardware (qubes-issues#8225 not reproduced).
- Row 41 (GUI, audio and devices) - Wayland agent and `qubes-gui-rust` (not shipped in 4.3): bare metal for one fix; harness (sub-a2 (11 Dec); EXP-U10 (12 Dec); ledger e4; proof `QubesOS__qubes-gui-agent-wayland__1`). Note: none while unshipped.
- Row 42 (GUI, audio and devices) - Audio: pacat-simple-vchan, PipeWire, sys-audio: bare metal (QSB-folder advisory 05-HIGH; EXP-U5 (12 Dec); L2-e2e-gui (12 Dec, `qubes-gui-daemon#198`, `#200`); `docs/community-forum-audio-qube-policy-audit.md`; EXP-U23 (13 Dec)).
- Row 43 (GUI, audio and devices) - Input proxy (keyboard, mouse, tablet from the USB qube): ASan harness; real install (EXP-U10 (12 Dec); I3-e2e (12 Dec)).
- Row 45 (GUI, audio and devices) - USB proxy (qvm-usb): bare metal (EXP-U2 finding 01 (12 Dec); IF4 (13 Dec); advisory 13).
- Row 46 (GUI, audio and devices) - Video companion (webcam sharing): bare metal (L2-e2e-gui (12 Dec, `qubes-video-companion#48`, `#49`); EXP-U10 (12 Dec); advisory 33).
- Row 47 (Networking) - Firewall, sys-net, sys-firewall, DNS, IPv6: every chain of the live rulesets; packet captures (`audit/phase2/vpn-netvm-leaks.md`; EXP-U6 (12 Dec); L4-e2e-net (12 Dec); IF5 (13 Dec); QSB-folder advisories 04, 05, 07). Note: none new on Fedora; Debian net qubes are row 69.
- Row 48 (Networking) - Network path while the system changes state: live matrix with captures (EXP-U27 (13 Dec; EXP-U27-ver running); IF10, IF10-6829-REWORK (13 Dec)). Note: HVM clients through net-qube restarts and Whonix time sync against a clock jump were not run.
- Row 49 (Networking) - Updates proxy: live (EXP-U6 (12 Dec)).
- Row 50 (Networking) - VPN qubes and the forum's VPN and network guides: live traces and models (advisories 03/01 to 03/03; ledger e5 (23 topics); L3a-community-vpn, L4-wg2 (12 Dec)).
- Row 51 (Networking) - Whonix and Kicksecure: live sys-whonix; harness (ledgers s8, e1, e2; D-onion-grater-hsdesc to D5-review-fable (12 Dec); L5b (13 Dec); EXP-U8 (12 Dec); EXP-U15, EXP-U15-ver (13 Dec)).
- Row 52 (Networking) - Mirage firewall, dnshole, miragevpn, ssh-agent: bare metal (ledger e3; EXP-U8 (12 Dec); Q-mirage, L6-e2e-mirage (12 Dec); MV2, MV2-T (13 Dec)). Note: none; the maintainers asked for issues first.
- Row 53 (Boot, installer and firmware) - Installer and first boot: real install from the signed ISO (EXP-U9, EXP-U9-ver (12 Dec); I3-e2e (12 Dec); EXP-U25 (13 Dec)). Note: none new on BIOS boots.
- Row 54 (Boot, installer and firmware) - dom0 initramfs, dracut and GRUB on BIOS boots: KVM VM with the shipped Xen and dom0 kernel (EXP-U3, EXP-U9 lead L-01 (12 Dec); proofs `QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices*`).
- Row 59 (Boot, installer and firmware) - fwupd's Qubes plugin: bare metal: real metadata accepted, forged refused (EXP-U3, EXP-U3-ver (12 Dec); advisory 32). Note: the `update-heads` path was not run (part of EXP-U48).
- Row 60 (Boot, installer and firmware) - Firmware and microcode packaging: configuration and package facts (EXP-U24 (13 Dec, "Default configuration": `ucode=scan`); coverage ledger (`qubes-linux-firmware`, `qubes-intel-microcode`)).
- Row 61 (Management) - Salt: source; pytest; live (`audit/phase2/admin-salt.md`; ledger s5a; EXP-U17 and its verifier lanes (13 Dec); EXP-U7 (12 Dec)). Note: user-reported Salt bugs: row 93.
- Row 62 (Management) - qubes-ansible (modules, connection plugin): container with real ansible (ledger s5a row 15; advisory 42). Note: user-reported Ansible bugs: row 93.
- Row 65 (Build and release) - ISO build and template signature checks: container runs (sub-f1, sub-vf1 (11 Dec); advisory 63; L8-e2e-build-boot (12 Dec, `qubes-builderv2#273`)).
- Row 67 (Build and release) - Release verification instructions and `qubes-secpack` key handling: real gpg and the real ISO (EXP-U28 finding 06 (13 Dec); EXP-U1 (12 Dec); EXP-U9 (12 Dec)).
- Row 68 (Templates) - Fedora templates at run time (`fedora-44-xfce`): live (EXP-U6, EXP-U7, EXP-U12 (12 Dec)).
- Row 71 (Templates) - Arch template and its builder: container (ledger e4; advisory 53; proof `QubesOS__qubes-builder-archlinux__83`).
- Row 72 (Templates) - Gentoo template and overlay: bare metal with the official template (sub-a2 (11 Dec); L8-e2e-build-boot (12 Dec); advisory 62).
- Row 73 (Templates) - NixOS templates (community): module evaluation; source (ledger c2; advisory 54; L3a-community-vpn (12 Dec)).
- Row 74 (Templates) - Devuan template (community): bare metal (`docs/community-devuan-template-audit.md`).
- Row 76 (Windows) - Qubes Windows Tools: agents, utilities, installer: bare metal, Windows 11 qube (ledger s7; EXP-U11, EXP-U11-ver (12 Dec); L7-e2e-windows, L7b (12 Dec); advisory 40). Note: Windows 10 and Server not tested.
- Row 79 (Windows) - qvm-create-windows-qube: bare metal (sub-f7 (11 Dec); advisory 63; proof `QubesOS__qvm-create-windows-qube__102`).
- Row 80 (Cross-qube applications) - File copy, open in qube, open URL, converters: live (ledger s6; EXP-U12, EXP-U13 (12 Dec); K2-e2e-apps (12 Dec); IF2 (13 Dec)). Note: none new on Fedora.
- Row 81 (Cross-qube applications) - Split GPG, Split GPG2, Split SSH: live; harness (`audit/phase2/split-gpg.md`; advisories 07, 14, 58; K2-e2e-apps, K4-final (12 Dec)).
- Row 82 (Cross-qube applications) - YubiKey login: real PAM stack on bare metal (L1a-yubikey-remote-splitgpg (12 Dec); proof `QubesOS__qubes-app-yubikey__empty-key-login`). Note: screen locker and login manager not run (`VS/gaps.md`).
- Row 84 (Cross-qube applications) - Smaller Qubes and contrib apps: notification proxy, thunderbird, shutdown-idle, snapd helper, gpg-sign, remote-support (not built for R4.3), and the 18 `QubesOS-contrib` repositories: source; harness (`audit/tcb/dom0-bom-remaining-tcb.md`; ledgers e3, e4; EXP-U12, EXP-U13 (12 Dec); L1a-yubikey-remote-splitgpg (12 Dec); advisories 35, 42, 57).
- Row 86 (Friends and community tools) - shared-folders (Rudd-O): bare metal (K1b-e2e-community-kits (12 Dec); advisory 56; proof `Rudd-O__qubes-shared-folders__symlink-escape`).
- Row 87 (Friends and community tools) - The other community tools in the lab (34 repositories: qusal, shaker, qubes-pass, qubes-keepass, wyng, liteqube, split-dm-crypt, quBSD, TFC and others): source with tests; several live (ledgers c1, c2, c3; L3b-community-misc, L3c-community-13 (12 Dec); advisories 54 to 57, 62, 64).
- Row 91 (Documentation and guides) - Forum guides on networks and VPNs: live traces and models (ledger e5 (23 topics); advisories 03/01 to 03/03).

Also excluded from new lanes per `A-coverage/coverage-ledger.json` (369 total records): 28 EOL/archived/unshipped QubesOS repositories not built for R4.3 (for example `qubes-builder` v1, R4.2-only packaging forks `qubes-openssh`/`qubes-libwnck3`/`qubes-plymouth`/`qubes-xorg-x11-drv-*`, legacy Windows PV driver forks replaced by `qubes-vmm-xen-windows-pvdrivers`, and archived R3/R4.0 repos) and 39 non-security-relevant repositories (empty trackers, build-logs repos, pure Python/packaging wrappers without patches, website/slides/diagrams).

## 4. Method, sources and limits

- Checked read-only on 14 Dec 2026 (05:41 to 06:20 UTC) from `aws2` (`boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636`) against `aws` (`boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`).
- Pulled and indexed 755 local files (7.46 MB of text): all 219 `SUMMARY.md` and 32 `covered-clean.md` files under `completion-20261212/`, `A-coverage/coverage-ledger.json` (369 records), `ISSUE-FIX-CLAIMS.txt`, `JUDGE-QUEUE/held/`, the 60 `master-completion-20261211` `REPORT.md` files, the `expansion-20261209` and `frontiers-20261203` coverage files, and tracker `docs/`, `audit/`, and `coverage-ledgers/`. Read `EXP-U14` to `EXP-U30`, `ADV20-REMOTEVM`, and `QSTUB02-REPRO` summaries in full.
- Inspected upstream `origin/main` and `origin/release4.3` git trees inside `/srv/qubes-lab/repos` (204 clones) and `/srv/qubes-lab/community-repos` (34 clones) for all Summit-talk features, ran two read-only GitHub API/git checks (confirming no new `QubesOS` org repos created after `vhost` on 11 Dec, and confirming `qubes-vhost-frontend` `890f0694` and `qubes-core-admin` PR `#1013` `b4f3f4ce`), and fetched the public `yum.qubes-os.org/r4.3/templates-{itl,community}/rpm/` indexes.
- Limits: earlier tracker advisories `01..65` and the 224 `proofs/` folders were checked by targeted greps and sampled proof `README.md` reads rather than read line by line; live lab capacity on `aws3` and `aws4` was taken from the 13 Dec plan and `BRIEF.md` rather than probed over SSH (this host has `ssh aws` only); every component's depth verdict relies on the recorded lane evidence and was not re-executed here.
