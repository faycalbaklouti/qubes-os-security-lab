# Qubes OS and friends security audit: coverage-gap plan after round 4 (17 December 2026)

Internal planning artifact for the orchestrator. It updates the plan of 15 Dec (`R/COVERAGE-GAPS-20261215/PLAN.md`, R = `/srv/qubes-lab/runs/completion-20261212`) with round 4 (EXP-U55 to EXP-U66, their verifiers and FINDINGS write-ups), the upstream delta reviews of 16 Dec, the December Xen and Linux advisories, the 78 QubesOS repositories that were outside the lab clones, and the Whonix and Kicksecure organisations. It ranks what is left and writes one brief per ranked gap, EXP-U67 to EXP-U73. State checked on 17 Dec 2026 from 00:15 to 01:30 UTC (section 6). Strip lab host aliases (`aws`, `aws2`, `aws3`, `aws4`, `e2e1`, `perf2bm`, `perf3bm`) before quoting anything publicly.

The user's request behind this plan (17 Dec): "so anything not reviewed security wise? continue, no low hanging fruits must remain especially issues of higher severity issues".

| Status | 15 Dec (rows 1 to 96) | 17 Dec (rows 1 to 96) | 17 Dec with new rows 97 and 98 | 17 Dec 19:40 UTC (14:45 values in the update note) | Next action |
|---|---:|---:|---:|---:|---|
| `covered` | 84 | 86 | 86 | 96 | No new lane; one line of evidence each in section 1; the entry-point wave (section 7) looks inside covered components |
| `partly` | 10 | 8 | 9 | 0 | Rows 10 and 33 moved to covered at 19:40 UTC |
| `uncovered` | 1 | 0 | 1 | 0 | Row 97 covered by EXP-U70 and EXP-U70-ver |
| `hardware-only` | 0 | 1 | 1 | 1 | Row 5; section 3.1 lists every hardware-bound remainder |
| `tracker-only` | 1 | 1 | 1 | 1 | Row 93: no lane (non-security submissions stopped, user decision of 14 Dec) |
| **Total** | **96** | **96** | **98** | **98** | **7 briefs run; per-gap results in `GAPS-STATUS-20261217.md`** |

**Round 5 update (17 Dec 14:45 UTC, lane COVERAGE-MAP-UPDATE-20261217).** The seven briefs ran. Eight rows moved to covered: 1 (EXP-U67, EXP-U68), 27 (EXP-U72), 40 and 97 (EXP-U70), 48 and 51 (EXP-U73), 95 and 98 (EXP-U71), each with a verifier of another model family counted from the transcripts. Row 10 stays partly: EXP-U69 finished its source pass with eight unrun leads and is now running its live part, and its verifier hasn't started. Row 33 stays partly: the R4.4 run of EXP-U36 never happened. The three mechanical sweeps (C, Python, shell and Rust; 295 repositories) and their verifiers found no security issue and moved no row; UPSTREAM-DELTA-20261217T0257Z found none in 10 new commits. Round 5 produced three confirmed security findings, all held before submission (EXP-U67-01, EXP-U70-F01, EXP-U71-F02); the per-gap record is `GAPS-STATUS-20261217.md`, and what the orchestrator still has to decide is in `R/COVERAGE-MAP-UPDATE-20261217/OPEN.md`.

**Update of 17 Dec 19:40 UTC (lane COVERAGE-UPDATE-20261217-A).** At 14:45 UTC the counts were covered 94, partly 2, uncovered 0, hardware-only 1 and tracker-only 1, and the last status column of section 1 had that time. Two rows moved from partly to covered. Row 10: EXP-U69 finished its live part on Claude Opus 5.5, and EXP-U69-ver (Gemini 4 Neon) confirmed all eight findings with its own bare-metal rerun. EXP-U69-01 is `sec:low` and its mail to the Xen security team is with a Claude judge; 02 to 08 are `bug:low` tracker notes. Row 33: R44-LAB-EXP-U36-20261217 ran environment B on R4.4.1, GPT 6.3 Astra gave the verdicts, and the proof page is published. Rows 1, 5, 95 and 97 got new evidence without a status change, section 2.1 records the move of `linux-next` into `/srv/qubes-lab/repos`, and section 7 lists the entry-point wave started at 19:00 UTC. Sources are named in each row; `R/COVERAGE-UPDATE-20261217-A/SUMMARY.md` lists every change.

Round 4 changed ten rows. Eight moved from partly to covered: 3 (EXP-U55), 38 (EXP-U65), 58 (EXP-U64), 63 (EXP-U45-ver, submitted as QubesOS/qubes-ansible#60), 69 (EXP-U59), 85 (EXP-U58), 94 (EXP-U66) and 96 (EXP-U62). Row 5 became hardware-only after EXP-U57's independent re-run, and row 95 (the R4.4 hypervisor) moved from uncovered to partly after EXP-U56.

Six covered rows are re-opened as partly, each for a reason found in this pass:

- Rows 1 and 10: three Xen advisories (XSA-537, 538 and 552; QSB-130 and QSB-131, 15 Dec) and four Linux Xen-driver advisories (XSA-544 to 547; QSB-129) landed in code those rows count as read line by line. The Xen record read the affected areas for other questions (s1 read `grant_table.c` at four functions and the vCPU guest areas for one question), and no lane looked for siblings of these bugs.
- Row 27: the "Not checked" list of EXP-U1 (UpdateVM side, `qvm-template-postprocess`, delta RPMs, `Obsoletes:`, no end-to-end run through a real UpdateVM, no coverage-guided fuzzing of `rpmcanon`) is still open, and the update chain is one of the areas this plan's task puts first.
- Row 40: its re-open trigger fired in part. The kernel patches of the VirtIO-GPU stack became public on 14 Dec on a `qubes-dev` branch of QubesOS/linux-next (new row 97), and `qubes-vhost-frontend` moved after the commit EXP-U35 reviewed.
- Row 48 keeps its old open item (Whonix time sync across a clock jump, never run), now briefed with row 51.
- Row 51: two packages that the default Qubes-Whonix 18 templates install (`desktop-config-dist`, `icon-pack-dist`) come from Kicksecure repositories that were never cloned.

The new rows are 97 (QubesOS/linux-next `qubes-dev`, uncovered) and 98 (QubesOS/xen `dev-qubes`, partly).

## 1. Component and trust-boundary coverage table

Rows 1 to 96 keep the 15 Dec numbering. The 15 Dec column is that plan's status. "R4" marks what round 4 or later work added. Hardware-bound remainders are marked `- (hardware)` in the brief column and listed in section 3.

| # | Area | Component and trust boundary | 15 Dec | 17 Dec 01:30 | 17 Dec 19:40 | Evidence (one line) | Remaining gap | Brief |
|---:|---|---|---|---|---|---|---|---|
| 1 | Hypervisor | Guest (HVM, PVH) to Xen 4.19 (R4.3): emulation, VMX/SVM exits, p2m, grants, event channels, memory ops | covered | partly | covered | s1b (VMX, SVM, `x86_emulate`, passthrough line by line); EXP-U4, EXP-U19 (HVM devices, `event_channel.c`, `event_fifo.c`, XENMEM paths); EXP-U26 (PV); R4: XSA-537, 538, 552 landed in `memory.c`, `p2m-pt.c` and the `domain.c` guest areas; R5: EXP-U67 (Gemini: `grant_table.c` and its compat and HVM wrappers line by line, every guest-area path after XSA-552, on 4.19.6-9, stable-4.22 and staging) and EXP-U67-ver (Opus: EXP-U67-01 `GNTTABOP_cache_flush` overrun crashes the shipped 4.19.6-9 from a PV guest, 3 of 3); EXP-U68 (Opus: 23 flush writers, 14 GFN-bound entry points clean) and EXP-U68-ver (Gemini: confirmed; its one coverage gap is EXP-U67-02) | AMD SVM, NPT and AMD-Vi on bare metal; EXP-U67-01's mail is held for a council revision by a Claude writer (JUDGE-QUEUE/verdicts/EXP-U67-ver-xen-gnttab-cache-flush-overrun.json, 18:43Z) | - (hardware) |
| 2 | Hypervisor | Device-model stub domain (PV) to Xen: PV hypercalls, PV MMU, dm_op, xenoprof, vMCE, compat | covered | covered | covered | EXP-U26 (PV entry files and PV MMU in `mm.c` line by line, every gate live); EXP-U19; advisory 37 | none new (the stub domain also reaches the code of rows 1 and 3, briefed there) | - |
| 3 | Hypervisor | Xen MSI, MSI-X and IOMMU for passed-through devices | partly | covered | covered | EXP-U39 (15 files line by line); R4: EXP-U55, EXP-U55-ver: EXP-U39-08 host crash from default sys-usb and sys-net on shipped 4.19.6-7 (Xen `sec:mid`, Qubes DoS only), EXP-U39-09 stale entry confirmed with dom0 as new owner; two Xen bug-report items queued; R5: EXP-U68 and EXP-U68-ver (IOMMU flush order clean on 4.19.6-9); EXP-U39-02, -08 and -09 mailed to security@xenproject.org on 17 Dec 14:19Z | AMD-Vi and a spare MSI-X function on bare metal (avoided on shared hosts; not needed for the claim) | - (hardware) |
| 4 | Hypervisor | Xen and kernel security fixes and default mitigations | covered (re-check due) | covered | covered | EXP-U24, EXP-U16; R4: EXP-U60, EXP-U60-ver (XSA-533 to 541; 537 and 538 fixed in 4.19.6-8, QSB-130); XSA-552 fixed in 4.19.6-9 (QSB-131); XSA-544 to 547 in kernels 6.18.68 and 7.3.9; R5: perf2bm runs 4.19.6-9 since 17 Dec (EXP-U67-ver notes, boot_id `e9a577f1`); EXP-U67-N01: R4.4 `main` also lacks XSA-552 | `qubes-vmm-xen` `main` (R4.4) lacks XSA-537, 538 and 552 next to 524, 525, 535 and 543 (tracker notes EXP-U56-N02, EXP-U67-N01); perf3bm still runs 4.19.6-7 | - (lab update, see section 5) |
| 5 | Hypervisor | CPU side channels and microarchitectural isolation | partly | hardware-only | hardware-only | R4: EXP-U57 (independent bare-metal re-run on perf3bm, KSM off: lazy FPU confirmed, the HWP `performance` claim refuted, lock hardening inconclusive; correction and reply queued by EXP-U57-11369-FABLE-A2); R5: XEN-CPU-SIDECHAN-EVAL-20261217 (Gemini: inventory of defaults and risks) and -ver (Opus: lazy FPU leak confirmed in nested R4.3.2 on signed 4.19.6-9 with a spoofed Zen 2 identity, 0 reads with `eager-fpu=1`, a duplicate of our #11369 comment; `ibpb-ctxt-switch=1`, `ibpb-entry=dom0` and the ITS/RFDS claim refuted; TRACKER-NOTE.md); #11369 judged `[feat:low]` (PRIORITY-qubes-issues-11369-tag-20261217) and its title edit queued (JUDGE-QUEUE/items/RETITLE-11369-20261217.json); FINDINGS-XEN-CPU-SIDECHAN-20261217 (Opus, started 18:44Z) is updating the public page, no STATUS at 19:40Z | bare-metal AMD Zen (lazy FPU is R4.3.2's default there; only a spoofed identity ran) and an Intel hybrid CPU; a bare-metal AMD Zen host (and an Intel hybrid one, if offered) is being rented, no host name yet (orchestrator's brief to this lane) | - (hardware) |
| 6 | Hypervisor | dom0 toolstack: xenstored, xenconsoled, libxl, libvirt, libxenguest | covered | covered | covered | sub-x1, sub-x2 (xenstored, xenconsoled on staging); H1-xenstored; EXP-U29; s1 (Qubes libxl patches, QMP); s1b (libxenguest) | none new | - |
| 7 | Hypervisor | Stub domain QEMU device models | covered | covered | covered | EXP-U47, EXP-U47-ver (27.4 job-hours of fuzzing, `xen_pt` and `xen-platform` included); advisories 30, 38, 46 | none: every crash stays in the guest's own stub domain | - |
| 8 | Hypervisor | Stub domain Linux kernel and its glue | covered | covered | covered | EXP-U31, EXP-U31-ver (6,591 commits classified; nested and bare metal) | two CVE fixes missing in `main`'s 6.18.62 (tracker note) | - |
| 9 | Hypervisor | HVM firmware and boot inside the qube (SeaBIOS, OVMF, pvgrub2) | covered | covered | covered | EXP-U3; s1 (Qubes pvgrub2 patches) | Fedora's GRUB patches in pvgrub2 (runs inside the qube) | - |
| 10 | Kernels and buses | Linux Xen back ends and front ends: blkback, netback, pciback, scsiback, gntdev, evtchn, privcmd, xenbus | covered | partly | covered | s3b (all 33 Xen driver files of 6.18.65 line by line); GX-blk, GX-net, GX-misc, GX-privcmd (bare metal before and after); R4: XSA-544 (xenbus device lifetime in events and blkback), 545 (pciback offsets), 546 and 547 (netback across queues, hash and control ring) published for those files; EXP-U60 checked that the fixes ship; R5: EXP-U69 source pass (Gemini, all Xen driver files of 6.18.68 and 7.3.9 plus the delta: 8 leads, 01 netback zerocopy and 02 pciback teardown as `sec:mid` candidates, none run); resumed on Claude Opus 5.5 at 14:27Z for the live part; 19:40 update: EXP-U69 done (Opus: 01 netback zerocopy completion writes to a freed queue, shown on bare metal and in a Xen test system with a test-only delay, fix clean, `sec:low`; 02 downgraded to `bug:low`; 05 RX-thread spin reproduced, DoS only) and EXP-U69-ver done (Gemini 4 Neon: 01 to 08 confirmed, own five-arm bare-metal rerun on perf2bm), EXP-U69/SUMMARY.md and EXP-U69-ver/SUMMARY.md | EXP-U69-01's mail to security@xenproject.org: Claude judge JQ-MAIL-XEN-U69-20261217 decided send (JUDGE-QUEUE/verdicts/EXP-U69-netback-zc-mail.json), proof published at tracker e3799b0f, no done/ record at 19:40Z; 02 to 08 are `bug:low` tracker notes | - |
| 11 | Kernels and buses | USB/IP behind qvm-usb | covered | covered | covered | G-e2e-usbip2; USBIP-YL v1 to v3; advisories 39, 48 | a physical xHCI controller | - (hardware) |
| 12 | Kernels and buses | Buses dom0 keeps: SD readers, PCIe hotplug, FireWire | covered | covered | covered | EXP-U32, EXP-U32-ver (emulated SD reader and hot-add; qubes-issues#11407 route) | physical FireWire, Thunderbolt 3 and CardBus controllers | - (hardware) |
| 13 | Kernels and buses | SR-IOV virtual functions given to qubes | covered | covered | covered | EXP-U41, EXP-U41-ver (emulated igb SR-IOV bed; qubes-core-admin#1013 under a harness) | Intel GPU SR-IOV (`xe`); #1013 if it lands | - (hardware) |
| 14 | Kernels and buses | v4l2loopback in the Qubes kernel | covered | covered | covered | K1b-e2e-community-kits; proof `v4l2loopback__v4l2loopback__qbuf-bytesused` | none | - |
| 15 | Core control plane | qrexec daemon, agent and protocol | covered | covered | covered | `audit/phase1/qrexec.md`; EXP-U21 (824.5 million fuzz executions); R4: delta reviews to 16 Dec 21:45 UTC | none new | - |
| 16 | Core control plane | qrexec policy and its parser | covered | covered | covered | EXP-U7, EXP-U17 (331,936 policy combinations with the real engine) | none new | - |
| 17 | Core control plane | The ask prompt in dom0 | covered | covered | covered | EXP-U50, EXP-U50-ver (Xfce); R4: EXP-U65, EXP-U65-ver (KDE: EXP-U65-01 confirmed, belongs on qubes-issues#6768) | none for coverage; the texts wait for a writer | - |
| 18 | Core control plane | Admin API, qubesd, extensions, admin client | covered | covered | covered | 13,631 live calls from scoped qubes; EXP-U23, EXP-U23-ver; R4: delta reviews (`admin.backup.Dom0HomeSize`, reboot counter) | a GUI domain in the default `rwx` mode (global write by design) | - |
| 19 | Core control plane | QubesDB | covered | covered | covered | EXP-U21 (fuzzing); `release4.3` and `main` identical | none new | - |
| 20 | Core control plane | libvchan | covered | covered | covered | EXP-U21 harness H6; UPSTREAM-DELTA-REVIEW-20261214 and verifier | none new | - |
| 21 | Core control plane | qmemman and memory reporting | covered | covered | covered | advisory 06; EXP-U17 finding 06; L1-1006 | none new | - |
| 22 | Core control plane | Device API v2: PCI, block, USB, microphone | covered | covered | covered | EXP-U2, EXP-U18, IF4, EXP-U41 | live PCI detach from an HVM qube is unsupported (known) | - |
| 23 | Core control plane | Storage: LVM thin pool | covered | covered | covered | EXP-U2, EXP-U2-ver (bare metal); R4: R4.4 builds LVM2 2.03.38 from `qubes-lvm2` without patches (sub-a2 clean) | none | - |
| 24 | Core control plane | Storage: file-reflink pool on Btrfs | covered | covered | covered | EXP-U25, EXP-U25-ver; EXP-U51 (guest LVM metadata ignored) | an upgraded Btrfs install | - |
| 25 | Core control plane | Storage: ZFS pool driver | covered | covered | covered | EXP-U49, EXP-U49-ver (zpool import scans qube volumes, `sec:mid`) | none new | - |
| 26 | Core control plane | Backups and restore | covered | covered | covered | EXP-U8, IF7, EXP-U23-ver (paranoid restore live); advisories 02, 12 | none new | - |
| 27 | Core control plane | dom0 updates and template installation (UpdateVM to dom0) | covered | partly | covered | EXP-U1, EXP-U1-ver (31,500 mutated packages through the real pipeline); EXP-U1b, EXP-U1b-ver (`qubes-rpm-oxide` line by line, parser differentials, 40,000 ASan and UBSan runs); R1-254 merged as qubes-core-admin-linux#254 (15 Dec, not on `release4.3` yet); R5: EXP-U72 (Opus: hostile stand-in UpdateVM against a shipped 4.3.2 dom0 (downgrades, forged and corrupt packages, delta RPMs, file-name tricks, template substitution), 24 core-hours of `rpmcanon` differential fuzzing, `template.conf`, drpm, `Obsoletes:`; no finding) and EXP-U72-ver (Gemini: confirmed, one `bug:low` note) | none for security; four `bug:low` tracker notes | - |
| 28 | Core control plane | dom0's third-party Fedora 41 packages | covered | covered | covered | EXP-U38, EXP-U38-ver (893 source packages classified; 1,799-row CVE table) | none new | - |
| 29 | Core control plane | In-place upgrade from R4.2 | covered | covered | covered | EXP-U25, EXP-U25-ver | none new | - |
| 30 | Core control plane | Preloaded disposables | covered | covered | covered | EXP-U7; advisories 01, 49; EXP-U36 (on `main`) | none new | - |
| 31 | Core control plane | RemoteVM and relay qubes | covered | covered | covered | ADV20-REMOTEVM; advisory 20 | none new | - |
| 32 | Core control plane | The R4.4 development branches run live | covered | covered | covered | EXP-U34, EXP-U34-ver (signed weekly ISO, 19 open PRs re-run; base image on aws4) | none for the lab (aws4 did not answer at 00:57 UTC) | - |
| 33 | Core control plane | Newer features on `main`: deferred templates, `qubes.Log`, QubesDB `vm-config` | partly | partly | covered | EXP-U36; R4: EXP-U63 (all six findings reproduce on `main`, 01 holds as security in three directions); EXP-U63-ver blocked (01 partly live, 02 to 06 from records); R5: EXP-U36-VER-GPT and -GPT2 stopped on OpenAI's content filter; EXP-U36-LIVE-RUN (Claude ran the commands on perf3bm, GPT 6.3 Astra gave verdicts): 03 absent, 04 present, 01, 02 and 06 not applicable on 4.3.2, 05 no verdict (GPT declined); 19:40 update: R44-LAB-EXP-U36-20261217 ran environment B on a fresh R4.4.1 install on aws (KSM off; Claude Opus 5.5 ran it, GPT 6.3 Astra judged): 01 and 02 present, 05 the present case on both releases, 06 (a) absent, (b) and (d) present, (c) no verdict; proof page `proofs/QubesOS__EXP-U36-live-verdict` with VERDICT-GPT.md and VERDICT-GPT-B.md published at tracker 5633eb3b (R44-LAB-EXP-U36-20261217/SUMMARY.md) | items 03 and 04 not run on R4.4 (not in that brief); 06 (c) has no verdict (the lane's unverified reading: the journald rate-limit window); EXP-U36 items are `bug:low` | none |
| 34 | GUI, audio, devices | GUI daemon, shmoverride, clipboard, tray, icons, notifications | covered | covered | covered | EXP-U10, EXP-U22 (fuzzing against a real X server, `main` 4d8c251 included, with the protocol 1.9 clipboard images); EXP-U34 | none new | - |
| 35 | GUI, audio, devices | dom0 GUI management tools | covered | covered | covered | EXP-U14 and verifiers; R4: UPSTREAM-DELTA-GAP-20261216 (qubes-manager #480, #481, Global Config #345) | none new | - |
| 36 | GUI, audio, devices | GUI agent in Linux qubes and in the stub domain | covered | covered | covered | EXP-U22 (`main` 2ff799a with PNG clipboard conversion); advisories 09, 29, 30, 38 | none new | - |
| 37 | GUI, audio, devices | Screen lock, suspend and resume | covered | covered | covered | EXP-U5, IF9, EXP-U27, EXP-U50 finding 02 | several monitors and display hotplug (qubes-issues#8225) | - (hardware) |
| 38 | GUI, audio, devices | Other dom0 desktops: KDE, i3, AwesomeWM | partly | covered | covered | EXP-U50, EXP-U50-ver (i3, AwesomeWM); R4: EXP-U65, EXP-U65-ver (KDE Plasma 6.4.4; advisory 90, opt-in) | none for coverage | - |
| 39 | GUI, audio, devices | GUI domains: sys-gui, sys-gui-vnc, sys-gui-gpu | covered | covered | covered | EXP-U50, EXP-U50-ver (VNC GUI domain on bare metal); EXP-U51 finding 01 | sys-gui-gpu needs a GPU to pass through | - (hardware) |
| 40 | GUI, audio, devices | VirtIO-GPU and Wayland stack for R4.4: `qubes-virtgpu-host`, `qubes-vhost-frontend`, `vhost`, `rust-vmm-xen`, `rust-vmm` | covered | partly | covered | EXP-U35, EXP-U35-ver, EXP-U35-XFAM at frontend `890f069`, vhost `479090d`, rust-vmm-xen `96695ad`, rust-vmm `f811a5d`, virtgpu-host `b81683f` (the last four are still the heads); R5: EXP-U70 (Opus: frontend `890f069..2df70bc`, four commits, no new class) and EXP-U70-ver (Gemini: confirmed; the heads still can't run together) | the pieces still don't interoperate (no vhost-user backend channel, no `SHMEM_MAP`, no toolstack entries): re-open trigger, plus the GPU path | - (re-open trigger; hardware) |
| 41 | GUI, audio, devices | Wayland agent and `qubes-gui-rust` (not shipped in 4.3) | covered | covered | covered | sub-a2; EXP-U10; proof `QubesOS__qubes-gui-agent-wayland__1` | none while unshipped | - |
| 42 | GUI, audio, devices | Audio: pacat-simple-vchan, PipeWire, sys-audio | covered | covered | covered | QSB-folder advisory 05; EXP-U5; L2-e2e-gui; EXP-U23 | none new | - |
| 43 | GUI, audio, devices | Input proxy from the USB qube | covered | covered | covered | EXP-U10 (ASan harness); I3-e2e; R5: UPSTREAM-DELTA-20261217T0257Z (sudoers rule moved to `%qubes`, no boundary change) | none new | - |
| 44 | GUI, audio, devices | CTAP and U2F proxy | covered | covered | covered | EXP-U44, EXP-U44-ver (software CTAP2.1 key on bare metal) | a physical key (optional) | - (hardware) |
| 45 | GUI, audio, devices | USB proxy (qvm-usb) | covered | covered | covered | EXP-U2 finding 01; IF4; advisory 13; R4: revert `9d4e53d` read by the 16 Dec delta review | none new | - |
| 46 | GUI, audio, devices | Video companion | covered | covered | covered | L2-e2e-gui; EXP-U10; advisory 33 | none new | - |
| 47 | Networking | Firewall, sys-net, sys-firewall, DNS, IPv6 | covered | covered | covered | EXP-U6, L4-e2e-net, IF5; EXP-U40; EXP-11352-ORDER; R4: EXP-U59, EXP-U59-ver (minimal-template firewall and net qubes under traffic, bare metal) | none new | - |
| 48 | Networking | Network path while the system changes state | covered | partly | covered | EXP-U27, EXP-U27-ver; IF10; EXP-11352-ORDER; R5: EXP-U73 (Gemini: live clock-step matrix with a local Tor network on perf2bm) and EXP-U73-ver (Opus: live on perf3bm; EXP-U73-01 and -02 downgraded to `bug:low`) | HVM clients through net-qube restarts (low) | - |
| 49 | Networking | Updates proxy | covered | covered | covered | EXP-U6 (live); EXP-U59-ver (tinyproxy in sys-whonix) | none | - |
| 50 | Networking | VPN qubes and the forum's VPN guides | covered | covered | covered | advisories 03/01 to 03/03; ledger e5 (23 topics) | none new | - |
| 51 | Networking | Whonix and Kicksecure | covered | partly | covered | ledgers s8, e1, e2 (70 repositories, all at their audited commit on 17 Dec); EXP-U15, EXP-U15-ver; R4: EXP-U59, EXP-U59-ver (sys-whonix fail-closed gap, part of qubes-issues#2248); R5: EXP-U73 (`icon-pack-dist` 57 of 57 files clean; `desktop-config-dist` 98 files, two `bug:low`) and EXP-U73-ver (confirmed, line numbers corrected) | none for coverage | - |
| 52 | Networking | Mirage firewall, dnshole, miragevpn, ssh-agent | covered | covered | covered | ledger e3; Q-mirage, L6-e2e-mirage; MV2 | none (the maintainers asked for issues first) | - |
| 53 | Boot and firmware | Installer and first boot | covered | covered | covered | EXP-U9, EXP-U42 (UEFI install from the signed ISO); R4: qubes-anaconda-addon#30 merged 16 Dec | none new | - |
| 54 | Boot and firmware | dom0 initramfs, dracut and GRUB on BIOS boots | covered | covered | covered | EXP-U3, EXP-U9; proofs `dracut-lvm-system-devices*` | none new | - |
| 55 | Boot and firmware | UEFI boot: `xen.efi`, unified image, kernel-install | covered | covered | covered | EXP-U42, EXP-U42-ver (OVMF, test-key Secure Boot); REV-255-UKI | real `pesign`; the backup and update-channel UUID routes were reasoned, not run | - |
| 56 | Boot and firmware | Anti Evil Maid and TrenchBoot | covered | covered | covered | EXP-U48, EXP-U48-ver (swtpm); R4: EXP-U64's 14-boot AEM tamper matrix | a measured launch (DRTM) | - (hardware) |
| 57 | Boot and firmware | Heads | covered | covered | covered | EXP-U48, EXP-U48-ver (QEMU TPM2 board, nine tamper cases) | none new | - |
| 58 | Boot and firmware | coreboot and Dasharo | partly | covered | covered | R4: EXP-U64, EXP-U64-ver (four ROMs on QEMU q35 with swtpm; SeaBIOS CBFS payloads run unmeasured, `sec:low`, mail item whose writer lane was declined; coreboot CRTM gap `bug:mid`) | chipset locks, Boot Guard, PSB, SMM lockdown | - (hardware) |
| 59 | Boot and firmware | fwupd's Qubes plugin | covered | covered | covered | EXP-U3, EXP-U3-ver; advisory 32; EXP-U48 | none new | - |
| 60 | Boot and firmware | Firmware and microcode packaging | covered | covered | covered | EXP-U24; coverage ledger | none | - |
| 61 | Management | Salt | covered | covered | covered | `audit/phase2/admin-salt.md`; ledger s5a; EXP-U17 | user-reported Salt bugs: row 93 | - |
| 62 | Management | qubes-ansible | covered | covered | covered | ledger s5a; advisory 42; EXP-U45 | user-reported Ansible bugs: row 93 | - |
| 63 | Management | The qubesos Ansible collection | partly | covered | covered | EXP-U45; R4: EXP-U45-ver verified, submitted as QubesOS/qubes-ansible#60 (EXP-U61 not needed) | none | - |
| 64 | Build and release | qubes-builderv2, executors, plugins | covered | covered | covered | EXP-U46, EXP-U46-ver; R4: #275 and #276 merged 16 Dec (close our #273 and #274 cases; one reliability lead, UPSTREAM-DELTA-REVIEW-20261216) | runner configuration is not in these repositories | - |
| 65 | Build and release | ISO build and template signature checks | covered | covered | covered | sub-f1, sub-vf1; advisory 63; R4: `verify-templates` (#275) | none new | - |
| 66 | Build and release | CI and infrastructure code | covered | covered | covered | sub-f1 (`qubes-continuous-integration`, `openqa-tests-qubesos` infra scope, mirrors); EXP-U46 | runner configuration not visible; `tests-hw-setup` (test-lab Salt) not read, low | - |
| 67 | Build and release | Release verification and `qubes-secpack` | covered | covered | covered | EXP-U28 finding 06; EXP-U34 | none | - |
| 68 | Templates | Fedora templates at run time | covered | covered | covered | EXP-U6, EXP-U7, EXP-U12 | none new | - |
| 69 | Templates | Debian templates, minimal and GNOME flavours | partly | covered | covered | EXP-U40, EXP-U40-ver; R4: EXP-U59, EXP-U59-ver (minimal-template firewall and net qubes enforce client rules under traffic; Whonix 18 inventories) | `debian-12-xfce` and `fedora-44-gnome` only at repository level (low) | - |
| 70 | Templates | Flatpak and GNOME Software | covered | covered | covered | EXP-U40, EXP-U40-ver | the GSoC install-software UI (qubes-manager#460 and builder PRs) when it merges | - |
| 71 | Templates | Arch template and builder | covered | covered | covered | ledger e4; advisory 53 | none new | - |
| 72 | Templates | Gentoo template and overlay | covered | covered | covered | sub-a2; L8-e2e-build-boot; advisory 62 | none new | - |
| 73 | Templates | NixOS templates (community) | covered | covered | covered | ledger c2; advisory 54 | none new | - |
| 74 | Templates | Devuan template (community) | covered | covered | covered | `docs/community-devuan-template-audit.md` | none | - |
| 75 | Templates | Kali and other recipes | covered | covered | covered | EXP-U52, EXP-U52-ver, EXP-U52-XFAM | none new | - |
| 76 | Windows | Qubes Windows Tools | covered | covered | covered | ledger s7; EXP-U11; EXP-U33 (Windows 11 on bare metal) | Windows 10 and Server not tested | - |
| 77 | Windows | Xen Windows PV drivers | covered | covered | covered | EXP-U33, EXP-U33-ver, EXP-U33-XFAM (xenvbd F01 `sec:mid`) | none for coverage | - |
| 78 | Windows | QWT-NG | covered | covered | covered | EXP-U33, EXP-U33-ver | none new | - |
| 79 | Windows | qvm-create-windows-qube | covered | covered | covered | sub-f7; advisory 63 | none new | - |
| 80 | Cross-qube apps | File copy, open in qube, open URL, converters | covered | covered | covered | ledger s6; EXP-U12, EXP-U13; IF2; R4: img-converter #27 and pdf-converter #67 merged; R5: UPSTREAM-DELTA-20261217T0257Z read the new dom0 tool `qvm-set-wallpaper` (same `qubes.GetImageRGBA` parser; hardening note only) | none new | - |
| 81 | Cross-qube apps | Split GPG, Split GPG2, Split SSH | covered | covered | covered | `audit/phase2/split-gpg.md`; advisories 07, 14, 58 | none new | - |
| 82 | Cross-qube apps | YubiKey login | covered | covered | covered | L1a-yubikey-remote-splitgpg | screen locker and login manager not run | - (hardware) |
| 83 | Cross-qube apps | split-browser | covered | covered | covered | EXP-U53, EXP-U53-ver | Mullvad Browser not run | - |
| 84 | Cross-qube apps | Smaller Qubes and contrib apps | covered | covered | covered | `audit/tcb/dom0-bom-remaining-tcb.md`; ledgers e3, e4; advisories 35, 42, 57; R5: UPSTREAM-DELTA-20261217T0257Z read the Thunderbird MailExtension rewrite (no new boundary) | none new | - |
| 85 | Friends and community | SecureDrop Workstation | partly | covered | covered | R4: EXP-U58, EXP-U58-ver (the seven items EXP-U37 left, run live on `make dev-all`; five non-security findings; EXP-U37-04 re-run by another family) | none for coverage | - |
| 86 | Friends and community | shared-folders (Rudd-O) | covered | covered | covered | K1b-e2e; advisory 56 | none new | - |
| 87 | Friends and community | The other community tools (34 repositories) | covered | covered | covered | ledgers c1, c2, c3; advisories 54 to 57, 62, 64 | none new | - |
| 88 | Friends and community | qubes-mcp | covered | covered | covered | EXP-U43, EXP-U43-ver, EXP-U43-XFAM | none new | - |
| 89 | Friends and community | RF Swift, Terraform provider, qubes-air, qubes-task | covered | covered | covered | EXP-U52, EXP-U52-ver, EXP-U52-XFAM | cloud and remote-agent paths mocked | - |
| 90 | Documentation | Official documentation recipes | covered | covered | covered | EXP-U28, EXP-U51, EXP-U28-ver | some pages read only under host load | - |
| 91 | Documentation | Forum guides on networks and VPNs | covered | covered | covered | ledger e5; advisories 03/01 to 03/03 | none new | - |
| 92 | Documentation | Forum guides that change dom0 | covered | covered | covered | EXP-U30; EXP-U51 | guides ranked 32 and lower (under 11,000 views each) | - |
| 93 | User-reported issues | User-reported non-security bugs | tracker-only | tracker-only | tracker-only | user decision of 14 Dec: non-security submissions stopped | tracker notes only | none |
| 94 | Friends and community | qubes-bsd-guests (OpenBSD drops) | partly | covered | covered | R4: EXP-U66, EXP-U66-ver (drop 2 ships drop 1's base without errata, covered by the unposted COMMUNITY-SEC-DRAFT; clipboard, audio and USB run live) | none for coverage | - |
| 95 | Hypervisor | R4.4 hypervisor: Xen 4.19.6 to 4.22.0 code a guest or stub domain reaches | uncovered | partly | covered | R4: EXP-U56, EXP-U56-ver (1,337 changed functions; 64 diffs in full, 68 by hunks; 0 fuzz crashes; XTF identical; F01 FRED stale event data across PV domains on emulated FRED, held private for the user's decision); R5: EXP-U71 (Gemini: 43 guest-facing files of the 68 read in full, 25 shown not guest-reachable; every FRED entry, exit and event-data path) and EXP-U71-ver (Opus: F02 PV IBPB skip confirmed and narrowed to `sec:low`, F01 SYSENTER IF downgraded to `bug:low`); F02 mailed to security@xenproject.org at 18:56Z (JUDGE-QUEUE/done/EXP-U71-ver-fred-pv-ibpb-entry.md) and ruled intended by the project (private reply; see the submission table) | real FRED hardware | - (hardware) |
| 96 | Core control plane | dom0 side of `qubes-vm-update` and the Update tool | partly | covered | covered | R4: EXP-U62, EXP-U62-ver (no escape or spoofing on 4.3.26 or `main`; two `bug:low`) | `qubes-dom0-update` through a real UpdateVM (row 27) | - |
| 97 | GUI, audio, devices | R4.4 kernel side of the VirtIO stack: QubesOS/linux-next `qubes-dev` (evtchn eventfd, gntdev dma-buf eventfd, privcmd ioeventfd, grant-table fixes, virtio-mmio over xenbus): guest to backend-domain kernel, backend to guest | (new) | uncovered | covered | none: EXP-U35 recorded that the kernel patches were not public; the branch appeared on 14 Dec (25 commits by the Qubes developer) and was cloned blobless on 17 Dec; R5: EXP-U70 (Opus: all 26 `qubes-dev` commits, nested Xen 4.19.6-9 arms; F01 privcmd ioreq page aliases a dom0 RAM page, `sec:low`) and EXP-U70-ver (Gemini: F01 confirmed and widened to `i_mmap` corruption; new `bug:low` gntdev overflow); F01 posted as QubesOS/qubes-issues#11422 at 18:28Z (JUDGE-QUEUE/done/EXP-U70-F01-ISSUE-WRITER-20261217.md) | the GPU path (hardware); an end-to-end run once the stack interoperates | - (hardware; re-open trigger) |
| 98 | Hypervisor | QubesOS/xen `dev-qubes`: upstream staging of November 2026 plus 56 Qubes commits for the next release | (new) | partly | covered | coverage ledger PARTIAL; the R4.3 queue (s1, 80 patches) and the `main` queue (EXP-U16, 64 patches) read; R5: EXP-U71 (all 56 Qubes commits matched by patch-id, the 9 others read; N01 cpufreq fallback, D01 duplicate of qubes-vmm-xen#226) and EXP-U71-ver (Opus: N01 confirmed, matches the user report qubes-issues#10350) | none for security; N01 is a `bug:mid` tracker note | - |

## 2. Inputs outside the 15 Dec map

### 2.1 The 78 QubesOS repositories that were outside `/srv/qubes-lab/repos` until 17 Dec

The orchestrator's list (`repos-not-audited-20261217.txt`, checked 17 Dec 00:2x UTC) against the clones at 00:55 UTC: 55 are now cloned (fetched 00:15 UTC) and 23 are not; all 23 are build logs, website, tracker or document repositories. `linux-next` is cloned blobless into `/srv/qubes-lab/forks/linux-next`. Whether a package ships was read from `qubes-builderv2/example-configs/qubes-os-r4.3.yml`, `qubes-os-main.yml` and `qubes-os-r4.2.yml`; earlier reviews come from the coverage ledger (`R/A-coverage/coverage-ledger.json`, 369 records), which already knew 75 of the 78.

Update of 17 Dec 19:40 UTC: `linux-next` moved from `/srv/qubes-lab/forks` into `/srv/qubes-lab/repos` (`forks/linux-next` is a symlink to it since 19:32Z). The six-hourly `scripts/refresh_repos.sh` fetches every git directory under `/srv/qubes-lab/repos`, so it now fetches `linux-next` too. All 18 security-relevant repositories of this table (the 3 rated gap and the 15 rated covered elsewhere) are in `/srv/qubes-lab/repos` (checked by directory at 19:4x UTC).

| Repository | Last push | Cloned 17 Dec | Rating | Reason |
|---|---|---|---|---|
| `build-logs-devel` | 2026-12-16 | no | no code | build logs |
| `build-logs43` | 2026-12-16 | no | no code | build logs |
| `build-logs-secondary` | 2026-12-16 | no | no code | build logs |
| `openqa-tests-qubesos` | 2026-12-16 | yes | covered elsewhere | openQA test code that runs on test machines; infrastructure scope read by sub-f1 (row 66); 2 commits since 14 Dec (Arch test dependencies) |
| `qubes-issues` | 2026-12-16 | no | no code | issue tracker |
| `qubesos.github.io` | 2026-12-16 | no | no code | website |
| `qubes-posts` | 2026-12-16 | no | no code | blog posts |
| `qubes-python-pytest-asyncio` | 2026-12-15 | yes | no boundary | new 15 Dec: test-only dom0 backport for pytest 9, one metadata patch |
| `qubes-pytest` | 2026-12-15 | yes | no boundary | new 15 Dec: test-only dom0 backport (pytest 9.1.1), one metadata patch |
| `qubes-doc` | 2026-12-15 | yes | no code | documentation; its recipes are row 90 |
| `linux-next` | 2026-12-14 | yes (blobless; moved from forks on 17 Dec) | gap | `qubes-dev` branch (14 Dec) carries the R4.4 VirtIO-GPU kernel patches: row 97, EXP-U70; the rest is upstream linux-next (blobless clone, now in `/srv/qubes-lab/repos`, with a symlink left at `/srv/qubes-lab/forks/linux-next`) |
| `qubes-vhost-frontend` | 2026-12-14 | yes | gap | `xenbus` branch has 3 commits after EXP-U35's `890f069` (row 40, EXP-U70) |
| `build-logs-tertiary` | 2026-12-14 | no | no code | build logs |
| `rust-vmm-xen` | 2026-12-12 | yes | covered elsewhere | EXP-U35 and sub-a1 read `virtio-pvh` `96695ad`, still the head (row 40) |
| `vhost` | 2026-12-11 | yes | covered elsewhere | EXP-U35 read `xen-frontend` `479090d`, still the head (row 40) |
| `rust-vmm` | 2026-12-07 | yes | covered elsewhere | EXP-U35 and sub-a1 read `os-handle` `f811a5d`, still the head (row 40) |
| `qubes-attachment` | 2026-12-07 | no | no code | website images and PDFs |
| `qubes-continuous-integration` | 2026-11-26 | yes | covered elsewhere | GitLab CI templates; sub-f1 and EXP-U46 (row 66) |
| `xen` | 2026-11-22 | yes | gap | `dev-qubes` = upstream staging of November 2026 plus 56 Qubes commits; ledger PARTIAL (row 98, EXP-U71) |
| `qubes-vmm-xen-stubdom-legacy` | 2026-11-10 | yes | no boundary | MiniOS stub domain, built only for EOL R4.1 (not in the R4.3 or `main` builder configs); read by sub-a2 |
| `build-logs42` | 2026-11-06 | no | no code | build logs |
| `qubes-lvm2` | 2026-11-04 | yes | covered elsewhere | LVM2 2.03.38 rebuilt for R4.4 only, no Qubes patches; sub-a2 clean; the qube-volume scanning boundary is rows 23 and 54 |
| `build-commands-status` | 2026-09-11 | no | no code | empty status repository |
| `qubes-lorax` | 2026-09-01 | yes | covered elsewhere | built for R4.2's Fedora 37 host only; its four signature-check patches were read by sub-f1 (row 65) |
| `qubes-dnf` | 2026-09-01 | yes | no boundary | R4.1 Debian UpdateVM backport, not built for R4.3; runs in the untrusted UpdateVM; sub-a2 clean |
| `qubes-libdnf` | 2026-09-01 | yes | no boundary | same R4.1 Debian UpdateVM backport (rpmdb in the home directory); sub-a2 clean |
| `qubes-libsolv` | 2026-09-01 | yes | no boundary | same R4.1 Debian UpdateVM backport; sub-a2 clean |
| `qubes-libcomps` | 2026-09-01 | yes | no boundary | same backport; build-only patches |
| `qubes-librepo` | 2026-09-01 | yes | no boundary | same R4.1 Debian UpdateVM backport; sub-a2 clean |
| `qubes-python-daemon` | 2026-09-01 | yes | no code | packaging only |
| `qubes-python-lockfile` | 2026-09-01 | yes | no code | packaging only |
| `qubes-python-u2flib-host` | 2026-09-01 | yes | no boundary | not in the R4.2 or R4.3 configs; R4.3's U2F proxy uses python-fido2 (row 44) |
| `qubes-python-quamash` | 2026-09-01 | yes | no code | packaging only |
| `qubes-python-xcffib` | 2026-09-01 | yes | no code | packaging only |
| `qubes-python-cffi` | 2026-09-01 | yes | no code | packaging only |
| `qubes-infrastructure-mirrors` | 2026-07-29 | yes | covered elsewhere | mirror sync on the project's servers; packages and metadata are signed; sub-f1 (row 66) |
| `tests-hw-setup` | 2026-05-08 | yes | no boundary | Salt for the openQA hardware lab (KVM-over-IP patches); not on user systems; not read, low |
| `updates-status-devel` | 2025-12-17 | no | no code | status tracker |
| `qubes-hcl` | 2025-06-22 | no | no code | hardware compatibility data |
| `qubes-libwnck3` | 2025-06-08 | yes | no boundary | dom0 window-icon library, built for R4.2 only (unsupported since 21 Jun 2026) |
| `qubes-system76-firmware` | 2025-02-20 | yes | covered elsewhere | no builder config ships it; its `qubes` branch was read by sub-a2 (clean) |
| `qubes-dracut` | 2025-02-17 | yes | covered elsewhere | built for R4.2 only; sub-a2 (10 backports, clean); R4.3's dracut is row 54 |
| `qubes-gentoo` | 2024-12-10 | yes | covered elsewhere | README only; the overlays on its release branches are row 72 (sub-a2) |
| `qubes-builder` | 2024-11-16 | yes | no boundary | Builder v1 for EOL releases |
| `qubes-g2g-report` | 2024-11-06 | yes | no boundary | CI report generator, no qube input |
| `build-logs` | 2024-08-05 | no | no code | build logs |
| `qubes-openssh` | 2024-07-08 | yes | no boundary | built for R4.2 only; sshd is not an inter-qube interface |
| `qubes-template-configs` | 2024-01-31 | yes | covered elsewhere | Builder v1 template configs; sub-a8 (clean) |
| `qubes-rpm` | 2024-01-24 | yes | no boundary | dom0 rpm hardening backports for EOL R4.0 and R4.1; R4.3 uses Fedora 41's rpm (rows 27, 28) |
| `qubes-xorg-x11-drv-intel` | 2023-12-27 | yes | no boundary | dom0 X driver, built for R4.2 only |
| `qubes-xorg-x11-drv-amdgpu` | 2023-12-27 | yes | no boundary | dom0 X driver, built for R4.2 only |
| `qubes-windows-tools-cross` | 2023-12-27 | yes | no boundary | legacy QWT cross-build scaffolding (2023); today's QWT is rows 76 to 78 |
| `qubes-plymouth` | 2023-12-27 | yes | no boundary | dom0 boot splash, built for R4.2 only; no qube input |
| `qubes-builder-gentoo` | 2023-11-20 | yes | covered elsewhere | sub-a2; advisory 62 (row 72) |
| `qubes-gui-agent-wayland` | 2023-10-16 | yes | covered elsewhere | row 41 (sub-a2, EXP-U10); not shipped |
| `qubes-tpm2-tss` | 2023-09-16 | yes | covered elsewhere | packaging only, not built for R4.3 (AEM uses Fedora 41's tpm2-tss); sub-a2 |
| `qubes-builder-github` | 2023-09-14 | yes | no boundary | Builder v1 webhook service (2023); today's plugin is row 66 |
| `qubes-nautilus` | 2023-03-23 | yes | no boundary | two UI patches, R4.1 era |
| `qubes-zlib` | 2023-01-10 | yes | no code | packaging only (R4.1) |
| `qubes-efitools` | 2022-12-05 | yes | no code | packaging only; sub-a2 |
| `qubes-alsa-utils` | 2022-12-05 | yes | no code | packaging only |
| `qubes-alsa-sof-firmware` | 2022-12-05 | yes | no code | packaging only |
| `qubes-alsa-lib` | 2022-12-05 | yes | no boundary | three config patches; not in the R4.2 or R4.3 configs |
| `updates-status` | 2022-11-29 | no | no code | status tracker |
| `qubes-builder-windows` | 2022-11-29 | yes | no boundary | legacy Windows builder, replaced by the builderv2 Windows executor |
| `qubes-vmm-xen-win-pvdrivers-xeniface` | 2022-11-29 | yes | no boundary | obsolete fork; the shipped drivers are row 77 |
| `qubes-xdotool` | 2022-11-28 | yes | no code | packaging only |
| `qubes-tpm2-tools` | 2022-07-31 | yes | no code | packaging only; sub-a2 |
| `qubes-architecture` | 2022-04-08 | no | no code | one architecture document |
| `qubes-linux-repo-archlinux` | 2022-01-08 | yes | no boundary | server-side repository scripts (2022) |
| `qubes-translated` | 2021-08-15 | no | no code | translated website text |
| `.github` | 2020-09-14 | no | no code | organisation profile |
| `qubes-diagrams` | 2020-09-13 | no | no code | diagrams |
| `old-qubes-python-u2flib-host` | 2018-09-10 | no | no boundary | obsolete 2018 fork, not shipped |
| `training-materials` | 2017-03-15 | no | no code | slides |
| `build-issues` | 2016-12-12 | no | no code | empty issue tracker |
| `qubes-vmm-xen-win-pvdrivers-xenbus` | 2015-09-14 | yes | no boundary | obsolete 2015 fork; the shipped drivers are row 77 |
| `qubes-roadmap` | 2015-08-03 | no | no code | empty |

Totals: no code 33, no boundary 27, covered elsewhere 15, gap 3. The gaps are `linux-next` (row 97), `xen` (row 98) and `qubes-vhost-frontend` (row 40), briefed in EXP-U70 and EXP-U71.

### 2.2 Whonix and Kicksecure organisations against the clones and rows 51 and 48

GitHub on 17 Dec 00:5x UTC (anonymous API, three calls): the Whonix organisation has 30 repositories (2 archived) and Kicksecure 92 (7 archived), so 113 are active. 67 of them are cloned in `/srv/qubes-lab/repos`; the coverage ledger has 70 Whonix and Kicksecure records, all AUDITED, and none of the cloned repositories has a commit after its audited commit (checked 17 Dec 00:49 UTC). The build list of the images (`derivative-maker/.gitmodules`, 82 submodules) names 18 of the 46 that are not cloned.

What the Qubes templates install decides relevance. `qubes-template-whonix` installs `whonix-gateway-qubes-gui-lxqt` and `whonix-workstation-qubes-gui-lxqt` (`04_install_qubes_post.sh:118-120`). The dependency closure of those two meta packages over `anon-meta-packages` and `kicksecure-meta-packages` (Depends, Pre-Depends, Recommends) reaches two never-cloned packages, `desktop-config-dist` and `icon-pack-dist`, both through `dist-general-gui-all`. `browser-choice` is pulled only by the non-Qubes desktop meta packages.

The task named rows 34 and 51 for this comparison. Row 34 in both earlier plans is the GUI daemon and has no Whonix content, so the comparison here is against row 51, with the Whonix items of rows 47, 48 and 69.

| Org | Repository | Last push | In the image build list | Rating | Reason |
|---|---|---|---|---|---|
| Kicksecure | `age-api` | 2026-05-20 | yes | no boundary in Qubes | new (May); no Qubes-Whonix meta package depends on it |
| Kicksecure | `anon-shared-build-apt-sources-tpo` | 2026-05-20 | yes | no boundary in Qubes | build-time Tor Project APT source and key for derivative-maker builds; the Qubes templates install from Whonix's repository |
| Kicksecure | `binaries-freedom` | 2026-05-20 | yes | no boundary in Qubes | prebuilt binaries for derivative-maker images; no Qubes-Whonix meta package depends on it |
| Kicksecure | `browser-choice` | 2026-12-03 | yes | no boundary in Qubes | pulled only by `kicksecure-general-gui-all` and `dist-nonqubes-gui-all`, outside the Qubes-Whonix closure |
| Kicksecure | `calamares-settings-debian` | 2026-05-20 | yes | no boundary in Qubes | ISO installer settings for Kicksecure |
| Kicksecure | `desktop-config-dist` | 2026-12-03 | yes | gap | Python, pushed 3 Dec; installed in both Qubes-Whonix 18 templates through `dist-general-gui-all` (EXP-U73) |
| Kicksecure | `developer-meta-files` | 2026-12-04 | yes | no boundary in Qubes | developer and repository tools |
| Kicksecure | `dist-system-metadata` | 2026-12-04 | yes | no code | empty or metadata only; no meta package depends on it |
| Kicksecure | `genmkfile` | 2026-12-04 | yes | no boundary in Qubes | Debian packaging helper (build time) |
| Kicksecure | `grml-debootstrap` | 2026-09-29 | yes | no boundary in Qubes | image build wrapper for derivative-maker; Qubes templates are built by qubes-template-whonix |
| Kicksecure | `grml-debootstraptest` | 2026-05-24 | yes | no boundary in Qubes | raw-image tests for derivative-maker |
| Kicksecure | `icon-pack-dist` | 2026-05-20 | yes | gap (small) | installed in both Qubes-Whonix 18 templates through `dist-general-gui-all`; icons and desktop integration (EXP-U73) |
| Kicksecure | `libvirt-dist` | 2026-12-04 | yes | no boundary in Qubes | KVM libvirt XML |
| Kicksecure | `lxqt-wayland-session` | 2026-05-20 | yes | no boundary in Qubes | experiment, not in the Qubes-Whonix closure |
| Kicksecure | `mediawiki-shell` | 2026-12-04 | yes | no code for users | wiki editing tool |
| Kicksecure | `virtualbox-guest-additions-iso` | 2026-12-04 | yes | no boundary in Qubes | VirtualBox only |
| Whonix | `Whonix-Installer` | 2026-08-17 | yes | no boundary in Qubes | Windows and VirtualBox installer |
| Whonix | `Whonix-Starter` | 2026-09-22 | yes | no boundary in Qubes | Windows and VirtualBox starter |
| Kicksecure | `.github` | 2024-04-01 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `apparmor.d` | 2026-05-12 | no | no boundary in Qubes | full AppArmor profile set, not shipped |
| Kicksecure | `canary` | 2026-11-28 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `derivative-maker` | 2026-12-04 | no | no boundary in Qubes | build tool for the Kicksecure and Whonix images (both orgs); the Qubes templates install Whonix's signed packages through qubes-template-whonix |
| Kicksecure | `discourse-kicksecure-onion-host-support` | 2023-02-23 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `discourse-multi-hostname-canonical` | 2026-07-03 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `ExternalRedirect` | 2022-09-25 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `kicksecure-discourse-html-backup` | 2026-12-16 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `kicksecure-wiki-backup` | 2026-12-03 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `kicksecure-wiki-backup-media` | 2026-09-25 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `kicksecure.github.io` | 2023-06-14 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `live-build` | 2026-06-30 | no | no boundary in Qubes | live ISO builds |
| Kicksecure | `mediawiki-extensions-CookieToBodyClass` | 2023-01-27 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `mediawiki-extensions-CSS` | 2026-09-13 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `mediawiki-extensions-Purge` | 2023-01-30 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `mediawiki-extensions-SaneCase` | 2026-04-28 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `mediawiki-link-to-archive` | 2025-08-05 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `proposals` | 2025-01-10 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Kicksecure | `vpn-firewall` | 2017-11-06 | no | no boundary in Qubes | 2017, not shipped |
| Whonix | `.github` | 2024-04-01 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Whonix | `canary` | 2026-11-28 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Whonix | `derivative-maker` | 2026-12-04 | no | no boundary in Qubes | build tool for the Kicksecure and Whonix images (both orgs); the Qubes templates install Whonix's signed packages through qubes-template-whonix |
| Whonix | `discourse-whonix-onion-host-support` | 2019-01-22 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Whonix | `updates-status` | 2026-05-02 | no | no code | status tracker |
| Whonix | `whonix-discourse-html-backup` | 2022-12-18 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Whonix | `whonix-wiki-backup` | 2026-12-03 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Whonix | `whonix-wiki-backup-media` | 2026-05-20 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |
| Whonix | `whonix.github.io` | 2023-06-14 | no | no code | website, wiki or forum backup, MediaWiki or Discourse extension, canary or proposals |

Totals for the 46: no code 24, no boundary in Qubes 19, gap 1, gap (small) 1, no code for users 1. Row 51 is partly covered only for `desktop-config-dist` and `icon-pack-dist`; EXP-U73 takes them with the open time-sync item of row 48.

### 2.3 Commits since 14 Dec that cross a boundary

`git log --since=2026-12-14T00:00Z --no-merges` over every remote branch of all 260 clones on aws (fetched 16 Dec 21:xx UTC, 56 newer clones 17 Dec 00:15 UTC) gives 73 commits in 19 repositories by committer date, plus the `linux-next` fork. Commits merged later with older dates, such as qubes-desktop-linux-manager#345, are in the delta reviews. The two delta reviews of 16 Dec (UPSTREAM-DELTA-REVIEW-20261216 for 55 commits on the default branches from 14 Dec 04:45 to 16 Dec 14:55 UTC, UPSTREAM-DELTA-GAP-20261216 for 23 commits up to 21:45 UTC) and UPSTREAM-DELTA-REVIEW-20261214 (which has `0958ccbc`) already read every default-branch commit of the audited repositories and found nothing that lets one qube reach another or dom0. What is left is on non-default branches or in repositories that weren't cloned:

| Repository and branch | Commits | What | Boundary | Checked by | Left for |
|---|---|---|---|---|---|
| `qubes-vhost-frontend` `xenbus` | `c59878a`, `2df70bc`, `828e430` (14 Dec) | NOTIFY handled early to avoid a race with the kernel ioeventfd handler; kernel ioeventfd handlers disabled cleanly; `VIRTIO_F_QUBES_PAYLOAD_POOL` | guest (virtio frontend) to the backend daemon that serves all guests | nobody (EXP-U35 stopped at `890f069`) | EXP-U70 |
| QubesOS/linux-next `qubes-dev` | 25 commits by the Qubes developer (14 Dec) and two xenbus commits (Aug) | evtchn eventfd ioctl, gntdev dma-buf release eventfd, privcmd ioeventfd race and PV-domain crash fixes, grant-table tail-run fixes (`Fixes: 02a9e681a3f7`, mainline code), virtio-mmio over xenbus, payload pool, drm/virtio dma-buf and blob changes, udmabuf limits | guest to backend-domain kernel (dom0 when the backend runs there), backend to guest | nobody | EXP-U70 |
| `qubes-vmm-xen` `release4.3` | `6891a9a` (XSA-537, 538), `b65c59e` (4.19.6-8), `b645d88` (XSA-552), `60777e8` (4.19.6-9), `3bc16d3` (Arch build deps) | December XSA fixes for R4.3 | guest to Xen | EXP-U60 for 537 and 538 (affected and unpatched until 4.19.6-8); the 16 Dec review noted QSB-130 and QSB-131; nobody compared `0513`/`0514` with the published XSA-552 patches | EXP-U67 (step 1) |
| `qubes-linux-kernel` `stable-6.18`, `stable-6.12`, `main` | stable updates and the XSA-544/546 patch reverts | upstream stable releases | guest to dom0 or net qube kernel | EXP-U60 and EXP-U60-ver (fixes included upstream, reverts safe) | EXP-U69 (siblings) |
| `qubes-linux-kernel` `stable-6.6`, `stable-6.1` | `5cd8edb`, `662c163` (stable updates), `c0757e9` (drop patches included upstream), `804c3e7` (ALSA patch update, 16 Dec) | older kernel series | same | not re-checked: whether 6.6.165 and 6.1.195 carry XSA-544 to 547 | orchestrator check (section 5), no lane |
| `openqa-tests-qubesos` `main` | `5958cbb`, `ef8643f` | Arch test dependencies | none (test machines) | - | none |
| `qubes-pytest`, `qubes-python-pytest-asyncio` (new) | 4 and 3 | pytest 9 backports for dom0 tests | none | - | none |

Features merged on `main` before 14 Dec were checked at the time: the GUI protocol 1.9 clipboard images (`qubes-gui-daemon` `216993f` and the agent's PNG conversion) by EXP-U10 and EXP-U22 (fuzzed on `main` `4d8c251` and `2ff799a`), the deferred templates, `qubes.Log` and `vm-config` by EXP-U36 and EXP-U63, and the reboot counter by the 14 Dec delta review. The coverage ledger's audited commits of the boundary repositories lag `main` by at most 20 commits (`qubes-core-admin`), all of which the delta reviews read.

### 2.4 HIGH and MEDIUM tracker advisories without an upstream link

Component coverage only; another lane handles their submission.

| Advisory | Component | Row | Covered |
|---|---|---:|---|
| 02/04-MEDIUM gui-daemon stale clipboard injection | GUI daemon clipboard | 34 | yes |
| 02/22-MEDIUM Xen 4.19 guest physmap add-page m2p race | Xen `guest_physmap_add_page` | 1 | yes; EXP-U68 re-reads the same p2m paths for the XSA-537 question and should cite it |
| 02/30-MEDIUM upstream QEMU LSI unplug use-after-free (xen-pt and the GUI stub domain) | stub domain QEMU | 7, 36 | yes |
| 02/31-MEDIUM dom0 pacat vchan proxy, qrexec, pciback, scsiback, libxl QMP | dom0 services and back ends | 42, 15, 10, 6 | yes; the pciback and scsiback items are prior art for EXP-U69 |
| 02/34-MEDIUM Whonix onion-grater, bisq, sdwdate, qubes-whonix | Whonix | 51 | yes; prior art for EXP-U73's sdwdate part |
| 02/38-MEDIUM QEMU 9.0.2 stub domain xhci, rtl8139, ide and GUI grant leak | stub domain QEMU and GUI agent | 7, 36 | yes |
| 02/46-MEDIUM QEMU 9.0.2 stub domain stdvga CVE, ide, uas, xhci, scsi | stub domain QEMU | 7 | yes |
| 02/54-MEDIUM community VPN support, Mirage, qubes-vm-hardening, NixOS | community tools | 50, 52, 73, 87 | yes |
| 02/76-MEDIUM opt-in ZFS: dom0 `zpool import` mounts qube pools | ZFS pool driver | 25 | yes |
| 02/85-MEDIUM Xen MSI-X descriptor race crashes the host | Xen MSI-X | 3 | yes (EXP-U55, EXP-U55-ver) |
| 03/01-HIGH forum VPN and net-qube guides leak audit | forum guides | 50, 91 | yes |
| 03/02-HIGH popular forum net-qube guides ranked by views | forum guides | 50, 91 | yes |
| 04/06-MEDIUM qubes-salt-config gRPC direct calls | community tool | 89 | yes |

## 3. Gaps ranked by the severity a finding could have

Ranking rule: worst plausible effect under the Qubes threat model (guest to Xen, guest to dom0, to a net or USB qube, qube to qube, the update and boot chains) times how likely a review is to find something real now, with shipped R4.3 code before R4.4 code and default configurations before opt-in or community software. The likelihood column says why.

| Rank | Brief | Rows | Scope in one line | Worst plausible severity | Likelihood, and why | Finder / verifier family |
|---:|---|---|---|---|---|---|
| 1 | EXP-U67 | 1, 95 | Xen vCPU guest-registered areas and remote updates (XSA-552 class) and `grant_table.c` line by line, on 4.19.6-9 and 4.22 | any qube with two vCPUs (the default) corrupts Xen or another domain's memory: QSB class, default config | medium-high: XSA-552 landed on 15 Dec in code s1 read for one question; our 11327-02 was the same family; `grant_table.c` has no line-by-line record | Gemini / Claude |
| 2 | EXP-U68 | 1, 3, 95 | Xen p2m changes against IOMMU flushes and guest-supplied GFN bounds (XSA-537 and 538 classes) | a compromised sys-net or sys-usb (expected in the threat model) reaches other domains' memory through stale IOMMU entries; on AMD hosts any HVM or PVH qube: QSB class | medium: two advisories in two weeks in these paths; the record read them for reference ordering, not flush or bounds | Claude / Gemini |
| 3 | EXP-U69 | 10 | Linux Xen back ends: lifetime, teardown and cross-queue siblings of XSA-544 to 547, with memory-debug state storms, on 6.18.68 and 7.3.9 | any qube to dom0's kernel (blkback, pciback) or to its net qube's kernel (netback): QSB class, default config | medium-high: four advisories in December in files read line by line; races escape static reading | Gemini / Claude |
| 4 | EXP-U70 | 40, 97 | R4.4 VirtIO-GPU second pass: the public `qubes-dev` kernel patches, the frontend's `xenbus` delta, an end-to-end run if the pieces now interoperate | a guest to the backend domain's kernel or daemon (dom0 when the backend runs there) or one guest to another's buffers; R4.4 only | high: fresh code with `[XXX]` hacks, two race fixes and two off-by-one fixes in one day; never read | Claude / Gemini |
| 5 | EXP-U71 | 95, 98 | R4.4 hypervisor second pass: EXP-U56's 68 hunk-read files, FRED beyond F01, Qubes commits on `dev-qubes` | guest to Xen in R4.4: QSB class for R4.4 | medium: one FRED defect already found; the largest guest-facing diffs were read by hunks | Gemini / Claude |
| 6 | EXP-U72 | 27 (96) | dom0 update chain leftovers: UpdateVM side, hostile UpdateVM end to end, `rpmcanon` coverage-guided differential fuzzing, `qvm-template-postprocess`, drpm, `Obsoletes:` | a compromised UpdateVM or a hostile repository behind it runs code in dom0 or replaces Qubes packages: critical | low-medium: the parsers had line-by-line review and differentials; the leftovers are logic and end-to-end paths never run | Claude / Gemini |
| 7 | EXP-U73 | 51, 48 | Whonix 18: `desktop-config-dist` and `icon-pack-dist` (installed in both Qubes-Whonix templates, never cloned) and sdwdate across a clock jump and net-qube restarts | code execution in sys-whonix or anon-whonix from qube or network input, or a clock steered by an upstream net qube (anonymity); default when Whonix is installed | low: desktop settings and icons; the time-sync part is a known-open scenario | Gemini / Claude |

Not ranked here: row 33 (EXP-U36-VER-GPT is running), row 5 (hardware only, below) and row 93 (tracker-only).

### 3.1 Hardware-only gaps

| Row | What can't run in the lab | Hardware needed |
|---:|---|---|
| 1, 3 | AMD SVM and NPT, and AMD-Vi, on bare metal (`amd2` is off-limits); the XSA-538 class and AMD-Vi flush paths of EXP-U68 run only nested (TCG for AMD-Vi) | an AMD Zen host with IOMMU and a spare PCIe device |
| 3 | an unassisted MSI-X race on bare metal (EXP-U55 avoided shared hosts) | a spare MSI-X device not used by dom0 |
| 5 | lazy FPU and HWP channels where they are the default, E-core L2 clusters and CPUID leaf 0x1F | AMD Zen (Family 25 or later) bare metal; an Intel 12th to 15th generation hybrid CPU |
| 11 | USB/IP behind a physical controller | a physical xHCI controller given to sys-usb |
| 12 | dom0-kept buses | physical FireWire, Thunderbolt 3 or USB4, and CardBus controllers |
| 13 | GPU SR-IOV | an Intel GPU with SR-IOV (`xe`) |
| 37 | lock screen with display changes (qubes-issues#8225) | two or more monitors with hotplug |
| 39 | sys-gui-gpu | a GPU that can be passed through |
| 40, 97 | the device server's GPU path (virglrenderer and rutabaga DRM capsets) | a GPU in the backend domain |
| 44 | CTAP and U2F with a real token (a software key already ran the protocols) | a FIDO2 or U2F key (optional) |
| 56 | the measured launch of Anti Evil Maid and TrenchBoot | Intel TXT or AMD SKINIT with a TPM |
| 58 | firmware protections QEMU doesn't model: SPI write protection, BIOS_CNTL and PRx locks, Intel Boot Guard or CBnT, AMD PSB, Intel ME or HAP, SMM lockdown, pre-boot DMA protection | a coreboot or Dasharo board |
| 82 | YubiKey login with the screen locker and the login manager | a YubiKey |
| 95 | EXP-U56-F01 and any FRED sibling from EXP-U71 on real hardware (Xen's CI has a Panther Lake runner) | a FRED CPU: Intel Panther Lake or Diamond Rapids, or AMD Zen 6 |

## 4. Briefs and schedule

Each brief is a self-contained file under `briefs/` with the standard lane rules included.

| Brief | Title | Rows | Finder model | Verifier model | Hosts | Effort |
|---|---|---|---|---|---|---|
| EXP-U67 | Xen guest-registered areas, remote vCPU updates and grant tables | 1, 95 | Gemini 4 Neon | Claude Opus 5.5 | aws2; nested Xen 4.19.6-9 and 4.22 on aws3 or aws4 | 8 h |
| EXP-U68 | Xen p2m changes against IOMMU flushes and guest GFN bounds | 1, 3, 95 | Claude Opus 5.5 | Gemini 4 Neon | aws2; nested Xen with emulated VT-d (EXP-U55-ver's lab recipe) | 7 to 8 h |
| EXP-U69 | Linux Xen back ends after XSA-544 to 547 | 10 | Gemini 4 Neon | Claude Opus 5.5 | aws3 or aws4 (kernel builds, nested lab); perf3bm for one bare-metal confirmation | 8 h |
| EXP-U70 | R4.4 VirtIO-GPU second pass: kernel patches and frontend delta | 40, 97 | Claude Opus 5.5 | Gemini 4 Neon | aws3 or aws4 (builds); aws4's R4.4 base image | 7 to 8 h |
| EXP-U71 | R4.4 hypervisor second pass | 95, 98 | Gemini 4 Neon | Claude Opus 5.5 | aws2; aws3 (Bochs, XTF); aws4 (R4.4 overlay) | 8 h |
| EXP-U72 | dom0 update chain leftovers | 27, 96 | Claude Opus 5.5 | Gemini 4 Neon | aws2; aws3 or aws4 (fuzzing, private nested lab) | 7 h |
| EXP-U73 | Whonix 18 leftovers | 51, 48 | Gemini 4 Neon | Claude Opus 5.5 | aws2; perf2bm or a lab with Whonix | 4 to 5 h |

Host state at 00:5x UTC on 17 Dec: aws3, aws4 and e2e1 didn't answer ssh (connection timed out, twice for aws3 and aws4), and the standing lab behind `ssh dom0` is gone since the aws host was rebuilt on 16 Dec (its proxy script is missing). The rebuilt aws host answers, has `/dev/kvm`, 32 vCPU and about 120 GiB free, but no `/srv/e2e` scripts or base images. perf2bm and perf3bm answer, with `xen-hypervisor-4.19.6-7` and KSM off. So:

- Wave 1, now: the source passes of EXP-U67, U68 and U69 on aws2 (niced), EXP-U73 on aws2 and perf2bm, EXP-U70's commit reading on the aws clone of `linux-next` (blobs come on demand).
- Wave 2, when a KVM host answers and `lab-capacity.sh` says `CAPACITY OK`: the XTF and nested runs of EXP-U67 and U68, EXP-U69's state storms, EXP-U70's builds and live run, EXP-U71 (needs aws3's Bochs set-up and aws4's R4.4 base image), EXP-U72's fuzzing and private lab.
- Every Xen live run uses 4.19.6-9 (QSB-131) for R4.3; the bare-metal hosts need the update first (section 5).
- After each finder: the verifier lane named in its brief (`EXP-U<NN>-ver`).

## 5. Open items without a new brief

| Kind | Items | Why no brief |
|---|---|---|
| Running now | EXP-U36-VER-GPT (row 33; GPT 6.3 Astra, 18 messages at 00:5x UTC, no STATUS) | wait for it; EXP-U63-ver's gaps are its scope |
| Waiting for the user | EXP-U56-F01 (FRED, held private): Xen's `AGENTS.md` asks AI-prepared security reports to go to security@xenproject.org first, the user's standing route is public. The same question decides where EXP-U67, U68, U69 and U71 findings go | a decision, not coverage |
| Waiting for a writer | EXP-U64-F02-WRITER-A2 (SeaBIOS mail) and FINDINGS-EXP-U50-A2 both stopped on a Claude decline; EXP-U65-01 and EXP-U50-01 texts for qubes-issues#6768 | writing work |
| Orchestrator checks | update perf2bm and perf3bm (and the nested base images) to `xen-hypervisor-4.19.6-9` under `/root/e2e/LOCK`; the `qubes-linux-kernel` XSA-544 to 547 check has a source and package-index record (`CHECK-KERNEL-XSA-544-547-20261217` logs 03 and 04: five matching upstream backport records for each of 6.1.195, 6.6.165, 6.12.122, 6.18.68 and 7.3.9, of which only 6.12.122-1, 6.18.68-1 and 7.3.9-1 were in the R4.3 current-testing index snapshot), not a build, installed-system, runtime or boot check; map XSA-552 against tracker item 11327-02 (`verification/xen-recheck-2026-12-12/`) before anyone mails the old RFC; restore `/srv/e2e` scripts on the rebuilt aws host if it is to carry labs | short checks |
| Re-open triggers | the GSoC install-software UI when qubes-manager#460 and the builder PRs merge (row 70); qubes-core-admin#1013 if its redesign lands (row 13); a published Xen preview of the whole VirtIO stack (row 40, beyond EXP-U70) | no shipped code yet |
| Tracker-only | row 93 (user-reported non-security bugs) | non-security submissions stopped (14 Dec) |

State of these items at 17 Dec 14:45 UTC (round 5 update): EXP-U36-VER-GPT was replaced by EXP-U36-LIVE-RUN (row 33, still partly). EXP-U56-F01 went to security@xenproject.org at 14:20Z after the route review of 01:45Z (security@ alone, no Cc). The SeaBIOS mail went out at 02:40Z and the qubes-issues#6768 comment at 03:04Z, so neither waits for a writer any more. perf2bm runs 4.19.6-9, and perf3bm still runs 4.19.6-7. The kernel 6.6 and 6.1 check and the XSA-552 mapping against 11327-02 are done: EXP-U67-ver confirmed 11327-02 is XSA-552 byte for byte, so the old RFC must not be mailed. Nobody has recorded the 6.6.165 and 6.1.195 check yet.

State at 17 Dec 19:40 UTC: the R4.4 run of EXP-U36 (row 33) is done (R44-LAB-EXP-U36-20261217), so that OPEN.md item is closed; that lane also notes that an R4.4 lab can be built on the aws host in about 90 minutes, which bears on the blocked try of ben-grande's suggestion on qubes-core-admin#1041. The 6.6 and 6.1 kernel check is now in the scope of ENTRY-UPDATES-20261217 (section 7). perf3bm still runs 4.19.6-7 (EXP-U69/SUMMARY.md).

## 6. Method, sources and limits

- Checked read-only on 17 Dec 2026 from 00:15 to 01:30 UTC on aws2 (`qubes-lab-aws2`, boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`) against aws (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`), perf2bm (`2b9452b8-8c8e-474c-81a2-e988c10e27da`) and perf3bm (`7824a2b8-eb42-41a8-83e8-a7c58072aefd`). Tracker clone on aws read in place; clones fetched 16 Dec 21:xx UTC (204) and 17 Dec 00:15 UTC (56).
- Read: the 15 Dec plan and summary and its 12 briefs; the SUMMARY.md of EXP-U55 to U66 and their verifiers, EXP-U57-11369-FABLE-A2, EXP-U56-F01-WRITER-A2, the FINDINGS write-ups of U55, U56, U60 and U65; UPSTREAM-DELTA-REVIEW-20261216 and UPSTREAM-DELTA-GAP-20261216; the coverage ledger (369 records); the s1 and s1b ledgers; the covered-clean files of EXP-U1, EXP-U4, EXP-U10, EXP-U19, EXP-U22, EXP-U26 and EXP-U56 where a row depends on them; the tracker's XSA mapping and 11327-02 note; the two input lists of this lane.
- Commands: `git log --since=2026-12-14T00:00Z` over all remote branches of all clones (`tmp/in/delta-since-1214.tsv` on aws2); branch, patch and file inventory of the 55 new clones; builder-config greps; `git log` of `xen` `origin/master..origin/dev-qubes` (1,354 commits, 56 of them Qubes commits per the ledger) and of `linux-next` `qubes-dev` (tip `next-20261214-27-g3d13cb0c61f3`); the Whonix and Kicksecure organisation lists (three anonymous API calls, 57 requests left) and `derivative-maker/.gitmodules` (raw file); a dependency closure of the Qubes-Whonix meta packages; model counts of earlier lanes from their aws2 transcripts.
- Round 5 update (17 Dec 14:38 to 14:50 UTC, lane COVERAGE-MAP-UPDATE-20261217 on aws2, Claude Opus 5.5): read the SUMMARY, findings and verdict files of EXP-U67 to U73, their verifiers, the three LHF sweeps and their verifiers, UPSTREAM-DELTA-20261217T0257Z, KERNEL-GNTTAB-DEFERRED-20261217 and EXP-U36-LIVE-RUN; counted the model of every finished assistant message in each lane's `out.jsonl` and session file on aws2; read JUDGE-QUEUE items, held, done and verdicts on aws and the tracker's ACTIONS.md (synced 13:46Z). No verdict was re-run.
- 19:40 update (17 Dec 19:35 to 19:50 UTC, lane COVERAGE-UPDATE-20261217-A on aws2, Claude Opus 5.5): read the SUMMARY.md and STATUS of EXP-U69, EXP-U69-ver, EXP-U69-01-MAIL-WRITER-20261217, R44-LAB-EXP-U36-20261217, XEN-CPU-SIDECHAN-EVAL-20261217 and -ver (with TRACKER-NOTE.md), RETITLE-11369-20261217, OPENQA-UPDATE-20261217 and EXP-U67-ver, the priority verdict for #11369, the JUDGE-QUEUE records named in the rows, tracker commits e3799b0f and 5633eb3b (both ancestors of `origin/main`), `scripts/refresh_repos.sh`, and the briefs, lane configs and processes of the six ENTRY chains on aws2. No verdict was re-run and no lab was booted.
- Limits: round-4 verdicts come from the lanes' own summaries and verdict tables, not re-run; no lab was booted; the KVM hosts were unreachable, so no capacity check could run (`lab-capacity.sh` is missing on the rebuilt aws host); "never cloned" for Whonix and Kicksecure is against `/srv/qubes-lab/repos` and the ledger, and a lane may have read one of those packages elsewhere without a record.

## 7. Entry-point wave of 17 Dec (started 19:00 UTC)

The user asked on 17 Dec: "find stuff from qubes os TCB that matters for security that wasnt checked and check it". Section 1 rates whole components, so a handler inside a covered component can still be unreviewed; each chain looks for such entry points in its scope and reviews them. Each chain is a Claude Opus 5.5 finder followed by a Gemini 4 Neon verifier (`run_chain2.sh <lane> anthropic/claude-opus-5-5 max ai-gateway/gemini/gemini-4-neon xhigh` on aws2; the `-ver` lane dirs hold only their `lane.conf` so far). The finders' `family.note` says Fable was unavailable at the start, so the writer gate chose Opus 5.5. Status checked at 19:40 UTC: every finder process runs, no finder has a STATUS, no verifier has started.

| Chain | Scope (from its brief) | Rows it reaches (this lane's mapping) | Finder | Verifier | Status | Evidence |
|---|---|---|---|---|---|---|
| ENTRY-QREXEC-20261217 | qrexec services an untrusted qube can call under the R4.3 and `main` default policy with dom0, the GUI, audio, USB, net or firewall qube, the UpdateVM or a management disposable as target: handlers, the daemon and policy paths they reach, their arguments and stdin | 15, 16, 80, 81 | Claude Opus 5.5 | Gemini 4 Neon | running | aws2 `/srv/lanes/ENTRY-QREXEC-20261217/` (prompt.md, family.note, out.jsonl), aws lane dir NOTES.md |
| ENTRY-GUI-AUDIO-20261217 | everything dom0, the GUI domain or the audio domain parses from a qube over the GUI, audio and input protocols, and the window-manager hints dom0 reads | 34, 36, 42, 43 | Claude Opus 5.5 | Gemini 4 Neon | running | aws2 `/srv/lanes/ENTRY-GUI-AUDIO-20261217/`, aws lane dir NOTES.md |
| ENTRY-XEN-20261217 | hypercalls and sub-ops Qubes allows HVM and PVH qubes and PV stub domains on R4.3 and R4.4, the HVM emulation inside Xen, and xenstore keys a guest writes that dom0 software reads | 1, 2, 6, 95, 98 | Claude Opus 5.5 | Gemini 4 Neon | running | aws2 `/srv/lanes/ENTRY-XEN-20261217/`, aws lane dir NOTES.md |
| ENTRY-VMDATA-20261217 | qube-controlled data qubesd and dom0 tools act on: FeaturesRequest handlers, NotifyTools and NotifyUpdates, appmenus and icon sync, QubesDB keys dom0 reads, qvm-template metadata, backup restore parsing, PostInstall hooks | 18, 19, 26, 27 | Claude Opus 5.5 | Gemini 4 Neon | running | aws2 `/srv/lanes/ENTRY-VMDATA-20261217/` (the aws lane dir is still empty) |
| ENTRY-ADMINAPI-20261217 | Admin API calls a non-dom0 qube can make under the R4.3 and `main` defaults (GUI domains, the management disposable, the audio domain, any qube a default policy grants admin.* calls) and their parsing in qubesd | 18, 39, 61 | Claude Opus 5.5 | Gemini 4 Neon | running | aws2 `/srv/lanes/ENTRY-ADMINAPI-20261217/`, aws lane dir scripts/ and logs/ |
| ENTRY-UPDATES-20261217 | the update and template path from the UpdateVM into dom0 on R4.3 and `main`, and the dom0 kernel branches R4.3 ships or offers, including whether stable-6.6 and stable-6.1 lack backports the newer branches have | 4, 27, 96 | Claude Opus 5.5 | Gemini 4 Neon | running | aws2 `/srv/lanes/ENTRY-UPDATES-20261217/`, aws lane dir NOTES.md |

No row of section 1 changes until a chain and its verifier finish.
