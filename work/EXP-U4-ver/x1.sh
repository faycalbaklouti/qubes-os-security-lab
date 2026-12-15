cd /srv/qubes-lab/runs/completion-20261212/EXP-U4-ver/src/xen-staging
grep -n "max_order\|populate_on_demand\|XENMEMF_populate_on_demand\|xsm_memory_adjust_reservation\|hypercall_preempt_check" xen/common/memory.c | head -50
echo ----
awk '/^static unsigned int max_order/,/^}/' xen/common/memory.c
echo ----
sed -n '/^guest_physmap_mark_populate_on_demand/,/^}/p' xen/arch/x86/mm/p2m-pod.c
echo ----
sed -n '/^mark_populate_on_demand/,/^}/p' xen/arch/x86/mm/p2m-pod.c | head -80
echo ---- XSM
grep -n "memory_adjust_reservation" -A12 xen/include/xsm/dummy.h | head -20