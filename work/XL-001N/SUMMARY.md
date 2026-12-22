# SUMMARY - Lane XL-001N

## Scope and outcomes
Tested Xen per-file review leads `X44-0003-01` and `X44-0003-02` (`R/XV-001B/VERIFY.md`, `R/XF44-0003/FINDINGS.md`, `xen/arch/x86/domain.c:1509,1543` in `r44` and `1414,1447` in `r43`) on `xenlab` without writing any fix code or queuing any public items.

- `LAB X44-0003-01: blocked safety-policy`: generating an active PV64 hypercall-continuation self-event trigger to install a partially demoted `PGT_partial` L4 table into hardware CR3 or crash Xen at `xen/arch/x86/mm.c:2814` (`BUG_ON`) is prohibited by defensive safety policy. Verified all `r44` (`4.22.0`) and `r43` (`4.19.6`) source invariants, compiled hypervisor configs (`CONFIG_PV=y`, `CONFIG_DEBUG is not set` in release) and symbol tables (`xen-syms-4.22.0.map`, `xen-syms-4.19.6.map`), Qubes OS 4.3.2 default reachability preconditions (`qubesvm.py` `virt_mode` default `pvh`/`hvm` with `vcpus=2`; `libxl_dm.c:2085` PV64 stubdom `max_vcpus=1`), and live `xenlab` benign 2-vCPU PV64 `VCPUOP_initialise` + `VCPUOP_up` normal-use execution (`test-pv64-x44-0003-norm`, `test-pv64-example`, `test-pv64-xsa-296`).
- `LAB X44-0003-02: reproduced`: confirmed 3/3 times on `xen44` release (`4.22.0`) and 1/1 time on `xen43` release (`4.19.6`) using bounded 3-call error-return XTF test `test-pv64-x44-0003-02`. Exercised both `ctrlreg[1]` failure branches (`!cr3_page` returning `-EINVAL` at `domain.c:1550` and `get_page_type_preemptible` returning `-EINVAL` on a writable guest page at `domain.c:1571`). After guest exit, `vcpu_destroy_pagetables()` released only `l4_third`, while `l4_first` and `l4_second` remained pinned on each destroyed domain (`--ps-d` zombie domains 4, 5, and 6 on `xen44`; domain 2 on `xen43`) with `dying=2, nr_pages=2` and exact matching `DomPage` MFNs carrying `caf=00000001, taf=8000000000000001` in `xl debug-keys q`. Normal-use 2-vCPU PV64 runs (`test-pv64-x44-0003-norm`) before and after tore down with zero leaked pages and zero zombie domains.

## Deliverables in `R/XL-001N/` on `aws`
- `LAB.md`: per-lead verdicts, environment and Qubes kit differences, versions, KSM states, exact reproduction and post-fix verification commands, verbatim console/dmesg traces, normal-use checks, and evidence tiers.
- `logs/`:
  - `x44-0003-norm-xen44.log`
  - `x44-0003-02-xen44-3runs.log`
  - `xenlab-dmesg-xen44.log`
  - `x44-0003-02-xen43.log`
  - `xenlab-dmesg-xen43.log`
  - `baremetal-perf2bm-readonly.log`
  - `cleanup.log`
- `scripts/`:
  - `run_x44_0003_checks.sh` (`bash -n` verified runner script for another lane to verify a fix)
  - `xtf/x44-0003-norm/{Makefile,main.c}`
  - `xtf/x44-0003-02/{Makefile,main.c}`
- `SUMMARY.md`: this summary and per-step model record.
- `STATUS`: `done: 1 reproduced, 0 not reproduced, 1 blocked` (written last).

## Lab cleanup
Stopped stale VM `XL-001N-r44-1` from the frozen prior attempt and stopped both VMs started during this run (`XL-001N-r44` and `XL-001N-r43`) via `xenlab stop`, deleting all overlay disks (`logs/cleanup.log`). Bare-metal host `perf2bm` was queried read-only (`rpm -q`, `xl info`, `/sys/kernel/mm/ksm/run`, `qubesvm.py`) without modifying any state.

## Per-step model record (from session transcripts)
- Frozen attempt 1 (`attempt-1/out.jsonl`, prior to settings hot-reload freeze; initial source reads and stale `XL-001N-r44-1` start): `ai-gateway-anthropic/claude-opus-5-5` (2 initial turns, declined/fallback), `ai-gateway/gemini/gemini-4-neon` (15 turns), and `ai-gateway/gemini/gemini-4-carbon` (9 turns).
- Resumed run (`out.jsonl`):
  - Stale VM cleanup (`XL-001N-r44-1`), `VERIFY.md`/`FINDINGS.md`/`VARIANTS.md` and `r44`/`r43` source analysis, `XL-001N-r44` boot, and baseline `test-pv64-example` + `test-pv64-xsa-296` verification: `ai-gateway/gemini/gemini-4-neon` (11 assistant turns).
  - Automatic retry fallback after `ai-gateway/gemini/gemini-4-neon` failure: `X44-0003-01` compiled/config/Qubes-default precondition verification, `x44-0003-norm` and `x44-0003-02` XTF test authoring and live runs on `XL-001N-r44` (3x + normal-use) and `XL-001N-r43` (1x + normal-use), VM teardown, and `LAB.md` / `SUMMARY.md` / `STATUS` authoring: `ai-gateway/gemini/gemini-4-carbon`.
