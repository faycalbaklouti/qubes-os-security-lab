# XL-005 summary: live lab tests of X44-0030-02, X44-0034-01, X44-0035-01

## Results

| Lead | Verdict | Summary |
|---|---|---|
| `X44-0030-02` | `reproduced` | Reproduced 3/3 on `xen44` release (Xen 4.22.0, `debug=n`, KSM=0). An HVM64 vCPU initialized via `VCPUOP_initialise` with `CR4.PKE` set (without `MOV CR4` or `XSETBV`) read another domain's `PKRU` (`0x5a5a5a50`) on 81/81 samples in all 3 runs and lost its own `WRPKRU` (`0x13579bd0`) on 80/80 yields. The control vCPU (`MOV CR4` via `hvm_set_cr4()`) saw `0/81` leaks and lost `0/80` writes. |
| `X44-0034-01` | `reproduced` | Reproduced 3/3 (runs 1, 3, 4; run 2 did not overlap within a 5 s window) on `xen44` release (Xen 4.22.0, `debug=n`, KSM=0). A 2-vCPU HVM64 guest running concurrent `HPET_STATUS` clears (vCPU 0) and vIOAPIC RTE 0 ExtINT toggles (vCPU 1) deadlocked both pCPUs permanently inside Xen (`_spin_lock` <- `hvm_ioapic_deassert` <- `hpet_write` on pCPU 2; `queue_write_lock_slowpath` <- `pt_adjust_global_vcpu_target` <- `vioapic_write` on pCPU 3), verified across repeated `xl debug-keys d` dumps 2 s apart. Sequential normal-use checks passed on every boot. |
| `X44-0035-01` | `blocked hardware` | Release-build `Xen BUG at vmx.c:3209` test requires an Intel VMX host exposing `MSR_IA32_VMX_MISC` bit 30 (`vmx-zero-len-inject = 1`) able to run a disposable Xen 4.22 release VM; `aws` L1 (AWS Nitro) clears bit 30 (`0x0000000020000165`, confirmed by `rdmsr` and QEMU `check,enforce`) and shared bare-metal dom0s (`perf2bm`, `perf3bm`) must not be panicked. Completed all tests feasible on `aws`: on `xen44` release, `insn_len=2` control entered the 32-bit IDT task gate cleanly and `insn_len=0` wrote `VMEntry: intr_info=80000480 errcode=00000000 ilen=00000000` into the VMCS (`VMRESUME error: 0x7`, crashing only the target guest); on `xen44` debug (`CONFIG_DEBUG=y`), `type=3, vec=14, error_code=0xffffffff` panicked Xen 3/3 at `hvm.c:1776` (`hvm_inject_event`). See `HARDWARE-NEEDED X44-0035-01` in `LAB.md`. |

## Models used, from the session transcript

Earlier attempts (`attempt-1`, `attempt-2`) on Claude Opus 5.5 failed with provider errors before producing any lab runs or `R/XL-005/` artifacts. This resumed session ran on Gemini models (no fixes or user-facing docs were written, only internal lab verification records and test harnesses):

| Step | Model (from transcript) |
|---|---|
| Investigation, reading `VERIFY.md`/`FINDINGS.md`/`xenlab/README.md`/Xen `r44` source, booting `XL-005-a`, writing & running `X44-0030-02` (3/3 runs), writing & running `X44-0035-01` release (control + `insn_len=0` on bit30=0), writing & running `X44-0034-01` (runs 1-4), running `X44-0035-01` debug (3/3 runs), cleanup verification, writing `LAB.md`/`NOTES.md`/`SUMMARY.md`/`STATUS` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) — 29+ tool-use turns, 3 stop turns, 2 error/refusal turns |
| Intermediate source/header/QEMU feature checks (`VLAPIC_ID`, `pagetables.S`, `vioapic_redir_entry`, QEMU `+vmx-zero-len-inject`, `libxendevicemodel` headers, `pack_tss_desc`) during brief automatic gateway fallback | Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`) — 6 tool-use turns, 1 error turn |
| Failed fallback attempt (produced no output or tool calls) | Claude Opus 5.5 (`ai-gateway-anthropic/claude-opus-5-5`) — 1 error turn |

## Deliverables in `R/XL-005/` on `aws`

- `LAB.md` — per-lead verdicts (`LAB ...`), `HARDWARE-NEEDED X44-0035-01`, versions, KSM states, commands, verbatim decisive traces, normal-use checks, and evidence tiers
- `NOTES.md` — host/VM boot_ids and run inventory
- `SUMMARY.md` — this summary and transcript-verified model record
- `STATUS` — `blocked: hardware Intel VMX with IA32_VMX_MISC bit 30 (X44-0035-01 release BUG_ON; 2 reproduced, 0 not reproduced, 1 blocked)`
- `scripts/` — `xl005-pku-victim/`, `xl005-pku-reader/`, `xl005-hpet-lockorder/`, `xl005-dmop-ts/`, `dmop_inject.c`, `SHA256SUMS`
- `logs/` — `X44-0030-02-release.log`, `X44-0034-01-run{1,2,3,4}.log`, `X44-0035-01-release.log`, `X44-0035-01-debug-run{1,2,3}.log`, and `logs/serial/XL-005-*.serial.log`
