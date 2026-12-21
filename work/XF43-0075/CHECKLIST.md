# Bug-Class Checklist — X43-0075 (`tools/libs/light/libxl_internal.h:1-1267`, tree `r43`)

Scope audited: all 1,267 lines of `/srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_internal.h` (macros, constants, struct definitions, prototypes, and all 14 `static inline` functions).

## Scope & Reachability Note Check (`scope.tsv`)

- `scope.tsv` lists `tools/libs/light/libxl_internal.h` as class `G` because `libxl` compilation units that include it read xenstore nodes writable by guests (`/local/domain/<id>/`), stub domains (`device-model/<id>/`), or driver-domain backends (`sys-net`, `sys-usb`), or parse QMP replies.
- Against the code in chunk `X43-0075` (`libxl_internal.h:1-1267`): the file-level class `G` follows the header-inheritance rule (`README.md`), because `.c` files with guest/stubdom/driver-domain inputs include this header and inline 12 of its 14 functions. However, none of the 14 `static inline` functions in lines 1-1267 directly reads xenstore or QMP data or takes any attacker-controlled argument; all 14 operate solely on dom0-owned internal struct pointers (`libxl__ao_abortable`, `libxl__gc`, `libxl__ev_fd`, `libxl__ev_time`, `libxl__ev_xswatch`, `libxl__ev_evtchn`, `libxl__ev_child`), and 2 of them (`libxl__ao_abortable_isregistered`, `libxl__ev_evtchn_iswaiting`) are never called in `r43` (`built=no`). The only element in lines 1-1267 applied directly to untrusted data is the `PCI_DEVFN(slot, func)` macro (line 760), called at `libxl_pci.c:1378` on integers parsed from a stubdom QEMU QMP `query-pci` reply.

## Per-Class Audit

### a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked all 14 inline functions (`libxl_internal.h:279-282, 837-845, 1168-1171, 1184-1187, 1195-1198, 1229-1232, 1264-1267`): none performs arithmetic, size calculations, or indexing; they assign constants (`0`, `-1`) or test `>= 0` / `!!` / `bool`.
- Checked `libxl__gc_is_real` (`libxl_internal.h:842-845`, `gc->alloc_maxsize >= 0`) against growth of `alloc_maxsize` in `libxl__ptr_add` (`libxl_internal.c:62-63`), where `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` bounds `alloc_maxsize` well below `INT_MAX` so it cannot wrap negative to collide with the `-1` `nogc_gc` sentinel (`libxl.c:41`).
- Checked `libxl__ev_xswatch_isregistered` (`libxl_internal.h:1197-1198`, `xw->slotnum >= 0`) against `libxl__ev_xswatch_register` (`libxl_event.c:790-808, 821`) and `libxl__ev_xswatch_deregister` (`libxl_event.c:859`); `slotnum` is `use - CTX->watch_slots >= 0` while active and `-1` when idle.
- Checked arithmetic and bit-packing macros in lines 1-1267 and their call sites in `r43`:
  - `DIV_ROUNDUP(n, d)` (line 129): called only at `libxl_create.c:1154` (dom0 `maxmem_kb / 4` divided by `512`) and `libxl_arm.c:273` (ARM only, not built on x86); neither uses guest-controlled input.
  - `pfn_to_paddr(x)` (line 160): called only at `libxl_dm.c:479-480, 526, 541-542` on `xc_reserved_device_memory_map` PFNs supplied by Xen/ACPI in dom0.
  - `PCI_DEVFN(slot, func)` / `PCI_SLOT(devfn)` / `PCI_FUNC(devfn)` (lines 760-762): `PCI_DEVFN` is invoked on QMP-supplied `dev_slot` and `dev_func` at `libxl_pci.c:1378`. Because `((slot) & 0x1f)` clears all upper/sign bits prior to `<< 3` and `((func) & 0x07)` restricts function to `0..7`, arbitrary signed/out-of-range QMP integers cannot trigger negative-shift UB or overflow beyond `0..255`.
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all 1,267 lines of `libxl_internal.h:1-1267`: userspace dom0 library header with zero array indexing operations and zero guest-controlled indices.
- Leads: none.

### c. Guest memory read twice (double fetch), `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Checked all 1,267 lines: userspace dom0 header with no hypervisor guest-memory copy primitives or shared-ring reads.
- Checked macro argument re-evaluation for all function-like macros in lines 1-1267:
  - `ACCUMULATE_RC(rc_acc)` (line 157): evaluates `rc_acc` twice; checked all 5 call sites (`libxl_dm.c:3560, 3581, 3594, 3626, 3778`), all pass simple struct field `ddms->rc` with no side effects or guest memory access.
  - `LIBXL_INIT_GC(gc, ctx)` (lines 830-834): evaluates `gc` three times; callers pass local `gc` or struct field with no side effects.
  - `QEMU_BACKEND(dev)` (lines 752-757): evaluates `dev` up to 5 times; checked both call sites (`libxl_device.c:1005, 1072`), both pass `aodev->dev` with no side effects. Also checked `libxl_types_internal.idl` and confirmed `VBD3`, `XEN_9PFS`, `VIRTIO`, and `VIRTIO_DISK` are non-QEMU backends (`libxl_9pfs.c:73-75`, `libxl_disk.c:257-274`).
  - `QMP_PARAMETERS_SPRINTF` (lines 567-569): single evaluation of each argument via `libxl__qmp_param_add_string` and `GCSPRINTF`.
- Leads: none.

### d. Locking, ordering, RCU, vCPU/domain teardown races, use after free
- Checked all 14 inline functions and struct/locking contracts (`libxl__ctx.lock` lines 675-686, `libxl__ev_slowlock` lines 378-424, `libxl__ao` lines 797-828, event core comments lines 1085-1159).
- None of the 14 inline functions acquires, drops, or orders locks, frees memory, or manipulates linked lists.
- Checked event-core callers of `libxl__ev_fd_isregistered` (`libxl_event.c:381-382, 401-404, 779-781`), `libxl__ev_time_isregistered` (`libxl_event.c:576, 597, 606, 610`), `libxl__ev_xswatch_isregistered` (`libxl_domain.c:1029, 1056`), and `libxl__ev_child_inuse` (`libxl_fork.c:694`): state transitions in `libxl_event.c` and `libxl_fork.c` run under `CTX_LOCK`.
- Leads: none.

### e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grant map counts)
- Checked all 1,267 lines: userspace dom0 header; no hypervisor page, domain, RCU, or grant reference counts are present. `libxl__ao` declares refcount fields (`manip_refcnt`, `nested_progeny`, `progress_reports_outstanding`, `outstanding_killed_child` at lines 815-827), none of which is modified in lines 1-1267.
- Leads: none.

### f. Error paths that leave state half-updated
- Checked all 14 inline functions: none can fail or branch on errors. `libxl__ev_time_init` (lines 1184-1185) is the only multi-statement function; it unconditionally sets `ev->func = 0` and calls `libxl__ao_abortable_init(&ev->abrt)`.
- Leads: none.

### g. Hypercall continuations and preemption
- Checked all 1,267 lines: userspace dom0 header with no hypercall handlers, continuations, or loops.
- Leads: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked all 1,267 lines: zero `assert()`, `ASSERT()`, `BUG()`, `BUG_ON()`, `abort()`, `domain_crash()`, or `panic()` invocations appear in `libxl_internal.h:1-1267`. (`libxl__alloc_failed` at lines 210-211 is a declaration only.)
- Leads: none.

### i. Data copied to a guest that wasn't fully initialised (padding, partial structures)
- Checked all 1,267 lines: zero guest copies or serialization occur in this chunk. All structs defined in lines 1-1267 are dom0-private `libxl` state.
- Leads: none.

### j. 32-bit compat translation; PV, HVM, and PVH path differences; state of other vCPUs
- Checked all 1,267 lines: userspace 64-bit dom0 library header; no 32-bit hypercall compat translation or vCPU-state access exists here. Memory-sizing constants (`LIBXL_PV_EXTRA_MEMORY`, `LIBXL_HVM_EXTRA_MEMORY`, `LIBXL_LINUX_STUBDOM_MEM`, lines 109-110, 122) are fixed compile-time values.
- Leads: none.

### k. XSM checks for stub domains or driver domains
- Checked all 1,267 lines: userspace dom0 library header; XSM enforcement is hypervisor-side and not invoked here. `LIBXL_TOOLSTACK_DOMID` is fixed to `0` (line 115).
- Leads: none.

### l. Chunk's own XSA history (`xsa-history.tsv`)
- Checked all 6 XSAs listed in `/srv/lanes/xenwave/xsa-history.tsv` for `tools/libs/light/libxl_internal.h`:
  - `XSA-57` (`28d386fc4341`+2): added `libxl__xs_writev_perms` declaration (lines 943-946 in `r43`) to lock down PV console xenstore keys; `LIBXL_XENCONSOLE_LIMIT` (`1048576`, line 106) is passed read-only in `libxl_console.c:329, 418`. Fix declaration and constant intact.
  - `XSA-175` (`e4dccc73a36f`+14): added `be_ptr_path` member to `struct libxl__evgen_disk_eject` (line 595 in `r43`) so disk-eject handling avoids guest-writable frontend `backend` paths. Struct field intact.
  - `XSA-258` (`d8f65e68a7c1`+5): added `libxl__qemu_disk_format_string` prototype later in `libxl_internal.h` (outside lines 1-1267).
  - `XSA-368` (`b0d739f10dc`+2; `dae3c3e8b2` on upstream master): added `libxl__domain_suspend_dispose` prototype later in `libxl_internal.h` (outside lines 1-1267) for uninitialized/undisposed `libxl__domain_suspend_state` on soft reset. Verified all six event `*_init` inline functions in lines 1-1267 (`libxl__ao_abortable_init`, `libxl__ev_fd_init`, `libxl__ev_time_init`, `libxl__ev_xswatch_init`, `libxl__ev_evtchn_init`, `libxl__ev_child_init`) match the Idle sentinel checked by their corresponding `*_isregistered`/`*_inuse`/`*_deregister`/`*_cancel` functions in `libxl_event.c` and `libxl_fork.c`.
  - `XSA-409` (`7c3bbd940dd8`): added `libxl__domain_set_paging_mempool_size` prototype at the end of `libxl_internal.h` (outside lines 1-1267).
  - `XSA-443` (`9c114178ffd7`+7): added `LIBXL_BOOTLOADER_TIMEOUT` (`120`, line 105 in `r43`) and `libxl__ev_time time` in `struct libxl__bootloader_state` (outside lines 1-1267). Constant is intact and used at `libxl_bootloader.c:648`.
- Also checked the 4 Qubes `release4.3` patches touching `libxl_internal.h` (`606, 607, 612, 1014` in `meta/r43/patch-lines.json`): all modified lines (`1528`, `1734-1736`, `3632`, `4853-4854`) lie outside chunk `X43-0075` (`1-1267`).
- Also compared `r43` and `r44` across lines 1-1267: identical except for `#define LIBXL_ALTP2M_COUNT_DEFAULT (~(uint32_t)0)` added in `r44` after line 113.
- Leads: none.
