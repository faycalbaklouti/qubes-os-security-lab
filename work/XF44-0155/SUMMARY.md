# Summary — XF44-0155 (Chunk X44-0155)

Chunk: `X44-0155` | Tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) | Class: `G` (`G08 passthrough and IOMMU`) | File: `xen/drivers/passthrough/amd/iommu_init.c:1501-1635` (135 lines).

## Function Counts
- Total functions: 8 (`built=yes` for all 8)
- `clean`: 1 (`amd_iommu_crash_shutdown`)
- `lead`: 2 (`amd_iommu_suspend`, `amd_iommu_resume`)
- `unreachable`: 5 (`amd_iommu_init_late`, `invalidate_all_domain_pages`, `_invalidate_all_devices`, `invalidate_all_devices`, `amd_iommu_quiesce`)
- `not-built`: 0
- Total leads in `FINDINGS.md`: 3 (`X44-0155-01` from `amd_iommu_suspend`; `X44-0155-02` and `X44-0155-03` from `amd_iommu_resume`)
- Gate check: `python3 /srv/lanes/xenwave/ledger_check.py X44-0155 LEDGER.tsv` -> `OK X44-0155 rows=8`

## Leads by Confidence

1. **`X44-0155-01`** (`xen/drivers/passthrough/amd/iommu_init.c:1582`, `amd_iommu_suspend`) — **defect: high**, **trigger under Qubes defaults: medium**
   - Unconditionally calls `amd_iommu_crash_shutdown()` -> `disable_iommu()` (`IommuEn = 0`), turning off AMD IOMMU DMA translation and interrupt remapping during ACPI S3 suspend and S5 poweroff even when `force_iommu` is set (`iommu=required` or `iommu_x2apic_enabled` via `xen/arch/x86/apic.c:845`). Intel VT-d (`vtd_suspend()`, `xen/drivers/passthrough/vtd/iommu.c:2978-2980`, commit `3890bbbfc3d4`) explicitly keeps translation enabled when `force_iommu` is set for security. Under Qubes OS, `xen_pcibk_pci_driver` has neither `.driver.pm` nor `.shutdown`: on S5 Linux does not clear `PCI_COMMAND_MASTER` (`drivers/pci/pci-driver.c:578-580`), and on S3 a compromised driver domain (`sys-net`/`sys-usb`) can leave `PCI_COMMAND_MASTER = 1` with `enable_cnt == 0` via `xen-pciback` `command_write()` (`conf_space_header.c:77-90`) so `pci_disable_enabled_device()` skips clearing bus mastering (or compromised device firmware can ignore `PCI_COMMAND_MASTER`), exposing host physical RAM to untranslated DMA before hardware sleep entry. Present in `r43`, `r44`, and upstream `4.23-unstable` (`119f9b8f47`).

2. **`X44-0155-02`** (`xen/drivers/passthrough/amd/iommu_init.c:1607`, `amd_iommu_resume`) — **defect: high**, **trigger under Qubes defaults: low** (dom0 S3 resume, not attacker-initiated; deterministic host hang on AMD x2APIC S3 resume)
   - `amd_iommu_resume()` is the only runtime caller of `enable_iommu()` (`iommu_init.c:854-918`). After boot, `iommu->msi.irq > 0` and on modern AMD x2APIC platforms (`opt_x2apic = true` default) `iommu->ctrl.int_cap_xt_en == 1`. `enable_iommu()` acquires non-recursive `spin_lock_irqsave(&iommu->lock, flags)` (`858`), acquires `desc->lock` (`880`, inverting `desc->lock` -> `iommu->lock`), and calls `set_x2apic_affinity(desc, NULL)` (`884`), which acquires `spin_lock_irqsave(&iommu->lock, flags)` again (`509`), causing a 100% deterministic self-deadlock on S3 resume. Also `disable_iommu(iommu)` at `1606` is a no-op because `amd_iommu_suspend()` already cleared `iommu->enabled = 0`. Introduced in commit `d9e49d1afe`, still present in `r43`, `r44`, and upstream `4.23-unstable` (`119f9b8f47`).

3. **`X44-0155-03`** (`xen/drivers/passthrough/amd/iommu_init.c:1607`, `amd_iommu_resume`) — **defect: high**, **trigger under Qubes defaults: low** (requires dom0 S3 resume and `int_cap_xt_en == 0` / `x2apic=0` or a fix for `X44-0155-02`)
   - `enable_iommu()` calls `set_iommu_command_buffer_control()`, `set_iommu_event_log_control()`, and `set_iommu_ppr_log_control()`, which zero hardware MMIO HEAD/TAIL registers without resetting software `iommu->cmd_buffer.tail`, `iommu->event_log.head`, or `iommu->ppr_log.head` (unlike `iommu_reset_log()` at `393` which sets `log->head = 0`). On S3 resume, if `cmd_buffer.tail == cmd_buffer.size - 16`, the first IOMMU command (`send_iommu_command()`, `iommu_cmd.c:34-45`) wraps `tail` to `0 == readl(HEAD)` while hardware `TAIL == 0` and hangs forever with IRQs disabled; otherwise hardware replays stale commands in `[0 .. cmd_buffer.tail)`. Non-zero `event_log.head` / `ppr_log.head` causes `iommu_read_log()` (`311-336`) to spin `1000` x `udelay(1)` (1 ms) in softirq tasklet context on every subsequent fault from a driver domain and drop fault visibility until overflow. Present in `r43`, `r44`, and upstream `4.23-unstable` (`119f9b8f47`).

## Reachability vs `scope.tsv`
- `scope.tsv` classifies `xen/drivers/passthrough/amd/iommu_init.c` as class `G` with reachability note `"PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device"`.
- That file-level classification comes from earlier functions in `iommu_init.c` (interrupt and event/PPR log handlers). Within chunk `X44-0155` (`1501-1635`), **none** of the 8 functions are directly callable by a qube, stub domain, or driver domain:
  - `amd_iommu_init_late` (`1502-1539`) is `__init` (boot-only, class BOOT).
  - `amd_iommu_quiesce` (`1620-1635`) and `amd_iommu_crash_shutdown` (`1587-1593`, crash path) are host reboot/kexec-crash paths (`CONFIG_KEXEC` is unset in Qubes `xen/.config`).
  - `amd_iommu_suspend`, `amd_iommu_resume`, `invalidate_all_domain_pages`, `_invalidate_all_devices`, and `invalidate_all_devices` are entered only through dom0's `XENPF_enter_acpi_sleep` hypercall (`xsm_platform_op(XSM_PRIV)` at `xen/arch/x86/platform_hypercall.c:254`).
- Even though entry is dom0-gated, `amd_iommu_suspend` and `amd_iommu_resume` remain relevant to the driver-domain threat model because routine dom0 S3/S5 transitions execute them while passed-through PCIe devices remain powered (`X44-0155-01`) or with prior guest-advanced ring pointers (`X44-0155-03`).

## Non-Security / Dom0-Only Bugs Noted
- `_invalidate_all_devices` (`1550-1573`, dom0 S3 resume fallback on legacy `!ia_sup` AMD IOMMUs): calls mutating `find_iommu_for_device(PCI_SBDF(seg, bdf))` across all `bdf < ivrs_bdf_entries` instead of reading `ivrs_mappings[bdf].iommu` (causing `find_iommu_for_device()` at `pci_amd_iommu.c:42-60` to shallow-copy function 0's `ivrs_mappings`, including `intremap_table` and `intremap_inuse` pointers, into missing functions `1..7` with `dte_requestor_id = bdf`), and flushes only `dte_requestor_id` rather than also `bdf` when both select and alias IVRS entries are valid.
- `invalidate_all_domain_pages` (`1541-1548`, legacy `!ia_sup` S3 resume): `for_each_domain(d)` skips system domain `dom_io` and quarantined devices' `pdev->arch.pseudo_domid` entries (`0x8000..0xffff`), leaving an XSA-442 TLB-flush gap on `!ia_sup` hardware.
- `amd_iommu_init_late` (`1509-1536`, `__init` boot-only): if `iterate_ivrs_mappings(amd_iommu_setup_device_table)` fails (`1510`), it still enters `for_each_amd_iommu` (`1512`) and registers IRQs before calling `amd_iommu_init_cleanup()` (`1536`), which frees `struct amd_iommu` without releasing/destroying registered IRQs.

## Model Record (from lane transcript `out.jsonl`)
- All steps (metadata inspection, source-order function audit, caller/callee tracing, bug-class checklist, XSA/upstream/tracker duplicate checks, Qubes default verification, variant search, and report writing): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- Refusal fallbacks triggered: none (`out.jsonl` shows 100% of assistant messages from `ai-gateway/gemini/gemini-4-neon`).
- Code written: none (source review only; no patches, PoCs, or exploit code written).
