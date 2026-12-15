# EXP-U4-03: 2-vCPU Race Between `pt_irq_fired()` and `HPET_Tn_CMP` Write Hits Ring -1 `ASSERT_UNREACHABLE()` in `hpet_timer_fired()` (Debug Hypervisors)

## Summary
In `xen/arch/x86/hvm/hpet.c:213-222` (`xen-hypervisor-4.19.6-7.fc41`, `xen.git` `stable-4.19`, and `xen.git` `staging` HEAD), `hpet_timer_fired()` executes:
```c
write_lock(&h->lock);
if ( __test_and_set_bit(tn, &h->hpet.isr) )
    ASSERT_UNREACHABLE();
write_unlock(&h->lock);
```
Because `vpt.c` (`pt_update_irq` lines 410-424 and `pt_intr_post` lines 457-475) removes the fired one-shot level `periodic_time` and drops `pt_vcpu_lock(v)` **before** calling `cb(v, cb_priv)` (`hpet_timer_fired`) without holding `h->lock`, a second vCPU concurrently writing `HPET_Tn_CMP(tn)` (`hpet_write` -> `hpet_set_timer`) can acquire `write_lock(&h->lock)` while `h->hpet.isr` bit `tn` is still `0`, pass the `!test_bit(tn, &h->hpet.isr)` check (`hpet.c:247`), and re-arm the level timer with `delta = 0`. The first callback then sets `isr` bit `tn` to `1`, and the immediately expiring second timer invokes `hpet_timer_fired()` while `isr` bit `tn` is already `1`, triggering `ASSERT_UNREACHABLE()` in Ring -1 on `CONFIG_DEBUG=y` Xen builds.

## Qubes OS Configuration Scope
Default Qubes HVM qubes (`sys-net`, `sys-usb`, Windows) have 2+ vCPUs and HPET enabled by default, so the code path is reachable from default HVM qubes, **but** Qubes R4.3.2 ships `CONFIG_DEBUG=n` where `ASSERT_UNREACHABLE()` compiles to `do {} while (0)`. Framed as LOW (upstream Xen debug-build host crash fix, same class as tracker `11327-09`).

## Minimal Maintainer-View Fix
Replace the racy `if (__test_and_set_bit(tn, &h->hpet.isr)) ASSERT_UNREACHABLE();` with `__set_bit(tn, &h->hpet.isr);` and document the lockless window between `pt_irq_fired()` and `hpet_timer_fired()`. Full `xen.gz` build verified with `-Werror` on both `xen-4.19.6-qubes` and `xen-staging` (`CONFIG_DEBUG=y`).
