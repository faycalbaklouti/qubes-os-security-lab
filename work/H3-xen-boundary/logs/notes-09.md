# 11327-09 notes (staging fd1959f8f6f5)

Two separate claims in one patch.

## (b) -EPERM reaches ASSERT_UNREACHABLE(): real by reading, debug builds only

- `check_get_page_from_gfn()` returns -EPERM for `p2m_mmio_direct`:
  xen/common/memory.c:2100-2108 (added by 753cb68e65, XSA-378, 2021-08-25, Xen 4.16).
- `get_paged_frame()`: xen/common/grant_table.c:505-520. The switch has case 0,
  -EAGAIN, then `default: ASSERT_UNREACHABLE();` falling through to
  `case -EINVAL: return GNTST_bad_page;`.
- Reach: GNTTABOP_copy with source or dest given as a GFN of DOMID_SELF:
  grant_table.c:3043 -> get_paged_frame(). Also map_grant_ref of a grant whose
  frame is such a GFN (:1127) and the v2 paths (:2819-2840).
- p2m_mmio_direct GFN that every Intel HVM guest has: the APIC access page at
  GFN 0xfee00, set in domain_creation_finished(), xen/arch/x86/hvm/vmx/vmx.c:605-620
  (when "virtualize APIC accesses" is in use). Also BARs of passed-through devices.
- p2m_get_page_from_gfn(), xen/arch/x86/mm/p2m.c:381-411: for mmio_direct,
  get_page_from_mfn_and_type() (:346-378) returns NULL and the type stays
  p2m_mmio_direct, so check_get_page_from_gfn() returns -EPERM.
- Release build: GNTST_bad_page, harmless. Debug build: ASSERT fires, host panic.
- AGENTS.md 5.1 step 1: "A guest-reachable ASSERT() that only fires in a debug
  build falls here" -> ordinary bug, handled in public. Verdict PUBLIC_BUG.

## (a) writable grant access to p2m_ram_ro / p2m_ioreq_server: effect stays in the guest

- get_paged_frame() with readonly=false accepts p2m_ram_ro and p2m_ioreq_server
  (both in P2M_RAM_TYPES, xen/arch/x86/include/asm/p2m.h:81-88); only foreign
  is rejected (grant_table.c:522).
- So a guest can GNTTABOP_copy into its own ROM-typed page, where __hvm_copy()
  would discard the write. The page is the guest's own; the write changes
  only the guest's own memory. 5.1 step 3: "An effect that stays inside the
  domain that caused it ... is a bug, not a security issue".
- p2m_ioreq_server write interception is only used by XenGT-style mediated
  passthrough; bypassing it harms the device model's view of its own target.
  No impact on Xen or another domain shown.
- Not included in the kit: behaviour change with unclear benefit, needs a
  maintainer's design opinion. Mentioned below `---` only.
