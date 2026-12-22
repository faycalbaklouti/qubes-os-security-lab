# XL-035 Summary

## Outcome

- `X43-0013-01`: **reproduced** on `xen43` release (`Xen-4.19.6 x86_64 debug=n`, Qubes `r43` tree, `CONFIG_XENOPROF=y`, KSM off).
- Primary verification (1-vCPU PV64 domain + 1-vCPU HVM64 peer on separate pCPUs, `XEN_ARGS="guest_loglvl=none/warning"` matching Qubes OS 4.3.2 release guest loglevel): **3/3 fresh boots** (`XL-035-r43`, `XL-035-r43-r2`, `XL-035-r43-r3`) panicked in <= 1.0 s with `FATAL PAGE FAULT` at `0x0000000000000024` in `_rspin_lock+0x3/0x60` <- `free_domheap_pages+0x2ac/0x440` <- `grant_table.c#unmap_common_complete+0x1cb/0x420` (`d == NULL`, `offsetof(struct domain, page_alloc_lock) == 0x20`, `offsetof(rspinlock_t, recurse_cpu) == 0x4`).
- Additional peer variant (`XL-035-r43-pv2`, 1-vCPU PV64 peer, `tidx=0`): reproduced the identical fault in <= 1.5 s through `pv_hypercall+0x2e3/0x400`.
- Normal-use check (`logs/normal-use.log`): `test-pv64-example`, `test-hvm64-example`, and 3 x 100 serialized (`mode=0`) iterations across PV64 and HVM64 peers all passed with `SUCCESS` and zero faults.
- No fix was written (per brief). All 6 `xenlab` VMs started by this lane were stopped and removed (`xenlab list --running` shows 0 `XL-035*` VMs).

## Deliverables in `/srv/qubes-lab/runs/completion-20261212/XL-035/`

- `LAB.md`: full verdict, environment/version/KSM records, reproducible commands, verbatim crash/symbol/normal-use excerpts, evidence tier, and cleanup confirmation.
- `logs/`: `build-xtf.log`, `normal-use.log`, `symbols.log`, `run1-tidx1-hvm64.log`, `run1-serial.log`, `run2-tidx1-hvm64.log`, `run2-serial.log`, `run3-tidx1-hvm64.log`, `run3-serial.log`, `run4-defaultargs-pv64.log`, `run4-serial.log`, `run5-tidx1-pv64.log`, `run5-serial.log`, `run6-tidx0-pv64.log`, `run6-serial.log`.
- `scripts/`: `xtf/xenoprof-share/{Makefile,sync.h,main.c}`, `xtf/xenoprof-peer/{Makefile,main.c}`, `run_dom0_check.sh`, `run_trials.sh`, `run_pv_variant.sh`.
- `SUMMARY.md` and `STATUS`.

## Models used (from session transcript)

- Prior interrupted run `attempt-1` (session `01a299ca-67a2-7d61-a657-e7b59384f579`): stopped on refusal responses before creating any VM or writing any files in `R/XL-035/`.
- Current session (`01a29bac-ab96-7d91-94ed-db177961a38a`):
  - State inspection, `r43` source review (`xenoprof.c`, `arch/x86/mm.c`, `page_alloc.c`, `memory.c`, `grant_table.c`, `console.c`), initial `XL-035-r43` VM boot and baseline checks (assistant turns 1–16): `ai-gateway/gemini/gemini-4-neon` (xhigh).
  - Internal XTF test harness authoring (`sync.h`, `xenoprof-share`, `xenoprof-peer`, `run_dom0_check.sh`), build, and normal-use checks (assistant turns 18–29, after fallback from turn 17 error and one refusal retry on turn 25): `ai-gateway/gemini/gemini-4-carbon` (high).
  - Live concurrent reproduction Runs 1–6, `gdb` symbol resolution on `xen-syms-4.19.6`, VM cleanup verification, and internal lane notes (`LAB.md`, `SUMMARY.md`, `STATUS`) (assistant turns 31–final, after turn 30 fallback return): `ai-gateway/gemini/gemini-4-neon` (xhigh).
- No submitted patch, PR text, issue text, or user-facing documentation was written (only internal lab test code and internal lane deliverables).
