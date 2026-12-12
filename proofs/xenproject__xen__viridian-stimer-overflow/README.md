# Nested Xen E2E Proof: x86/viridian `start_stimer()` Overflow and APIC Timer Livelock

## Summary
In `xen/arch/x86/hvm/viridian/time.c`, `start_stimer()` adds the guest-controlled 64-bit `vs->count` directly to signed `int64_t now` and multiplies `(expiration - now) * 100ULL` before calling `set_timer(&vs->timer, timeout + NOW())`.

Two live failure modes were observed from an unprivileged HVM guest with `viridian = [ "base", "time_ref_count", "synic", "stimer", "stimer_direct" ]`:
1. On `CONFIG_DEBUG=y`, writing `HV_X64_MSR_STIMER0_COUNT = 0x8000000000000000ULL` wraps signed `expiration - now` negative and panics Xen immediately at `Assertion 'expiration - now > 0' failed at arch/x86/hvm/viridian/time.c:215`.
2. On release builds (`CONFIG_DEBUG=n`), writing `HV_X64_MSR_STIMER0_COUNT = 0x00a3d70a3d70a3d8ULL` produces a positive `timeout` (`~0x4000000000000020` ns) that overflows `delta <<= scale->shift` inside `stime2tsc()` (`scale->shift = +2` on a 2.70 GHz CPU). `MSR_IA32_TSC_DEADLINE` is programmed in the past, triggering a continuous host APIC timer hard-IRQ storm (`watchdog: BUG: soft lockup - CPU#1 stuck for 26s!`) and permanently hanging that host pCPU.

Additionally, non-lazy periodic rescheduling divides `vs->count / missed` without clamping to 1, which yields `0` when `vs->count < missed <= 3`.

The patch caps the per-timer delta to `DAYS(365) / 100` (1 year in 100 ns ticks, `< 2^55` ns so `* 100ULL` and `stime2tsc()` cannot overflow), computes missed periodic expirations using unsigned subtraction, and clamps the catch-up interval to at least 1 tick.

## Environment & Versions
- Upstream tree: `xen.git` `staging` at `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`)
- Compiler: `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`
- Test harness: nested KVM QEMU (`-machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 4096`), 2.70 GHz x86_64 CPU, Xen cmdline `dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot`
- KSM state: host KVM KSM=1, nested dom0 KSM=0
- Untested scope: not tested on bare-metal Xen hardware or with Windows guest OSes. Default Qubes OS 4.3 `<viridian/>` does not enable `HVMPV_stimer`.

## Before / After Results

| Test Case | Build | Stock (`fd1959f`) | Patched |
|---|---|---|---|
| Periodic STIMER `count=0x8000000000000000ULL` | `CONFIG_DEBUG=y` | Host panic: `Assertion 'expiration - now > 0' failed at arch/x86/hvm/viridian/time.c:215` | Survived cleanly (`Test result: SUCCESS`) |
| Periodic STIMER `count=0x00a3d70a3d70a3d8ULL` (`stime2tsc` overflow) | `CONFIG_DEBUG=n` | Host pCPU livelock: `watchdog: BUG: soft lockup - CPU#1 stuck for 26s!`, guest hung (`rc=124`) | Completed 50 ms wait in 50.35 ms (`Test result: SUCCESS`) |
| One-shot STIMER `count=0x8000000000000000ULL` | `CONFIG_DEBUG=n` & `=y` | Signed wrap fires prematurely / overflows `stime2tsc()` | 0 premature IRQs, survived cleanly |
| Non-lazy periodic STIMER `count=1` | `CONFIG_DEBUG=n` & `=y` | `count / missed` can yield 0 on `missed` in `{2, 3}` | Clamped to `>= 1`, survived cleanly |
| Normal 5 ms periodic STIMER delivery (pre & post) | `CONFIG_DEBUG=n` & `=y` | 5/5 interrupts delivered (pre-crash) | 5/5 interrupts delivered before and after edge cases |
| XTF `hvm64` `selftest` regression | `CONFIG_DEBUG=n` & `=y` | N/A (host crashed / locked up) | `Test result: SUCCESS` |

## Artifacts
- `fix.patch` — patch against Xen `staging` `fd1959f8f6f5`
- `stimer_overflow_test.c`, `stimer_livelock_test.c` — HVM64 XTF test sources
- `stock-overflow-dom0.log`, `stock-overflow-serial.log` — verbatim `CONFIG_DEBUG=y` host panic trace
- `stock-debugn-livelock-dom0.log`, `stock-debugn-livelock-serial.log` — verbatim `CONFIG_DEBUG=n` host pCPU soft-lockup trace
- `patched-debugy-dom0.log`, `patched-debugy-serial.log`, `patched-debugn-dom0.log`, `patched-debugn-serial.log` — verbatim patched survival and regression traces
- `traces.md` — collapsed verbatim traces for review
