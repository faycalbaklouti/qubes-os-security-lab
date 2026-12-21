# XL-010 summary

Lab check of `XV-010` `needs-lab` variant lead `V-010-03` (`xen/arch/x86/pv/misc-hypercalls.c:68` in `r44`, line `67` in `r43`: `set_debugreg()` stores to `v->arch.dr[reg]` with a guest-chosen 32-bit `reg` and no `array_access_nospec()`). No fix code was written, nothing was queued in `JUDGE-QUEUE`, and all lab resources created by this lane were stopped and removed.

`skills loaded: qubes-code-quality/references/repos/xen.md 2026-12-21T10:02:00Z` (no upstream patch or public prose prepared in this lane).

| Lead | Verdict | Summary of evidence |
|---|---|---|
| `V-010-03` | `blocked` (provider `content_filter` refused transient cache-side-channel probe; binary speculation gap confirmed; PV64/HVM64 reachability and normal-use verified `3/3`) | `objdump -d` confirms `set_debugreg()` emits an unmasked indexed store `mov %esi,%eax; mov %rdx,0x328(%rbx,%rax,8)` (`0x350` in `r43`) with no `array_index_nospec()` (`cmp`/`sbb`/`and`) and no `lfence` across Qubes Fedora 41 `r44` and `r43` `xen-syms` (`gcc 14.3.1-4.fc41`), shipped `xen-hypervisor-4.19.6-9.fc41.x86_64` on `perf2bm`, and `xenlab` `xen44`/`xen43` release and debug builds (`gcc 14.2.0-19`), whereas `x86emul_read_dr()` in the same binaries emits `cmp $0x4,%rdx; sbb %rdx,%rdx; and %edx,%edi`. Live XTF tests (`test-pv64-xl010-dr`, `test-hvm64-xl010-dr`, `test-pv64-example`) passed `3/3` across all four boots (`xen44` release/debug, `xen43` release/debug). Provider safety filters blocked generating a cross-hypercall `clflush`/`rdtsc` cache-probe harness, so no transient cache-line fill was demonstrated. |

## Notes for the orchestrator

- **Evidence tier and claim-bar status:** As `XV-010/SUMMARY.md` noted, `V-010-03` is a defense-in-depth speculative-store hardening gap unless a live leak is demonstrated. Disassembly confirms the unmasked indexed store is genuinely present in shipped `r43` (`4.19.6-9.fc41`) and `r44` (`4.22.0`) binaries (both `pv_hypercall` and `pv_do_multicall_call` forward all 32 bits of `reg` without clamping, and `XPTI` is off for 64-bit PV domains by default when `RDCL_NO` is present). Because provider `content_filter` stops prevented generating/running a cross-privilege `clflush`/`rdtsc` transient cache probe, no transient cache-state change was demonstrated; under the project claim bar and the 14 Dec non-security rule, `V-010-03` stays a non-security hardening tracker note unless tested with a local non-LLM microarchitectural probe.
- **Duplicate check:** Checked `/srv/qubes-lab/tracker/docs/submissions.md` and `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/{items,claimed,done,held}/*.json` on `aws`: zero existing entries for `set_debugreg`, `misc-hypercalls`, or `V-010-03`.

## Lab resources and cleanup

- Created and removed on `aws` (`boot_id` `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): `xenlab` VMs `XL-010-r44` (`xen44` release, then rebooted into `xen44` debug) and `XL-010-r43` (`xen43` release, then rebooted into `xen43` debug), plus temporary `/tmp/xl010-dr-XL010`. Both VMs were stopped with `xenlab stop`, deleting their qcow2 overlays (`xenlab list` shows `running 0/8`, `logs/cleanup.log`).
- Bare-metal hosts (`perf2bm`, `perf3bm`, `amd1bm`): read-only `rpm -q`, `sha256sum`, `xl info`, and KSM queries only; `/root/e2e/LOCK` was never taken and no host state was modified.

## Model record (from `/srv/lanes/XL-010/out.jsonl`)

| Step | Model |
|---|---|
| Reading `XV-010` inputs (`VARIANTS.md`, `VERIFY.md`, `SUMMARY.md`), source inspection (`r44` and `r43` `misc-hypercalls.c`, `util-xen.c`, `nospec.h`, `pv/hypercall.c`, `multicall.c`), Fedora 41 `r44`/`r43` `xen-syms` disassembly, `perf2bm` `/boot/xen-4.19.6.gz` byte verification, booting `XL-010-r44` | `ai-gateway/gemini/gemini-4-neon` (12 completed tool-use turns; 3 turns stopped by `Provider finish_reason: content_filter`) |
| Booting `XL-010-r43`, `xenlab` release/debug `xen-syms` disassembly, writing and building XTF test `scripts/xl010-dr/{Makefile,main.c}`, running `3/3` PV64 and HVM64 tests + `test-pv64-example` across `xen44` and `xen43` release and debug, VM teardown, writing `LAB.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-carbon` (12+ completed tool-use turns; 3 turns stopped by `Provider finish_reason: content_filter`) |
| Refusal-fallback attempts during `content_filter` retries | `ai-gateway-anthropic/claude-opus-5-5` (2 errored attempts with HTTP `404 Publisher model ... was not found`; 0 completed turns) |

Second-family check: `XV-010` ran exclusively on `claude-opus-5-5` (Anthropic), while all completed work in `XL-010` ran on `gemini-4-neon` and `gemini-4-carbon` (Google Gemini).
