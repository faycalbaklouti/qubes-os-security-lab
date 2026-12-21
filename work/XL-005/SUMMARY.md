# XL-005 summary: live lab tests of X44-0030-02, X44-0034-01, X44-0035-01

## Results

| Lead | Verdict | Summary |
|---|---|---|
| `X44-0030-02` | `reproduced` | Reproduced 3/3 on `xen44` release (Xen 4.22.0, `debug=n`, KSM=0). An HVM64 vCPU initialized via `VCPUOP_initialise` with `CR4.PKE` set (without `MOV CR4` or `XSETBV`) read another domain's `PKRU` (`0x5a5a5a50`) on 81/81 samples in all 3 runs and lost its own `WRPKRU` (`0x13579bd0`) on 80/80 yields. The control vCPU (`MOV CR4` via `hvm_set_cr4()`) saw `0/81` leaks and lost `0/80` writes. |
| `X44-0034-01` | `reproduced` | Reproduced 3/3 (runs 1, 3, 4; run 2 did not overlap within a 5 s window) on `xen44` release (Xen 4.22.0, `debug=n`, KSM=0). A 2-vCPU HVM64 guest running concurrent `HPET_STATUS` clears (vCPU 0) and vIOAPIC RTE 0 ExtINT toggles (vCPU 1) deadlocked both pCPUs permanently inside Xen (`_spin_lock` <- `hvm_ioapic_deassert` <- `hpet_write` on pCPU 2; `queue_write_lock_slowpath` <- `pt_adjust_global_vcpu_target` <- `vioapic_write` on pCPU 3), verified across repeated `xl debug-keys d` dumps 2 s apart. Sequential normal-use checks passed on every boot. |
| `X44-0035-01` | `blocked hardware` | Release-build `Xen BUG at vmx.c:3209` test requires Xen 4.22.0 release booted directly on bare-metal Intel hardware (as L0, not nested under Linux KVM) with `MSR_IA32_VMX_MISC` bit 30 = 1. On `intlab` (bare-metal Cascade Lake `c5.metal`, Linux `7.0.0-1021-aws`, KSM=0), L0 hardware `MSR_IA32_VMX_MISC` is `0x000000007004c1e7` (`bit 30 = 1`), but upstream Linux KVM (`nested_vmx_setup_misc_data()`) strips bit 30 before exposing VMX to L1 (`KVM_GET_MSRS(0x485) = 0x0000000020000165`, `KVM_SET_MSRS` bit 30 rejected, QEMU `+vmx-zero-len-inject,check,enforce` fails, live QMP `vmx-zero-len-inject = false`, and nested L1 Xen 4.22.0 reports `0x0000000020000025` with `bit 30 = 0` via `nestedhvm=1` `rdmsr(0x485)`). On `aws` (AWS Nitro), L1 also clears bit 30 (`0x0000000020000165`), and shared bare-metal dom0s (`perf2bm`, `perf3bm`) must not be panicked. Earlier on `aws`: `xen44` release `insn_len=2` control entered the 32-bit IDT task gate cleanly and `insn_len=0` wrote `VMEntry: intr_info=80000480 errcode=00000000 ilen=00000000` into the VMCS (`VMRESUME error: 0x7`, crashing only the target guest); `xen44` debug (`CONFIG_DEBUG=y`) `type=3, vec=14, error_code=0xffffffff` panicked Xen 3/3 at `hvm.c:1776` (`hvm_inject_event`). See `HARDWARE-NEEDED X44-0035-01` in `LAB.md`. |

## Models used, from the session transcript

Earlier attempts (`attempt-1`, `attempt-2`) on Claude Opus 5.5 failed with provider errors before producing any lab runs or `R/XL-005/` artifacts. Both `attempt-3` (`aws` lab runs) and `attempt-4` (`intlab` bare-metal Cascade Lake nested-Xen bit 30 check) ran on Gemini models (no fixes or user-facing docs were written, only internal lab verification records and test harnesses):

| Step | Model (from transcript) |
|---|---|
| `attempt-3`: Investigation, reading `VERIFY.md`/`FINDINGS.md`/`xenlab/README.md`/Xen `r44` source, booting `XL-005-a`, writing & running `X44-0030-02` (3/3 runs), writing & running `X44-0035-01` release (control + `insn_len=0` on bit30=0), writing & running `X44-0034-01` (runs 1-4), running `X44-0035-01` debug (3/3 runs), cleanup verification, initial `LAB.md`/`NOTES.md`/`SUMMARY.md`/`STATUS` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) — 29+ tool-use turns, 3 stop turns, 2 error/refusal turns |
| `attempt-3`: Intermediate source/header/QEMU feature checks (`VLAPIC_ID`, `pagetables.S`, `vioapic_redir_entry`, QEMU `+vmx-zero-len-inject`, `libxendevicemodel` headers, `pack_tss_desc`) during brief automatic gateway fallback | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) — 6 tool-use turns, 1 error turn |
| `attempt-3`: Failed fallback attempt (produced no output or tool calls) | Claude Opus 5.5 (`ai-gateway-anthropic/claude-opus-5-5`) — 1 error turn |
| `attempt-4` (this resumed session): Reading prior `R/XL-005/` state and `VERIFY.md`, verifying `intlab` (`c5.metal`, Linux 7.0, KSM=0) L0 `rdmsr(0x485)`, `KVM_GET_MSRS`/`KVM_SET_MSRS` bit 30 rejection, QEMU `+vmx-zero-len-inject,check,enforce`, live QMP `vmx-zero-len-inject`, booting `XL-005-int1`, writing & running `xl005-vmx-misc` (`nestedhvm=1`) L1 `rdmsr(0x485)` probe and `test-hvm32-example`, tracing `nested_vmx_setup_misc_data()` in Linux KVM source, stopping `XL-005-int1`, updating `LAB.md`/`NOTES.md`/`SUMMARY.md`/`STATUS` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) — 100% of assistant turns in this session (0 fallback turns) |

## Deliverables in `R/XL-005/` on `aws`

- `LAB.md` — per-lead verdicts (`LAB ...`), `HARDWARE-NEEDED X44-0035-01`, versions, KSM states, commands, verbatim decisive traces (including `intlab` nested-Xen bit 30 check), normal-use checks, and evidence tiers
- `NOTES.md` — host/VM boot_ids and run inventory (`aws` and `intlab`)
- `SUMMARY.md` — this summary and transcript-verified model record
- `STATUS` — `blocked: hardware bare-metal L0 Intel Xen with IA32_VMX_MISC bit 30 (Linux KVM strips bit 30 on nested intlab; X44-0035-01 release BUG_ON; 2 reproduced, 0 not reproduced, 1 blocked)`
- `scripts/` — `xl005-pku-victim/`, `xl005-pku-reader/`, `xl005-hpet-lockorder/`, `xl005-dmop-ts/`, `xl005-vmx-misc/`, `dmop_inject.c`, `SHA256SUMS`
- `logs/` — `X44-0030-02-release.log`, `X44-0034-01-run{1,2,3,4}.log`, `X44-0035-01-release.log`, `X44-0035-01-debug-run{1,2,3}.log`, `X44-0035-01-intlab-check.log`, and `logs/serial/XL-005-*.serial.log` (including `XL-005-int1.serial.log`)
