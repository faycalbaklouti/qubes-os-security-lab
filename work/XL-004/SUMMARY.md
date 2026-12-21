# XL-004 summary

Completed live lab verification of all four `XV-009` `needs-lab` leads (`X44-0078-02`, `X44-0078-03`, `X44-0322-01`, `V-009-02`) across the shared `xenlab` kit on `aws`, read-only CPUID checks on bare-metal Qubes hosts (`perf3bm`, `perf2bm`, `amd1bm`), and the throwaway Zen 3 AMD bare-metal host `amdlab`. No fix was written, nothing was queued, all VMs started by this lane were stopped and removed (`running 0/8`, zero `qemu-system` processes on both `aws` and `amdlab`), and `amdlab` itself was left running for orchestrator teardown.

| Lead | Verdict | What the lab showed |
|---|---|---|
| `X44-0078-03` | `reproduced` (architectural bug under FEP; **no stack leak**; **not reachable via MMIO race on stock Qubes**) | Under `xen44` + `CONFIG_HVM_FEP=y` + `hvm_fep`, all 5 register-destination encodings (`pextrb`, `pextrw`, VEX `vpextrb`, VEX `vpextrw`, EVEX `0f c5` `vpextrw`) failed to zero-extend bits 31:8 / 31:16 in 3 of 3 runs, returning stale guest GPR bits (`0xdeadbe42` / `0xdead3342`). `xen-syms` disassembly (GCC 14.2.0 `-O2`) disproved the Ring-0 stack leak, and unmodified `xen44`/`xen43` release builds rejected the 2-vCPU MMIO race in `handle_mmio()` via `x86_insn_is_mem_access()`. |
| `X44-0078-02` | `blocked hardware` | `rmw_cmpccxadd` requires an Intel CPU exposing `CMPCCXADD` (`CPUID 0x7:1.eax[7]=1`) and `CORE_CAPS` (`CPUID 0x7:0.edx[30]=1`) / `MSR_TEST_CTRL.SPLITLOCK_DETECT`. No available host or provider exposes these features (`aws` `7:1.eax=0x00201c30`, `7:0.edx=0xbfc04400`, `rdmsr 0x33` fails). `x86emul_fpu()` has no guest-triggerable non-`#MF` stub exception on x86-64. |
| `X44-0322-01` | `reproduced` (emulated `EPYC` Fam 17h + VMM-emulated core-scoped `MSR_AMD64_LS_CFG` on Zen 3 metal `amdlab`; **not real Zen 1 silicon**) | Stock QEMU+KVM on `amdlab` is **not faithful** because Linux 7.0 KVM does not implement `MSR_AMD64_LS_CFG` (`0xc0011020`, `#GP` at `set_legacy_ssbd+0x47`), confirming the bug depends on core-scoped MSR behavior rather than CPUID/family alone (though stock KVM did confirm `init_amd()` calls `amd_init_ssbd()` before `amd_get_topology()` during `xen-hptool cpu-online 1` under `smt=off`). With a 190-line `LD_PRELOAD` KVM userspace MSR shim modeling core-scoped `0xc0011020` (`core = vcpu_id / 2`), **unmodified** `xen44` (`release` 3/3 + `debug` 1/1) reproduced silent SSBD loss (`core1: LS_CFG=0x400 -> 0x0`), `count==2` refcount desync (`LS_CFG=0x0` with both siblings holding `MSR_VIRT_SPEC_CTRL=0x4`), and `Panic on CPU 3: CPU feature mismatch: no legacy SSBD` (`amd.c:703`) under Qubes-default `smt=off`. Normal-use checks (`test-hvm64-example` + 5,000 `MSR_VIRT_SPEC_CTRL` toggles) passed 4/4. |
| `V-009-02` | `reproduced` (emulated `Dhyana,vendor=HygonGenuine` Fam 18h + VMM-emulated core-scoped `MSR_AMD64_LS_CFG` on Zen 3 metal `amdlab`; **not real Hygon silicon**) | Same stock-KVM faithfulness finding (plus bare `-cpu Dhyana` under KVM overrides vendor to `AuthenticAMD`; explicit `vendor=HygonGenuine` is needed to hit `init_hygon()`). With the core-scoped `0xc0011020` VMM shim, **unmodified** `xen44` (`release` 3/3 + `debug` 1/1) reproduced silent SSBD loss, `count==2` refcount desync, and **both** predicted Xen crash sites under Qubes-default `smt=off`: `Xen BUG at /usr/src/xen-4.22.0/xen/arch/x86/cpu/amd.c:780` on CPU 2 (`amd_set_legacy_ssbd <- guest_wrmsr <- svm_vmexit_handler`, 3/4 runs) and `Panic on CPU 3: CPU feature mismatch: no legacy SSBD` (`amd.c:703`, 1/4 runs). Normal-use checks passed 4/4. |

## For the orchestrator

- **`X44-0322-01` and `V-009-02` live verification & emulation caveat:** Both leads reproduced cleanly (4/4 each: 3x `xen44 release` + 1x `xen44 debug`) on unmodified Xen 4.22 binaries once the VMM modeled the documented AMD Family 17h / Hygon Family 18h core-scoped `MSR_AMD64_LS_CFG` (`0xc0011020`) register (`scripts/xl004-ssbd/kvm_lscfg_core.c`). Notably, both `Panic on CPU 3` (`amd.c:703`) and `Xen BUG at amd.c:780` on CPU 2 (`d1v0` `guest_wrmsr`) fire **under Qubes-default `smt=off`** when dom0 invokes `xen-hptool cpu-online 3` (because `cpu_up_helper()` completes `cpu_up()` before enforcing `!opt_smt`), whereas silent persistent SSBD loss across `hold-p2` + `hold-p3` requires `smt=on` (under `smt=off`, `cpu_down_helper()`'s `stop_machine_run()` preempts and restores the sibling guest's SSBD after the transient clear). Because stock Linux KVM does not emulate `0xc0011020`, keep the evidence tier clearly labeled as VMM-emulated core-scoped MSR on Zen 3 metal rather than real Zen 1 / Hygon silicon.
- **`X44-0078-03` impact downgrade:** Unchanged from attempt 3: non-security architectural emulation bug on GCC 14.2.0 `-O2` (zero Ring-0 stack leak) and unreachable on stock Qubes config (`handle_mmio()` rejects register-destination `pextr*` via `x86_insn_is_mem_access()`).
- **`X44-0078-02` remains blocked:** Kept its `LAB` line and `HARDWARE-NEEDED` line in `LAB.md` (no available host/provider exposes `CMPCCXADD` + `CORE_CAPS`/`MSR_TEST_CTRL.SPLITLOCK_DETECT`).
- **Duplicate check:** No matching entries in `/srv/qubes-lab/tracker/docs/submissions.md` or `JUDGE-QUEUE/{items,claimed,done,held}/*.json`.
- **No public text or fix code was written**, so `style-check` was not run.

## Lab resources

- Created and removed on `aws` (attempt 3): `xenlab` VMs `XL-004-a`, `XL-004-fep`, `XL-004-r43` and `/tmp/xl004-pextr`.
- Created and removed on `amdlab` (attempt 4): `xenlab` VMs `XL-004-epyc` and `XL-004-dhyana` (stopped, overlays and run dirs removed; verified `xenlab list` shows `running 0/8`, zero `qemu-system` processes) and `/tmp` scratch dirs. `/srv/qubes-lab/xenlab/bin/xenlab` was adapted only on `amdlab` (`aws` untouched). The `amdlab` instance itself was not stopped or terminated.
- Bare-metal Qubes hosts (`perf3bm`, `perf2bm`, `amd1bm`): read-only queries only; no locks taken.

## Models

From this lane's transcripts (`message_end` assistant events across `/srv/lanes/XL-004/{attempt-1,attempt-2,attempt-3,.}/out.jsonl`):

| Step | Model |
|---|---|
| Attempt 1: initial read-only inspection before provider 404 / safeguard errors (2 `toolUse` turns, 18 provider errors; no lab runs) | `anthropic/claude-opus-5-5` |
| Attempt 2: read-only inspection before provider 404 errors (8 `toolUse` turns, 4 provider errors; no lab runs) | `anthropic/claude-opus-5-5` |
| Attempt 3: source checks, host CPUID/MSR checks, `xen-syms` codegen checks, XTF `xl004-pextr` harness and `xenlab` runs for `X44-0078-03`, `X44-0078-02` hardware probe, initial `LAB.md` / `SUMMARY.md` / `STATUS` (56 `toolUse` + 2 `stop` turns) | `ai-gateway/gemini/gemini-4-neon` |
| Attempt 4 (current session): `amdlab` QEMU/KVM + `xenlab` setup, `kvm.ko`/`kvm-amd.ko` `0xc0011020` disassembly check, stock-KVM faithfulness probes (`EPYC` and `Dhyana,vendor=HygonGenuine`), `kvm_lscfg_core.c` userspace MSR shim, XTF `xl004-ssbd-{normal,hold,toggle}` tests, 3x `xen44 release` + 1x `xen44 debug` runs each for `X44-0322-01` and `V-009-02`, VM cleanup, updated `LAB.md`, `SUMMARY.md`, and `STATUS` (all turns) | `ai-gateway/gemini/gemini-4-neon` |

Note: `XV-009` completed its source review on `ai-gateway/gemini/gemini-4-neon` as well; this lane provides live execution evidence and disassembly, not an independent model-family code review.

