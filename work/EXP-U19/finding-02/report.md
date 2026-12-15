# EXP-U19-02: Xen `stime2tsc()` 64-bit shift overflow reachable from default PV/PVH/HVM guests via `VCPUOP_set_singleshot_timer` and `MSR_IA32_TSC_DEADLINE`

## Summary
When the host CPU uses TSC-deadline APIC timer mode (`tdt_enabled`, standard on modern Intel/AMD x86_64 hardware), `reprogram_timer(timeout)` (`xen/arch/x86/apic.c:1220-1223`) programs `wrmsrl(MSR_IA32_TSC_DEADLINE, timeout ? stime2tsc(timeout) : 0)`. Inside `stime2tsc()` (`xen/arch/x86/time.c:1179-1199` on `staging`; `1153-1167` on `4.19.6`), `scale_delta(stime_delta, &sys_to_tsc)` shifts `delta <<= sys_to_tsc.shift` whenever `sys_to_tsc.shift > 0` (`+2` on 2-4 GHz CPUs, `+3` on 4-8 GHz CPUs).

Earlier lane `EXP-U4-02` patched `xen/arch/x86/hvm/viridian/time.c` (`start_stimer()`), which is disabled in default Qubes OS (`<viridian/>` omits `HVMPV_stimer`). Auditing the remaining guest timer entry points showed that `stime2tsc()` itself is directly reachable from **every default PV, PVH, and HVM guest** through two unguarded paths:
1. `VCPUOP_set_singleshot_timer` (`xen/common/domain.c:2262-2287`): passes guest-chosen `set.timeout_abs_ns` (`>= NOW()`) directly to `set_timer(&v->singleshot_timer, set.timeout_abs_ns)` with no upper clamp.
2. `MSR_IA32_TSC_DEADLINE` (`xen/arch/x86/hvm/hvm.c:3693-3695` -> `vlapic_tdt_msr_set()` in `vlapic.c:1226-1239`): converts `value - guest_tsc` via `gtsc_to_gtime()` (up to `~0ULL / 3.5 ~ 0x4924924924924924` ns, exceeding `1ULL << 62`) and passes `NOW() + delta` to `create_periodic_time()` -> `set_timer()` with no upper clamp.

When `stime_delta >= (1ULL << (64 - sys_to_tsc.shift))` (for example `0x4000000000000020` ns on a 2.7-3.5 GHz CPU where `shift == 2`), `delta <<= 2` discards the top bits, `stime2tsc()` returns a TSC value at or near `t->stamp.local_tsc` (in the past), and the host APIC timer fires continuously in a hard-IRQ storm because `timer->expires` remains ~146 years in the future in Xen's timer heap (`timer_softirq_action()` keeps reprogramming the same overflowing deadline).

## Threat Model & Affected Configuration
- Attacker: Any unprivileged PV, PVH, or HVM qube kernel (all default Qubes OS R4.3.2 AppVMs, `sys-net`, `sys-firewall`, `sys-usb`, `sys-whonix`).
- Configuration: Default Qubes OS R4.3.2 (`xen-hypervisor-4.19.6-7.fc41`, `# CONFIG_DEBUG is not set`, host CPU >= 2 GHz with TSC-deadline APIC) and upstream `xen.git` `staging` (`fd1959f8f6f5`).
- Classification: Host pCPU denial of service (XSA-eligible under upstream Xen's security policy; non-QSB DoS-only under Qubes OS threat model per `EXP-RULES.md`).

## Fix Design Trade-offs & Chosen Patch
- Option A (chosen): Saturate `stime2tsc()` to `~0ULL` whenever `sys_to_tsc.shift > 0` would overflow `(uint64_t)stime_delta << sys_to_tsc.shift` or `t->stamp.local_tsc + delta` would wrap `uint64_t`. Fixing `stime2tsc()` at the single sink protects `VCPUOP_set_singleshot_timer`, `vlapic_tdt_msr_set()`, `viridian`, and any future `set_timer()` caller in one 10-line change, matching the overflow guard already present in `reprogram_timer()`'s non-TDT `APIC_TMICT` branch (`apic.c:1230-1233`).
- Option B (rejected): Clamp timeouts separately in `do_vcpu_op()`, `vlapic_tdt_msr_set()`, and `create_periodic_time()`. Leaves `stime2tsc()` fragile if another caller passes a large `s_time_t`.

## Verification & Evidence Tier
- Binary disassembly (`poc/objdump-stime2tsc-stock-debugn.txt` vs `poc/objdump-stime2tsc-patched-debugn.txt`), `-Werror` build on `staging` (`debug=n`/`y`) and Qubes `4.19.6`, ASAN/UBSAN math verification (`poc/unit_asan_ubsan.log`), and live nested-Xen HVM64 regression & far-future saturation QA (`poc/patched-debugn-dom0.log`, `poc/patched-debugy-dom0.log`: `VCPUOP_set_singleshot_timer far-future checks: rc1=0 rc2=0 stop=0`, `TSC-deadline short regression: tdt_irqs=1`, `Test result: SUCCESS`).
- Untested scope: no pCPU livelock trigger was executed against unpatched Xen in this lane (the `stime2tsc()` livelock mechanism itself was already live-demonstrated on stock `staging` by `EXP-U4-xen-e2e` via Viridian `stimer`).
