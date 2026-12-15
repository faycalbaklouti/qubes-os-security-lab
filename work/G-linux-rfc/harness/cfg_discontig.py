HARNESS = "/srv/qubes-lab/runs/completion-20261212/G-linux-rfc/harness/t_discontig.c"
INCS = {"real_funcs.inc": [("arch/x86/xen/mmu_pv.c", "/* Protected by xen_reservation_lock. */", "/*\n * Note about cr3")]}
REFS = [("base", "c7e6e95444f8"), ("patched", "g-x86xen")]
TESTS = ["grow", "race"]
