# EXP-U24: do the Xen and Linux kernels in Qubes OS 4.3.2 have every published Xen security fix?

Checked on 12 and 13 December 2026 (UTC). All 549 entries of the XSA index (XSA-1 to XSA-551) were classified.

Mostly yes. No published XSA that upstream rates above denial of service, and that applies to the way Qubes builds and runs Xen, is missing from the newest 4.3 hypervisor package (4.19.6-7).

Four things are not as good. None is an unannounced security hole.

1. The stable repository is behind three security bulletins. The fixes for XSA-535 (QSB-125, 16 days old), XSA-543 (QSB-126) and XSA-544/546 (QSB-129) are only in `security-testing`.
2. The stubdomain kernel is Linux 6.6.44, built in March 2025, and no update is pending. It misses 28 months of upstream fixes. The two Xen advisories that reach it, XSA-522 and XSA-465, are denial of service only: a net qube can crash the stubdomain of an HVM qube it serves. XSA-544 does not reach it. See `finding-01/report.md`.
3. Sixteen published fixes are in no 4.3 build at all. Ten are denial of service only, five do not apply to the Qubes build or configuration, and one (XSA-545) needs an unusual PCI setup. Qubes' own XSA tracker marks all sixteen "not affected".
4. Two default settings switch off an XSA-related protection. Both are deliberate and explained in commit messages.

## Counts

| Status | XSAs | Which |
|---|---|---|
| Fix is in the stable packages | 480 | 467 in the upstream base (Xen 4.19.6, Linux 6.18, QEMU 9.0.2), 9 through Linux stable updates up to 6.18.64, 4 through the Qubes Xen patch queue (515, 523, 524, 525) |
| Pending: fix only in `security-testing` and `current-testing` | 4 | 535, 543 (Xen 4.19.6-7); 544, 546 (kernel 6.18.66-2) |
| Published fix in no Qubes 4.3 build | 16 | Xen: 509, 510, 511, 512, 516, 517, 518, 519, 520, 542, 548, 549, 550, 551. Linux: 545, 547 |
| Not applicable (other product, older or newer Xen only, no patch) | 29 | list in `xsa-table.md` |
| Embargoed until 15 December 2026 12:00 UTC | 8 | 533, 534, 536, 537, 538, 539, 540, 541 |
| Unused or withdrawn numbers | 12 | 79, 81, 143, 144, 161, 177, 189, 205, 281, 283, 341, 357 |

The stubdomain kernel is counted separately (finding 1), because the XSAs it misses are "included" for the dom0 and qube kernels.

Lane EXP-U16 looked at the same three repositories patch by patch and overlaps with this lane on XSA-542, 545, 547 and 548 to 551. Its finding 1 is about the unreleased 4.4 branch and is not repeated here.

One row per XSA, with status, evidence and the verdict of Qubes' own tracker: `xsa-table.md` (machine-readable: `xsa-table.json`).

## What was compared

| Package | Stable repo (`current`) | `security-testing` | Source |
|---|---|---|---|
| `xen` | 4.19.6-5 (17 Nov) | 4.19.6-7 (4 Dec) | `qubes-vmm-xen` tags `v4.19.6-5`, `v4.19.6-7`: Xen `RELEASE-4.19.6` plus 76 and 80 patches |
| `kernel`, `kernel-qubes-vm` | 6.18.64-1 (24 Nov) | 6.18.66-2 (10 Dec) | `qubes-linux-kernel` `stable-6.18`: upstream 6.18.64 plus 18 patches, 6.18.66 plus 21 patches |
| `xen-hvm-stubdom-linux` | 4.3.4-1 (24 Mar 2025) | none newer | `qubes-vmm-xen-stubdom-linux` `v4.3.4`: Linux 6.6.44, QEMU 9.0.2 |

The stable repository's metadata was last changed on 30 November (`evidence/aws2/logs/yum.log`, header lines). Newest builds per repository: `evidence/aws2/logs/yum2.log`. The bare-metal reference host runs the `security-testing` builds (`evidence/perf3bm/dom0-facts.log`).

## Xen hypervisor and tools

Xen 4.19.6 was tagged on 29 July 2026 and contains every XSA published up to 28 July. For XSA-455 to XSA-508, each patch for 4.19 was tested against the source tree that Qubes builds: the tarball plus the Qubes patch queue, applied the way the spec does it. 34 patch sets reverse-apply (the fix is there). For the six that don't reverse-apply because later commits touched the same lines (455, 462, 467, 469, 471, 492), every patch subject is a commit in the 4.19.6 history. Older XSAs were matched by commit tag, patch-id or subject, and nine very old ones only by date. Log: `evidence/aws2/logs/x3.log`, `x4.log`, `x5.log`.

After the 4.19.6 tag, upstream `stable-4.19` got 30 commits. 28 of them belong to these 20 XSAs:

| XSA | Published | Problem | In 4.19.6-5 (stable) | In 4.19.6-7 (testing) | Qubes tracker | Note |
|---|---|---|---|---|---|---|
| 509 | 8 Sep | HVM qube with a PCI device leaks hypervisor memory | no | no | not affected | DoS only. HVM with a PCI device is the default for `sys-net` and `sys-usb`. |
| 510 | 8 Sep | HVM qube with a PCI device that has an I/O-port BAR hits `BUG()` | no | no | not affected | Host crash, DoS only. |
| 511 | 8 Sep | TLB flush after page scrubbing | no | no | not affected | Only defeats `xsm=silo scrub-domheap` setups with PV guests. Qubes builds without XSM. |
| 512 | 8 Sep | oxenstored watch leak | no | no | not affected | Qubes runs C xenstored, no OCaml build. |
| 515 | 13 Oct | Zenbleed workaround ineffective | yes | yes | not affected | Patch 0500, although the tracker says "no". |
| 516 | 13 Oct | XPTI breaks above 5 TiB of RAM | no | no | not affected | Needs more than 5 TiB of RAM. |
| 517 | 13 Oct | Grant table v2 double version change | no | no | not affected | Needs grant table v2. Qubes patch 1015 limits guests to v1 (`xl info`: `gnttab-v1` only). |
| 518 | 13 Oct | VM entry failure with branch tracing | no | no | not affected | Guest userspace can crash its own guest. Intel only. |
| 519 | 13 Oct | `GNTTABOP_cache_flush` on Arm | no | no | not affected | Arm only. |
| 520 | 13 Oct | Page reference leak in `GNTTABOP_cache_flush` | no | no | not affected | x86, DoS per advisory. |
| 523 | 3 Nov | Arbitrary read/write via grant copy | yes | yes | affected, QSB-121 | Patches 0501, 0502. |
| 524 | 10 Nov | AMD IOMMU device table read | yes | yes | affected, QSB-123 | Patch 0503. Tree is identical to upstream's two commits. |
| 525 | 10 Nov | Transient Scheduler Attacks update | yes | yes | affected, QSB-123 | Patches 0504 to 0506. |
| 535 | 26 Nov | Page freed before the p2m flush | **no** | yes | affected, QSB-125 | Patches 0507 to 0509. Pending for 16 days. |
| 542 | 3 Dec | `VCVTPS2PH` emulation crashes Xen | no | no | not affected | Host crash by a guest, DoS only. |
| 543 | 3 Dec | Grant unmap type check for HVM | **no** | yes | affected, QSB-126 | Patch 0510. Pending for 8 days. |
| 548 | 9 Dec | Shared info page refcount on soft reset | no | no | not affected | Host crash by an HVM qube when the toolstack performs a soft reset. libvirt's libxl driver has that path. DoS only. |
| 549 | 11 Dec | Emulated MMIO access crashes Xen | no | no | not affected | Host crash by an HVM qube, DoS only. |
| 550 | 11 Dec | Compat `XENMEM_increase_reservation` hits `BUG()` | no | no | not affected | Host crash by an HVM or PVH qube in 32-bit mode, DoS only. |
| 551 | 11 Dec | NULL dereference in PV emulation | no | no | not affected | PV guests per title, impact text and patch, so dom0 and stubdomains in Qubes. The advisory's "vulnerable systems" paragraph says HVM and PVH, which looks like a slip. DoS only. |

Every Qubes security patch has the same patch-id as the upstream `stable-4.19` commit and the xenbits patch file (`x4.log`). For every "no" above, the 4.19 patch applies cleanly to the Qubes tree, so the unfixed code is present (`x3.log`).

Two of the missing fixes are not DoS-only upstream: XSA-516 and XSA-517 can give privilege escalation. Neither applies to Qubes for the reasons in the table.

The nine DoS-only items match the pattern in the package history. In July only the four XSAs that Qubes rated "affected" were patched at once (4.19.5-2), and the rest arrived with the update to 4.19.6. Upstream has not tagged 4.19.7. By the advisories, several of the nine let a single qube crash the host (542, 548, 549, 550, and 510 with a suitable PCI device).

## Linux kernel 6.18 (dom0 and qubes)

All 42 Linux XSAs older than the 6.18 base (30 November 2025) are in it. For 35 the mainline commits with the patch subjects are ancestors of `v6.18` (5 of those were also confirmed by patch content), one more was confirmed by patch content only, and 6 from 2013 to 2016 have no machine match and rest on their date (`evidence/aws2/logs/lx4.log`, `lx2.log`).

Linux XSAs published after the 6.18 base:

| XSA | Problem | Upstream 6.18.y | Stable kernel 6.18.64-1 | Testing kernel 6.18.66-2 | Qubes tracker |
|---|---|---|---|---|---|
| 482 | privcmd bypasses kernel lockdown | 6.18.20 | fixed | fixed | not affected |
| 485 | Out-of-bounds read in `sys-hypervisor.c` | 6.18.26 | fixed | fixed | not affected |
| 487 | Double free in privcmd | 6.18.26 | fixed | fixed | not affected |
| 522 | netfront crash on short packets | 6.18.56 | fixed | fixed | not affected |
| 526, 527, 528 | netback and blkback use after free on statistics reads | 6.18.62 | fixed | fixed | not affected |
| 531 | netback connection failure cleanup | 6.18.63 | fixed | fixed | not affected |
| 532 | netback double unmap | 6.18.63 | fixed | fixed | "tba" since 10 Nov |
| 544 | Frontends and backends can trigger use after free in each other | not released | **no** | yes, Qubes patches | affected, QSB-129 |
| 545 | pciback reads config space of other devices | not released | no | no | not affected |
| 546 | netback multicast list corruption | not released | **no** | yes, Qubes patch | affected, QSB-129 |
| 547 | netback `BUG()` on reconnect | not released | no | no | not affected |

XSA-545 needs a PCI device outside PCI segment 0 that is passed to a PV domain. In Qubes that domain is the stubdomain. XSA-547 crashes the kernel that runs netback, which is the net qube.

The Qubes patches for XSA-544 and XSA-546 have the same patch-id as the xenbits files. The 6.12 and 7.3 kernel packages carry the same three patches (`repo-facts.log`).

The kernel CVE database (snapshot `0aa7ab527`, 10 December) lists 71 Xen-related CVEs. 29 were fixed before the 6.18 base, 31 are fixed in 6.18.1 to 6.18.64, 6 in 6.18.65 and 6.18.66 (testing kernel only), and 5 have no 6.18.y release yet. Those 5 are the CVEs of XSA-544 to XSA-547. Table: `evidence/aws2/logs/lx3.log`, plus `cve-old-three-and-tag-dates.log` for three old CVEs with incomplete version data.

The six CVEs that only the testing kernel fixes are in 9p/xen, the pvcalls backend (not built by Qubes), privcmd irqfd, gntdev and grant-table DMA helpers. By title and file none of them is in a backend that another qube talks to in a default setup. They were not analysed further.

Upstream 6.18.y has 47 Xen-path commits up to 6.18.64, 10 more up to 6.18.66 and none in 6.18.67. Mainline has three Xen-path fixes for bugs present in 6.18 that are not in 6.18.y yet and are not XSAs: netfront XDP queue teardown (1 Dec), blkfront double completion on resume (9 Jul), and an e820 conflict fix (5 May). All three are in frontend or boot code (`lx4.log`).

## Stubdomain kernel

This is finding 1. The stubdomain of every HVM qube runs Linux 6.6.44. Upstream 6.6.y is at 6.6.164, which is 28,415 commits later, 87 of them in Xen paths. The fixes for XSA-465, XSA-466, XSA-482, XSA-485, XSA-487 and XSA-522 are not in it.

A live run on bare metal shows the stubdomain of an HVM qube holding a connected network frontend whose backend is the net qube. So the two netfront advisories apply: XSA-522 (a malformed packet from the backend hits `BUG()`) and XSA-465 (crash after suspend and resume). Both are DoS only. The others are in interfaces that only QEMU inside the stubdomain can reach.

XSA-544 is not on this list. Its patch only changes code that runs for backends, and the stubdomain kernel builds frontends only. Lane EXP-U16 found the same.

One lead is open and unreviewed: the stubdomain also bridges all traffic between the net qube and the guest, and that part of 6.6.y got 138 CVE fixes after 6.6.44. Nobody checked which of them are built into the stubdomain kernel or reachable. Details, limits and a possible fix: `finding-01/report.md`.

## Default configuration

No default switches off a speculative-execution or isolation mitigation on the Xen command line. The installer default is `console=none dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096` (`evidence/aws/installer-default-and-dup-check.log`). The `xen-hypervisor` package adds `smt=off` and the grant table limits if they are missing, to `/etc/default/grub` and to `xen.cfg` if that file exists. The reference host has no `xen.cfg`.

Two settings do switch off an XSA-related protection, both on purpose:

| Setting | Where | Effect | Reason given |
|---|---|---|---|
| `ept=exec-sp` | built into Xen (`CONFIG_CMDLINE`), since October 2020 | turns off the XSA-304 mitigation, so an HVM or PVH qube can crash the host on Intel CPUs with the iTLB multihit bug | commit `81eb611`: "the performance impact is huge and DoS attacks are much less severe in Qubes threat model" |
| `xen_privcmd.unrestricted` | kernel command line of every qube, since May 2026 | lifts the privcmd restriction that XSA-482 added | commit `97e801b`: vchan needs `xc_evtchn_status()`; "it does not affect cross-VM isolation" |

Qubes also boots qubes with `xen_scrub_pages=0`, so the balloon driver does not clear pages before it returns them to Xen. The Qubes-provided kernel is built to zero pages on free and on allocation (`CONFIG_INIT_ON_FREE_DEFAULT_ON=y`, `CONFIG_INIT_ON_ALLOC_DEFAULT_ON=y`), so those pages should already be zero. This was read from the config and not tested. The hypervisor option `CONFIG_SCRUB_DEBUG=y` does not add scrubbing on a default boot: `scrub_debug` is only set at the end of a synchronous boot scrub, and the default is `bootscrub=idle` (`xl dmesg`: "Scrubbing Free RAM in background").

Build switches that make whole groups of XSAs irrelevant: no 32-bit PV, no PV linear page tables, no shadow paging, no XSM, no memory sharing or paging, no kexec, no livepatch, no trace buffer, grant table v1 only.

## Qubes XSA tracker

For every XSA since July 2024 that Qubes' own tracker (`sec-xsa.yml`) marks "affected", the fix is in a 4.3 build, stable or `security-testing`. Small differences: XSA-45, XSA-465 and XSA-466 are not listed at all, XSA-532 has said "tba" since 10 November although the fix is in the stable kernel, and XSA-515 is marked "not affected" although its patch was applied.

## Embargoed

XSA-533, 534 and 536 to 541 become public on 15 December 2026 at 12:00 UTC. To check them, refresh `xsa.json`, download the new files and re-run `scripts/x3.py` and `scripts/lx2.py` against the same trees.

## Evidence tiers and limits

- T1, patch content checked on the exact source tree Qubes builds: 34 Xen XSAs and 6 Linux XSAs, plus every "pending" and "not in any build" row.
- T2, commit tagged with the XSA number in the 4.19.6 history, or identical patch-id: 351 Xen XSAs.
- T3, same subject as a commit in the history: 13 Xen XSAs, 30 Linux XSAs.
- T4, date only: 9 Xen XSAs from 2011 to 2015, 6 Linux XSAs from 2013 to 2016, and all 30 QEMU XSAs (the newest is XSA-335 from August 2020, the stubdomain has QEMU 9.0.2).
- Live: package versions, hypervisor boot settings and the stubdomain network topology, on a bare-metal Qubes OS 4.3.2 host with KSM off.

Binaries were not disassembled. The link from source to binary is the RPM changelog, which names the same commits as the signed git tags.

Whether an XSA is "DoS only" is taken from the upstream advisory. Nothing here re-analyses the bugs.

## Files

| Path | Content |
|---|---|
| `xsa-table.md`, `xsa-table.json` | one row per XSA |
| `findings.json` | finding 1 and four status records |
| `covered-clean.md` | what held up, with the check behind each line |
| `finding-01/` | stubdomain kernel report and its evidence |
| `evidence/aws2/logs/` | script output: `x1` to `x6` (Xen), `lx1` to `lx4` (Linux), `sd1`, `sd2` (stubdomain), `yum2`, `repo-facts` |
| `evidence/aws/` | installer default and tracker duplicate check |
| `evidence/aws2/out/` | JSON results behind the tables |
| `evidence/aws2/xsa/` | `xsa.json`, all 531 advisories, the patch files that were tested |
| `evidence/perf3bm/` | `dom0-facts.log`, `live-stubdom-vif.log` |
| `evidence/github/github-facts.json` | updates-status items and open pull requests |
| `scripts/` | every script, to repeat the run |
