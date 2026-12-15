# Xen p2m: L1 table freed without per-entry accounting. On hold.

Status: on hold. No patch kit.

When a 2M mapping replaces a level-1 p2m table, `ept_free_entry()` and
`p2m_free_entry()` free the table without telling `p2m_entry_modify()` about
its entries. That is true in staging.

What it affects is narrower than our old patch said. The foreign-mapping
reference leak cannot happen: `p2m_add_page()`, `set_typed_p2m_entry()` and
the populate-on-demand path all refuse ranges that contain foreign, grant or
direct-MMIO entries (`xen/arch/x86/mm/p2m.c:688`, `:1085`,
`p2m-pod.c:1329-1339`). What remains is the counter of `p2m_ioreq_server`
pages, which can stay too high. The visible results are that log-dirty mode
(live migration) is refused for that one domain and that one device-model
operation scans more pages, with preemption.

Such pages only exist if a device model asked for them
(`XEN_DMOP_map_mem_type_to_ioreq_server`, used by XenGT, not by the QEMU that
Xen or Qubes ship). The effect stays inside the one guest. Under Xen's rules
this is an ordinary bug that needs device-model privilege.

Evidence tier: source reading only. Nothing was run, and the published diff
does not apply to Xen 4.20 or later.

Missing before anything is sent: a run on real code that shows the counter
drifting, and a patch written for current staging. The populate-on-demand half
of the old patch is already upstream (`ca76983599`, Xen 4.20 and later).
