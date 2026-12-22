p1 = "/usr/src/xen-4.22.0/xen/common/sched/core.c"
s1 = open(p1).read()
old1 = (
    '        printk("CPU[%02d] current=%pv, curr=%pv, prev=%pv\\n", i,\n'
    '               get_cpu_current(i), sr->curr ? sr->curr->vcpu_list : NULL,\n'
    '               sr->prev ? sr->prev->vcpu_list : NULL);'
)
new1 = (
    '        printk("CPU[%02d] current=%pv, curr=%pv, prev=%pv, urgent=%d\\n", i,\n'
    '               get_cpu_current(i), sr->curr ? sr->curr->vcpu_list : NULL,\n'
    '               sr->prev ? sr->prev->vcpu_list : NULL,\n'
    '               atomic_read(&per_cpu(sched_urgent_count, i)));'
)
assert old1 in s1, "old1 not found"
open(p1, "w").write(s1.replace(old1, new1, 1))

p2 = "/usr/src/xen-4.22.0/xen/common/sched/credit2.c"
s2 = open(p2).read()
old2 = "        trqd->pick_bias = sched_unit_master(unit);"
new2 = (
    "        trqd->pick_bias = sched_unit_master(unit);\n"
    "        if ( unit->vcpu_list && unit->vcpu_list->is_urgent )\n"
    '            printk("N7_DIAG: credit2 migrate() moved urgent %pv cpu%d->cpu%d '
    '(urgent_old=%d urgent_new=%d)\\n",\n'
    "                   unit->vcpu_list, cpu, sched_unit_master(unit),\n"
    "                   atomic_read(&per_cpu(sched_urgent_count, cpu)),\n"
    "                   atomic_read(&per_cpu(sched_urgent_count, sched_unit_master(unit))));"
)
assert old2 in s2, "old2 not found"
open(p2, "w").write(s2.replace(old2, new2, 1))
print("N7 diagnostic printks applied cleanly.")
