# Summary — Chunk X44-0039

Chunk: `X44-0039` | Tree: `r44` (`Xen 4.22.0` + `qubes-vmm-xen` `main` queue `4.22.0-1`) | Class: `G`
Files: `xen/arch/x86/hvm/intercept.c:1-339` (14 functions), `xen/arch/x86/hvm/io.c:1-562` (22 functions)

## Function Verdicts

- Total functions: `36`
- `clean`: `20`
- `lead`: `6` (`hvm_mmio_accept`, `hvm_find_io_handler`, `hvm_next_io_handler`, `relocate_portio_handler`, `g2m_portio_read`, `g2m_portio_write` — grouped into 4 distinct defects in `FINDINGS.md`)
- `unreachable`: `10` (`vpci_portio_accept`, `vpci_portio_read`, `vpci_portio_write`, `vpci_mmcfg_find`, `vpci_mmcfg_deny_access`, `vpci_mmcfg_decode_addr`, `vpci_mmcfg_accept`, `vpci_mmcfg_read`, `vpci_mmcfg_write`, `register_vpci_mmcfg_handler` — all restricted on x86 to PVH dom0 via `has_vpci(d)` / `emulation_flags_ok()` in `xen/arch/x86/domain.c:774-794` and `xsm_resource_setup_misc(XSM_PRIV)` in `physdev.c:530`)
- `not-built`: `0`

`ledger_check.py X44-0039 LEDGER.tsv`: `OK X44-0039 rows=36`

## Scope Reachability Check

`scope.tsv` marks both `intercept.c` and `io.c` as class `G` ("reached by every HVM or PVH qube"). This is accurate for `intercept.c` and the core emulation/PIO/g2m parts of `io.c`, with the refinement that the 10 vPCI port I/O (`vpci_portio_*`) and MMCFG (`vpci_mmcfg_*` / `register_vpci_mmcfg_handler`) functions in `io.c` are PVH dom0-only on x86 (unreachable by any untrusted HVM/PVH domU, stubdom, or driver domain because `emulation_flags_ok()` forbids `X86_EMU_VPCI` for domUs).

## Leads by Confidence

1. **High defect / High trigger (known, unpatched in `r44`, `r43`, and `dev-qubes`):**
   - `LEAD X44-0039-01` (`xen/arch/x86/hvm/intercept.c:35`, `hvm_mmio_accept`): returns `1` after `domain_crash()` when the last byte of a straddling MMIO access fails `check()`, allowing `hvm_process_io_intercept()` to dispatch out-of-window addresses to `vioapic_read()`/`vioapic_write()` and trigger a release-build Ring -1 NULL dereference panic. Duplicate of **XSA-549 / CVE-2026-142566** and tracker Advisory 45; still unpatched in `r44` (`4.22.0-1`), `r43` (`4.19.6-9`), and `dev-qubes`.

2. **High defect / Medium trigger (new concurrency race; latent OOB part noted earlier):**
   - `LEAD X44-0039-02` (`xen/arch/x86/hvm/intercept.c:253`, `hvm_next_io_handler` + `hvm_find_io_handler`): `hvm_next_io_handler()` pre-increments `d->arch.hvm.io_handler_count++` with no lock or memory barrier before callers write `handler->type` and `handler->ops`. Because `io_handler[]` is zeroed (`IOREQ_TYPE_PIO == 0`, `ops == NULL`), live PCI hotplug (`qvm-pci attach` -> `XEN_DOMCTL_assign_device` -> `msixtbl_init()`) onto a running HVM qube exposes an uninitialized slot to concurrent `hvm_find_io_handler()` PIO/MMIO readers, causing a Ring -1 NULL `ops->accept()` dereference host panic. Also uses `i == NR_IO_HANDLERS` instead of `>=` (latent OOB if ever exceeded; the latent `==` check alone was previously noted in `ENTRY-XEN-20261217`, while the live hotplug NULL `ops->accept` race is new). Present in `r44`, `r43`, and `dev-qubes`.

3. **High defect / Medium trigger (known upstream fix, unpatched in `r44` and `r43`):**
   - `LEAD X44-0039-03` (`xen/arch/x86/hvm/io.c:193`, `g2m_portio_read` + `g2m_portio_write`): returns `X86EMUL_RETRY` when a PV stubdom concurrently removes an I/O port mapping via `XEN_DOMCTL_ioport_mapping` between `g2m_portio_accept()` and `g2m_portio_read/write()`, causing `hvmemul_do_io()` (`emulate.c:452`) to hit `default: BUG()` and panic the host. Duplicate of **XSA-510 / CVE-2026-79602** (fixed in upstream `dev-qubes` commit `62aff07326`, tracked in `work/ENTRY-XEN-20261217/reviews.md:119`, still unpatched in `r44` `4.22.0-1` and `r43` `4.19.6-9`).

4. **Medium defect / High trigger for guest-local race, Low for latent `=` typo (not a host-crash/escape issue on release builds):**
   - `LEAD X44-0039-04` (`xen/arch/x86/hvm/intercept.c:308`, `relocate_portio_handler`): assigns `(handler->portio.size = size)` instead of comparing `==` (previously noted as latent in `docs/audits/entry-points-2026-12-17.md:189`), and runs unlocked from guest-callable `HVMOP_set_param(HVM_PARAM_ACPI_IOPORTS_LOCATION)` concurrently with `hvm_portio_accept()`/`handle_evt_io()`, enabling C shift UB (`data >>= 8 * addr` with `addr >= 4` at `pmtimer.c:197`) and guest-local ACPI port desynchronization. Present in `r44`, `r43`, and `dev-qubes`.

## Note on Non-Lead Observations

- `handle_pio()` (`xen/arch/x86/hvm/io.c:138`): `1u << (size * 8)` causes 32-bit shift UB when `size == 4` on the defensive `default:` error logging path right before `domain_crash()`. Not guest-reachable without another internal emulation status error; already fixed upstream in `dev-qubes` commit `2b3f56ab51`.

## Model Disclosure

- Source review, ledger generation, bug-class checklist, duplicate/variant checks, and summary: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), verified from session transcript (no refusal fallbacks triggered; no fix code or external submissions written).
