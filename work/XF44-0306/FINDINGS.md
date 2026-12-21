# Findings for X44-0306 (`xen/drivers/char/xhci-dbc.c`)

All 56 functions of `xen/drivers/char/xhci-dbc.c` in tree `r44` (Xen 4.22.0 + qubes-vmm-xen `main` queue) were reviewed against the Qubes OS threat model and checklist items a-l. Under Qubes OS defaults (`console=none`, no `dbgp=xhci` boot option), `xhci_dbc_uart_init()` returns at line 1429 without registering `dbc_uart_driver`. When Xen is booted with opt-in `console=xhci dbgp=xhci,share=yes` and the xHCI PCI device is assigned to an HVM driver domain (`sys-usb`), `sys-usb` receives both direct R/W P2M/IOMMU identity mappings to Xen's `dbc_dma_bufs` (`iommu_add_extra_reserved_device_memory` -> `iommu_identity_mapping` -> `p2m_add_identity_entry(..., p2m_access_rw)`) and control over non-DbC xHCI MMIO registers and PCI power/reset state. Three of the defects below (LEADS 01, 02, and 05) can also hang or crash Xen even under `share=hwdom` or `share=no` (dom0-only `code-note` impact).

## LEAD X44-0306-01 | xen/drivers/char/xhci-dbc.c:694 | dbc_pop_events calls printk (dbc_alert) while holding non-recursive port->tx_lock, causing deterministic self-deadlock

- **Category:** opt-in driver-domain DoS (`share=yes`) and `code-note` (also affects dom0-only `share=hwdom`/`share=no` on malformed hardware TRB events)
- **Path:**
  1. Boot with `console=xhci dbgp=xhci` (plus `,share=yes` for driver-domain reachability): `xhci_dbc_uart_init()` (`xhci-dbc.c:1443-1448`) registers `dbc_dma_bufs` as extra reserved device memory for `uart->dbc.sbdf` and registers `dbc_uart_driver` on `SERHND_XHCI`. `console_init_preirq()` (`xen/drivers/char/console.c:1103-1105`) sets `sercon_handle = SERHND_XHCI | ...`, and `dbc_uart_init_postirq()` (`xhci-dbc.c:1204-1205`) starts the 100 us `dbc_uart_poll()` timer.
  2. When the xHCI device is assigned to `sys-usb` under `share=yes`, `intel_iommu_assign_device()` (`xen/drivers/passthrough/vtd/iommu.c:2901`) or `amd_iommu_reserve_domain_unity_map()` (`xen/drivers/passthrough/amd/iommu_map.c:667`) calls `iommu_identity_mapping(d, p2m_access_rw, ...)` -> `set_identity_p2m_entry()` -> `p2m_add_identity_entry()` (`xen/arch/x86/mm/p2m.c:1266`), mapping `dbc_dma_bufs` (including `evt_trb[]`) R/W into `sys-usb`.
  3. On any 100 us poll (`dbc_uart_poll()`, `xhci-dbc.c:1175-1177`) or any Xen `printk()` (`serial_puts()`, `xen/drivers/char/serial.c:211` -> `dbc_uart_putc()` / `dbc_uart_flush()`), Xen acquires the non-recursive spinlock `port->tx_lock` (`xen/include/xen/serial.h:59`) with local IRQs disabled and calls `dbc_ensure_running()` (`xhci-dbc.c:1039`) -> `dbc_pop_events()` (`xhci-dbc.c:657`).
  4. When an event TRB has type `XHCI_TRB_TFRE` and `event_ptr` falls outside both `[tr->dma, tr->dma + DBC_TRB_RING_BYTES)` and `[ir->dma, ir->dma + DBC_TRB_RING_BYTES)`, `dbc_pop_events()` executes `dbc_alert(...)` at `xhci-dbc.c:694`.
  5. `dbc_alert` expands to `printk("dbc alert: " __VA_ARGS__)` (`xhci-dbc.c:78`), which calls `vprintk_common()` (`console.c:1002`) -> `rspin_lock(&console_lock)` -> `printk_prefix_check()` (uses `XENLOG_DEFAULT = 2 < XENLOG_LOWER_THRESHOLD = 3`, so always prints) -> `__putstr()` -> `console_send()` -> `console_serial_puts()` (`console.c:529`) -> `serial_puts(sercon_handle, ...)` (`serial.c:211`) -> `spin_lock_irqsave(&port->tx_lock, flags)` on the exact same `port->tx_lock` already held by the current CPU.
- **What goes wrong (code):**
  ```c
  /* xhci-dbc.c:78 */
  #define dbc_alert(...) printk("dbc alert: " __VA_ARGS__)

  /* xhci-dbc.c:678-695 */
  case XHCI_TRB_TFRE:
      event_ptr = xhci_trb_tfre_ptr(event);
      if ( event_ptr - tr->dma < DBC_TRB_RING_BYTES )
      ...
      else if ( event_ptr - ir->dma < DBC_TRB_RING_BYTES )
      ...
      else
          dbc_alert("event: TRB 0x%lx not found in any ring\n",
                    event_ptr);
      break;
  ```
  Because `port->tx_lock` is a non-recursive `spinlock_t` and `sercon_handle` routes `printk()` synchronously back into `serial_puts(SERHND_XHCI, ...)`, executing `dbc_alert()` inside `dbc_pop_events()` immediately self-deadlocks the calling CPU with local IRQs disabled. Any other CPU calling `printk()` subsequently stalls on `console_lock` or `port->tx_lock`, freezing the host until an NMI watchdog panic. (Upstream commit `9fafd46515` explicitly avoided adding `printk()` inside `dbc_ensure_running()` to prevent console recursion, but missed this pre-existing `dbc_alert()` call in `dbc_pop_events()`.)
- **Preconditions (with Qubes defaults):**
  - `CONFIG_XHCI=y` (enabled by default in Qubes `xen/.config`).
  - Xen boot parameters `console=xhci` and `dbgp=xhci`: **off by default** in Qubes (`console=none`, no `dbgp=`).
  - For driver-domain triggering: `share=yes` (`XHCI_SHARE_ANY`, **off by default**; default when `dbgp=xhci` is specified is `share=hwdom`, and `share=yes` is documented not security supported in `docs/misc/xen-command-line.pandoc:748-754`) plus PCI passthrough of that xHCI controller to `sys-usb`.
  - Without `share=yes`, any unexpected/malformed Transfer Event TRB from hardware or controller reset triggers the same self-deadlock.
- **Decisive observation for a lab test:** With `console=xhci dbgp=xhci,share=yes` and the xHCI controller assigned to a test driver domain, observing whether an out-of-range Transfer Event TRB (`XHCI_TRB_TFRE`, matching cycle bit, `params = 0`) in `dbc_dma_bufs.evt_trb` causes CPU 0 to hang inside `serial_puts` -> `_spin_lock_irqsave(&port->tx_lock)` called recursively from `dbc_pop_events` -> `printk`.
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47`): unchanged since initial import `791f216361` and RX addition `d88e2aa4ea`; still calls `dbc_alert()` at `xhci-dbc.c:694`.
  - `xsa-history.tsv`: no XSAs recorded for `xen/drivers/char/xhci-dbc.c`.
  - `/srv/qubes-lab/tracker`: no prior finding or note mentioning `dbc_pop_events` or `dbc_alert`.
- **Other tree (`r43`):** Same defect at `xen/drivers/char/xhci-dbc.c:701` (`#define dbc_alert` at line 76).
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/char/xhci-dbc.c:dbc_pop_events`: top hits are internal `xhci-dbc.c` helpers (`dbc_rx_trb`, `dbc_flush`, `dbc_push_trb`, `dbc_enqueue_in`, `dbc_init_dbc`, `dbc_getc`, `dbc_enable_dbc`); none call `printk()` under `port->tx_lock`. (`dbc_uart_resume` prints warnings while `console_steal` is active and `dbc->suspended == true`.)
  - `xenidx.py query "serial driver calling printk while holding tx_lock"`: checked `xen/drivers/char/ehci-dbgp.c:dbgp_printk` (`:367`), which avoids this bug by compiling `dbgp_printk` to a no-op unless `DBGP_DEBUG` is defined.
- **Ratings:**
  - `defect: high` — deterministic single-event self-deadlock on non-recursive `port->tx_lock` with local IRQs disabled, hanging the host until watchdog panic.
  - `trigger under Qubes defaults: low` — Qubes boots with `console=none` and no `dbgp=xhci`; driver-domain triggering additionally requires opt-in `share=yes` (documented not security supported) and xHCI passthrough to `sys-usb`.
  - `confidence: high` — full call chain verified in `xhci-dbc.c`, `serial.c`, `serial.h`, and `console.c`, including default `XENLOG_DEFAULT < XENLOG_LOWER_THRESHOLD`.

## LEAD X44-0306-02 | xen/drivers/char/xhci-dbc.c:405 | xhci_find_dbc walks xHCI extended capabilities without BAR size bounds checks, causing out-of-bounds fixmap reads and hypervisor page faults

- **Category:** memory-safety (`code-note`, also runtime-reachable under opt-in `share=yes` / `share=hwdom` and S3 resume)
- **Path:**
  1. At boot, `dbc_init_xhc()` (`xhci-dbc.c:355-368`) computes `xhc_mmio_size` from BAR0/BAR1 and maps only `xhc_mmio_size >> PAGE_SHIFT` pages into `[FIX_XHCI_END - nr_pages + 1, FIX_XHCI_END]` via `dbc_sys_map_xhc()` (`xhci-dbc.c:267-287`). `xhc_mmio_size` is discarded and not stored in `struct dbc`.
  2. At runtime, whenever `dbc->share != XHCI_SHARE_NONE` and `!(readl(&reg->ctrl) & (1U << DBC_CTRL_DCE))` (e.g., after an xHCI controller reset), `dbc_ensure_running()` (`xhci-dbc.c:1016-1018`) calls `dbc_init_dbc()` (`xhci-dbc.c:898`) -> `xhci_find_dbc()` (`xhci-dbc.c:385`). `dbc_uart_resume()` (`xhci-dbc.c:1307`) also calls `dbc_init_dbc()` -> `xhci_find_dbc()` on S3 resume.
  3. `xhci_find_dbc()` reads `next = readl(hccp1) >> 16` (`xhci-dbc.c:401`) and walks `xcap += next; xcap_val = readl(xcap);` (`xhci-dbc.c:403-409`) for up to `ttl = 48` iterations with zero bounds checks against `xhc_mmio_size` or `MAX_XHCI_PAGES * PAGE_SIZE`, and never checks that the resulting `struct dbc_reg` (64 bytes) fits within the mapped BAR.
- **What goes wrong (code):**
  ```c
  /* xhci-dbc.c:401-415 */
  next = readl(hccp1) >> 16;

  while ( id != DBC_ID && next && ttl-- )
  {
      xcap += next;
      xcap_val = readl(xcap);
      id = xcap_val & 0xFF;
      next = (xcap_val & 0xFF00) >> 8;
  }

  if ( id != DBC_ID )
      return NULL;

  dbc->xhc_dbc_offset = (uint64_t)xcap - (uint64_t)mmio;
  return (struct dbc_reg __iomem *)xcap;
  ```
  `next` starts as a 16-bit dword offset (up to `0xFFFF * 4 = 262,140` bytes, ~64 pages) and can advance up to 47 additional steps of `0xFF * 4 = 1,020` bytes (total up to `310,080` bytes, ~76 pages). On typical xHCI controllers with a 64 KiB BAR0 (16 pages mapped), if `readl(hccp1)` returns `0xFFFFFFFF` (because the device is in D3hot/D3cold, undergoing PCI FLR, has `PCI_COMMAND_MEMORY` disabled concurrently by `sys-usb` under `share=yes` or dom0 under `share=hwdom`, or during S3 resume before power stabilizes), `xcap += 0xFFFF` jumps 48 pages past the mapped BAR into unmapped fixmap slots (`FIX_XHCI_BEGIN..FIX_XHCI_END - nr_pages`), causing an unrecoverable Xen hypervisor `#PF` crash at `readl(xcap)`. Even for a 256 KiB BAR0 (64 pages), the second loop iteration crosses page 64 into unmapped fixmap memory.
  - **Related boot-only memory-safety siblings in this file (`code-note`):**
    - `dbc_sys_map_xhc()` (`xhci-dbc.c:271-286`) checks `size > MAX_XHCI_PAGES * PAGE_SIZE`, then shifts `size >>= PAGE_SHIFT`; if `size < PAGE_SIZE` (e.g., `bar_size == 0` -> `xhc_mmio_size == 0`, or all-1s `bar_size` -> `xhc_mmio_size == 0x10`), it maps 0 pages and still returns non-NULL `fix_to_virt(FIX_XHCI_END)`, faulting in `xhci_find_dbc()`.
    - Boot-only `dbc_reset_debug_port()` (`xhci-dbc.c:824-844`) performs the identical unbounded `xcap += next` walk (`readl(xcap)` and `readl(xcap + 2)`), and `dbc_do_reset_debug_port()` (`xhci-dbc.c:789-799`) writes `ops_reg + 0x100 + i * 4` without checking BAR bounds or `port_offset == 0` (`id--` underflows to `UINT_MAX`).
- **Preconditions (with Qubes defaults):**
  - `CONFIG_XHCI=y` (default in Qubes).
  - Xen boot parameters `console=xhci` and `dbgp=xhci` (**off by default** in Qubes).
  - Runtime triggering requires `share=hwdom` (default when `dbgp=xhci` is set, dom0-only) or `share=yes` (opt-in, not security supported, with xHCI assigned to `sys-usb`) and an xHCI BAR0 <= 256 KiB where MMIO reads return `0xFFFFFFFF` during `dbc_init_dbc()`.
- **Decisive observation for a lab test:** On a host with `console=xhci dbgp=xhci,share=yes` (or `share=hwdom`) and a 64 KiB xHCI BAR0, checking whether triggering a controller reset (`DCE=0`) concurrently with PCI D3/FLR or `PCI_COMMAND_MEMORY=0` causes a hypervisor `#PF` at `xhci_find_dbc` (`readl(xcap)` at `mmio + 0x3fffc`).
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47`): commit `769263b124` removed a `const` cast in `xhci_find_dbc()`, but left `xcap += next` completely unchecked and `xhc_mmio_size` unsaved.
  - `xsa-history.tsv`: no XSAs for `xen/drivers/char/xhci-dbc.c`.
  - `/srv/qubes-lab/tracker`: no prior report of unbounded `xhci_find_dbc` traversal.
- **Other tree (`r43`):** Same defect at `xen/drivers/char/xhci-dbc.c:405` (and boot-only `dbc_reset_debug_port` at `:831`).
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/char/xhci-dbc.c:xhci_find_dbc`: matched `dbc_reset_debug_port` (same bug, boot-only, noted above) and `ehci-dbgp.c:__find_dbgp` (PCI config space capability walk bounded by PCI 256-byte config space via `pci_find_next_cap`).
  - `xenidx.py query "walk PCI or MMIO capability list pointer offset without size bounds check"`: `pci_find_next_cap_ttl` and `vpci_init_ext_capability_list` bound offsets to PCI config space (`< 0x40` / `>= PCI_CFG_SPACE_EXP_SIZE`).
- **Ratings:**
  - `defect: high` — clear out-of-bounds hypervisor MMIO/fixmap read causing immediate Xen `#PF` crash when MMIO returns `0xFFFFFFFF`.
  - `trigger under Qubes defaults: low` — requires non-default `console=xhci dbgp=xhci`; guest trigger also requires opt-in `share=yes` and xHCI passthrough to `sys-usb`.
  - `confidence: high` — verified fixmap sizing (`MAX_XHCI_PAGES = 256`, only `xhc_mmio_size >> 12` pages mapped in `dbc_sys_map_xhc`) and exact offset arithmetic in `xhci_find_dbc`.

## LEAD X44-0306-03 | xen/drivers/char/xhci-dbc.c:673 | dbc_pop_events loops without an iteration bound and double-fetches DMA/guest-writable evt_trb under port->tx_lock with IRQs disabled

- **Category:** opt-in driver-domain DoS (`share=yes`)
- **Path:**
  1. Boot with `console=xhci dbgp=xhci,share=yes` and assign the xHCI controller to `sys-usb`. `dbc_dma_bufs.evt_trb[]` is mapped R/W into `sys-usb` via `iommu_add_extra_reserved_device_memory()` (`xhci-dbc.c:1443`) -> `iommu_identity_mapping(d, p2m_access_rw, ...)` -> `p2m_add_identity_entry()` (`p2m.c:1266`).
  2. Every 100 us (`dbc_uart_poll()`, `xhci-dbc.c:1175-1177`) or on any `printk()` (`serial_puts()` -> `dbc_uart_putc()` / `dbc_uart_flush()`), Xen holds `port->tx_lock` with local IRQs disabled and calls `dbc_ensure_running()` (`:1039`) -> `dbc_pop_events()` (`:657`).
  3. `dbc_pop_events()` loops `while ( xhci_trb_cyc(event) == er->cyc )` (`xhci-dbc.c:673-712`) with no maximum iteration limit and reads `event->ctrl`, `event->params`, and `event->status` directly from `er->trb[er->deq]` multiple times per iteration (lines 673, 675, 678, 691, 692, 693) without copying the TRB to a local variable.
- **What goes wrong (code):**
  ```c
  /* xhci-dbc.c:673-712 */
  while ( xhci_trb_cyc(event) == er->cyc )
  {
      switch (xhci_trb_type(event))
      {
      case XHCI_TRB_TFRE:
          event_ptr = xhci_trb_tfre_ptr(event);
          ...
          else if ( event_ptr - ir->dma < DBC_TRB_RING_BYTES )
          {
              trb_idx = (event_ptr - ir->dma) >> XHCI_TRB_SHIFT;
              if ( xhci_trb_tfre_cc(event) == XHCI_TRB_CC_SUCCESS ||
                   xhci_trb_tfre_cc(event) == XHCI_TRB_CC_SHORT_PACKET )
                  dbc_rx_trb(dbc, &ir->trb[trb_idx], xhci_trb_tfre_len(event));
              ir->deq = (trb_idx + 1) & (DBC_TRB_RING_CAP - 1);
          }
          ...
      }

      er->cyc = (er->deq == DBC_TRB_RING_CAP - 1) ? er->cyc ^ 1 : er->cyc;
      er->deq = (er->deq + 1) & (DBC_TRB_RING_CAP - 1);
      event = &er->trb[er->deq];
  }
  ```
  Although `er->cyc` flips on each 4096-entry wrap, if `sys-usb` runs a vCPU concurrently updating `evt_trb[]` cycle bits ahead of `er->deq` (or toggling them in phase), `dbc_pop_events()` never exits the `while` loop, hanging the host CPU in timer/printk context with `port->tx_lock` held and local IRQs disabled until the NMI watchdog fires. Additionally, reading `event->status` three separate times (`xhci_trb_tfre_cc` twice and `xhci_trb_tfre_len` once) and `event->ctrl` twice (`xhci_trb_cyc`, `xhci_trb_type`) directly from shared DMA memory allows concurrent mutation between checks and use.
- **Preconditions (with Qubes defaults):**
  - `CONFIG_XHCI=y` (default in Qubes).
  - `console=xhci dbgp=xhci,share=yes` (**off by default** in Qubes; `share=yes` is documented not security supported at `docs/misc/xen-command-line.pandoc:748-754`) and PCI passthrough of that xHCI controller to `sys-usb`.
- **Decisive observation for a lab test:** Under `console=xhci dbgp=xhci,share=yes` with `sys-usb` owning the xHCI controller, verifying whether continuous cycle-bit updates in `dbc_dma_bufs.evt_trb` keep `dbc_pop_events()` spinning past `DBC_TRB_RING_CAP` iterations and trigger a Xen CPU stall / watchdog timeout.
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47`): unchanged; no iteration limit and no local snapshot of `*event`.
  - `xsa-history.tsv`: no XSAs for `xen/drivers/char/xhci-dbc.c`.
  - `/srv/qubes-lab/tracker`: no prior report for `dbc_pop_events`.
- **Other tree (`r43`):** Same defect at `xen/drivers/char/xhci-dbc.c:677-716`.
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/char/xhci-dbc.c:dbc_pop_events`: checked `dbc_uart_poll()` (`:1185`), whose `while ( dbc_work_ring_size(&dbc->dbc_iwork) )` loop can similarly be kept busy if another CPU calls `dbc_pop_events()` while `sys-usb` continuously injects RX events.
- **Ratings:**
  - `defect: medium` — unbounded busy loop in IRQ-disabled timer/printk context causing host CPU lockup / watchdog panic, plus double-fetch on shared DMA ring.
  - `trigger under Qubes defaults: low` — requires non-default `console=xhci dbgp=xhci,share=yes` (not security supported) and xHCI passthrough to `sys-usb`.
  - `confidence: high` — verified directly from `dbc_pop_events()` and `p2m_add_identity_entry()` R/W mapping path.

## LEAD X44-0306-04 | xen/drivers/char/xhci-dbc.c:643 | dbc_rx_trb relies on debug-only ASSERTs for DMA/guest-writable lengths and share=yes R/W dbc_dma_bufs mapping allows console RX input injection

- **Category:** opt-in driver-domain privilege/integrity breach (`share=yes`) and debug-only `ASSERT()` input validation defect
- **Path:**
  1. Boot with `console=xhci dbgp=xhci,share=yes` and assign the xHCI controller to `sys-usb`. `xhci_dbc_uart_init()` (`xhci-dbc.c:1443`) registers `dbc_dma_bufs` (`evt_trb`, `out_trb`, `in_trb`, `out_wrk_buf`, `in_wrk_buf`, `erst`, `ctx`, `str_buf`) via `iommu_add_extra_reserved_device_memory()`. On PCI assignment to `sys-usb`, `iommu_identity_mapping(d, p2m_access_rw, ...)` -> `p2m_add_identity_entry()` (`p2m.c:1266`) maps all 65 pages of `dbc_dma_bufs` R/W into `sys-usb`'s P2M and IOMMU.
  2. `dbc_uart_poll()` (`:1177`) -> `dbc_ensure_running()` (`:1039`) -> `dbc_pop_events()` (`:688-693`) validates only `event_ptr - ir->dma < DBC_TRB_RING_BYTES` (not 16-byte alignment, not `trb_idx == ir->deq`, and not that `ir->trb[trb_idx]` is an active enqueued TRB) and calls `dbc_rx_trb(dbc, &ir->trb[trb_idx], xhci_trb_tfre_len(event))`.
  3. `dbc_rx_trb()` (`xhci-dbc.c:632-655`) checks the DMA-controlled buffer pointer, length ordering (`norm_len >= not_transferred`), and ring wrap bound using `ASSERT()` only (compiled out in Qubes release builds where `CONFIG_DEBUG` is unset, and panicking Xen in debug builds).
  4. `dbc_uart_poll()` (`:1185-1186`) then drains `dbc_iwork` via `serial_rx_interrupt()` (`serial.c:56`) -> `dbc_uart_getc()` -> `dbc_getc()` (`:1154`), feeding raw bytes from `dbc_dma_bufs.in_wrk_buf` directly into `console.c:serial_rx()`.
- **What goes wrong (code):**
  ```c
  /* xhci-dbc.c:639-654 */
  if ( xhci_trb_type(trb) != XHCI_TRB_NORM )
      /* Can be Link TRB for example. */
      return;

  ASSERT(xhci_trb_norm_buf(trb) == ring->dma + ring->enq);
  ASSERT(xhci_trb_norm_len(trb) >= not_transferred);
  rx_len = xhci_trb_norm_len(trb) - not_transferred;

  /* It can hit the ring end, but should not wrap around. */
  ASSERT(ring->enq + rx_len <= DBC_WORK_RING_CAP);
  ring->enq = (ring->enq + rx_len) & (DBC_WORK_RING_CAP - 1);

  end = ring->enq;

  if ( end > start )
      cache_flush(&ring->buf[start], end - start);
  ```
  Two compounding defects occur:
  1. **Debug-only validation on DMA-read values:** In release builds (`CONFIG_DEBUG=n`), if `not_transferred > xhci_trb_norm_len(trb)` (for example, from a malformed event or an attacker-modified `evt_trb`/`in_trb`), `rx_len` underflows `unsigned int`, advancing `ring->enq` to an arbitrary offset in `[0, DBC_WORK_RING_CAP - 1]`. In debug builds (`CONFIG_DEBUG=y`), any violation triggers `ASSERT()` -> hypervisor panic. Additionally, when a valid transfer reaches the exact end of `dbc_iwork.buf` (`end == 0`), `if ( end > start )` is false and `cache_flush()` is skipped.
  2. **Console RX input injection and TX disclosure under `share=yes`:** Because `sys-usb` has R/W access to `dbc_dma_bufs`, it can read Xen's console output from `out_wrk_buf` (leaking Xen logs and addresses) and write attacker-chosen bytes into `in_wrk_buf` together with a matching Transfer Event TRB in `evt_trb` (and Normal TRB in `in_trb`). `dbc_uart_poll()` then feeds those bytes into `console.c:serial_rx()`, which accepts Xen debug-key sequences (e.g., triple `Ctrl-A` switching input to Xen debug keys such as host reboot/crash, or injecting keystrokes into dom0's serial console when `console_rx == 1`).
- **Preconditions (with Qubes defaults):**
  - `CONFIG_XHCI=y` (default in Qubes), `CONFIG_DEBUG` not set (default in Qubes release builds).
  - `console=xhci dbgp=xhci,share=yes` (**off by default** in Qubes; `share=yes` is explicitly documented unsafe for untrusted domains and not security supported in `docs/misc/xen-command-line.pandoc:748-754`) plus PCI passthrough of that xHCI controller to `sys-usb`.
- **Decisive observation for a lab test:** Under `console=xhci dbgp=xhci,share=yes` with `sys-usb` owning the xHCI controller, confirming (a) `sys-usb` can observe Xen console text in `dbc_dma_bufs.out_wrk_buf`, (b) a Transfer Event TRB with `not_transferred > norm_len` wraps `dbc_iwork.enq` without error in release builds (or hits `ASSERT` in debug builds), and (c) bytes placed in `in_wrk_buf` with a Transfer Event TRB are delivered to `console.c:serial_rx()`.
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47`): `dbc_rx_trb()` is unchanged since `d88e2aa4ea`; commit `6dfb076d7f` moved `dbc_dma_bufs` to `brk_alloc()` while retaining `iommu_add_extra_reserved_device_memory()` R/W mapping for `uart->dbc.sbdf`.
  - `xsa-history.tsv`: no XSAs for `xen/drivers/char/xhci-dbc.c`.
  - `/srv/qubes-lab/tracker`: no prior report for `dbc_rx_trb` or `dbc_dma_bufs` console RX injection.
- **Other tree (`r43`):** Same defect at `xen/drivers/char/xhci-dbc.c:636-655` (`ASSERT` at `:643-648`).
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/char/xhci-dbc.c:dbc_rx_trb`: checked `dbc_push_trb`, `xhci_trb_ring_init`, `dbc_enqueue_in`, `dbc_flush`; none rely on `ASSERT` for DMA-read lengths.
- **Ratings:**
  - `defect: high` — under `share=yes`, enables Xen console log disclosure and arbitrary Xen/dom0 serial console RX input injection (reaching Xen debug keys / dom0 stdin), plus release-compiled-out `ASSERT`s causing unsigned `rx_len` underflow (and debug-build panic).
  - `trigger under Qubes defaults: low` — requires non-default `console=xhci dbgp=xhci,share=yes` (explicitly marked not security supported) and xHCI passthrough to `sys-usb`.
  - `confidence: high` — verified end-to-end across `xhci-dbc.c`, `iommu.c`, `vtd/iommu.c`, `amd/iommu_map.c`, `p2m.c`, `serial.c`, and `console.c`.

## LEAD X44-0306-05 | xen/drivers/char/xhci-dbc.c:861 | dbc_enable_dbc and dbc_disable_dbc spin without timeouts on DBC_CTRL_DCE (and spin ~1s on DCR) under port->tx_lock with IRQs disabled

- **Category:** opt-in driver-domain DoS (`share=yes`) and `code-note` (also affects dom0-only `share=hwdom` and S3 resume on PCI D3/reset faults)
- **Path:**
  1. Boot with `console=xhci dbgp=xhci` (and `,share=yes` with xHCI passed through to `sys-usb`, or default `,share=hwdom`). Note that `subpage_mmio_ro_add()` (`xhci-dbc.c:1226`) marks only the 64-byte `dbc_reg` range read-only; non-DbC xHCI operational registers (including `USBCMD.HCRST`) and PCI power/reset states remain controllable by the domain driving the xHCI controller.
  2. When the controller is reset (`DCE` bit 31 cleared to `0`), `dbc_uart_poll()` (`:1175-1177`) or `serial_puts()` -> `dbc_uart_putc()` / `dbc_uart_flush()` acquires `port->tx_lock` with local IRQs disabled and calls `dbc_ensure_running()` (`:1016-1022`).
  3. `dbc_ensure_running()` calls `dbc_init_dbc()` (`:1018`) -> `dbc_disable_dbc()` (`:904`), which loops at line 888 waiting for `DBC_CTRL_DCE` to clear (`while ( readl(&reg->ctrl) & (1U << DBC_CTRL_DCE) ) cpu_relax();`) with **no timeout**.
  4. Next, `dbc_ensure_running()` calls `dbc_enable_dbc()` (`:1022`), which loops at line 861 waiting for `DBC_CTRL_DCE` to set (`while ( (readl(&reg->ctrl) & (1U << DBC_CTRL_DCE)) == 0 ) cpu_relax();`) with **no timeout**, and then busy-waits at lines 873-875 for up to `5 * 10^9` TSC cycles (~1-2.5 s) waiting for `DBC_CTRL_DCR` while still holding `port->tx_lock` with local IRQs disabled.
  5. `dbc_uart_resume()` (`:1307,:1313`) invokes the same untimed `DCE` loops during S3 resume.
- **What goes wrong (code):**
  ```c
  /* xhci-dbc.c:858-878 */
  wmb();
  writel(readl(&reg->ctrl) | (1U << DBC_CTRL_DCE), &reg->ctrl);
  wmb();

  while ( (readl(&reg->ctrl) & (1U << DBC_CTRL_DCE)) == 0 )
      cpu_relax();
  ...
  start = get_cycles();
  while ( (readl(&reg->ctrl) & (1U << DBC_CTRL_DCR)) == 0 &&
          get_cycles() - start < timeout_ticks )
      cpu_relax();

  /* xhci-dbc.c:885-890 */
  writel(readl(&reg->portsc) & ~(1U << DBC_PSC_PED), &reg->portsc);
  wmb();
  writel(readl(&reg->ctrl) & ~(1U << DBC_CTRL_DCE), &reg->ctrl);

  while ( readl(&reg->ctrl) & (1U << DBC_CTRL_DCE) )
      cpu_relax();
  ```
  - If MMIO reads return `0xFFFFFFFF` (PCI D3hot/D3cold, FLR, or `PCI_COMMAND_MEMORY` disabled concurrently), `dbc_disable_dbc()` sees `DBC_CTRL_DCE == 1` forever and hangs the CPU with `port->tx_lock` held and IRQs disabled.
  - If the controller is held in reset (`USBCMD.HCRST`) or refuses to latch `DCE`, `dbc_enable_dbc()` line 861 sees `DBC_CTRL_DCE == 0` forever and hangs the CPU with `port->tx_lock` held and IRQs disabled.
  - Even when `DCE` latches, if the cable is unplugged or re-enumerating, `dbc_enable_dbc()` lines 873-875 busy-wait up to `5e9` cycles (~1-2.5 s) with IRQs disabled and `port->tx_lock` held; under `share=yes`, repeatedly triggering `USBCMD.HCRST` forces repeated multi-second IRQ-off stalls on CPU 0.
  - Qubes patch 306 / upstream commit `9fafd46515` added the `timeout_ticks` bound only to the `DCR` loop (lines 873-875) and left both `DCE` loops untimed.
- **Preconditions (with Qubes defaults):**
  - `CONFIG_XHCI=y` (default in Qubes).
  - Xen boot parameters `console=xhci dbgp=xhci` (**off by default** in Qubes).
  - Driver-domain trigger requires opt-in `share=yes` (not security supported) and xHCI passthrough to `sys-usb`; dom0-only hang can also occur under `share=hwdom` or S3 resume if the controller enters D3 or stops responding to `DCE`.
- **Decisive observation for a lab test:** Under `console=xhci dbgp=xhci,share=yes`, observing whether `USBCMD.HCRST` resets or PCI D3/FLR transitions from `sys-usb` stall Xen's CPU inside `dbc_disable_dbc()` (`:888`) or `dbc_enable_dbc()` (`:861` / `:873`) with IRQs disabled until watchdog timeout or repeated ~1-2.5 s freezes.
- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `119f9b8f47`): commit `9fafd46515` added a timeout only to the `DCR` wait loop; both `DCE` wait loops remain untimed and `dbc_ensure_running()` still executes the 5e9-cycle `DCR` wait synchronously under `port->tx_lock`.
  - `xsa-history.tsv`: no XSAs for `xen/drivers/char/xhci-dbc.c`.
  - `/srv/qubes-lab/tracker`: no prior report for `dbc_enable_dbc` / `dbc_disable_dbc` untimed `DCE` loops.
- **Other tree (`r43`):** Same defect at `xen/drivers/char/xhci-dbc.c:866` (`dbc_enable_dbc`) and `:893` (`dbc_disable_dbc`).
- **Variants checked (`xenidx.py`):**
  - `xenidx.py similar r44:xen/drivers/char/xhci-dbc.c:dbc_enable_dbc` and `dbc_disable_dbc`: both untimed `DCE` sites are covered by this lead; no other untimed `cpu_relax()` loops exist in `xhci-dbc.c`.
  - `xenidx.py query "unbounded while loop polling MMIO register bit with cpu_relax without timeout"`: contrasted with `xen/drivers/char/ehci-dbgp.c:dbgp_wait_until_complete` (`:513-529`), which bounds its MMIO polling loop with `DBGP_TIMEOUT` and transitions to `dbgp_unsafe` on timeout.
- **Ratings:**
  - `defect: high` — unbounded busy-waits in IRQ-disabled context under `port->tx_lock` cause host CPU lockup / watchdog panic (and ~1-2.5 s IRQ-off stalls per reset on the `DCR` loop).
  - `trigger under Qubes defaults: low` — requires non-default `console=xhci dbgp=xhci`; guest trigger also requires opt-in `share=yes` and xHCI passthrough to `sys-usb`.
  - `confidence: high` — verified directly from `dbc_enable_dbc()`, `dbc_disable_dbc()`, `dbc_ensure_running()`, and `dbc_uart_poll()`.
