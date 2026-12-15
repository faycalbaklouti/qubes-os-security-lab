#!/usr/bin/env python3
import shutil
from pathlib import Path

BASE = Path("/srv/qubes-lab/runs/completion-20261212/EXP-U4-xen-e2e")
LOGS = BASE / "logs/03-hpet"
PROOF = BASE / "proof"

def tail_from(path: Path, marker: str, max_lines: int = 90) -> str:
    txt = path.read_text(errors="replace")
    idx = txt.rfind(marker)
    if idx != -1:
        sub = txt[idx:]
        return "\n".join(sub.splitlines()[:max_lines])
    return "\n".join(txt.splitlines()[-max_lines:])

p3 = PROOF / "xenproject__xen__hpet-isr-race"
if p3.exists():
    shutil.rmtree(p3)
p3.mkdir(parents=True)

shutil.copy2(LOGS / "stock2-dom0.log", p3 / "stock-debugy-dom0.log")
shutil.copy2(LOGS / "stock2-serial.log", p3 / "stock-debugy-serial.log")
shutil.copy2(LOGS / "v2-patched-dom0.log", p3 / "patched-debugy-dom0.log")
shutil.copy2(LOGS / "v2-patched-serial.log", p3 / "patched-debugy-serial.log")
shutil.copy2(BASE / "patches/03-xen-staging-hpet-isr-race.patch", p3 / "fix.patch")
shutil.copy2(BASE / "xtf/tests/expu4-hpet-race/main.c", p3 / "hpet_race_test.c")

(p3 / "README.md").write_text("""# Nested Xen E2E Proof: x86/hpet & vpt Level-Triggered ISR Race

## Summary
In `xen/arch/x86/hvm/vpt.c`, `pt_update_irq()` calls `hvm_ioapic_assert(v->domain, irq, level)` for `PTSRC_ioapic` timers and, when the pin is masked, acquires `pt_vcpu_lock(v)`, calls `pt_irq_fired()`, releases `pt_vcpu_lock(v)`, and then invokes `cb(v, cb_priv)` (`hpet_timer_fired()`). Two races occur when another vCPU concurrently reprograms `HPET_Tn_CMP`:

1. After `pt_vcpu_unlock(v)` and before `hpet_timer_fired()` acquires `write_lock(&h->lock)`, a second vCPU writing `HPET_Tn_CMP` observes `h->hpet.isr[tn] == 0` and re-arms the level timer. When the second callback runs, `__test_and_set_bit(tn, &h->hpet.isr)` returns 1 and hits `ASSERT_UNREACHABLE()` on `CONFIG_DEBUG=y` builds (and leaves `gsi_assert_count[irq]` incremented by 1 on `CONFIG_DEBUG=n`).
2. Between `hvm_ioapic_assert()` and re-acquiring `pt_vcpu_lock(v)` in `pt_update_irq()`, if another vCPU destroys or re-arms the timer (`pt->generation != generation`), `cb` is skipped without calling `hvm_ioapic_deassert()`, leaking `gsi_assert_count[irq]` for that guest.

The patch balances both paths: `hpet_timer_fired()` calls `hvm_ioapic_deassert(v->domain, timer_int_route(h, tn))` when `isr[tn]` is already set (replacing `ASSERT_UNREACHABLE()`), and `pt_update_irq()` calls `hvm_ioapic_deassert(v->domain, irq)` when the level timer was removed or replaced before `pt_irq_fired()` could run.

## Environment & Versions
- Upstream tree: `xen.git` `staging` at `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`)
- Compiler: `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`
- Test harness: nested KVM QEMU (`-machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 4096`), 3-vCPU HVM32 XTF guest (`vcpus = 3`, `hpet = 1`), Xen cmdline `dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot`
- KSM state: host KVM KSM=1, nested dom0 KSM=0
- Untested scope: not tested on bare-metal Xen hardware. On `CONFIG_DEBUG=n` builds, `ASSERT_UNREACHABLE()` compiles to a no-op so host stability is unaffected (only the guest's own virtual HPET GSI assertion count can leak).

## Before / After Results

| Test Case | Build | Stock (`fd1959f`) | Patched |
|---|---|---|---|
| Pre-race normal HPET level-triggered IRQ (GSI 20) | `CONFIG_DEBUG=y` | `hpet_irqs=1 HPET_STATUS=0x0 RTE20=0x8061` | `hpet_irqs=1 HPET_STATUS=0x0 RTE20=0x8061` |
| 3-vCPU HPET `Tn_CMP` vs `hpet_timer_fired()` race (250,000 BSP iters) | `CONFIG_DEBUG=y` | Host panic in seconds: `Assertion 'unreachable' failed at arch/x86/hvm/hpet.c:222` (3/3 runs) | Completed 250,000 BSP iters (`ap1_writes=117024, ap2_writes=96003, ap_clears=10666`), 0 crashes |
| Post-race normal HPET level-triggered IRQ on same raced GSI 20 | `CONFIG_DEBUG=y` | N/A (host panicked) | `hpet_irqs=1 HPET_STATUS=0x0 RTE20=0x8061` (`Test result: SUCCESS`) |
| XTF `hvm64` `selftest` regression | `CONFIG_DEBUG=y` | N/A (host panicked) | `Test result: SUCCESS` |

## Security Impact Assessment
On release Xen (`CONFIG_DEBUG=n`), `ASSERT_UNREACHABLE()` compiles out and the race only affects the guest's own virtual IO-APIC `gsi_assert_count` for its HPET GSIs (no host crash or cross-domain impact). This is submitted to `xen-devel` only, without Cc to `security@xenproject.org`.

## Artifacts
- `fix.patch` — patch against Xen `staging` `fd1959f8f6f5`
- `hpet_race_test.c` — 3-vCPU HVM32 XTF race and level-IRQ regression test
- `stock-debugy-dom0.log`, `stock-debugy-serial.log` — verbatim `CONFIG_DEBUG=y` `ASSERT_UNREACHABLE()` panic trace
- `patched-debugy-dom0.log`, `patched-debugy-serial.log` — verbatim patched survival, post-race level IRQ, and `selftest` traces
- `traces.md` — collapsed verbatim traces for review
""")

(p3 / "traces.md").write_text(f"""<details><summary>Before: stock Xen staging fd1959f (CONFIG_DEBUG=y) — host ASSERT_UNREACHABLE() panic</summary>

```text
{tail_from(p3 / "stock-debugy-serial.log", "(d1) --- Xen Test Framework ---", 90)}
```

</details>

<details><summary>After: patched Xen staging fd1959f (CONFIG_DEBUG=y) — 250k race iters + post-race level IRQ + selftest pass</summary>

```text
{(p3 / "patched-debugy-dom0.log").read_text().strip()}
```

</details>
""")

print("PREPARED_PROOF_3_OK")
