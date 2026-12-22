# XL-057 summary

Live-lab verification of `XV-015S` `needs-lab` leads `X44-0137-02` (`xen/include/xen/mm.h:606` in `r44`, `:595` in `r43`, `accumulate_tlbflush()` called from `populate_physmap()`) and `X44-0138-04` (`xen/arch/x86/hvm/dm.c:307` in `r44`, `:306` in `r43`, `inject_event()`). No fix code was written, no items were queued in `JUDGE-QUEUE`, and all `xenlab` VMs started by this lane were stopped and cleaned up.

## Results

| Lead | Verdict | Summary |
|---|---|---|
| `X44-0137-02` | `reproduced` | Reproduced 3/3 on both `xen44` (`r44`, Xen 4.22.0-1 release) and `xen43` (`r43`, Xen 4.19.6-9 release) with read-only diagnostic counters, benign PV64 ballooning (`xl057-balloon`), and `objdump` verification on `xen-syms` and shipped `xen-hypervisor-4.19.6-9.fc41.x86_64`. Across `557,056` deferred `populate_physmap()` page allocations per tree (`489,704` with `u.free.need_tlbflush == 1` pre-reset on `xen44`; `489,933` on `xen43`), `init_free_page_fields()` cleared `u.free.need_tlbflush` to `0` (`post_init_need=0`), all `557,056` `accumulate_tlbflush()` calls saw `0`, and `populate_physmap()` ran `filtered_flush_tlb_mask()` `0` times (`pop_def_flushes=0`), while post-creation normal allocations flushed normally (`1,121` flushes / `12` active cross-CPU shootdowns on `xen44`; `862` / `11` on `xen43`). Same underlying defect as `X44-0134-01` (`R/XL-014/LAB.md`). |
| `X44-0138-04` | `blocked` | Active Spectre v1 hypervisor-heap cache-timing probe omitted under defensive-only / safety-policy rules so evidence tiers remain distinct. Binary disassembly across `xen-syms-4.22.0{,~debug}`, `xen-syms-4.19.6{,~debug}`, and shipped `/boot/xen-4.19.6.gz` (`xen-hypervisor-4.19.6-9.fc41.x86_64` on `perf2bm`/`amd1bm`) confirms `inject_event()` loads `d->vcpu[data->vcpuid]` (`mov (%rdx,%rax,8),%rdx`) and executes `lock cmpxchg` without `domain_vcpu()` / `array_index_nospec()` (`sbb`/`and` mask) or `lfence`. Live XTF tests (`xl057-dmop`) verified PV64-stubdom -> HVM64 reachability (`xc_domain_set_target`), self/unlinked rejection (`-ESRCH`/`-EPERM`), out-of-bounds `-EINVAL` checks, and live `#BP` normal-use 3/3 across `xen44` and `xen43` release and debug (`12/12` runs). |

## Duplicate and Cleanup Checks

- **Duplicate check:** Searched `/srv/qubes-lab/tracker/docs/submissions.md` and `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/{items,claimed,done,held}/` on `aws` for `X44-0137-02`, `X44-0138-04`, `X44-0134-01`, `XSA-511`, `xsa511`, `MEMF_no_tlbflush`, and `inject_event`: no existing upstream submissions or queue items cover either lead. Within the Xen wave, `X44-0137-02` is the `accumulate_tlbflush()` side of `X44-0134-01` (verified in `R/XL-014/LAB.md`, per `R/XV-014/VERIFY.md`).
- **Lab cleanup:** Stopped `XL-057-r44` and `XL-057-r43` with `xenlab stop`; confirmed both `disk.qcow2` overlays were deleted, archived `serial-XL-057-r44.log` and `serial-XL-057-r43.log` in `logs/`, confirmed zero running `XL-057` VMs or processes on `aws` (`logs/04-cleanup.log`), and touched no state or locks on `perf2bm`, `perf3bm`, or `amd1bm`.

## Deliverables in `R/XL-057/`

- `LAB.md`: verdicts, environments, versions, KSM states, reproduction and fix-verification commands, verbatim decisive lines, normal-use checks, and evidence tiers.
- `scripts/inspect_syms.py`: `xen-syms` symbol and disassembly extractor.
- `scripts/x44-0137-02/`: `xl057-tlb-diag-r44.patch`, `xl057-tlb-diag-r43.patch`, `xl057-balloon/` (`Makefile`, `info.json`, `main.c`), and `run-x44-0137-02.sh`.
- `scripts/x44-0138-04/`: `set_target.c`, `xl057-dmop/` (`Makefile`, `info.json`, `main.c`), and `run-x44-0138-04.sh`.
- `logs/`: `00-host-and-boot.log`, `01-baremetal-readonly.log`, `01-codegen-xen44.log`, `01-codegen-xen43.log`, `02-x44-0138-04-xen{44,43}-{release,debug}.log`, `03-x44-0137-02-xen{44,43}-release-{build,live}.log`, `04-cleanup.log`, and `serial-XL-057-r{44,43}.log`.
- `STATUS`: `done: 1 reproduced, 0 not reproduced, 1 blocked`.

## Models Used (from `/srv/lanes/XL-057/out.jsonl` and `attempt-1/out.jsonl`)

- Prior interrupted attempt (`attempt-1/out.jsonl`, exited idle before creating `R/XL-057/` or starting any lab VMs): `ai-gateway/gemini/gemini-4-neon`, `anthropic/claude-opus-5-5`, `ai-gateway/gemini/gemini-4-carbon`, `ai-gateway-anthropic/claude-opus-5-5`.
- Initial discovery and verifier/finder inspection (`out.jsonl`): `ai-gateway/gemini/gemini-4-neon` (before retry fallback) and `ai-gateway/gemini/gemini-4-carbon`.
- Binary disassembly (`xen-syms` and read-only shipped `/boot/xen-4.19.6.gz`), XTF and diagnostic counter harness authoring, live `xen44`/`xen43` test execution, VM cleanup, and `LAB.md` / `SUMMARY.md` / `STATUS` (`out.jsonl`): `ai-gateway/gemini/gemini-4-carbon` (including one refusal-fallback retry on `ai-gateway/gemini/gemini-4-carbon` thinking high).
