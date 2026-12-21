# Bug-Class Checklist — Chunk X44-0039

Chunk: `X44-0039` (`r44`, class `G`, 901 lines, 36 functions)
Files: `xen/arch/x86/hvm/intercept.c:1-339`, `xen/arch/x86/hvm/io.c:1-562`

## a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound
- Checked `hvm_mmio_accept()` (`intercept.c:23-40`): calls `ioreq_mmio_first_byte(p)` and `ioreq_mmio_last_byte(p)` (`xen/ioreq.h:60-74`). Callers (`hvmemul_do_io()` in `emulate.c:236,283-293`) enforce power-of-2 `p->size <= 8` and truncate `p->count` at the 4 KiB GFN boundary, so `first`/`last` do not overflow. However, on straddling access (`last != first && !check(current, last)`), line 37 calls `domain_crash(current->domain)` and line 39 still returns `1` (accepted), leading to out-of-window dispatch (`LEAD X44-0039-01`).
- Checked `hvm_portio_accept()` (`intercept.c:66-75`): `start` and `end = start + size` are `unsigned int` (constant hypervisor ports <= 0xb008, sizes <= 4); `(p->addr >= start) && ((p->addr + p->size) <= end)` evaluates in `uint64_t` with `p->addr <= 0xffff` and `p->size <= 4` — no overflow.
- Checked `hvm_process_io_intercept()` (`intercept.c:109-213`): `int i, step = p->df ? -p->size : p->size;`. Upstream callers clamp `p->count <= 4096` (`hvmemul_virtual_to_linear` at `emulate.c:962`, `hvmemul_linear_to_phys` at `emulate.c:870`, `hvmemul_do_io_addr` single-page bound at `emulate.c:548-552`) and `p->size <= 8`, so `step * i` lies within `[-32760, +32760]` and fits safely in signed 32-bit `int` without signed overflow before sign-extension into `uint64_t` addition with `p->addr` / `p->data`.
- Checked `hvm_next_io_handler()` (`intercept.c:251-264`): uses post-increment `i = d->arch.hvm.io_handler_count++` and compares `if ( i == NR_IO_HANDLERS )` instead of `>=`. If called more than `NR_IO_HANDLERS` (`32`) times, `io_handler_count` advances to `33`, and a subsequent call passes `i == NR_IO_HANDLERS` and returns `&d->arch.hvm.io_handler[33]` out of bounds (`LEAD X44-0039-02`).
- Checked `relocate_portio_handler()` (`intercept.c:294-316`): line 308 has typo `(handler->portio.size = size)` (assignment instead of `==`), overwriting `handler->portio.size` whenever `port == old_port` (`LEAD X44-0039-04`).
- Checked `handle_pio()` (`io.c:94-144`): `size` is 1, 2, or 4 (`ASSERT((size - 1) < 4 && size != 3)` at line 101). Line 138 computes `1u << (size * 8)` in the defensive `default:` error path, which is 32-bit shift UB when `size == 4` (already fixed upstream in commit `2b3f56ab51`, not guest-reachable without another internal bug, noted in `LEDGER.tsv`).
- Checked `g2m_portio_find_and_lock()` (`io.c:147-166`): `gport`, `mport`, `np` are validated in `XEN_DOMCTL_ioport_mapping` (`domctl.c:703-704`: `fgp + np <= 0x10000`, `fmp + np <= 0x10000`), and `addr + size <= start + g2m_ioport->np` uses 64-bit `addr` (`<= 0xffff`) and `size <= 4` — no overflow.
- Checked `hvm_pci_decode_addr()` (`io.c:268-280`), `vpci_portio_*` (`io.c:283-351`), and `vpci_mmcfg_*` (`io.c:383-536`): bitmasking in `CF8_BDF` / `CF8_ADDR_LO` / `VPCI_ECAM_BDF` / `PCI_CFG_SPACE_EXP_SIZE - 1` bounds BDF and register offsets; `vpci_*` paths are unreachable by non-dom0 domains on x86. Note `register_vpci_mmcfg_handler()` (`io.c:507,510`) shifts `start_bus << 20` and `(end_bus - start_bus + 1) << 20` in `unsigned int` (dom0-only caller).
- Leads produced: `LEAD X44-0039-01`, `LEAD X44-0039-02`, `LEAD X44-0039-04`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all array indexing in `intercept.c` and `io.c`:
  - `intercept.c:226`: `&curr_d->arch.hvm.io_handler[i]` — `i` is a bounded hypervisor loop counter (`0..io_handler_count-1`), not a guest-controlled index.
  - `intercept.c:263`: `&d->arch.hvm.io_handler[i]` — `i` is `io_handler_count` slot index during handler registration, not guest-controlled.
  - `intercept.c:302`: `&d->arch.hvm.io_handler[i]` — `i` is a hypervisor loop counter over registered handlers.
  - `io.c`: zero array indexing operations.
- Leads produced: none.

## c. Guest memory read twice (double fetch), unchecked handles, `copy_from_guest` / `copy_to_guest` / `hvm_copy_*`
- Checked `hvm_process_io_intercept()` (`intercept.c:129-184`):
  - Read path (`131-148`): calls `hvm_copy_to_guest_phys(p->data + step * i, &data, p->size, current)` once per rep iteration, writing the locally stored `data` into guest RAM. Handles `HVMTRANS_okay`, `HVMTRANS_bad_gfn_to_mfn` (drops write), and crashes the caller domain on any unexpected status.
  - Write path (`158-184`): disables the hvmemul read cache (`hvmemul_cache_disable` / `hvmemul_cache_restore`) around `hvm_copy_from_guest_phys(&data, p->data + step * i, p->size)` into a local `uint64_t data` (pre-zeroed at line 163), then passes that single private copy to `ops->write()`. No double fetch. Note: on the error return at line 180 (`domain_crash` + `return X86EMUL_UNHANDLEABLE`), `hvmemul_cache_restore()` is skipped, leaving the cache disabled, which is safe because the domain is crashed and `_hvm_emulate_one()` disables the cache on completion anyway (`emulate.c:2777`).
- Checked `io.c`: no direct `copy_from_guest` / `copy_to_guest` or `hvm_copy_*` calls.
- Leads produced: none.

## d. Locking: missing lock, wrong order, dropped lock with reused state, RCU, vCPU/domain teardown races, UAF
- Checked `hvm_find_io_handler()` (`intercept.c:215-237`) and `hvm_next_io_handler()` (`intercept.c:251-264`):
  - `d->arch.hvm.io_handler_count` and `d->arch.hvm.io_handler[]` have no lock and no publish memory barrier.
  - `hvm_next_io_handler()` pre-increments `d->arch.hvm.io_handler_count++` BEFORE the caller writes `handler->type` and `handler->ops`. Because `io_handler` is zero-allocated (`xzalloc_array` at `hvm.c:636`) and `IOREQ_TYPE_PIO == 0` (`public/hvm/ioreq.h:18`), the uninitialized slot immediately matches `handler->type == p->type` for any `IOREQ_TYPE_PIO` exit with `handler->ops == NULL`.
  - During live PCI hotplug to an already-running HVM domain (`qvm-pci attach` -> `libxl_device_pci_add` -> `XEN_DOMCTL_assign_device` -> `assign_device()` -> `pdev_msix_assign()` -> `msixtbl_init()`), the target domain is not paused, so a running vCPU executing PIO in `hvm_find_io_handler()` can race with `msixtbl_init()` -> `hvm_next_io_handler()` and dereference `NULL` `ops->accept()`, panicking the host (`LEAD X44-0039-02`).
- Checked `relocate_portio_handler()` (`intercept.c:294-316`):
  - Called by guest-reachable `HVMOP_set_param(HVM_PARAM_ACPI_IOPORTS_LOCATION)` -> `pmtimer_change_ioport()` without any lock or `domain_pause()`. Two vCPUs can race in `pmtimer_change_ioport()` (reading stale `params[HVM_PARAM_ACPI_IOPORTS_LOCATION]` before line 4377 updates it) and concurrently mutate `handler->portio.port` and `handler->portio.size` while another vCPU reads them in `hvm_portio_accept()` (`intercept.c:69-74`). Also interacts with `handle_evt_io()` (`pmtimer.c:154-157`), which recomputes `addr` from `params[HVM_PARAM_ACPI_IOPORTS_LOCATION]` unlocked (`LEAD X44-0039-04`).
- Checked `g2m_portio_find_and_lock()` / `accept` / `read` / `write` (`io.c:147-249`):
  - `g2m_ioport_lock` read lock is held across lookup and `in*`/`out*`, and released on all paths (including lookup miss). The XSA-491 UAF fix drops the lock between `accept` and `read`/`write` and re-acquires it cleanly, returning `X86EMUL_RETRY` if the mapping vanished. However, returning `X86EMUL_RETRY` from an internal handler triggers `BUG()` in `hvmemul_do_io()` on `r44` (`LEAD X44-0039-03`).
- Checked `vpci_portio_read()` / `vpci_portio_write()` (`io.c:308,339`): uses `ACCESS_ONCE(d->arch.hvm.pci_cf8)` for `cf8` reads, and `vpci_read`/`vpci_write` hold `d->pci_lock` (PVH dom0 only).
- Checked `vpci_mmcfg_*` (`io.c:422-552`): `mmcfg_lock` read/write locks are balanced on every return path in `accept`, `read`, `write`, `register_vpci_mmcfg_handler`, and `destroy_vpci_mmcfg` (all PVH dom0 only; `destroy_vpci_mmcfg` runs in `hvm_domain_destroy` after vCPUs are stopped). Note `vpci_mmcfg_deny_access()` (`io.c:395-409`) walks `mmcfg_regions` without `mmcfg_lock`, which is safe because it is `__hwdom_init` boot-only.
- Leads produced: `LEAD X44-0039-02`, `LEAD X44-0039-03`, `LEAD X44-0039-04`.

## e. Reference counts: `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grant map counts
- Checked both `intercept.c` and `io.c`: neither file directly acquires or releases page, domain, RCU-domain, or grant references. All guest memory copies in `intercept.c:131,164` delegate to `hvm_copy_{to,from}_guest_phys()`, which internally pairs `hvm_translate_get_page()` and `put_page()`.
- Leads produced: none.

## f. Error paths that leave state half-updated
- Checked `hvm_mmio_accept()` (`intercept.c:35-39`): calls `domain_crash(current->domain)` on straddling access but returns `1` instead of `0`, leaving the caller to continue dispatching the invalid access to `ops->read`/`ops->write` (`LEAD X44-0039-01`).
- Checked `hvm_next_io_handler()` (`intercept.c:253-261`): increments `io_handler_count` before checking `i == NR_IO_HANDLERS`, leaving `io_handler_count == NR_IO_HANDLERS + 1` on error (`LEAD X44-0039-02`).
- Checked `hvm_process_io_intercept()` (`intercept.c:197-210`): if `i > 0` iterations completed before an error or retry, sets `p->count = i` and returns `X86EMUL_OKAY` so the emulator advances RSI/RDI/RCX accurately for completed iterations. If `i == 0` and `rc == X86EMUL_UNHANDLEABLE`, sets `p->count = 1` so only one iteration is forwarded to the device model. If `hvm_copy_from_guest_phys()` fails fatally at line 179, calls `domain_crash()` and returns `X86EMUL_UNHANDLEABLE` with `hvmemul_cache` still disabled (safe for crashed domain).
- Checked `handle_pio()` (`io.c:110-141`): on `X86EMUL_RETRY`, returns `false` if `vio->suspended || !vcpu_ioreq_pending(curr)` so RIP is not advanced; on `default:`, logs and calls `domain_crash(curr->domain)` before returning `false`.
- Checked `register_vpci_mmcfg_handler()` (`io.c:529-533`): if `register_mmio_handler()` failed (returned silently after `domain_crash`), it would still add `new` to `mmcfg_regions`, though `d` is already crashed and dom0-only.
- Leads produced: `LEAD X44-0039-01`, `LEAD X44-0039-02`.

## g. Hypercall continuations and preemption: guest-controlled counters, unbounded work without preemption
- Checked both files: neither file implements hypercall continuations.
- Checked loop bounds in `intercept.c` and `io.c`:
  - `hvm_process_io_intercept()` (`intercept.c:119,156`): loops at most `p->count` iterations. Callers clamp `p->count <= 4096` (and single-page for `data_is_ptr`, i.e., `<= 4096` for 1-byte PIO/MMIO, `<= 1024` for 4-byte, `<= 512` for 8-byte). Bounded work per VM exit.
  - `hvm_find_io_handler()` (`intercept.c:223`) and `relocate_portio_handler()` (`intercept.c:299`): bounded by `io_handler_count <= NR_IO_HANDLERS` (`32`).
  - `g2m_portio_find_and_lock()` (`io.c:155`): traverses `g2m_ioport_list` (entries added only via `XEN_DOMCTL_ioport_mapping` by dom0 or stubdom for permitted machine ports, bounded by distinct `fmp < MAX_IOPORTS`).
  - `vpci_mmcfg_find()` (`io.c:388`): traverses `mmcfg_regions` (dom0-only ACPI MCFG entries).
- Leads produced: none.

## h. Checks that exist only as `ASSERT()`, and `BUG()`, `BUG_ON()`, `domain_crash()` or `panic()` paths a guest can reach
- Checked every `ASSERT`, `BUG`, `BUG_ON`, and `domain_crash` in `intercept.c` and `io.c`:
  - `intercept.c:28,46,55` (`BUG_ON(handler->type != IOREQ_TYPE_COPY)`) and `72,84,98` (`BUG_ON(handler->type != IOREQ_TYPE_PIO)`): guaranteed by `hvm_find_io_handler()` matching `handler->type == p->type` and `register_*` setting `ops` matching `type`.
  - `intercept.c:37` (`domain_crash` in `hvm_mmio_accept`): crashes only caller domain, **but** returning `1` lets `hvm_process_io_intercept()` reach `vioapic_read`/`vioapic_write`, where `ASSERT(vioapic)` (`vioapic.c:147,360`) is compiled out in release builds (`CONFIG_DEBUG=n`), causing a Ring -1 NULL-pointer dereference host panic (`LEAD X44-0039-01`).
  - `intercept.c:143,176` (`ASSERT_UNREACHABLE()` + `domain_crash()` on `HVMTRANS_bad_linear_to_gfn`/`gfn_paged_out`/`gfn_shared`/`need_retry`): `hvm_copy_{to,from}_guest_phys()` passes `linear=false`, `CONFIG_MEM_PAGING`/`CONFIG_MEM_SHARING` are off in Qubes, and `hvmemul_do_io_addr()` already acquired RAM pages. For a `p2m_grant_map_*` page, `hvm_translate_get_page()` returns `HVMTRANS_unhandleable`, which hits `default: domain_crash(curr->domain)` without hitting `ASSERT_UNREACHABLE()`.
  - `intercept.c:220` (`BUG_ON(p->type != PIO && p->type != COPY)`): callers only construct `IOREQ_TYPE_PIO` or `IOREQ_TYPE_COPY`.
  - `intercept.c:255` (`ASSERT(d->arch.hvm.io_handler)`): allocated in `hvm_domain_initialise()` before any `hvm_next_io_handler()` call.
  - `io.c:101` (`ASSERT((size - 1) < 4 && size != 3)`): VMX (`io_qual.size` is 0/1/3 -> 1/2/4), SVM (`ei.io.bytes` is 1/2/4), and `vcpu_ioreq_handle_completion` (latched from original PIO) only supply 1, 2, or 4.
  - `io.c:139` (`domain_crash` in `handle_pio`): only crashes caller domain.
  - `io.c:193,227` (`return X86EMUL_RETRY` in `g2m_portio_read`/`g2m_portio_write`): propagates out of `hvm_process_io_intercept()` (when `i == 0`) to `hvmemul_do_io()` (`emulate.c:308-452`), which lacks `case X86EMUL_RETRY:` in `r44` (`4.22.0-1`) and hits `default: BUG()` (`emulate.c:452`), crashing the host (`LEAD X44-0039-03`).
  - `io.c:209,243` (`BUG()` on `size` not in `{1,2,4}` in `g2m_portio_read`/`g2m_portio_write`): all PIO paths (`handle_pio`, `hvmemul_read_io`, `hvmemul_write_io`, `hvmemul_rep_ins`, `hvmemul_rep_outs`) only produce 1, 2, or 4 byte accesses.
  - `io.c:271,302,307,333,338,498`: `ASSERT`s in `hvm_pci_decode_addr`, `vpci_portio_*`, and `register_vpci_mmcfg_handler` are enforced by caller checks (`CF8_ENABLED`, `vpci_portio_accept`, `XSM_PRIV` + `has_vpci`).
- Leads produced: `LEAD X44-0039-01`, `LEAD X44-0039-03`.

## i. Data copied to a guest that wasn't fully initialised (padding, partial structures)
- Checked `hvm_portio_read()` (`intercept.c:81`): initializes `uint32_t val = ~0u;` before calling `action` and assigns `*data = val`.
- Checked `hvm_process_io_intercept()` (`intercept.c:124,163`): initializes `data = 0;` before `ops->read()` and before `hvm_copy_from_guest_phys()` (XSA-239 fix).
- Checked `send_timeoffset_req()` (`io.c:37-44`): designated initializer zero-initializes `_pad0`, `_pad1`, `addr`, `vp_eport`, `data_is_ptr`, `df` before `ioreq_broadcast()`.
- Checked `handle_pio()` (`io.c:106`): initializes `data = ~0;` before read to avoid stack leak into guest `rax` (and `size == 4` zero-extends 32-bit `data` to 64-bit `rax` at line 119; `size == 1,2` preserves upper bytes via `memcpy` at line 121).
- Checked `vpci_portio_read()` (`io.c:298`) and `vpci_mmcfg_read()` (`io.c:442`): initialize `*data = ~0` before handler dispatch.
- Leads produced: none.

## j. 32-bit compat translation; differences between PV, HVM and PVH paths; state of other vCPUs
- Checked 32-bit guest vs 64-bit guest behavior in `handle_pio()` (`io.c:118-121`): `IN EAX, DX` (`size == 4`) writes `regs->rax = data` (zero-extending upper 32 bits in 64-bit mode, harmless in 32-bit/16-bit mode), while `size == 1,2` writes only the low 1/2 bytes via `memcpy`. No hypercall compat structs in this chunk.
- Checked PV vs HVM vs PVH reachability (also checking `scope.tsv` reachability note):
  - `scope.tsv` labels both files class `G` with the generic note "reached by every HVM or PVH qube".
  - Accurate per-path breakdown verified in code:
    - `intercept.c` (all 14 functions): reached by HVM qubes (and PVH qubes for vLAPIC/subpage MMIO and port I/O exits); `relocate_portio_handler()` is reached by HVM qubes (`has_vpm(d)` is true for HVM, false for PVH domU since PVH domU has only `X86_EMU_LAPIC`).
    - `io.c`: `hvm_emulate_one_insn`, `handle_mmio_with_translation`, `handle_pio`, `register_g2m_portio_handler`, `register_vpci_portio_handler`, `destroy_vpci_mmcfg` are reached by HVM and PVH domUs; `send_timeoffset_req` and `hvm_pci_decode_addr` (via `arch_ioreq_server_get_type_addr`) are reached by HVM domUs; `g2m_portio_*` is reached by HVM domUs with PCI I/O-port BAR passthrough (controlled by dom0/stubdom via `XEN_DOMCTL_ioport_mapping`); `vpci_portio_{accept,read,write}` and `vpci_mmcfg_*` (10 functions) are **dom0-only (PVH dom0)** on x86 because `emulation_flags_ok()` (`xen/arch/x86/domain.c:774-794`) forbids `X86_EMU_VPCI` for all domUs.
- Checked state of other vCPUs: `hvm_find_io_handler()`/`hvm_next_io_handler()` (`LEAD X44-0039-02`) and `relocate_portio_handler()` (`LEAD X44-0039-04`) access domain-wide `d->arch.hvm.io_handler[]` concurrently across vCPUs without locking.
- Leads produced: `LEAD X44-0039-02`, `LEAD X44-0039-04`.

## k. XSM: privileged operations a stub domain or driver domain reaches without the right `xsm_*` check
- Checked `intercept.c` and `io.c`: neither file contains `xsm_*` checks directly. Traced external entry points feeding these files:
  - `XEN_DOMCTL_ioport_mapping` (`domctl.c:712`): checks `xsm_ioport_mapping(XSM_DM_PRIV, d, ...)` and `ioports_access_permitted(currd, fmp, fmp + np - 1)` — intentionally allows a PV device-model stub domain to add/remove g2m I/O port mappings for its target HVM domain, which enables a compromised stubdom to trigger `LEAD X44-0039-03` (`XSA-510`) by racing mapping removal against guest PIO.
  - `HVMOP_set_param(HVM_PARAM_ACPI_IOPORTS_LOCATION)` (`hvm.c:4147,4283`): intentionally guest-callable by any HVM domain (no extra XSM restriction), reaching `relocate_portio_handler()` (`LEAD X44-0039-04`).
  - `PHYSDEVOP_pci_mmcfg_reserved` (`physdev.c:530`): gated by `xsm_resource_setup_misc(XSM_PRIV)` (dom0-only under dummy XSM) and `has_vpci(currd)`.
  - `XEN_DOMCTL_assign_device` (`domctl.c`/`pci.c`): gated by `XSM_PRIV` (dom0-only; triggered by dom0 toolstack during `qvm-pci attach` onto a live running HVM qube, racing with the untrusted guest's PIO in `LEAD X44-0039-02`).
- Leads produced: `LEAD X44-0039-03` (stubdom XSM_DM_PRIV reachability), `LEAD X44-0039-04` (guest self-call reachability).

## l. The chunk's own XSA history: check for the same class of bug again, including whether each fix is complete
- `XSA-63` (`6bb838e7375f`, `intercept.c`, `io.c`): ignoring `hvm_copy_from_guest_*` errors leaking stack contents. Checked `intercept.c:131-148,164-181`: errors are checked and `data` is zeroed beforehand (`data = 0` at lines 124, 163). `handle_pio()` initializes `data = ~0` at line 106. Fix is complete.
- `XSA-112` (`c5397354b998`, `intercept.c`): MMIO rep accesses straddling internal handler boundaries causing NULL dereference or OOB reads/writes. **Fix was broken/regressed by commit `49801a4f79` / `276da2785e`**: `hvm_mmio_accept()` (`intercept.c:35-39`) calls `domain_crash(current->domain)` when `last` is rejected, but still returns `1` (accepted), allowing `hvm_process_io_intercept()` to dispatch out-of-window addresses to `vioapic_read()`/`vioapic_write()` (which dereference NULL in release builds). This is **XSA-549**, still unpatched in `r44` (`4.22.0-1`), `r43` (`4.19.6-9`), and `dev-qubes` (`LEAD X44-0039-01`).
- `XSA-239` (`0d4732ac29b6`, `intercept.c`): uninitialized stack `data` in `hvm_process_io_intercept()`. Verified `data = 0;` is present on both read (line 124) and write (line 163) paths, and `val = ~0u` in `hvm_portio_read()` (line 81). Fix is complete.
- `XSA-491` (`7787f8e9396d`, `io.c`): missing locking on `g2m_ioport_list` traversal when stubdom calls `XEN_DOMCTL_ioport_mapping` concurrently. Verified `g2m_portio_find_and_lock()` acquires `read_lock(&hvm->g2m_ioport_lock)` and all callers unlock properly. **However, the XSA-491 fix itself introduced a regression/incomplete interaction**: `g2m_portio_read()` (`io.c:193`) and `g2m_portio_write()` (`io.c:227`) return `X86EMUL_RETRY` on concurrent removal, which triggers `default: BUG()` in `hvmemul_do_io()` (`emulate.c:452`) because `XSA-510` (`62aff07326`) is not applied to `r44` (`4.22.0-1`) or `r43` (`4.19.6-9`) (`LEAD X44-0039-03`).
- `XSA-549` (`0822fd6794ae`, `intercept.c`): listed in `xsa-history.tsv` as touching `intercept.c`, **not yet applied** in `r44` (`4.22.0-1`), `r43` (`4.19.6-9`), or `dev-qubes` (`LEAD X44-0039-01`).
- Leads produced: `LEAD X44-0039-01`, `LEAD X44-0039-03`.
