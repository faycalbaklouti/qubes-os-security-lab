# Findings — X44-0202 (`xen/drivers/char/console.c:1-1415`)

## LEAD X44-0202-01 | xen/drivers/char/console.c:885 | Guest-controlled port 0xE9 text overrides XENLOG_G_DEBUG level in printk_prefix_check()

- **Path from attacker:**
  1. Unprivileged HVM or PVH guest executes `outb` to I/O port `0xE9` (`XEN_HVM_DEBUGCONS_IOPORT`), registered unconditionally in `hvm_domain_initialise()` (`xen/arch/x86/hvm/hvm.c:706`, called for all `is_hvm_domain(d)` including PVH at `xen/arch/x86/domain.c:906`).
  2. VM exit in `vmx.c:4743` / `svm.c:2874` -> `handle_pio()` (`xen/arch/x86/hvm/io.c:94`) -> `hvm_print_line()` (`xen/arch/x86/hvm/hvm.c:564-599`).
  3. `hvm_print_line()` accepts printable bytes (`is_console_printable`: `<`, `>`, `0`-`3` are allowed) into `cons->buf` and calls `guest_printk(cd, XENLOG_G_DEBUG "%s\n", cons->buf)` (`xen/arch/x86/hvm/hvm.c:593`).
  4. `guest_printk()` (`xen/drivers/char/console.c:1068-1078`) -> `vprintk_common()` (`console.c:1002-1052`), which runs `vsnprintf(buf, sizeof(buf), fmt, args)` (`console.c:1017`) before calling `printk_prefix_check(p, &p)` (`console.c:1025`).
- **Attacker control and defect:**
  `vprintk_common()` formats `XENLOG_G_DEBUG` (`"<G><3>"`, `xen/include/xen/config.h:65`) together with the guest-controlled `cons->buf` into `buf`, then passes `buf` to `printk_prefix_check()`:
  ```c
  // xen/drivers/char/console.c:885-900
  while ( (p[0] == '<') && (p[1] != '\0') && (p[2] == '>') )
  {
      switch ( p[1] )
      {
      case 'G':
          upper_thresh = ACCESS_ONCE(xenlog_guest_upper_thresh);
          lower_thresh = ACCESS_ONCE(xenlog_guest_lower_thresh);
          if ( loglvl == -1 )
              loglvl = XENLOG_GUEST_DEFAULT;
          break;
      case '0' ... '3':
          loglvl = p[1] - '0';
          break;
      }
      p += 3;
  }
  ```
  Starting a port-`0xE9` line with `<0>` or `<1>` appends that tag directly after `<G><3>`, so the loop overwrites `loglvl` from `3` (`XENLOG_DEBUG`) to `0` (`XENLOG_ERR`) or `1` (`XENLOG_WARNING`).
  - `shown`: Under release defaults (`NDEBUG`, `guest_loglvl=none/warning`: `lower_thresh=0`, `upper_thresh=2`), `XENLOG_G_DEBUG` (`loglvl=3`) should never be logged, yet `<0>`/`<1>` satisfies `loglvl < upper_thresh`, writing guest text into Xen's console ring (`conring` / `xl dmesg`), notifying dom0 (`VIRQ_CON_RING`), and consuming the global `printk_ratelimit()` token bucket (suppressing legitimate host/IOMMU/guest warnings).
  - `shown`: If `guest_loglvl` has `lower_thresh >= 1` (e.g., `guest_loglvl=error/warning`), `<0>` satisfies `loglvl < lower_thresh` (`console.c:908`), bypassing `printk_ratelimit()` completely and enabling unthrottled console/ring flooding.
- **Preconditions under Qubes defaults:**
  Any HVM or PVH qube (default AppVMs are PVH; HVM qubes include `sys-net`/`sys-usb`). No extra config or XSM privilege is needed; `XENLOG_GUEST` (`<G>`) cannot be cleared back to host thresholds, so under default `guest_loglvl=none/warning` the output remains subject to `printk_ratelimit()` (unless combined with `X44-0202-02`).
- **Decisive lab observation:**
  On a stock release Qubes host (`guest_loglvl` default `none/warning`), compare `xl dmesg` when an HVM/PVH qube writes a plain line to port `0xE9` (must not appear) versus a line prefixed with `<0>` (appears in `xl dmesg` with `(d<id>)` prefix and `<0>` stripped, and triggers `printk: ... messages suppressed.` under repeated writes).
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, 4.23-unstable): still present unchanged at `xen/drivers/char/console.c:891-922` and `1028-1051` (last functional change `ee91031be2`, trailing whitespace `6cc1862f54`).
  - `xsa-history.tsv`: no entries for `xen/drivers/char/console.c`.
  - Tracker (`/srv/qubes-lab/tracker`): `XF44-0075`/`XV-009` noted post-`vsnprintf` ordering only in the context of `x86_emulate.c` NULL `stub.func`; no existing finding for guest `<0>`/`<1>` prefix injection.
- **r43 comparison:**
  Identical logic in `r43` (`xen/drivers/char/console.c:802-818, 926-951`).
- **Variants:**
  - `xenidx.py similar r44:xen/drivers/char/console.c:printk_prefix_check` and `query "parse log level prefix tag from formatted console string buffer"`: all top hits were the loglvl parsers in `console.c` (dom0-only).
  - Grep for `XENLOG_G_` with `"%s` found two additional `guest_printk(..., XENLOG_G_DEBUG "%s\n", ...)` callers with the same bug pattern: `guest_console_write()` (`xen/drivers/char/console.c:808`, gated behind `CONFIG_VERBOSE_DEBUG` or custom XSM on x86) and `xen/arch/riscv/vsbi/legacy-extension.c:27` (RISC-V, not built).
- **Optional features / parameters:**
  - `guest_loglvl`: Qubes default leaves Xen's release `NDEBUG` default `none/warning` (`qubes-anaconda/qubesos.conf:56`, `GRUB_CMDLINE_XEN_DEFAULT` omits `guest_loglvl`); guests cannot change it.
  - Port `0xE9` (`XEN_HVM_DEBUGCONS_IOPORT`): always registered for all HVM/PVH domains (`hvm.c:706`); guests cannot disable or need to enable it.
- **Ratings:**
  - `defect: high` — parsing log-level control tags out of formatted guest strings directly defeats `XENLOG_G_DEBUG` filtering.
  - `trigger under Qubes defaults: high` — reachable unconditionally by every default PVH and HVM qube.

## LEAD X44-0202-02 | xen/drivers/char/console.c:1289 | Unsigned timestamp subtraction underflow in __printk_ratelimit() refills full burst

- **Path from attacker:**
  1. HVM/PVH guest via `hvm_print_line()` + `X44-0202-01` or any guest triggering rate-limited hypervisor `printk()`/`gprintk()` -> `vprintk_common()` (`console.c:1025`) -> `printk_prefix_check()` (`console.c:909`) -> `printk_ratelimit()` (`console.c:1327`) -> `__printk_ratelimit()` (`console.c:1275-1319`).
  2. Driver domains or guests triggering IOMMU fault/error paths also call `printk_ratelimit()` directly without holding `console_lock` (`xen/drivers/passthrough/iommu.c:358,430,495,520`, `xen/drivers/passthrough/pci.c:1749`).
- **Attacker control and defect:**
  `__printk_ratelimit()` reads per-CPU `NOW()` (`get_s_time()`, `xen/arch/x86/time.c:1659-1680`, which has no global cross-CPU monotonicity clamp) outside `ratelimit_lock`, truncates to integer milliseconds `ms`, and performs an unguarded unsigned subtraction:
  ```c
  // xen/drivers/char/console.c:1282-1292
  unsigned long long now = NOW(); /* ns */
  unsigned long ms;

  do_div(now, 1000000);
  ms = (unsigned long)now;

  spin_lock_irqsave(&ratelimit_lock, flags);
  toks += ms - last_msg;
  last_msg = ms;
  if ( toks > (ratelimit_burst * ratelimit_ms))
      toks = ratelimit_burst * ratelimit_ms;
  ```
  - `shown`: When `ms < last_msg` (either because two callers without a shared outer lock read `NOW()` before `ratelimit_lock` and acquire it out of order, or because per-CPU `get_s_time()` skew across two pCPUs crosses a 1 ms tick boundary) while `toks < last_msg - ms` (e.g., `toks == 0` right after draining the 10-message burst), unsigned `toks += ms - last_msg` underflows to `~ULONG_MAX`, exceeds `ratelimit_burst * ratelimit_ms` (`50000`), and clamps to `50000`, immediately refilling a full 10-message burst and moving `last_msg` backwards to `ms`.
  - `inferred`: Repeating this across vCPUs on skewed pCPUs (or racing direct `printk_ratelimit()` callers) lets a guest bypass the 1-message-per-5-seconds limit and continuously refill bursts into `conring` and dom0 `VIRQ_CON_RING`.
- **Preconditions under Qubes defaults:**
  Multi-vCPU guest (or two guests) running on multiple physical CPUs; triggering purely via `vprintk_common()` (which serializes on `console_lock`) requires cross-CPU `get_s_time()` skew across a 1 ms boundary while `toks == 0`, whereas racing `vprintk_common()` against a direct `printk_ratelimit()` caller (`iommu.c`/`pci.c`) triggers even with strictly monotonic `NOW()`. Whether a given host CPU's TSC calibration produces cross-CPU `get_s_time()` skew under Qubes' default `smt=off` was not empirically measured (`unknown` exact frequency).
- **Decisive lab observation:**
  On a multi-core host, have two guest vCPUs on distinct pCPUs continuously emit rate-limited guest log lines (`X44-0202-01` or another `XENLOG_G_WARNING` path) for >10 seconds and count emitted lines in `xl dmesg`: under a working limiter at most ~12 lines appear in 10 seconds (`10` burst + `2` steady-state), whereas the wraparound refills extra 10-message bursts.
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, 4.23-unstable): still unfixed and widened by commit `73d23cc1f0` (`console.c:1310-1314`), which computes `unsigned int elapsed = ms - last_msg; if ( toks >= limit || elapsed >= limit - toks ) toks = limit;`, refilling `toks` to `limit` on any `ms < last_msg` regardless of current `toks`.
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no existing entry.
- **r43 comparison:**
  Same unsigned subtraction and clamp in `r43` (`xen/drivers/char/console.c:1224-1228`).
- **Variants:**
  - `xenidx.py similar r44:xen/drivers/char/console.c:__printk_ratelimit` and `query "token bucket rate limiter subtracting previous timestamp without monotonicity check"`: checked `irq_ratelimit_timer_fn()` (`xen/arch/x86/irq.c:1020`, timer-driven, no timestamp subtraction), `wrl_check_timeout()` (`tools/xenstored/domain.c:298`, uses `wrl_credit_update` monotonic clock), and `handle_console_ring()` (`tools/console/daemon/io.c:1126`, periodic counter reset). No matching wraparound found in those hits.
- **Optional features / parameters:**
  - `printk_ratelimit_ms` (`5000`), `printk_ratelimit_burst` (`10`): compile-time constants in `r44`; guests cannot change them.
  - `smt=off`: Qubes default (`qubes-anaconda/qubesos.conf:56`); multiple physical cores remain active.
- **Ratings:**
  - `defect: high` — unambiguous unsigned underflow converting backward time delta into maximum token-bucket refill.
  - `trigger under Qubes defaults: medium` — requires cross-CPU `get_s_time()` skew across a 1 ms boundary while `toks == 0` (or concurrent direct `printk_ratelimit()` IOMMU error path).

## LEAD X44-0202-03 | xen/drivers/char/console.c:435 | Lockless unbounded copy loop in conring_flush() overflows xenheap buffer

- **Path from attacker:**
  1. Trusted dom0 invokes `XEN_SYSCTL_debug_keys` with `'w'` (`xen/common/sysctl.c:133`, `xsm_sysctl(XSM_PRIV)`) or physical serial console receives `'w'` -> `handle_keypress()` -> `conring_dump_keyhandler()` (`console.c:453-461`) -> `conring_flush(CONSOLE_SERIAL | CONSOLE_VIDEO | CONSOLE_PV)` (`console.c:422-451`).
  2. Concurrent CPUs (including guest-provoked logging via `X44-0202-01` or normal host `printk()`) call `conring_puts()` (`console.c:363-372`), advancing `conringp`.
- **Attacker control and defect:**
  `conring_flush()` allocates `buf` of size `PAGE_SIZE << get_order_from_bytes(conring_size + 1)` (`2 * conring_size`) and copies from `conring` without acquiring `console_lock`, without snapshotting `conringp`, and without checking `sofar` against `buf`'s size:
  ```c
  // xen/drivers/char/console.c:428-446
  order = get_order_from_bytes(conring_size + 1);
  buf = alloc_xenheap_pages(order, 0);
  if ( buf == NULL )
      return -ENOMEM;

  c = conringc;
  sofar = 0;
  while ( (c != conringp) )
  {
      idx = CONRING_IDX_MASK(c);
      len = conringp - c;
      if ( (idx + len) > conring_size )
          len = conring_size - idx;
      memcpy(buf + sofar, &conring[idx], len);
      sofar += len;
      c += len;
  }

  console_send(buf, sofar, flags);
  ```
  - `shown`: If concurrent `conring_puts()` writes advance `conringp` by more than `conring_size` bytes during the loop (for example while `conring_flush()` is interrupted by an IRQ or under heavy multi-CPU logging), `sofar` exceeds `2 * conring_size` and `memcpy(buf + sofar, &conring[idx], len)` writes out of bounds past `buf` in the xenheap.
  - `shown`: `read_console_ring()` (`console.c:405-410`, dom0 `XEN_SYSCTL_readconsole` with `op->clear`) sets `conringc = p - c > conring_size ? p - conring_size : c;` using stale local `p` instead of live `conringp`; if `> 2 * conring_size` bytes are logged during `copy_to_guest_offset`, `conringc` is wound backward so `conringp - conringc > 2 * conring_size` before `conring_flush()` even starts, causing immediate overflow on the next `'w'` dump.
  - `shown`: Line `446` calls `console_send(buf, sofar, flags)` without holding `console_lock`, racing with `video_puts()` (`vga_text_puts`/`lfb_scroll_puts` in `xen/drivers/video/` hold no internal lock; no-op under Qubes default `console=none`).
- **Preconditions under Qubes defaults:**
  Requires dom0 to trigger debug key `'w'` (`xl debug-keys w` or physical serial `'w'`) plus concurrent console ring writes exceeding `conring_size` bytes (or a prior racing `read_console_ring(..., clear=1)`). Untrusted domains cannot invoke debug key `'w'` directly.
- **Decisive lab observation:**
  Trigger `xl debug-keys w` on a debug/KASAN or instrumented Xen build while another CPU continuously appends `> conring_size` bytes to `conring` (or after a racing `read_console_ring` with `clear=1` leaves `conringp - conringc > 2 * conring_size`) and observe `sofar > (PAGE_SIZE << order)` / xenheap corruption past `buf`.
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, 4.23-unstable): still present unchanged at `xen/drivers/char/console.c:422-451` (commit `476625c50d` only changed `uint32_t` to `unsigned int`, extracted from `dump_console_ring_key` in `f6d1bfa160`).
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no existing entry.
- **r43 comparison:**
  Present in `r43` inside `dump_console_ring_key()` (`xen/drivers/char/console.c:426-462`) with the exact same lockless unbounded `while (c != conringp)` loop.
- **Variants:**
  - `xenidx.py similar r44:xen/drivers/char/console.c:conring_flush` and `query "copy circular ring buffer into allocated buffer in loop without lock or size limit"`: checked `read_console_ring()` (`console.c:375-416`, bounds copy to `max` and snapshots `p`, but has the stale-`p` `op->clear` rollback at `408`) and `conring_puts()` (`console.c:363-372`, holds `console_lock`).
- **Optional features / parameters:**
  - `conring_size`: Qubes default unset (`console_init_postirq` computes `num_present_cpus() << (9 + xenlog_lower_thresh)`, `>= 16 KiB`); guests cannot change it.
  - `console=none`: Qubes default (`qubes-anaconda/qubesos.conf:56`), which disables VGA/serial outputs (`video_puts` becomes `vga_noop_puts`) but does not prevent `conring_flush()`'s `memcpy` overflow before `console_send()`.
- **Ratings:**
  - `defect: high` — clear lockless unbounded xenheap buffer overflow.
  - `trigger under Qubes defaults: low` — dom0-only entry point (`xl debug-keys w` / physical serial `'w'`), outside untrusted guest direct reach.

## LEAD X44-0202-04 | xen/drivers/char/console.c:847 | Lockless serial_rx_cons update and uint32 wraparound in do_console_io(CONSOLEIO_read)

- **Path from attacker:**
  1. Dom0 (or a domain with `d->is_console`, never set on x86) invokes `__HYPERVISOR_console_io` (`CONSOLEIO_read`) -> `do_console_io()` (`xen/drivers/char/console.c:821-870`), passing `xsm_console_io()` (`console.c:827`).
  2. Physical serial RX (`serial_rx()` -> `__serial_rx()`, `console.c:636-637`) populates `serial_rx_ring` (`serial_rx_prod > serial_rx_cons`).
- **Attacker control and defect:**
  `CONSOLEIO_read` accesses and updates `serial_rx_cons` without any lock across `copy_to_guest_offset()`:
  ```c
  // xen/drivers/char/console.c:847-862
  while ( (serial_rx_cons != serial_rx_prod) && (rc < count) )
  {
      idx = SERIAL_RX_MASK(serial_rx_cons);
      len = serial_rx_prod - serial_rx_cons;
      if ( (idx + len) > SERIAL_RX_SIZE )
          len = SERIAL_RX_SIZE - idx;
      if ( (rc + len) > count )
          len = count - rc;
      if ( copy_to_guest_offset(buffer, rc, &serial_rx_ring[idx], len) )
      {
          rc = -EFAULT;
          break;
      }
      rc += len;
      serial_rx_cons += len;
  }
  ```
  - `shown`: Two concurrent dom0 vCPUs calling `CONSOLEIO_read` while `serial_rx_prod > serial_rx_cons` can both add `len` to `serial_rx_cons`, advancing `serial_rx_cons` past `serial_rx_prod`. On a subsequent iteration/call, `len = serial_rx_prod - serial_rx_cons` underflows to `~UINT_MAX`; when `idx >= (serial_rx_cons - serial_rx_prod)`, `idx + len` wraps modulo `2^32` below `SERIAL_RX_SIZE` (`128`), bypassing the `SERIAL_RX_SIZE` clamp (`851-852`). Line `853-854` then sets `len = count` (up to `INT_MAX`), and `copy_to_guest_offset(buffer, rc, &serial_rx_ring[idx], len)` (`855`) reads out of bounds past `serial_rx_ring[128]` in Xen `.bss` (disclosing Xen memory or faulting Xen).
- **Preconditions under Qubes defaults:**
  Strictly dom0-only (`xsm_console_io()` enforces `XSM_PRIV` on x86 because `CONFIG_XSM` is unset and `d->is_console` is never set on x86). Also requires a serial console configured (Qubes default sets `console=none` in `qubes-anaconda/qubesos.conf:56`) and concurrent `CONSOLEIO_read` callers in dom0.
- **Decisive lab observation:**
  With a serial console enabled (`console=com1`) and bytes arriving on serial RX, two concurrent dom0 threads invoking `HYPERVISOR_console_io(CONSOLEIO_read, large_count, buf)` cause `serial_rx_cons > serial_rx_prod` and either a hypervisor read past `serial_rx_ring` (`rc > 128`) or a Xen fault.
- **Duplicate search:**
  - Newest upstream (`/srv/qubes-lab/repos/xen`, 4.23-unstable): still present unchanged at `xen/drivers/char/console.c:859-874` (last code change `ea601ec999`, CFI cleanup `796dae0fe4`).
  - `xsa-history.tsv` and `/srv/qubes-lab/tracker`: no existing entry.
- **r43 comparison:**
  Identical code in `r43` (`xen/drivers/char/console.c:732-748`).
- **Variants:**
  - `xenidx.py similar r44:xen/drivers/char/console.c:do_console_io` and `query "ring buffer consumer index arithmetic wraparound on copy_to_guest_offset"`: checked `read_console_ring()` (`console.c:375-416`, snapshots local `c` and `p` once rather than mutating global consumer inside loop) and `serial_putc`/`serial_getc` (`xen/drivers/char/serial.c`, holds `port->tx_lock`/`rx_lock`).
- **Optional features / parameters:**
  - `console=none`: Qubes default (`qubes-anaconda/qubesos.conf:56`), disabling physical serial RX unless overridden by the administrator; guests cannot change it.
  - `CONFIG_VERBOSE_DEBUG`: unset in Qubes `r44` `xen/.config` (and only affects `CONSOLEIO_write`, not `CONSOLEIO_read`).
- **Ratings:**
  - `defect: high` — clear concurrency bug causing 32-bit unsigned wraparound and unbounded `.bss` out-of-bounds read/crash.
  - `trigger under Qubes defaults: low` — dom0-only (`XSM_PRIV`) and requires non-default serial console configuration; unreachable by any untrusted guest.
