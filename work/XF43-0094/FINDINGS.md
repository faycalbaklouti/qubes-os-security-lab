# Findings for Chunk X43-0094 (`xen/drivers/char/xhci-dbc.c`)

Class check confirmed that all 56 functions in `xen/drivers/char/xhci-dbc.c` remain D0/boot-only under Qubes OS defaults (`console=none`, `dbgp=xhci` unset). No security leads reachable by an untrusted qube, stub domain, or driver domain under Qubes defaults were found.

Two memory-safety defects reachable only when `dbgp=xhci` is enabled (boot/dom0/hardware paths, plus the explicitly unsupported `dbgp=xhci,share=yes` configuration) are recorded below as `code-note` entries.

## LEAD X43-0094-01 | xen/drivers/char/xhci-dbc.c:405 | Unbounded MMIO extended-capability and port-register walks read past mapped BAR fixmap pages (code-note)

- **Category:** `code-note` (not security under Qubes OS defaults)
- **Affected functions:** `xhci_find_dbc()` (`xen/drivers/char/xhci-dbc.c:385-416`, primary site line 405), `dbc_reset_debug_port()` (`xen/drivers/char/xhci-dbc.c:806-850`, secondary site lines 831 and 843), and `dbc_do_reset_debug_port()` (`xen/drivers/char/xhci-dbc.c:785-804`, secondary site line 799)

### Call path

1. Boot path: `__start_xen()` (`xen/arch/x86/setup.c:1061`) -> `xhci_dbc_uart_init()` (`xhci-dbc.c:1439`) -> `dbc_open()` (`xhci-dbc.c:973-981`) -> `dbc_init_xhc()` (maps `xhc_mmio_size` bytes and discards `xhc_mmio_size`) -> `dbc_init_dbc()` (`xhci-dbc.c:902`) -> `xhci_find_dbc()`; then `dbc_open()` (`xhci-dbc.c:981`) -> `dbc_enable_dbc()` (`xhci-dbc.c:871`) -> `dbc_reset_debug_port()` (`xhci-dbc.c:848`) -> `dbc_do_reset_debug_port()`.
2. S3 resume path (dom0 only): `XENPF_enter_acpi_sleep` -> `enter_state()` -> `console_resume()` (`console.c:1330`) -> `serial_resume()` (`serial.c:511`) -> `dbc_uart_resume()` (`xhci-dbc.c:1309`) -> `dbc_init_dbc()` (`xhci-dbc.c:902`) -> `xhci_find_dbc()`.
3. Runtime re-init path (when `dbc->share != XHCI_SHARE_NONE` and `DBC_CTRL_DCE` is cleared): `dbc_uart_poll()` / `dbc_uart_putc()` / `dbc_uart_flush()` -> `dbc_ensure_running()` (`xhci-dbc.c:1021`) -> `dbc_init_dbc()` (`xhci-dbc.c:902`) -> `xhci_find_dbc()`.

### Defect details

`dbc_init_xhc()` sizes the xHCI 64-bit BAR into a local variable `xhc_mmio_size` (`xhci-dbc.c:359`), maps only `xhc_mmio_size >> PAGE_SHIFT` pages into the fixmap (`FIX_XHCI_END` down to `FIX_XHCI_END - pages + 1` in `dbc_sys_map_xhc()`), and discards `xhc_mmio_size` without storing it in `struct dbc`.

`xhci_find_dbc()` and `dbc_reset_debug_port()` then walk the xHCI Extended Capabilities list by advancing `xcap += next` with only a loop counter (`ttl = 48`), never checking whether `xcap` (or `xcap + sizeof(struct dbc_reg)` / `xcap + 2`) remains inside the mapped BAR range:

```c
// xen/drivers/char/xhci-dbc.c:401-415
    next = (readl(hccp1) & 0xFFFF0000) >> 16;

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

The initial `next` field (`HCCPARAMS1[31:16]`) is up to `0xFFFF` dwords (262,140 bytes, ~64 pages), and up to 48 subsequent 8-bit `next` hops add up to 48,960 more bytes (total ~311 KB). Standard Intel/AMD xHCI BAR0 windows are 64 KB (16 pages), leaving `FIX_XHCI_END - 16` through `FIX_XHCI_BEGIN` unmapped. If `readl(hccp1)` returns `0xFFFFFFFF` (for example, when the xHCI controller is powered down in D3, mid-FLR, or hot-unplugged during S3 resume or runtime re-init) or returns an out-of-range capability pointer, `readl(xcap)` dereferences an unmapped fixmap page and causes a fatal Xen page fault (`#PF`). Similarly, if the BAR is near `MAX_XHCI_PAGES * PAGE_SIZE` (1 MiB) and an offset overshoots `FIX_XHCI_BEGIN`, `xcap` walks into adjacent fixmap entries (`FIX_EHCI_DBGP`, `FIX_COM_END`, `FIX_COM_BEGIN`).

The same missing BAR-size check affects `dbc_reset_debug_port()` (`xhci-dbc.c:829-844`, `xcap += next` and `readl(xcap + 2)`) and `dbc_do_reset_debug_port()` (`xhci-dbc.c:794-802`, `portsc = ops_reg + 0x100 + i * 0x4`, which reaches byte offset `cap_length + 0x400 + i * 0x10`, up to `0x24EC`, without checking against BAR size). Note that in `dbc_do_reset_debug_port()`, `id == 0` underflows `unsigned int id--` to `UINT_MAX`, though unsigned wraparound of `id + count` (for `count <= 255`) causes the loop condition `i < (id + count)` to be false and skip the loop.

### Preconditions and Qubes OS defaults

- `dbgp=xhci`: **off by default** in Qubes OS (`dbc->enable` defaults to `false`, so `xhci_dbc_uart_init()` returns at `xhci-dbc.c:1427`).
- `console=xhci`: **off by default** in Qubes OS (Qubes boots with `console=none`).
- `share=` option on `dbgp=xhci`: defaults to `share=hwdom` (`XHCI_SHARE_HWDOM = 0`), which hides the PCI device from guests via `pci_hide_device()`. Only explicit `dbgp=xhci,share=yes` (`XHCI_SHARE_ANY`, documented as not security supported in `docs/misc/xen-command-line.pandoc:767-773`) allows assigning the xHCI controller to a driver domain (`sys-usb`), which could then trigger `dbc_ensure_running()` -> `dbc_init_dbc()` -> `xhci_find_dbc()` while putting the device in D3/reset.
- Under `share=hwdom` or boot/resume, triggering requires a broken/malformed xHCI controller, device removal/D3 during S3 resume, or dom0 resetting/powering down the shared xHCI controller.

### Decisive observation for verification

Booting Xen with `dbgp=xhci` against an xHCI controller with a 64 KB BAR whose `HCCPARAMS1[31:16]` returns `0xFFFF` (e.g., PCI device in D3 or returning all-ones on `dbc_uart_resume()` / `dbc_init_dbc()`) causes `xhci_find_dbc()` to access `dbc->xhc_mmio + 0x3FFFC` (48 pages past the 16-page fixmap mapping) and trigger a Xen fatal page fault. Storing `xhc_mmio_size` in `struct dbc` and validating `offset + reg_size <= dbc->xhc_mmio_size` before each MMIO read/write prevents the fault and returns `NULL` cleanly.

### Duplicate search and cross-tree check

- **Newest upstream (`QubesOS/xen`, `HEAD` `119f9b8f47`, last commit touching `xhci-dbc.c` is `6dfb076d7f`):** Still present identically at `xhci-dbc.c:387-417`, `782-801`, and `803-848`. `git log -L` shows only literal-suffix (`8d061c5b7a`) and const-correctness (`769263b124`) cleanups since initial introduction (`791f216361`).
- **`r44` tree (Xen 4.22.0-1):** Identical unfixed code at `xhci-dbc.c:385-416`, `781-800`, and `802-846`.
- **`xsa-history.tsv`:** No XSAs touch `xen/drivers/char/xhci-dbc.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** No prior advisory or lead for this defect (existing references in `XF43-0041`, `XF44-0040`, `XF43-0015` only note `dbgp=xhci` is disabled by default).

### Variant search (`xenidx.py`)

- `xenidx.py similar r43:xen/drivers/char/xhci-dbc.c:xhci_find_dbc` and `query "walk MMIO capability list pointer without bounds check against BAR size"`:
  - `xen/drivers/char/xhci-dbc.c:dbc_reset_debug_port` (806-850): **affected** (same pattern, included above).
  - `xen/drivers/char/ehci-dbgp.c:find_dbgp` / `__find_dbgp` (682-732): uses `pci_find_cap_offset()` on 256-byte PCI config space (`u8 pos`, breaks on `id == 0xff`), not an MMIO walk; however `ehci_dbgp_setup()` (`ehci-dbgp.c:1341-1349`) maps only one `FIX_EHCI_DBGP` page and adds `bar_val & ~PAGE_MASK` plus 12-bit PCI capability `offset` without checking page overflow (outside this chunk).
  - `xen/drivers/pci/pci.c:pci_find_cap_offset` (11-40): bounded to 8-bit PCI config offset `0x40..0xfc` with `id == 0xff` termination — safe.

### Ratings

- **defect: medium** — Real out-of-bounds MMIO/fixmap dereference leading to a Xen fatal page fault (`#PF`) when hardware returns all-ones or out-of-range extended capability offsets during boot, S3 resume, or runtime re-init; straightforward fix by recording `xhc_mmio_size` in `struct dbc` and bounds-checking all MMIO accesses.
- **trigger under Qubes defaults: low** — Completely unreachable under Qubes OS defaults (`dbgp=xhci` is unset and `console=none`, so `xhci_dbc_uart_init()` returns immediately at boot); only reachable if an admin manually enables `dbgp=xhci` and encounters D3/hot-unplug/malformed hardware (or enables the explicitly unsupported `share=yes` with an untrusted driver domain).
- **confidence: high** — Verified directly in `r43`, `r44`, and upstream `119f9b8f47`, along with `xen/arch/x86/include/asm/fixmap.h` layout.

---

## LEAD X43-0094-02 | xen/drivers/char/xhci-dbc.c:274 | dbc_sys_map_xhc() returns non-NULL unmapped fixmap pointer when BAR size is smaller than PAGE_SIZE (code-note)

- **Category:** `code-note` (not security under Qubes OS defaults)
- **Affected function:** `dbc_sys_map_xhc()` (`xen/drivers/char/xhci-dbc.c:267-287`, caller `dbc_init_xhc()` lines 359-369)

### Call path

1. Boot path: `__start_xen()` (`xen/arch/x86/setup.c:1061`) -> `xhci_dbc_uart_init()` (`xhci-dbc.c:1439`) -> `dbc_open()` (`xhci-dbc.c:973`) -> `dbc_init_xhc()` (`xhci-dbc.c:366`) -> `dbc_sys_map_xhc()`, followed immediately by `dbc_open()` (`xhci-dbc.c:976`) -> `dbc_init_dbc()` (`xhci-dbc.c:902`) -> `xhci_find_dbc()` (`xhci-dbc.c:401` `readl(hccp1)`).

### Defect details

In `dbc_init_xhc()`, the BAR size is computed as `xhc_mmio_size = ~(bar_size & PCI_BASE_ADDRESS_MEM_MASK) + 1;` (`xhci-dbc.c:359`) and passed to `dbc_sys_map_xhc()`:

```c
// xen/drivers/char/xhci-dbc.c:267-287
static void *dbc_sys_map_xhc(uint64_t phys, size_t size)
{
    size_t i;

    if ( size > MAX_XHCI_PAGES * PAGE_SIZE )
        return NULL;

    size >>= PAGE_SHIFT;

    for ( i = FIX_XHCI_END; i > FIX_XHCI_END - size; i-- )
    {
        set_fixmap_nocache(i, phys);
        phys += PAGE_SIZE;
    }

    /*
     * The fixmap grows downward, so the lowest virt is
     * at the highest index
     */
    return fix_to_virt(FIX_XHCI_END);
}
```

Commit `549b042943` ("drivers/char: support up to 1M BAR0 of xhci") relaxed the check from `size != MAX_XHCI_PAGES * PAGE_SIZE` to `size > MAX_XHCI_PAGES * PAGE_SIZE`, without adding a lower bound (`size < PAGE_SIZE` or `!size`). If the BAR size probe returns `0` (unimplemented BAR -> `xhc_mmio_size == 0`), `0xFFFFFFFFFFFFFFFF` (device dropped off bus during BAR probe -> `xhc_mmio_size == 0x10`), or any BAR smaller than 4096 bytes, `size >>= PAGE_SHIFT` evaluates to `0`. The loop maps zero fixmap pages, yet `dbc_sys_map_xhc()` returns non-NULL `fix_to_virt(FIX_XHCI_END)`. `dbc_init_xhc()` treats this as success and returns `true`, and `xhci_find_dbc()` immediately faults when executing `readl(hccp1)` on the unmapped fixmap virtual address.

### Preconditions and Qubes OS defaults

- `dbgp=xhci`: **off by default** in Qubes OS (`dbc->enable == false`, `xhci_dbc_uart_init()` returns at line 1427).
- Requires boot-time `dbgp=xhci` plus a PCI device with xHCI class code `0x0C0330` whose BAR0 sizing probe returns `0`, `0xFFFFFFFFFFFFFFFF`, or a sub-4KB size.

### Decisive observation for verification

Calling `dbc_sys_map_xhc(phys, 0)` or `dbc_sys_map_xhc(phys, 0x10)` maps zero entries in `l1_fixmap` and returns non-NULL `fix_to_virt(FIX_XHCI_END)`, causing a Xen `#PF` at `xhci_find_dbc()` line 401 (`readl(hccp1)`). Rejecting `size < PAGE_SIZE || (size & ~PAGE_MASK)` (or `size < PAGE_SIZE`) makes `dbc_sys_map_xhc()` return `NULL` so `dbc_init_xhc()` fails gracefully.

### Duplicate search and cross-tree check

- **Newest upstream (`QubesOS/xen`, `HEAD` `119f9b8f47`, last commit touching `xhci-dbc.c` is `6dfb076d7f`):** Still present identically at `xhci-dbc.c:269-289` (introduced by `549b042943`).
- **`r44` tree (Xen 4.22.0-1):** Identical unfixed code at `xhci-dbc.c:267-287`.
- **`xsa-history.tsv`:** No XSAs touch `xen/drivers/char/xhci-dbc.c`.
- **Tracker (`/srv/qubes-lab/tracker`):** No prior advisory or lead for `dbc_sys_map_xhc`.

### Variant search (`xenidx.py`)

- `xenidx.py similar r43:xen/drivers/char/xhci-dbc.c:dbc_sys_map_xhc`:
  - `xen/arch/x86/acpi/lib.c:__acpi_map_table` (43-74): maps the first page unconditionally via `set_fixmap(FIX_ACPI_END, phys)` before looping on `mapped_size < size`, and checks `--idx < FIX_ACPI_BEGIN` — not affected.

### Ratings

- **defect: low** — Clear unmapped-pointer return / Xen `#PF` crash on sub-page or failed BAR size probe, but requires defective/unresponsive PCI hardware matching class `0x0C0330` at boot time with `dbgp=xhci`.
- **trigger under Qubes defaults: low** — Unreachable under Qubes OS defaults (`dbgp=xhci` is unset and `console=none`); `__init` boot-only path.
- **confidence: high** — Verified directly in `r43`, `r44`, and upstream `119f9b8f47`.
