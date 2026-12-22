# XL-063 Summary

## Outcome

| Lead | Verdict | Key Result |
|---|---|---|
| `X44-0078-03` | `reproduced` | Reproduced architectural stale-GPR zero-extension defect **3/3 on `xen44` release** (`Xen 4.22.0`), **1/1 on `xen44` debug**, and **3/3 on `xen43` release** (`Xen 4.19.6`) with `CONFIG_HVM_FEP=y` + `hvm_fep` across all 8 register-destination encodings in `pextr:` (SSE4.1 `pextrb` r32 & `REX.W`, SSE4.1 `pextrw`, VEX `vpextrb`/`vpextrw`, EVEX `0x0f 0xc5` `vpextrw`, EVEX `0x0f3a 0x14/0x15` `vpextrb`/`vpextrw`; `24/24` canary checks per run). Refuted both security concerns: zero Xen Ring-0 stack leak (disproved by both live 3-canary outputs and `xen-syms` disassembly of Debian GCC 14.2.0 and shipped Qubes OS 4.3.2 Fedora GCC 14.3.1), and unreachable via stock Qubes MMIO emulation because `handle_mmio()` validates with `x86_insn_is_mem_access()`. |
| `X44-0078-02` | `blocked hardware` | No reachable host exposes `CMPCCXADD` (`CPUID 0x7:1.EAX[7] = 0` on `aws` Xeon 6527P, `perf3bm`/`perf2bm`, `amd1bm`), and Linux 6.8 KVM on `aws` masks `CORE_CAPS` and omits `MSR 0x33`/`0xcf`. Completed non-platform checks: settled Qubes `<cpu mode='host-passthrough'>` via `perf2bm` `libvirt_driver_libxl.so` binary inspection (only sets `vmx=0`, `svm=0`, `invtsc=1`; opt-in `/*a */` `CMPCCXADD` stays off by default), verified live `x86emul_fpu()` stubs and `CMPCCXADD=0` `#UD` handling under FEP on `xen44` release/debug and `xen43` release, and verified the latent NULL `stub.func` -> `vsnprintf()` `%ph` chain in `xen-syms`. Recorded `HARDWARE-NEEDED X44-0078-02`. |
| `X44-0322-01` | `blocked hardware` | No reachable AMD Family 17h Zen 1/Zen+ SMT host lacking `AMD_SSBD` exists (`aws`/`perf3bm`/`perf2bm` are Intel; `amd1bm` is AMD Zen 5 Family 26 with `AMD_SSBD=1`; `amdlab` is offline/unreachable). Verified `init_amd()` -> `amd_init_ssbd()` before `amd_get_topology()`, unlocked `set_legacy_ssbd()` -> `panic()`, and `cpu_up_helper()` running `cpu_up()` before `!opt_smt` in `xen-syms-4.22.0` and shipped Fedora `xen-syms-4.19.6`, plus normal-use `xen-hptool cpu-offline`/`cpu-online` on `XL-063-r44`. Recorded `HARDWARE-NEEDED X44-0322-01`. |
| `V-009-02` | `blocked hardware` | No reachable Hygon Family 18h SMT host lacking `AMD_SSBD` exists (`amdlab` is offline/unreachable). Verified `init_hygon()` calls `amd_init_ssbd()` before `CPUID 0x8000001e` topology setup in both `xen-syms-4.22.0` and shipped Fedora `xen-syms-4.19.6`. Recorded `HARDWARE-NEEDED V-009-02`. |

## Notes and checks

- **No fix written.** No GitHub, Matrix, or mail actions taken. No `JUDGE-QUEUE` items created.
- **Duplicate check:** Checked `/srv/qubes-lab/tracker/docs/submissions.md` and `JUDGE-QUEUE/{items,claimed,done,held}/*.json` (`NO_DUPLICATE_SUBMISSIONS`). Note that earlier lane `R/XL-004/` tested the same four leads on the previous lab host and `amdlab` before `amdlab` went offline.
- **Lab cleanup:** Stopped and removed overlays for all three `xenlab` VMs created by this lane (`XL-063-r44`, `XL-063-fep`, `XL-063-r43`). Verified `xenlab list --running` shows zero `XL-063` VMs and `pgrep -af XL-063` returns zero processes (`logs/05-cleanup-verification.log`). Bare-metal hosts (`perf3bm`, `perf2bm`, `amd1bm`) were queried read-only with zero modifications and no locks taken.

## Deliverables in `/srv/qubes-lab/runs/completion-20261212/XL-063/`

- `LAB.md`: verdicts (`LAB ...`), hardware requests (`HARDWARE-NEEDED ...`), hosts, versions, KSM states, reproduction/fix-verification commands, verbatim outputs/disassembly, normal-use checks, and evidence tiers.
- `scripts/`:
  - `xl063-pextr/{Makefile,main.c}`: HVM64 XTF conformance test covering all 8 `pextr:` register-destination encodings, the SSE2 `0x0f 0xc5` control, and memory-destination `pextrb` across 3 canaries (native + FEP).
  - `xl063-fpu-check/{Makefile,main.c}`: HVM64 XTF check exercising `x86emul_fpu()` stubs (`fnop`, legacy `0xdb 0xe0/e1/e4`, `0xdb 0xe5` `#UD`, unmasked `#MF`) and `CMPCCXADD=0` `#UD` injection (native + FEP).
  - `disasm_xen_syms.py`: `objdump`/`readelf` helper for `xen-syms-4.22.0{,~debug}` and `xen-syms-4.19.6`.
  - `run_xenlab_suite.sh`: reproducible 3-step `xenlab` runner with capacity checks and `EXIT` cleanup trap.
- `logs/`:
  - `00-hosts-and-kvm-inventory.log`: `aws` bare-metal CPUID/MSR (`0xcf`, `0x33`, `0x10a`), KVM `KVM_GET_SUPPORTED_CPUID` / MSR index lists, KSM, and reachability check of all configured lab hosts.
  - `01-baremetal-qubes-readonly.log`: read-only `perf3bm`, `perf2bm`, and `amd1bm` versions, KSM, `xen-cpuid`, Fedora GCC 14.3.1 `xen-syms-4.19.6` disassembly, and Qubes `xen.xml` / `libvirt_driver_libxl.so` inspection.
  - `02-xen44-stock-and-codegen.log`: `XL-063-r44` stock `xen44` release & debug runs, `xen-syms-4.22.0{,~debug}` disassembly, normal-use XTF checks, and `xen-hptool cpu-offline`/`cpu-online`.
  - `03-xen44-fep-3x-and-normal.log`: `XL-063-fep` `xen44` + `CONFIG_HVM_FEP=y` + `hvm_fep` release 3x repeats, normal-use checks (`example`, `fpu-exception-emulation`), and `xen44` debug verification.
  - `04-xen43-stock-and-fep.log`: `XL-063-r43` stock `xen43` release, `xen-syms-4.19.6` disassembly, and `CONFIG_HVM_FEP=y` + `hvm_fep` 3x repeats + normal-use checks.
  - `05-cleanup-verification.log`: post-run `xenlab list --running`, run-dir check, and `pgrep` verification.
- `SUMMARY.md` and `STATUS`.

## Models used (from session transcript)

Transcript: `/root/.omo/agent/sessions/--srv-lanes-XL-063--/2026-12-22T12-04-09-420Z_01a29da3-384c-7329-9b07-c2bae13f81bb.jsonl` (configured in `lane.conf` as `ai-gateway/gemini/gemini-4-neon xhigh`; fallback chain in `family.note`). No fix code or public prose was written.

| Step | Model(s) | Transcript counts |
|---|---|---|
| Initial intake, `XV-009/{VERIFY,VARIANTS}.md` & `XF44-{0078,0079,0322}` review, `r44`/`r43` Xen source audit, `aws`/`perf3bm`/`perf2bm`/`amd1bm` CPUID/MSR & KVM probes, and initial `perf2bm` Fedora GCC 14.3.1 & `libvirt_driver_libxl.so` inspection | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | 15 `toolUse` turns (plus 5 provider error turns triggering fallback to `gemini-4-carbon`) |
| Test planning, XTF source authoring (`xl063-pextr`, `xl063-fpu-check`), `disasm_xen_syms.py` and `run_xenlab_suite.sh`, `00`–`05` log capture across `aws`/`perf3bm`/`perf2bm`/`amd1bm`, live `xenlab` execution (`XL-063-r44`, `XL-063-fep`, `XL-063-r43`), `XSAVE`/`fdivrp` test-harness fixes, 3x repeat runs, and VM cleanup verification | `ai-gateway/gemini/gemini-4-carbon` (`high`) | 35 `toolUse` turns, 1 `stop` turn (plus 3 error/safety-fallback turns before returning to `gemini-4-neon`) |
| Final log/disassembly verification, transcript model audit, and authoring/uploading `LAB.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) | Final turns of this session |

Note: `XV-009` completed its source review on `ai-gateway/gemini/gemini-4-neon`, and this lane ran on the Gemini 4 family (`gemini-4-neon` and `gemini-4-carbon`); this lane provides live execution and binary disassembly evidence rather than an independent model-family source review.
