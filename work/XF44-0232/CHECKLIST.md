# Bug-Class Checklist: X44-0232 (`tools/libs/light/libxl_internal.h:1-1268`, tree r44)

Scope covered: lines 1-1268 of `tools/libs/light/libxl_internal.h` (constants, macros, typedefs, struct definitions, prototypes, and all 14 `static inline` functions). Qubes patches touching `libxl_internal.h` (`605`, `606`, `610`, `1014`) modify lines `1527`, `1733-1735`, `3581`, and `4812-4813`, all outside this chunk.

## a. Sizes, counts, and indices from a guest
- Checked constants and limits at `libxl_internal.h:94-129` (`LIBXL_XENCONSOLE_LIMIT`, timeouts, memory constants, stubdom console indices).
- Checked arithmetic and bitfield macros:
  - `DIV_ROUNDUP(n, d)` (`libxl_internal.h:130`): traced all callers in `tools/libs/light/` (`libxl_create.c:1132` on dom0 `maxmem_kb / 4`, `libxl_arm.c:298` ARM-only); no guest-controlled operand can cause `(n) + (d) - 1` wraparound or divide-by-zero.
  - `pfn_to_paddr(x)` (`libxl_internal.h:161`): traced all callers (`libxl_dm.c:510,511,557,572,573`); inputs come from Xen hypervisor RDM entries (`xc_reserved_device_memory_map`), not guest data.
  - `PCI_DEVFN(slot, func)`, `PCI_SLOT(devfn)`, `PCI_FUNC(devfn)` (`libxl_internal.h:761-763`): traced callers (`libxl_dm.c:522`, `libxl_pci.c:1127-1128,1271`); `PCI_DEVFN` masks `slot` with `& 0x1f` before shifting left by 3 and masks `func` with `& 0x07`, preventing shift UB even on QMP-returned integers in `libxl_pci.c:1271`.
- Checked struct count/size fields: `libxl__ev_qmp` (`rx_buf_size`, `rx_buf_used`, `tx_buf_len`, `tx_buf_off` at lines 545-551), `libxl__poller` (`fd_polls_allocd`, `fd_rindices_allocd` at lines 625-627), `libxl__gc` (`alloc_maxsize` at line 662), `libxl__ctx` (`watch_nslots`, `nwatches`, `watch_counter` at lines 707-709), `libxl__ev_xswatch` (`slotnum`, `counterval` at lines 313-314).
- Checked all 14 inline functions (`libxl_internal.h:280-283, 838-846, 1169-1172, 1185-1188, 1196-1199, 1230-1233, 1265-1268`): none accept guest-controlled sizes, counts, or indices.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked lines 1-1268 of `libxl_internal.h`: this is a dom0 userspace toolstack header (`libxenlight`), not hypervisor code, and contains zero array indexing expressions across all macros and all 14 inline functions.
- Leads: none.

## c. Guest memory double fetch / unchecked guest copies
- Checked lines 1-1268 of `libxl_internal.h`: no `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or shared-ring reads appear in this userspace header. None of the 14 inline functions read guest memory, xenstore values, or QMP buffers.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked lock discipline definitions and comments: `libxl__ev_slowlock` (`libxl_internal.h:376-430`), `libxl__ctx.lock` (`libxl_internal.h:676-687`), `libxl__egc` thread-affinity comment (`libxl_internal.h:771-779`), and `libxl__ao` lock rules (`libxl_internal.h:798-812`).
- Checked callers of all 12 built inline functions across `libxl_event.c`, `libxl_fork.c`, `libxl_aoutils.c`, `libxl_internal.c`, `libxl_domain.c`, `libxl_disk.c`, `libxl_dom_suspend.c`, `libxl_dm.c`, `libxl_pci.c`, `libxl_qmp.c`, `libxl_exec.c`, and `libxl.c`: initialization helpers run on caller-owned structs prior to registration, and predicates/accessors run on thread-private structs or under `CTX_LOCK`.
- Checked `libxl__ev_xswatch_init` (`libxl_internal.h:1196-1197`) against `libxl__ev_xswatch_deregister` (`libxl_event.c:841-870`): `_init` sets only `slotnum = -1` and leaves `path` untouched, whereas `libxl_event.c:866` calls `free(w->path)` outside `if (w->slotnum >= 0)`. Traced every allocation site of structs embedding `libxl__ev_xswatch` whose callers invoke `libxl__ev_xswatch_init` (directly or via `libxl__xswait_init`, `libxl__domaindeathcheck_init`, `dm_resume_init`, `libxl__logdirty_init`): every caller in r44 zero-allocates the containing struct via `GCNEW`/`libxl__zalloc` or `calloc` (`libxl.c:28`), so `w->path` is always `NULL` prior to registration.
- Leads: none.

## e. Reference counts
- Checked lines 1-1268 of `libxl_internal.h`: no Xen page, domain, RCU, or grant reference-count operations exist in this userspace header.
- Checked `libxl__ao` internal reference-count field declarations (`manip_refcnt`, `nested_progeny`, `progress_reports_outstanding`, `outstanding_killed_child` at lines 816-828) and `libxl__ao_abortable_init` (lines 280-281): none of the 14 inline functions adjust reference counts.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked all 14 inline functions: none can return an error or branch on partial state; each is a single-statement initializer, getter, or predicate.
- Checked state-machine transition contracts (`libxl__ev_slowlock` lines 390-413, `libxl__ev_qmp` lines 448-482, `libxl__xs_transaction_*` lines 1051-1070, `libxl__ev_KIND_*` lines 1100-1160) against the 6 `_init` inline functions (`libxl__ao_abortable_init`, `libxl__ev_fd_init`, `libxl__ev_time_init`, `libxl__ev_xswatch_init`, `libxl__ev_evtchn_init`, `libxl__ev_child_init`) and their corresponding `deregister`/`cancel`/`kill_deregister` implementations in `libxl_event.c` and `libxl_fork.c` (with the `libxl__ev_xswatch_init` vs `libxl_event.c:866` note recorded in item d).
- Checked `ACCUMULATE_RC(rc_acc)` (`libxl_internal.h:158`) across all 5 call sites in `libxl_dm.c:3515,3536,3549,3581,3733`, `QEMU_BACKEND(dev)` (`libxl_internal.h:753-758`) across `libxl_device.c:1005,1072` (no side-effecting macro arguments), and `QMP_PARAMETERS_SPRINTF` (`libxl_internal.h:568-570`) across all 13 call sites (all compile-time format literals).
- Leads: none.

## g. Hypercall continuations and preemption
- Checked lines 1-1268 of `libxl_internal.h`: userspace dom0 header; no hypercalls, continuations, or loops exist in this chunk.
- Leads: none.

## h. `ASSERT()`-only checks and crash/panic paths
- Checked lines 1-1268 of `libxl_internal.h`: no `ASSERT()`, `assert()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`, or `abort()` calls appear in any inline function or macro (lines 211-212 declare `_hidden void libxl__alloc_failed(...) __attribute__((noreturn))`, implemented in `libxl_internal.c`).
- Checked callers using `libxl__gc_is_real`, `libxl__ev_fd_isregistered`, `libxl__ev_time_isregistered`, `libxl__ev_xswatch_isregistered`, and `libxl__ev_child_inuse` inside `assert()` (`libxl_internal.c:81`, `flexarray.c:43`, `libxl_event.c:382`, `libxl_aoutils.c:41,538`, `libxl_exec.c:273,284`, `libxl_internal.c:774`, `libxl.c:159-161`): these enforce internal dom0 API invariants rather than validating guest input.
- Leads: none.

## i. Uninitialised data copied to a guest
- Checked lines 1-1268 of `libxl_internal.h`: all structs and inline functions are dom0-internal (`libxl__ev_*`, `libxl__ctx`, `libxl__gc`, `libxl__egc`, `libxl__ao`, `libxl__poller`, `libxl__device`); nothing copies structs or buffers to guest memory.
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked lines 1-1268 of `libxl_internal.h`: userspace dom0 x86_64 header; no 32-bit hypercall compat translation or vCPU state access exists in this chunk. Checked PV/HVM/stubdom constants at lines 109-128 (`LIBXL_PV_EXTRA_MEMORY`, `LIBXL_HVM_EXTRA_MEMORY`, `STUBDOM_CONSOLE_*`, `LIBXL_LINUX_STUBDOM_MEM`, `PVSHIM_*`).
- Leads: none.

## k. XSM checks
- Checked lines 1-1268 of `libxl_internal.h`: userspace dom0 toolstack header, not hypervisor XSM enforcement.
- Checked `scope.tsv` reachability note (`class G`: "libxl reads xenstore nodes a guest (its own `/local/domain/<id>/` tree), a stub domain (`device-model/<id>/`) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"): accurate at the whole-file level because guest-facing `libxl_*.c` compilation units include `libxl_internal.h` and call 12 of the 14 inline helpers in this chunk; however, lines 1-1268 themselves perform no xenstore, QMP, or guest-input reads and contain only dom0-internal state initializers, getters, and predicates (plus 2 unbuilt inline predicates).
- Leads: none.

## l. Chunk XSA history
- Checked all 6 XSAs listed for `tools/libs/light/libxl_internal.h` in `xsa-history.tsv` against upstream commits on `aws` (`/srv/qubes-lab/repos/xen`):
  - `XSA-57` (`28d386fc4341`): added `libxl__xs_writev_perms` prototype (`libxl_internal.h:944-947`).
  - `XSA-175` (`e4dccc73a36f`, `481dddb63b`, `811b188add`): added `libxl__evgen_disk_eject.be_ptr_path` (`libxl_internal.h:596`) and `libxl__backendpath_parse_domid` prototype (`libxl_internal.h:964-965`).
  - `XSA-258` (`d8f65e68a7c1`): added `libxl__qemu_disk_format_string` prototype outside this chunk.
  - `XSA-368` (`dae3c3e8b2` / `b0d7739f10dc`): added `libxl__domain_suspend_dispose` prototype outside this chunk to fix uninitialized `dsps.qmp` on soft reset; checked the same class (uninitialized event-struct fields before dispose/deregister) across all 6 `_init` inline helpers in lines 1-1268 (`libxl__ao_abortable_init`, `libxl__ev_fd_init`, `libxl__ev_time_init`, `libxl__ev_xswatch_init`, `libxl__ev_evtchn_init`, `libxl__ev_child_init`) and verified all callers of `libxl__ev_xswatch_init` zero-initialize their structs.
  - `XSA-409` (`7c3bbd940dd8`): added `libxl__domain_set_paging_mempool_size` prototype outside this chunk.
  - `XSA-443` (`9c114178ffd7`, `1f762642d2`): added `LIBXL_BOOTLOADER_TIMEOUT` (`libxl_internal.h:105`) and prototypes outside this chunk.
- Checked `LIBXL__LOG*` `#else` branch (`libxl_internal.h:148-150`): contains a dead typo (`LIBXLD__LOG*` instead of `LIBXL__LOGD*`), unreachable because `LIBXL__LOGGING_ENABLED` is unconditionally defined at line 132.
- Leads: none.
