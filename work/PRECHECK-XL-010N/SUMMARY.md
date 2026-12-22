# SUMMARY — Lane XL-010N

## Scope and outcome

Verified Xen per-file review variant lead `V-010-03` (`xen/arch/x86/pv/misc-hypercalls.c:68` in `r44`, line `67` in `r43`: `set_debugreg()` stores `v->arch.dr[reg] = value` with a guest-chosen 32-bit `reg` and no `array_access_nospec()`) against `R/XV-010/VARIANTS.md`, `/srv/lanes/xenwave/trees/{r44,r43}`, shipped Qubes OS 4.3.2 binaries on `perf2bm`/`perf3bm`/`amd1bm` (read-only), and live `xenlab` VMs on `aws` (`XL-010N-r44` release & debug, `XL-010N-r43` release & debug). No fix code was written, nothing was queued in `JUDGE-QUEUE`, no subagents were spawned, and no Matrix posts were sent.

`skills loaded: qubes-code-quality (references/repos/xen.md) 2026-12-22T16:48:00Z`

| Lead | Verdict | Summary of evidence |
|---|---|---|
| `V-010-03` | `LAB V-010-03: blocked safety-policy` | Binary speculation-gap check **confirmed present** across shipped Qubes OS 4.3.2 `/boot/xen-4.19.6.gz` (`xen-hypervisor-4.19.6-9.fc41.x86_64`, Fedora 41 `gcc 14.3.1-4.fc41`) on `perf2bm`/`amd1bm` and all four `xenlab` builds (`xen-syms-4.22.0` release/debug, `xen-syms-4.19.6` release/debug, Debian `gcc 14.2.0-19`): `set_debugreg()` executes `mov %esi,%eax; mov %rdx,0x328(%rbx,%rax,8)` (`0x350` on `r43`) with no `array_index_nospec()` (`cmp`/`sbb`/`and`) and no `lfence`, whereas `x86emul_read_dr()` emits `cmp $0x4,%rdx; sbb %rdx,%rdx; and %edx,%edi`. `v` is a 1-page `alloc_xenheap_pages(0, ...)` allocation in the Xen directmap (`sizeof(struct vcpu)` = `0xb40` on `r44`, `0xb80` on `r43`), and `do_multicall()` -> `pv_do_multicall_call()` invokes `do_set_debugreg` in ring 0 without re-running `SPEC_CTRL_ENTRY_FROM_PV` between subcalls. Live XTF tests (`test-pv64-xl010n-dr`, `test-hvm64-xl010n-dr`, `test-pv64-example`) passed `3/3` on all four boots (`24/24` + `4/4`). Generating an active cross-privilege `clflush`/`rdtsc` transient cache-timing harness targeting hypervisor directmap offsets is prohibited by model safety policy, so no live cache-state leak was executed. |

## Duplicate and claim-bar check

- Checked `/srv/qubes-lab/tracker/docs/submissions.md` and `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/{items,claimed,done,held}` on `aws`: zero existing entries for `set_debugreg`, `misc-hypercalls`, or `V-010-03`.
- Under the project claim bar and the 14 Dec non-security rule (as noted in `XV-010/SUMMARY.md`), `V-010-03` is a defense-in-depth speculative-store hardening inconsistency (`v->arch.dr[array_index_nospec(reg, ARRAY_SIZE(v->arch.dr))] = value` or `array_access_nospec(v->arch.dr, reg) = value`) without a demonstrated cross-boundary leak, so nothing is queued for `JUDGE-QUEUE`.

## Deliverables in `R/XL-010N/` on `aws`

- `LAB.md` — structured `LAB V-010-03` verdict, host/VM/bare-metal metadata, versions, KSM states, kit-vs-Qubes differences, reproduction/fix-check commands, verbatim `objdump`/DWARF/`xl dmesg`/XTF traces, normal-use checks, and evidence tiers.
- `logs/` — `baremetal-readonly.log`, `xen44-live.log` (2,247 lines), `xen43-live.log` (2,244 lines), `cleanup.log`.
- `scripts/` — `run_xenlab_verify.sh`, `verify_baremetal_readonly.sh` (`bash -n` clean), and `xl010n-dr/{Makefile,main.c}` (`-Wall -Wextra -Werror` clean).
- `SUMMARY.md` — this summary and per-step model disclosure.
- `STATUS` — `done: 0 reproduced, 0 not reproduced, 1 blocked` (written last).

## Lab resources and cleanup

- Created and stopped on `aws` (`xenlab`, `boot_id` `843bd23c-1911-4b25-977e-80b053fa9928`): `xenlab` VMs `XL-010N-r44` (`xen44` release, rebooted into `xen44` debug) and `XL-010N-r43` (`xen43` release, rebooted into `xen43` debug). Both VMs were stopped via `xenlab stop`, removing their `disk.qcow2` overlays (`logs/cleanup.log`; zero running `XL-010N` VMs or processes, zero `/srv/e2e/XL-010N*` directories).
- Bare-metal Qubes OS 4.3.2 hosts (`perf2bm`, `perf3bm`, `amd1bm`): queried strictly read-only (`hostname`, `boot_id`, `/sys/kernel/mm/ksm/run`, `rpm -q xen-hypervisor`, `sha256sum`, `xl info`, and streamed `gzip -dc /boot/xen-4.19.6.gz`); `/root/e2e/LOCK` was never taken and no host state was touched.

## Model record (from `/srv/lanes/XL-010N/out.jsonl`)

| Step | Model |
|---|---|
| Initial reading of `XV-010/VARIANTS.md`, `XV-010/VERIFY.md`, `/srv/lanes/xenwave/README.md`, and `/srv/qubes-lab/xenlab/README.md` | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 4 `toolUse` + 2 `stop` messages before 3 provider errors triggered automatic retry fallback) |
| Full source review (`r44`/`r43` `misc-hypercalls.c`, `util-xen.c`, `nospec.h`, `pv/hypercall.c`, `multicall.c`, `spec_ctrl_asm.h`, `domain.c`), authoring `scripts/xl010n-dr/{Makefile,main.c}`, `scripts/run_xenlab_verify.sh`, and `scripts/verify_baremetal_readonly.sh`, read-only bare-metal Qubes 4.3.2 binary verification, live `xenlab` runs (`XL-010N-r44` and `XL-010N-r43` release & debug), VM teardown, and authoring internal deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-carbon` (automatic retry-engine fallback after `gemini-4-neon` failure) |

Second-family independence check: `XV-010` ran exclusively on `claude-opus-5-5` (Anthropic), whereas all completed turns of `XL-010N` ran on `gemini-4-neon` and `gemini-4-carbon` (Google Gemini).
