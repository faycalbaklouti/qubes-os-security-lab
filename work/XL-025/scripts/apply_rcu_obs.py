#!/usr/bin/env python3
from pathlib import Path

root = Path("/usr/src/xen-4.22.0")

# 1. xen/include/xen/rcupdate.h
p = root / "xen/include/xen/rcupdate.h"
s = p.read_text()
marker = "void rcu_idle_exit(unsigned int cpu);"
add_h = """void rcu_idle_exit(unsigned int cpu);

bool xl025_rcu_cpu_is_idle(unsigned int cpu);
extern atomic_t xl025_delay_mode;
DECLARE_PER_CPU(unsigned int, xl025_in_do_irq_guest);
extern atomic_t xl025_cnt_timer_cb_idle;
extern atomic_t xl025_cnt_timer_lock_idle;
extern atomic_t xl025_cnt_do_irq_guest_idle;
extern atomic_t xl025_cnt_radix_lookup_idle;
extern atomic_t xl025_cnt_radix_delayed_idle;
extern atomic_t xl025_cnt_radix_delayed_active;
extern atomic_t xl025_cnt_radix_rcu_freed;
extern atomic_t xl025_cnt_uaf_poison;
"""
assert marker in s, "rcupdate.h marker not found"
p.write_text(s.replace(marker, add_h, 1))

# 2. xen/common/rcupdate.c
p = root / "xen/common/rcupdate.c"
s = p.read_text()
assert "#include <xen/softirq.h>" in s
s = s.replace("#include <xen/softirq.h>", "#include <xen/softirq.h>\n#include <xen/keyhandler.h>", 1)

end_add = """
atomic_t xl025_delay_mode = ATOMIC_INIT(0);
DEFINE_PER_CPU(unsigned int, xl025_in_do_irq_guest);
atomic_t xl025_cnt_timer_cb_idle = ATOMIC_INIT(0);
atomic_t xl025_cnt_timer_lock_idle = ATOMIC_INIT(0);
atomic_t xl025_cnt_do_irq_guest_idle = ATOMIC_INIT(0);
atomic_t xl025_cnt_radix_lookup_idle = ATOMIC_INIT(0);
atomic_t xl025_cnt_radix_delayed_idle = ATOMIC_INIT(0);
atomic_t xl025_cnt_radix_delayed_active = ATOMIC_INIT(0);
atomic_t xl025_cnt_radix_rcu_freed = ATOMIC_INIT(0);
atomic_t xl025_cnt_uaf_poison = ATOMIC_INIT(0);

bool xl025_rcu_cpu_is_idle(unsigned int cpu)
{
    return cpumask_test_cpu(cpu, &rcu_ctrlblk.idle_cpumask);
}

static void cf_check xl025_dump_stats(unsigned char key)
{
    printk("XL025_RCU_STATS mode=%d timer_cb_idle=%d timer_lock_idle=%d do_irq_guest_idle=%d radix_lookup_idle=%d delayed_idle=%d delayed_active=%d radix_rcu_freed=%d uaf_poison=%d\\n",
           atomic_read(&xl025_delay_mode),
           atomic_read(&xl025_cnt_timer_cb_idle),
           atomic_read(&xl025_cnt_timer_lock_idle),
           atomic_read(&xl025_cnt_do_irq_guest_idle),
           atomic_read(&xl025_cnt_radix_lookup_idle),
           atomic_read(&xl025_cnt_radix_delayed_idle),
           atomic_read(&xl025_cnt_radix_delayed_active),
           atomic_read(&xl025_cnt_radix_rcu_freed),
           atomic_read(&xl025_cnt_uaf_poison));
}

static void cf_check xl025_cycle_mode(unsigned char key)
{
    int next = (atomic_read(&xl025_delay_mode) + 1) % 4;
    atomic_set(&xl025_delay_mode, next);
    atomic_set(&xl025_cnt_radix_delayed_idle, 0);
    atomic_set(&xl025_cnt_radix_delayed_active, 0);
    atomic_set(&xl025_cnt_uaf_poison, 0);
    printk("XL025_RCU_MODE set=%d (counters reset: delayed_idle/active, uaf_poison)\\n", next);
}

static int __init cf_check xl025_key_init(void)
{
    register_keyhandler('Y', xl025_dump_stats, "XL025 dump RCU-idle stats", 0);
    register_keyhandler('Z', xl025_cycle_mode, "XL025 cycle RCU-idle delay mode", 0);
    return 0;
}
__initcall(xl025_key_init);
"""
s = s + end_add
p.write_text(s)

# 3. xen/common/timer.c
p = root / "xen/common/timer.c"
s = p.read_text()
old_tl = "    rcu_read_lock(&timer_cpu_read_lock);"
new_tl = """    if ( unlikely(xl025_rcu_cpu_is_idle(smp_processor_id())) )
    {
        int n = atomic_inc_return(&xl025_cnt_timer_lock_idle);
        if ( n <= 5 )
            printk("XL025_WIN_TIMER_LOCK[%d]: cpu=%u rcu_idle=1 cb=%ps caller=%ps\\n",
                   n, smp_processor_id(), timer->function, __builtin_return_address(0));
    }
    rcu_read_lock(&timer_cpu_read_lock);"""
assert old_tl in s, "timer_lock_unsafe marker not found"
s = s.replace(old_tl, new_tl, 1)

old_et = "    (*fn)(data);"
new_et = """    if ( unlikely(xl025_rcu_cpu_is_idle(smp_processor_id())) )
    {
        int n = atomic_inc_return(&xl025_cnt_timer_cb_idle);
        if ( n <= 5 )
            printk("XL025_WIN_TIMER_CB[%d]: cpu=%u rcu_idle=1 fn=%ps\\n",
                   n, smp_processor_id(), fn);
    }
    (*fn)(data);"""
assert old_et in s, "execute_timer marker not found"
s = s.replace(old_et, new_et, 1)
p.write_text(s)

# 4. xen/arch/x86/irq.c
p = root / "xen/arch/x86/irq.c"
s = p.read_text()
old_ig = """    for ( i = 0; i < action->nr_guests; i++ )
    {
        struct domain *d = action->guest[i];
        struct pirq *pirq = pirq_info(d, domain_irq_to_pirq(d, desc->irq));;"""
new_ig = """    if ( unlikely(xl025_rcu_cpu_is_idle(smp_processor_id())) )
    {
        int n = atomic_inc_return(&xl025_cnt_do_irq_guest_idle);
        if ( n <= 5 )
            printk("XL025_WIN_DO_IRQ_GUEST[%d]: cpu=%u rcu_idle=1 irq=%d vec=%#x dom=%d\\n",
                   n, smp_processor_id(), desc->irq, vector, action->guest[0]->domain_id);
    }

    for ( i = 0; i < action->nr_guests; i++ )
    {
        struct domain *d = action->guest[i];
        struct pirq *pirq;
        this_cpu(xl025_in_do_irq_guest) = 1;
        pirq = pirq_info(d, domain_irq_to_pirq(d, desc->irq));
        this_cpu(xl025_in_do_irq_guest) = 0;"""
assert old_ig in s, "do_IRQ_guest marker not found"
s = s.replace(old_ig, new_ig, 1)
p.write_text(s)

# 5. xen/common/radix-tree.c
p = root / "xen/common/radix-tree.c"
s = p.read_text()
assert "#include <xen/sections.h>" in s
s = s.replace("#include <xen/sections.h>", "#include <xen/sections.h>\n#include <xen/delay.h>\n#include <xen/string.h>", 1)

old_free = """static void cf_check _rcu_node_free(struct rcu_head *head)
{
\tstruct rcu_node *rcu_node =
\t\tcontainer_of(head, struct rcu_node, rcu_head);
\txfree(rcu_node);
}"""
new_free = """static void cf_check _rcu_node_free(struct rcu_head *head)
{
\tstruct rcu_node *rcu_node =
\t\tcontainer_of(head, struct rcu_node, rcu_head);
\tatomic_inc(&xl025_cnt_radix_rcu_freed);
\trcu_node->node.height = 0xdeadbeefU;
\tmemset(rcu_node->node.slots, 0xde, sizeof(rcu_node->node.slots));
\tsmp_wmb();
\txfree(rcu_node);
}"""
assert old_free in s, "_rcu_node_free marker not found"
s = s.replace(old_free, new_free, 1)

old_lu = """\tnode = rcu_dereference(root->rnode);
\tif (node == NULL)
\t\treturn NULL;

\tif (!radix_tree_is_indirect_ptr(node)) {
\t\tif (index > 0)
\t\t\treturn NULL;
\t\treturn is_slot ? (void *)&root->rnode : node;
\t}
\tnode = indirect_to_ptr(node);"""
new_lu = """retry:
\tnode = rcu_dereference(root->rnode);
\tif (node == NULL)
\t\treturn NULL;

\tif (!radix_tree_is_indirect_ptr(node)) {
\t\tif (index > 0)
\t\t\treturn NULL;
\t\treturn is_slot ? (void *)&root->rnode : node;
\t}
\tnode = indirect_to_ptr(node);

\tif (unlikely(this_cpu(xl025_in_do_irq_guest))) {
\t\tbool is_idle = xl025_rcu_cpu_is_idle(smp_processor_id());
\t\tint mode = atomic_read(&xl025_delay_mode);
\t\tunsigned int h_before = ACCESS_ONCE(node->height);
\t\tunsigned int h_after;
\t\tvoid *slot0_after;

\t\tif (is_idle) {
\t\t\tint n = atomic_inc_return(&xl025_cnt_radix_lookup_idle);
\t\t\tif (n <= 5)
\t\t\t\tprintk("XL025_WIN_RADIX_LOOKUP[%d]: cpu=%u rcu_idle=1 index=%lu height=%u node=%p\\n",
\t\t\t\t       n, smp_processor_id(), index, h_before, node);
\t\t}
\t\tif ((mode == 1 || mode == 3) && is_idle && h_before >= 2) {
\t\t\tatomic_inc(&xl025_cnt_radix_delayed_idle);
\t\t\tudelay(5000);
\t\t\tsmp_rmb();
\t\t} else if (mode == 2 && !is_idle && h_before >= 2) {
\t\t\tatomic_inc(&xl025_cnt_radix_delayed_active);
\t\t\tudelay(5000);
\t\t\tsmp_rmb();
\t\t}
\t\th_after = ACCESS_ONCE(node->height);
\t\tslot0_after = ACCESS_ONCE(node->slots[0]);
\t\tif (unlikely(h_after == 0xdeadbeefU ||
\t\t             slot0_after == (void *)0xdedededededededeUL)) {
\t\t\tint u = atomic_inc_return(&xl025_cnt_uaf_poison);
\t\t\tif (u <= 10 || mode == 3)
\t\t\t\tprintk("XL025_RCU_UAF_POISON[%d]: cpu=%u mode=%d rcu_idle=%d index=%lu node=%p h_before=%#x h_after=%#x slot0_after=%p\\n",
\t\t\t\t       u, smp_processor_id(), mode, is_idle, index, node, h_before, h_after, slot0_after);
\t\t\tif (mode != 3)
\t\t\t\tgoto retry;
\t\t}
\t}"""
assert old_lu in s, "radix_tree_lookup_element marker not found"
s = s.replace(old_lu, new_lu, 1)
p.write_text(s)

print("All 5 files instrumented cleanly!")
