#!/usr/bin/env python3
import shutil
from pathlib import Path

BASE = Path("/srv/qubes-lab/runs/completion-20261212/EXP-U4-xen-e2e")
LOGS = BASE / "logs"
PROOF = BASE / "proof"

def tail_from(path: Path, marker: str, max_lines: int = 120) -> str:
    txt = path.read_text(errors="replace")
    idx = txt.rfind(marker)
    if idx != -1:
        sub = txt[idx:]
        lines = sub.splitlines()
        return "\n".join(lines[:max_lines])
    return "\n".join(txt.splitlines()[-max_lines:])

# ============================================================================
# 1. xenproject__xen__pod-order-and-chunk
# ============================================================================
p1 = PROOF / "xenproject__xen__pod-order-and-chunk"
if p1.exists():
    shutil.rmtree(p1)
p1.mkdir(parents=True)

for fn in [
    "stock-debugy-dom0.log", "stock-debugy-serial.log",
    "patched-debugy-dom0.log", "patched-debugy-serial.log",
    "stock-debugn-dom0.log", "stock-debugn-serial.log",
    "patched-debugn-dom0.log", "patched-debugn-serial.log",
]:
    shutil.copy2(LOGS / "04-pod" / fn, p1 / fn)

shutil.copy2(BASE / "patches/04-xen-staging-pod-order-and-chunk.patch", p1 / "fix.patch")
shutil.copy2(BASE / "pod_dom0_test.c", p1 / "pod_dom0_test.c")
shutil.copy2(BASE / "xtf/tests/expu4-pod-stubdom/main.c", p1 / "pod_stubdom_test.c")

(p1 / "README.md").write_text("""# Nested Xen E2E Proof: x86/PoD `populate_physmap` Order Limit and Chunk Coalescing

## Summary
On upstream Xen `staging` (`fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4`), `populate_physmap()` allows any caller with `XSM_TARGET` permission (including a non-control HVM stubdomain) to pass `extent_order` up to `MAX_ORDER` (`18` on x86_64, 1 GiB) when `XENMEMF_populate_on_demand` is set, bypassing `max_order(curr_d)` (`9`, 2 MiB). In addition, `guest_physmap_mark_populate_on_demand()` computes `chunk_order` once from `ffsl(gfn | left) - 1`, so an unaligned `order=18` GFN runs 262,144 single-page `mark_populate_on_demand()` calls without preemption, and an aligned `order=18` call over a pre-shattered 4 KiB range scans 262,144 entries continuously under `gfn_lock(p2m)`.

The patch restricts the `MAX_ORDER` bypass in `xen/common/memory.c` to `is_control_domain(curr_d)`, rejects `order > PAGE_ORDER_1G` in `guest_physmap_mark_populate_on_demand()`, and recalculates `chunk_order` per iteration so unaligned 1 GiB ranges coalesce into at most 19 chunks.

## Environment & Versions
- Upstream tree: `xen.git` `staging` at `fd1959f8f6f5c9a7cb056eaae65884d9fa4824e4` (`Xen 4.23-unstable`)
- Compiler: `gcc (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0`
- Test harness: nested KVM QEMU (`-machine q35,accel=kvm -cpu host,+vmx -smp 4 -m 4096`), 2.70 GHz x86_64 CPU, Xen cmdline `dom0_mem=1536M,max:1536M dom0_max_vcpus=4 console=com1 com1=115200,8n1 loglvl=info guest_loglvl=all iommu=1,verbose noreboot`
- KSM state: host KVM KSM=1, nested dom0 KSM=0 (absolute timings reflect nested KVM overhead; before/after latency ratios were measured in the same environment on both `CONFIG_DEBUG=n` and `CONFIG_DEBUG=y`)
- Untested scope: not tested on bare-metal Xen hardware or non-x86 architectures.

## Before / After Results

| Test Case | Build | Stock (`fd1959f`) | Patched |
|---|---|---|---|
| Dom0 `order=18`, odd `gfn=0x100001` (1st pass) | `CONFIG_DEBUG=n` | `rc=1`, `51.003 ms` (262,144 4K calls) | `rc=1`, `0.076 ms` (19 coalesced calls, 671x faster) |
| Dom0 `order=18`, aligned `gfn=0x100000` (after 1st pass) | `CONFIG_DEBUG=n` | `rc=1`, `7.570 ms` (262,144 pre-shattered scan) | `rc=1`, `0.031 ms` (244x faster) |
| Dom0 `order=18`, odd `gfn=0x100001` (1st pass) | `CONFIG_DEBUG=y` | `rc=1`, `296.748 ms` | `rc=1`, `0.700 ms` (424x faster) |
| Non-control `XSM_TARGET` stubdom `order=18` odd `gfn=0x100001` | `CONFIG_DEBUG=y` | `rc=1`, `820,883,052` TSC cycles (~297 ms) | `rc=0` (rejected), `5,848` TSC cycles (~2 us) |
| Non-control `XSM_TARGET` stubdom `order=18` pre-shattered aligned | `CONFIG_DEBUG=y` | `rc=1`, `304,216,450` TSC cycles (~110 ms) | `rc=0` (rejected), `3,542` TSC cycles (~1 us) |
| Non-control `XSM_TARGET` stubdom wall time (all 4 cases) | `CONFIG_DEBUG=n` | `173 ms` | `20 ms` |
| Non-control `XSM_TARGET` stubdom `order=9` (valid `max_order`) | `CONFIG_DEBUG=y` | `rc=1`, `16,006` TSC cycles | `rc=1`, `14,626` TSC cycles |
| Normal PoD HVM guest boot (`memory=128, maxmem=512`, XTF `selftest`) | `CONFIG_DEBUG=n` & `=y` | `Test result: SUCCESS` | `Test result: SUCCESS` |

## Security Impact Assessment
On release builds (`CONFIG_DEBUG=n`), `CONFIG_PAGEALLOC_MAX_ORDER` is `18` (`2 * PAGETABLE_ORDER`, 1 GiB) on x86_64. Because `populate_physmap()` checks `hypercall_preempt_check()` between extents, a compromised non-PCI HVM stubdomain can hold a pCPU without preemption for ~51–59 ms per extent (~300–376 ms on `CONFIG_DEBUG=y`), which is well below Xen's 5-second NMI watchdog threshold. This is framed as a low-priority hardening and non-preemptible loop fix for `xen-devel` rather than an embargoed security advisory.

## Artifacts
- `fix.patch` — patch against Xen `staging` `fd1959f8f6f5`
- `pod_dom0_test.c` — dom0 privcmd harness (`set_target` and `XENMEM_populate_physmap`)
- `pod_stubdom_test.c` — PV64 XTF non-control target-domain probe
- `stock-debugn-dom0.log`, `patched-debugn-dom0.log`, `stock-debugy-dom0.log`, `patched-debugy-dom0.log` — verbatim dom0 logs
- `stock-debugn-serial.log`, `patched-debugn-serial.log`, `stock-debugy-serial.log`, `patched-debugy-serial.log` — verbatim Xen serial logs
- `traces.md` — collapsed verbatim traces for review
""")

(p1 / "traces.md").write_text(f"""<details><summary>Before: stock Xen staging fd1959f (CONFIG_DEBUG=n, dom0 + stubdom + PoD regression)</summary>

```text
{(p1 / "stock-debugn-dom0.log").read_text().strip()}
```

</details>

<details><summary>After: patched Xen staging fd1959f (CONFIG_DEBUG=n, dom0 + stubdom + PoD regression)</summary>

```text
{(p1 / "patched-debugn-dom0.log").read_text().strip()}
```

</details>

<details><summary>Before: stock Xen staging fd1959f (CONFIG_DEBUG=y, dom0 + stubdom serial)</summary>

```text
{(p1 / "stock-debugy-dom0.log").read_text().strip()}

--- Xen serial guest console ---
{tail_from(p1 / "stock-debugy-serial.log", "(d3) --- Xen Test Framework ---", 60)}
```

</details>

<details><summary>After: patched Xen staging fd1959f (CONFIG_DEBUG=y, dom0 + stubdom serial)</summary>

```text
{(p1 / "patched-debugy-dom0.log").read_text().strip()}

--- Xen serial guest console ---
{tail_from(p1 / "patched-debugy-serial.log", "(d3) --- Xen Test Framework ---", 60)}
```

</details>
""")

# ============================================================================
# 2. xenproject__xen__viridian-stimer-overflow
# ============================================================================
p2 = PROOF / "xenproject__xen__viridian-stimer-overflow"
if p2.exists():
    shutil.rmtree(p2)
p2.mkdir(parents=True)

for fn in [
    "stock-overflow-dom0.log", "stock-overflow-serial.log",
    "stock-debugn-livelock-dom0.log", "stock-debugn-livelock-serial.log",
    "patched-debugy-dom0.log", "patched-debugy-serial.log",
    "patched-debugn-dom0.log", "patched-debugn-serial.log",
]:
    shutil.copy2(LOGS / "02-stimer" / fn, p2 / fn)

shutil.copy2(BASE / "patches/02-xen-staging-viridian-stimer.patch", p2 / "fix.patch")
shutil.copy2(BASE / "xtf/tests/expu4-stimer-overflow/main.c", p2 / "stimer_overflow_test.c")
shutil.copy2(BASE / "xtf/tests/expu4-stimer-missed/main.c", p2 / "stimer_livelock_test.c")

(p2 / "README.md").write_text("""# Nested Xen E2E Proof: x86/viridian `start_stimer()` Overflow and APIC Timer Livelock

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
""")

(p2 / "traces.md").write_text(f"""<details><summary>Before: stock Xen staging fd1959f (CONFIG_DEBUG=y) — host ASSERT panic</summary>

```text
{tail_from(p2 / "stock-overflow-serial.log", "(d1) Pre-edge normal periodic STIMER", 70)}
```

</details>

<details><summary>Before: stock Xen staging fd1959f (CONFIG_DEBUG=n) — host pCPU APIC timer livelock</summary>

```text
{(p2 / "stock-debugn-livelock-dom0.log").read_text().strip()}

--- Xen serial tail ---
{tail_from(p2 / "stock-debugn-livelock-serial.log", "(XEN) d1: VIRIDIAN MSR_TIME_REF_COUNT", 20)}
```

</details>

<details><summary>After: patched Xen staging fd1959f (CONFIG_DEBUG=y) — all edge cases + regressions pass</summary>

```text
{(p2 / "patched-debugy-dom0.log").read_text().strip()}
```

</details>

<details><summary>After: patched Xen staging fd1959f (CONFIG_DEBUG=n) — all edge cases + regressions pass</summary>

```text
{(p2 / "patched-debugn-dom0.log").read_text().strip()}
```

</details>
""")

print("PREPARED_PROOFS_1_AND_2_OK")
