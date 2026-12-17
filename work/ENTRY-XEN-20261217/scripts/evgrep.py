#!/usr/bin/env python3
import os
import re
import sys
import json

root = sys.argv[1]
terms = {
    "vpic": r"vpic\.c|vpic_",
    "vpt": r"vpt\.c|pt_update_irq|create_periodic_time|pt_intr_post|periodic_time",
    "hpet": r"hpet\.c|hpet_write|hpet_read|HPET",
    "pit": r"i8254|handle_pit_io|pit_ioport|speaker_io|\bPIT\b",
    "viridian": r"viridian",
    "synic": r"synic|stimer|SIMP|SIEFP",
    "viridian_time": r"viridian/time\.c|reference_tsc|time_ref_count|REFERENCE_TSC",
    "mtrr": r"mtrr",
    "pat": r"\bPAT\b|guest_pat|pat_cr|1018-x86-Use-Linux",
    "msr": r"msr\.c|guest_rdmsr|guest_wrmsr|hvm_msr_(read|write)_intercept",
    "cpuid": r"cpuid\.c|guest_cpuid|cpuid_hypervisor_leaves|cpuid_viridian",
    "xsetbv": r"xsetbv|handle_xsetbv|xstate\.c",
    "task_switch": r"task_switch",
    "debugcons": r"hvm_print_line|0xe9|DEBUGCONS",
    "hvm_emulate": r"hvm/emulate\.c|hvmemul_",
    "intercept": r"intercept\.c|hvm_process_io_intercept|hvm_io_intercept|portio",
    "hvm_io": r"hvm/io\.c|handle_mmio|handle_pio|hvm_io_assist",
    "stdvga": r"stdvga",
    "set_info_hvm": r"arch_set_info_hvm_guest|hvm/domain\.c|VCPUOP_initialise|check_segment",
    "vcpu_op": r"do_vcpu_op|VCPUOP_",
    "sched_op": r"do_sched_op|SCHEDOP_|domain_watchdog|do_poll",
    "set_timer_op": r"set_timer_op",
    "xen_version": r"xen_version|XENVER_|kernel\.c",
    "multicall": r"multicall",
    "vm_assist": r"vm_assist",
    "mmuext_op": r"mmuext",
    "console_io": r"console_io|is_console",
    "mem_access": r"mem_access|XENMEM_access_op|p2m_set_mem_access",
    "pod": r"p2m-pod|populate_on_demand|\bPoD\b",
    "hvm_cr": r"hvm_set_cr[034]|hvm_mov_to_cr|hvm_set_efer",
    "npf": r"hvm_hap_nested_page_fault|nested_page_fault",
    "hcall_page": r"wrmsr_hypervisor_regs|hypercall_page|init_hypercall_page|guest_wrmsr_xen",
    "vmce": r"vmce",
    "vpmu": r"vpmu|xenpmu",
    "time": r"arch/x86/time\.c|pvclock|update_vcpu_system_time|tsc_mode",
    "ud": r"hvm_ud_intercept|hvm_fep",
    "monitor": r"vm_event|monitor\.c|hvm_monitor",
    "physdev": r"physdev",
    "upcall": r"set_evtchn_upcall_vector|hvm_set_callback_via|callback_via",
    "hvm_save": r"hvm/save\.c|hvm_load|hvm_save",
    "hvmparam": r"HVM_PARAM|hvm_set_param|hvmop_set_param",
    "nested": r"nestedhvm|vvmx|nestedsvm",
    "altp2m": r"altp2m",
    "vlapic": r"vlapic",
    "vioapic": r"vioapic",
    "vmsi": r"vmsi|msixtbl",
    "rtc": r"hvm/rtc\.c|rtc_ioport|cmos_index",
    "pmtimer": r"pmtimer|pmt_",
    "hvm_irq": r"hvm/irq\.c|hvm_set_callback|hvm_inject_msi",
    "hvmop": r"do_hvm_op|HVMOP_",
    "dm_op": r"dm_op|XEN_DMOP",
    "ioreq": r"ioreq",
    "evtchn": r"event_channel\.c|event_fifo|event_2l|evtchn_",
    "memory_op": r"memory\.c|XENMEM_",
    "grant": r"grant_table|GNTTABOP",
    "p2m": r"p2m-ept|p2m-pt|p2m\.c",
    "xenstore_keys": r"memory/meminfo|meminfo|hotplug-status|device-model/|control/shutdown|xenstore key",
}
hits = {k: {} for k in terms}
for dp, dn, fn in os.walk(root):
    for f in fn:
        p = os.path.join(dp, f)
        try:
            t = open(p, encoding="utf-8", errors="replace").read()
        except Exception:
            continue
        rel = os.path.relpath(p, root)
        for k, rx in terms.items():
            n = len(re.findall(rx, t, re.I))
            if n:
                hits[k][rel] = n
out = {k: sorted(v.items(), key=lambda x: -x[1]) for k, v in hits.items()}
json.dump(out, open(sys.argv[2], "w"), indent=1)
for k, v in out.items():
    print(f"{k}: " + ", ".join(f"{a}({b})" for a, b in v[:8]))
