# Summary — Chunk X44-0040 (Lane XF44-0040)

- **Chunk:** `X44-0040` (`r44`, Xen 4.22.0 + Qubes queue, class `G`, 931 lines)
- **Files:** `xen/arch/x86/hvm/irq.c:1-808` (36 functions), `xen/arch/x86/hvm/mmio.c:1-123` (4 functions)
- **Gate check:** `ledger_check.py X44-0040 LEDGER.tsv` -> `OK X44-0040 rows=40`

## Counts

| Metric | Count |
|---|---:|
| Functions | 40 |
| `clean` | 17 |
| `lead` (functions / distinct leads) | 4 / 4 |
| `unreachable` | 19 |
| `not-built` | 0 |

## Leads by Confidence (Defect / Trigger under Qubes Defaults)

1. **`LEAD X44-0040-01`** (`xen/arch/x86/hvm/irq.c:96`, also `:131`; `defect: high`, `trigger under Qubes defaults: high`):
   `__hvm_pci_intx_assert()` and `__hvm_pci_intx_deassert()` guard `device <= 31 && intx <= 3` only with `ASSERT()` (compiled out in release builds), while `XEN_DOMCTL_bind_pt_irq` (`pt_irq_create_bind()` at `xen/drivers/passthrough/x86/hvm.c:442-443`) stores unchecked `uint8_t` `u.pci.device` and `u.pci.intx` from a driver-domain stub domain (`sys-net-dm`/`sys-usb-dm`). On IRQ softirq or guest EOI, `__test_and_set_bit`/`__test_and_clear_bit(device*4 + intx, &hvm_irq->pci_intx.i)` sets/clears arbitrary bits across `struct hvm_irq` (including `pci_link.route[]`, `dpci` pointer, `nr_gsis`, `gsi_assert_count[]`) and up to 32 bytes past the 128-byte heap allocation into adjacent Xen heap objects. Unfixed in `r43`, `r44`, and newest upstream `dev-qubes` (`119f9b8f47`).
2. **`LEAD X44-0040-02`** (`xen/arch/x86/hvm/irq.c:342`; `defect: high`, `trigger under Qubes defaults: medium`):
   `hvm_set_pci_link_route()` (`XEN_DMOP_set_pci_link_route`, reachable on dying domains via `rcu_lock_remote_domain_by_id` at `dm.c:355`) reads and mutates `hvm_irq->dpci` holding only `d->arch.hvm.irq_lock`, without `d->event_lock`. Concurrent teardown via `arch_pci_clean_pirqs()` (`xen/drivers/passthrough/x86/hvm.c:1048-1063`) clears `hvm_irq->dpci = NULL` and immediately calls `xfree()` without RCU under only `d->event_lock`, causing a UAF atomic bit write (`clear_bit`/`set_bit`) or NULL dereference. Unfixed in `r43`, `r44`, and newest upstream `dev-qubes` (`119f9b8f47`).
3. **`LEAD X44-0040-03`** (`xen/arch/x86/hvm/irq.c:458`; `defect: high`, `trigger under Qubes defaults: low`):
   `hvm_set_callback_via()` allows an HVM guest to switch `callback_via_type` away from `HVMIRQ_callback_vector` after mapping emulated GSIs via `PHYSDEVOP_map_pirq`, breaking the invariant documented in `xen/arch/x86/physdev.c:103-107` and causing a deterministic recursive `spin_lock(&d->arch.hvm.irq_lock)` self-deadlock on the host pCPU via `assert_gsi()` -> `send_guest_pirq()` -> `hvm_assert_evtchn_irq()` -> `hvm_set_callback_irq_level()`. Trigger rated `low` under Qubes defaults because `libxl` defaults `b_info->u.hvm.pirq` (`XEN_X86_EMU_USE_PIRQ`) to `false` on new HVM domains (`libxl_create.c:365`) and `qubes-core-admin/templates/libvirt/xen.xml` does not enable it. Unfixed in `r43`, `r44`, and newest upstream `dev-qubes` (`119f9b8f47`).
4. **`LEAD X44-0040-04`** (`xen/arch/x86/hvm/irq.c:462`; `defect: low`, `trigger under Qubes defaults: low`):
   `hvm_set_callback_via()` checks guest-supplied `gsi = (uint8_t)via` against `hvm_irq->nr_gsis` (48) and immediately indexes `hvm_irq->gsi_assert_count[gsi]++ == 0` with no `array_index_nospec()` or intervening lock, creating a 1-bit zero/non-zero Spectre v1 speculative branch over up to ~196 bytes past `struct hvm_irq` from HVM qubes. Unfixed in `r43`, `r44`, and newest upstream `dev-qubes` (`119f9b8f47`).

## Scope Note Correction (`scope.tsv`)

- `xen/arch/x86/hvm/mmio.c`: `scope.tsv` lists this file as reached by every HVM or PVH qube. Under Qubes OS defaults, `register_subpage_ro_handler()` (`hvm.c:708-709`) is never called because `subpage_ro_active()` is false unless opt-in `dbgp=xhci` is passed on the Xen command line (`xen/drivers/char/xhci-dbc.c:1226`). Even when enabled, only domains with a `p2m_mmio_direct` mapping to the DbC MFN (`share=yes`) reach `subpage_mmio_{read,write}`. All 4 functions in `mmio.c` are therefore `unreachable` under Qubes defaults (and were audited as clean even if enabled).

## Models Used (from Session Transcript)

- Source review, caller/input tracing, bug-class checklist, duplicate/r43/variant checks, and report drafting: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant messages in session transcript, no refusal fallbacks).
