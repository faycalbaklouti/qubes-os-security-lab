# EXP-U4 Audited-Clean Surfaces (`covered-clean.md`)

Every component, package version, file/function, and cross-boundary attack path below was audited line by line against shipped Qubes OS R4.3.2 (`perf3bm`: `libvirt-1000:10.5.0-3.fc41`, `xen-hypervisor-2001:4.19.6-7.fc41`) and upstream HEAD (`libvirt.git` `master`, `xen.git` `stable-4.19` `43da705865` & `staging` `fd1959f8f6`) and verified clean.

## 1. dom0 `libvirt` (`src/libxl/`, `src/node_device/`, `src/util/virpci*.c`) & `qubes-core-libvirt` (`0001..0019`)

- **Guest console & channel PTY path injection (`src/libxl/libxl_domain.c:1062-1116, 1168-1199`, `src/libxl/libxl_driver.c:4945-5002`, `xen/tools/libs/light/libxl_console.c:19-131, 604-677`):**
  - *Attack hypothesis:* Compromised guest overwrites `console/tty`, `serial/<n>/tty`, or `device/console/<n>/tty` in XenStore with `/etc/shadow` or `/dev/mem` so `libxlConsoleCallback()` / `libxlDomainOpenConsole()` opens an arbitrary dom0 file.
  - *Why clean:* `libxl__device_console_add()` places `tty`, `output`, `type`, `port`, and `ring-ref` in `ro_front` (XSA-175). Live inspection on `perf3bm` (`xenstore-ls -p /local/domain/83/console`) confirmed `tty = "/dev/pts/0" (n0,r83)` — owned by `dom0` (`n0`) and read-only to the guest (`r83`). `libxl_device_channel_list()` enumerates `/libxl/<domid>/device/console` (`(n0)` only, inaccessible to guests).
- **`libxlDomainEventHandler()` lifecycle & soft-reset callbacks (`src/libxl/libxl_domain.c:405-657`):**
  - *Attack hypothesis:* Guest rapid shutdown/reboot/soft-reset races `virDomainObj` locking or `libxl_event` freeing.
  - *Why clean:* Each `DOMAIN_SHUTDOWN` / `DOMAIN_DEATH` event spawns a worker that looks up `vm` by `domid` via `virDomainObjListFindByID()` (acquiring a ref + lock) and serializes state transitions under `virDomainObjBeginJob(vm, VIR_JOB_MODIFY)` before freeing `ev` and `shutdown_info`.
- **`qubes-core-libvirt` Patch `0015` (`libxlMakeDisk` / `libxlMakeNic` `trusted` flag, `src/libxl/libxl_conf.c:1257, 1473`):**
  - *Why clean:* Sets `x_disk->trusted` and `x_nic->trusted` strictly to `l_disk->domain_name == NULL` (true only when backend is `dom0`, false whenever backend lives in `sys-net`, `sys-usb`, or another driver domain).
- **`qubes-core-libvirt` Patch `0018` (`libxlMakeVfbList` skipped `vkb` init for `qubes` graphics, `src/libxl/libxl_conf.c:1627-1660`):**
  - *Why clean:* `x_vkbs = g_new0(libxl_device_vkb, nvfbs)` zero-initializes all `nvfbs` entries, and `d_config->num_vkbs = nvkbs` bounds subsequent `libxl` iteration to initialized `vkb` entries only; on error `libxl_device_vkb_dispose()` on zeroed entries is a safe `free(NULL)` no-op.
- **`qubes-core-libvirt` Patch `0019` (`virPCIDeviceIsOnRootBus`, `src/util/virpci.c:1082-1162`):**
  - *Why clean:* Resolves `/sys/bus/pci/devices/<sbdf>` via `virFileResolveLink()` in root-owned sysfs, extracts `g_path_get_basename(g_path_get_dirname(canonicalPath))`, and checks `sscanf(parentName, "pci%x:%x", &domain, &bus) == 2` with `g_autofree` cleanup on all paths.
- **`node_device_udev.c` (`udevProcessPCI`, `udevProcessUSBDevice`, `udevProcessStorage`, `src/node_device/node_device_udev.c:421-1100`):**
  - *Why clean:* All integer sysfs/udev attributes are parsed through `virStrToLong_ui` / `virStrToLong_ullp` with base validation, string properties are copied with `g_strdup` and escaped via `virBufferEscapeString` during XML formatting, and `pciaccessMutex` serializes `pci_get_strings()`.

## 2. Xen `x86_emulate/` + `hvm/emulate.c` (`17,805` LoC)

- **FPU / SIMD / AVX-512 lazy-FPU & XCR0 gating (`xen/arch/x86/x86_emulate/x86_emulate.c`, `fpu.c`, `0fae.c`, `blk.c`):**
  - *Attack hypothesis:* Missing `get_fpu()` before executing an instruction stub or inline `asm` touching x87/MMX/SSE/YMM/ZMM registers (the XSA-542 `VCVTPS2PH` and `867580e850` `FEMMS` bug class).
  - *Why clean:* Automated + manual audit of every `get_stub()`, `invoke_stub()`, and `mmvalp` site across `x86_emulate.c`, `fpu.c`, `0fae.c`, and `blk.c` confirmed all SIMD/FPU stubs acquire the matching `X86EMUL_FPU_{fpu,wait,mmx,xmm,ymm,opmask,zmm}` state first; the remaining `get_stub()` sites without `get_fpu()` (`lines 6917, 6946, 7974, 8078, 8512`: BMI1/BMI2 `andn`/`bzhi`/`pext`/`pdep`/`bextr`/`shlx`, TBM `XOP`, and `cmpccxadd`) are pure GPR instructions that architecturally do not touch FPU/XSTATE or fault on `CR0.TS=1`.
- **Null hook dereferences across partial `x86_emulate_ops` tables (`x86_emulate.c`, `0f01.c`, `0fae.c`, `0fc7.c`, `fpu.c`):**
  - *Why clean:* Audited every `ops->hook(...)` call against all six `x86_emulate_ops` tables in Xen (`hvm_emulate_ops`, `hvm_emulate_ops_no_write`, `hvm_shadow_emulator_ops`, `priv_op_ops`, `ptwr_emulate_ops`, `mmio_ro_emulate_ops`). In `far_call:` (`x86_emulate.c:2056-2066`), `load_seg()` (`line 1124`) checks `if (!ops->write_segment) return X86EMUL_UNHANDLEABLE;` before `ops->write_segment()` is reached. `ops->read` and `ops->insn_fetch` are non-NULL in every table.
- **Multi-cycle MMIO cache & page-split handling (`xen/arch/x86/hvm/emulate.c:1050-1375`):**
  - *Why clean:* `linear_read()` and `linear_write()` split cross-page accesses at `PAGE_SIZE - offset` before calling `hvmemul_linear_mmio_access()`, `hvmemul_find_mmio_cache()` bounds `skip < hvio->mmio_cache[0]->space` and `i < ARRAY_SIZE(hvio->mmio_cache)`, and conflicting write values on replay trigger `domain_crash(current->domain)` (`line 1060`).

## 3. Xen `hvm/` Device Models (`vlapic.c`, `rtc.c`, `pmtimer.c`, `stdvga.c`, `viridian/`) & `vmx/` / `svm/`

- **Viridian persistent guest page mappings (`viridian_map_guest_page`, `xen/arch/x86/hvm/viridian/viridian.c:1047-1093`):**
  - *Attack hypothesis:* Guest maps `VP_ASSIST_PAGE`, `SIMP`, or `REFERENCE_TSC` and then frees the backing MFN via `XENMEM_decrease_reservation` while Xen retains `__map_domain_page_global()` write access (Advisory `00a` / XSA-535 class).
  - *Why clean:* `viridian_map_guest_page()` holds both a general page reference (`get_page_from_gfn`) and a `PGT_writable_page` type reference (`get_page_type`) until `viridian_unmap_guest_page()` calls `put_page_and_type()`, preventing the MFN from returning to the heap even if removed from the guest P2M.
- **Viridian `send_ipi` / `hv_vpset_to_vpmask` (`viridian.c:585-662, 787-806`):**
  - *Why clean:* `hv_vpset_nr_banks()` is at most `64` (`hweight64`), bounded against `sizeof(union hypercall_vpset)` (`line 628`), `vpmask_set()` bounds `vp < HVM_MAX_VCPUS`, and `send_ipi()` iterates up to `currd->max_vcpus` (for HVM domains all `d->vcpu[0..max_vcpus-1]` are allocated during `XEN_DOMCTL_max_vcpus` before any vCPU runs).
- **`stdvga.c` (`xen/arch/x86/hvm/stdvga.c:40-105`):**
  - *Why clean:* `stdvga_mem_accept()` accepts only single-count (`p->count == 1`), non-pointer (`!p->data_is_ptr`) writes strictly within `[0xa0000, 0xc0000)` (`ioreq_mmio_first_byte` / `ioreq_mmio_last_byte` both checked), preventing `stdvga_mem_read` or straddling writes from ever being accepted.
- **`rtc.c`, `pmtimer.c`, `vlapic.c`:**
  - *Why clean:* `rtc.c` bounds `cmos_index < RTC_CMOS_SIZE` under `s->lock` and kills all timers after `spin_barrier(&s->lock)` in `rtc_deinit()`; `pmtimer.c` protects `acpi->pm1a_{sts,en}` under `s->lock` and uses atomic reads/writes for `tmr_val`; `vlapic.c` bounds xAPIC MMIO `offset <= APIC_TDCR` with `(alignment + len) <= 4`, sanitizes x2APIC `reg` with `array_index_nospec`, and kills `init_sipi.tasklet` before freeing `regs_page`.

## 4. Xen `mm/` & `common/` (`event_channel.c`, `event_fifo.c`, `memory.c`, `vmap.c`, `argo.c`, `oxenstored`)

- **Shipped Qubes R4.3.2 attack-surface elimination (`qubes-vmm-xen/config` & `xen.spec.in`):**
  - Verified that `CONFIG_SHADOW_PAGING`, `CONFIG_MEM_PAGING`, `CONFIG_MEM_SHARING`, `CONFIG_ARGO`, `CONFIG_PV32`, and `oxenstored` (`%define build_ocaml 0`) are **not compiled** in Qubes OS R4.3.2.
- **Event channels & FIFO ABI (`xen/common/event_channel.c`, `xen/common/event_fifo.c`):**
  - *Why clean:* `evtchn_fifo_init_control()` bounds `offset <= PAGE_SIZE - sizeof(evtchn_fifo_control_block_t)` with `array_index_nospec` and 8-byte alignment check, `map_guest_page()` pins both `get_page_from_gfn` and `PGT_writable_page`, `double_evtchn_lock()` orders locks by pointer address, and `011509a0c2` serializes FIFO `expand_array` against `evtchn_reset`.
- **Memory & P2M (`xen/common/memory.c`, `compat/memory.c`, `xen/arch/x86/mm/p2m.c`, `p2m-ept.c`, `p2m-pt.c`, `altp2m.c`, `vmap.c`):**
  - *Why clean:* `p2m_add_foreign()` and `xenmem_add_to_physmap_one()` hold extra page references across `guest_remove_page()` (XSA-535) and reject `p2m_is_special` slots (`4565af2182`); `guest_remove_page()` rejects `is_special_page(page)` in `staging` (`1c07278d90`); `altp2m` enabling (`HVM_PARAM_ALTP2M`) is gated on `xsm_hvm_param_altp2mhvm(XSM_PRIV, d)` (dom0-only); `vmap.c` (`__vmap`, `vmalloc`, `xvmalloc`) is internal-only with overflow-checked `nr * granularity`.
- **`oxenstored` (`tools/ocaml/xenstored/process.ml`) & `argo.c` (upstream check):**
  - *Why clean:* Privileged ops (`do_debug`, `do_introduce`, `do_release`, `do_resume`, `do_set_target`, `do_isintroduced`) enforce `Connection.is_dom0 con`; `3f22c5d131` resets watches/transactions and trims history on reconnect; `argo.c` enforces `XEN_ARGO_MAXIOV <= 8` and page-aligned `XEN_ARGO_MAX_RING_SIZE` under 3-level lock assertions.
