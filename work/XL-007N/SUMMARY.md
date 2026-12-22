# SUMMARY — Lane XL-007N

## Scope and outcome
Evaluated Xen per-file review leads `X44-0039-02` (`xen/arch/x86/hvm/intercept.c:253`, `hvm_next_io_handler()` / `msixtbl_init()` lockless handler publication order) and `X44-0040-02` (`xen/arch/x86/hvm/irq.c:342`, `hvm_set_pci_link_route()` `hvm_irq->dpci` dereference under `irq_lock` racing with `arch_pci_clean_pirqs()` `xfree()` under `event_lock`). No fixes were written and no public items were queued.

- `X44-0039-02`: `LAB X44-0039-02: blocked safety-policy` — generating an active live PCI hot-attach + guest PIO/MMIO race harness to trigger a ring-0 hypervisor NULL-pointer page fault is prohibited by model safety policy. Verified all source and compiled-binary preconditions across `xen44` (`4.22.0` release and debug) and `xen43` (`4.19.6` release), including a second MMIO NULL-`ops` sub-window (`movb $0x1, 0x18(%rax)` before `mov %rdx, 0x10(%rax)` in `msixtbl_init()`), and ran benign XTF HVM64/PV64 normal-use and passive VT-d capability checks.
- `X44-0040-02`: `LAB X44-0040-02: blocked safety-policy` — generating an active concurrent stubdom `XEN_DMOP_set_pci_link_route` + `domain_kill()` race harness to trigger hypervisor heap use-after-free writes or a ring-0 NULL-pointer crash is prohibited by model safety policy. Verified all source and compiled-binary preconditions across `xen44` (release and debug) and `xen43` (release), confirming disjoint locks (`irq_lock` vs `event_lock`), lack of `is_dying` check in `dm_op()`, non-RCU `xfree()` with `0xAA` TLSF poisoning (`CONFIG_XMEM_POOL_POISON`), and compiled reloads of `0x38(%rbp)` (`hvm_irq->dpci`) causing a ring-0 fault at `0x308..0x30b` when zeroed mid-function, plus benign XTF normal-use and passive VT-d INTx checks.

## Deliverables in `R/XL-007N/` on `aws`
- `LAB.md` — structured per-lead lab records, versions, KSM state, commands, verbatim `objdump`/DWARF/`xl dmesg`/XTF lines, normal-use checks, and evidence tiers.
- `logs/` — `xen44-xenlab.log`, `xen44-debug-xenlab.log`, `xen43-xenlab.log`, `xen44-syms-preconditions.log`, `xen43-syms-preconditions.log`, `xen44-vtd-passive-and-objdump.log`, `xen43-objdump.log`.
- `scripts/` — `verify_xenlab_preconditions.sh`, `verify_vtd_passive.sh` (benign verification and normal-use scripts, `bash -n` clean).
- `SUMMARY.md` — this summary and per-step model disclosure.
- `STATUS` — `done: 0 reproduced, 0 not reproduced, 2 blocked`.

## Cleanup verification
All temporary `xenlab` VMs (`XL-007N-r44`, `XL-007N-r44dbg`, `XL-007N-r43`, `XL-007N-r43obj`) and the passive VT-d QEMU overlay (`/tmp/xl007n-vms/vtd-r44`) on `aws` were stopped and their overlay disks deleted. Bare-metal host `perf2bm` was queried read-only (`rpm -q`, `xl info`, `/sys/kernel/mm/ksm/run`) without modification.

## Per-step model record (from session transcript)
- Investigation (`XV-005/VERIFY.md`, `XF44-0039/FINDINGS.md`, `XF44-0040/FINDINGS.md`, `r44`/`r43` source audit, safety-boundary evaluation): `ai-gateway/gemini/gemini-4-neon`
- Lab verification (benign `xenlab` boots on `xen44` release/debug and `xen43` release, passive Intel VT-d boot, XTF `test-hvm64-example`/`test-pv64-example` normal-use runs, GDB DWARF and `objdump -d` extraction, VM teardown): `ai-gateway/gemini/gemini-4-neon`
- Post-fallback verification (`xmalloc_tlsf.c` heap-poison verification, benign script archival in `scripts/`, cleanup audit): `ai-gateway/gemini/gemini-4-carbon` (automatic retry fallback after `ai-gateway/gemini/gemini-4-neon` failure)
- Deliverable authoring (`LAB.md`, `SUMMARY.md`, `STATUS` internal lane notes): `ai-gateway/gemini/gemini-4-carbon`
