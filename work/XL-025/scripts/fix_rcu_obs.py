#!/usr/bin/env python3
from pathlib import Path

root = Path("/usr/src/xen-4.22.0")

# Restore rcupdate.h (remove xl025 lines we added)
p = root / "xen/include/xen/rcupdate.h"
s = p.read_text()
idx = s.find("\nbool xl025_rcu_cpu_is_idle")
if idx != -1:
    end = s.find("\n", s.find("xl025_cnt_uaf_poison;"))
    s = s[:idx] + s[end+1:]
    p.write_text(s)

# Create dedicated header so only the 4 instrumented .c files compile
obs_h = """#ifndef __XEN_XL025_OBS_H
#define __XEN_XL025_OBS_H
#include <xen/types.h>
#include <xen/percpu.h>
#include <asm/atomic.h>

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
#endif
"""
(root / "xen/include/xen/xl025_obs.h").write_text(obs_h)

for rel in ("xen/common/rcupdate.c", "xen/common/timer.c", "xen/arch/x86/irq.c", "xen/common/radix-tree.c"):
    f = root / rel
    txt = f.read_text()
    if "#include <xen/xl025_obs.h>" not in txt:
        txt = txt.replace("#include <xen/", "#include <xen/xl025_obs.h>\n#include <xen/", 1)
        f.write_text(txt)

print("Switched to xen/xl025_obs.h cleanly!")
