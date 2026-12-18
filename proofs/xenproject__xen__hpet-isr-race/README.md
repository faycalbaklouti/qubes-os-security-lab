# Xen vHPET: a level-triggered HPET timer race crashes a debug hypervisor

An HVM guest can crash a debug build of Xen by rewriting the comparator of a level-triggered HPET timer on one vCPU while the timer fires on another. On a `CONFIG_DEBUG=y` build, the second timer callback then finds the ISR bit already set and hits `ASSERT_UNREACHABLE()`. On stock `staging` the host panicked within seconds in 3 of 3 runs. With the patch the race ran 250,000 iterations without a crash, and a normal level-triggered HPET interrupt still worked afterwards.

On release Xen (`CONFIG_DEBUG=n`), `ASSERT_UNREACHABLE()` compiles out. From the code, the race then only affects the guest's own virtual IO-APIC `gsi_assert_count` for its HPET GSIs, with no host crash or cross-domain impact. The release build was not run.

The patch went to xen-devel as an RFC on 13 Dec 2026, without Cc to `security@xenproject.org`, because `CONFIG_DEBUG` builds aren't security supported ([the mail](https://lists.xenproject.org/archives/html/xen-devel/2026-12/msg00936.html)). The archive shows no reply on 18 Dec 2026.

## Results

All runs used `CONFIG_DEBUG=y` builds of stock `staging` (`fd1959f`) and of the patched tree.

| Check | Stock | Patched |
|---|---|---|
| level IRQ on GSI 20, before the race | delivered | delivered |
| 3-vCPU race, 250,000 iterations | host panic, 3/3 runs | 0 crashes |
| the same IRQ after the race | N/A (host panicked) | delivered |
| XTF `hvm64` `selftest` | N/A (host panicked) | SUCCESS |

- Before the race, a normal HPET level-triggered IRQ on GSI 20 gives `hpet_irqs=1 HPET_STATUS=0x0 RTE20=0x8061` on both builds.
- The race has vCPU writes to HPET `Tn_CMP` against `hpet_timer_fired()`, for 250,000 BSP iterations. Stock panics within seconds: `Assertion 'unreachable' failed at arch/x86/hvm/hpet.c:222` (3/3 runs). The patched build completed 250,000 BSP iters (`ap1_writes=117024, ap2_writes=96003, ap_clears=10666`) with 0 crashes.
- After the race, the same IRQ on the raced GSI 20 still gives `hpet_irqs=1 HPET_STATUS=0x0 RTE20=0x8061` on the patched build (`Test result: SUCCESS`).
- The patched build passes the XTF `hvm64` `selftest` (`Test result: SUCCESS`).

[`traces.md`](traces.md) folds the verbatim panic and patched-run traces listed under Files.

## The race

In `xen/arch/x86/hvm/vpt.c`, `pt_update_irq()` calls `hvm_ioapic_assert(v->domain, irq, level)` for `PTSRC_ioapic` timers. When the pin is masked, it then acquires `pt_vcpu_lock(v)`, calls `pt_irq_fired()`, releases `pt_vcpu_lock(v)`, and invokes `cb(v, cb_priv)` (`hpet_timer_fired()`). Two races occur when another vCPU reprograms `HPET_Tn_CMP` at the same time:

1. After `pt_vcpu_unlock(v)` and before `hpet_timer_fired()` acquires `write_lock(&h->lock)`, a second vCPU writing `HPET_Tn_CMP` observes `h->hpet.isr[tn] == 0` and re-arms the level timer. When the second callback runs, `__test_and_set_bit(tn, &h->hpet.isr)` returns 1 and hits `ASSERT_UNREACHABLE()` on `CONFIG_DEBUG=y` builds. On `CONFIG_DEBUG=n` it leaves `gsi_assert_count[irq]` incremented by 1.
2. Between `hvm_ioapic_assert()` and re-acquiring `pt_vcpu_lock(v)` in `pt_update_irq()`, another vCPU can destroy or re-arm the timer (`pt->generation != generation`). Then `cb` is skipped without calling `hvm_ioapic_deassert()`, which leaks `gsi_assert_count[irq]` for that guest.

With the patch, `hpet_timer_fired()` calls `hvm_ioapic_deassert(v->domain, timer_int_route(h, tn))` when `isr[tn]` is already set, in place of `ASSERT_UNREACHABLE()`, and `pt_update_irq()` calls `hvm_ioapic_deassert(v->domain, irq)` when the level timer was removed or replaced before `pt_irq_fired()` could run.

## Environment

- Upstream tree: `xen.git` `staging` at `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`).
- Compiler: `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`.
- Test harness: nested KVM QEMU (`-machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 4096`) and a 3-vCPU HVM32 XTF guest (`vcpus = 3`, `hpet = 1`).
- Xen command line: `dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot`.
- KSM was on in the host KVM (KSM=1) and off in the nested dom0 (KSM=0). No result here depends on timing or memory.

## What was not covered

Neither bare-metal Xen nor the release build (`CONFIG_DEBUG=n`) was tested.

## Files

- `fix.patch`: the patch against Xen `staging` `fd1959f8f6f5`.
- `hpet_race_test.c`: the 3-vCPU HVM32 XTF race and level-IRQ regression test.
- `stock-debugy-dom0.log`, `stock-debugy-serial.log`: the verbatim `CONFIG_DEBUG=y` `ASSERT_UNREACHABLE()` panic trace.
- `patched-debugy-dom0.log`, `patched-debugy-serial.log`: the verbatim patched survival, post-race level IRQ and `selftest` traces.
- `traces.md`: collapsed verbatim traces for review.

Models used: finding, patch and tests by models the run records don't name, page text rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.
