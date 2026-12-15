# Xen 4.20 to 4.22: the r_pw access setting lets page walks write to read-only mappings [bug:low]

Since Xen 4.20, one memory-access setting lets the CPU's page walker write to pages that are mapped read-only. The setting is called `r_pw`, and it turns on Intel's EPT paging-write bit for a page. That bit lets the CPU write the accessed and dirty flags of a guest page table even where the EPT entry is read-only. Xen sets the bit from the access setting alone and doesn't look at why the page is read-only. So a page that a guest maps from another domain through a read-only grant becomes writable to the CPU's page walker once someone applies `r_pw` to it. Read-only passthrough MMIO is in the same position.

The gap doesn't affect Qubes OS. Only two interfaces set `r_pw`: the memory-access hypercall, which needs a VM introspection monitor ring, and the altp2m calls. In altp2m "mixed" mode the guest may apply it to its own pages, and in "external" mode its device model may. Qubes enables neither introspection nor altp2m for any qube, and neither a qube nor its stub domain can turn them on. Xen's SUPPORT.md lists altp2m as a Tech Preview and VM introspection as "not security supported".

I read the source only. Xen applies the access setting after the type permissions and never checks the type. I ran nothing: Xen on our R4.4 test system doesn't list EPT paging-write among its VMX features, and our other test systems run Xen 4.19, which predates the feature.

A fix would grant paging-write only where the p2m type itself allows writes, so that an access setting can only remove permissions.

The note stays in the tracker. Our rules keep Xen bugs without a Qubes security impact out of upstream reports. The Xen project also asks for a reproducer with each report, and we have no system that could run one.

<details><summary>Where in the code (Xen 4.22.0, unchanged in staging e1b61f9f54)</summary>

- `xen/arch/x86/mm/p2m-ept.c`, `ept_p2m_type_to_flags()`: type permissions from line 83, then `entry->pw = 0` at 152 and `pw` set for `p2m_access_r_pw` at 159-160.
- `xen/arch/x86/mm/mem_access.c`, `set_mem_access()` from line 275: the host p2m path keeps the entry's type and applies the access; `p2m_set_mem_access()` treats altp2m view 0 as the host p2m (315).
- `xen/arch/x86/hvm/hvm.c`, `do_altp2m_op()` from line 4557, and `xen/include/xsm/dummy.h`, `xsm_hvm_altp2mhvm_op()` from line 562: mixed mode allows the guest itself, external mode its device model.
- Introduced by `ff10aa9d8f` ("x86: Add Support for Paging-Write Feature", first in RELEASE-4.20.0).

</details>

Models used: source review and text by Claude Opus 5.5, not yet checked by a second model.

Written with AI assistance.
