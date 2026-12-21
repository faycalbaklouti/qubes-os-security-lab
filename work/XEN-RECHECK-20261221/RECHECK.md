# Xen recheck of 21 December 2026

This page rechecks every Xen-related problem the audit reported, from the private reports of 2 December to the last mail of 18 December. For each one it gives the upstream fix status, read in the code, whether Qubes OS R4.3 and R4.4 ship a fix, the public replies, and a grade under the Qubes OS threat model. It is a read-only review. Nothing was mailed, posted or pushed.

Short form: of the 61 items, 41 have no fix upstream (counting 2 with a maintainer's fix posted but not applied). The two ioreq items, where a stub domain makes Xen free a page its guest still maps, are still in Xen staging and every stable branch on 21 December, with no XSA and no Qubes patch. One was acknowledged by the Xen security team; the other has had no answer since 10 December. The upstream fixes that do exist came as XSAs from the Xen Project (XSA-543, 549 and 552, and the Linux XSA-544, 546 and 547), not from the audit's RFCs. Xen and Linux haven't merged any of the audit's RFC patches, and the Xen Project said on 15 December that it can't take patches without a real person's Signed-off-by.

## Verdict per item

```text
ITEM 1: sec:high | upstream none | R4.3 not fixed | R4.4 not fixed | ioreq: the legacy ioreq page goes back into the guest P2M after it was freed (qubes-issues#11325)
ITEM 2: sec:high | upstream none | R4.3 not fixed | R4.4 not fixed | ioreq: a failed XENMEM_acquire_resource frees a guest page that stays mapped
ITEM 3: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | xenstored: use-after-free after XS_RELEASE with a stub domain, and a dangling conn->in after the reset
ITEM 4: sec:mid | upstream none | R4.3 not fixed | R4.4 not fixed | bind_pt_irq: Xen takes the PCI device and INTx numbers from a stub domain unchecked
ITEM 5: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | MSI and IOMMU bugs reachable from a stub domain that were never mailed (EXP-U39 findings 01, 03, 04, 05, 06, 07, 10, 11)
ITEM 6: sec:low | upstream n/a | R4.3 n/a | R4.4 n/a | PV dom0 on the unreleased qubes-dev kernel can map a qube's ioreq page over its own RAM (qubes-issues#11422)
ITEM 7: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | PoD: a stub domain can mark 1 GiB populate-on-demand in one non-preemptible call
ITEM 8: sec:mid | upstream none | R4.3 not fixed | R4.4 not fixed | vPIC: an HVM guest with two vCPUs can crash the host (poll bit cleared outside the lock)
ITEM 9: sec:mid | upstream none | R4.3 not fixed | R4.4 not fixed | time: a far single-shot timer makes a host CPU stop scheduling (stime2tsc() overflow)
ITEM 10: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | viridian: a synthetic timer count overflows and locks up a host CPU
ITEM 11: sec:mid | upstream none | R4.3 not fixed | R4.4 not fixed | vmsi: an HVM guest can crash Xen by racing MSI-X table reads against MSI-X disable
ITEM 12: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | msi: enabling MSI while an MSI-X vector is mapped leaves the next guest without MSI-X
ITEM 13: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | vmsi: after a forced PCI detach, the old owner keeps access to the MSI-X mask bits
ITEM 14: sec:low | upstream fixed 5642a6055c (4.21+ only) | R4.3 not fixed | R4.4 fixed 5642a6055c | gnttab: GNTTABOP_cache_flush flushes a whole page from an offset and crashes Xen (4.17 to 4.20)
ITEM 15: sec:low | upstream none | R4.3 n/a | R4.4 not fixed | FRED: a page fault on ERETU hands a PV guest another domain's page-fault address (4.21, 4.22)
ITEM 16: intended | upstream n/a | R4.3 n/a | R4.4 n/a | FRED: spec-ctrl=ibpb-entry leaves PV guests without any IBPB
ITEM 17: sec:mid | upstream fixed XSA-549 | R4.3 not fixed | R4.4 not fixed | HVM: an MMIO access that straddles the IO-APIC page crashes Xen (XSA-549)
ITEM 18: sec:high | upstream fixed XSA-552 | R4.3 fixed 4.19.6-9 (QSB-131) | R4.4 not fixed | time: a remote update of a vCPU's time area writes through a stale mapping (XSA-552)
ITEM 19: sec:high | upstream fixed XSA-543 | R4.3 fixed 4.19.6-7 (QSB-126) | R4.4 not fixed | grant table: insufficient unmap checks for HVM domains (XSA-543)
ITEM 20: sec:low | upstream fixed XSA-542/548/550/551 | R4.3 not fixed | R4.4 not fixed | Other Xen candidates of the 2 Dec bundle (11327-03 to 11327-08), later fixed by XSAs crediting others or by plain commits
ITEM 21: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | vHPET: re-arming a level-triggered timer during its callback hits ASSERT_UNREACHABLE()
ITEM 22: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | VT-d: clear_fault_bits() clears only the first fault register, and RMRR scope walks overrun
ITEM 23: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | xenstored: any guest can stall xenstored for about 30 s per transaction (duplicate scan before the quota check)
ITEM 24: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | xenstored: transaction read records of missing nodes are not charged to the memory quota
ITEM 25: bug:low | upstream none | R4.3 n/a | R4.4 n/a | xenstored: stale permission entries of a dead domain can match a new domain that reuses its ID
ITEM 26: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | xenstored: NULL dereference for DOMID_ANY from a dom0 socket client
ITEM 27: bug:low | upstream none | R4.3 n/a | R4.4 n/a | xenstored: the XSA-514 follow-up leaves out the pad field, which breaks the next live update
ITEM 28: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | xenconsoled: guest console logs in dom0 grow without limit
ITEM 29: bug:low | upstream none | R4.3 n/a | R4.4 n/a | libxl: a guest's CD-ROM eject request crashes the xl monitor (regression of the XSA-175 fix)
ITEM 30: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | libxenvchan: a vchan server crashes instead of failing when its setup fails
ITEM 31: bug:low | upstream n/a | R4.3 not fixed | R4.4 not fixed | Qubes patch 1011: when domain IDs run out, domain creation leaves domctl_lock held (qubes-issues#11354)
ITEM 32: sec:low | upstream fixed 70a6abd2cd (4.22) | R4.3 not fixed | R4.4 fixed 4.22.0 | Lazy FPU switching in R4.3 lets a qube see when the previous qube on that core used AVX
ITEM 33: sec:high | upstream fixed XSA-537/538 | R4.3 fixed 4.19.6-8 (QSB-130) | R4.4 not fixed | R4.3 shipped without the XSA-537 and XSA-538 fixes at first (and XSA-534/540 hit only non-default hosts)
ITEM 34: sec:mid | upstream fixed XSA-524/525/535/537/538/543/552 | R4.3 n/a | R4.4 not fixed | R4.4 development Xen (qubes-vmm-xen main, 4.22.0-1) lacks the XSA fixes released after 4.22.0 that Qubes rates as affecting it
ITEM 35: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Xen 4.19: guest_physmap_add_page() can write an M2P entry for a page that was just freed
ITEM 36: bug:low | upstream fixed partly (FEMMS 867580e850) | R4.3 not fixed | R4.4 not fixed | Other tracker-only Xen hypervisor and toolstack hardening (advisories 08, 37 apart from bind_pt_irq, 45 apart from XSA-549)
ITEM 37: bug:low | upstream n/a | R4.3 not fixed | R4.4 not fixed | Qubes stubdomain patch 0005: a PCI device in an HVM qube answers at its old address after a BAR write (qubes-issues#11403)
ITEM 38: sec:mid | upstream n/a | R4.3 not fixed | R4.4 not fixed | Changing an HVM qube's net qube leaves its stub domain connected to the old net qube (qubes-issues#6829)
ITEM 39: sec:high | upstream fixed XSA-544 | R4.3 fixed (QSB-129) | R4.4 fixed | Linux xen-blkback: a frontend can make dom0 use a freed xenbus device (XSA-544, qubes-issues#11315)
ITEM 40: sec:mid | upstream fixed XSA-546 | R4.3 fixed (QSB-129) | R4.4 fixed | Linux xen-netback: concurrent multicast list updates across queues corrupt memory in the net qube (XSA-546, qubes-issues#11328)
ITEM 41: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen-netback: a frontend can set the control-ring producer index billions of requests ahead
ITEM 42: bug:low | upstream fixed XSA-547 (reset part only) | R4.3 fixed partly | R4.4 fixed partly | Linux xen-netback: unbounded frontend xdp-headroom, and hash state kept across reconnects (11 Dec hardening RFC 1/2 and 2/2)
ITEM 43: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen-netback: a zerocopy completion can wake the dealloc thread of a queue that was already freed
ITEM 44: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen-netfront: RX responses are read twice, so a backend can hand over fragments that end past their page
ITEM 45: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen-blkfront: a misbehaving backend can trigger a BUG in the frontend (two paths)
ITEM 46: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen-blkback: a ring is marked active before it is set up (WARNING on a bad frontend)
ITEM 47: bug:low | upstream none | R4.3 n/a | R4.4 n/a | Linux xen/privcmd: privcmd VMAs can be moved with mremap()
ITEM 48: bug:low | upstream none | R4.3 n/a | R4.4 n/a | Linux xen/privcmd: privcmd_ioctl_mmap_resource() doesn't check that the VMA matches the request
ITEM 49: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen/gntalloc: a failed grant leaks a page and leaves gref_size one too low
ITEM 50: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux x86/xen: the losing caller frees the discontig frames array with the wrong order (latent)
ITEM 51: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen/evtchn: harden IOCTL_EVTCHN_BIND_STATIC and add IOCTL_EVTCHN_STATUS
ITEM 52: bug:mid | upstream none | R4.3 not fixed | R4.4 not fixed | Linux grant table: deferred_count can drop to -1 and fire a WARN_ON, which panics Whonix qubes
ITEM 53: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen-blkback: idle ring threads wake every 100 ms and the halted-ring wait isn't freezable (performance RFC)
ITEM 54: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Other tracker-only Linux Xen driver bugs (advisories 28, 39 and 48: gntdev, evtchn kfree_rcu, pciback, scsiback, xenbus, PV frontends)
ITEM 55: sec:mid | upstream none | R4.3 not fixed | R4.4 not fixed | Windows xenvbd: raising sector-size on a live disk sends guest memory to the backend (qubes-issues#11420)
ITEM 56: sec:low | upstream posted | R4.3 not fixed | R4.4 not fixed | Windows xenvif: release builds trust GSO headers, lengths and ring response fields from the backend
ITEM 57: sec:low | upstream posted | R4.3 not fixed | R4.4 not fixed | Windows xencrsh: blkif ring completions and VPD inquiry parsing trust the backend
ITEM 58: bug:low | upstream n/a | R4.3 fixed (per issue state) | R4.4 fixed (per issue state) | qubes-vmm-xen-windows-pvdrivers pins xenbus and xenvbd versions that predate upstream grant-revocation fixes (qubes-issues#11361)
ITEM 59: bug:low | upstream none | R4.3 n/a | R4.4 n/a | QEMU hw/usb/xen-usb.c: pvUSB SET_ADDRESS and port 0 out-of-bounds access
ITEM 60: bug:low | upstream fixed in newer QEMU (most) | R4.3 not fixed | R4.4 not fixed | QEMU device-model bugs in the stub domain (advisories 30, 38 and 46: lsi unplug UAF in xen_pt, xhci, rtl8139, IDE, stdvga and more)
ITEM 61: not-a-bug | upstream n/a | R4.3 n/a | R4.4 n/a | Retracted 2 Dec claims: backend-to-qube kernel takeover through netfront/blkfront/usbip (00e) and a QEMU stub-domain exploit chain (00b)
```

Legend: `upstream none` means the defect is still in the newest code read (Xen staging 4d908c5ec8 of 18 Dec, or Linux mainline 7.4 and linux-next 20261218). `posted` means a maintainer's own fix is on a list but not applied. `n/a` means the code isn't upstream code (Qubes patches) or the item doesn't apply to that release. R4.4 isn't released (yum.qubes-os.org has no r4.4 tree), so its column describes the qubes-vmm-xen `main` branch (Xen 4.22.0-1) and qubes-linux-kernel `main` (7.3.9).

## What was read

| Source | Version read |
|---|---|
| Xen staging (xenbits) | 4d908c5ec8, 18 Dec 2026 (= master) |
| Xen stable branches | stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b, stable-4.21 5304bfb157, stable-4.22 59e7e39179, all 15 Dec (the staging-4.x heads are the same) |
| Xen tags | RELEASE-4.19.6, RELEASE-4.20.5, RELEASE-4.22.0 (29 Jul), RELEASE-4.22.1 (27 Nov) |
| XSA list | xenbits xsa.json and the index page, 21 Dec 00:45 UTC; the newest is XSA-552 (15 Dec), and nothing newer is announced |
| Linux | mainline 87b69755cf (v7.4, 20 Dec); linux-next 1c7085b7b1 (18 Dec, contains xen/tip linux-next for-linus-7.5a); net 8092f60a20 (20 Dec); stable 6.18.70 (faea3d7bf8) and 6.12.123 (013075f5de). 7.3.y couldn't be fetched (git.kernel.org stopped answering) |
| Qubes Xen packaging | qubes-vmm-xen release4.3 60777e8 (4.19.6-9, 85 patches); main 9b0525d (4.22.0-1, 65 patches) |
| Qubes kernel packaging | qubes-linux-kernel main 869282a (7.3.9), stable-6.18 bca48be (6.18.68), stable-6.12 5c1ab40 (6.12.122) |
| R4.3 repositories (21 Dec) | current: xen-hypervisor 4.19.6-9, kernel 6.18.68-1, kernel-latest 7.3.9-1, kernel-612 6.12.122-1, xen-hvm-stubdom-linux 4.3.4-1. current-testing and security-testing have nothing newer for Xen. perf3bm (read-only check) runs xen-hypervisor 4.19.6-7 and kernel 6.18.66-2 |
| Qubes XSA tracker | qubes-os.org/security/xsa, 21 Dec: XSA-537, 538, 543, 544, 546 and 552 affect Qubes (QSB-126, 129, 130, 131); XSA-542, 547, 548, 549, 550 and 551 don't |
| Mailing lists | lists.xenproject.org archives of xen-devel and win-pv-devel for December, every thread of ours walked through its follow-ups, 21 Dec. lore.kernel.org answered only with a bot challenge, but every Linux RFC had xen-devel in Cc, so its xen-devel copy was used. The usbip series (linux-usb only) isn't Xen and isn't covered |
| GitHub | the hourly snapshot of our open items (taken 21 Dec 00:18 UTC), and the tracker's submissions list |
| Tracker | faycalbaklouti/qubes-os-security-lab at 53e81b4d (21 Dec 00:16 UTC); the next commit, 2e7aae1bd, only mirrors lane data |
| Windows PV drivers | xenbits xenvbd master df4cd2c (11 Nov), xenvif master c042e3b (29 Oct), xenbus 2c88bee (11 Dec) |

## How the grade is set

The grade is for Qubes OS, judged skeptically.

- `sec:high`: memory corruption, an escape, or a read or write across domains, shown or clearly reachable by an attacker that Qubes treats as untrusted (any qube, or a stub domain once its QEMU is compromised).
- `sec:mid`: the whole host crashes or hangs because of a default-config qube or stub domain, or memory corruption inside Xen whose escalation wasn't shown. Qubes issues no bulletin for denial of service, which lowers the priority but not the kind.
- `sec:low`: a boundary crossing that needs a non-default setup or a rare precondition, leaks little, or is blocked in default Qubes.
- `bug:mid` and `bug:low`: no boundary crossed. That covers same-domain bugs, triggers only dom0 can reach, a guest against its own stub domain, debug-build-only crashes, and code Qubes doesn't use.
- `intended`: the project says it is designed that way. `not-a-bug`: refuted.

Evidence tiers: "live on bare metal" is a real Qubes OS 4.3.2 host. "Live end to end in a nested lab" is Qubes OS 4.3.2 nested in KVM. "Nested lab" is upstream Xen nested in KVM or QEMU, not Qubes. Then "emulator", "harness", and "source".


## A. A stub domain or device model reaches Xen or dom0


### Item 1: ioreq: the legacy ioreq page goes back into the guest P2M after it was freed (qubes-issues#11325)

`ITEM 1: sec:high | upstream none | R4.3 not fixed | R4.4 not fixed | ioreq: the legacy ioreq page goes back into the guest P2M after it was freed (qubes-issues#11325)`

- **Reported:** security@xenproject.org 2 Dec (bundle) and 10 Dec (follow-up with a boot-tested patch); xen-devel RFC 'x86/ioreq: prevent mapping freed page into guest P2M' 11 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00877.html); qubes-issues#11325 (2 Dec); qubes-vmm-xen#227 (10 Dec) and #228 (11 Dec); tracker advisory 00a
- **Upstream:** none. No fix and no XSA (newest is XSA-552, 15 Dec). In staging 4d908c5ec8 (18 Dec), hvm_add_ioreq_gfn() (xen/arch/x86/hvm/ioreq.c:187-203) still calls p2m_add_page(d, iorp->gfn, page_to_mfn(iorp->page), 0, p2m_ram_rw) without checking that the page is still allocated, and ioreq_server_get_info() (xen/common/ioreq.c:745-790) still maps the legacy page on a server that is already enabled. guest_remove_page() (xen/common/memory.c:505-510) refuses only special pages, so 1c07278d90 (11 Dec) doesn't stop the decrease_reservation step. fefe9682f9 (10 Dec) only adds a mapped-page check to ioreq_send(). The same hvm_add_ioreq_gfn() is on stable-4.19 f671f965a5, stable-4.20 fd2ecf4e2b and stable-4.22 59e7e39179.
- **Qubes R4.3:** not fixed. xen-hypervisor-4.19.6-9 (R4.3 current) carries no ioreq patch (qubes-vmm-xen release4.3 60777e8).
- **Qubes R4.4 (main):** not fixed. qubes-vmm-xen main 9b0525d (4.22.0-1) carries no ioreq patch.
- **Public reply:** No reply on xen-devel (msg00877 has no follow-ups). The tracker records no answer to the two private reports. Qubes: marmarek closed qubes-vmm-xen#227 on 10 Dec and said Qubes will apply the official patch when it exists; #228 was our duplicate, closed by us. #11325 is open (C: Xen, P: default, needs diagnosis) with no maintainer comment.
- **Attacker:** QEMU in the device-model stub domain of an HVM qube, once compromised (sys-net-dm and sys-usb-dm exist in every default install)
- **Boundary:** stub domain -> Xen page allocator -> memory of whichever domain gets the freed page (another qube, dom0)
- **Precondition:** A compromised QEMU in a stub domain. No QEMU compromise was shown. Five hypercalls against its own target (three ioreq DMOPs, a XENMEM_decrease_reservation and the server destroy), all allowed to a stub domain; no boot option or XSM policy blocks them in the Qubes build.
- **Evidence tier:** live end to end in a nested lab: Qubes OS 4.3.2 nested in KVM, Xen 4.19.6-6. sys-usb read and overwrote a marker in sys-net's memory, checked from dom0 (Trace 23). Code execution in dom0 only with a dom0 test helper placing the page.
- **Grade:** `sec:high`. A freed host page stays mapped read-write in a guest, and a read and write across qubes was shown live.
- **Next step (recommendation only):** Follow up with the Xen security team: 19 days with no answer, public on xen-devel since 11 Dec, and the related item 2 was acknowledged on 16 Dec; ask whether both get one advisory. Update advisory 00a: R4.3 stable now ships 4.19.6-9, still affected, and its 18 Dec check line is stale. No new Qubes patch, since marmarek asked for the official fix.

### Item 2: ioreq: a failed XENMEM_acquire_resource frees a guest page that stays mapped

`ITEM 2: sec:high | upstream none | R4.3 not fixed | R4.4 not fixed | ioreq: a failed XENMEM_acquire_resource frees a guest page that stays mapped`

- **Reported:** security@xenproject.org only, 16 Dec, patchless report (tracker proof xenproject__xen__ioreq-alloc-pages-free-gfn)
- **Upstream:** none. No fix and no XSA. In staging, ioreq_server_alloc_pages() (xen/common/ioreq.c:467-480) still calls ioreq_server_free_mfn(s, false) on any error. That includes the -EPERM that ioreq_server_alloc_mfn() (lines 266-277) returns when the page came from a guest frame. ioreq_server_free_mfn() (309-324) then drops the allocation and type references while iorp->gfn stays in the target's P2M. The same code is on stable-4.19, stable-4.20 and stable-4.22.
- **Qubes R4.3:** not fixed. 4.19.6-9 has the same function. The 4.19.6 tree was checked by -Werror build and objdump only.
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1, same code.
- **Public reply:** The Xen security team acknowledged the report privately on 16 Dec. No advisory or fix is public on 21 Dec.
- **Attacker:** compromised QEMU in the device-model stub domain of an HVM qube
- **Boundary:** stub domain -> Xen heap -> other domains
- **Precondition:** A compromised QEMU. Two calls on its own ioreq server (get_info, then acquire_resource).
- **Evidence tier:** nested lab: upstream staging fd1959f8f6 and e1b61f9f54 (release and debug) nested in KVM. The target's page count dropped from 32752 to 32751 while GFN 0xfeff0 stayed HVMMEM_ram_rw. Reuse of the freed page was not tried.
- **Grade:** `sec:high`. The same freed-but-still-mapped page as item 1 through a separate path, so the cross-domain access shown live for item 1 is clearly reachable here too.
- **Next step (recommendation only):** Wait: the report was acknowledged. If no advisory appears by early January, include it in the item 1 follow-up.

### Item 3: xenstored: use-after-free after XS_RELEASE with a stub domain, and a dangling conn->in after the reset

`ITEM 3: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | xenstored: use-after-free after XS_RELEASE with a stub domain, and a dangling conn->in after the reset`

- **Reported:** xen-devel RFC 0/2 'tools/xenstored: fix use-after-free after XS_RELEASE with a stubdomain', Cc security@xenproject.org, 12 Dec 08:17 UTC (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00908.html), with the end-to-end follow-up at 11:00 UTC (msg00919); earlier in the 2 Dec private bundle and qubes-issues#11327 (self-closed); tracker advisory 26 and proof xen__xenstored__release-stubdom-uaf
- **Upstream:** none. No fix and no XSA. In staging, do_release() (tools/xenstored/domain.c:1263-1280) still calls talloc_free(domain->conn) rather than talloc_unlink(), and domain_conn_reset() (1065-1078) still frees conn->in without clearing it. stable-4.22 has the same lines, and stable-4.19 the same code at domain.c:1104-1121 and 923-936. No xenstored commit went into staging since the report.
- **Qubes R4.3:** not fixed. xen-runtime 4.19.6-9 ships this xenstored unchanged.
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1, same code.
- **Public reply:** No reply on xen-devel (the thread has only our follow-up). The tracker records no answer from the security team.
- **Attacker:** The kernel of an HVM guest that has a device-model stub domain. The guest starts it with SHUTDOWN_soft_reset. The stub domain can't send XS_RELEASE itself; its XS_SET_TARGET reference is the one that gets broken.
- **Boundary:** guest -> xenstored, running as root in dom0
- **Precondition:** Upstream: a libxl soft reset of an HVM guest with a stub domain. Qubes R4.3 and R4.4: the Qubes libxl patches (Properly-suspend-stubdomains, 1003 and do-not-start-qemu-in-dom0-just-for-extra-console, present on release4.3 and main) make the soft reset fail at the qemu-save rename, before XS_INTRODUCE. A qube then only corrupts a reference count, and the use-after-free needs a concurrent destroy from dom0 or a failed stub-domain teardown.
- **Evidence tier:** nested lab, not Qubes: upstream staging fd1959f8f6 with real libxl, the Qubes stub-domain binary and three lab workarounds, ASan xenstored, nested in KVM. heap-use-after-free WRITE in handle_input().
- **Grade:** `sec:low`. Upstream a guest corrupts memory of a root dom0 daemon, but on default Qubes R4.3 and R4.4 the Qubes libxl patches stop the chain before the write.
- **Next step (recommendation only):** Follow up with the Xen security team as a patchless bug report that points to the end-to-end proof. Stefano Stabellini wrote on 15 Dec that patches without a real person's Signed-off-by can't be taken, so the RFC can't land as sent. No Qubes patch: Qubes takes xenstored fixes from upstream (marmarek on qubes-vmm-xen#229).

### Item 4: bind_pt_irq: Xen takes the PCI device and INTx numbers from a stub domain unchecked

`ITEM 4: sec:mid | upstream none | R4.3 not fixed | R4.4 not fixed | bind_pt_irq: Xen takes the PCI device and INTx numbers from a stub domain unchecked`

- **Reported:** security@xenproject.org 10 Dec (marked public); xen-devel RFC 'x86/passthrough: validate PCI device and intx bounds in pt_irq' 11 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00879.html); tracker advisory 37
- **Upstream:** none. No fix. In staging, pt_irq_create_bind() (xen/drivers/passthrough/x86/hvm.c:422-466) stores u.pci.device and u.pci.intx as given, and __hvm_pci_intx_deassert() (xen/arch/x86/hvm/irq.c:126-150) bounds them only with ASSERT((device <= 31) && (intx <= 3)), compiled out of release builds, before it clears bit device*4+intx of hvm_irq->pci_intx.i. The only change to the bind path since is the XSM hook folding in 57ae365314 (3 Dec).
- **Qubes R4.3:** not fixed. 4.19.6-9, release build, same code.
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1, same code.
- **Public reply:** No reply on xen-devel (msg00879 has no follow-ups) or to the private report.
- **Attacker:** compromised QEMU in the stub domain of an HVM qube with a passed-through device (sys-net-dm, sys-usb-dm)
- **Boundary:** stub domain -> Xen memory: bit clears past hvm_irq->pci_intx into hvm_irq->dpci and the next heap block
- **Precondition:** A compromised QEMU, a passed-through device (as in the default sys-net and sys-usb), and a release build, which is what Qubes ships.
- **Evidence tier:** nested lab, not Qubes: booted upstream staging 12bd238473 (release) in QEMU with emulated VT-d. The stub domain's bind flipped bit 63 of hvm_irq->dpci, and Xen died with a #GP in hvm_dpci_eoi (Trace 48). On Qubes it was confirmed by source and structure layout only.
- **Grade:** `sec:mid`. A stub domain corrupts Xen's own memory, shown as a host crash, but the bit-clear window is small and no escalation was shown.
- **Next step (recommendation only):** Follow up with the Xen security team: resend as a patchless bug report with the booted crash trace.

### Item 5: MSI and IOMMU bugs reachable from a stub domain that were never mailed (EXP-U39 findings 01, 03, 04, 05, 06, 07, 10, 11)

`ITEM 5: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | MSI and IOMMU bugs reachable from a stub domain that were never mailed (EXP-U39 findings 01, 03, 04, 05, 06, 07, 10, 11)`

- **Reported:** never mailed; tracker only (lane EXP-U39, 16-17 Dec). The verifier EXP-U39-ver rated them bug:low, tracker only.
- **Upstream:** none. No fix by source. alloc_remap_entry() (xen/drivers/passthrough/vtd/intremap.c:233-268) still returns the last index of the free block, not its start (01). allocate_pirq() (xen/arch/x86/irq.c) checks the MULTI_MSI count only when pirq < 0 (03). No staging commit touched xen/arch/x86/msi.c, xen/arch/x86/hvm/vmsi.c, xen/drivers/passthrough/pci.c or the VT-d directory after 18 Nov. 04 to 07, 10 and 11 were not re-read in this pass.
- **Qubes R4.3:** not fixed. 4.19.6-9; no Qubes patch touches these files.
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1.
- **Public reply:** none (never sent)
- **Attacker:** Compromised QEMU in a PV stub domain that controls the interrupts of a passed-through device (Qubes patch 0619 grants that). For 06, a second deassign of an RMRR device.
- **Boundary:** stub domain -> Xen (host crash), or -> the interrupt remapping entries of other domains' devices (01)
- **Precondition:** A compromised QEMU of an HVM qube with PCI passthrough.
- **Evidence tier:** nested lab: Xen 4.19.6-7 with emulated VT-d, stock against patched, debug and release (finder). The verifier re-read the source and logs only.
- **Grade:** `sec:low`. Host crashes and corruption of other devices' interrupt entries from a compromised stub domain. Only availability effects were shown, but Xen's SUPPORT.md counts stub-domain effects beyond its own guest as security.
- **Next step (recommendation only):** Follow up with the Xen security team: send 01, 03, 04 and 05 as patchless bug reports, since their effect leaves the stub domain's guest. Keep 06, 07, 10 and 11 in the tracker.

### Item 6: PV dom0 on the unreleased qubes-dev kernel can map a qube's ioreq page over its own RAM (qubes-issues#11422)

`ITEM 6: sec:low | upstream n/a | R4.3 n/a | R4.4 n/a | PV dom0 on the unreleased qubes-dev kernel can map a qube's ioreq page over its own RAM (qubes-issues#11422)`

- **Reported:** qubes-issues#11422, 17 Dec, [sec:low]
- **Upstream:** n/a. The code exists only on the QubesOS/linux-next qubes-dev branch (VirtIO-GPU development), not in Linux mainline and not in any released Qubes kernel.
- **Qubes R4.3:** n/a. not in kernel 6.18.68-1 or kernel-latest 7.3.9-1
- **Qubes R4.4 (main):** n/a. not in qubes-linux-kernel main
- **Public reply:** marmarek tagged the author on 18 Dec. valpackett answered on 19 Dec that the patch is probably not going anywhere, since gntdev-dmabuf also needs a PVH dom0, and that it will be dropped from the branch.
- **Attacker:** a qube whose VirtIO device is served by a PV dom0 running that branch
- **Boundary:** qube -> dom0 RAM
- **Precondition:** An unreleased development kernel, a PV dom0 and a VirtIO backend in dom0.
- **Evidence tier:** lab run on the qubes-dev kernel (tracker proof QubesOS__linux-next__privcmd-pv-ioreq-alias-combined); not re-run here
- **Grade:** `sec:low`. A real write into dom0 RAM, but only in unreleased development code that its author is removing.
- **Next step (recommendation only):** Wait: check that the patch has left qubes-dev. Nothing else.

### Item 7: PoD: a stub domain can mark 1 GiB populate-on-demand in one non-preemptible call

`ITEM 7: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | PoD: a stub domain can mark 1 GiB populate-on-demand in one non-preemptible call`

- **Reported:** xen-devel RFC 'x86/PoD: restrict MAX_ORDER bypass to control domain and coalesce chunks', 13 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00937.html); proof xenproject__xen__pod-order-and-chunk
- **Upstream:** none. In staging, populate_physmap() (xen/common/memory.c:241-243) still allows MAX_ORDER for any MEMF_populate_on_demand caller, and guest_physmap_mark_populate_on_demand() (xen/arch/x86/mm/p2m-pod.c:1385-1405) still computes chunk_order once. The only PoD commit since, ca76983599 (1 Dec), is unrelated.
- **Qubes R4.3:** not fixed. 4.19.6-9
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** no reply (msg00937 has no follow-ups)
- **Attacker:** a stub domain with XSM_TARGET over an HVM guest that has no passthrough device
- **Boundary:** stub domain -> Xen CPU time
- **Precondition:** a compromised QEMU
- **Evidence tier:** nested lab: one order-18 extent at an odd GFN ran 51-59 ms without preemption on a release build (297-376 ms on debug)
- **Grade:** `bug:low`. Tens of milliseconds of hypervisor latency per call, with no crash and no memory effect.
- **Next step (recommendation only):** Tracker only, under the hold on non-security submissions.

## B. A guest reaches Xen or the host


### Item 8: vPIC: an HVM guest with two vCPUs can crash the host (poll bit cleared outside the lock)

`ITEM 8: sec:mid | upstream none | R4.3 not fixed | R4.4 not fixed | vPIC: an HVM guest with two vCPUs can crash the host (poll bit cleared outside the lock)`

- **Reported:** security@xenproject.org only, 16 Dec, patchless report; proofs xenproject__xen__kits-2026-12-15 and xen__staging-rfc-e2e-2026-12-12
- **Upstream:** none. In staging, vpic_ioport_read() (xen/arch/x86/hvm/vpic.c:334-346) still clears vpic->poll without the vPIC lock before it calls vpic_intack(), and vpic_intack() (159-184) still has BUG_ON(irq < 0). The same code is on stable-4.19, stable-4.20 and stable-4.22.
- **Qubes R4.3:** not fixed. 4.19.6-9
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** The Xen security team acknowledged it privately on 16 Dec. No advisory yet.
- **Attacker:** the kernel of any HVM qube with two vCPUs (sys-net, sys-usb, Windows and other HVM qubes)
- **Boundary:** guest -> hypervisor: the host and every qube stop
- **Precondition:** An HVM guest with an ISA interrupt source. The test used the emulated UART and the PIT.
- **Evidence tier:** nested lab: upstream staging e1b61f9f54 and fd1959f8f6, release builds, nested in KVM. 'Xen BUG at arch/x86/hvm/vpic.c:169' and a panic about 20 s after the race started.
- **Grade:** `sec:mid`. Any HVM qube's kernel can stop the whole host. That ranks below memory corruption, and Qubes issues no bulletin for denial of service.
- **Next step (recommendation only):** Wait: acknowledged on 16 Dec.

### Item 9: time: a far single-shot timer makes a host CPU stop scheduling (stime2tsc() overflow)

`ITEM 9: sec:mid | upstream none | R4.3 not fixed | R4.4 not fixed | time: a far single-shot timer makes a host CPU stop scheduling (stime2tsc() overflow)`

- **Reported:** security@xenproject.org only, 16 Dec, patchless report; proofs xenproject__xen__stime2tsc-overflow and xenproject__xen__kits-2026-12-15
- **Upstream:** none. In staging, stime2tsc() (xen/arch/x86/time.c:1179-1199) passes the delta to scale_delta() unclamped, and VCPUOP_set_singleshot_timer (xen/common/domain.c:2263-2288) still has no upper bound. The same code is on stable-4.22. stable-4.19 and stable-4.20 have older versions with the same unchecked shift.
- **Qubes R4.3:** not fixed. 4.19.6-9
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** The Xen security team acknowledged it privately on 16 Dec. No advisory yet.
- **Attacker:** the kernel of any guest, PV, PVH or HVM, so any qube
- **Boundary:** guest -> hypervisor scheduling on the host CPU that holds the timer
- **Precondition:** Xen uses the TSC-deadline timer, its default on CPUs that have one.
- **Evidence tier:** nested lab: upstream staging e1b61f9f54, release build, nested in KVM. A probe guest pinned to that CPU got no CPU time in 40 s. In the first run dom0 had a vCPU there and stopped answering.
- **Grade:** `sec:mid`. Any qube can stop one host CPU for good, which hangs every vCPU that runs there. The effect is availability only.
- **Next step (recommendation only):** Wait: acknowledged on 16 Dec.

### Item 10: viridian: a synthetic timer count overflows and locks up a host CPU

`ITEM 10: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | viridian: a synthetic timer count overflows and locks up a host CPU`

- **Reported:** xen-devel RFC 'x86/viridian: prevent overflow and zero interval in start_stimer()', Cc security@xenproject.org, 12 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00923.html); proof xenproject__xen__viridian-stimer-overflow
- **Upstream:** none. In staging, start_stimer() (xen/arch/x86/hvm/viridian/time.c:145-195) still takes vs->count unbounded into the expiration and the TSC conversion. The same code is on stable-4.19 to 4.22.
- **Qubes R4.3:** not fixed. 4.19.6-9
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** no reply on xen-devel (msg00923 has no follow-ups)
- **Attacker:** the kernel of an HVM guest with Viridian synthetic timers enabled
- **Boundary:** guest -> hypervisor: a host CPU soft lockup on release builds, a panic on debug builds
- **Precondition:** viridian with stimer enabled. Qubes' default <viridian/> doesn't enable HVMPV_stimer, so this is opt-in only.
- **Evidence tier:** nested lab: upstream staging fd1959f8f6, nested. 'soft lockup - CPU#1 stuck for 26s' on release, and an immediate panic on debug.
- **Grade:** `sec:low`. A host CPU lockup, but only with a non-default Viridian setting.
- **Next step (recommendation only):** Follow up with the Xen security team: point out that a saturating stime2tsc() (item 9) also stops the release-build lockup, and keep the zero-interval part with the item 9 report.

### Item 11: vmsi: an HVM guest can crash Xen by racing MSI-X table reads against MSI-X disable

`ITEM 11: sec:mid | upstream none | R4.3 not fixed | R4.4 not fixed | vmsi: an HVM guest can crash Xen by racing MSI-X table reads against MSI-X disable`

- **Reported:** security@xenproject.org only, 17 Dec, '[BUG] x86/vmsi: HVM guest can crash Xen through an MSI-X table race [sec:mid]'; advisory 85; proof xenproject__xen__msix-desc-free-race
- **Upstream:** none. In staging, msixtbl_addr_to_desc() (xen/arch/x86/hvm/vmsi.c:201-222) still walks pdev->msi_list with plain list_for_each_entry(), while msi_free_irq() unlinks and frees descriptors without RCU. The same code is on stable-4.19, stable-4.20 and stable-4.22.
- **Qubes R4.3:** not fixed. 4.19.6-9
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** No public reply. The tracker records no answer.
- **Attacker:** the kernel of an HVM qube with a passed-through MSI-X device and two vCPUs (the default sys-net and sys-usb)
- **Boundary:** guest -> hypervisor: a read of a freed list node, then a host crash
- **Precondition:** An assigned MSI-X device whose guest driver is unbound, and two vCPUs.
- **Evidence tier:** live end to end in a nested lab: Qubes OS 4.3.2 nested in KVM with emulated VT-d, running the shipped xen-hypervisor-4.19.6-7. 3 of 3 runs crashed with list poison in the descriptor walk. The RCU test build ran 1,200 s without a crash.
- **Grade:** `sec:mid`. The default sys-net and sys-usb can crash the host through a use-after-free read in Xen. Only a crash was shown.
- **Next step (recommendation only):** Follow up with the Xen security team: one short mail asking them to confirm they received the 17-18 Dec reports that have no acknowledgement yet (items 11, 12, 13, 14, 15 and 43).

### Item 12: msi: enabling MSI while an MSI-X vector is mapped leaves the next guest without MSI-X

`ITEM 12: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | msi: enabling MSI while an MSI-X vector is mapped leaves the next guest without MSI-X`

- **Reported:** security@xenproject.org only, 17 Dec, '[BUG] x86/msi: guest MSI enable leaves the next guest without MSI-X [sec:low]'; advisory 87; proof xenproject__xen__msi-enable-breaks-msix-for-next-owner
- **Upstream:** none. In staging, __pci_enable_msi() (xen/arch/x86/msi.c) still calls __pci_disable_msix(old_desc) while the entry stays mapped, which drops used_entries a second time on teardown.
- **Qubes R4.3:** not fixed. 4.19.6-9
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** No public reply. The tracker records no answer.
- **Attacker:** the kernel of an HVM qube with a passed-through device that has both MSI and MSI-X
- **Boundary:** guest -> the next domain that is given the device (it gets no MSI-X interrupts)
- **Precondition:** The device is reassigned to another guest. It recovers after pciback rebinds it in dom0.
- **Evidence tier:** live end to end in a nested lab: Qubes OS 4.3.2 nested in KVM with emulated VT-d, shipped 4.19.6-7. The next guest got err 61 for every vector and no interrupts.
- **Grade:** `sec:low`. A cross-domain denial of service of one device, with a plain recovery path.
- **Next step (recommendation only):** Follow up with the Xen security team, in the same receipt mail as item 11.

### Item 13: vmsi: after a forced PCI detach, the old owner keeps access to the MSI-X mask bits

`ITEM 13: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | vmsi: after a forced PCI detach, the old owner keeps access to the MSI-X mask bits`

- **Reported:** security@xenproject.org only, 17 Dec, '[BUG] x86/vmsi: old owner keeps MSI-X mask access after forced detach [sec:low]'; advisory 86; proof xenproject__xen__msix-stale-entry-after-forced-detach
- **Upstream:** none. In staging, msixtbl_find_entry() (xen/arch/x86/hvm/vmsi.c) still matches on the guest table address only, with no owner check, and deassign_device() doesn't drop the old owner's entry.
- **Qubes R4.3:** not fixed. 4.19.6-9
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** No public reply. The tracker records no answer.
- **Attacker:** the kernel of an HVM qube that had the device
- **Boundary:** old owner -> the interrupt mask state of the new owner (dom0 in the test)
- **Precondition:** An administrator forces the detach (xl pci-detach -f) while a vector is bound. The Qubes workflows checked don't do that.
- **Evidence tier:** live end to end in a nested lab: Qubes OS 4.3.2 nested in KVM with emulated VT-d, shipped 4.19.6-7. The old guest masked dom0's interrupt, and dom0 lost its USB tablet until the guest unmasked it.
- **Grade:** `sec:low`. It crosses into another domain, but only after a forced detach that Qubes doesn't do.
- **Next step (recommendation only):** Follow up with the Xen security team, in the same receipt mail as item 11.

### Item 14: gnttab: GNTTABOP_cache_flush flushes a whole page from an offset and crashes Xen (4.17 to 4.20)

`ITEM 14: sec:low | upstream fixed 5642a6055c (4.21+ only) | R4.3 not fixed | R4.4 fixed 5642a6055c | gnttab: GNTTABOP_cache_flush flushes a whole page from an offset and crashes Xen (4.17 to 4.20)`

- **Reported:** security@xenproject.org only, 18 Dec, 'x86: GNTTABOP_cache_flush can run past the end of a page and crash the host (4.17 to 4.20)'; proof xenproject__xen__gnttab-cache-flush-page-overrun
- **Upstream:** fixed 5642a6055c (4.21+ only). Fixed for 4.21 and later by 5642a6055c ('x86/gnttab: do not implement GNTTABOP_cache_flush', 21 May 2025), which is on stable-4.21, stable-4.22 and staging. It is not on stable-4.19 or stable-4.20. There, the x86 clean_and_invalidate_dcache_va_range() (xen/arch/x86/include/asm/flushtlb.h:188-195) still flushes a whole page from p, which can include the offset.
- **Qubes R4.3:** not fixed. The shipped 4.19.6-9 binary crashed in the test. A 5642a6055c backport returned -ENOSYS.
- **Qubes R4.4 (main):** fixed 5642a6055c. 4.22.0 contains 5642a6055c
- **Public reply:** No public reply. The tracker records no answer.
- **Attacker:** the kernel of a PV guest: a PV qube (not the default) or a stub domain after a QEMU compromise
- **Boundary:** guest -> hypervisor: a FATAL PAGE FAULT and a host reset
- **Precondition:** A release build of 4.20 or older, and a guest page that ends a RAM region next to a page Xen doesn't map.
- **Evidence tier:** nested lab: the shipped xen-hypervisor-4.19.6-9 binary in a nested KVM VM. FATAL PAGE FAULT, host reset.
- **Grade:** `sec:low`. A host crash, but only from a PV domain: a non-default qube, or a stub domain after a QEMU compromise.
- **Next step (recommendation only):** Wait for the Xen security team, with the item 11 receipt mail. If they don't fix 4.19, propose a Qubes-side patch for qubes-vmm-xen release4.3 that backports 5642a6055c (one upstream commit, and no known x86 users of the operation).

### Item 15: FRED: a page fault on ERETU hands a PV guest another domain's page-fault address (4.21, 4.22)

`ITEM 15: sec:low | upstream none | R4.3 n/a | R4.4 not fixed | FRED: a page fault on ERETU hands a PV guest another domain's page-fault address (4.21, 4.22)`

- **Reported:** security@xenproject.org only, 17 Dec, 'x86/fred: #PF on ERETU can leak other domains' fault addresses to PV guests'; advisory 79; proof xen__x86-fred-eretu-event-leak
- **Upstream:** none. In staging, handle_eretu_event() still copies the event data the wrong way, '*cpu_regs_fred_info(regs) = *cpu_regs_fred_info(gregs);' (xen/arch/x86/traps.c:2552). The same line is on stable-4.22 (2578) and stable-4.21 (2576). Xen 4.19 has no FRED.
- **Qubes R4.3:** n/a. Xen 4.19 has no FRED code.
- **Qubes R4.4 (main):** not fixed. 4.22.0 is affected when FRED is in use. The workaround is fred=0.
- **Public reply:** No public reply. The tracker records no answer.
- **Attacker:** the kernel of a PV domain: a PV qube, or a PV stub domain after a QEMU compromise
- **Boundary:** PV guest <- page-fault addresses of other PV domains, dom0 included
- **Precondition:** Xen 4.21 or 4.22 with FRED in use: the default on AMD CPUs with FRED (Zen 6), opt-in on Intel.
- **Evidence tier:** emulator only: Bochs with FRED on an Intel model, running Xen 4.22.0, staging and the R4.4 development hypervisor. 12 dom0 page-fault addresses in 250,000 returns. No real FRED hardware.
- **Grade:** `sec:low`. It leaks addresses across domains, but little data, only in an emulator, and only on R4.4 with rare FRED hardware.
- **Next step (recommendation only):** Follow up with the Xen security team, in the same receipt mail as item 11.

### Item 16: FRED: spec-ctrl=ibpb-entry leaves PV guests without any IBPB

`ITEM 16: intended | upstream n/a | R4.3 n/a | R4.4 n/a | FRED: spec-ctrl=ibpb-entry leaves PV guests without any IBPB`

- **Reported:** security@xenproject.org only, 17 Dec; proof xen__x86-fred-pv-ibpb-entry
- **Upstream:** n/a. No change. The Xen security team considers the behaviour intended.
- **Qubes R4.3:** n/a. Xen 4.19 has no FRED
- **Qubes R4.4 (main):** n/a. intended upstream behaviour
- **Public reply:** The Xen security team answered on 17 Dec that this is intended FRED behaviour, not a security issue.
- **Attacker:** a PV guest's kernel (for example a stub domain)
- **Boundary:** none, by the project's design
- **Precondition:** FRED plus spec-ctrl=ibpb-entry
- **Evidence tier:** emulator only (Bochs): IBPBs were missing, no leak was shown
- **Grade:** `intended`. The project says the FRED entry path is designed this way.
- **Next step (recommendation only):** None.

### Item 17: HVM: an MMIO access that straddles the IO-APIC page crashes Xen (XSA-549)

`ITEM 17: sec:mid | upstream fixed XSA-549 | R4.3 not fixed | R4.4 not fixed | HVM: an MMIO access that straddles the IO-APIC page crashes Xen (XSA-549)`

- **Reported:** security@xenproject.org 10 Dec; xen-devel RFC 'x86/hvm: reject straddling MMIO accesses after domain_crash()' 11 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00878.html), withdrawn on 12 Dec as superseded by XSA-549; advisory 45
- **Upstream:** fixed XSA-549. XSA-549 (CVE-2026-142566), 11 Dec: 0822fd6794 on staging, 37d0932fff on stable-4.19, 88a0232594 on stable-4.20 and 7d42037581 on stable-4.22.
- **Qubes R4.3:** not fixed. 4.19.6-9 carries no XSA-549 patch. Qubes' XSA tracker lists XSA-549 as not affecting Qubes security, so it waits for a point release.
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1 predates XSA-549
- **Public reply:** none needed: Xen fixed it as an XSA, and we told the list on 12 Dec to disregard our RFC
- **Attacker:** the kernel of any HVM qube
- **Boundary:** guest -> hypervisor: a NULL+0x18 read and a host crash
- **Precondition:** an HVM qube (sys-net and sys-usb by default)
- **Evidence tier:** nested lab: nested Xen 4.19.6, not a Qubes desktop
- **Grade:** `sec:mid`. Default HVM qubes can crash the host. Xen fixed it, but Qubes counts it as denial of service and ships it only with a later point release.
- **Next step (recommendation only):** None for Xen. Update advisory 45 to say that Qubes' XSA tracker rates XSA-549 as not affecting Qubes, so no QSB is coming and the fix arrives with a point release.

### Item 18: time: a remote update of a vCPU's time area writes through a stale mapping (XSA-552)

`ITEM 18: sec:high | upstream fixed XSA-552 | R4.3 fixed 4.19.6-9 (QSB-131) | R4.4 not fixed | time: a remote update of a vCPU's time area writes through a stale mapping (XSA-552)`

- **Reported:** part of the 2 Dec private bundle (retracted advisory 00c); the 15 Dec kit was not sent because Xen published XSA-552 that day
- **Upstream:** fixed XSA-552. XSA-552 (CVE-2026-142569), 15 Dec: 0f55dac2b9 and 63ff34b475 on staging. The backports are the heads of stable-4.19 (f671f965a5), stable-4.20 (fd2ecf4e2b) and stable-4.22 (a00279bc19, 59e7e39179).
- **Qubes R4.3:** fixed 4.19.6-9 (QSB-131). patches 0513 and 0514 (xsa552-4.19). 4.19.6-9 is now in R4.3 current.
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1 has no xsa552 patch
- **Public reply:** Xen published XSA-552 on 15 Dec. Who it credits was not checked.
- **Attacker:** the kernel of an HVM guest with two vCPUs
- **Boundary:** guest -> hypervisor: a write through a mapping Xen no longer holds
- **Precondition:** Xen 4.18 or later, and two vCPUs
- **Evidence tier:** nested lab: a debug-build FATAL PAGE FAULT in 2 of 2 runs. Release builds showed no fault.
- **Grade:** `sec:high`. Xen's advisory says privilege escalation can't be ruled out, and Qubes issued QSB-131. This audit itself showed only a debug-build crash.
- **Next step (recommendation only):** None for R4.3. R4.4 is item 34.

### Item 19: grant table: insufficient unmap checks for HVM domains (XSA-543)

`ITEM 19: sec:high | upstream fixed XSA-543 | R4.3 fixed 4.19.6-7 (QSB-126) | R4.4 not fixed | grant table: insufficient unmap checks for HVM domains (XSA-543)`

- **Reported:** part of the 2 Dec private bundle (patch 11327-01, retracted advisory 00c)
- **Upstream:** fixed XSA-543. XSA-543 (CVE-2026-142564), 3 Dec.
- **Qubes R4.3:** fixed 4.19.6-7 (QSB-126). 0510-xsa543.patch on release4.3
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1 has no xsa543 patch
- **Public reply:** Xen published XSA-543 on 3 Dec. This audit claims no credit for it.
- **Attacker:** the kernel of an HVM guest
- **Boundary:** guest -> hypervisor grant handling
- **Precondition:** an HVM guest
- **Evidence tier:** source and model only. This audit's claim was retracted (not demonstrated).
- **Grade:** `sec:high`. Qubes issued QSB-126 for it.
- **Next step (recommendation only):** None for R4.3. R4.4 is item 34.

### Item 20: Other Xen candidates of the 2 Dec bundle (11327-03 to 11327-08), later fixed by XSAs crediting others or by plain commits

`ITEM 20: sec:low | upstream fixed XSA-542/548/550/551 | R4.3 not fixed | R4.4 not fixed | Other Xen candidates of the 2 Dec bundle (11327-03 to 11327-08), later fixed by XSAs crediting others or by plain commits`

- **Reported:** security@xenproject.org 2 Dec (bundle); retracted advisory 00f; qubes-issues#11327 (self-closed, not planned)
- **Upstream:** fixed XSA-542/548/550/551. 11327-03 is XSA-550, 11327-04 XSA-548, 11327-05 XSA-551 and 11327-06 XSA-542. 11327-07, the NULL ioreq.va, is covered by fefe9682f9 'ioreq: avoid insufficiently set up servers' (staging 10 Dec, stable-4.22 00e7dfe520, not on stable-4.19). 11327-08, the PoD BUG_ON on a p2m_ioreq_server page, may be covered by ca76983599 'x86/PoD: replace p2m_is_ram() uses' (1 Dec, not on stable-4.19); not verified.
- **Qubes R4.3:** not fixed. 4.19.6-9 carries none of these. Qubes' XSA tracker rates XSA-542, 548, 550 and 551 as not affecting Qubes.
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1 predates all of them
- **Public reply:** Xen fixed four of them as XSAs that credit others. There was no reply to the bundle.
- **Attacker:** guest kernels (HVM, PV or 32-bit, depending on the item)
- **Boundary:** guest -> hypervisor (BUG or crash class)
- **Precondition:** varies; Qubes judged none of the four XSAs to affect Qubes
- **Evidence tier:** source and model only; this audit's claims were retracted
- **Grade:** `sec:low`. The host-crash defects are real and fixed upstream, but Qubes rates them as not affecting Qubes, and this audit demonstrated none of them.
- **Next step (recommendation only):** None. Qubes gets these with a point release.

## C. Other Xen hypervisor, toolstack and Qubes Xen packaging items


### Item 21: vHPET: re-arming a level-triggered timer during its callback hits ASSERT_UNREACHABLE()

`ITEM 21: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | vHPET: re-arming a level-triggered timer during its callback hits ASSERT_UNREACHABLE()`

- **Reported:** xen-devel RFC 'x86/vhpet: handle concurrent re-arming of level-triggered timers', 13 Dec, no security Cc (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00936.html); proof xenproject__xen__hpet-isr-race
- **Upstream:** none. In staging, hpet_timer_fired() (xen/arch/x86/hvm/hpet.c:215-224) still reaches ASSERT_UNREACHABLE() when the ISR bit is already set. The same code is on stable-4.19 to 4.22.
- **Qubes R4.3:** not fixed. 4.19.6-9
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** no reply (msg00936 has no follow-ups)
- **Attacker:** the kernel of an HVM guest with two vCPUs
- **Boundary:** none on release builds: by the code, only the guest's own vIO-APIC counts are skewed
- **Precondition:** A debug build (not security supported) for the crash.
- **Evidence tier:** nested lab: upstream staging, debug build, 3 of 3 panics. The release build wasn't run.
- **Grade:** `bug:low`. Only a debug-build crash. On release builds the effect stays inside the guest.
- **Next step (recommendation only):** Tracker only, under the hold on non-security submissions.

### Item 22: VT-d: clear_fault_bits() clears only the first fault register, and RMRR scope walks overrun

`ITEM 22: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | VT-d: clear_fault_bits() clears only the first fault register, and RMRR scope walks overrun`

- **Reported:** xen-devel RFC 0/2 and 1/2 'VT-d: walk all fault registers and stop RMRR scope walks at the end', 12 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00926.html, msg00927.html). 2/2 was refused by the mail provider and never sent. Our replies went on 14 Dec (msg01030) and 15 Dec (msg01164).
- **Upstream:** none. In staging, clear_fault_bits() (xen/drivers/passthrough/vtd/iommu.c:2418-2432) still ends at reg + cap_num_fault_regs(), a count used as a byte offset, so it clears only the first fault recording register. The same code is on stable-4.19 to 4.22. The RMRR part wasn't re-read.
- **Qubes R4.3:** not fixed. 4.19.6-9
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** Jan Beulich, 14 Dec (msg00976): our RFCs ask no specific questions, patch 2/2 never reached the list, and the project has to work out whether and how it can take such contributions. Stefano Stabellini, 15 Dec (msg01088): patches without a Signed-off-by from a real person can't be accepted, and bug reports without a patch, ideally with a reproducer, are welcome.
- **Attacker:** none needed: stale fault records at boot or resume, and RMRR data from firmware
- **Boundary:** none
- **Precondition:** VT-d hardware with more than one fault recording register
- **Evidence tier:** source only
- **Grade:** `bug:low`. Boot and resume hygiene with input from firmware. No guest can drive it.
- **Next step (recommendation only):** Tracker only. This thread set the project's rule of patchless bug reports.

### Item 23: xenstored: any guest can stall xenstored for about 30 s per transaction (duplicate scan before the quota check)

`ITEM 23: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | xenstored: any guest can stall xenstored for about 30 s per transaction (duplicate scan before the quota check)`

- **Reported:** xen-devel RFC 'tools/xenstored: charge queued watch events before scanning for duplicates', 11 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00881.html), with security@xenproject.org added in Cc on 12 Dec (msg00911); qubes-vmm-xen#229; advisory 60
- **Upstream:** none. In staging, send_event() (tools/xenstored/core.c:1131-1175) still walks conn->out_list looking for a duplicate before domain_memory_add_chk() charges the event. No xenstored commit since.
- **Qubes R4.3:** not fixed. 4.19.6-9. marmarek closed qubes-vmm-xen#229 on 11 Dec: XSA and other fixes come through point releases.
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** No reply on xen-devel. The tracker records no answer from the security team.
- **Attacker:** any qube, as a xenstore client
- **Boundary:** qube -> the xenstored shared by all qubes (qube starts, device attach, new qrexec connections)
- **Precondition:** none beyond a running qube
- **Evidence tier:** harness: real xenstored objects linked into a test program; no live dom0
- **Grade:** `sec:low`. One qube can hold up the control plane of all others for about 30 s per transaction, again and again. That is availability only, and was measured in a harness.
- **Next step (recommendation only):** Follow up with the Xen security team: Xen's own triage note said it may count as security, and there has been no answer since 12 Dec.

### Item 24: xenstored: transaction read records of missing nodes are not charged to the memory quota

`ITEM 24: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | xenstored: transaction read records of missing nodes are not charged to the memory quota`

- **Reported:** xen-devel RFC 'tools/xenstored: account transaction accessed_node records to ACC_MEM', 11 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00880.html)
- **Upstream:** none. In staging, access_node() (tools/xenstored/transaction.c) still allocates the accessed_node record and its name without domain_memory_add_chk().
- **Qubes R4.3:** not fixed. 4.19.6-9
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** no reply (msg00880 has no follow-ups)
- **Attacker:** any qube
- **Boundary:** qube -> dom0 memory used by xenstored
- **Precondition:** Open transactions. Ten transactions of 1024 long reads pinned about 20 MiB.
- **Evidence tier:** harness only
- **Grade:** `sec:low`. It gets around xenstored's memory quota, about 20 MiB per qube with the default limits. Availability only, measured in a harness.
- **Next step (recommendation only):** Follow up with the Xen security team, together with the stall report: both bypass xenstored quotas.

### Item 25: xenstored: stale permission entries of a dead domain can match a new domain that reuses its ID

`ITEM 25: bug:low | upstream none | R4.3 n/a | R4.4 n/a | xenstored: stale permission entries of a dead domain can match a new domain that reuses its ID`

- **Reported:** xen-devel RFC 'tools/xenstored: prune stale domain permissions before bumping generation on commit', 11 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00882.html)
- **Upstream:** none. In staging, finalize_transaction() (tools/xenstored/transaction.c) still sets the committed node's generation without dropping stale non-owner permission entries.
- **Qubes R4.3:** n/a. Qubes patch 1011 never reuses domain IDs, so the trigger can't happen
- **Qubes R4.4 (main):** n/a. patch 1011 is on main too
- **Public reply:** no reply (msg00882 has no follow-ups)
- **Attacker:** upstream: a new domain that gets a dead domain's ID while another transaction is open
- **Boundary:** upstream: domain -> another domain's xenstore nodes
- **Precondition:** domain ID reuse, which Qubes doesn't do
- **Evidence tier:** source and harness
- **Grade:** `bug:low`. No Qubes qube can reuse a domain ID, and the upstream impact wasn't shown.
- **Next step (recommendation only):** Tracker only.

### Item 26: xenstored: NULL dereference for DOMID_ANY from a dom0 socket client

`ITEM 26: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | xenstored: NULL dereference for DOMID_ANY from a dom0 socket client`

- **Reported:** xen-devel RFC 'tools/xenstored: fix NULL dereference for DOMID_ANY from socket clients', 11 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00883.html)
- **Upstream:** none. In staging, domain_alloc_permrefs() (tools/xenstored/domain.c:1774-1789) still reads conn->domain->features.
- **Qubes R4.3:** not fixed. 4.19.6-9
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** no reply (msg00883 has no follow-ups)
- **Attacker:** none: only root in dom0 can open the xenstored socket
- **Boundary:** none
- **Precondition:** a dom0 tool using DOMID_ANY over the socket
- **Evidence tier:** harness
- **Grade:** `bug:low`. Only dom0 can trigger it.
- **Next step (recommendation only):** Tracker only.

### Item 27: xenstored: the XSA-514 follow-up leaves out the pad field, which breaks the next live update

`ITEM 27: bug:low | upstream none | R4.3 n/a | R4.4 n/a | xenstored: the XSA-514 follow-up leaves out the pad field, which breaks the next live update`

- **Reported:** xen-devel RFC 'tools/xenstored: add missing pad field to struct xs_state_watch_ext', 11 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00884.html), with security@ added in Cc on 12 Dec (msg00912); qubes-vmm-xen#229; advisory 60
- **Upstream:** none. In staging, struct xs_state_watch_ext (tools/xenstored/xenstore_state.h:106-113) still has no pad field, and dump_state_watches() (tools/xenstored/watch.c:340-342) still copies watch->depth as is.
- **Qubes R4.3:** n/a. The defect is in 4.22 and staging code, and Qubes doesn't live-update xenstored.
- **Qubes R4.4 (main):** n/a. 4.22 has the code, but Qubes doesn't use xenstored live update
- **Public reply:** no reply on xen-devel
- **Attacker:** a guest whose watch is saved across a live update
- **Boundary:** guest -> xenstored live update
- **Precondition:** xenstored live update, which Qubes doesn't use
- **Evidence tier:** harness
- **Grade:** `bug:low`. Real upstream, but Qubes never runs the affected path.
- **Next step (recommendation only):** Tracker only.

### Item 28: xenconsoled: guest console logs in dom0 grow without limit

`ITEM 28: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | xenconsoled: guest console logs in dom0 grow without limit`

- **Reported:** xen-devel RFC 'tools/xenconsoled: bound per-file console log growth', 11 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00841.html); qubes-vmm-xen#230; advisory 60
- **Upstream:** none. Staging tools/console/daemon/io.c has no size limit for guest logs. The only xenconsoled commits since are 301fa2726d (sscanf check) and an unmerged --syslog option.
- **Qubes R4.3:** not fixed. marmarek closed qubes-vmm-xen#230 on 11 Dec. The advisory documents a log workaround.
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1
- **Public reply:** no reply on xen-devel
- **Attacker:** any qube that writes to its console
- **Boundary:** qube -> free space on dom0's root file system
- **Precondition:** none; the calculated rate filled 12 GiB in about 30 minutes
- **Evidence tier:** sanitizer build of the real source; the fill rate was calculated, not run on a live dom0
- **Grade:** `sec:low`. A qube can fill dom0's disk. That is availability only, calculated rather than shown.
- **Next step (recommendation only):** Tracker only. Qubes declined the cap, and the workaround stays in advisory 60.

### Item 29: libxl: a guest's CD-ROM eject request crashes the xl monitor (regression of the XSA-175 fix)

`ITEM 29: bug:low | upstream none | R4.3 n/a | R4.4 n/a | libxl: a guest's CD-ROM eject request crashes the xl monitor (regression of the XSA-175 fix)`

- **Reported:** security@xenproject.org only, 16 Dec, patchless report; proof xenproject__xen__libxl-disk-eject-libxl-path
- **Upstream:** none. In staging, libxl_evenable_disk_eject() (tools/libs/light/libxl_disk.c:80-125) still reads 'backend' and 'dev' from the guest-writable frontend path (libxl__domain_device_frontend_path), not the /libxl path. The same code is on stable-4.19 to 4.22.
- **Qubes R4.3:** n/a. Qubes manages domains through libvirt, whose libxl driver never enables the eject event
- **Qubes R4.4 (main):** n/a. same
- **Public reply:** The Xen security team acknowledged it privately on 16 Dec. No advisory yet.
- **Attacker:** the kernel of an HVM guest with a CD-ROM, managed by xl
- **Boundary:** upstream: guest -> the xl process in dom0 that monitors it
- **Precondition:** xl manages the domain, which Qubes doesn't
- **Evidence tier:** nested lab: upstream staging tools, a real xl create, stock against patched
- **Grade:** `bug:low`. A real upstream regression of XSA-175 hardening that no Qubes qube can reach.
- **Next step (recommendation only):** Wait: acknowledged on 16 Dec.

### Item 30: libxenvchan: a vchan server crashes instead of failing when its setup fails

`ITEM 30: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | libxenvchan: a vchan server crashes instead of failing when its setup fails`

- **Reported:** xen-devel RFC 'tools/libs/vchan: initialize the structure before error paths', 11 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00784.html); qubes-vmm-xen#224 [bug:mid]
- **Upstream:** none. Staging tools/libs/vchan/init.c still allocates the structure with malloc() at lines 338 and 416, so libxenvchan_close() reads uninitialised ring fields.
- **Qubes R4.3:** not fixed. no fix on release4.3. The open PR #224 targets main, and its package was tested in a Qubes OS 4.3.2 dom0 on 16 Dec.
- **Qubes R4.4 (main):** not fixed. qubes-vmm-xen#224 (patch 0630 on main 9b0525d) is open with no review
- **Public reply:** No reply on xen-devel. No review on #224.
- **Attacker:** none shown: it needs event-channel or grant setup to fail in that process
- **Boundary:** none shown
- **Precondition:** resource exhaustion in dom0 at the moment qrexec-client starts
- **Evidence tier:** live: Qubes OS 4.3.2 dom0 with the package as built; the shipped library crashed, the patched one failed cleanly
- **Grade:** `bug:low`. A crash only on a setup failure, with no cross-domain trigger shown.
- **Next step (recommendation only):** Wait for review of qubes-vmm-xen#224.

### Item 31: Qubes patch 1011: when domain IDs run out, domain creation leaves domctl_lock held (qubes-issues#11354)

`ITEM 31: bug:low | upstream n/a | R4.3 not fixed | R4.4 not fixed | Qubes patch 1011: when domain IDs run out, domain creation leaves domctl_lock held (qubes-issues#11354)`

- **Reported:** qubes-issues#11354 (10 Dec) and qubes-vmm-xen#226 (10 Dec, reworked 16 Dec) [bug:low]; advisory 37
- **Upstream:** n/a. This is a Qubes patch. The same leak is in QubesOS/xen dev-qubes 0bc9cd4722, per advisory 37.
- **Qubes R4.3:** not fixed. #226 open, no review; #11354 has labels P: default and pr submitted
- **Qubes R4.4 (main):** not fixed. patch 1011 is on main
- **Public reply:** No maintainer comment. The issue was labelled.
- **Attacker:** any qube allowed to start disposables (the default policy allows several services)
- **Boundary:** qube -> the toolstack: no qube can stop, pause or start until a hard power-off
- **Precondition:** 32,751 domain creations since boot
- **Evidence tier:** live on a throwaway nested Xen 4.19
- **Grade:** `bug:low`. A whole-system hang, but it needs tens of thousands of qube starts, and policy can stop it.
- **Next step (recommendation only):** Wait for review of qubes-vmm-xen#226.

### Item 32: Lazy FPU switching in R4.3 lets a qube see when the previous qube on that core used AVX

`ITEM 32: sec:low | upstream fixed 70a6abd2cd (4.22) | R4.3 not fixed | R4.4 fixed 4.22.0 | Lazy FPU switching in R4.3 lets a qube see when the previous qube on that core used AVX`

- **Reported:** tracker advisory 77, and our comments on qubes-issues#11369 (feature request on Xen mitigation defaults, label security)
- **Upstream:** fixed 70a6abd2cd (4.22). Xen 4.22 always uses eager FPU: 70a6abd2cd 'x86: Always use eager-fpu' (30 Mar 2026), in RELEASE-4.22.0. Xen 4.19 keeps lazy switching by default on AMD, and spec-ctrl=eager-fpu=1 turns it off.
- **Qubes R4.3:** not fixed. The 4.19.6-9 default is unchanged. The workaround is the spec-ctrl=eager-fpu=1 option.
- **Qubes R4.4 (main):** fixed 4.22.0. eager FPU only
- **Public reply:** #11369 is open (C: Xen, security, P: default). A user offered to test on 15 Dec. No maintainer decision yet.
- **Attacker:** an unprivileged process in any qube
- **Boundary:** qube -> another qube's activity on the same core (whether AVX state was in use, not its contents)
- **Precondition:** lazy FPU switching: the 4.19 default on AMD and some Intel models
- **Evidence tier:** live on bare metal: Intel Xeon E-2386G with lazy switching forced on, and AMD Ryzen 7 9700X (Zen 5) with the default, Xen 4.19.6-9
- **Grade:** `sec:low`. A cross-qube side channel that shows activity, not data.
- **Next step (recommendation only):** Wait for the Qubes decision on #11369, which already carries the measurements.

### Item 33: R4.3 shipped without the XSA-537 and XSA-538 fixes at first (and XSA-534/540 hit only non-default hosts)

`ITEM 33: sec:high | upstream fixed XSA-537/538 | R4.3 fixed 4.19.6-8 (QSB-130) | R4.4 not fixed | R4.3 shipped without the XSA-537 and XSA-538 fixes at first (and XSA-534/540 hit only non-default hosts)`

- **Reported:** tracker advisories 80, 81 and 82
- **Upstream:** fixed XSA-537/538. XSA-537 (1de334a3ef) and XSA-538 (366ad1900b) on staging, 15 Dec, with stable backports. XSA-534 and XSA-540 were published the same day.
- **Qubes R4.3:** fixed 4.19.6-8 (QSB-130). patches 0511 and 0512; 4.19.6-9 is in R4.3 current. Qubes rates XSA-534 and 540 as not affecting Qubes.
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1 has no xsa537 or xsa538 patch (item 34)
- **Public reply:** Qubes published QSB-130 on 15 Dec
- **Attacker:** guest kernels (an HVM qube with a passed-through device for 537, AMD NPT for 538)
- **Boundary:** guest -> hypervisor memory
- **Precondition:** see the XSAs
- **Evidence tier:** the XSAs; plus a live GFN-bounds check (proof QubesOS__qubes-vmm-xen__xsa-538-gfn-bounds-live)
- **Grade:** `sec:high`. Qubes issued QSB-130 for both.
- **Next step (recommendation only):** None for R4.3. Update advisories 80 and 81: 4.19.6-9 is now in R4.3 stable, not only testing.

### Item 34: R4.4 development Xen (qubes-vmm-xen main, 4.22.0-1) lacks the XSA fixes released after 4.22.0 that Qubes rates as affecting it

`ITEM 34: sec:mid | upstream fixed XSA-524/525/535/537/538/543/552 | R4.3 n/a | R4.4 not fixed | R4.4 development Xen (qubes-vmm-xen main, 4.22.0-1) lacks the XSA fixes released after 4.22.0 that Qubes rates as affecting it`

- **Reported:** tracker only (proofs QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap and 2026-12-15-xsa-533-541); not submitted
- **Upstream:** fixed XSA-524/525/535/537/538/543/552. All these are fixed upstream. stable-4.22 has the 11-15 Dec fixes, and RELEASE-4.22.1 (27 Nov) the earlier ones.
- **Qubes R4.3:** n/a. R4.3 carries patches 0503-0514 for these
- **Qubes R4.4 (main):** not fixed. main 9b0525d (8 Dec) is 4.22.0 plus xsa515 and two XSA-523 patches only
- **Public reply:** none (not submitted)
- **Attacker:** as in each XSA (guests and stub domains)
- **Boundary:** guest -> hypervisor
- **Precondition:** Installs of the R4.4 development packages only (testers); R4.4 isn't released
- **Evidence tier:** patch-list comparison
- **Grade:** `sec:mid`. The XSAs are high impact, but only unreleased development builds are exposed.
- **Next step (recommendation only):** Propose a Qubes-side patch in qubes-vmm-xen main (rebase on 4.22.1 plus the 15 Dec XSAs), after checking that no newer R4.4 branch already does it.

### Item 35: Xen 4.19: guest_physmap_add_page() can write an M2P entry for a page that was just freed

`ITEM 35: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Xen 4.19: guest_physmap_add_page() can write an M2P entry for a page that was just freed`

- **Reported:** tracker only (advisory 22, item h10-02); never mailed because no impact was shown
- **Upstream:** none. Not sent, and not re-read in this pass.
- **Qubes R4.3:** not fixed. patch in the tracker only
- **Qubes R4.4 (main):** not fixed
- **Public reply:** none (never sent)
- **Attacker:** a PV guest with two or more vCPUs, or two compromised helper domains
- **Boundary:** none shown
- **Precondition:** multi-vCPU PV qubes, which aren't the Qubes default
- **Evidence tier:** source, pthreads model and sanitizer harness; not on a running Xen
- **Grade:** `bug:low`. A bookkeeping race with no harm shown.
- **Next step (recommendation only):** Tracker only.

### Item 36: Other tracker-only Xen hypervisor and toolstack hardening (advisories 08, 37 apart from bind_pt_irq, 45 apart from XSA-549)

`ITEM 36: bug:low | upstream fixed partly (FEMMS 867580e850) | R4.3 not fixed | R4.4 not fixed | Other tracker-only Xen hypervisor and toolstack hardening (advisories 08, 37 apart from bind_pt_irq, 45 apart from XSA-549)`

- **Reported:** tracker only; never mailed (advisories 08, 37 and 45)
- **Upstream:** fixed partly (FEMMS 867580e850). FEMMS without get_fpu() (37, 0006) is fixed by 867580e850 on staging (9 Dec), 575fa8af39 on stable-4.20 and 8d6db324a9 on stable-4.22, but not on stable-4.19. The AMD-Vi alias NULL dereference (37, 0001) may be covered by 6002a24607 (staging only, 11 Dec); not verified. The rest (INVEPT with vpid=0, VT-d bounds, libelf/lz4/libxenguest, advisory 08 packaging) wasn't sent and wasn't re-read.
- **Qubes R4.3:** not fixed. 4.19.6-9 carries none of these
- **Qubes R4.4 (main):** not fixed. main 4.22.0-1 predates the FEMMS fix
- **Public reply:** none (never sent)
- **Attacker:** mixed. The FEMMS crash needs an AMD family 10h/12h CPU with 3DNow!; the rest needs dom0, boot input or unusual hardware
- **Boundary:** mostly none; FEMMS is guest -> host on obsolete CPUs
- **Precondition:** see the advisories
- **Evidence tier:** harnesses, builds and sanitizer suites; FEMMS by source
- **Grade:** `bug:low`. Hardening, or crashes on hardware that Qubes users don't run.
- **Next step (recommendation only):** Tracker only. Note in advisory 37 that upstream fixed FEMMS on 9 Dec (not on 4.19).

### Item 37: Qubes stubdomain patch 0005: a PCI device in an HVM qube answers at its old address after a BAR write (qubes-issues#11403)

`ITEM 37: bug:low | upstream n/a | R4.3 not fixed | R4.4 not fixed | Qubes stubdomain patch 0005: a PCI device in an HVM qube answers at its old address after a BAR write (qubes-issues#11403)`

- **Reported:** qubes-issues#11403, 12 Dec [bug:low]; advisory 10
- **Upstream:** n/a. This is in the Qubes stub-domain QEMU patch, not upstream Xen.
- **Qubes R4.3:** not fixed. issue open (P: minor, needs diagnosis)
- **Qubes R4.4 (main):** not fixed
- **Public reply:** Labelled only.
- **Attacker:** the guest itself
- **Boundary:** none (the guest's own device)
- **Precondition:** PCI passthrough
- **Evidence tier:** live on bare metal
- **Grade:** `bug:low`. It affects only the device of the guest that writes the BAR.
- **Next step (recommendation only):** Wait.

### Item 38: Changing an HVM qube's net qube leaves its stub domain connected to the old net qube (qubes-issues#6829)

`ITEM 38: sec:mid | upstream n/a | R4.3 not fixed | R4.4 not fixed | Changing an HVM qube's net qube leaves its stub domain connected to the old net qube (qubes-issues#6829)`

- **Reported:** qubes-vmm-xen#231 and qubes-vmm-xen-stubdom-linux#78 (16 Dec) [sec:mid]; qubes-core-admin#1029 (tests) and #1044 (draft); proof QubesOS__qubes-vmm-xen__stubdom-nic-hotplug
- **Upstream:** n/a. This is Qubes libxl and stub-domain integration.
- **Qubes R4.3:** not fixed. no fix on release4.3; the PRs target main
- **Qubes R4.4 (main):** not fixed. qubes-vmm-xen#231 (patch 0631 on main) and qubes-vmm-xen-stubdom-linux#78 are open with no review
- **Public reply:** marmarek asked on 16 Dec for a proper libxl and stub-domain fix, which the two PRs are. ben-grande asked on 17 Dec for regression tests and for the pre-set handler to stop detaching the old net qube; our answers and the revised draft went out on 17-18 Dec.
- **Attacker:** untrusted software in the HVM qube (for example Windows without the Qubes PV network driver), whose emulated-NIC traffic keeps leaving through the old net qube
- **Boundary:** the HVM qube's traffic -> the old net qube (for example around a VPN qube)
- **Precondition:** An HVM qube on its emulated NIC whose net qube is changed or removed while it runs. Users reported it in #6829, which the maintainers labelled security.
- **Evidence tier:** live on bare metal: Qubes OS 4.3.2, Xen 4.19.6-7, stock against patched
- **Grade:** `sec:mid`. Traffic keeps flowing through a net qube the user removed, which breaks the expected routing isolation.
- **Next step (recommendation only):** Wait: maintainer review is pending, and ben-grande's points were answered.

## D. Linux and Windows PV drivers, QEMU, and retracted claims


### Item 39: Linux xen-blkback: a frontend can make dom0 use a freed xenbus device (XSA-544, qubes-issues#11315)

`ITEM 39: sec:high | upstream fixed XSA-544 | R4.3 fixed (QSB-129) | R4.4 fixed | Linux xen-blkback: a frontend can make dom0 use a freed xenbus device (XSA-544, qubes-issues#11315)`

- **Reported:** qubes-issues#11315 and qubes-linux-kernel#1426 (early December); stable backport request to stable@vger.kernel.org 10 Dec; advisory 01
- **Upstream:** fixed XSA-544. XSA-544 (CVE-2026-145923, CVE-2026-145927): mainline 9a4a429a96 'xen/blkback: avoid freeing xenbus-device before end of use' (9 Dec). Stable: 2f5d0c6f88 in 6.18.68 and fe8d74082f in 6.12.122.
- **Qubes R4.3:** fixed (QSB-129). QSB-129: kernels 7.3.7-2, 6.18.66-2 and 6.12.120-2. R4.3 current now has 6.18.68-1, 7.3.9-1 and 6.12.122-1.
- **Qubes R4.4 (main):** fixed. qubes-linux-kernel main 7.3.9 and stable-6.18 6.18.68 are past the fix
- **Public reply:** Fixed as XSA-544; #11315 closed as completed
- **Attacker:** a qube using a dom0-backed disk (the frontend)
- **Boundary:** qube -> dom0 kernel (use-after-free)
- **Precondition:** in-flight I/O while the frontend switches to XenbusStateUnknown
- **Evidence tier:** per advisory 01 and QSB-129
- **Grade:** `sec:high`. A qube reaches a use-after-free in the dom0 kernel, and Qubes issued QSB-129.
- **Next step (recommendation only):** None.

### Item 40: Linux xen-netback: concurrent multicast list updates across queues corrupt memory in the net qube (XSA-546, qubes-issues#11328)

`ITEM 40: sec:mid | upstream fixed XSA-546 | R4.3 fixed (QSB-129) | R4.4 fixed | Linux xen-netback: concurrent multicast list updates across queues corrupt memory in the net qube (XSA-546, qubes-issues#11328)`

- **Reported:** qubes-issues#11328 (self-closed after the XSA); advisory 06
- **Upstream:** fixed XSA-546. XSA-546 (CVE-2026-145925): mainline eefd1a5218 (9 Dec). Stable: 9d9c2bcfca in 6.18.68 and 74f80df37c in 6.12.122. Qubes already carried xsa546-linux.patch.
- **Qubes R4.3:** fixed (QSB-129). kernels per QSB-129; current has 6.18.68-1
- **Qubes R4.4 (main):** fixed. kernel main 7.3.9
- **Public reply:** Fixed as XSA-546
- **Attacker:** the kernel of a qube attached to a net qube
- **Boundary:** client qube -> the net qube's kernel (sys-firewall by default)
- **Precondition:** a multi-queue vif
- **Evidence tier:** live panics of 2-vCPU net qubes (advisory 06)
- **Grade:** `sec:mid`. It corrupts memory in the net qube's kernel, but only panics were shown, and the net qube is itself an untrusted qube.
- **Next step (recommendation only):** None.

### Item 41: Linux xen-netback: a frontend can set the control-ring producer index billions of requests ahead

`ITEM 41: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen-netback: a frontend can set the control-ring producer index billions of requests ahead`

- **Reported:** netdev and xen-devel RFC '[RFC PATCH net] xen-netback: check the control ring producer index', Cc security@xenproject.org, 12 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00924.html); proof linux__xen-net__e2e-2026-12-12
- **Upstream:** none. In mainline 7.4 (87b69755cf), net/main (8092f60a20), linux-next 20261218 and stable 6.18.70 and 6.12.123, xenvif_ctrl_action() (drivers/net/xen-netback/netback.c:1704-1730) still loops until req_cons reaches req_prod, with no RING_REQUEST_PROD_OVERFLOW() check.
- **Qubes R4.3:** not fixed. kernel 6.18.68-1 and 7.3.9-1; no Qubes patch
- **Qubes R4.4 (main):** not fixed. kernel main 7.3.9
- **Public reply:** no reply on netdev or xen-devel (msg00924 has no follow-ups)
- **Attacker:** the kernel of any qube attached to a net qube
- **Boundary:** client qube -> the net qube's CPU (its control IRQ thread runs at SCHED_FIFO)
- **Precondition:** none. Linux netfront has no control ring, but a malicious frontend can set one up.
- **Evidence tier:** live on bare metal: Qubes OS 4.3.2 with throwaway PVH guests. One bogus event cost 26.3 s of CPU.
- **Grade:** `sec:low`. Any client qube can stall its net qube for tens of seconds per event. Availability only.
- **Next step (recommendation only):** Follow up with the Xen security team (Cc'd since 12 Dec, no answer) as a patchless report, or keep it in the tracker as availability-only.

### Item 42: Linux xen-netback: unbounded frontend xdp-headroom, and hash state kept across reconnects (11 Dec hardening RFC 1/2 and 2/2)

`ITEM 42: bug:low | upstream fixed XSA-547 (reset part only) | R4.3 fixed partly | R4.4 fixed partly | Linux xen-netback: unbounded frontend xdp-headroom, and hash state kept across reconnects (11 Dec hardening RFC 1/2 and 2/2)`

- **Reported:** xen-devel and netdev RFC 1/2 'xen-netback: bound frontend xdp-headroom and snapshot per-SKB RX headroom' and 2/2 'xen-netback: reset Toeplitz hash state on disconnect and harden key/cache handling', 11 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00886.html, msg00885.html)
- **Upstream:** fixed XSA-547 (reset part only). The reset part of 2/2 is covered by d369d8cad4 'xen-netback: reset the hash configuration when the control ring goes away' (XSA-547, by Jiwoo Kim, mainline 9 Dec; 6.18.68 b3ac1cb3df, 6.12.122 a030d0a7f5). The rest is not fixed: xenvif_update_needed_slots() (drivers/net/xen-netback/rx.c:48) still uses DIV_ROUND_UP(skb->len, XEN_PAGE_SIZE) with no headroom bound, and xenvif_add_hash() still reads the module parameter xenvif_hash_cache_size at each use.
- **Qubes R4.3:** fixed partly. 6.18.68-1 has the XSA-547 reset
- **Qubes R4.4 (main):** fixed partly. kernel main 7.3.9
- **Public reply:** Only the netdev bot asked an automated question (how the bug was found), which we answered on 12 Dec (msg00887). No maintainer reply.
- **Attacker:** the kernel of a client qube
- **Boundary:** client qube -> the net qube's kernel
- **Precondition:** none shown
- **Evidence tier:** compile tests and source
- **Grade:** `bug:low`. Hardening with no effect shown. The part that mattered was fixed independently as XSA-547.
- **Next step (recommendation only):** Tracker only.

### Item 43: Linux xen-netback: a zerocopy completion can wake the dealloc thread of a queue that was already freed

`ITEM 43: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen-netback: a zerocopy completion can wake the dealloc thread of a queue that was already freed`

- **Reported:** security@xenproject.org only, 17 Dec '[BUG] xen-netback: backend crash on guest disconnect with a delayed zerocopy completion [sec:low]', with a 6.12 follow-up the same day; proofs torvalds__linux__xen-netback-zerocopy-teardown and -6.12
- **Upstream:** none. xenvif_skb_zerocopy_complete() (drivers/net/xen-netback/interface.c:59-68) still does atomic_dec() and then wake_up() on the queue with no RCU section, in mainline 7.4, net/main, linux-next, 6.18.70 and 6.12.123.
- **Qubes R4.3:** not fixed. 6.18.68-1
- **Qubes R4.4 (main):** not fixed. kernel main 7.3.9
- **Public reply:** No public reply. The tracker records no answer.
- **Attacker:** the kernel of a qube whose traffic is forwarded to another qube's vif
- **Boundary:** client qube -> net qube kernel panic (CONFIG_PANIC_ON_OOPS=y)
- **Precondition:** An inter-qube forwarding rule, so completions run in the receiver's RX thread, plus winning a two-statement race.
- **Evidence tier:** live on bare metal, but the crash was seen only with a test-only 300 ms delay holding the gap open. Unmodified code didn't crash. On 6.12 the context appeared only with bridged vifs.
- **Grade:** `sec:low`. A use-after-free write in the net qube, but it needs a non-default forwarding rule and a race that was never won without an injected delay.
- **Next step (recommendation only):** Follow up with the Xen security team, in the same receipt mail as item 11.

### Item 44: Linux xen-netfront: RX responses are read twice, so a backend can hand over fragments that end past their page

`ITEM 44: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen-netfront: RX responses are read twice, so a backend can hand over fragments that end past their page`

- **Reported:** netdev and xen-devel RFC '[RFC PATCH net] xen-netfront: do not read RX responses twice', Cc security@xenproject.org, 12 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00925.html)
- **Upstream:** none. xennet_fill_frags() (drivers/net/xen-netfront.c:1175 in mainline 7.4) still does RING_COPY_RESPONSE(&queue->rx, ++cons, &rx) a second time. The same in net/main, linux-next, 6.18.70 and 6.12.123.
- **Qubes R4.3:** not fixed. 6.18.68-1
- **Qubes R4.4 (main):** not fixed. kernel main 7.3.9
- **Public reply:** no reply on netdev or xen-devel
- **Attacker:** a compromised net qube (the backend)
- **Boundary:** net qube -> the kernel of each qube it serves
- **Precondition:** a compromised sys-net or sys-firewall
- **Evidence tier:** live on bare metal: Qubes OS 4.3.2, throwaway PVH guests. 27 fragments with off+size past PAGE_SIZE were accepted.
- **Grade:** `sec:low`. The client kernel's memory safety depends on the backend, but only out-of-page fragments were shown, not a read or write.
- **Next step (recommendation only):** Follow up with the Xen security team as a patchless report (Cc'd since 12 Dec), or keep it in the tracker.

### Item 45: Linux xen-blkfront: a misbehaving backend can trigger a BUG in the frontend (two paths)

`ITEM 45: sec:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen-blkfront: a misbehaving backend can trigger a BUG in the frontend (two paths)`

- **Reported:** linux-block and xen-devel RFC 0/2 'xen-blkfront: survive a misbehaving backend', 12 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00904.html); proof linux__xen-blk__e2e-2026-12-12
- **Upstream:** none. In mainline 7.4, talk_to_blkback() (drivers/block/xen-blkfront.c:1772) has no guard against setting up the rings of a closed device again, and blkfront_connect() (2322) has no BLKIF_STATE_ERROR case. The same in linux-next, 6.18.70 and 6.12.123.
- **Qubes R4.3:** not fixed. 6.18.68-1
- **Qubes R4.4 (main):** not fixed. kernel main 7.3.9
- **Public reply:** no reply on the lists
- **Attacker:** a qube that provides a block device (for example sys-usb with qvm-block attach)
- **Boundary:** backend qube -> the kernel of the qube using the disk (kernel BUG, panic)
- **Precondition:** The user attaches a block device from that qube. dom0, the default backend, is trusted.
- **Evidence tier:** live on bare metal: Qubes OS 4.3.2, throwaway PVH guests; also reproduced on 6.18.64-1.qubes
- **Grade:** `sec:low`. It crashes the other qube, availability only, and only for disks attached from another qube.
- **Next step (recommendation only):** Tracker only, or a patchless report if the Xen team wants it.

### Item 46: Linux xen-blkback: a ring is marked active before it is set up (WARNING on a bad frontend)

`ITEM 46: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen-blkback: a ring is marked active before it is set up (WARNING on a bad frontend)`

- **Reported:** linux-block and xen-devel RFC 'xen-blkback: mark a ring active only after it was set up', 12 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00907.html)
- **Upstream:** none. xen_blkif_alloc_rings() (drivers/block/xen-blkback/xenbus.c:131-167) still sets ring->active = true at line 163 in mainline 7.4, linux-next, 6.18.70 and 6.12.123.
- **Qubes R4.3:** not fixed. 6.18.68-1
- **Qubes R4.4 (main):** not fixed. kernel main 7.3.9
- **Public reply:** no reply on the lists
- **Attacker:** a qube's frontend
- **Boundary:** qube -> a WARNING in the backend kernel (dom0 by default)
- **Precondition:** panic_on_warn would be needed for a crash, and Qubes doesn't set it
- **Evidence tier:** live on bare metal (same record)
- **Grade:** `bug:low`. A warning in the log unless panic_on_warn is set.
- **Next step (recommendation only):** Tracker only.

### Item 47: Linux xen/privcmd: privcmd VMAs can be moved with mremap()

`ITEM 47: bug:low | upstream none | R4.3 n/a | R4.4 n/a | Linux xen/privcmd: privcmd VMAs can be moved with mremap()`

- **Reported:** LKML and xen-devel RFC 'xen/privcmd: forbid relocating privcmd VMAs with mremap()', Cc security@xenproject.org, 12 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00921.html); advisory 28
- **Upstream:** none. privcmd_vm_ops (drivers/xen/privcmd.c:1642) still has no .mremap handler in mainline 7.4 or linux-next.
- **Qubes R4.3:** n/a. Qubes OS not affected (advisory 28)
- **Qubes R4.4 (main):** n/a
- **Public reply:** The Xen security team answered privately on 13 Dec. No reply on the lists.
- **Attacker:** a local process with access to /dev/xen/privcmd
- **Boundary:** none (same domain)
- **Precondition:** local access to /dev/xen/privcmd
- **Evidence tier:** harness and boot
- **Grade:** `bug:low`. Only a local process in the same domain can use it.
- **Next step (recommendation only):** Tracker only.

### Item 48: Linux xen/privcmd: privcmd_ioctl_mmap_resource() doesn't check that the VMA matches the request

`ITEM 48: bug:low | upstream none | R4.3 n/a | R4.4 n/a | Linux xen/privcmd: privcmd_ioctl_mmap_resource() doesn't check that the VMA matches the request`

- **Reported:** LKML and xen-devel RFC 'xen/privcmd: validate the VMA in privcmd_ioctl_mmap_resource()', 12 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00922.html); advisory 28
- **Upstream:** none. privcmd_ioctl_mmap_resource() (drivers/xen/privcmd.c:786) still checks only vma->vm_ops, in mainline 7.4, linux-next, 6.18.70 and 6.12.123.
- **Qubes R4.3:** n/a. Qubes OS not affected (advisory 28)
- **Qubes R4.4 (main):** n/a
- **Public reply:** no reply on the lists
- **Attacker:** a local process with /dev/xen/privcmd
- **Boundary:** none (same domain)
- **Precondition:** local access
- **Evidence tier:** harness and boot
- **Grade:** `bug:low`. Same-domain only.
- **Next step (recommendation only):** Tracker only.

### Item 49: Linux xen/gntalloc: a failed grant leaks a page and leaves gref_size one too low

`ITEM 49: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen/gntalloc: a failed grant leaks a page and leaves gref_size one too low`

- **Reported:** LKML and xen-devel RFC 'xen/gntalloc: fix page leak and gref_size underflow in add_grefs()', 12 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00902.html); proof linux__xen-gntalloc-x86__e2e-2026-12-12
- **Upstream:** none. add_grefs() (drivers/xen/gntalloc.c:136-137) still queues each gref before its grant succeeds, in mainline 7.4, linux-next, 6.18.70 and 6.12.123.
- **Qubes R4.3:** not fixed. 6.18.68-1
- **Qubes R4.4 (main):** not fixed. kernel main 7.3.9
- **Public reply:** no reply on the lists
- **Attacker:** a local gntalloc user (group qubes)
- **Boundary:** none (same domain)
- **Precondition:** grant failures
- **Evidence tier:** live on bare metal: throwaway guest
- **Grade:** `bug:low`. It denies gntalloc only inside the same domain.
- **Next step (recommendation only):** Tracker only.

### Item 50: Linux x86/xen: the losing caller frees the discontig frames array with the wrong order (latent)

`ITEM 50: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux x86/xen: the losing caller frees the discontig frames array with the wrong order (latent)`

- **Reported:** LKML, <email> and xen-devel RFC 'x86/xen: free the unused discontig frames array with its own order', 12 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00903.html)
- **Upstream:** none. alloc_discontig_frames() (arch/x86/xen/mmu_pv.c:132-168 in mainline 7.4) still frees new_array with old_order (the current global order) when another caller won. The same in 6.18.70 and 6.12.123.
- **Qubes R4.3:** not fixed. 6.18.68-1
- **Qubes R4.4 (main):** not fixed. kernel main 7.3.9
- **Public reply:** no reply on the lists
- **Attacker:** none: no in-tree caller can trigger it
- **Boundary:** none
- **Precondition:** two racing callers with different orders above 9
- **Evidence tier:** live, with a test module driving the race
- **Grade:** `bug:low`. A latent bug that the patch itself calls latent.
- **Next step (recommendation only):** Tracker only.

### Item 51: Linux xen/evtchn: harden IOCTL_EVTCHN_BIND_STATIC and add IOCTL_EVTCHN_STATUS

`ITEM 51: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen/evtchn: harden IOCTL_EVTCHN_BIND_STATIC and add IOCTL_EVTCHN_STATUS`

- **Reported:** xen-devel RFC 0/2 'xen/evtchn: harden BIND_STATIC and add IOCTL_EVTCHN_STATUS', 11 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00838.html); split as marmarek asked on qubes-issues#9717
- **Upstream:** none. bind_evtchn_to_irq_chip() (drivers/xen/events/events_base.c:1231) still increments refcnt with only a WARN_ON(refcnt < 0), and evtchn_ioctl() has no IOCTL_EVTCHN_STATUS, in mainline 7.4, linux-next, 6.18.70 and 6.12.123.
- **Qubes R4.3:** not fixed
- **Qubes R4.4 (main):** not fixed
- **Public reply:** No reply on the list. On qubes-issues#9717 (11 Dec) marmarek asked for the kernel part upstream, split from the hardening, and we told him on 12 Dec that it went out that way.
- **Attacker:** a local process with /dev/xen/evtchn
- **Boundary:** none (same domain)
- **Precondition:** local access
- **Evidence tier:** harness
- **Grade:** `bug:low`. Same-domain hardening, plus the ioctl that qubes-core-vchan-xen#49 needs.
- **Next step (recommendation only):** Tracker only. The vchan PR depends on it.

### Item 52: Linux grant table: deferred_count can drop to -1 and fire a WARN_ON, which panics Whonix qubes

`ITEM 52: bug:mid | upstream none | R4.3 not fixed | R4.4 not fixed | Linux grant table: deferred_count can drop to -1 and fire a WARN_ON, which panics Whonix qubes`

- **Reported:** xen-devel report (patchless) 17 Dec (https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg01346.html); qubes-linux-kernel#1438 [bug:mid] with test PR qubes-core-admin#1048
- **Upstream:** none. gnttab_add_deferred() (drivers/xen/grant-table.c:555-592 in mainline 7.4) still increments deferred_count after the entry is on the list and the timer is armed, so gnttab_handle_deferred() can decrement it first. The same in linux-next.
- **Qubes R4.3:** not fixed. #1438 is open
- **Qubes R4.4 (main):** not fixed. kernel main 7.3.9
- **Public reply:** No reply on xen-devel. On #1438 marmarek asked on 17 Dec for a test and on 18 Dec for it in the repository. The test is qubes-core-admin#1048 (18 Dec), with no review yet.
- **Attacker:** none needed: a timing race in the qube's own kernel when another qube still maps its grants
- **Boundary:** none (warning in the same qube)
- **Precondition:** Whonix sets kernel.warn_limit=1, so the false warning panics the qube. Users reported it on the forum since June 2026 and again with 7.3.9 on 17 Dec.
- **Evidence tier:** live on bare metal: Qubes OS 4.3.2
- **Grade:** `bug:mid`. A user-reported reliability bug (random Whonix shutdowns), with no security impact.
- **Next step (recommendation only):** Wait: marmarek's test request is answered by qubes-core-admin#1048. Watch for his review.

### Item 53: Linux xen-blkback: idle ring threads wake every 100 ms and the halted-ring wait isn't freezable (performance RFC)

`ITEM 53: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Linux xen-blkback: idle ring threads wake every 100 ms and the halted-ring wait isn't freezable (performance RFC)`

- **Reported:** xen-devel RFC 0/2 'xen-blkback: freezable halted ring, no idle wakeups', 11 Dec (perf session; https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00801.html)
- **Upstream:** none. not re-checked in this pass (performance only)
- **Qubes R4.3:** not fixed
- **Qubes R4.4 (main):** not fixed
- **Public reply:** Roger Pau Monne replied (msg00788, msg00800): he can't take patches without a Signed-off-by and isn't comfortable taking them under his name. Others may.
- **Attacker:** none
- **Boundary:** none
- **Precondition:** none
- **Evidence tier:** perf measurements
- **Grade:** `bug:low`. Performance and suspend behaviour only.
- **Next step (recommendation only):** Tracker only.

### Item 54: Other tracker-only Linux Xen driver bugs (advisories 28, 39 and 48: gntdev, evtchn kfree_rcu, pciback, scsiback, xenbus, PV frontends)

`ITEM 54: bug:low | upstream none | R4.3 not fixed | R4.4 not fixed | Other tracker-only Linux Xen driver bugs (advisories 28, 39 and 48: gntdev, evtchn kfree_rcu, pciback, scsiback, xenbus, PV frontends)`

- **Reported:** tracker only; never mailed
- **Upstream:** none. Not re-read in this pass. Andrey Misiurov posted 'xen/gntdev: don't unlink another thread's map on -EFAULT' on xen-devel (msg00938), which Stefano Stabellini answered (msg01502). It may overlap a gntdev item of advisory 28; not checked.
- **Qubes R4.3:** not fixed
- **Qubes R4.4 (main):** not fixed
- **Public reply:** none (never sent)
- **Attacker:** mostly local or same-domain; the pciback items need permissive=True or a compromised stub domain on a multi-segment host
- **Boundary:** none shown at the Qubes bar
- **Precondition:** see the advisories
- **Evidence tier:** sanitizer harnesses
- **Grade:** `bug:low`. Same-domain or non-default preconditions; no boundary crossing shown.
- **Next step (recommendation only):** Tracker only.

### Item 55: Windows xenvbd: raising sector-size on a live disk sends guest memory to the backend (qubes-issues#11420)

`ITEM 55: sec:mid | upstream none | R4.3 not fixed | R4.4 not fixed | Windows xenvbd: raising sector-size on a live disk sends guest memory to the backend (qubes-issues#11420)`

- **Reported:** win-pv-devel report (patchless) 16 Dec (https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00083.html); qubes-issues#11420 [sec:mid]; advisory 67
- **Upstream:** none. xenvbd master df4cd2c (11 Nov) has no commit since the report.
- **Qubes R4.3:** not fixed. Qubes Windows Tools 4.3.0-1 ships the affected driver
- **Qubes R4.4 (main):** not fixed
- **Public reply:** No reply on win-pv-devel. #11420 is labelled (C: windows-tools, P: default, needs diagnosis), with no comment.
- **Attacker:** a compromised qube that provides a block device to a Windows qube (sys-usb with a USB drive, or a qube that exports a disk image)
- **Boundary:** backend qube <- memory of the Windows qube
- **Precondition:** An opt-in Windows qube with Qubes Windows Tools, and a block device attached from a less trusted qube.
- **Evidence tier:** live on bare metal: Qubes OS 4.3.2, Windows 11 qube. The shipped driver sent the buffers of another process to the storage qube.
- **Grade:** `sec:mid`. A read across qubes shown live on real hardware, lowered for the opt-in Windows-plus-attached-disk setup.
- **Next step (recommendation only):** Wait: a few days without a reply on win-pv-devel. Note that Tu Dinh's earlier answer said Windows frontends aren't security supported against a malicious backend.

### Item 56: Windows xenvif: release builds trust GSO headers, lengths and ring response fields from the backend

`ITEM 56: sec:low | upstream posted | R4.3 not fixed | R4.4 not fixed | Windows xenvif: release builds trust GSO headers, lengths and ring response fields from the backend`

- **Reported:** security@xenproject.org 10 Dec (ring response bounds, marked public); win-pv-devel RFC 'xenvif: Validate GSO packet headers and length before segmenting', 12 Dec (https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00077.html)
- **Upstream:** posted. Covered by Tu Dinh's 'General reliability fixes for XenVif' series (v1 msg00000, v2 26 patches msg00046, December), including '02/26 receiver: Bounds check the response offset/status', '03/26 transmitter: Add bounds check for rsp->id' and '08/26 receiver: Validate GSO packets before segmenting them'. Not applied: xenvif master c042e3b (29 Oct) has no commit since.
- **Qubes R4.3:** not fixed
- **Qubes R4.4 (main):** not fixed
- **Public reply:** Tu Dinh, 16 Dec (msg00082): it is being fixed through a separate series, patches without a Signed-off-by can't be accepted or adopted, and bug reports without a patch are welcome.
- **Attacker:** a compromised net qube serving a Windows qube
- **Boundary:** net qube -> the Windows kernel (out-of-bounds read)
- **Precondition:** An opt-in Windows qube. Xen doesn't security-support Windows frontends against a malicious backend.
- **Evidence tier:** source harness
- **Grade:** `sec:low`. Backend to frontend, on an opt-in Windows qube, and a fix is already posted.
- **Next step (recommendation only):** Wait: Tu Dinh's series is posted.

### Item 57: Windows xencrsh: blkif ring completions and VPD inquiry parsing trust the backend

`ITEM 57: sec:low | upstream posted | R4.3 not fixed | R4.4 not fixed | Windows xencrsh: blkif ring completions and VPD inquiry parsing trust the backend`

- **Reported:** win-pv-devel RFC 0/2 'xencrsh: harden blkif ring completions and VPD inquiry parsing', 11 Dec (https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00076.html), v2 1/2 12 Dec (msg00078)
- **Upstream:** posted. Fix 2 was rewritten by Tu Dinh as '[PATCH 1/5] xencrsh: Fix double-free in __ReadPage' (18 Dec, msg00087, Reported-by us). Not applied: xenvbd master df4cd2c (11 Nov). Fix 1 (bounded in-flight table) has no maintainer patch.
- **Qubes R4.3:** not fixed
- **Qubes R4.4 (main):** not fixed
- **Public reply:** Tu Dinh, 11 Dec (msg00075): Windows frontends aren't security supported against a malicious backend, patches without a Signed-off-by can't be accepted, and he can rewrite fix 2 from our description. We accepted on 12 Dec, and he posted it on 18 Dec.
- **Attacker:** a compromised block backend of a Windows qube
- **Boundary:** backend -> the Windows crash-dump driver
- **Precondition:** An opt-in Windows qube, the crash-dump path, and a non-dom0 backend.
- **Evidence tier:** source harness
- **Grade:** `sec:low`. It only matters on the crash-dump path of an opt-in Windows qube, and the fix is posted.
- **Next step (recommendation only):** Wait: the maintainer's patch is posted.

### Item 58: qubes-vmm-xen-windows-pvdrivers pins xenbus and xenvbd versions that predate upstream grant-revocation fixes (qubes-issues#11361)

`ITEM 58: bug:low | upstream n/a | R4.3 fixed (per issue state) | R4.4 fixed (per issue state) | qubes-vmm-xen-windows-pvdrivers pins xenbus and xenvbd versions that predate upstream grant-revocation fixes (qubes-issues#11361)`

- **Reported:** qubes-issues#11361 (closed as completed on 12 Dec); qubes-vmm-xen-windows-pvdrivers#9
- **Upstream:** n/a. upstream xenbus already had the fixes
- **Qubes R4.3:** fixed (per issue state). closed as completed; not re-checked
- **Qubes R4.4 (main):** fixed (per issue state)
- **Public reply:** closed by the maintainers as completed
- **Attacker:** a block or network backend of a Windows qube
- **Boundary:** backend -> Windows qube
- **Precondition:** opt-in Windows qube
- **Evidence tier:** source
- **Grade:** `bug:low`. A packaging lag, closed as completed.
- **Next step (recommendation only):** None.

### Item 59: QEMU hw/usb/xen-usb.c: pvUSB SET_ADDRESS and port 0 out-of-bounds access

`ITEM 59: bug:low | upstream none | R4.3 n/a | R4.4 n/a | QEMU hw/usb/xen-usb.c: pvUSB SET_ADDRESS and port 0 out-of-bounds access`

- **Reported:** security@xenproject.org 10 Dec (marked public); advisory 38
- **Upstream:** none. No xen-usb commit in QEMU since (per the tracker's 18 Dec check; not re-checked).
- **Qubes R4.3:** n/a. Qubes doesn't use the QEMU pvUSB backend (USB goes through usbip over qrexec)
- **Qubes R4.4 (main):** n/a
- **Public reply:** No reply to the private report.
- **Attacker:** a PV USB frontend
- **Boundary:** upstream: guest -> QEMU pvUSB backend
- **Precondition:** the pvUSB backend in use
- **Evidence tier:** source harness
- **Grade:** `bug:low`. Real upstream, but the code isn't used in Qubes.
- **Next step (recommendation only):** Tracker only.

### Item 60: QEMU device-model bugs in the stub domain (advisories 30, 38 and 46: lsi unplug UAF in xen_pt, xhci, rtl8139, IDE, stdvga and more)

`ITEM 60: bug:low | upstream fixed in newer QEMU (most) | R4.3 not fixed | R4.4 not fixed | QEMU device-model bugs in the stub domain (advisories 30, 38 and 46: lsi unplug UAF in xen_pt, xhci, rtl8139, IDE, stdvga and more)`

- **Reported:** tracker only; not sent to QEMU, whose docs/devel/llm-usage.rst requires human-written mail and a real-name sign-off
- **Upstream:** fixed in newer QEMU (most). Most are backports of fixes upstream QEMU already has, missing from QEMU 9.0.2 in the R4.3 stub domain; not re-checked.
- **Qubes R4.3:** not fixed. xen-hvm-stubdom-linux 4.3.4-1 (QEMU 9.0.2)
- **Qubes R4.4 (main):** not fixed
- **Public reply:** none (never sent)
- **Attacker:** the kernel of an HVM qube
- **Boundary:** guest -> its own stub domain, which isn't a crossing
- **Precondition:** HVM qube
- **Evidence tier:** ASan qtest builds
- **Grade:** `bug:low`. Guest to its own stub domain isn't a boundary. They matter only as the first step towards items 1-5.
- **Next step (recommendation only):** Tracker only. Ask Qubes to rebase the stub domain's QEMU when convenient.

### Item 61: Retracted 2 Dec claims: backend-to-qube kernel takeover through netfront/blkfront/usbip (00e) and a QEMU stub-domain exploit chain (00b)

`ITEM 61: not-a-bug | upstream n/a | R4.3 n/a | R4.4 n/a | Retracted 2 Dec claims: backend-to-qube kernel takeover through netfront/blkfront/usbip (00e) and a QEMU stub-domain exploit chain (00b)`

- **Reported:** security@kernel.org and <email>/security@xenproject.org 2 Dec (bundles); retracted advisories 00e and 00b; qubes-issues#11329 and #11326 (self-closed)
- **Upstream:** n/a. The claims were withdrawn on 2 Dec: the tests never ran the unfixed code (00e), and there was no guest-triggered crash in the installed QEMU (00b).
- **Qubes R4.3:** n/a
- **Qubes R4.4 (main):** n/a
- **Public reply:** none recorded
- **Attacker:** n/a
- **Boundary:** n/a
- **Precondition:** n/a
- **Evidence tier:** refuted by the audit's own re-check
- **Grade:** `not-a-bug`. Retracted: the evidence didn't show what was claimed.
- **Next step (recommendation only):** None.

## Not covered

- The Xen per-file wave of 19 December (tracker work/XF44-*, XF43-* and XV-* lanes) is still in progress, and nothing from it has been reported, so it is not in this list.
- Problems in Qubes components that only use Xen interfaces (qubes-gui-daemon and qubes-virtgpu-host grant handling, qubes-core-vchan-xen #48 and #49), Mirage's netif code, rust-vmm's Xen grant mappings and GRUB's Xen loader are outside "Xen-related" here. They have their own tracker pages.
- The 7.3.y stable branch behind kernel-latest wasn't fetched. For the two Linux XSA items, R4.4 status comes from QSB-129's package versions.
- Lines marked "not re-read in this pass" rely on the tracker's earlier checks.

