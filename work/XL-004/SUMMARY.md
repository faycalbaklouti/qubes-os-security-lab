# XL-004 summary

Tested the four `XV-009` `needs-lab` leads (`X44-0078-02`, `X44-0078-03`, `X44-0322-01`, `V-009-02`) using the shared `xenlab` kit on `aws` and read-only CPUID checks across `aws`, `perf3bm`, `perf2bm`, and `amd1bm`. No fix was written, nothing was queued, and all lab VMs created by this lane were stopped and cleaned up.

| Lead | Verdict | What the lab showed |
|---|---|---|
| `X44-0078-03` | `reproduced` (architectural bug under FEP; **no stack leak**; **not reachable via MMIO race on stock Qubes**) | Under `xen44` + `CONFIG_HVM_FEP=y` + `hvm_fep`, all 5 register-destination encodings (`pextrb`, `pextrw`, VEX `vpextrb`, VEX `vpextrw`, EVEX `0f c5` `vpextrw`) failed to zero-extend bits 31:8 / 31:16 in 3 of 3 runs, returning the guest's own stale low-32-bit GPR bits (`0xdeadbe42` / `0xdead3342` instead of `0x42` / `0x3342`). Disassembly of `xen-syms-4.22.0` (release and debug) and `xen-syms-4.19.6` (release) confirms GCC 14.2.0 `-O2` does **not** dead-store-eliminate `dst.val` (zero Ring-0 stack leak). On unmodified stock `xen44` and `xen43` release builds, the verifier's 2-vCPU MMIO instruction-rewrite race is rejected by `handle_mmio()` -> `x86_insn_is_mem_access()` with `X86EMUL_UNHANDLEABLE` (`MMIO emulation failed (1)`) -> `#GP[0000]` before reaching `x86_emulate.c:7208`. |
| `X44-0078-02` | `blocked hardware` | `rmw_cmpccxadd` requires an Intel CPU exposing `CMPCCXADD` (`CPUID 0x7:1.eax[7]=1`) and `CORE_CAPS` (`CPUID 0x7:0.edx[30]=1`) / `MSR_TEST_CTRL.SPLITLOCK_DETECT`. None of `aws` (`7:1.eax=0x00201c30`, `7:0.edx=0xbfc04400`, `rdmsr 0x33` fails), `perf3bm`, `perf2bm`, or `amd1bm` exposes these features. `x86emul_fpu()` has no guest-triggerable non-`#MF` stub exception on x86-64. |
| `X44-0322-01` | `blocked hardware` | Requires an AMD Family 17h (Zen 1 / Zen+, `0x17`) SMT host lacking `X86_FEATURE_AMD_SSBD`/`VIRT_SSBD`/`SSB_NO`. `amd1bm` is AMD Family 26 (`0x1a`, Zen 5) with `AMD_SSBD=1` (`e8b=0x711ed205`) and returns early at `amd.c:690`; all other hosts are Intel. |
| `V-009-02` | `blocked hardware` | Requires a Hygon Family 18h (`HygonGenuine`, `0x18`) SMT host lacking `AMD_SSBD`/`VIRT_SSBD`/`SSB_NO`; no Hygon hardware is available. |

## For the orchestrator

- **`X44-0078-03` impact downgrade:** Live testing and `xen-syms` inspection show this is a **non-security architectural emulation bug** on GCC 14.2.0 `-O2` (stale guest GPR upper bytes, zero Ring-0 stack leak) and is **unreachable** from an unprivileged HVM/PVH guest under stock Qubes OS configuration (`CONFIG_HVM_FEP=n`, `CONFIG_SHADOW_PAGING=n`, `unrestricted_guest=1`, no `vm_event` monitor; `handle_mmio()` enforces `x86_insn_is_mem_access()`, which rejects `dst.type == OP_REG` `pextr*`, and `dst.type == OP_MEM` only writes 1 or 2 bytes per line `7212`). One narrow caveat remains: `xenlab` builds with Debian GCC 14.2.0 rather than Fedora GCC 14.3.1 (the Qubes package compiler), though even if another compiler dead-store-eliminated `dst.val`, stock Qubes config still prevents unprivileged guests from reaching `x86_emulate.c:7208` with `dst.type == OP_REG`. Under the non-security rule, this belongs in the tracker as a code-note/correctness bug rather than a security submission.
- **Hardware needed (3 leads):** See `HARDWARE-NEEDED` lines in `LAB.md` for `X44-0078-02` (Intel `CMPCCXADD` + `CORE_CAPS`/`MSR_TEST_CTRL.SPLITLOCK_DETECT`), `X44-0322-01` (AMD Family 17h Zen 1/Zen+ SMT without `AMD_SSBD`), and `V-009-02` (Hygon Family 18h SMT without `AMD_SSBD`).
- **Duplicate check:** No matching entries in `/srv/qubes-lab/tracker/docs/submissions.md` or `JUDGE-QUEUE/{items,claimed,done,held}/*.json`.
- **No public text was prepared**, so `style-check` was not run.

## Lab resources

- Created and removed on `aws`: `xenlab` VMs `XL-004-a` (`xen44 release`), `XL-004-fep` (`xen44 release` + `CONFIG_HVM_FEP=y`), and `XL-004-r43` (`xen43 release`), plus temporary `/tmp/xl004-pextr`. Verified with `xenlab list`: all three are `stopped` with overlays deleted; no other lane's VM (`XL-005-a`) was touched.
- Bare-metal hosts (`perf3bm`, `perf2bm`, `amd1bm`): read-only `lscpu`, `rpm -q`, `xl info`, and `xen-cpuid` queries only; no locks taken and no state changed.

## Models

From this lane's transcripts (`message_end` events in `/srv/lanes/XL-004/{attempt-1,attempt-2,.}/out.jsonl`):

| Step | Model |
|---|---|
| Attempt 1: initial read-only inspection before provider 404 / cyber-safeguard errors (no lab runs) | `anthropic/claude-opus-5-5` (2 tool-use turns; `anthropic` and `ai-gateway-anthropic` errors) |
| Attempt 2: read-only inspection of attempt-1/inputs before provider 404 errors (no lab runs) | `anthropic/claude-opus-5-5` (8 tool-use turns; `anthropic` and `ai-gateway-anthropic` errors) |
| Current session: all source checks (`x86_emulate.c`, `fpu.c`, `hvm/emulate.c`, `util.c`, `vmx.c`, `realmode.c`, `amd.c`, `hygon.c`), host CPUID/MSR checks, `xen-syms` codegen checks (`xen44` release/debug, `xen43` release), XTF harness `xl004-pextr`, all `xenlab` runs, normal-use checks, cleanup, `LAB.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` |

Note: `XV-009` completed its source review on `ai-gateway/gemini/gemini-4-neon` as well; this lane supplies live lab execution evidence and compiler disassembly, not a separate model-family code review.
