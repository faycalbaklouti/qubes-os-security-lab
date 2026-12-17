import re, subprocess, sys
S = "/srv/lanes/EXP-U68/src/"
FUNCS = {
 "xen/common/memory.c": ["guest_remove_page", "decrease_reservation", "memory_exchange", "xenmem_add_to_physmap", "xenmem_add_to_physmap_batch", "populate_physmap"],
 "xen/arch/x86/mm/p2m.c": ["xenmem_add_to_physmap_one", "p2m_add_page", "p2m_remove_entry", "p2m_set_entry", "set_typed_p2m_entry", "p2m_change_type_one", "change_type_range", "p2m_add_foreign"],
 "xen/arch/x86/mm/p2m-ept.c": ["ept_set_entry", "ept_get_entry", "ept_next_level", "ept_split_super_page", "resolve_misconfig"],
 "xen/arch/x86/mm/p2m-pt.c": ["p2m_pt_set_entry", "p2m_pt_get_entry", "p2m_find_entry", "p2m_next_level", "do_recalc"],
 "xen/drivers/passthrough/iommu.c": ["iommu_map", "iommu_unmap", "iommu_legacy_map", "iommu_legacy_unmap", "iommu_iotlb_flush", "iommu_iotlb_flush_all"],
 "xen/drivers/passthrough/vtd/iommu.c": ["intel_iommu_map_page", "intel_iommu_unmap_page", "addr_to_dma_page_maddr", "iommu_flush_iotlb_pages"],
 "xen/drivers/passthrough/amd/iommu_map.c": ["amd_iommu_map_page", "amd_iommu_unmap_page", "iommu_pde_from_dfn", "amd_iommu_flush_iotlb_pages"],
 "xen/arch/x86/hvm/grant_table.c": ["replace_grant_p2m_mapping", "create_grant_p2m_mapping"],
}
def body(tree, path, fn):
    try:
        src = open(S + tree + "/" + path).read().split("\n")
    except FileNotFoundError:
        return None
    for i, l in enumerate(src):
        if re.match(r"^(static |int |long |void |mfn_t |uint64_t |unsigned |bool |cf_check |__must_check )*.*\b" + fn + r"\(", l) and not l.rstrip().endswith(";"):
            j = i
            while j < len(src) and src[j] != "}":
                j += 1
            return "\n".join(src[i:j + 1])
    return None
a, b = sys.argv[1], sys.argv[2]
for path, fns in FUNCS.items():
    for fn in fns:
        x, y = body(a, path, fn), body(b, path, fn)
        if x is None or y is None:
            print(f"{path}:{fn}: missing in {'a' if x is None else 'b'}")
            continue
        if x == y:
            print(f"{path}:{fn}: same")
        else:
            d = subprocess.run(["diff", "-u", "/dev/fd/3", "/dev/fd/4"], pass_fds=(), capture_output=True, text=True) if False else None
            open("/tmp/exp-u68-a", "w").write(x); open("/tmp/exp-u68-b", "w").write(y)
            out = subprocess.run(["diff", "-u", "/tmp/exp-u68-a", "/tmp/exp-u68-b"], capture_output=True, text=True).stdout
            n = sum(1 for l in out.splitlines() if l[:1] in "+-" and not l.startswith(("+++", "---")))
            print(f"{path}:{fn}: DIFFERS ({n} changed lines)")
            if "-v" in sys.argv:
                print(out)
