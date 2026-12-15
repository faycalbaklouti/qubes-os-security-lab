# Evidence for the ioreq report (XEN-KITS-ioreq)

## Release build of staging e1b61f9f54f7, unmodified (logs/w1/ioreq_stockn-dom0.log, aws4 host)
1:host_boot_id=f5499e3c-8777-430a-b19c-e05bdad32330 host_ksm=1 xen_build=stock-debugn xen_gz_sha256=a0c6759e9ef34a5d
11:set_target(stub=2, target=1) -> rc=0
16:PASS 1: normal acquire_resource ioreq_server lifecycle (id=1)
17:EXP-U19-01: gfn=0xfeff0 buf_gfn=0xfeff1 acq_rc=-1 pages_before=32752 pages_after=32751 delta=-1 mem_type_before=0(rc=0) mem_type_after=0(rc=0)
18:INVARIANT_VIOLATION: target tot_pages dropped 32752 -> 32751 (destroy rc=0, final=32751) while GFN 0xfeff0 remains mem_type=0(rc=0, HVMMEM_ram_rw=0)
19:EXP-U19-01 bug reproduced: guest RAM page freed on rejected acquire_resource while GFN remains p2m_ram_rw
20:Test result: FAILURE
40:Test result: SUCCESS
41:[selftest exit=0]


## Build where the error path undoes only what the failing call allocated (logs/w2/ioreq_fixn-dom0.log)
1:host_boot_id=b09c74d7-8e85-44e6-8f77-eae7f8c6831a host_ksm=1 xen_build=ioreq-debugn xen_gz_sha256=c661270281f59613
16:PASS 1: normal acquire_resource ioreq_server lifecycle (id=1)
18:PASS 2: EXP-U19-01 GFN-mapped ioreq page preserved (pages=32752 -> 32752 -> 32752, mem_type=0)
20:Test result: SUCCESS
40:Test result: SUCCESS


## Source at staging 3ddf525d3708
xen/common/ioreq.c:467-480 ioreq_server_alloc_pages(): `if ( rc ) ioreq_server_free_mfn(s, false);` after either allocation.
xen/common/ioreq.c:261-277 ioreq_server_alloc_mfn(): `if ( !gfn_eq(iorp->gfn, INVALID_GFN) ) return -EPERM;` at lines 273-274 when the page was mapped from a guest frame.
xen/common/ioreq.c:309-324 ioreq_server_free_mfn(): `put_page_alloc_ref(page); put_page_and_type(page);` (lines 322-323) with no check of iorp->gfn.
xen/common/ioreq.c:745-790 ioreq_server_get_info() maps the legacy page via arch_ioreq_server_map_pages(); 792-830 ioreq_server_get_frame() calls ioreq_server_alloc_pages() at line 812.
xen/arch/arm/ioreq.c:146-149 arch_ioreq_server_map_pages() returns -EOPNOTSUPP (no legacy GFN mapping on Arm).
Introducing commit: 6e387461ed (2017, first in RELEASE-4.11.0). stable-4.19 to 4.22 have the same rollback.
Published 13 Dec: tracker commit c40f8c4, proofs/xenproject__xen__ioreq-alloc-pages-free-gfn (stock-debugn-dom0.log, expu19v-ioreq-check-main.c).
XSA-276 (2018, "resource accounting issues in x86 IOREQ server handling"): "A compromised DM stubdomain may cause Xen to crash ... Privilege escalation as well as information leaks cannot be ruled out."
Xen AGENTS.md section 5.1 step 1 (staging 3ddf525d3708) lists "the privileges of a device-model or stub domain over its target domain" as an ordinary bug.
Our msg00877 (11 Dec, x86/ioreq: prevent mapping freed page into guest P2M) is the hvm_add_ioreq_gfn() path; commit fefe9682f9 (10 Dec, ioreq: avoid insufficiently set up servers) is in staging and doesn't change ioreq_server_alloc_pages().

## Added for round 3 (checked 15 Dec 2026 at staging 217b999d4264 and xenbits stable heads)

Source comparison on 15 December (function bodies hashed and compared with staging 217b999d4264; heads stable-4.17
8c9ebf3f31, stable-4.18 f1e71090c5, stable-4.19 43da705865, stable-4.20 539665a2a2, stable-4.21 2e40b1f2c8,
stable-4.22 1d52afd7ca; stable-4.17 SUPPORT.md: "Security-Support-Until: 2027-12-12"; stable-4.18: 2028-11-16):
ioreq_server_alloc_pages() and ioreq_server_free_mfn(): identical on stable-4.17 to stable-4.22.
The same table is in the proof README, section "Same code on the stable branches".
First publication in the tracker (README section "When each bug was first published"): 13 December 2026, commit c40f8c49fbfd.

History: the rollback came with 6e387461ed6d ("x86/hvm/ioreq: add a new mappable resource type...", Xen 4.11).
f6b6ae78679b ("x86/hvm/ioreq: fix page referencing", 2018) says "This is part of XSA-276"; it changed the allocation
to get_page_and_type() and added the `test_and_clear_bit(_PGC_allocated, ...)` and put in the free helper, so the
free helper drops the allocation reference.
Test flow (tests/expu19v-ioreq-check/main.c lines 150-205):
- unmodified Xen: when the page count drops after the rejected XENMEM_acquire_resource, the test destroys the server
  without enabling it (source comment: "avoids NULL deref panic") and reports INVARIANT_VIOLATION
  (logs/w1/ioreq_stockn-dom0.log line 18). Enabling the server there was not tried. From the code,
  hvm_remove_ioreq_gfn() (xen/arch/x86/hvm/ioreq.c:174-185), called when a server is enabled, would use the cleared
  page and va pointers.
- modified build (rollback only when the buffered page allocation fails): the test enables, disables and destroys
  the server after the rejected call and checks the page count: "PASS 2: ... (pages=32752 -> 32752 -> 32752,
  mem_type=0)" (logs/w2/ioreq_fixn-dom0.log line 18).
SUPPORT.md wording (Linux device model stubdomains): "Any issue in the stubdomain affecting only the guest it is
servicing or itself will not be regarded a security issue".

## Added for round 4 (checked 15 Dec 2026)

Commit identifiers checked in xen.git (git log -1 on 15 Dec 2026):
- 00a70f44a68c762a "[HVM] Update VPIC device model for new interrupt delivery code. ..." (2006-11-26)
- fd1291a826e17108 "X86: Prefer TSC-deadline timer in Xen" (2010-10-29)
- 6e387461ed6d8952 "x86/hvm/ioreq: add a new mappable resource type..." (2018-04-03)
- f6b6ae78679b363f "x86/hvm/ioreq: fix page referencing" (2018-11-20, "This is part of XSA-276")
- fefe9682f9c3b72b "ioreq: avoid insufficiently set up servers" (2026-12-10)
- 60e544a8c58fdc72 "x86: introduce GADDR based secondary time area registration alternative" (2023-10-05)
- c2e285ea0e6dea9c "x86: update GADDR based secondary time area" (2023-10-05)
- e4dccc73a36f06f2 "libxl: Do not trust frontend for disk eject event" (2016-06-02, XSA-175)
- c69871a2fb26de79 "libxl: Do not trust backend for disk eject vdev" (2016-06-02, XSA-178)
- 62b4d4769ca3 "libxl: Fix NULL pointer due to XSA-178 fix wrong XS nodename" (2016-06-08)
- 43a858403e9d0ce8 "libxl: use libxl__device_kind to get device XS entry" (2018-01-25)
Hypercall tables (xen/include/hypercall-defs.c:234 and 264 at 217b999d4264): vcpu_op is in the tables of pv32
(compat), pv64 (do), hvm32 (compat) and hvm64 (do) guests. PVH guests are HVM domains and use the HVM tables.

Added for round 4, 15 Dec 21:30 UTC: staging moved to 63ff34b475b8 (19:24 UTC, XSA-552). ioreq.c is the same there as at e1b61f9f54f7; memory.c differs from e1b61f9f54f7 only by XSA-537 above prepare_ring_for_helper(), whose body is identical. The cited lines memory.c:2118-2122 and ioreq.c:273-274, 322-323, 471-477 and 812 hold at 63ff34b475b8 (checked with git show).
