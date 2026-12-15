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
