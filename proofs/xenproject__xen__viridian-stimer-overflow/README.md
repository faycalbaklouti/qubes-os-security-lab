# Xen Viridian: a guest's synthetic timer can panic a debug hypervisor or lock up a host CPU

An unprivileged HVM guest with the Viridian synthetic timers enabled can break the host through one MSR write. On a `CONFIG_DEBUG=y` build, a far timer count panics Xen at once. On a release build, another count overflows the TSC conversion, and the host CPU locks up in a timer-interrupt storm: `watchdog: BUG: soft lockup - CPU#1 stuck for 26s!`, and that pCPU did not recover within the 35 s test window. Both ran live on nested Xen `staging` and completed with the patch.

The guest needs `viridian = [ "base", "time_ref_count", "synic", "stimer", "stimer_direct" ]`. Default Qubes OS 4.3 `<viridian/>` does not enable `HVMPV_stimer`.

The patch went to xen-devel as an RFC on 12 Dec 2026, with Cc to `security@xenproject.org` ([the mail](https://lore.kernel.org/all/179710976338.3732406.5946460840315570186@proton.me/)). By 18 Dec 2026 nobody had replied on xen-devel, and `staging` had no viridian commit since ([upstream status](../../advisories/UPSTREAM-STATUS.md)).

## Results

| Test | Stock | Patched |
|---|---|---|
| 1. periodic timer, far count, debug | host panic | survived |
| 2. periodic timer, overflow count, release | host pCPU livelock | 50 ms wait in 50.35 ms |
| 3. one-shot timer, far count, both | premature or overflow | 0 premature IRQs |
| 4. non-lazy periodic timer, count 1, both | interval can be 0 | clamped to 1 or more |
| 5. normal 5 ms periodic timer, both | 5/5 delivered | 5/5 delivered |
| 6. XTF `hvm64` `selftest`, both | N/A | SUCCESS |

Stock is `staging` at `fd1959f`. Debug means `CONFIG_DEBUG=y`, release `CONFIG_DEBUG=n`, and both means `CONFIG_DEBUG=n` & `=y`.

1. Periodic STIMER with `count=0x8000000000000000ULL`. Stock: host panic. Patched: survived cleanly (`Test result: SUCCESS`).
2. Periodic STIMER with `count=0x00a3d70a3d70a3d8ULL` (`stime2tsc` overflow). Stock: host pCPU livelock, guest hung (`rc=124`). Patched: completed 50 ms wait in 50.35 ms (`Test result: SUCCESS`).
3. One-shot STIMER with `count=0x8000000000000000ULL`. Stock: the signed wrap fires prematurely or overflows `stime2tsc()`. Patched: 0 premature IRQs, survived cleanly.
4. Non-lazy periodic STIMER with `count=1`. Stock: `count / missed` can yield 0 on `missed` in `{2, 3}`. Patched: clamped to `>= 1`, survived cleanly.
5. Normal 5 ms periodic STIMER delivery. Stock: 5/5 interrupts before the crash. Patched: 5/5 before and after the edge cases.
6. XTF `hvm64` `selftest` regression. Stock: N/A (host crashed / locked up). Patched: `Test result: SUCCESS`.

Stock Xen reported `Assertion 'expiration - now > 0' failed at arch/x86/hvm/viridian/time.c:215` for the panic and `watchdog: BUG: soft lockup - CPU#1 stuck for 26s!` for the livelock. The verbatim traces are in `stock-overflow-dom0.log` and `stock-overflow-serial.log` (the panic), `stock-debugn-livelock-dom0.log` and `stock-debugn-livelock-serial.log` (the lockup), and the `patched-*` logs. [`traces.md`](traces.md) has them in folded blocks.

## The bug and the patch

In `xen/arch/x86/hvm/viridian/time.c`, `start_stimer()` adds the guest-controlled 64-bit `vs->count` directly to signed `int64_t now` and multiplies `(expiration - now) * 100ULL` before calling `set_timer(&vs->timer, timeout + NOW())`. That gives two live failure modes:

1. On `CONFIG_DEBUG=y`, writing `HV_X64_MSR_STIMER0_COUNT = 0x8000000000000000ULL` wraps the signed `expiration - now` negative and panics Xen immediately at `Assertion 'expiration - now > 0' failed at arch/x86/hvm/viridian/time.c:215`.
2. On release builds (`CONFIG_DEBUG=n`), writing `HV_X64_MSR_STIMER0_COUNT = 0x00a3d70a3d70a3d8ULL` produces a positive `timeout` (`~0x4000000000000020` ns) that overflows `delta <<= scale->shift` inside `stime2tsc()` (`scale->shift = +2` on a 2.70 GHz CPU). `MSR_IA32_TSC_DEADLINE` is programmed in the past, which triggers a continuous host APIC timer hard-IRQ storm (`watchdog: BUG: soft lockup - CPU#1 stuck for 26s!`).

Non-lazy periodic rescheduling also divides `vs->count / missed` without clamping to 1, which yields `0` when `vs->count < missed <= 3`.

The patch caps the per-timer delta to `DAYS(365) / 100`: 1 year in 100 ns ticks, `< 2^55` ns, so `* 100ULL` and `stime2tsc()` cannot overflow. It computes missed periodic expirations with unsigned subtraction, and clamps the catch-up interval to at least 1 tick.

The same `stime2tsc()` overflow is reachable without Viridian, from ordinary guest timers; [its own record](../xenproject__xen__stime2tsc-overflow/README.md) covers that path.

## Environment and versions

- Upstream tree: `xen.git` `staging` at `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`).
- Compiler: `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`.
- Test harness: nested KVM QEMU (`-machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 4096`) on a 2.70 GHz x86_64 CPU.
- Xen command line: `dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot`.
- KSM was on in the host KVM (KSM=1) and off in the nested dom0 (KSM=0). No result here depends on timing or memory.

## What was not covered

Not tested on bare-metal Xen or with Windows guests.

## Files

- `fix.patch`: the patch against Xen `staging` `fd1959f8f6f5`.
- `stimer_overflow_test.c`, `stimer_livelock_test.c`: the HVM64 XTF test sources.
- `stock-overflow-dom0.log`, `stock-overflow-serial.log`: the verbatim `CONFIG_DEBUG=y` host panic trace.
- `stock-debugn-livelock-dom0.log`, `stock-debugn-livelock-serial.log`: the verbatim `CONFIG_DEBUG=n` host pCPU soft-lockup trace.
- `patched-debugy-dom0.log`, `patched-debugy-serial.log`, `patched-debugn-dom0.log`, `patched-debugn-serial.log`: the verbatim patched survival and regression traces.
- `traces.md`: collapsed verbatim traces for review.

Models used: finding, patch and tests by models the run records don't name, page text rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.
