# Qubes OS and friends security audit: coverage-gap plan after round 3 (15 December 2026)

Internal planning artifact for the orchestrator. It updates the plan of 14 Dec (`R/COVERAGE-GAPS-20261214/PLAN.md`, R = `/srv/qubes-lab/runs/completion-20261212`) with the results of round 3 (lanes EXP-U31 to EXP-U54-BSD-GUESTS, their verifier, cross-family and follow-up lanes, and the other lanes that finished since 14 Dec 06:20 UTC), and writes one ranked brief, EXP-U55 to EXP-U66, per remaining gap. Strip lab host aliases (`aws`, `aws2`, `aws3`, `aws4`, `e2e1`, `perf2bm`, `perf3bm`) before quoting anything publicly. State checked on 15 Dec 2026 from 01:26 to 02:30 UTC (section 4).

| Status | 14 Dec (rows 1 to 93) | 15 Dec (rows 1 to 93) | 15 Dec with the new rows 94 to 96 | Next action |
|---|---:|---:|---:|---|
| `covered` | 59 | 84 | 84 | No new lane (section 3 gives one line of evidence each). Row 4 has a time-bound re-check (EXP-U60) |
| `partly` | 26 | 8 | 10 | Briefs EXP-U55, U57 to U59, U61 to U66 |
| `uncovered` | 8 | 0 | 1 | Brief EXP-U56 (row 95, the R4.4 hypervisor) |
| `tracker-only` | 0 | 1 | 1 | Row 93: no lane (non-security submissions stopped, user decision of 14 Dec) |
| **Total** | **93** | **93** | **96** | **12 briefs (`briefs/EXP-U55.md` to `EXP-U66.md`)** |

Round 3 moved 25 rows to `covered`: 18 that were partly covered (7, 8, 17, 25, 39, 40, 44, 55, 56, 57, 64, 66, 70, 77, 78, 83, 90, 92) and 7 that were uncovered (12, 13, 28, 32, 75, 88, 89). Eight rows stay partly covered (3, 5, 33, 38, 58, 63, 69, 85): four because a verification is missing or unfinished (5, 33, 63) or a lab was too slow (85), and four because something specific was left out (3, 38, 58, 69). Round 3 also turned up three areas the 14 Dec table had no row for: the community BSD guest templates (94), the Xen 4.22 code R4.4 will ship (95), and the dom0 side of `qubes-vm-update` (96).

## 1. Component and trust-boundary coverage table

Rows 1 to 93 keep the 14 Dec numbering; the "14 Dec" column is that plan's status. "Round 3:" in the lanes column marks what was added since. Hardware-only remainders are marked `- (hardware)` in the brief column and listed in section 2.5.

| # | Area | Component and trust boundary | 14 Dec | 15 Dec | Deepest evidence now | Lanes and documents | Remaining gap | Brief |
|---:|---|---|---|---|---|---|---|---|
| 1 | Hypervisor and virtual hardware | Guest (HVM, PVH) to Xen: instruction emulation, VMX and SVM exits, p2m, grants, event channels, memory operations | covered | covered | source line by line; nested Xen before and after; XTF; facts from bare metal | ledgers s1, s1b (4 Dec); `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`; EXP-U4, EXP-U4-ver, EXP-U4-xen-e2e (12 Dec); EXP-U19, EXP-U19-ver (13 Dec); XK-e2e2, H3-xen-boundary (12 Dec) | none new for R4.3's 4.19; the 4.20 to 4.22 code that R4.4 ships is row 95 | - |
| 2 | Hypervisor and virtual hardware | Device-model stubdomain (PV) to Xen: PV hypercalls, dm_op, xenoprof, vMCE, compat paths | covered | covered | source; every gate checked live on the shipped binary, nested and bare metal | EXP-U26 (13 Dec); EXP-U19 (13 Dec); QSB-folder advisory 00a; advisory 37 | none new | - |
| 3 | Hypervisor and virtual hardware | Xen MSI, MSI-X and IOMMU code for passed-through devices (VT-d, AMD-Vi, quarantine, teardown) | partly | partly | 15 files (17,979 lines) line by line at 4.19.6-7 and staging; live nested Xen with emulated VT-d, debug and release, stock and patched; AMD-Vi under TCG | ledger s1 (passthrough: staging deltas only, "quarantine/teardown not line-reviewed"); EXP-U26 `SUMMARY.md`, "Still open" (`arch/x86/msi.c` not line-reviewed); EXP-U18 (13 Dec); H3-xen-boundary (MSI-X patch built, not run); Round 3: EXP-U39 (14 Dec: 11 bugs, all still in staging); EXP-U39-ver (14 Dec: all 11 confirmed as bugs, every security tag dropped: DoS behind a compromised stub domain, or no effect on other qubes shown) | EXP-U39-08 (a `msi_desc` freed without RCU while the HVM MSI-X handlers walk the list) needs no stub-domain compromise, only an HVM qube that owns an MSI-X device, but showed no effect on stock Xen; EXP-U39-09 (stale MSI-X table entry after deassign) never ran with a second guest | EXP-U55 |
| 4 | Hypervisor and virtual hardware | Xen and kernel security fixes (XSA-1 to XSA-551) and default mitigation settings | covered | covered (re-check due) | patch content checked on the exact build tree; installed versions read on bare metal | EXP-U24, EXP-U24-ver (13 Dec); EXP-U16, EXP-U16-ver (13 Dec); N1-xen-fresh (12 Dec); Round 3: XEN-11325-CHECK (14 Dec: staging `8deb1ca947a0`, XSA-1 to 551 read) | XSA-533, 534 and 536 to 541 become public on 15 Dec at 12:00 UTC; no record of the scheduled re-check was found in the tracker's `ops/` files | EXP-U60 |
| 5 | Hypervisor and virtual hardware | CPU side channels and microarchitectural isolation | partly | partly | bare-metal three-arm measurements (perf2bm, perf3bm, KSM off) for lazy FPU, HWP frequency and lock hardening; nested checks for AMD Family 25 and CPUID leaf 0x1F; no verifier | `audit/tcb/novel-microarchitectural-flaws-qubes-xen.md` (second pass: no security impact shown); EXP-U24 (13 Dec: `smt=off`, no mitigation switched off except the documented `ept=exec-sp`); Round 3: EXP-11369-SIDECHAN (finished 14 Dec 06:52 UTC, never verified); JQ-11369 (judge checked the numbers against the raw logs and posted them on qubes-issues#11369, comment 7690500383); proof `proofs/QubesOS__qubes-issues__11369-xen-mitigations` (tracker `99b92ef5`) | unverified: no lane of another model family re-ran any of the four measurements; no AMD Zen or Intel hybrid bare metal in the lab (lazy FPU stays the stock default on AMD Family 25, per the nested boot) | EXP-U57 |
| 6 | Hypervisor and virtual hardware | dom0 toolstack: xenstored, xenconsoled, libxl, libvirt, libxenguest | covered | covered | source; ASan harness; live nested lab | H1-xenstored, H1-e2e (12 Dec); sub-x1, sub-x2, sub-x3 (11 Dec); EXP-U4, EXP-U4-lv-e2e (12 Dec); EXP-U29, EXP-U29-ver (13 Dec); ledger s1 (`libxenguest` only parses dom0-owned kernel files) | none new (`libxenguest` decompressors unread; kernels are dom0 files in R4.3) | - |
| 7 | Hypervisor and virtual hardware | Stubdomain QEMU device models | partly | covered | fuzzing: IDE targets ran their full budget, `xen_pt` and `xen-platform` fuzzed for the first time (27.4 job-hours, 20.4 million inputs); QSTUB-02 in three arms on unmodified QEMU | ledger s2; EXP-U16 (13 Dec); EXP-U20 (13 Dec); QSTUB02-REPRO (13 Dec, `blocked`); advisories 30, 38, 46; Round 3: EXP-U47 (14 Dec); EXP-U47-ver (14 Dec: finding-01 confirmed as a guest self-DoS of its own stubdomain QEMU, shipped R4.3.2 unaffected; QSTUB-02 confirmed, upstream QEMU issue #3777 found) | none: every crash stays inside the guest's own stubdomain QEMU | - |
| 8 | Hypervisor and virtual hardware | Stubdomain Linux kernel (6.6.44) and its glue: init script, bridge, qrexec, usbproxy, pulseaudio | partly | covered | kernel built as the spec builds it; all 6,591 commits in `v6.6.44..v6.6.164` classified against the compiled objects; live nested (u31) and bare-metal (perf3bm) topology and regression runs | EXP-U16 (13 Dec; submodules "not audited here"); EXP-U24 finding 01 (13 Dec: 138 CVE fixes in the bridged network path, "Nobody checked"); `audit/phase2/stubdom-virt.md` (submodule directories not reviewed); Round 3: EXP-U31 (14 Dec); EXP-U31-ver (14 Dec: four findings confirmed, all `bug:low` or maintenance notes, tracker only) | none for the net-qube path; CVE-2026-99805 and CVE-2026-143522 are still missing in main's 6.18.62 (tracker note) | - |
| 9 | Hypervisor and virtual hardware | HVM firmware and boot inside the qube (SeaBIOS, OVMF, pvgrub2) | covered | covered | source and configuration | EXP-U3 (12 Dec: no network boot path, no option ROMs); ledger s1 (the Qubes patches of pvgrub2) | Fedora's GRUB patches in pvgrub2 are unread; they run inside the qube | - |
| 10 | Kernels and buses | Linux Xen back ends and front ends: blkback, netback, pciback, gntdev, evtchn, privcmd, netfront, blkfront | covered | covered | 33 driver files line by line; fixes run before and after on bare metal | ledgers s3a, s3b; GX-blk, GX-misc, GX-privcmd, GX-net (12 Dec); QSB-folder advisories 01, 06 | none new | - |
| 11 | Kernels and buses | USB/IP path behind qvm-usb (usbip host and vhci) | covered | covered | KVM guests with an emulated gadget, before and after | G-e2e-usbip2 (12 Dec); advisories 39, 48; USBIP-YL (14 Dec, done); Round 3: USBIP-YL, USBIP-YL-V2, USBIP-YL-V3 (14 Dec: an outside vhci ISO-reply patch, v1 to v3, tested in QEMU) | no physical xHCI controller | - |
| 12 | Kernels and buses | Buses dom0 keeps: PCI SD card readers, PCIe hotplug (Thunderbolt, USB4, ExpressCard), FireWire | uncovered | covered | live nested lab with an emulated SD reader and four spare PCIe root ports (insert matrix, four boot arms, hot-add); FireWire, Thunderbolt and CardBus by source | `EXP-U3/covered-clean.md` line 38 only lists the open user reports (qubes-issues #2055, #7886, #2454, #4353, #6620, #1673); Round 3: EXP-U32 (14 Dec); EXP-U32-ver (14 Dec: EXP-U32-01 confirmed `sec:mid`, a new way to reach our open qubes-issues#11407, fixed by our open qubes-core-admin-linux#255; 02 and 03 `bug:low`); EXP-U32-11407-FABLE (issue edit prepared) | physical FireWire, Thunderbolt 3 and CardBus controllers (QEMU emulates none); `qubes-pciback.sh` leaves them in dom0 (known: qubes-issues#2454) | - (hardware) |
| 13 | Kernels and buses | SR-IOV virtual functions given to qubes (Summit talk; `qubes-core-admin` pull request #1013) | uncovered | covered | emulated SR-IOV bed (igb 82576) in a nested lab; #1013 under a harness on three trees; live dom0 policy | tracker search: no audit document; `runs/sriov-design-20261211` and `runs/sriov-bed-20261212` are a feature prototype and a test bed, not a review; Round 3: EXP-U41 (14 Dec); EXP-U41-ver (14 Dec: igb VF filter takeover confirmed for Linux, not reachable on default Qubes, `sec:low`; #1013 paranoid-restore path confirmed `sec:low`; `xe` unconfirmed) | Intel GPU SR-IOV (`xe`) needs hardware; #1013 is unmerged and under redesign (re-open if it lands) | - (hardware) |
| 14 | Kernels and buses | Third-party kernel module shipped with the Qubes kernel (v4l2loopback) | covered | covered | KVM guest before and after | K1b-e2e-community-kits (12 Dec); advisory 39; proof `v4l2loopback__v4l2loopback__qbuf-bytesused` | none | - |
| 15 | Core control plane | qrexec daemon, agent and protocol | covered | covered | source; fuzzing (824.5 million executions); live | `audit/phase1/qrexec.md`; ledger s6; EXP-U21 (13 Dec); L3-e2e-ipc (12 Dec) | none new | - |
| 16 | Core control plane | qrexec policy and its parser | covered | covered | all 331,936 policy combinations with the real engine; live | EXP-U7, EXP-U7-ver (12 Dec); EXP-U17, EXP-U17-ver, EXP-U17-REV2 (13 Dec); ADV20-REMOTEVM (13 Dec) | none new | - |
| 17 | Core control plane | The ask prompt in dom0: focus, timing, and what a qube can put in front of it | partly | covered | bare metal, real X session (perf2bm, KSM off): every window type around a live prompt, guard timing measured, 20 of 20 hidden approvals | `EXP-U7/covered-clean.md` (internal qubes are dropped from prompts); ADV20-REMOTEVM (13 Dec: the prompt offers a target a deny rule excludes); ledger s6; Round 3: EXP-U50 (14 Dec); EXP-U50-ver (14 Dec: EXP-U50-01 confirmed, proposed `sec:mid`, also hits the default sys-usb input rule, not fixed by qubes-gui-daemon#193 or #201; its home is qubes-issues#6768) | none for coverage; the EXP-U50-01 text waits for a writer | - |
| 18 | Core control plane | Admin API, qubesd, core extensions, `qubes-core-admin-client` CLI tools | covered | covered | 13,631 live calls from scoped qubes; source; unit tests | `audit/phase1/core-admin.md`; ledger s5b; EXP-U2 (12 Dec); EXP-U23 (13 Dec); EXP-U18 (13 Dec); IF1, IF8 (13 Dec); L1-e2e-dom0 (12 Dec); Round 3: EXP-U23-ver (14 Dec: U23-01 `sec:low` and U23-04 `sec:mid` confirmed on bare metal) | a GUI domain in the default `rwx` mode was not fuzzed; by design it has global write | - |
| 19 | Core control plane | QubesDB | covered | covered | fuzzing; live | `audit/phase1/qubesdb.md`; EXP-U21 (13 Dec); L3-e2e-ipc (12 Dec, `qubes-core-qubesdb#88`) | none new (`vm-config` tree is row 33) | - |
| 20 | Core control plane | libvchan | covered | covered | ring fuzzing with a hostile peer; source | EXP-U21 harness H6 (13 Dec); `runs/fable-vchan-audit-20261211`; UPSTREAM-DELTA-REVIEW-20261214 and its verifier (14 Dec, done: two availability bugs, one in the new vchan wait code, `bug:low`) | none new | - |
| 21 | Core control plane | qmemman and memory reporting | covered | covered | source; pytest; bare metal | advisory 06; EXP-U17 finding 06 (13 Dec); L1-1006 (12 Dec) | none new | - |
| 22 | Core control plane | Device API (version 2): PCI, block, USB and microphone assignment | covered | covered | live, nested and bare metal | EXP-U2, EXP-U2-ver (12 Dec); EXP-U18 (13 Dec); IF4 (13 Dec); Round 3: EXP-U41 (14 Dec: pciback config-space writes with `permissive` off and on) | live PCI detach from an HVM qube is unsupported (EXP-U18), known | - |
| 23 | Core control plane | Storage: LVM thin pool | covered | covered | live on bare metal | EXP-U2, EXP-U2-ver (12 Dec) | none | - |
| 24 | Core control plane | Storage: file-reflink pool on Btrfs | covered | covered | live nested labs installed from the signed ISO | EXP-U25, EXP-U25-ver (13 Dec); Round 3: EXP-U51 (14 Dec: secondary-storage page, LVM and Btrfs pools, guest LVM metadata ignored) | an upgraded Btrfs install was not run | - |
| 25 | Core control plane | Storage: ZFS pool driver | partly | covered | live nested lab: helper failure modes, pool import scans, reboots and lifecycle; the verifier rebuilt the setup in its own lab on stock packages | IF7, IF7-fix (13 Dec: `TC_10_ZFSPool` before and after for qubes-issues#9855); coverage ledger: `qubes-zfs` "no-cross-boundary-code"; Round 3: EXP-U49 (14 Dec); EXP-U49-ver (14 Dec: 02 `zpool import` scans qube volumes confirmed `sec:mid` and broader, default LVM qubes too; 01 downgraded to `bug:low`, no natural trigger in 202 zvols; 03 duplicate of qubes-issues#11413) | none new | - |
| 26 | Core control plane | Backups and restore | covered | covered | live nested; harness | EXP-U8 (12 Dec); IF7 (13 Dec); EXP-U23 finding 01, EXP-U17 finding 01 (13 Dec); EXP-U28 finding 02; advisories 02, 12; Round 3: EXP-U23-ver (14 Dec: paranoid restore, live) | none new | - |
| 27 | Core control plane | dom0 updates and template installation | covered | covered | 31,500 mutated packages through the real pipeline; librpm under ASan | EXP-U1, EXP-U1-ver, EXP-U1b, EXP-U1b-ver (12 Dec); R1-254-REWORK (14 Dec, done: keyring revision v2 queued) | the scripts on the UpdateVM side were not audited (`EXP-U1/covered-clean.md`, "Not checked") | - |
| 28 | Core control plane | dom0's third-party packages from the Fedora 41 base (X server, GTK and text layout, PipeWire, systemd, Python, tar, GnuPG and others) | uncovered | covered | all 893 dom0 source packages classified; 1,799-row CVE table for the packages that see qube data; live crash in a nested dom0; full-GUI three arms on bare metal by the verifier | `EXP-U1/covered-clean.md` line 85: "Fedora 41 still receives updates was not checked"; `audit/tcb/dom0-bom-remaining-tcb.md` covers the seven Qubes-owned packages; EXP-U24 covers Xen, the kernel and QEMU; Round 3: EXP-U38 (14 Dec); EXP-U38-ver (14 Dec: EXP-U38-01 confirmed `sec:mid` and widened to the backup and restore dialogs, PR queued; 02 a duplicate; the OpenSSL note about fwupd refuted, it uses CMS); EXP-U38-FABLE-PATCH (final patch) | none new: the 13 reachable-in-principle CVEs on the Template Manager path close with the same escaping fix | - |
| 29 | Core control plane | In-place upgrade from R4.2 (`qubes-dist-upgrade`) | covered | covered | live upgrade of a 4.2.4 install, stock and patched tool | EXP-U25, EXP-U25-ver (13 Dec) | none new | - |
| 30 | Core control plane | Preloaded disposables | covered | covered | source plus live | EXP-U7 (12 Dec); advisories 01, 49; Round 3: EXP-U36 (14 Dec: preloads run live on main) | none new | - |
| 31 | Core control plane | RemoteVM and relay qubes | covered | covered | live, two nested systems | ADV20-REMOTEVM (13 Dec); advisory 20 | none new | - |
| 32 | Core control plane | The R4.4 development branches run live (Xen 4.22, kernel 7.x, QEMU 11.1.3, `qubes-core-admin` main: 478 commits ahead of `release4.3`) | uncovered | covered | nested R4.4 development install from the signed weekly ISO, updated from `rdevel` current-testing, saved as a read-only base image; 19 open PRs re-run on it | N1-xen-fresh, N2-core-fresh (12 Dec: "Nothing was tested live"); EXP-U16 (13 Dec: patch queues read); `IF1/SUMMARY.md` (main packages conflict with an R4.3 dom0); Round 3: EXP-U34 (14 Dec); EXP-U34-ver (14 Dec: lab and 18 of 19 reproductions confirmed, no new security regression unique to main) | none for the lab (base image `/srv/e2e/base/base-r44dev-20261214.qcow2` on aws4); the Xen 4.22 code it runs is row 95 | - |
| 33 | Core control plane | Newer features on main and QubesDB config: deferred templates, the `qubes.Log` service (sys-log), QubesDB `vm-config` | partly | partly | live R4.4 overlay (u36) plus a 3,986-run ASan/UBSan harness for `vm-log.c` | `EXP-U12/covered-clean.md` 1.2 (`vm-log.c` lines 1 to 319 read); N2-core-fresh (12 Dec, harness tier); Round 3: EXP-U36 (14 Dec; blocked: needs a writer for the patches); EXP-U36-ver (14 Dec; blocked: Gemini contributed to both live runs, GPT reviewed the evidence only) | independent live verification: EXP-U36-01 (`sec:low`, a deferred template change flips Whonix and Kicksecure policy tags at once) and 02 to 06 were re-run only by a family that also found them | EXP-U63 |
| 34 | GUI, audio and devices | GUI daemon, shmoverride, clipboard, tray, icons, notifications | covered | covered | fuzzing against a real X server (12.9 million runs); bare metal | `audit/phase1/gui-daemon.md`; ledger s4; EXP-U5, EXP-U10 (12 Dec); EXP-U22 (13 Dec); L2-e2e-gui, UNBLOCK-TRAY (12 Dec); Round 3: EXP-U34 (14 Dec: #190, #193, #198 and #200 reproduced on R4.4) | none new | - |
| 35 | GUI, audio and devices | dom0 GUI management tools (`qubes-manager`, `qubes-desktop-linux-manager`, `qubes-desktop-linux-menu`, `qubes-desktop-linux-common`) | covered | covered | all 68 modules line by line; GTK3/PyQt6 Xvfb pytest suites; bare metal | EXP-U14 (13 Dec; EXP-U14-ver, EXP-U14-VER-R2); EXP-U5 (12 Dec); IF3 (13 Dec); L2-e2e-gui (12 Dec, `#363`, `#365`, `#366`, `#484`); advisories 36, 43 | none new | - |
| 36 | GUI, audio and devices | GUI agent in Linux qubes and in the stubdomain | covered | covered | fuzzing; source | EXP-U22 (13 Dec); `audit/phase1/gui-agent.md`; advisories 09, 29, 30, 38 | none new | - |
| 37 | GUI, audio and devices | Screen lock, suspend and resume | covered | covered | live, nested S3 | EXP-U5 (12 Dec, source); IF9 (13 Dec); EXP-U27 (13 Dec); Round 3: EXP-U50 finding 02 (14 Dec: lock screen not drawn after xfwm4 restarts while locked, `bug:low`, upstream Xfce) | several monitors and display hotplug need hardware (qubes-issues#8225 not reproduced) | - |
| 38 | GUI, audio and devices | Other dom0 desktops: KDE, i3, AwesomeWM | partly | partly | bare metal, real X session: i3 4.25.1 and AwesomeWM 4.3 installed under the lock, tested, removed | ledger s4; advisory 43; Round 3: EXP-U50, EXP-U50-ver (14 Dec) | KDE Plasma was not run (318 extra dom0 packages, about 1 GiB, skipped on a shared host) | EXP-U65 |
| 39 | GUI, audio and devices | GUI domains: sys-gui, sys-gui-vnc, sys-gui-gpu | partly | covered | VNC GUI domain built to match `qvm.sys-gui-vnc` on bare metal (perf2bm): prompt cover, #193 sequence, clipboard, deny rule, lock | EXP-U23 (13 Dec); UNBLOCK-VNC (12 Dec); EXP-U17 finding 03 (13 Dec); Round 3: EXP-U50, EXP-U50-ver (14 Dec); EXP-U51 finding 01 (14 Dec: the `gui-domain.rst` `ro` switch keeps `rwx`, `sec:low`, PR queued) | sys-gui-gpu needs a GPU to pass through | - (hardware) |
| 40 | GUI, audio and devices | VirtIO-GPU and the Wayland guest stack (Summit talk): `qubes-virtgpu-host`, `qubes-vhost-frontend`, `vhost`, `rust-vmm-xen` | partly | covered | line-by-line review of the five repositories; 172 million fuzz executions (27.7 core-hours); live two-domain run on real Xen grants | sub-a1 (11 Dec); N3-rust-vhost-fresh, N3v-verify (12 Dec); ledger e4 (`qubes-virtgpu-host` patched at `b81683f`); advisory 62; Round 3: EXP-U35 (14 Dec); EXP-U35-ver; EXP-U35-XFAM (14 Dec: F07 is a virglrenderer security fix, `sec:mid`, Qubes not affected; F01 to F05 bugs); EXP-U35-F07-FABLE (upstream MR prepared) | nothing published runs end to end (the published frontend and server don't interoperate): re-open when a Xen preview of the stack is published; lead without verdict: vhost-device-gpu builds pointers from temporary guards (EXP-U35-XFAM) | - |
| 41 | GUI, audio and devices | Wayland agent and `qubes-gui-rust` (not shipped in 4.3) | covered | covered | bare metal for one fix; harness | sub-a2 (11 Dec); EXP-U10 (12 Dec); ledger e4; proof `QubesOS__qubes-gui-agent-wayland__1` | none while unshipped | - |
| 42 | GUI, audio and devices | Audio: pacat-simple-vchan, PipeWire, sys-audio | covered | covered | bare metal | QSB-folder advisory 05-HIGH; EXP-U5 (12 Dec); L2-e2e-gui (12 Dec, `qubes-gui-daemon#198`, `#200`); `docs/community-forum-audio-qube-policy-audit.md`; EXP-U23 (13 Dec) | none new | - |
| 43 | GUI, audio and devices | Input proxy (keyboard, mouse, tablet from the USB qube) | covered | covered | ASan harness; real install | EXP-U10 (12 Dec); I3-e2e (12 Dec) | none new | - |
| 44 | GUI, audio and devices | CTAP and U2F proxy | partly | covered | bare-metal Qubes 4.3.2 with a software CTAP2.1 and U2F key over `/dev/uhid`; two allowed qubes and a denied one | `audit/phase2/usb-u2f.md`; ledger s6; L1c-qubes-apps (12 Dec: "harness/container tier"); `audit/tcb/historical-qsb-gap-components.md` finding 04; Round 3: EXP-U44 (14 Dec); EXP-U44-ver (14 Dec: ClientPin item downgraded to `bug:low`, duplicate of qubes-app-u2f#44; the rest `bug:low`) | none new (no physical key; the software key runs the full CTAP2.1 PIN protocols) | - |
| 45 | GUI, audio and devices | USB proxy (qvm-usb) | covered | covered | bare metal | EXP-U2 finding 01 (12 Dec); IF4 (13 Dec); advisory 13 | none new | - |
| 46 | GUI, audio and devices | Video companion (webcam sharing) | covered | covered | bare metal | L2-e2e-gui (12 Dec, `qubes-video-companion#48`, `#49`); EXP-U10 (12 Dec); advisory 33 | none new | - |
| 47 | Networking | Firewall, sys-net, sys-firewall, DNS, IPv6 | covered | covered | every chain of the live rulesets; packet captures | `audit/phase2/vpn-netvm-leaks.md`; EXP-U6 (12 Dec); L4-e2e-net (12 Dec); IF5 (13 Dec); QSB-folder advisories 04, 05, 07; Round 3: EXP-U40 (14 Dec: identical rulesets on Debian 13); EXP-11352-ORDER and EXP-11352-ORDER-ver (14 Dec: start-up and shutdown order, 77 bare-metal runs) | none new on Fedora; Debian net qubes are row 69 | - |
| 48 | Networking | Network path while the system changes state | covered | covered | live matrix with captures | EXP-U27 (13 Dec); IF10, IF10-6829-REWORK (13 Dec); Round 3: EXP-U27-ver (14 Dec: 01 `sec:low`, 02 `bug:low` and part of qubes-issues#2248); EXP-11352-ORDER and EXP-11352-ORDER-ver (14 Dec) | HVM clients through net-qube restarts and Whonix time sync against a clock jump were not run | - |
| 49 | Networking | Updates proxy | covered | covered | live | EXP-U6 (12 Dec) | none | - |
| 50 | Networking | VPN qubes and the forum's VPN and network guides | covered | covered | live traces and models | advisories 03/01 to 03/03; ledger e5 (23 topics); L3a-community-vpn, L4-wg2 (12 Dec) | none new | - |
| 51 | Networking | Whonix and Kicksecure | covered | covered | live sys-whonix; harness | ledgers s8, e1, e2; D-onion-grater-hsdesc to D5-review-fable (12 Dec); L5b (13 Dec); EXP-U8 (12 Dec); EXP-U15, EXP-U15-ver (13 Dec) | none new | - |
| 52 | Networking | Mirage firewall, dnshole, miragevpn, ssh-agent | covered | covered | bare metal | ledger e3; EXP-U8 (12 Dec); Q-mirage, L6-e2e-mirage (12 Dec); MV2, MV2-T (13 Dec) | none; the maintainers asked for issues first | - |
| 53 | Boot, installer and firmware | Installer and first boot | covered | covered | real install from the signed ISO | EXP-U9, EXP-U9-ver (12 Dec); I3-e2e (12 Dec); EXP-U25 (13 Dec); Round 3: EXP-U42 (14 Dec: UEFI install from the signed ISO) | none new on BIOS boots | - |
| 54 | Boot, installer and firmware | dom0 initramfs, dracut and GRUB on BIOS boots | covered | covered | KVM VM with the shipped Xen and dom0 kernel | EXP-U3, EXP-U9 lead L-01 (12 Dec); proofs `QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices*` | none new | - |
| 55 | Boot, installer and firmware | UEFI boot: `xen.efi`, the unified image, kernel-install plugins | partly | covered | a real R4.3.2 UEFI install in a nested KVM VM under OVMF; Secure Boot with test keys; the ESP stub read on a bare-metal UEFI install | EXP-U3 finding 01, EXP-U3-ver (12 Dec); ledger e4 (`qubes-pecheck`); `EXP-U25/SUMMARY.md` ("Not covered: ... UEFI"); REV-255-UKI (14 Dec, done); Round 3: EXP-U42 (14 Dec); EXP-U42-ver (14 Dec: six findings confirmed, all `bug:low`; finding 01 needs the /boot UUID, which no qube interface exposes); REV-255-UKI (14 Dec: #255 revision for the no-hostonly signed UKI) | the UUID check covered qube-visible interfaces only: backups and the update channel were reasoned, not tested (a route would make finding 01 a `sec` re-judge); real `pesign` not run | - |
| 56 | Boot, installer and firmware | Anti Evil Maid and TrenchBoot | partly | covered | AEM page followed on a nested 4.3.2 with an emulated TPM 2.0 (swtpm) as far as it goes without TXT; TrenchBoot's GRUB in QEMU (11 Dec) | sub-a5, sub-f3 (11 Dec); proofs `QubesOS__qubes-antievilmaid__49`, `TrenchBoot__grub__issue-49-qemu`; advisory 65; EXP-U28 (13 Dec: AEM page "not run"); Round 3: EXP-U48 (14 Dec); EXP-U48-ver (14 Dec: AEM items `bug:low`, the doc part a duplicate of qubes-doc#1774) | a measured launch (DRTM) needs Intel TXT or AMD SKINIT hardware | - (hardware) |
| 57 | Boot, installer and firmware | Heads | partly | covered | Heads ROM for the QEMU TPM2 board booting an installed R4.3.2: owner flow, nine tamper cases, re-sign after a kernel update | sub-a5, sub-v1 (11 Dec); advisory 59; proof `linuxboot__heads__2280`; Round 3: EXP-U48, EXP-U48-ver (14 Dec: the cpio item is a duplicate of heads#2280, the trigger-file item of heads#1600) | none new | - |
| 58 | Boot, installer and firmware | coreboot and Dasharo | partly | partly | scoped source review (measured boot, TPM, vboot, lockdown) at Dasharo coreboot `a57f984e`; coreboot 26.09 ran only as the base of the Heads QEMU ROM | sub-f3 (11 Dec: measured boot, TPM, verified boot); Round 3: sub-f3, sub-vf3 (11 and 12 Dec); EXP-U48 (14 Dec, coreboot inside the Heads ROM) | coreboot's and Dasharo's own measured boot, verified boot, setup options and update path never ran; both build for QEMU q35 and swtpm emulates the TPM, so most of it needs no board | EXP-U64 |
| 59 | Boot, installer and firmware | fwupd's Qubes plugin | covered | covered | bare metal: real metadata accepted, forged refused | EXP-U3, EXP-U3-ver (12 Dec); advisory 32; Round 3: EXP-U48 (14 Dec: `update-heads` run live; R4.3.2 rejects forged metadata, upstream main accepts a SHA-256-only jcat, which the held EXP-U3-ver item covers); EXP-U38-ver (OpenSSL note refuted) | none new | - |
| 60 | Boot, installer and firmware | Firmware and microcode packaging | covered | covered | configuration and package facts | EXP-U24 (13 Dec, "Default configuration": `ucode=scan`); coverage ledger (`qubes-linux-firmware`, `qubes-intel-microcode`) | none | - |
| 61 | Management | Salt | covered | covered | source; pytest; live | `audit/phase2/admin-salt.md`; ledger s5a; EXP-U17 and its verifier lanes (13 Dec); EXP-U7 (12 Dec); Round 3: EXP-U51 finding 03 (14 Dec: highstate resets Global Config's input policy, `bug:low`) | user-reported Salt bugs: row 93 | - |
| 62 | Management | qubes-ansible (modules, connection plugin) | covered | covered | container with real ansible | ledger s5a row 15; advisory 42; Round 3: EXP-U45 (14 Dec: the qubes-ansible transport run live; see row 63) | user-reported Ansible bugs: row 93 | - |
| 63 | Management | The qubesos Ansible collection: playbooks that write qrexec policy (Summit talk) | partly | partly | live on bare metal (perf3bm) and in a nested lab: playbooks run, the written policy evaluated with the real engine | ledger s5a row 16 (`71aa2456e238`); N2-core-fresh (12 Dec: "The Ansible playbook and the i3 binding were not executed"); Round 3: EXP-U45 (14 Dec: 01 `sec:mid`, a reused management disposable; 02 `sec:low`, silent `qubes.GpgImportKey`; two PR items held); EXP-U45-ver (running again since 14 Dec 23:24 UTC after refusals stopped its first attempts) | verification: 01's attacker step (a paranoid-mode restore that carries a qube named `disp-mgmt-<target>`) was planted with `qvm-create` in dom0, and its vars and vault claim is not in the log; 02 was checked by source only | EXP-U61 (only if EXP-U45-ver leaves these open) |
| 64 | Build and release | qubes-builderv2, its executors and plugins | partly | covered | containers and a throwaway qube on bare metal; real openQA and Apache in a container for the CI finding | ledger s5b; N4-builder-github-qubsd (12 Dec); EXP-U13, EXP-U13-ver (12 Dec); L8-e2e-build-boot (12 Dec); advisories 53, 63; Round 3: EXP-U46 (14 Dec); EXP-U46-ver (14 Dec: EXP-U46-01 confirmed `sec:low`, finder patch rejected and replaced); EXP-U46-PR-REVIEW (second-family review); EXP-U46-FABLE-PR (final PR) | how much the `pesign` and `qubes-windows` runners expose to PR pipelines depends on runner configuration that is not in these repositories | - |
| 65 | Build and release | ISO build and template signature checks | covered | covered | container runs | sub-f1, sub-vf1 (11 Dec); advisory 63; L8-e2e-build-boot (12 Dec, `qubes-builderv2#273`) | none new | - |
| 66 | Build and release | CI and infrastructure code: GitLab CI templates, openQA tests, builder GitHub plugin | partly | covered | the CI templates read as a whole; PR pipelines use per-job test keys and no secret variables | sub-f1 (11 Dec: "CI TOCTOU hardening note"); N4-builder-github-qubsd (12 Dec); `NEXT-PLAN/next-phase-plan.md` section 5 (looked at, put off); Round 3: EXP-U46 (14 Dec) | runner configuration is not visible (as row 64); the label-based PR head TOCTOU note is unchanged | - |
| 67 | Build and release | Release verification instructions and `qubes-secpack` key handling | covered | covered | real gpg and the real ISO | EXP-U28 finding 06 (13 Dec); EXP-U1 (12 Dec); EXP-U9 (12 Dec); Round 3: EXP-U34 (14 Dec: the weekly ISO key is not in qubes-secpack; attested in qubes-issues#8106) | none | - |
| 68 | Templates | Fedora templates at run time (`fedora-44-xfce`) | covered | covered | live | EXP-U6, EXP-U7, EXP-U12 (12 Dec) | none new | - |
| 69 | Templates | Debian templates (13, 12), minimal and GNOME flavours | partly | partly | bare metal (perf2bm) and nested: earlier findings re-run on Debian 13, inventories of five templates, minimal templates built as firewall qubes | EXP-U12 finding 01 (12 Dec); `EXP-U7/covered-clean.md` line 14 ("Not inspected: `debian-13-xfce` and `whonix-18` template file systems"); K2-e2e-apps (12 Dec) and EXP-U27 (13 Dec) list Debian as not tested; Round 3: EXP-U40 (14 Dec); EXP-U40-ver (14 Dec: four `bug:low` tracker notes; the GNOME Software hook claim refuted) | the traffic check of firewall qubes built from minimal templates was inconclusive (the uplink saw no packet in either run, allowed ones included); whonix-gateway-18 and whonix-workstation-18 never inventoried; debian-12-xfce and fedora-44-gnome only at repository level | EXP-U59 |
| 70 | Templates | Flatpak and GNOME Software in templates (`qubes-gnome-software-plugin`; Summit talk) | partly | covered | live on a standing nested lab: OSTree signatures, proxy behaviour, menu allow-lists, icon sync | ledger e4 (`qubes-gnome-software-plugin` `13c83e0`, clean, `Architecture: all` packaging note); EXP-U30 (13 Dec, forum guide #20984 source-only); Round 3: EXP-U40, EXP-U40-ver (14 Dec) | the GSoC 2026 install-software UI is still in open PRs (qubes-manager#460, qubes-builder-rpm#152, qubes-builder-debian#97): re-open when they merge | - |
| 71 | Templates | Arch template and its builder | covered | covered | container | ledger e4; advisory 53; proof `QubesOS__qubes-builder-archlinux__83` | none new | - |
| 72 | Templates | Gentoo template and overlay | covered | covered | bare metal with the official template | sub-a2 (11 Dec); L8-e2e-build-boot (12 Dec); advisory 62 | none new | - |
| 73 | Templates | NixOS templates (community) | covered | covered | module evaluation; source | ledger c2; advisory 54; L3a-community-vpn (12 Dec) | none new | - |
| 74 | Templates | Devuan template (community) | covered | covered | bare metal | `docs/community-devuan-template-audit.md` | none | - |
| 75 | Templates | Kali and other template recipes users follow | uncovered | covered | live nested: a Kali template built from the forum recipe with the current key; three-way inventory against Fedora and Debian | tracker search for "kali": two incidental mentions; the 4.3 community repository holds Kicksecure and Whonix only; Round 3: EXP-U52, EXP-U52-ver, EXP-U52-XFAM (14 Dec: Kali items `bug:low`, tracker only); EXP-U51 finding 08 (forum topic 19071's outdated key) | none new | - |
| 76 | Windows | Qubes Windows Tools: agents, utilities, installer | covered | covered | bare metal, Windows 11 qube | ledger s7; EXP-U11, EXP-U11-ver (12 Dec); L7-e2e-windows, L7b (12 Dec); advisory 40; Round 3: EXP-U33 (14 Dec: Windows 11 QWT on bare metal with hostile back ends) | Windows 10 and Server not tested | - |
| 77 | Windows | Xen Windows PV drivers: xenbus, xenvif, xennet, xenvbd, xeniface | partly | covered | all five submodules against the Qubes pins and upstream heads; live bare-metal Windows 11 with a hostile block back end, three arms (finder with Driver Verifier, verifier without) | ledger s7 lines 296 to 300 (five submodules "NOT AUDITED"); EXP-U11 (12 Dec: `wmi.c`, `parse.c`; "the PV network and block paths were read, not run"); Round 3: EXP-U33, EXP-U33-ver, EXP-U33-XFAM (14 Dec: U33-F01 xenvbd live sector-size change confirmed `sec:mid`, guest memory reaches the storage qube; the rest `bug:low`); EXP-U33-F01-FABLE (blocked on review points) | none for coverage; F01 has no sendable tested fix (bug-report route) | - |
| 78 | Windows | QWT-NG (Summit talk) | partly | covered | QWT-NG 4.3.49 in a Windows 11 qube on bare metal, three arms | sub-f6, sub-vf6 (11 Dec); advisory 64; proof `arkenoi__qubes-win-idd-driver__11` ("no Windows guest or win-idd driver was involved"); Round 3: EXP-U33, EXP-U33-ver, EXP-U33-XFAM (F08a and F08b are bugs, tracker only) | none new | - |
| 79 | Windows | qvm-create-windows-qube | covered | covered | bare metal | sub-f7 (11 Dec); advisory 63; proof `QubesOS__qvm-create-windows-qube__102` | none new | - |
| 80 | Cross-qube applications | File copy, open in qube, open URL, converters | covered | covered | live | ledger s6; EXP-U12, EXP-U13 (12 Dec); K2-e2e-apps (12 Dec); IF2 (13 Dec) | none new on Fedora | - |
| 81 | Cross-qube applications | Split GPG, Split GPG2, Split SSH | covered | covered | live; harness | `audit/phase2/split-gpg.md`; advisories 07, 14, 58; K2-e2e-apps, K4-final (12 Dec); Round 3: EXP-U45 finding 02 (the collection's split-gpg policy, row 63) | none new | - |
| 82 | Cross-qube applications | YubiKey login | covered | covered | real PAM stack on bare metal | L1a-yubikey-remote-splitgpg (12 Dec); proof `QubesOS__qubes-app-yubikey__empty-key-login` | screen locker and login manager not run (`VS/gaps.md`) | - |
| 83 | Cross-qube applications | split-browser | partly | covered | live nested lab with three browsers (finder) and bare metal (verifier, perf2bm), three arms | ledger e3; EXP-U8 finding 05, EXP-U8-ver (12 Dec); `EXP-U8-05-e2e/` (builds, no SUMMARY); Round 3: EXP-U53, EXP-U53-ver (14 Dec: U8-05 downgraded to `bug:low`: no code execution, `chrome://` refused) | Mullvad Browser not run | - |
| 84 | Cross-qube applications | Smaller Qubes and contrib apps: notification proxy, thunderbird, shutdown-idle, snapd helper, gpg-sign, remote-support (not built for R4.3), and the 18 `QubesOS-contrib` repositories | covered | covered | source; harness | `audit/tcb/dom0-bom-remaining-tcb.md`; ledgers e3, e4; EXP-U12, EXP-U13 (12 Dec); L1a-yubikey-remote-splitgpg (12 Dec); advisories 35, 42, 57 | none new | - |
| 85 | Friends and community tools | SecureDrop Workstation | partly | partly | installed with the project's dev target in a private nested lab; whole-policy matrix (3,003 allow, 4,883 ask, 474,562 deny); five attacker positions live | ledger c1 (9 Dec); sub-v3 (11 Dec); advisory 55; proof `freedomofpress__securedrop-workstation__2071`; SDW-2070 (`blocked`: duplicate); Round 3: EXP-U37 (14 Dec, done: six hardening findings); EXP-U37-ver (running since 15 Dec 00:42 UTC) | not run because the lab was too slow: client sync against a stand-in server, export to a USB drive, probes from sd-admin, the finding 01 revert arm, the finding 04 patched arm, the two-submission preload comparison, sdw-updater as a GUI run | EXP-U58 |
| 86 | Friends and community tools | shared-folders (Rudd-O) | covered | covered | bare metal | K1b-e2e-community-kits (12 Dec); advisory 56; proof `Rudd-O__qubes-shared-folders__symlink-escape` | none new | - |
| 87 | Friends and community tools | The other community tools in the lab (34 repositories: qusal, shaker, qubes-pass, qubes-keepass, wyng, liteqube, split-dm-crypt, quBSD, TFC and others) | covered | covered | source with tests; several live | ledgers c1, c2, c3; L3b-community-misc, L3c-community-13 (12 Dec); advisories 54 to 57, 62, 64 | none new | - |
| 88 | Friends and community tools | qubes-mcp (Summit talk) | uncovered | covered | bare metal (perf3bm, then perf2bm for the verifier), three arms for all five findings; live policy matrix; 60 random live calls | tracker and lane search: no mention; not in `/srv/qubes-lab/repos` or `community-repos`; Round 3: EXP-U43, EXP-U43-ver, EXP-U43-XFAM (14 Dec: 01, 02 and 04 `sec:low`, 03 and 05 `bug:low`; three issue items queued) | none new | - |
| 89 | Friends and community tools | RF Swift, the Terraform provider, qubes-air, unman's qubes-task repository | uncovered | covered | all four tools read; the qubes-air bypass in three arms on bare metal with the shipped v0.2.3 binaries over mTLS | tracker and lane search: no mention of any (the key name "3isec" appears only in the shaker audit); Round 3: EXP-U52, EXP-U52-ver, EXP-U52-XFAM (14 Dec: qubes-salt-config `sec:mid`, qubes-air `sec:low`, the rest `bug:low`) | cloud (Proxmox) and remote-agent paths mocked; RF Swift radio streaming read only | - |
| 90 | Documentation and guides | Official documentation recipes | partly | covered | every remaining boundary-touching page run as written on a nested 4.3.2; six patches build with Sphinx | EXP-U28 (13 Dec); Round 3: EXP-U51, EXP-U51-ver (14 Dec); EXP-U28-ver (14 Dec: six findings, five doc PRs); EXP-U48 (the AEM page) | some pages only read under host load (template pages, desktops, mount-from-other-os) | - |
| 91 | Documentation and guides | Forum guides on networks and VPNs | covered | covered | live traces and models | ledger e5 (23 topics); advisories 03/01 to 03/03 | none new | - |
| 92 | Documentation and guides | Forum guides that change dom0 | partly | covered | guides ranked 11 to 31 read (the ten most viewed were run live by EXP-U30) | EXP-U30 (13 Dec); Round 3: EXP-U51 (14 Dec: findings 05, 07 and 08, tracker only) | guides ranked 32 and lower are unread (under 11,000 views each) | - |
| 93 | User-reported issues | User-reported bugs in Salt, Ansible, input proxy, CTAP, split-gpg, video companion and fwupd (lanes IF11 and IF12 of the 13 Dec plan) | uncovered | tracker-only | none | no `IF11` or `IF12` directory under `completion-20261212`; no claim by either in `ISSUE-FIX-CLAIMS.txt` (EXP-U17-ver took qubes-issues#9279); Round 3: user decision of 14 Dec: non-security submissions stopped | out of scope for lanes: tracker notes only | none (tracker-only) |
| 94 | Friends and community tools | Community guest templates from qubes-bsd-guests (OpenBSD 8.0 drop 1): template package to dom0, net qube to the guest, qrexec services ported to the guest | (new) | partly | release signatures and package checked; static image review; live install in a standing nested lab; the verifier re-ran on bare metal (perf3bm) | Round 3: EXP-U54-BSD-GUESTS, EXP-U54-BSD-GUESTS-ver (14 Dec: U54-01, missing base errata, confirmed `sec:mid` on OpenBSD's own errata grounds; the rest `bug:low`; one item queued and held) | clipboard, audio and USB attach never exercised live (the `qvhci` race is source and disassembly only); the project's Redox release, signed by the same key, never opened | EXP-U66 |
| 95 | Hypervisor and virtual hardware | R4.4 hypervisor: Xen code that changed from 4.19.6 to 4.22.0 and that a guest or stub domain can reach (HVM, PVH and PV paths, emulator, MSR and CPUID policy, p2m, grant tables, event channels) | (new) | uncovered | XSA and patch-queue mapping only | EXP-U16 (Qubes patch queue on main); N1-xen-fresh (XSA mapping, `dev-qubes` branch); EXP-U34 (the R4.4 lab runs `xen-hypervisor-4.22.0-1.18`); EXP-U39 (the 15 MSI and IOMMU files compared against staging) | 3,039 upstream commits between RELEASE-4.19.6 and RELEASE-4.22.0; on the x86 and common paths listed in EXP-U56 about 10,800 lines added and 7,100 removed, never read against the Qubes threat model | EXP-U56 |
| 96 | Core control plane | dom0 side of `qubes-vm-update` and the Qubes Update tool: progress, status and output lines from the qubes being updated (templates, StandaloneVMs) into dom0's terminal, logs and GUI | (new) | partly | source for parts | EXP-U1 (12 Dec: only `vmupdate/qube_connection.py` read; `update_manager.py`, `vmupdate.py` and the agent not); EXP-U14 (13 Dec: `qui/updater/*` read); `audit/tcb/historical-qsb-gap-components.md` Finding 06; EXP-U37 finding 05 (SecureDrop's updater crashes on `inf` and `nan` progress that comes from qubes); EXP-U51 finding 06 (restart behaviour, qubes-issues#9449) | no run against a qube that sends hostile output: `qube_connection.py` turns progress lines into numbers with `float()`, which accepts `inf` and `nan`, and whether qube output is filtered before dom0 prints or logs it is unverified (1,972 lines in `vmupdate/` on main `f2120f69`) | EXP-U62 |

## 2. Ranked lane briefs (EXP-U55 to EXP-U66)

Ranked by expected security value for real Qubes users: whether the code ships today or lands in R4.4, default reachability, how realistic the attacker is under the Qubes threat model, and whether the result checks a claim we already made in public. Rank 1 (EXP-U55) is a guest-to-Xen candidate in a default configuration on the shipped R4.3.2; rank 2 (EXP-U56) is the largest unread hypervisor code R4.4 will ship; rank 3 (EXP-U57) checks numbers we already posted. EXP-U60 is time-bound: start it at 12:00 UTC whatever its rank. Every brief also exists as a self-contained file under `briefs/`, with the standard lane rules included.

### 2.1 Ranking summary

| Rank | Lane | Title | Table rows | Finder (or lane) model | Verifier or second family | Hosts | Effort | Depends on |
|---:|---|---|---|---|---|---|---|---|
| 1 | `EXP-U55` | Xen MSI-X descriptor lifetime and stale table entry, driven by an HVM qube with a device | 3 | Gemini 4 Neon | Claude Opus 5.5 | aws3 or aws4 nested Xen; bare metal only with a spare MSI-X function | 8 to 10 h | nothing |
| 2 | `EXP-U56` | Xen 4.20 to 4.22: the guest-reachable code R4.4 will ship | 95, 1, 32 | Claude Opus 5.5 | Gemini 4 Neon | aws2; aws3/aws4 fuzzing; aws3 XTF; aws4 R4.4 overlay | 14 to 18 h (two lanes) | nothing |
| 3 | `EXP-U57` | CPU side channels: independent check of the numbers posted on qubes-issues#11369 | 5 | Claude Opus 5.5 (verifier) | Gemini 4 Neon if the finder was Anthropic | perf3bm (perf2bm), aws2 | 6 to 8 h | finder's model looked up first |
| 4 | `EXP-U58` | SecureDrop Workstation: the data paths a hostile server or submission uses | 85 | Gemini 4 Neon | Claude Opus 5.5 | private lab on aws4 or aws3 (24 GiB) | 9 to 12 h | read EXP-U37-ver first |
| 5 | `EXP-U59` | Net and firewall qubes on minimal and Whonix templates under traffic and failure | 69, 47, 48, 51 | Gemini 4 Neon | Claude Opus 5.5 | perf2bm; a standing lab with Whonix | 6 to 8 h | nothing |
| 6 | `EXP-U60` | The eight Xen advisories published on 15 Dec: affected and patched? | 4 | Claude Opus 5.5 | Gemini 4 Neon | aws2; perf3bm and aws4 read only | 2 to 4 h | 12:00 UTC on 15 Dec |
| 7 | `EXP-U61` | Ansible collection: finish the verification of EXP-U45's two security findings | 63, 62, 81 | Claude Opus 5.5 (verifier) | GPT 6.3 Astra fallback | nested lab or perf3bm | 5 to 7 h | only if EXP-U45-ver leaves items open |
| 8 | `EXP-U62` | dom0's qubes-vm-update and the Update tool: what an updated qube can send into dom0 | 96, 27, 35 | Gemini 4 Neon | Claude Opus 5.5 | aws2; perf2bm (display lock) | 5 to 7 h | nothing |
| 9 | `EXP-U63` | R4.4 features on main: independent live re-run of EXP-U36's findings | 33, 30 | Claude Opus 5.5 (verifier) | GPT 6.3 Astra for 01 and 02 | aws4 R4.4 overlay | 5 to 7 h | nothing |
| 10 | `EXP-U64` | coreboot and Dasharo on an emulated q35 board with swtpm | 58, 56, 57 | Gemini 4 Neon | Claude Opus 5.5 | aws3 or aws4 QEMU and swtpm; aws2 builds | 8 to 10 h | nothing |
| 11 | `EXP-U65` | KDE Plasma in dom0 with qube windows | 38, 17, 37 | Claude Opus 5.5 | Gemini 4 Neon | private lab on aws4 or aws3 | 5 to 7 h | nothing |
| 12 | `EXP-U66` | qubes-bsd-guests beyond OpenBSD drop 1 | 94 | Gemini 4 Neon | Claude Opus 5.5 | standing lab (e2e1) | 4 to 6 h | check the project's releases first |

Model choice in short: each finder runs on Gemini 4 Neon or Claude Opus 5.5 and its verifier on the other family, six of each way. Gemini takes the finder side where Anthropic models declined turns in round 3 (hypervisor race work, firmware builds) or where it wrote the scripts being extended; Opus takes it where careful line-by-line reading matters most or where it wrote the earlier tooling. Three briefs are verification lanes (EXP-U57, U61, U63); their model is chosen against the family that did the work being checked, measured from the transcripts. Claude Fable 5.2 is unavailable, so no brief needs it to start; lanes that need a submitted patch leave a `PATCH-SPEC.md` for a later Fable writer. A refusal fallback that moves a lane's turns to the other family breaks the pairing, so each verifier checks the finder's transcript first.

### 2.2 Parallel schedule and host capacity

At about 01:55 UTC on 15 Dec, `lab-capacity.sh 16` answered `CAPACITY OK` on both aws3 (4/5 private labs, load 3.2) and aws4 (4/5, load 1.4): one private-lab slot each. perf2bm and perf3bm (bare metal, KSM off) take `/root/e2e/LOCK` for dom0 or boot changes and `/root/e2e/LOCK.display` for tests on their display. Two Opus verifier lanes are running on aws2 (EXP-U37-ver, EXP-U45-ver) and may use perf hosts.

| Wave | Lanes that can run together | Hosts and locks |
|---|---|---|
| Wave 1 (now) | EXP-U55, EXP-U56 (source review and fuzzing), EXP-U57, EXP-U58, EXP-U59 | aws3's slot to EXP-U55 (nested Xen), aws4's slot to EXP-U58 (24 GiB); EXP-U56 reads on aws2 and fuzzes on whichever KVM host has CPU (capacity check); EXP-U57 holds perf3bm for its reboots; EXP-U59 uses perf2bm and a standing Whonix lab |
| Timed | EXP-U60 at 12:00 UTC | read only; runs next to anything |
| Wave 2 (as slots free) | EXP-U62, EXP-U63, EXP-U64, EXP-U65, EXP-U66, the live part of EXP-U56, and EXP-U61 if needed | EXP-U62 on perf2bm with the display lock (beside or after EXP-U59); EXP-U63 and the EXP-U56 live part on aws4's R4.4 overlay (the base image is on aws4); EXP-U64 on aws3 after EXP-U55's lab; EXP-U65 in the next free private-lab slot; EXP-U66 on a standing e2e1 lab; EXP-U61 on perf3bm after EXP-U57 or in a nested lab |
| After each finder | the verifier lane named in its brief (`EXP-U<NN>-ver`) | same hosts; the verifier writes its own scripts |

### 2.3 Common rules for EXP-U55 to EXP-U66

Every standalone brief carries the same "Standard lane rules" section: the standing rules files, the claim bar and evidence tiers, the duplicate check, the non-security stop and the four security grounds, the writing skills and style check, the Gemini writing limits and the model record, no posting and no subagents, host capacity and locks, and the lane outputs with STATUS written last. They replace the 14 Dec rules where those named old paths (`/home/user/AGENTS.md`, rules on aws only).

### 2.4 Full lane briefs

#### EXP-U55: Xen MSI-X: the descriptor freed without RCU and the stale table entry, driven by an HVM qube that owns a device

| Field | Value |
|---|---|
| Rank | 1 |
| Coverage table rows | 3 |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | aws3 or aws4 (nested Xen 4.19.6-7 debug and release builds with emulated VT-d, rebuilt from `EXP-U39-ver/logs/lab/`), aws2 (builds), perf3bm or perf2bm for one unassisted bare-metal run only if a spare MSI-X function exists |
| Effort | 8 to 10 hours |
| Depends on | nothing |
| Can run in parallel with | EXP-U56, EXP-U58, EXP-U60; its bare-metal step must not overlap EXP-U57 on the same host |

##### Why it matters

In a default install, sys-net and sys-usb are HVM qubes that own real PCI devices, a network card and a USB controller, and most of those devices use MSI-X. The Qubes threat model expects a net or USB qube to be compromised. The boundary that has to hold is guest to Xen.

EXP-U39 (14 Dec) read Xen's MSI, MSI-X and IOMMU code line by line and found 11 bugs. Its verifier dropped every security tag: ten need a compromised stub domain and end in a host crash, or showed no effect on other qubes. The verifier singled out one item: EXP-U39-08. `msi_free_irq()` unlinks and frees a `struct msi_desc` without RCU (`xen/arch/x86/msi.c:564-565` as EXP-U39-ver cites it), while the HVM MSI-X handlers walk `pdev->msi_list` under `msixtbl_rcu_lock` only (`xen/arch/x86/hvm/vmsi.c:216`). An HVM qube that owns an MSI-X device can drive both sides by itself: one vCPU toggles MSI-X so that its device model unmaps the interrupt, another reads the MSI-X table. No stub-domain compromise is needed. Stock Xen survived 15,000 stub-domain map and unmap cycles and 2,900 guest-driven toggles in a nested lab, so the claim bar is not met. EXP-U39-ver: "Of the 11 findings, this is the only one that deserves more work. A run with a widened race window would show whether a crash follows, and anything beyond a crash would need evidence of memory reuse."

EXP-U39-09 is the second open item. `deassign_device()` leaves a stale `msixtbl_entry` that `msixtbl_find_entry()` doesn't check against the current owner. The finder's two-guest run never created the second guest ("invalid domain identifier"), so whether the device's next owner hits the old entry was never shown. Moving a device between qubes is ordinary: a NIC given to another net qube, a USB controller after a sys-usb restart.

##### Already covered (read first, don't repeat)

- `R/EXP-U39/finding-08/` (report, `poc/h3full-stock-dbg.log`, `h3full-stock-rel.log`, `h3b-stock-dbg.log` and the patched runs) and `R/EXP-U39/finding-09/` (`poc/c10v2-stock-dbg.log`).
- `R/EXP-U39-ver/SUMMARY.md`, `tracker-notes.md`, `logs/verifier/` (staging re-check at `8deb1ca947a0`, finder log extracts) and `logs/lab/` (the scripts that build Xen 4.19.6-7 debug and release with a baked dom0 image and XTF probes).
- H3-xen-boundary (12 Dec): patch `04-msix-desc-rcu`, verified end to end on nested VT-d by EXP-U39 (`R/EXP-U39/proof-for-publish/xenproject__xen__h3-msix-desc-rcu-nested-vtd/`).
- EXP-U18 (live PCI attach and detach on emulated VT-d) and EXP-U41 (VF MSI-X and per-VF IOMMU context).

##### Scope

1. Xen 4.19.6-7 as shipped (`xen-hypervisor-4.19.6-7.fc41`; `QubesOS/qubes-vmm-xen` `release4.3` `9a0e6ec3`) and upstream `staging` (fetch again; `8deb1ca947a0` on 14 Dec): `xen/arch/x86/msi.c` (`msi_free_irq`, `__pci_disable_msix`, `msix_capability_init`), `xen/arch/x86/hvm/vmsi.c` (`msixtbl_addr_to_desc`, `msixtbl_find_entry`, `msixtbl_read`, `msixtbl_write`, `msixtbl_pt_register`, `msixtbl_pt_unregister`), `xen/drivers/passthrough/pci.c` (`deassign_device`), and the unmap paths in `xen/arch/x86/irq.c`.
2. The path from a guest's config-space write to `PHYSDEVOP_unmap_pirq` and `XEN_DOMCTL_unbind_pt_irq` in the stubdomain's QEMU 9.0.2 (`hw/xen/xen_pt_msi.c` with the Qubes patches in `qubes-vmm-xen-stubdom-linux` `release4.3` `45b6b868`).
3. The same functions in Xen 4.22.0 (R4.4), for the result table.

##### Method

1. Write down the guest-only sequence on R4.3.2: which config-space writes make the stubdomain's QEMU unmap and unbind the interrupt, and which MMIO accesses enter `msixtbl_read` or `msixtbl_write` at the same time. Confirm it with a trace in the nested lab (`xl dmesg` with `iommu=debug`, the stubdomain console).
2. Assisted arm, labelled as such: a debug Xen with a short delay injected between `list_del()` and `xfree()` in `msi_free_irq()` (test-only patch). Run the guest-only sequence from a throwaway HVM with an emulated MSI-X device (`e1000e` or `igb`) under emulated VT-d. Record whether the reader touches the freed descriptor (list poison, `ASSERT`, page fault, or a read of a poisoned field). Then the same with the H3 fix, then with the fix reverted.
3. Unassisted arm: stock release and debug builds, the same guest-only sequence, a fixed time budget, in the nested lab. If a spare MSI-X function exists on perf3bm or perf2bm (check `lspci` and `qvm-pci` under `/root/e2e/LOCK`; never take dom0's own NIC or USB controller), repeat on bare metal with KSM off. A race result from a KSM-on nested host is not evidence that the race can't be hit.
4. EXP-U39-09: assign the device to throwaway HVM A, enable MSI-X, deassign it, assign it to HVM B. Check from B's side and with `xl debug-keys M` and `Q` whether B's MSI-X table accesses resolve through A's stale entry. Three arms with EXP-U39's fix for 09.
5. Normal use with each fix: passthrough networking with MSI-X, repeated assign and deassign, a sys-net restart.

##### Expected proof

For 08: the assisted arm's three logs (stock, fixed, reverted) and the unassisted runs with their time budget, each with boot_id and KSM state. A security claim needs an effect on stock Xen, or clear evidence that freed memory is read after reuse. A host crash caused by a guest is DoS, which our rules count as non-security unless it reaches another qube's data. For 09: the two-guest run in three arms.

If either item meets the bar: a proof folder `proof-for-publish/xenproject__xen__msix-desc-lifetime/` and a plain bug-report text for xen-devel with the four security grounds first. Xen takes bug reports from us, not patches (Stefano Stabellini on xen-devel, 15 Dec). Otherwise tracker notes.

##### Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. Gemini ran EXP-U39 and wrote the lab scripts this lane extends. Opus did EXP-U39-ver's source re-check and knows where the finder's runs fell short. Anthropic models declined turns on hypervisor race work in round 3 (EXP-U39-ver, EXP-U31), and a declined Opus turn falls back to Gemini, which would put both sides on one family. With Gemini as the finder, a fallback in the finder lane stays in its own family. If the verifier's transcript shows Gemini answering its turns, those parts need another Anthropic pass.

Standalone brief file: `briefs/EXP-U55.md` (includes the standard lane rules).

---

#### EXP-U56: Xen 4.20 to 4.22: the guest-reachable code that R4.4 will ship

| Field | Value |
|---|---|
| Rank | 2 |
| Coverage table rows | 95 (new), 1, 32 |
| Finder model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Verifier model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Hosts | aws2 (clones, diffs, builds), aws3 or aws4 for the fuzzing campaigns (capacity check first), aws3 nested Xen 4.22.0 for XTF, aws4 overlay of the R4.4 base image `/srv/e2e/base/base-r44dev-20261214.qcow2` (16 GiB) for live checks |
| Effort | 14 to 18 hours; can be split into EXP-U56a and EXP-U56b (see Scope) that run in parallel |
| Depends on | nothing (the R4.4 base image from EXP-U34 exists) |
| Can run in parallel with | EXP-U55, EXP-U57, EXP-U58; its live part shares aws4 with EXP-U58, EXP-U63 and EXP-U65 |

##### Why it matters

R4.4 will ship Xen 4.22 or later; the development repository already has `xen-hypervisor-4.22.0-1.18`. From then on every qube's boundary to the hypervisor runs on code that changed in 3,039 upstream commits since 4.19.6, the version R4.3.2 ships. The audit read 4.19 line by line (ledgers s1 and s1b, then EXP-U39 for MSI and IOMMU). For R4.4 it checked only the Qubes patch queue (EXP-U16), the XSA mapping (N1-xen-fresh, EXP-U24, EXP-U34) and the 15 MSI and IOMMU files EXP-U39 compared against staging. Nobody read the rest of the new upstream code against the Qubes threat model.

The attacker is any qube, HVM or PVH, and a stub domain that a compromised HVM qube controls. The boundary is guest to Xen. Bugs found now can be fixed upstream before R4.4 reaches users.

##### Already covered (read first, don't repeat)

- Ledgers s1 and s1b and `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md` (4.19 line by line); EXP-U4, EXP-U4-xen-e2e, EXP-U19, EXP-U19-ver, EXP-U26 (guest and stub-domain gates on shipped 4.19).
- EXP-U39 and EXP-U39-ver: the 15 MSI, MSI-X and IOMMU files at 4.19.6 and staging `fd1959f8f6f5`. Don't re-read those files.
- EXP-U16: the Qubes patch queue on `main` (`qubes-vmm-xen` `9b0525df`, 64 spec patches). N1-xen-fresh: XSA mapping and the `dev-qubes` branch. EXP-U34: the R4.4 lab, and XSA-524, 525, 535 and 543 missing from `rdevel`'s 4.22.0-1.18.

##### Scope

`RELEASE-4.19.6..RELEASE-4.22.0` of upstream Xen, limited to code built with the Qubes `main` configuration (`qubes-vmm-xen` `main`, the `config` used by the spec) and reachable from a guest or a stub domain, plus `stable-4.22` after 4.22.0 (what `rdevel` lacks). Measured on 15 Dec in an existing clone:

| Path | Lines added / removed |
|---|---|
| `xen/arch/x86/hvm` (with `vmx`, `svm`, `viridian`) | +2,378 / -1,555 (`svm` alone +1,064 / -494) |
| `xen/arch/x86/traps.c` | +907 / -529 |
| `xen/arch/x86/cpu` | +1,442 / -1,405 |
| `xen/arch/x86/mm` | +1,199 / -1,020 |
| `xen/arch/x86/x86_emulate` | +265 / -337 |
| `xen/arch/x86/domain.c`, `msr.c`, `cpuid.c`, `spec_ctrl.c`, `pv/`, `physdev.c`, `domctl.c` | +1,292 / -698 |
| `xen/common/domain.c`, `memory.c`, `event_channel.c`, `grant_table.c`, `sched/`, `domctl.c`, `vm_event.c` | +1,118 / -406 |
| `xen/drivers/passthrough` (EXP-U39's files included in the count), `xen/drivers/vpci` | +2,160 / -1,159 in total; vPCI is used by PVH dom0, which Qubes doesn't run: check whether any domU path reaches it |

Split for two lanes: EXP-U56a takes `arch/x86/hvm` (VMX, SVM, viridian, vLAPIC, emulation glue), `x86_emulate`, `msr.c`, `cpuid.c`, `traps.c` and `cpu/`. EXP-U56b takes `pv/`, `mm/` (p2m, shadow, HAP), the common code, and passthrough outside EXP-U39's files.

##### Method

1. Build the file and function list from the configuration Qubes uses and map each changed function to its entry points: hypercalls, VM exits, emulated instructions, MSR and CPUID intercepts, I/O ports and MMIO handlers. Note for each new feature whether it is on by default with Qubes' settings.
2. Read the changed guest-reachable functions line by line, newest features first. For each candidate, check `staging` (fixed upstream since?) and the XSA list.
3. Fuzz with Xen's own harnesses under `tools/fuzz/` (the x86 instruction emulator and, if present in both versions, the CPU policy fuzzer) built with libFuzzer and ASan for 4.19.6 and 4.22.0: 6 hours each on 8 cores; triage every crash against both versions.
4. Run the XTF suite on nested Xen 4.22.0 (built as `rdevel` builds it) and on 4.19.6-7, compare, and add a small XTF test (benign probe) for each candidate.
5. Re-run each candidate from a throwaway qube on the R4.4 overlay: stock, patched, reverted.

##### Expected proof

A per-file verdict table in `covered-clean.md` (read, guard that holds, line), fuzz statistics, the XTF comparison, and for each finding three arms with boot_id. A finding that meets the claim bar gets a proof folder and a bug-report text for xen-devel or security@xenproject.org as the Xen security policy directs, without a patch (Stefano Stabellini, 15 Dec), four grounds first. A bug already fixed in `staging` or `stable-4.22` becomes a note that `rdevel` needs that fix (no XSA-pull PRs on `qubes-vmm-xen` `main`: maintainers' request in #229 and #230).

##### Recommended models

Finder Claude Opus 5.5, verifier Gemini 4 Neon. The work is a long source review where precision per line matters, and Opus did the most careful Xen source re-checks in round 3 (EXP-U39-ver, EXP-U49-ver). Gemini re-runs every live, XTF and fuzz result independently. If Opus declines turns and the Gemini fallback answers part of the finder work, those parts need an Anthropic verifier: check the finder's transcript before the verification starts.

Standalone brief file: `briefs/EXP-U56.md` (includes the standard lane rules).

---

#### EXP-U57: CPU side channels: an independent check of the numbers we posted on qubes-issues#11369

| Field | Value |
|---|---|
| Rank | 3 |
| Coverage table rows | 5 |
| Lane model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Second family | the lane itself is the verifier; a new finding it makes gets a check by the other family |
| Hosts | perf3bm (bare metal, KSM off; one-shot boots with GRUB `next_entry` under `/root/e2e/LOCK`), perf2bm for a second machine if needed, aws2 (Xen 4.19.6 and 4.22.0 sources), aws3 nested only for the 4.22 topology boot |
| Effort | 6 to 8 hours |
| Depends on | nothing |
| Can run in parallel with | EXP-U56, EXP-U58, EXP-U60; not at the same time as another lane's reboot or lock on the same bare-metal host (EXP-U55's bare-metal step, EXP-U59, EXP-U61, EXP-U62) |

##### Why it matters

EXP-11369-SIDECHAN (14 Dec) measured four items of qubes-issues#11369 on bare metal, and a judge posted the numbers as our comment on that issue (comment 7690500383; proof `proofs/QubesOS__qubes-issues__11369-xen-mitigations/README.md` at tracker `99b92ef5`). No verifier lane ever ran. The judge checked every number against the raw logs, which shows the logs match the comment, not that the measurements are right.

Two results bear on Qubes defaults. First, with lazy FPU a qube could see another qube's YMM activity through `XGETBV(1)`: 64 of 64 bits of a covert message at 20 bit/s, and 20 of 20 correct calls on whether the other qube ran AVX2 or OpenSSL SHA-512 code. Stock Xen turns eager FPU on for Intel Family 6, but by `should_use_eager_fpu()` not for AMD Family 25 or non-Family-6 Intel, so stock R4.3.2 on such AMD machines would be exposed. Second, on Rocket Lake the HWP frequency channel crossed cores at 5 bit/s even with `cpufreq=hwp:hdc=no`, and closed only with EPP 0 or a fixed P-state.

The attacker is a qube that shares a CPU core (lazy FPU) or a package (HWP) with a victim qube. The boundary is cross-qube confidentiality through microarchitectural state. The XINUSE result is an activity signal, not data, and the HWP result is a covert channel between cooperating qubes, which the Qubes threat model treats differently from a side channel against a victim.

##### Already covered (read first, don't repeat)

- `R/EXP-11369-SIDECHAN/` (`SUMMARY.md`, `comment-11369.md`, `logs/`, `nested/`, `proof/`, `src/`) and `R/JQ-11369/` (the judgement).
- `audit/tcb/novel-microarchitectural-flaws-qubes-xen.md` (second pass, no security impact shown); EXP-U24 (13 Dec: `smt=off`, no mitigation switched off except the documented `ept=exec-sp`).

##### Scope

1. The four items as posted: lazy FPU (`spec-ctrl=eager-fpu`), Intel HWP and HDC (`cpufreq=hwp`, EPP), `spec-ctrl=lock-harden` overhead, and CPUID leaf 0x1F topology.
2. Xen 4.19.6 and 4.22.0: `xen/arch/x86/spec_ctrl.c` (`should_use_eager_fpu()`), `vcpu_restore_fpu_nonlazy()` and the XSAVE code, `xen/arch/x86/acpi/cpufreq/hwp.c`, and `detect_extended_topology()` in `xen/arch/x86/cpu/common.c`. The Xen command line Qubes installs by default.

##### Method

1. Read the decision code in both versions and write down which CPUs get lazy FPU by default on R4.3.2 and on R4.4.
2. Write your own probes from the proof README's description, not from the finder's binaries, and compare with the finder's only afterwards. Use benign data only.
3. Lazy FPU on perf3bm in three arms: stock (eager), one boot with `spec-ctrl=eager-fpu=0`, stock again. Covert and passive cases, two throwaway qubes pinned to one pCPU.
4. HWP with `smt=off` and the two qubes on separate cores: stock EPP 128, `xenpm set-cpufreq-cppc performance`, back to stock.
5. Lock-hardening overhead: repeated runs, report the spread, not only the mean.
6. Leaf 0x1F: read 4.22.0; boot it on a nested multi-die topology only if that is cheap.
7. Compare each of your numbers with the posted comment and list every difference.

##### Expected proof

A verdict table (item, confirmed, corrected or refuted, your number next to the posted one), with logs, boot_ids and KSM state. If a posted number doesn't hold, write a corrected text for our own comment and queue it as an in-place edit (the kind EXP-11352-ORDER used): a wrong public claim of ours is a correction we owe. The text is written by a Claude model. Say plainly what needs hardware we don't have: bare-metal AMD Zen (where lazy FPU is the default) and an Intel 12th to 15th generation hybrid CPU.

##### Recommended models

This is a verification lane: Claude Opus 5.5 runs it. The finder's model is not recorded: there is no EXP-11369-SIDECHAN transcript on aws2 and its lane dir names no model. The judge that checked and posted the numbers ran on Gemini 4 Neon after Opus declined its intake. Before dispatch, the orchestrator should look up the finder's transcript; if the finder ran on Anthropic, run this lane on Gemini 4 Neon instead.

Standalone brief file: `briefs/EXP-U57.md` (includes the standard lane rules).

---

#### EXP-U58: SecureDrop Workstation: the data paths a hostile server or submission uses

| Field | Value |
|---|---|
| Rank | 4 |
| Coverage table rows | 85 |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | a private nested lab `u58` on aws4 or aws3 (24 GiB, 8 vCPUs; capacity check first), aws2 for the stand-in server and harnesses |
| Effort | 9 to 12 hours |
| Depends on | read EXP-U37-ver's SUMMARY.md first if it has finished (running since 15 Dec 00:42 UTC) |
| Can run in parallel with | EXP-U55, EXP-U56, EXP-U57, EXP-U60; one aws4 lab slot at a time with EXP-U63 and EXP-U65 |

##### Why it matters

SecureDrop Workstation is used by journalists who receive files from sources. Its design assumes the SecureDrop server and the network can be hostile: sd-proxy talks to the server, sd-app stores and decrypts submissions, sd-viewer disposables open them, and sd-devices exports them to USB. EXP-U37 (14 Dec) installed it in a nested lab and checked the whole installed policy and five attacker positions, but the lab was too slow for the paths a hostile server, submission or USB device actually uses. Those runs were not completed, so nothing is claimed for them.

The attackers are a compromised SecureDrop server or a network position (API responses, submission files), a malicious submission, and a malicious USB device at export. The boundaries are server to sd-proxy to sd-app (database, the pinned source key), submission file to sd-viewer, and sd-app to sd-devices to USB.

##### Already covered (read first, don't repeat)

- `R/EXP-U37/` (`SUMMARY.md`, findings 01 to 06, `covered-clean.md`, `policy-matrix/`, `live-logs/`, `scripts/`): the policy matrix, the five attacker positions, vm-config, preloaded viewers, the USB attach daemon, logging, Salt staging, the dom0 updater and the Inbox database.
- EXP-U37-ver (running): it verifies findings 01 to 06. Don't repeat that work.
- Ledger c1 (9 Dec), sub-v3 (11 Dec), advisory 55, proof `freedomofpress__securedrop-workstation__2071`.

##### Scope

The seven items EXP-U37 could not finish, on fresh `main` heads (EXP-U37 used securedrop-workstation `b7f8edbd55` and securedrop-client `72630be6f5`):

1. Client sync against a stand-in server: sd-app to sd-proxy to a mock Journalist API (the project's own test fixtures where possible).
2. Export of a real file to a USB drive through sd-devices (securedrop-export).
3. Probes from sd-admin.
4. The revert arm of finding 01.
5. The patched arm of finding 04 (composite USB device).
6. The two-submission preload comparison (does a preloaded viewer ever hold one submission when it opens another?).
7. sdw-updater as a GUI run.

##### Method

1. Provision as EXP-U37 did (`make dev-all` as the dom0 user), on a lab with more headroom: 24 GiB and 8 vCPUs, and a host load under 10 when the run starts.
2. Sync with hostile responses from the stand-in server: oversized JSON, path-like file names, many sources, malformed encrypted blobs, a source deleted and re-added with a new key (the finding 06 path). Check where sd-app writes each file and that sd-viewer receives only the file it should.
3. Export to an emulated USB drive (QEMU `usb-storage` through sys-usb to sd-devices) with the encryption formats the project supports; then a composite device for finding 04's patched arm.
4. Run the sd-admin probes, the preload comparison and the sdw-updater GUI run, and finding 01's revert arm.

##### Expected proof

For each item: what ran, the result, logs with boot_id. Three arms for any fix. Non-security results become tracker notes. A security finding gets its four grounds; the project's `SECURITY.md` asks for private reports to security@freedom.press, which conflicts with our public-research rule, so the orchestrator decides the route. The lane only prepares the proof folder.

##### Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. EXP-U37 itself ran on both families (Opus 5.5 and Gemini 4 Neon and Carbon) and EXP-U37-ver runs on Opus, so independence here comes from fresh scripts and a fresh lab. A Gemini finder writes the new runs, and Opus, which knows the EXP-U37 code paths, checks them.

Standalone brief file: `briefs/EXP-U58.md` (includes the standard lane rules).

---

#### EXP-U59: Net and firewall qubes on minimal and Whonix templates: do client rules hold under traffic and failure

| Field | Value |
|---|---|
| Rank | 5 |
| Coverage table rows | 69, with 47, 48 and 51 |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | perf2bm (bare metal, KSM off; throwaway uplink, firewall and client qubes, templates installed for the lane and removed after), a standing nested lab that has Whonix installed (aws4 lab1 or e2e1 lab2/lab3) for the sys-whonix part |
| Effort | 6 to 8 hours |
| Depends on | nothing |
| Can run in parallel with | EXP-U55, EXP-U56, EXP-U58, EXP-U60; shares perf2bm with EXP-U62 (different lock) and must not overlap EXP-U57's reboots there |

##### Why it matters

The documentation explains how to build service qubes such as sys-net and sys-firewall from minimal templates, and many users do. Whonix users route their anon qubes through sys-whonix. A firewall qube that forwards traffic its clients' rules forbid, or forwards before its rules are loaded, leaks.

EXP-U40 (14 Dec) built firewall qubes from fedora-44-minimal and debian-13-minimal with exactly the packages the documentation names. `qubes-firewall`, `qubes-iptables` and `qubes-network` came up and the client tables were loaded, but the traffic check was inconclusive: the uplink saw no packet from the client in either run, allowed ones included. The failure cases were measured on full templates only: EXP-U27-02 (forwarding while `qubes-firewall` failed to start: fedora-44-xfce, and debian-13-xfce in EXP-U40) and EXP-11352-ORDER (start-up and shutdown order, 77 bare-metal runs). The Whonix 18 templates were never inventoried (EXP-U7 noted it; EXP-U40 left them out of scope).

The attacker is a compromised client qube; for Whonix, a compromised anon qube that tries to reach the network without Tor. The boundary is client to firewall qube to uplink.

##### Already covered (read first, don't repeat)

- `R/EXP-U40/` (`minimal-templates.md`, `net-counts.md`, `difference-tables.md`, `reruns/net/`, `lab/`) and `R/EXP-U40-ver/`.
- EXP-U6 (ruleset walk, EXP-U6-01), EXP-U27 and EXP-U27-ver (02 is part of qubes-issues#2248), EXP-11352-ORDER and EXP-11352-ORDER-ver (`ANSWER.md`, the 18 cases), L4-e2e-net, IF5.
- Whonix: ledgers s8, e1, e2; EXP-U15 and EXP-U15-ver; L5b.

##### Scope

1. Firewall and net qubes from fedora-44-minimal and debian-13-minimal with only the packages `minimal-templates.rst` names (`qubes-core-agent-networking`, plus `iproute` on Fedora); the units and nft rulesets of `qubes-core-agent-networking` at the shipped versions.
2. sys-whonix (whonix-gateway-18) as the firewall qube for whonix-workstation-18 qubes, with `whonix-firewall`.
3. Inventories of whonix-gateway-18 and whonix-workstation-18 in EXP-U40's difference-table format; debian-12-xfce and fedora-44-gnome if time allows.

##### Method

1. On perf2bm: an uplink qube running tcpdump, one firewall qube per template, a client with `qvm-firewall` rules (one allowed host and port, DNS, drop the rest). Start with a control: allowed traffic must show up in the uplink capture before any blocked count means anything. That is the gap that made EXP-U40's check inconclusive.
2. Steady state: allowed and blocked counts for TCP, UDP, ICMP and DNS, IPv4 and IPv6.
3. Failure cases from EXP-U27-02 and EXP-11352-ORDER on the minimal templates: `qubes-firewall` failing at start, a firewall-qube restart with clients connected, a client starting while its firewall qube boots, a forced shutdown.
4. Whonix on the standing lab: an anon qube sends clearnet TCP, UDP and DNS; count every packet that leaves sys-whonix that isn't Tor traffic, in steady state and with `qubes-firewall` or `whonix-firewall` failing at start.
5. Parity on whonix-workstation-18: EXP-U12-01 (`qvm-open-in-vm` runs `.desktop` files), listening sockets, mandatory access control, `drop_unsolicited_na` (EXP-U40-03).

##### Expected proof

Counts per case and template, with the captures and boot_ids. Three arms for any fix. A leak of traffic the client's rules forbid, or of Whonix traffic outside Tor, is a security finding with its four grounds. Parity differences without a leak become tracker notes.

##### Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. EXP-U40 and EXP-11352-ORDER were written by Opus. A Gemini finder writes fresh capture scripts instead of re-running the ones whose control failed, and Opus, which knows the earlier cases, verifies them.

Standalone brief file: `briefs/EXP-U59.md` (includes the standard lane rules).

---

#### EXP-U60: The eight Xen advisories published on 15 December: are R4.3.2 and R4.4 affected and patched

| Field | Value |
|---|---|
| Rank | 6 |
| Coverage table rows | 4 |
| Finder model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Verifier model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Hosts | aws2 (advisories from xenbits, the `qubes-vmm-xen` clones), perf3bm read only (installed and `security-testing` versions), the R4.4 base image on aws4 read only |
| Effort | 2 to 4 hours |
| Depends on | the advisories going public on 15 Dec at 12:00 UTC; drop this brief if the orchestrator's own re-check has already run |
| Can run in parallel with | everything else (read-only) |

##### Why it matters

XSA-533, 534 and 536 to 541 were under embargo until 15 Dec at 12:00 UTC. EXP-U24 mapped XSA-1 to 551 against the R4.3.2 build tree and left scripts for the re-check (`scripts/x3.py`, `scripts/lx2.py`). The 14 Dec plan said the orchestrator had scheduled that run, but on 15 Dec at 02:00 UTC no record of the job was found in the tracker's `ops/` files.

The attacker and boundary depend on each advisory; most Xen advisories are guest to hypervisor or guest to dom0 toolstack. Users are exposed until Qubes ships fixed packages, so the question is simply which advisories affect Qubes configurations and whether the shipped and testing packages carry the fixes.

##### Already covered (read first, don't repeat)

- `R/EXP-U24/` (XSA ledger, scripts), `R/EXP-U16/finding-01` (R4.4 `rdevel` lacks XSA-524, 525, 535 and 543), `R/EXP-U34/xsa/`, `R/N1-xen-fresh/` (XSA-542 and 548 to 551), `R/XEN-11325-CHECK/ANSWER.md` (14 Dec: `staging` `8deb1ca947a0`).

##### Scope

The eight advisories (https://xenbits.xen.org/xsa/); `QubesOS/qubes-vmm-xen` `release4.3` and `main` (fetch); the QSBs in `qubes-secpack` and the Qubes security pages; `xen-hypervisor` and `xen-libs` versions in `current` and `security-testing` for R4.3 and in `rdevel`; the Linux side for any advisory that names Linux drivers.

##### Method

1. Fetch the advisories and patches as soon as they are public. Run EXP-U24's scripts against both Qubes branches.
2. For each advisory: the affected Xen versions and configurations against what Qubes uses (PV, PVH, HVM, stub domains, the features enabled), whether the Qubes packages carry the fix, and whether a QSB covers it.
3. Re-check EXP-U16-01 on `rdevel`.
4. No exploit work. If an advisory affects R4.3 and no fixed package exists yet, write a tracker note; Qubes takes XSA fixes through its own process (no XSA-pull PRs on `main`: #229, #230).

##### Expected proof

One table: advisory, affected Qubes configurations, fixed in which package (or not yet), QSB. Tracker notes for gaps.

##### Recommended models

Finder Claude Opus 5.5, verifier Gemini 4 Neon. The work is reading advisories and patch trees, with little refusal risk. Gemini re-runs the applicability checks on its own.

Standalone brief file: `briefs/EXP-U60.md` (includes the standard lane rules).

---

#### EXP-U61: The qubesos Ansible collection: finish the verification of EXP-U45's two security findings

| Field | Value |
|---|---|
| Rank | 7 |
| Coverage table rows | 63, with 62 and 81 |
| Lane model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) as the verifier |
| Refusal fallback | GPT 6.3 Astra (`openai/gpt-6.3-astra`) for source-tier steps after a refusal, never a Google model |
| Hosts | a private nested lab on aws3 or aws4 for the restore run (a restore creates qubes), or perf3bm under `/root/e2e/LOCK` as EXP-U45 used it |
| Effort | 5 to 7 hours |
| Depends on | dispatch only if EXP-U45-ver (running again since 14 Dec 23:24 UTC) ends blocked or leaves finding 01 or 02 open; then start from its files |
| Can run in parallel with | EXP-U55, EXP-U56, EXP-U58, EXP-U59 |

##### Why it matters

EXP-U45 (14 Dec) found two security issues in Qubes' Ansible tooling. 01 (`sec:mid`, QubesOS/qubes-ansible): `QubesPlayExecutor._start_mgmt_disp_vm()` reuses any qube named `disp-mgmt-<target>` without checking that it is an internal, offline disposable, and the policy helper grants it `qubes.VMRootShell`. The proposed attacker is an untrusted backup restored in paranoid mode that carries a qube with that name; the next playbook run would then hand it root in the target. 02 (`sec:low`, QubesOS/qubes-ansible-collections): the split-gpg role writes `qubes.GpgImportKey` as `allow`, so any client of a shared vault can import keys into the vault's keyring with no prompt.

Both PR items are held. The verifier, EXP-U45-ver, stopped on provider refusals and transport errors in every turn from 15:39 to 20:27 UTC, and its partial file says: 01's planted qube was made with `qvm-create` in dom0, so the attacker step is not shown, and the files meant to show stolen vars and vault secrets print "No such file or directory". 02 was checked by source only.

##### Already covered (read first, don't repeat)

- `R/EXP-U45/` (findings 01 to 04, `execution-and-copy-map.md`, `triage.md`, both proof folders) and `R/EXP-U45-ver/` (partial). The held items `JUDGE-QUEUE/held/EXP-U45-*.md` and their `items/` manifests.
- QubesOS/qubes-issues#11412 and QubesOS/qubes-mgmt-salt#50 (the Salt version of 01); EXP-U23-ver (paranoid restore and the `backup-restore-*` tags); EXP-U41-01 (another paranoid-restore path).

##### Scope

`QubesOS/qubes-ansible` `main` (`81a852b5` on 14 Dec, shipped as `qubes-ansible-1.4.3`) and `QubesOS/qubes-ansible-collections` `main` (`71aa2456`, `qubes-ansible-setup-0.2.0`); `qubes-core-admin-client` restore code (`qubesadmin/backup/restore.py`) for how restored qube names are handled in paranoid mode.

##### Method

1. 01: make a real backup that contains a qube named `disp-mgmt-<target>` (an AppVM with the agent script in `/rw/usrlocal`), restore it with `qvm-backup-restore --paranoid-mode` on a fresh lab, and record what name and properties it gets. Then run a playbook against the target: stock, with the finder's fix, reverted. Check exactly which files and variables reach the reused qube.
2. Duplicate check for 01: does a general fix for restored names (in qubes-core-admin-client or core-admin) exist or is one proposed? If so, 01 is a duplicate of it.
3. 02: two clients of one vault, the stock role, the `ask` variant, reverted; record whether an import needs a prompt, and run `verify-split-gpg.yml` as the regression.
4. Work as the resume note of EXP-U45-ver asks: one finding at a time, as a correctness review of what each function receives and produces, short tool output, no attack narratives.

##### Expected proof

A verdict table with the tier of each verdict, three-arm logs, and for each confirmed security finding a corrected queue item with its four grounds (the held finder versions must not be used). The proof READMEs are written by a Claude model.

##### Recommended models

Claude Opus 5.5 runs this verification. EXP-U45's finder work was mostly Gemini 4 Neon and Carbon (about three quarters of its assistant messages), with Opus for the start, so a Google model can't verify it. Set the lane's refusal fallback to GPT 6.3 Astra and keep Google out of it, as EXP-U45-ver did.

Standalone brief file: `briefs/EXP-U61.md` (includes the standard lane rules).

---

#### EXP-U62: dom0's qubes-vm-update and the Qubes Update tool: what an updated qube can send into dom0

| Field | Value |
|---|---|
| Rank | 8 |
| Coverage table rows | 96 (new), with 27 and 35 |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | aws2 (source), perf2bm (throwaway StandaloneVM and template clone; `/root/e2e/LOCK.display` for the GUI part) |
| Effort | 5 to 7 hours |
| Depends on | nothing |
| Can run in parallel with | EXP-U55, EXP-U56, EXP-U58, EXP-U59 (shares perf2bm, different lock), EXP-U60 |

##### Why it matters

Every Qubes system runs the Qubes Update tool, and `qubes-vm-update` updates templates and StandaloneVMs by running an agent inside each qube and reading its output in dom0. That output reaches dom0's terminal, dom0's logs under `/var/log/qubes/`, and the Update tool's GTK windows. StandaloneVMs are often less trusted than templates, and the tool lists them for update when they report pending updates.

Only part of this path was read. EXP-U1's coverage note says: "`qubes-vm-update` (`vmupdate/`): only `qube_connection.py` was read. `update_manager.py`, `vmupdate.py` and the agent were not." EXP-U14 read the GUI pages; the tracker's Finding 06 (`audit/tcb/historical-qsb-gap-components.md`) records `UnicodeDecodeError` crashes in the update GUI. EXP-U37 found that SecureDrop's updater crashes on `inf` and `nan` progress values that come from qubes through `qubes-vm-update`: `qube_connection.py` turns progress lines into numbers with `float()` (line 344 on `main` `f2120f69`), which accepts both. Whether qube output is filtered before dom0 prints it to a terminal or writes it to a log was never checked.

The attacker is a compromised StandaloneVM or template that controls its own agent's output. The boundary is qube to dom0: a terminal, a process, a log and a GUI in dom0.

##### Already covered (read first, don't repeat)

- `R/EXP-U1/covered-clean.md` (what was and wasn't read); `R/EXP-U14/covered-clean.md` (`qui/updater/*`); tracker `audit/tcb/historical-qsb-gap-components.md` Finding 06; `R/EXP-U37/finding-05`; `R/EXP-U51/finding-06` (restart behaviour, qubes-issues#9449); `R/EXP-U36` finding 05 (`qubes.NotifyUpdates` with very long numbers, on main); tracker proof `QubesOS__qubes-core-admin-linux__vmupdate-agent-archive-cleanup`.

##### Scope

`QubesOS/qubes-core-admin-linux` `vmupdate/` on `main` `f2120f69` and `release4.3` `261db2ec`: `qube_connection.py` (455 lines), `update_manager.py` (594), `vmupdate.py` (547), `utils.py` (97), `agent/entrypoint.py` (239). The consumers: the `qubes-vm-update` terminal output in its modes (default, `--no-progress`, `--just-print-progress`, `--quiet`), the per-qube logs in dom0, `qui/updater/` in `qubes-desktop-linux-manager`, and the `updates-available` feature path that `qubes-update-check` feeds.

##### Method

1. Read the three unread files and trace each line from the qube's stream to every sink.
2. A throwaway StandaloneVM (and a template clone) whose agent entry point is replaced by a stand-in that prints crafted lines: terminal control sequences (CSI, OSC, DCS, C1 controls), lines at and past the length limit, invalid UTF-8, `inf`, `nan`, negative and huge progress values, lines that look like another qube's output, many lines.
3. Run `qubes-vm-update --targets <qube>` from a dom0 terminal under `script` so the bytes the terminal receives are recorded, in every output mode; run the Update tool on perf2bm's real display; read the dom0 logs.
4. For each sink, write down what was filtered and what arrived as sent.

##### Expected proof

A sink table (sink, filtering, what arrived), the `script` captures and whole-screen screenshots of the GUI runs. Three arms for any fix. A security finding needs dom0 to act on the qube's bytes beyond showing them, for example terminal control sequences that change dom0 state or answer back into dom0's input; crashes and garbled output are `bug:low` tracker notes.

##### Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. Nobody from either family has worked this path end to end; Gemini writes the stand-in agent and the captures, and Opus re-runs each sink check from its own scripts.

Standalone brief file: `briefs/EXP-U62.md` (includes the standard lane rules).

---

#### EXP-U63: R4.4 features on main: an independent live re-run of EXP-U36's findings

| Field | Value |
|---|---|
| Rank | 9 |
| Coverage table rows | 33, with 30 |
| Lane model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) as the verifier |
| Third family | GPT 6.3 Astra (`openai/gpt-6.3-astra`) as a third-family reader of finding 01 |
| Hosts | aws4 (an overlay of the EXP-U34 R4.4 base image `/srv/e2e/base/base-r44dev-20261214.qcow2`, 16 GiB; capacity check first) |
| Effort | 5 to 7 hours |
| Depends on | nothing |
| Can run in parallel with | EXP-U55, EXP-U57, EXP-U59, EXP-U62; one aws4 lab slot at a time with EXP-U58 and EXP-U65 |

##### Why it matters

EXP-U36 (14 Dec) ran the R4.4 features on main live: deferred template changes, the `qubes.Log` service, QubesDB `vm-config`, preloaded disposables and other main-only qubesd changes. It found one security issue and five bugs. 01 (`sec:low`): the first `template` change on a running qube flips the Whonix and Kicksecure tags (`anon-vm`, `sdwdate-gui-client`) at once, although the qube keeps running its old system until shutdown, so tag-based policy changes under it (`qubes.GetDate` went from refused to answered; `qubes.OpenURL` from `deny` to `ask`). 02 (`bug:mid`): starting a disposable from a disposable template that has a deferred template change writes an invalid `active_template` into `qubes.xml`, and qubesd then fails to start.

EXP-U36-ver is blocked: "Gemini ran the new lab tests and also contributed to the original audit. The separate GPT review covers the saved evidence, not a third-family live run." Claude Fable found 01 and 02 in its live runs; Gemini models found 03 to 06 and analysed 01. So no live run of these findings comes from a family that did none of the finding work.

The attacker for 01 is an untrusted process in a running qube that makes its own qrexec calls, after an administrator changes the qube's template across trust roles while it runs. The boundary is the dom0 policy that decides which cross-qube calls that qube may make.

##### Already covered (read first, don't repeat)

- `R/EXP-U36/` (`SUMMARY.md`, `finding-01..06/` with `patch/PATCH-SPEC.md`, `logs/`, the ASan harness) and `R/EXP-U36-ver/` (`logs/f01_extracted.log`, `f01b_policy.log`, `f02.log` to `f06.log`, `followup.log`, the installed-file comparison).
- `R/EXP-U34/LAB.md` (how to boot an overlay of the base image), UPSTREAM-DELTA-REVIEW-20261214 and its verifier (the reboot-request feature of qubes-core-admin#810), N2-core-fresh.

##### Scope

`qubes-core-admin` `main` (fetch; `a9419362` on 14 Dec) as installed on the R4.4 lab (`qubes-core-dom0-4.4.1-1.96`; check for newer packages in `rdevel` and record any change against main), `qubes-core-admin-addon-whonix` `cc2b3689` and `qubes-core-admin-addon-kicksecure` `a889f199`, `qubes-core-agent-linux` `main` (`vm-log.c`), QubesDB `vm-config`.

##### Method

1. Write your own scripts from the finding reports, not from EXP-U36's or EXP-U36-ver's, and boot a fresh overlay.
2. 01 first: a running AppVM on whonix-workstation-18, the template changed to a Fedora template while it runs, then its `qubes.GetDate`, `qubes.OpenURL` and `qubes.OpenInVM` calls and the policy decisions, before and after shutdown; the reverse direction for a Fedora qube; the Kicksecure case on a Kicksecure or feature-flagged qube. Then the fix from `finding-01/patch/PATCH-SPEC.md` as a test-only change, and reverted.
3. 02 to 06 in the same way, one finding at a time.
4. For each verdict, say which tier it rests on and whether it matches, narrows or refutes the earlier lanes.

##### Expected proof

A verdict table with tiers, logs with boot_id (KSM on at L0, nested). For 01, if it holds: a planned issue text for the writer (four grounds first; R4.4 is unreleased, and the priority judge decides whether it is worth filing before release). 02 to 06 stay tracker notes (non-security).

##### Recommended models

Claude Opus 5.5 runs the live re-runs. No Anthropic model ran a live arm in EXP-U36-ver, and 03 to 06 came from Gemini, so for those four the re-run is independent. For 01 and 02, Claude Fable (also Anthropic) did the first live runs, so an Opus re-run is same-family there: record that, and let GPT 6.3 Astra, which took no part in finding them, read the code and the logs of 01 and 02 as the third family.

Standalone brief file: `briefs/EXP-U63.md` (includes the standard lane rules).

---

#### EXP-U64: coreboot and Dasharo on an emulated q35 board with swtpm: measured boot, verified boot, setup options and updates

| Field | Value |
|---|---|
| Rank | 10 |
| Coverage table rows | 58, with 56 and 57 |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | aws3 or aws4 (QEMU q35 with KVM and swtpm; capacity check first), aws2 for builds in containers, the R4.3.2 base image `base-20261212.qcow2` overlay for the AEM step |
| Effort | 8 to 10 hours |
| Depends on | nothing |
| Can run in parallel with | EXP-U55, EXP-U56, EXP-U57, EXP-U58, EXP-U59 |

##### Why it matters

Users who want boot integrity on Qubes rely on firmware that measures what it runs: Heads (on coreboot) or Anti Evil Maid on top of the firmware's measurements. Dasharo is coreboot with a UEFI payload; it ships on laptops certified for Qubes (NovaCustom) and on other boards Qubes users buy. If the firmware runs code it doesn't measure, or a setup change doesn't change a PCR, an evil maid's firmware change goes unnoticed by AEM.

The audit has a scoped source review of Dasharo's measured boot, TPM, vboot and lockdown paths (sub-f3, 11 Dec: no bug, one hardening note), and coreboot 26.09 ran only as the base of the Heads ROM in EXP-U48. coreboot's and Dasharo's own measurements, verified-boot fallback, setup options and update path never ran. Both build for QEMU's q35 board and swtpm emulates the TPM, so most of this needs no physical board.

The attacker is someone with brief physical access (an evil maid) who can rewrite the flash or change setup options, or the publisher of a forged firmware update. The boundary is firmware to the measurements that AEM and Heads trust.

##### Already covered (read first, don't repeat)

- `runs/master-completion-20261211/sub-f3-dasharo-trenchboot-trousers/REPORT.md` and `sub-vf3-adversarial-dasharo-trenchboot-trousers/REPORT.md`: Dasharo coreboot `a57f984e` (`boot_device_security_lockdown()` logs a failed write protection and boots on), `dts-scripts` `3b6df51a` and `meta-dts` `70e691f1` clean, TrenchBoot and TrouSerS findings.
- `R/EXP-U48/` and `R/EXP-U48-ver/`: the Heads ROM `qemu-coreboot-fbwhiptail-tpm2` built in the CI container, swtpm 0.8.2, an installed R4.3.2 under Heads with nine tamper cases, and AEM on SeaBIOS with swtpm. Don't redo Heads.

##### Scope

1. coreboot `main` (fetch): the `emulation/qemu-q35` board with TPM 2.0 measured boot and vboot, `src/security/tpm/`, `src/security/vboot/`, the CBFS measurement hooks and the TCG event log; the SeaBIOS payload (AEM needs legacy boot).
2. Dasharo: its QEMU Q35 variant (docs.dasharo.com); if that no longer builds, Dasharo's coreboot fork with its edk2 payload on coreboot's `qemu-q35` board. The "Dasharo Security Options" in setup (DMA protection, BIOS lock, network boot, USB boot, option ROM policy), the SMM variable store, and the update path (capsule update where the QEMU build supports it, and DTS).
3. AEM (`qubes-antievilmaid` `c085d776`) on an R4.3.2 disk booted by coreboot with SeaBIOS.

##### Method

1. Build both firmware images in containers (coreboot's SDK image; Dasharo's documented build) and record the hashes.
2. Boot each under QEMU q35 with swtpm. Read the TCG event log from a booted Linux and replay it against the PCR values. List every stage and file that runs (bootblock, romstage, ramstage, payload, CBFS files, option ROMs such as an emulated NIC's iPXE ROM, microcode, setup variables) and whether it is measured.
3. Tamper matrix: change a CBFS file in the read-only part, in RW_A under vboot (expect fallback to RW_B or recovery), and each security option in setup. Record which PCR moves.
4. Qubes on top: the R4.3.2 disk with AEM installed, booted by coreboot and SeaBIOS; seal, then apply each firmware tamper and record whether AEM's unseal fails (the change is detected) or succeeds (missed).
5. Update path on QEMU where supported: an unsigned or forged image must be refused.
6. Write down what needs hardware and why: SPI flash write protection (PR registers, `BIOS_CNTL` locks, the WP pin) on a real chipset, Intel Boot Guard and CBnT, AMD PSB, the Intel ME state, pre-boot DMA protection with real VT-d and Thunderbolt, SMRR and real SMM lockdown, and a real TPM's behaviour.

##### Expected proof

The event-log replay table, the tamper table, the AEM detection table, and three arms for any fix. A security finding needs a firmware change that AEM or Heads is meant to detect but doesn't, shown on code that Dasharo-certified boards run; state plainly what differs between QEMU and those boards.

##### Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. Opus built and ran the Heads and coreboot QEMU setup in EXP-U48, so as the verifier it can re-run the tamper matrix with its own tooling, while Gemini does the new firmware builds and tables.

Standalone brief file: `briefs/EXP-U64.md` (includes the standard lane rules).

---

#### EXP-U65: KDE Plasma in dom0 with qube windows: the prompt, frames, titles and the lock screen

| Field | Value |
|---|---|
| Rank | 11 |
| Coverage table rows | 38, with 17 and 37 |
| Finder model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Verifier model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Hosts | a private nested lab `u65` on aws4 or aws3 from the R4.3.2 base image (16 GiB; capacity check first); KDE adds about 318 dom0 packages (about 1 GiB), so not on the shared bare-metal dom0s |
| Effort | 5 to 7 hours |
| Depends on | nothing |
| Can run in parallel with | everything except other lanes that need the same aws host's last lab slot |

##### Why it matters

KDE Plasma is a documented and supported dom0 desktop (`kde.rst`, `qubes-desktop-linux-kde`). EXP-U50 (14 Dec) ran its prompt, frame and title checks on Xfce, i3 and AwesomeWM on bare metal and in a GUI domain, and skipped KDE because of the package count on a shared host. The results differed between window managers: the qubes-gui-daemon#193 sequence kept a qube window inside its frame on Xfce but not on i3 or AwesomeWM. So KDE's behaviour can't be inferred.

The attacker is any qube that shows a window. The boundary is what the user sees and decides in dom0: the qrexec confirmation prompt, the window's colour frame and `[qube]` title, and the lock screen.

##### Already covered (read first, don't repeat)

- `R/EXP-U50/` (`covered-clean.md` with the per-desktop tables, `finding-01` method and scripts, `evidence/` including the event-log overlay tooling) and `R/EXP-U50-ver/`.
- EXP-U22 (GUI daemon fuzzing), EXP-U34's #193 re-run on R4.4, ledger s4, advisory 43, EXP-U51 (`kde.rst` read only).

##### Scope

`QubesOS/qubes-desktop-linux-kde` `main` (`1d5bd00a`): the KWin decoration and window rules Qubes ships, and the KDE Plasma X11 session installed as `kde.rst` says. kscreenlocker, Plasma's notifications and its panel.

##### Method

EXP-U50's check set on KDE: an override-redirect popup over the qrexec prompt with an `ask default_target=` rule; the #193 framing sequence; titles that are long, fake, right-to-left or use bidi isolates, including in KWin's tab groups; fullscreen and keep-above requests; the lock screen with qube popups re-mapped; the clipboard flow. Capture the whole screen from the nested lab's framebuffer. A video only where a sequence needs it, with the cursor, clicks and keys visible.

##### Expected proof

One table (check, Xfce result from EXP-U50, KDE result), the captures, and three arms for any fix. EXP-U50-01 already belongs on qubes-issues#6768, so a KDE result for it is added to that finding's record, not filed again.

##### Recommended models

Finder Claude Opus 5.5, verifier Gemini 4 Neon. Opus wrote all of EXP-U50, including the scripts and the overlay tooling this lane reuses; Gemini verified EXP-U50 and does the same here.

Standalone brief file: `briefs/EXP-U65.md` (includes the standard lane rules).

---

#### EXP-U66: qubes-bsd-guests beyond OpenBSD drop 1: the Redox release and the parts drop 1 never ran

| Field | Value |
|---|---|
| Rank | 12 |
| Coverage table rows | 94 (new) |
| Finder model | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon:xhigh`, category `gemini-neon`) |
| Verifier model | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, category `unspecified-high`) |
| Hosts | a standing nested lab (e2e1 lab2 or lab3) with throwaway qubes; the project's repository file and key only for the install, under the lab lock, removed after; perf3bm for read-only checks |
| Effort | 4 to 6 hours |
| Depends on | check first what the project has released (GitHub releases of Nio692001/qubes-bsd-guests) |
| Can run in parallel with | everything |

##### Why it matters

EXP-U54-BSD-GUESTS and its verifier (14 Dec) checked the OpenBSD 8.0 template, tester drop 1, statically and live. The release and the dom0 side held up; the template ships without OpenBSD's base errata (U54-01, `sec:mid` on OpenBSD's own errata grounds, queued and held), and several smaller items became tracker notes. Clipboard, audio and USB attach were not exercised live, and the `qvhci(4)` USB race is source and disassembly only. EXP-U54's note 03 also says the release key "also signs the project's Redox releases", which nobody opened.

The attackers are the net qube or the network (into the guest), other qubes over qrexec, and the publisher's key or site (into dom0's template install, where the repository file's `enabled=1` gives its key scope over every template name). The boundaries are network to guest, qube to qube, and template publisher to dom0.

##### Already covered (read first, don't repeat)

- `R/EXP-U54-BSD-GUESTS/` (`SUMMARY.md`, `covered-clean.md` rows 9 to 14, `notes/01..08`, the proof folder) and `R/EXP-U54-BSD-GUESTS-ver/` (binary disassembly of the errata, bare-metal runs).
- COMMUNITY-SEC-DRAFT (running on aws2; it works on the EXP-U54 security item): don't touch that item.

##### Scope

Releases of `Nio692001/qubes-bsd-guests` other than `openbsd-drop1` (`2394eb61`), starting with the Redox release; for drop 1, the clipboard, audio and USB attach paths (`qvhci(4)`).

##### Method

1. For each new release: signatures against the project key (`68A2907F...3423`), package scriptlets and contents, what dom0 does at install, listening sockets and the packet filter towards the net qube, the ported qrexec services, and whether dom0 learns about pending updates (U54-02's question).
2. For drop 1: clipboard copy and paste both ways, audio, and a USB device attached from sys-usb, with the `qvhci` race attempted only as a crash test from the USB qube's side.

##### Expected proof

The EXP-U54 table format per release, logs with boot_id, tracker notes for non-security items. A security finding gets its four grounds; the project's `SECURITY.md` asks for GitHub's private report form, so the orchestrator decides the route.

##### Recommended models

Finder Gemini 4 Neon, verifier Claude Opus 5.5. EXP-U54's finder was Claude Fable 5.2, which is unavailable, and its verifier Gemini; for new releases a Gemini finder with Opus as the Anthropic check keeps the two families on opposite sides.

Standalone brief file: `briefs/EXP-U66.md` (includes the standard lane rules).

### 2.5 Open gaps that get no new brief now

| Kind | Surfaces and status | Why no new brief |
|---|---|---|
| Running now | EXP-U37-ver (since 15 Dec 00:42 UTC, Claude Opus 5.5: verifies EXP-U37's six findings); EXP-U45-ver (since 14 Dec 23:24 UTC, Claude Opus 5.5, after refusals stopped its first attempts) | Wait for their summaries. EXP-U58 leaves EXP-U37's findings to EXP-U37-ver; EXP-U61 runs only if EXP-U45-ver ends with items open |
| Waiting for a writer, not for coverage | EXP-U36 (patches per `PATCH-SPEC.md`), EXP-U33-F01-FABLE (review points), the EXP-U50-01 text for qubes-issues#6768, EXP-U35-F07 (virglrenderer MR), EXP-U38 PR text, EXP-U49-02 and EXP-U41 follow-ups | Submission work; Claude Fable 5.2 is unavailable |
| Hardware not available | physical FireWire, Thunderbolt 3 and CardBus controllers (row 12); Intel GPU SR-IOV with `xe` (13); sys-gui-gpu with a real GPU (39); DRTM measured launch with Intel TXT or AMD SKINIT (56); bare-metal AMD Zen and Intel hybrid CPUs (5); real-chipset flash locks, Boot Guard, PSB and SMM lockdown (58, listed in EXP-U64); bare-metal AMD SVM and AMD-Vi (1, 3: `amd2` is off-limits); multi-monitor hotplug and the lock screen, qubes-issues#8225 (37) | Can't be tested live without the hardware; recorded instead of simulated |
| Re-open triggers | the VirtIO-GPU stack when a Xen preview is published (40); the install-software UI when qubes-manager#460, qubes-builder-rpm#152 and qubes-builder-debian#97 merge (70); qubes-core-admin#1013 if its redesign lands (13); the vhost-device-gpu guard lead from EXP-U35-XFAM if Qubes adopts that device | No shipped or runnable code to audit yet |
| New upstream commits | After UPSTREAM-DELTA-REVIEW-20261214 (commits up to 14 Dec 04:45 UTC), the 15:47 UTC snapshot shows qubes-builder-rpm +6 (including our own `5c45ce3`, merged) and qubes-desktop-linux-menu +5; the 21:47 UTC snapshot shows none | For the recurring delta review, not a coverage lane |
| Tracker-only | Row 93: user-reported non-security bugs (the IF11 and IF12 fix lanes were never dispatched) | Non-security submissions are stopped (user decision, 14 Dec) |
| Unpublished round-3 write-ups | FINDINGS-EXP-U32, U33, U35, U38, U40, U41, U42, U43, U44, U46 and U49 have only `PLAN.md`, `NOTES.md` or `BASE.txt` and no STATUS; none of their write-ups is in the tracker at `f3af19b` | Publishing work, not coverage |

## 3. Adequately covered areas (no new lane needed)

Every `covered` component from section 1 (84 rows), with one line of evidence each. Rows that round 3 moved to `covered` say what they were on 14 Dec. Don't start a new audit lane for these unless significant new upstream code lands (the recurring delta review tracks it) or a re-open trigger in section 2.5 fires.

- Row 1 (Hypervisor and virtual hardware) - Guest (HVM, PVH) to Xen: instruction emulation, VMX and SVM exits, p2m, grants, event channels, memory operations: source line by line; nested Xen before and after; XTF; facts from bare metal (ledgers s1, s1b (4 Dec); `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md`; EXP-U4, EXP-U4-ver, EXP-U4-xen-e2e (12 Dec); EXP-U19, EXP-U19-ver (13 Dec); XK-e2e2, H3-xen-boundary (12 Dec)). Note: none new for R4.3's 4.19; the 4.20 to 4.22 code that R4.4 ships is row 95.
- Row 2 (Hypervisor and virtual hardware) - Device-model stubdomain (PV) to Xen: PV hypercalls, dm_op, xenoprof, vMCE, compat paths: source; every gate checked live on the shipped binary, nested and bare metal (EXP-U26 (13 Dec); EXP-U19 (13 Dec); QSB-folder advisory 00a; advisory 37).
- Row 4 (Hypervisor and virtual hardware) - Xen and kernel security fixes (XSA-1 to XSA-551) and default mitigation settings: patch content checked on the exact build tree; installed versions read on bare metal (EXP-U24, EXP-U24-ver (13 Dec); EXP-U16, EXP-U16-ver (13 Dec); N1-xen-fresh (12 Dec); round 3: XEN-11325-CHECK (14 Dec: staging `8deb1ca947a0`, XSA-1 to 551 read)). Note: XSA-533, 534 and 536 to 541 become public on 15 Dec at 12:00 UTC; no record of the scheduled re-check was found in the tracker's `ops/` files.
- Row 6 (Hypervisor and virtual hardware) - dom0 toolstack: xenstored, xenconsoled, libxl, libvirt, libxenguest: source; ASan harness; live nested lab (H1-xenstored, H1-e2e (12 Dec); sub-x1, sub-x2, sub-x3 (11 Dec); EXP-U4, EXP-U4-lv-e2e (12 Dec); EXP-U29, EXP-U29-ver (13 Dec); ledger s1 (`libxenguest` only parses dom0-owned kernel files)). Note: none new (`libxenguest` decompressors unread; kernels are dom0 files in R4.3).
- Row 7 (Hypervisor and virtual hardware) (was partly on 14 Dec) - Stubdomain QEMU device models: fuzzing: IDE targets ran their full budget, `xen_pt` and `xen-platform` fuzzed for the first time (27.4 job-hours, 20.4 million inputs); QSTUB-02 in three arms on unmodified QEMU (EXP-U47 (14 Dec); EXP-U47-ver (14 Dec: finding-01 confirmed as a guest self-DoS of its own stubdomain QEMU, shipped R4.3.2 unaffected; QSTUB-02 confirmed, upstream QEMU issue #3777 found)). Note: none: every crash stays inside the guest's own stubdomain QEMU.
- Row 8 (Hypervisor and virtual hardware) (was partly on 14 Dec) - Stubdomain Linux kernel (6.6.44) and its glue: init script, bridge, qrexec, usbproxy, pulseaudio: kernel built as the spec builds it; all 6,591 commits in `v6.6.44..v6.6.164` classified against the compiled objects; live nested (u31) and bare-metal (perf3bm) topology and regression runs (EXP-U31 (14 Dec); EXP-U31-ver (14 Dec: four findings confirmed, all `bug:low` or maintenance notes, tracker only)). Note: none for the net-qube path; CVE-2026-99805 and CVE-2026-143522 are still missing in main's 6.18.62 (tracker note).
- Row 9 (Hypervisor and virtual hardware) - HVM firmware and boot inside the qube (SeaBIOS, OVMF, pvgrub2): source and configuration (EXP-U3 (12 Dec: no network boot path, no option ROMs); ledger s1 (the Qubes patches of pvgrub2)). Note: Fedora's GRUB patches in pvgrub2 are unread; they run inside the qube.
- Row 10 (Kernels and buses) - Linux Xen back ends and front ends: blkback, netback, pciback, gntdev, evtchn, privcmd, netfront, blkfront: 33 driver files line by line; fixes run before and after on bare metal (ledgers s3a, s3b; GX-blk, GX-misc, GX-privcmd, GX-net (12 Dec); QSB-folder advisories 01, 06).
- Row 11 (Kernels and buses) - USB/IP path behind qvm-usb (usbip host and vhci): KVM guests with an emulated gadget, before and after (G-e2e-usbip2 (12 Dec); advisories 39, 48; USBIP-YL (14 Dec, done); round 3: USBIP-YL, USBIP-YL-V2, USBIP-YL-V3 (14 Dec: an outside vhci ISO-reply patch, v1 to v3, tested in QEMU)). Note: no physical xHCI controller.
- Row 12 (Kernels and buses) (was uncovered on 14 Dec) - Buses dom0 keeps: PCI SD card readers, PCIe hotplug (Thunderbolt, USB4, ExpressCard), FireWire: live nested lab with an emulated SD reader and four spare PCIe root ports (insert matrix, four boot arms, hot-add); FireWire, Thunderbolt and CardBus by source (EXP-U32 (14 Dec); EXP-U32-ver (14 Dec: EXP-U32-01 confirmed `sec:mid`, a new way to reach our open qubes-issues#11407, fixed by our open qubes-core-admin-linux#255; 02 and 03 `bug:low`); EXP-U32-11407-FABLE (issue edit prepared)). Note: physical FireWire, Thunderbolt 3 and CardBus controllers (QEMU emulates none); `qubes-pciback.sh` leaves them in dom0 (known: qubes-issues#2454).
- Row 13 (Kernels and buses) (was uncovered on 14 Dec) - SR-IOV virtual functions given to qubes (Summit talk; `qubes-core-admin` pull request #1013): emulated SR-IOV bed (igb 82576) in a nested lab; #1013 under a harness on three trees; live dom0 policy (EXP-U41 (14 Dec); EXP-U41-ver (14 Dec: igb VF filter takeover confirmed for Linux, not reachable on default Qubes, `sec:low`; #1013 paranoid-restore path confirmed `sec:low`; `xe` unconfirmed)). Note: Intel GPU SR-IOV (`xe`) needs hardware; #1013 is unmerged and under redesign (re-open if it lands).
- Row 14 (Kernels and buses) - Third-party kernel module shipped with the Qubes kernel (v4l2loopback): KVM guest before and after (K1b-e2e-community-kits (12 Dec); advisory 39; proof `v4l2loopback__v4l2loopback__qbuf-bytesused`).
- Row 15 (Core control plane) - qrexec daemon, agent and protocol: source; fuzzing (824.5 million executions); live (`audit/phase1/qrexec.md`; ledger s6; EXP-U21 (13 Dec); L3-e2e-ipc (12 Dec)).
- Row 16 (Core control plane) - qrexec policy and its parser: all 331,936 policy combinations with the real engine; live (EXP-U7, EXP-U7-ver (12 Dec); EXP-U17, EXP-U17-ver, EXP-U17-REV2 (13 Dec); ADV20-REMOTEVM (13 Dec)).
- Row 17 (Core control plane) (was partly on 14 Dec) - The ask prompt in dom0: focus, timing, and what a qube can put in front of it: bare metal, real X session (perf2bm, KSM off): every window type around a live prompt, guard timing measured, 20 of 20 hidden approvals (EXP-U50 (14 Dec); EXP-U50-ver (14 Dec: EXP-U50-01 confirmed, proposed `sec:mid`, also hits the default sys-usb input rule, not fixed by qubes-gui-daemon#193 or #201; its home is qubes-issues#6768)). Note: none for coverage; the EXP-U50-01 text waits for a writer.
- Row 18 (Core control plane) - Admin API, qubesd, core extensions, `qubes-core-admin-client` CLI tools: 13,631 live calls from scoped qubes; source; unit tests (`audit/phase1/core-admin.md`; ledger s5b; EXP-U2 (12 Dec); EXP-U23 (13 Dec); EXP-U18 (13 Dec); IF1, IF8 (13 Dec); L1-e2e-dom0 (12 Dec); round 3: EXP-U23-ver (14 Dec: U23-01 `sec:low` and U23-04 `sec:mid` confirmed on bare metal)). Note: a GUI domain in the default `rwx` mode was not fuzzed; by design it has global write.
- Row 19 (Core control plane) - QubesDB: fuzzing; live (`audit/phase1/qubesdb.md`; EXP-U21 (13 Dec); L3-e2e-ipc (12 Dec, `qubes-core-qubesdb#88`)). Note: none new (`vm-config` tree is row 33).
- Row 20 (Core control plane) - libvchan: ring fuzzing with a hostile peer; source (EXP-U21 harness H6 (13 Dec); `runs/fable-vchan-audit-20261211`; UPSTREAM-DELTA-REVIEW-20261214 and its verifier (14 Dec, done: two availability bugs, one in the new vchan wait code, `bug:low`)).
- Row 21 (Core control plane) - qmemman and memory reporting: source; pytest; bare metal (advisory 06; EXP-U17 finding 06 (13 Dec); L1-1006 (12 Dec)).
- Row 22 (Core control plane) - Device API (version 2): PCI, block, USB and microphone assignment: live, nested and bare metal (EXP-U2, EXP-U2-ver (12 Dec); EXP-U18 (13 Dec); IF4 (13 Dec); round 3: EXP-U41 (14 Dec: pciback config-space writes with `permissive` off and on)). Note: live PCI detach from an HVM qube is unsupported (EXP-U18), known.
- Row 23 (Core control plane) - Storage: LVM thin pool: live on bare metal (EXP-U2, EXP-U2-ver (12 Dec)).
- Row 24 (Core control plane) - Storage: file-reflink pool on Btrfs: live nested labs installed from the signed ISO (EXP-U25, EXP-U25-ver (13 Dec); round 3: EXP-U51 (14 Dec: secondary-storage page, LVM and Btrfs pools, guest LVM metadata ignored)). Note: an upgraded Btrfs install was not run.
- Row 25 (Core control plane) (was partly on 14 Dec) - Storage: ZFS pool driver: live nested lab: helper failure modes, pool import scans, reboots and lifecycle; the verifier rebuilt the setup in its own lab on stock packages (EXP-U49 (14 Dec); EXP-U49-ver (14 Dec: 02 `zpool import` scans qube volumes confirmed `sec:mid` and broader, default LVM qubes too; 01 downgraded to `bug:low`, no natural trigger in 202 zvols; 03 duplicate of qubes-issues#11413)).
- Row 26 (Core control plane) - Backups and restore: live nested; harness (EXP-U8 (12 Dec); IF7 (13 Dec); EXP-U23 finding 01, EXP-U17 finding 01 (13 Dec); EXP-U28 finding 02; advisories 02, 12; round 3: EXP-U23-ver (14 Dec: paranoid restore, live)).
- Row 27 (Core control plane) - dom0 updates and template installation: 31,500 mutated packages through the real pipeline; librpm under ASan (EXP-U1, EXP-U1-ver, EXP-U1b, EXP-U1b-ver (12 Dec); R1-254-REWORK (14 Dec, done: keyring revision v2 queued)). Note: the scripts on the UpdateVM side were not audited (`EXP-U1/covered-clean.md`, "Not checked").
- Row 28 (Core control plane) (was uncovered on 14 Dec) - dom0's third-party packages from the Fedora 41 base (X server, GTK and text layout, PipeWire, systemd, Python, tar, GnuPG and others): all 893 dom0 source packages classified; 1,799-row CVE table for the packages that see qube data; live crash in a nested dom0; full-GUI three arms on bare metal by the verifier (EXP-U38 (14 Dec); EXP-U38-ver (14 Dec: EXP-U38-01 confirmed `sec:mid` and widened to the backup and restore dialogs, PR queued; 02 a duplicate; the OpenSSL note about fwupd refuted, it uses CMS); EXP-U38-FABLE-PATCH (final patch)). Note: none new: the 13 reachable-in-principle CVEs on the Template Manager path close with the same escaping fix.
- Row 29 (Core control plane) - In-place upgrade from R4.2 (`qubes-dist-upgrade`): live upgrade of a 4.2.4 install, stock and patched tool (EXP-U25, EXP-U25-ver (13 Dec)).
- Row 30 (Core control plane) - Preloaded disposables: source plus live (EXP-U7 (12 Dec); advisories 01, 49; round 3: EXP-U36 (14 Dec: preloads run live on main)).
- Row 31 (Core control plane) - RemoteVM and relay qubes: live, two nested systems (ADV20-REMOTEVM (13 Dec); advisory 20).
- Row 32 (Core control plane) (was uncovered on 14 Dec) - The R4.4 development branches run live (Xen 4.22, kernel 7.x, QEMU 11.1.3, `qubes-core-admin` main: 478 commits ahead of `release4.3`): nested R4.4 development install from the signed weekly ISO, updated from `rdevel` current-testing, saved as a read-only base image; 19 open PRs re-run on it (EXP-U34 (14 Dec); EXP-U34-ver (14 Dec: lab and 18 of 19 reproductions confirmed, no new security regression unique to main)). Note: none for the lab (base image `/srv/e2e/base/base-r44dev-20261214.qcow2` on aws4); the Xen 4.22 code it runs is row 95.
- Row 34 (GUI, audio and devices) - GUI daemon, shmoverride, clipboard, tray, icons, notifications: fuzzing against a real X server (12.9 million runs); bare metal (`audit/phase1/gui-daemon.md`; ledger s4; EXP-U5, EXP-U10 (12 Dec); EXP-U22 (13 Dec); L2-e2e-gui, UNBLOCK-TRAY (12 Dec); round 3: EXP-U34 (14 Dec: #190, #193, #198 and #200 reproduced on R4.4)).
- Row 35 (GUI, audio and devices) - dom0 GUI management tools (`qubes-manager`, `qubes-desktop-linux-manager`, `qubes-desktop-linux-menu`, `qubes-desktop-linux-common`): all 68 modules line by line; GTK3/PyQt6 Xvfb pytest suites; bare metal (EXP-U14 (13 Dec; EXP-U14-ver, EXP-U14-VER-R2); EXP-U5 (12 Dec); IF3 (13 Dec); L2-e2e-gui (12 Dec, `#363`, `#365`, `#366`, `#484`); advisories 36, 43).
- Row 36 (GUI, audio and devices) - GUI agent in Linux qubes and in the stubdomain: fuzzing; source (EXP-U22 (13 Dec); `audit/phase1/gui-agent.md`; advisories 09, 29, 30, 38).
- Row 37 (GUI, audio and devices) - Screen lock, suspend and resume: live, nested S3 (EXP-U5 (12 Dec, source); IF9 (13 Dec); EXP-U27 (13 Dec); round 3: EXP-U50 finding 02 (14 Dec: lock screen not drawn after xfwm4 restarts while locked, `bug:low`, upstream Xfce)). Note: several monitors and display hotplug need hardware (qubes-issues#8225 not reproduced).
- Row 39 (GUI, audio and devices) (was partly on 14 Dec) - GUI domains: sys-gui, sys-gui-vnc, sys-gui-gpu: VNC GUI domain built to match `qvm.sys-gui-vnc` on bare metal (perf2bm): prompt cover, #193 sequence, clipboard, deny rule, lock (EXP-U50, EXP-U50-ver (14 Dec); EXP-U51 finding 01 (14 Dec: the `gui-domain.rst` `ro` switch keeps `rwx`, `sec:low`, PR queued)). Note: sys-gui-gpu needs a GPU to pass through.
- Row 40 (GUI, audio and devices) (was partly on 14 Dec) - VirtIO-GPU and the Wayland guest stack (Summit talk): `qubes-virtgpu-host`, `qubes-vhost-frontend`, `vhost`, `rust-vmm-xen`: line-by-line review of the five repositories; 172 million fuzz executions (27.7 core-hours); live two-domain run on real Xen grants (EXP-U35 (14 Dec); EXP-U35-ver; EXP-U35-XFAM (14 Dec: F07 is a virglrenderer security fix, `sec:mid`, Qubes not affected; F01 to F05 bugs); EXP-U35-F07-FABLE (upstream MR prepared)). Note: nothing published runs end to end (the published frontend and server don't interoperate): re-open when a Xen preview of the stack is published; lead without verdict: vhost-device-gpu builds pointers from temporary guards (EXP-U35-XFAM).
- Row 41 (GUI, audio and devices) - Wayland agent and `qubes-gui-rust` (not shipped in 4.3): bare metal for one fix; harness (sub-a2 (11 Dec); EXP-U10 (12 Dec); ledger e4; proof `QubesOS__qubes-gui-agent-wayland__1`). Note: none while unshipped.
- Row 42 (GUI, audio and devices) - Audio: pacat-simple-vchan, PipeWire, sys-audio: bare metal (QSB-folder advisory 05-HIGH; EXP-U5 (12 Dec); L2-e2e-gui (12 Dec, `qubes-gui-daemon#198`, `#200`); `docs/community-forum-audio-qube-policy-audit.md`; EXP-U23 (13 Dec)).
- Row 43 (GUI, audio and devices) - Input proxy (keyboard, mouse, tablet from the USB qube): ASan harness; real install (EXP-U10 (12 Dec); I3-e2e (12 Dec)).
- Row 44 (GUI, audio and devices) (was partly on 14 Dec) - CTAP and U2F proxy: bare-metal Qubes 4.3.2 with a software CTAP2.1 and U2F key over `/dev/uhid`; two allowed qubes and a denied one (EXP-U44 (14 Dec); EXP-U44-ver (14 Dec: ClientPin item downgraded to `bug:low`, duplicate of qubes-app-u2f#44; the rest `bug:low`)). Note: none new (no physical key; the software key runs the full CTAP2.1 PIN protocols).
- Row 45 (GUI, audio and devices) - USB proxy (qvm-usb): bare metal (EXP-U2 finding 01 (12 Dec); IF4 (13 Dec); advisory 13).
- Row 46 (GUI, audio and devices) - Video companion (webcam sharing): bare metal (L2-e2e-gui (12 Dec, `qubes-video-companion#48`, `#49`); EXP-U10 (12 Dec); advisory 33).
- Row 47 (Networking) - Firewall, sys-net, sys-firewall, DNS, IPv6: every chain of the live rulesets; packet captures (`audit/phase2/vpn-netvm-leaks.md`; EXP-U6 (12 Dec); L4-e2e-net (12 Dec); IF5 (13 Dec); QSB-folder advisories 04, 05, 07; round 3: EXP-U40 (14 Dec: identical rulesets on Debian 13); EXP-11352-ORDER and EXP-11352-ORDER-ver (14 Dec: start-up and shutdown order, 77 bare-metal runs)). Note: none new on Fedora; Debian net qubes are row 69.
- Row 48 (Networking) - Network path while the system changes state: live matrix with captures (EXP-U27 (13 Dec); IF10, IF10-6829-REWORK (13 Dec); round 3: EXP-U27-ver (14 Dec: 01 `sec:low`, 02 `bug:low` and part of qubes-issues#2248); EXP-11352-ORDER and EXP-11352-ORDER-ver (14 Dec)). Note: HVM clients through net-qube restarts and Whonix time sync against a clock jump were not run.
- Row 49 (Networking) - Updates proxy: live (EXP-U6 (12 Dec)).
- Row 50 (Networking) - VPN qubes and the forum's VPN and network guides: live traces and models (advisories 03/01 to 03/03; ledger e5 (23 topics); L3a-community-vpn, L4-wg2 (12 Dec)).
- Row 51 (Networking) - Whonix and Kicksecure: live sys-whonix; harness (ledgers s8, e1, e2; D-onion-grater-hsdesc to D5-review-fable (12 Dec); L5b (13 Dec); EXP-U8 (12 Dec); EXP-U15, EXP-U15-ver (13 Dec)).
- Row 52 (Networking) - Mirage firewall, dnshole, miragevpn, ssh-agent: bare metal (ledger e3; EXP-U8 (12 Dec); Q-mirage, L6-e2e-mirage (12 Dec); MV2, MV2-T (13 Dec)). Note: none; the maintainers asked for issues first.
- Row 53 (Boot, installer and firmware) - Installer and first boot: real install from the signed ISO (EXP-U9, EXP-U9-ver (12 Dec); I3-e2e (12 Dec); EXP-U25 (13 Dec); round 3: EXP-U42 (14 Dec: UEFI install from the signed ISO)). Note: none new on BIOS boots.
- Row 54 (Boot, installer and firmware) - dom0 initramfs, dracut and GRUB on BIOS boots: KVM VM with the shipped Xen and dom0 kernel (EXP-U3, EXP-U9 lead L-01 (12 Dec); proofs `QubesOS__qubes-core-admin-linux__dracut-lvm-system-devices*`).
- Row 55 (Boot, installer and firmware) (was partly on 14 Dec) - UEFI boot: `xen.efi`, the unified image, kernel-install plugins: a real R4.3.2 UEFI install in a nested KVM VM under OVMF; Secure Boot with test keys; the ESP stub read on a bare-metal UEFI install (EXP-U42 (14 Dec); EXP-U42-ver (14 Dec: six findings confirmed, all `bug:low`; finding 01 needs the /boot UUID, which no qube interface exposes); REV-255-UKI (14 Dec: #255 revision for the no-hostonly signed UKI)). Note: the UUID check covered qube-visible interfaces only: backups and the update channel were reasoned, not tested (a route would make finding 01 a `sec` re-judge); real `pesign` not run.
- Row 56 (Boot, installer and firmware) (was partly on 14 Dec) - Anti Evil Maid and TrenchBoot: AEM page followed on a nested 4.3.2 with an emulated TPM 2.0 (swtpm) as far as it goes without TXT; TrenchBoot's GRUB in QEMU (11 Dec) (EXP-U48 (14 Dec); EXP-U48-ver (14 Dec: AEM items `bug:low`, the doc part a duplicate of qubes-doc#1774)). Note: a measured launch (DRTM) needs Intel TXT or AMD SKINIT hardware.
- Row 57 (Boot, installer and firmware) (was partly on 14 Dec) - Heads: Heads ROM for the QEMU TPM2 board booting an installed R4.3.2: owner flow, nine tamper cases, re-sign after a kernel update (EXP-U48, EXP-U48-ver (14 Dec: the cpio item is a duplicate of heads#2280, the trigger-file item of heads#1600)).
- Row 59 (Boot, installer and firmware) - fwupd's Qubes plugin: bare metal: real metadata accepted, forged refused (EXP-U3, EXP-U3-ver (12 Dec); advisory 32; round 3: EXP-U48 (14 Dec: `update-heads` run live; R4.3.2 rejects forged metadata, upstream main accepts a SHA-256-only jcat, which the held EXP-U3-ver item covers); EXP-U38-ver (OpenSSL note refuted)).
- Row 60 (Boot, installer and firmware) - Firmware and microcode packaging: configuration and package facts (EXP-U24 (13 Dec, "Default configuration": `ucode=scan`); coverage ledger (`qubes-linux-firmware`, `qubes-intel-microcode`)).
- Row 61 (Management) - Salt: source; pytest; live (`audit/phase2/admin-salt.md`; ledger s5a; EXP-U17 and its verifier lanes (13 Dec); EXP-U7 (12 Dec); round 3: EXP-U51 finding 03 (14 Dec: highstate resets Global Config's input policy, `bug:low`)). Note: user-reported Salt bugs: row 93.
- Row 62 (Management) - qubes-ansible (modules, connection plugin): container with real ansible (ledger s5a row 15; advisory 42; round 3: EXP-U45 (14 Dec: the qubes-ansible transport run live; see row 63)). Note: user-reported Ansible bugs: row 93.
- Row 64 (Build and release) (was partly on 14 Dec) - qubes-builderv2, its executors and plugins: containers and a throwaway qube on bare metal; real openQA and Apache in a container for the CI finding (EXP-U46 (14 Dec); EXP-U46-ver (14 Dec: EXP-U46-01 confirmed `sec:low`, finder patch rejected and replaced); EXP-U46-PR-REVIEW (second-family review); EXP-U46-FABLE-PR (final PR)). Note: how much the `pesign` and `qubes-windows` runners expose to PR pipelines depends on runner configuration that is not in these repositories.
- Row 65 (Build and release) - ISO build and template signature checks: container runs (sub-f1, sub-vf1 (11 Dec); advisory 63; L8-e2e-build-boot (12 Dec, `qubes-builderv2#273`)).
- Row 66 (Build and release) (was partly on 14 Dec) - CI and infrastructure code: GitLab CI templates, openQA tests, builder GitHub plugin: the CI templates read as a whole; PR pipelines use per-job test keys and no secret variables (EXP-U46 (14 Dec)). Note: runner configuration is not visible (as row 64); the label-based PR head TOCTOU note is unchanged.
- Row 67 (Build and release) - Release verification instructions and `qubes-secpack` key handling: real gpg and the real ISO (EXP-U28 finding 06 (13 Dec); EXP-U1 (12 Dec); EXP-U9 (12 Dec); round 3: EXP-U34 (14 Dec: the weekly ISO key is not in qubes-secpack; attested in qubes-issues#8106)).
- Row 68 (Templates) - Fedora templates at run time (`fedora-44-xfce`): live (EXP-U6, EXP-U7, EXP-U12 (12 Dec)).
- Row 70 (Templates) (was partly on 14 Dec) - Flatpak and GNOME Software in templates (`qubes-gnome-software-plugin`; Summit talk): live on a standing nested lab: OSTree signatures, proxy behaviour, menu allow-lists, icon sync (EXP-U40, EXP-U40-ver (14 Dec)). Note: the GSoC 2026 install-software UI is still in open PRs (qubes-manager#460, qubes-builder-rpm#152, qubes-builder-debian#97): re-open when they merge.
- Row 71 (Templates) - Arch template and its builder: container (ledger e4; advisory 53; proof `QubesOS__qubes-builder-archlinux__83`).
- Row 72 (Templates) - Gentoo template and overlay: bare metal with the official template (sub-a2 (11 Dec); L8-e2e-build-boot (12 Dec); advisory 62).
- Row 73 (Templates) - NixOS templates (community): module evaluation; source (ledger c2; advisory 54; L3a-community-vpn (12 Dec)).
- Row 74 (Templates) - Devuan template (community): bare metal (`docs/community-devuan-template-audit.md`).
- Row 75 (Templates) (was uncovered on 14 Dec) - Kali and other template recipes users follow: live nested: a Kali template built from the forum recipe with the current key; three-way inventory against Fedora and Debian (EXP-U52, EXP-U52-ver, EXP-U52-XFAM (14 Dec: Kali items `bug:low`, tracker only); EXP-U51 finding 08 (forum topic 19071's outdated key)).
- Row 76 (Windows) - Qubes Windows Tools: agents, utilities, installer: bare metal, Windows 11 qube (ledger s7; EXP-U11, EXP-U11-ver (12 Dec); L7-e2e-windows, L7b (12 Dec); advisory 40; round 3: EXP-U33 (14 Dec: Windows 11 QWT on bare metal with hostile back ends)). Note: Windows 10 and Server not tested.
- Row 77 (Windows) (was partly on 14 Dec) - Xen Windows PV drivers: xenbus, xenvif, xennet, xenvbd, xeniface: all five submodules against the Qubes pins and upstream heads; live bare-metal Windows 11 with a hostile block back end, three arms (finder with Driver Verifier, verifier without) (EXP-U33, EXP-U33-ver, EXP-U33-XFAM (14 Dec: U33-F01 xenvbd live sector-size change confirmed `sec:mid`, guest memory reaches the storage qube; the rest `bug:low`); EXP-U33-F01-FABLE (blocked on review points)). Note: none for coverage; F01 has no sendable tested fix (bug-report route).
- Row 78 (Windows) (was partly on 14 Dec) - QWT-NG (Summit talk): QWT-NG 4.3.49 in a Windows 11 qube on bare metal, three arms (EXP-U33, EXP-U33-ver, EXP-U33-XFAM (F08a and F08b are bugs, tracker only)).
- Row 79 (Windows) - qvm-create-windows-qube: bare metal (sub-f7 (11 Dec); advisory 63; proof `QubesOS__qvm-create-windows-qube__102`).
- Row 80 (Cross-qube applications) - File copy, open in qube, open URL, converters: live (ledger s6; EXP-U12, EXP-U13 (12 Dec); K2-e2e-apps (12 Dec); IF2 (13 Dec)). Note: none new on Fedora.
- Row 81 (Cross-qube applications) - Split GPG, Split GPG2, Split SSH: live; harness (`audit/phase2/split-gpg.md`; advisories 07, 14, 58; K2-e2e-apps, K4-final (12 Dec); round 3: EXP-U45 finding 02 (the collection's split-gpg policy, row 63)).
- Row 82 (Cross-qube applications) - YubiKey login: real PAM stack on bare metal (L1a-yubikey-remote-splitgpg (12 Dec); proof `QubesOS__qubes-app-yubikey__empty-key-login`). Note: screen locker and login manager not run (`VS/gaps.md`).
- Row 83 (Cross-qube applications) (was partly on 14 Dec) - split-browser: live nested lab with three browsers (finder) and bare metal (verifier, perf2bm), three arms (EXP-U53, EXP-U53-ver (14 Dec: U8-05 downgraded to `bug:low`: no code execution, `chrome://` refused)). Note: Mullvad Browser not run.
- Row 84 (Cross-qube applications) - Smaller Qubes and contrib apps: notification proxy, thunderbird, shutdown-idle, snapd helper, gpg-sign, remote-support (not built for R4.3), and the 18 `QubesOS-contrib` repositories: source; harness (`audit/tcb/dom0-bom-remaining-tcb.md`; ledgers e3, e4; EXP-U12, EXP-U13 (12 Dec); L1a-yubikey-remote-splitgpg (12 Dec); advisories 35, 42, 57).
- Row 86 (Friends and community tools) - shared-folders (Rudd-O): bare metal (K1b-e2e-community-kits (12 Dec); advisory 56; proof `Rudd-O__qubes-shared-folders__symlink-escape`).
- Row 87 (Friends and community tools) - The other community tools in the lab (34 repositories: qusal, shaker, qubes-pass, qubes-keepass, wyng, liteqube, split-dm-crypt, quBSD, TFC and others): source with tests; several live (ledgers c1, c2, c3; L3b-community-misc, L3c-community-13 (12 Dec); advisories 54 to 57, 62, 64).
- Row 88 (Friends and community tools) (was uncovered on 14 Dec) - qubes-mcp (Summit talk): bare metal (perf3bm, then perf2bm for the verifier), three arms for all five findings; live policy matrix; 60 random live calls (EXP-U43, EXP-U43-ver, EXP-U43-XFAM (14 Dec: 01, 02 and 04 `sec:low`, 03 and 05 `bug:low`; three issue items queued)).
- Row 89 (Friends and community tools) (was uncovered on 14 Dec) - RF Swift, the Terraform provider, qubes-air, unman's qubes-task repository: all four tools read; the qubes-air bypass in three arms on bare metal with the shipped v0.2.3 binaries over mTLS (EXP-U52, EXP-U52-ver, EXP-U52-XFAM (14 Dec: qubes-salt-config `sec:mid`, qubes-air `sec:low`, the rest `bug:low`)). Note: cloud (Proxmox) and remote-agent paths mocked; RF Swift radio streaming read only.
- Row 90 (Documentation and guides) (was partly on 14 Dec) - Official documentation recipes: every remaining boundary-touching page run as written on a nested 4.3.2; six patches build with Sphinx (EXP-U51, EXP-U51-ver (14 Dec); EXP-U28-ver (14 Dec: six findings, five doc PRs); EXP-U48 (the AEM page)). Note: some pages only read under host load (template pages, desktops, mount-from-other-os).
- Row 91 (Documentation and guides) - Forum guides on networks and VPNs: live traces and models (ledger e5 (23 topics); advisories 03/01 to 03/03).
- Row 92 (Documentation and guides) (was partly on 14 Dec) - Forum guides that change dom0: guides ranked 11 to 31 read (the ten most viewed were run live by EXP-U30) (EXP-U51 (14 Dec: findings 05, 07 and 08, tracker only)). Note: guides ranked 32 and lower are unread (under 11,000 views each).

Also excluded from new lanes, as on 14 Dec: the 28 `NOT_AUDITED` and 39 `NOT_SECURITY_RELEVANT` records of `R/A-coverage/coverage-ledger.json` (EOL, archived or unshipped repositories and non-security repositories). Its two `PARTIAL` records are covered by rows 40 (`qubes-vhost-frontend`, read by EXP-U35) and 95 (the next Xen release).

## 4. Method, sources and limits

- Checked read-only on 15 Dec 2026 from 01:26 to 02:30 UTC on aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`) against aws (boot_id `4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`). Tracker head `f3af19b` (15 Dec 01:29 UTC). Upstream clones: 205 under `/srv/qubes-lab/repos` and 34 community clones; `qubes-core-admin` last fetched 14 Dec 21:50 UTC, `qubes-builderv2`, `qubes-core-admin-linux` and `qubes-vmm-xen` 15 Dec 00:29 UTC.
- Read: the 14 Dec `PLAN.md` (table, briefs, sections 2.5, 2.6 and 3); the `SUMMARY.md` of all 24 round-3 finder lanes (EXP-U31 to EXP-U54-BSD-GUESTS) and of their verifier (`-ver`), cross-family (`-XFAM`) and follow-up lanes; EXP-11369-SIDECHAN and JQ-11369; UPSTREAM-DELTA-REVIEW-20261214 and its verifier; REV-255-UKI; USBIP-YL, -V2 and -V3; EXP-U23-ver, EXP-U27-ver and EXP-U28-ver; XEN-11325-CHECK; EXP-11352-ORDER and its verifier; BEN-11415-INVESTIGATE; OPENQA-202612141655; FINDINGS-SWEEP; the prompts of the running EXP-U37-ver and EXP-U45-ver; the `UPSTREAM-DELTA` snapshots; the coverage ledger's `NOT_AUDITED` and `PARTIAL` records; the sub-f3 and sub-vf3 reports; `EXP-U1/covered-clean.md`; the JUDGE-QUEUE state of the items named here.
- Model mix of each round-3 lane was measured from its transcript on aws2 (`/srv/lanes/<lane>/out.jsonl`, assistant entries counted by provider and model). EXP-11369-SIDECHAN has no transcript on aws2, so its finder's model is unknown.
- The Xen numbers in row 95 and EXP-U56 come from `git diff --shortstat RELEASE-4.19.6 RELEASE-4.22.0` in an existing clone on aws2 (read only). The `vmupdate/` line counts and the `float()` line in row 96 come from `qubes-core-admin-linux` `main` `f2120f69`.
- Limits: round-3 verdicts were taken from the lanes' own summaries and verdict tables, not re-executed; the depth column rests on those records. No lab was booted. The XSA re-check schedule was searched for in the tracker's `ops/` files only; the orchestrator's own job list may have it.
