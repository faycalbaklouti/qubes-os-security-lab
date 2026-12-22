p = "/usr/src/xen-4.22.0/xen/arch/x86/hvm/vmx/vmx.c"
s = open(p).read()

old_hdr = "bool asmlinkage vmx_vmenter_helper(const struct cpu_user_regs *regs)"
new_hdr = (
    "static atomic_t s4_skip_invept_cnt = ATOMIC_INIT(0);\n"
    "static atomic_t s4_exec_invept_cnt = ATOMIC_INIT(0);\n"
    "bool asmlinkage vmx_vmenter_helper(const struct cpu_user_regs *regs)"
)
assert old_hdr in s, "old_hdr not found"
s = s.replace(old_hdr, new_hdr, 1)

old_vpid = (
    "    if ( !cpu_has_vmx_vpid )\n"
    "        goto out;"
)
new_vpid = (
    "    if ( !cpu_has_vmx_vpid )\n"
    "    {\n"
    "        if ( paging_mode_hap(currd) &&\n"
    "             cpumask_test_cpu(smp_processor_id(), p2m_get_hostp2m(currd)->ept.invalidate) )\n"
    "        {\n"
    "            int c = atomic_inc_return(&s4_skip_invept_cnt);\n"
    "            if ( c <= 5 || c == 100 || c == 1000 )\n"
    '                printk("S4_DIAG: d%u vpid=0 skipped INVEPT on cpu%u (skip_cnt=%d exec_cnt=%d ept_inv_mask=%*pb)\\n",\n'
    "                       currd->domain_id, smp_processor_id(), c,\n"
    "                       atomic_read(&s4_exec_invept_cnt),\n"
    "                       CPUMASK_PR(p2m_get_hostp2m(currd)->ept.invalidate));\n"
    "        }\n"
    "        goto out;\n"
    "    }"
)
assert old_vpid in s, "old_vpid not found"
s = s.replace(old_vpid, new_vpid, 1)

old_inv = (
    "        if ( inv )\n"
    "            __invept(inv == 1 ? INVEPT_SINGLE_CONTEXT : INVEPT_ALL_CONTEXT,\n"
    "                     inv == 1 ? single->eptp          : 0);"
)
new_inv = (
    "        if ( inv )\n"
    "        {\n"
    "            int c = atomic_inc_return(&s4_exec_invept_cnt);\n"
    "            if ( c <= 5 || c == 100 || c == 1000 )\n"
    '                printk("S4_DIAG: d%u vpid=1 executed INVEPT inv=%u on cpu%u (exec_cnt=%d skip_cnt=%d)\\n",\n'
    "                       currd->domain_id, inv, smp_processor_id(), c,\n"
    "                       atomic_read(&s4_skip_invept_cnt));\n"
    "            __invept(inv == 1 ? INVEPT_SINGLE_CONTEXT : INVEPT_ALL_CONTEXT,\n"
    "                     inv == 1 ? single->eptp          : 0);\n"
    "        }"
)
assert old_inv in s, "old_inv not found"
s = s.replace(old_inv, new_inv, 1)

open(p, "w").write(s)
print("S4 read-only diagnostic counters applied cleanly.")
