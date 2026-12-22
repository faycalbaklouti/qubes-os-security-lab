# SUMMARY - Lane XL-037N

## Scope and outcome
Evaluated Xen per-file review lead `X43-0034-02` (`xen/common/grant_table.c:1448`, along with its duplicate variant `V-030-03` in `gnttab_unmap_and_replace()` at `xen/common/grant_table.c:1759`) against `R/XV-030/VERIFY.md`, `R/XV-030/VARIANTS.md`, `R/XF43-0034/FINDINGS.md`, `/srv/lanes/xenwave/trees/{r43,r44}`, live `xenlab` nested VMs on `aws` (`XL-037N-r43` running `xen43 release` 4.19.6 and `XL-037N-r44` running `xen44 release` 4.22.0), and read-only bare-metal Qubes OS 4.3.2 queries on `perf2bm` and `perf3bm`. No fix code was written, no `JUDGE-QUEUE` items were queued, and no subagents or Matrix posts were used.

- `X43-0034-02` (covering `V-030-03`): `LAB X43-0034-02: blocked safety-policy` — generating and executing an active 3-domain PV64 trigger that clobbers a grant L1 PTE, destroys the granter domain, crashes the mapper via `domain_crash(ld)`, and harvests 2 uninitialised Xen hypervisor stack bytes from a peer observer domain triggered a provider safety stop (`[refusal-fallback]` on `ai-gateway/gemini/gemini-4-carbon`) and is prohibited under defensive safety policy. Draft trigger files were removed immediately. All source, DWARF, compiled-binary (`xen-syms-4.19.6`, `xen-syms-4.19.6~debug`, `xen-syms-4.22.0`, `xen-syms-4.22.0~debug`), and benign live XTF normal-use checks (`test-pv64-example`, `test-pv64-xsa-224`, `test-pv64-xsa-234`, and `test-pv64-x43-0034-02-norm`) were verified cleanly across both `xen43` and `xen44`.
- Note on release vs debug hypervisor console output: in `CONFIG_DEBUG=y` debug builds, `unmap_common()` emits both `gdprintk(XENLOG_INFO, "Could not find domain %d\n", dom)` and `domain_crash called from common/grant_table.c:1448`, whereas in the shipped Qubes release build (`# CONFIG_DEBUG is not set`) `gdprintk()` compiles to a no-op (`xen/include/xen/lib.h:98`) and `unmap_common.constprop.0.cold` logs `domain_crash called from common/grant_table.c:1448` (`:1450` in `r44`) before tail-calling `__domain_crash`.

## Deliverables in `R/XL-037N/` on `aws`
- `LAB.md` — `LAB X43-0034-02: blocked safety-policy` verdict, environment and kit-vs-Qubes differences, versions, KSM states, commands, verbatim DWARF and `objdump` excerpts, verbatim normal-use XTF output, and evidence tier.
- `logs/` — `capacity.log`, `host-info.log`, `baremetal-versions.log`, `xen43-vm-info.log`, `xen43-versions.log`, `xen43-baseline-xtf.log`, `xen43-info.log`, `xen43-dwarf.log`, `xen43-disasm.log`, `xen43-build.log`, `xen43-normal-xtf.log`, `xen43-dmesg.log`, `xen44-vm-info.log`, `xen44-info.log`, `xen44-dwarf.log`, `xen44-disasm.log`, `xen44-build.log`, `xen44-normal-xtf.log`, `xen44-dmesg.log`, `cleanup-check.log`.
- `scripts/` — `verify_preconditions.sh` (`bash -n` clean) and `x43-0034-02-norm/` (`Makefile`, `main.c` benign PV64 grant map/unmap/`unmap_and_replace` normal-use XTF test).
- `SUMMARY.md` — this summary and per-step model record.
- `STATUS` — `done: 0 reproduced, 0 not reproduced, 1 blocked`.

## Cleanup verification
Stopped both `xenlab` VMs created by this lane (`XL-037N-r43` and `XL-037N-r44`), deleting their disk overlays. Verified via `xenlab list --running`, `pgrep -af XL-037N`, and `/srv/e2e/XL-037N` on `aws` that zero `XL-037N` VMs, processes, or `/srv/e2e/XL-037N` directories remain. Bare-metal hosts `perf2bm` and `perf3bm` were queried read-only without taking locks or modifying packages.

## Per-step model record (from session transcript `out.jsonl`)
- Investigation (`XV-030/VERIFY.md`, `XV-030/VARIANTS.md`, `XF43-0034/FINDINGS.md`, `r43` grant-table and PV `mm.c` source review, `aws` lab capacity check, `XL-037N-r43` boot, baseline `test-pv64-example`, and initial `xen-syms-4.19.6` disassembly): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`)
- Refusal-fallback / safety-boundary handling and precondition + normal-use verification (removal of declined active crash/stack-leak PoC after provider safety stop, DWARF and release/debug disassembly verification on `XL-037N-r43` and `XL-037N-r44`, benign `test-pv64-x43-0034-02-norm` XTF runs, read-only `perf2bm`/`perf3bm` reference checks, VM teardown): `ai-gateway/gemini/gemini-4-carbon` (reasoning `high`)
- Deliverables (`LAB.md`, `SUMMARY.md`, `STATUS` internal lane notes): `ai-gateway/gemini/gemini-4-carbon` (reasoning `high`)
