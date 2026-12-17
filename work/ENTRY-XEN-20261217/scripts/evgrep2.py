#!/usr/bin/env python3
import os
import re
import sys
import json

roots = sys.argv[1:-1]
outp = sys.argv[-1]
skip = re.compile(r"/(ENTRY-XEN-20261217|repos|src|wt-[^/]+|xen-upstream\.git|builds?|lab|nested|xtf|raw-aws2|raw-u29)(/|$)")
terms = {
    "vpic": r"vpic\.c|vpic_ioport|vpic_intack|vpic_intercept",
    "vpt": r"vpt\.c|pt_update_irq|pt_irq_masked|create_periodic_time",
    "hpet": r"hvm/hpet\.c|hpet_write|hpet_read|hpet_set_timer",
    "pit": r"emul-i8254|pit_ioport|handle_pit_io|pit_load_count",
    "hvm_domain": r"hvm/domain\.c|arch_set_info_hvm_guest",
    "task_switch": r"hvm_task_switch|task_switch_load_seg",
    "cpuid": r"guest_cpuid|cpuid_hypervisor_leaves|arch/x86/cpuid\.c",
    "msr": r"guest_rdmsr|guest_wrmsr|arch/x86/msr\.c",
    "mtrr": r"hvm/mtrr\.c|mtrr_def_type_msr_set|mtrr_var_range_msr_set|memory_type_changed",
    "xstate": r"handle_xsetbv|valid_xcr0",
    "intercept": r"hvm/intercept\.c|hvm_process_io_intercept|relocate_portio_handler|hvm_next_io_handler",
    "hvm_io": r"g2m_portio|hvm/io\.c",
    "emulate": r"hvm/emulate\.c|hvmemul_do_io|hvmemul_map_linear_addr|hvmemul_rep_movs|hvmemul_linear_to_phys",
    "viridian": r"viridian_hypercall|guest_wrmsr_viridian|hvcall_flush|hvcall_ipi|cpuid_viridian_leaves",
    "sched": r"do_sched_op|do_poll|domain_watchdog|SCHEDOP_watchdog",
    "xenver": r"do_xen_version|xenver_varbuf|XENVER_commandline2",
    "debugport": r"hvm_print_line|XEN_HVM_DEBUGCONS|port 0xe9|0xe9",
    "npf": r"hvm_hap_nested_page_fault",
    "stdvga": r"stdvga",
    "hcallpage": r"guest_wrmsr_xen|hypercall page MSR|init_hypercall_page",
    "hvm_cr": r"hvm_set_cr0|hvm_set_cr4|hvm_set_efer|hvm_efer_valid",
}
res = {k: {} for k in terms}
for root in roots:
    for dp, dn, fn in os.walk(root):
        if skip.search(dp):
            dn[:] = []
            continue
        for f in fn:
            if not f.endswith((".md", ".json", ".txt", ".log", ".patch")):
                continue
            p = os.path.join(dp, f)
            try:
                if os.path.getsize(p) > 3_000_000:
                    continue
                t = open(p, encoding="utf-8", errors="replace").read()
            except Exception:
                continue
            for k, rx in terms.items():
                n = len(re.findall(rx, t))
                if n:
                    res[k][p] = n
json.dump({k: sorted(v.items(), key=lambda x: -x[1]) for k, v in res.items()}, open(outp, "w"), indent=1)
for k, v in res.items():
    top = sorted(v.items(), key=lambda x: -x[1])[:12]
    print(f"== {k}: {len(v)} files")
    for p, n in top:
        print(f"   {n:4d} {p}")
