# Chunk X44-0013 Findings

Chunk: `X44-0013` | tree `r44` (Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`)
Files: `xen/arch/x86/x86_64/domain.c:1-138`, `xen/arch/x86/x86_64/entry-fred.S:1-73`

---

## LEAD X44-0013-01 | xen/arch/x86/x86_64/domain.c:111 | compat_vcpu_op() updates remote vCPU secondary time area without pausing or locking, racing with physical time area teardown (unpatched XSA-552 in r44)

### Path from attacker to line
1. An unprivileged HVM or PVH guest with at least 2 vCPUs switches a vCPU (`v0`) to 32-bit compatibility mode, 16-bit mode, or real mode at CPL 0 and issues `VMCALL`/`VMMCALL` with `%eax = __HYPERVISOR_vcpu_op` (24), `%ebx = VCPUOP_register_vcpu_time_memory_area` (13), `%ecx = 1` (targeting remote vCPU `v1 != current`), and `%edx = arg`.
2. `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:105-177`) checks `!hvm_get_cpl(curr)` (line 126), sees `mode != X86_MODE_64BIT`, sets `curr->hcall_compat = true` (line 174), and dispatches via `call_handlers_hvm32()` (`xen/arch/x86/hvm/hypercall.c:175`, or `213` from a multicall) and `xen/include/hypercall-defs.c:260` (`vcpu_op` -> `compat:1` for `hvm32`) to `compat_vcpu_op()` (`xen/arch/x86/x86_64/domain.c:32`).
3. `compat_vcpu_op()` resolves `v = domain_vcpu(d, vcpuid)` (`domain.c:38`), enters `case VCPUOP_register_vcpu_time_memory_area:` (`domain.c:96`), copies `area.addr.h` (`domain.c:101`), passes `compat_handle_okay()` (`domain.c:105`, always true when `paging_mode_external(d)`), writes `v->arch.time_info_guest` (`domain.c:109`), and calls `force_update_vcpu_system_time(v)` (`domain.c:111`).
4. `force_update_vcpu_system_time(v)` (`xen/arch/x86/time.c:1845`) -> `__update_vcpu_system_time(v, 1)` (`xen/arch/x86/time.c:1757-1786`) -> `update_secondary_system_time(v, &_u)` (`xen/arch/x86/time.c:1803-1814`) reads `map = v->arch.time_guest_area.map` (`time.c:1807`) and calls `write_time_guest_area(map, u)` (`time.c:1812`, writing `map->version` and `*map = *src` at `time.c:1792-1800`).
5. Concurrently, `v1` (or another vCPU) invokes `VCPUOP_register_vcpu_time_phys_area` (`compat_vcpu_op()` at `domain.c:118-119` -> `do_vcpu_op()` at `xen/arch/x86/domain.c:1710-1725`, or 64-bit `do_vcpu_op()` directly) with `area.addr.p = ~0ULL` (or a replacement GFN). `map_guest_area()` (`xen/common/domain.c:1848-1958`) skips `vcpu_pause(v)` when called on `v1 == current` (`common/domain.c:1894`), swaps out `v1->arch.time_guest_area.{pg,map}` under `domain_lock(d)` (`common/domain.c:1907-1921`), and calls `unmap_domain_page_global()` and `put_page_and_type(pg)` (`common/domain.c:1953-1954`). (In addition, `compat_vcpu_op()` at `domain.c:77-94` and `118-119` still allows remote `v != current` calls to `VCPUOP_register_runstate_phys_area` and `VCPUOP_register_vcpu_time_phys_area`, matching part 1 of XSA-552.)

### What the attacker controls and what goes wrong
The guest controls `vcpuid` (selecting a remote running `v != current`), the physical page registered/unregistered via `VCPUOP_register_vcpu_time_phys_area` (including its 8-byte-aligned page offset), and the timing of concurrent hypercalls on two vCPUs.

Quoted code (`xen/arch/x86/x86_64/domain.c:96-114`):
```c
    case VCPUOP_register_vcpu_time_memory_area:
    {
        struct compat_vcpu_register_time_memory_area area = { .addr.p = 0 };

        rc = -EFAULT;
        if ( copy_from_guest(&area.addr.h, arg, 1) )
            break;

        if ( area.addr.h.c != area.addr.p ||
             !compat_handle_okay(area.addr.h, 1) )
            break;

        rc = 0;
        guest_from_compat_handle(v->arch.time_info_guest, area.addr.h);

        force_update_vcpu_system_time(v);

        break;
    }
```

Quoted callee (`xen/arch/x86/time.c:1803-1814`):
```c
bool update_secondary_system_time(struct vcpu *v,
                                  struct vcpu_time_info *u)
{
    XEN_GUEST_HANDLE(vcpu_time_info_t) user_u = v->arch.time_info_guest;
    struct vcpu_time_info *map = v->arch.time_guest_area.map;
    struct guest_memory_policy policy = { .nested_guest_mode = false };

    if ( map )
    {
        write_time_guest_area(map, u);
        return true;
    }
```

Consequences:
- **Use-after-free write to unmapped vmap address or released page (`shown`)**: `compat_vcpu_op()` at line 111 neither restricts `v == current`, nor pauses `v`, nor holds `domain_lock(d)`. `update_secondary_system_time()` loads `map = v->arch.time_guest_area.map` without holding a page reference or lock while `map_guest_area()` concurrently calls `unmap_domain_page_global()` and `put_page_and_type(pg)` (`xen/common/domain.c:1953-1954`). `write_time_guest_area(map, u)` then writes 32 bytes (`struct vcpu_time_info`) through the stale `map` pointer.
- **Fatal Ring-0 page fault / host crash on debug builds or above-directmap MFNs (`shown`)**: When `map_domain_page_global()` (`xen/arch/x86/domain_page.c:297-310`) uses `vmap()` (all `!NDEBUG` builds, or MFNs above `PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` in release builds), `unmap_domain_page_global()` calls `vunmap()`, so `write_time_guest_area(map, u)` hits an unmapped Ring-0 virtual address (`#PF` panic) or a reused vmap slot.
- **Post-free directmap write / cross-domain or Xen heap page corruption on release builds (`inferred`)**: In `NDEBUG` release builds (Qubes default) for directmap MFNs (`domain_page.c:304-307`), `unmap_domain_page_global()` is a no-op while `put_page_and_type(pg)` releases the `PGT_writable_page` type reference and page reference. If the guest releases `pg` via `XENMEM_decrease_reservation` before `write_time_guest_area(map, u)` finishes, the 32-byte write lands at a guest-chosen 8-byte-aligned offset inside a freed or reallocated page.
- **Unsynchronized remote `update_guest_memory_policy(v, &policy)` and wrong-vCPU copy when `map == NULL` (`shown`)**: When `v->arch.time_guest_area.map == NULL` and `v != current`, `update_secondary_system_time()` mutates remote `v`'s nested-HVM guest mode without pausing `v` (if nested HVM is enabled) and writes to `current`'s linear address space via `__copy_to_guest()`, while `collect_time_info()` reads `current`'s pCPU `cpu_time`.
- **Companion remote physical area registration (`shown`)**: `compat_vcpu_op()` at `domain.c:85` (`VCPUOP_register_runstate_phys_area`) and `domain.c:118-119` (`VCPUOP_register_vcpu_time_phys_area`) also omit the `v != current` `-EXDEV` check added by XSA-552 part 1.

### Preconditions under Qubes defaults
- Domain type: any unprivileged PVH AppVM or HVM qube (driver domain or normal qube) with `>= 2` vCPUs (`qubes-core-admin/qubes/vm/qubesvm.py:903` defaults `vcpus = 2`).
- Xen config: `CONFIG_COMPAT=y` and `CONFIG_HVM=y` (`r44/xen/.config:25, 46`); `XSM` is off (`# CONFIG_XSM is not set`, line 83); `VCPUOP_register_vcpu_time_phys_area` is unconditionally enabled (`if ( 0 )` at `xen/arch/x86/domain.c:1715`).
- What could not be established by source review alone: the exact win-rate of racing `XENMEM_decrease_reservation` + page reallocation inside the `NDEBUG` directmap write window on release builds (on debug builds, `vunmap()` makes the Ring-0 `#PF` immediately observable). Note also that Qubes R4.4 is unreleased, while Qubes R4.3 (`r43`, `xen-hypervisor-4.19.6-9`) already applies XSA-552.

### Decisive observation for a lab test
On a 2-vCPU HVM or PVH guest running on `r44`, have vCPU 1 loop registering and unregistering (`~0ULL`) a guest page with `VCPUOP_register_vcpu_time_phys_area(1, ...)` while vCPU 0 (in 32-bit compat mode) loops calling `compat_vcpu_op(VCPUOP_register_vcpu_time_memory_area, 1, ...)`. On a debug build (or high-RAM vmap page), observe a Ring-0 `FATAL PAGE FAULT` in `update_secondary_system_time()` called from `compat_vcpu_op()`. On a release build with directmap tracing/page-scrub checks, observe a write to `map` occurring after `put_page_and_type(pg)` returns in `map_guest_area()`. With XSA-552 applied, remote `VCPUOP_register_*_phys_area` returns `-EXDEV` and `update_vcpu_time_handle()` skips `force_update_vcpu_system_time()` for `v != current`, eliminating both faults and late writes.

### Duplicate search
- **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, `QubesOS/xen` `dev-qubes` at `119f9b8f47`)**: `git blame -L 80,125 xen/arch/x86/x86_64/domain.c` shows lines 82-99 (`d5df44275e7`, 2023-10-02) and lines 101-119 (`b726541d94b`, 2022-09-29, `force_update_vcpu_system_time(v)`) are **still unpatched** on `dev-qubes` (only `8b0a70ddd2` for NULL runstate deregistration was added later). Upstream `stable-4.22` (`59e7e39179`) and `staging` already carry XSA-552.
- **`xsa-history.tsv`**: `xen/arch/x86/x86_64/domain.c` explicitly lists `XSA-552` (`XSA-552:0f55dac2b9df(+13)`).
- **Tracker (`/srv/qubes-lab/tracker`)**: Confirmed **duplicate of published XSA-552 / CVE-2026-142569 / QSB-131** (published 2026-12-15 19:21 UTC) and earlier lab records `work/XK-e2e2/` (`11327-02`, withdrawn in `JUDGE-QUEUE/held/XKe2e2-xen-02-vcpu-time-remote-update.md`) and `work/EXP-U67/SUMMARY.md` (`EXP-U67-N01`, noting that Qubes R4.4 `qubes-vmm-xen` `main` `4.22.0-1` `9b0525df` does not yet apply XSA-552).

### Comparison with `r43`
`r43` (`xen-4.19.6-9`) does **not** have this bug: Qubes patches `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch` add `if ( v != current ) { rc = -EXDEV; break; }` to `VCPUOP_register_runstate_phys_area` and replace `v->arch.time_info_guest = ...; force_update_vcpu_system_time(v);` with `update_vcpu_time_handle(v, h)` (which pauses remote `v` via `hypercall_deadlock_mutex` + `vcpu_pause(v)` and only calls `force_update_vcpu_system_time(v)` when `v == current`).

### Variants (`xenidx.py`)
Ran `xenidx.py similar r44:xen/arch/x86/x86_64/domain.c:compat_vcpu_op -k 12` and `xenidx.py query --tree r44 "register guest physical or virtual vcpu area and update remote vcpu without locking or pausing" -k 12`. Checked top hits:
- `xen/arch/x86/domain.c:do_vcpu_op` (similar rank 2, 0.9242; query rank 3, 0.7750): **same defect** in `r44` at line 1705 (`force_update_vcpu_system_time(v)` without `v == current`/pause/lock) and line 1722 (`VCPUOP_register_vcpu_time_phys_area` without `-EXDEV`); reachable from 64-bit HVM/PVH and PV64 stubdoms; fixed by XSA-552 in `r43`/`stable-4.22`.
- `xen/common/domain.c:map_guest_area` (query rank 1, 0.7942; similar rank 11, 0.7711): **companion defect** in `r44` at line 1944 (`force_update_vcpu_system_time(v)` called for `vcpu_info_area` after `domain_unlock(d)` even when `v != current`); fixed by XSA-552 in `r43`/`stable-4.22`.
- `xen/common/domain.c:common_vcpu_op` (similar rank 4, 0.8779; query rank 8, 0.7330): **part 1 variant** in `r44` at line 2358 (`VCPUOP_register_runstate_phys_area` allows `v != current`); fixed by XSA-552 in `r43`/`stable-4.22`.
- `xen/common/compat/domain.c:compat_common_vcpu_op` (similar rank 3, 0.9026): delegates `VCPUOP_register_vcpu_info` to `common_vcpu_op`; no direct `time_guest_area` or `runstate_phys_area` handling.
- `xen/common/domain.c:update_runstate_area` (similar rank 7, 0.7779) and `runstate_area_populate` (rank 9/10): only called on `v == current` or under `domain_lock(d)` with `v` paused.

### Optional features / modes and Qubes defaults
| Feature / parameter | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| `CONFIG_COMPAT` | `y` | `qubes-vmm-xen/config:46` (`r44/xen/.config:46`) | No |
| `CONFIG_HVM` | `y` | `qubes-vmm-xen/config:25` (`r44/xen/.config:25`) | No |
| `CONFIG_PV32` | disabled (`not set`) | `qubes-vmm-xen/config:23` (`r44/xen/.config:23`) | No |
| `virt_mode` (PVH/HVM) | `pvh` (AppVMs), `hvm` (PCI/driver VMs) | `qubes-core-admin/qubes/vm/qubesvm.py:263, 268` | No |
| 32-bit compat hypercall mode on HVM/PVH vCPU | Always available | Guest controls CS/GDT/CR0/EFER (`hvm_hypercall` `xen/arch/x86/hvm/hypercall.c:113-177`) | Yes (guest kernel) |
| `vcpus` | `2` | `qubes-core-admin/qubes/vm/qubesvm.py:903` | No |
| `VCPUOP_register_vcpu_time_phys_area` | Always enabled | `xen/arch/x86/domain.c:1715` (`if ( 0 )`) | Always on |
| `CONFIG_XSM` | disabled (`not set`) | `qubes-vmm-xen/config:83` (`r44/xen/.config:83`) | No |
| `CONFIG_DEBUG` | disabled (`not set`, `NDEBUG` release build) | `r44/xen/.config` (`# CONFIG_DEBUG is not set`) | No |

### Ratings
- `defect: high` — Confirmed unsynchronized use-after-free / concurrent unmap-vs-write race on `v->arch.time_guest_area.map` (published XSA-552 / CVE-2026-142569) still unpatched in `r44`.
- `trigger under Qubes defaults: high` — Any default 2-vCPU PVH AppVM or HVM qube on `r44` can reach both racing hypercalls without special config (note: already fixed in `r43` / Qubes R4.3 `4.19.6-9`; R4.4 is unreleased).

---

## LEAD X44-0013-02 | xen/arch/x86/x86_64/entry-fred.S:53 | eretu_exit_to_guest() omits EFRAME_eflags sanitization (IF=1, clear IOPL/VM), allowing PV64 SYSENTER to return to Ring 3 with hardware interrupts disabled

### Path from attacker to line
1. An unprivileged PV64 guest (such as a compromised Qubes PV64 `stubdom-linux` device model for `sys-net`/`sys-usb` or an unprivileged Ring-3 user process inside it) running on an Intel FRED-enabled Xen host (`fred=1`) executes a single `SYSENTER` (`0f 34`) instruction.
2. Hardware delivers the Ring-3 FRED event (`X86_ET_OTHER`, `vector = 2`) to `entry_FRED_R3` (`xen/arch/x86/x86_64/entry-fred.S:13`), which calls `entry_from_pv()` (`entry-fred.S:17` -> `xen/arch/x86/traps.c:2275`).
3. In `entry_from_pv()`, `case X86_ET_OTHER:` -> `case 2: /* SYSENTER */` (`xen/arch/x86/traps.c:2439-2467`) executes `regs->eflags &= ~(X86_EFLAGS_VM | X86_EFLAGS_IF);` (`traps.c:2458`) and injects either `X86_EXC_GP` (when `sysenter_callback_eip == 0`, line 2463) or `CALLBACKTYPE_sysenter` (line 2465) via `VCPU_trap_bounce`.
4. `entry_FRED_R3` jumps to `test_all_events` (`entry-fred.S:29` -> `xen/arch/x86/x86_64/entry.S:66`), which invokes `create_bounce_frame` (`entry.S:111` -> `entry.S:540-638`). `create_bounce_frame` clears `AC|VM|RF|NT|TF` (`entry.S:621-622`) without setting `X86_EFLAGS_IF`, leaving `UREGS_eflags.IF == 0`.
5. `test_all_events` jumps to `restore_all_guest` (`entry.S:91` -> `entry.S:181`), whose first instruction `ALTERNATIVE "", "jmp eretu_exit_to_guest", X86_FEATURE_XEN_FRED` (`entry.S:184`) jumps to `eretu_exit_to_guest` (`xen/arch/x86/x86_64/entry-fred.S:35-54`), bypassing IDT `restore_all_guest`'s `andl $~(X86_EFLAGS_IOPL | X86_EFLAGS_VM)` and `orb $X86_EFLAGS_IF >> 8` (`entry.S:235-236, 268-269`).
6. `eretu_exit_to_guest` pops GPRs and executes `eretu` (`entry-fred.S:53`) directly with `EFRAME_eflags.IF == 0`.

### What the attacker controls and what goes wrong
The PV64 guest controls execution of `SYSENTER` and the code executed at its registered `#GP` handler or `sysenter_callback_eip`.

Quoted code (`xen/arch/x86/x86_64/entry-fred.S:35-54`):
```asm
FUNC(eretu_exit_to_guest)
        /*
         * PV guests aren't aware of FRED.  If Xen in IDT mode would have used
         * a SYSRET instruction, preserve the legacy behaviour for %rcx/%r11
         */
        testb   $TRAP_syscall >> 8, UREGS_entry_vector + 1(%rsp)

        POP_GPRS /* Preserves flags */

        cmovnz  EFRAME_rip(%rsp), %rcx
        cmovnz  EFRAME_eflags(%rsp), %r11

        /*
         * Exceptions here are handled by redirecting either to
         * entry_FRED_R3() (for an error to be passed to the guest), or to
         * eretu_error_dom_crash() (for a Xen error handling guest state).
         */
LABEL(eretu, 0)
        eretu
END(eretu_exit_to_guest)
```

Quoted caller setting `IF = 0` (`xen/arch/x86/traps.c:2456-2466`):
```c
            regs->ssx = FLAT_USER_SS;
            regs->rsp = 0;
            regs->eflags &= ~(X86_EFLAGS_VM | X86_EFLAGS_IF);
            regs->csx = 3;
            regs->rip = 0;

            if ( !curr->arch.pv.sysenter_callback_eip )
                pv_inject_hw_exception(X86_EXC_GP, 0);
            else
                pv_inject_callback(CALLBACKTYPE_sysenter);
```

Unlike IDT `restore_all_guest` (`entry.S:235-236, 268-269`), `eretu_exit_to_guest` does not force `X86_EFLAGS_IF = 1` (nor clear `IOPL|VM`) before `eretu`. Per the FRED specification (and reflected in `handle_eretu_event()`'s check `(gregs->rflags & 0xffffffffffc2b02aUL) != 2` at `traps.c:2536`, where bit 9 `IF = 0x200` is clear in the mask), `ERETU` accepts `RFLAGS.IF == 0` without faulting.

Consequences:
- **PV64 guest executes in Ring 3 with hardware `RFLAGS.IF == 0` (`shown`)**: `eretu` enters the PV64 guest's `#GP` or `sysenter` callback handler with physical CPU interrupts disabled (`RFLAGS.IF = 0`), violating Xen's PV invariant (`traps.c:2315`).
- **Physical CPU hard lockup and host-wide deadlock / watchdog panic on release builds (`inferred`)**: A guest `#GP`/`sysenter` handler that loops without trapping keeps hardware interrupts masked indefinitely on that pCPU, blocking timer ticks, scheduler preemption, and cross-CPU TLB shootdown IPIs (`flush_area_mask`), stalling dom0/other pCPUs and tripping the NMI watchdog.
- **Hypervisor debug `ASSERT` crash (`shown`)**: If the PV64 guest executes a trapped privileged instruction while `RFLAGS.IF == 0` (before `do_iret` restores `IF = 1`), `pv_emulate_privileged_op()` (`xen/arch/x86/pv/emul-priv-op.c:1382`) hits `ASSERT(regs->eflags & X86_EFLAGS_IF)`.

### Preconditions under Qubes defaults
- Hardware and boot option: requires a FRED-capable **Intel** CPU AND explicit `fred=1` on the Xen command line. `traps-setup.c:394-395` sets `opt_fred = (boot_cpu_data.x86_vendor == X86_VENDOR_AMD) && !pv_shim` when `fred=` is unspecified, so Intel FRED is opt-in (`opt_fred = 0` by default). On AMD FRED CPUs (where `opt_fred = 1` by default), AMD64 hardware raises `#UD` on `SYSENTER` in Long Mode / compatibility mode rather than delivering FRED `X86_ET_OTHER` vector 2.
- Domain type: any PV64 guest (Qubes runs PV64 `stubdom-linux` device models by default for HVM qubes including `sys-net` and `sys-usb` per `qubes-core-admin/qubes/vm/qubesvm.py:2512` and `templates/libvirt/xen.xml:196-224`).
- XSM: off by default (`# CONFIG_XSM is not set`).
- What could not be established by source review alone: whether any non-`SYSENTER` PV64 path can also reach `eretu_exit_to_guest` with `IF=0` on AMD FRED (checked `do_iret`, `arch_set_info_guest`, `pv_emulate_privileged_op`, `dom0_build.c`, and `create_bounce_frame`: all other PV64 paths preserve or set `X86_EFLAGS_IF = 1`).

### Decisive observation for a lab test
On an Intel FRED system (or FRED-capable emulator) booted with `fred=1`, have a PV64 guest execute `SYSENTER` and inspect `RFLAGS` (`pushfq`) inside its `#GP` or `sysenter` callback handler (and/or run a trapped privileged op on a debug build). Observe `RFLAGS & 0x200 == 0` under `fred=1` vs `RFLAGS & 0x200 == 0x200` under `fred=0` (IDT), and on debug builds observe `Assertion 'regs->eflags & X86_EFLAGS_IF' failed at arch/x86/pv/emul-priv-op.c:1382`.

### Duplicate search
- **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, `QubesOS/xen` `dev-qubes` at `119f9b8f47`)**: `git blame xen/arch/x86/x86_64/entry-fred.S` shows lines 35-54 (`87cfcbe9f0b`, `c5a4b9125be`, `99edc6c2a0f`, `0e9cc04453f`) are **byte-for-byte identical to `r44`** (unfixed upstream).
- **`xsa-history.tsv`**: no XSAs listed for `xen/arch/x86/x86_64/entry-fred.S`.
- **Tracker (`/srv/qubes-lab/tracker` and `R/EXP-U71`)**: Confirmed **duplicate of earlier lane `EXP-U71` finding `EXP-U71-F01`** (referenced in `R/EXP-U71/SUMMARY.md` and `proofs/xen__x86-fred-pv-ibpb-entry/scripts/apply-f01-fix.py` / `run-matrix.sh`).

### Comparison with `r43`
`r43` (Xen 4.19.6) does **not** have `xen/arch/x86/x86_64/entry-fred.S` or FRED support at all; this defect exists only in `r44` (Xen 4.22.0+) and upstream `dev-qubes`/staging.

### Variants (`xenidx.py`)
Ran `xenidx.py similar r44:xen/arch/x86/x86_64/entry-fred.S:eretu_exit_to_guest -k 12` and `xenidx.py query --tree r44 "return to PV guest without setting EFLAGS IF or clearing IOPL and VM" -k 12`. Checked top hits:
- `xen/arch/x86/x86_64/entry.S:restore_all_guest` & `iret_exit_to_guest` (similar ranks 3 and 9, 0.8351 / 0.7841): properly clear `IOPL|VM` and set `X86_EFLAGS_IF` (`entry.S:235-236, 268-269`) in IDT mode; only bypassed by the `entry.S:184` jump to `eretu_exit_to_guest`.
- `xen/arch/x86/x86_64/entry.S:sysenter_eflags_saved` (similar rank 12, 0.7708): IDT `sysenter_entry` explicitly restores `X86_EFLAGS_IF` at `entry.S:399` (`orb $X86_EFLAGS_IF >> 8, UREGS_eflags + 1(%rsp)`).
- `xen/arch/x86/pv/emul-priv-op.c:pv_emulate_privileged_op` (query rank 8, 0.7036): asserts `regs->eflags & X86_EFLAGS_IF` at line 1382 and restores `IF` / clears `IOPL` at lines 1405-1406.
- `xen/arch/x86/pv/iret.c:do_iret`: explicitly masks `~(IOPL | VM)` and sets `IF | MBS` (lines 83-85).
- `xen/arch/x86/domain.c:arch_set_info_guest`: clears `VM`/`IOPL` and sets `IF` (lines 1203, 1336, 1339).

### Optional features / modes and Qubes defaults
| Feature / parameter | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| `opt_fred` (`fred=` cmdline) | `1` on AMD FRED CPUs (`!pv_shim`), `0` on Intel FRED CPUs (opt-in `fred=1`) | `xen/arch/x86/traps-setup.c:25-26, 387-395`; no `fred=` in `qubes-vmm-xen/config:105` or `xen.spec.in` | No |
| `CONFIG_PV` | `y` | `qubes-vmm-xen/config:22` (`r44/xen/.config:22`) | No |
| PV64 Linux stubdom (`linux-stubdom`) | `True` (default for HVM qubes like `sys-net`, `sys-usb`) | `qubes-core-admin/qubes/vm/qubesvm.py:2512`, `templates/libvirt/xen.xml:196-224` | No |
| Intel `SYSENTER` in Long Mode | Available on Intel CPUs (`#UD` on AMD Long Mode) | x86_64 architecture | Yes (unprivileged Ring-3 instruction on Intel) |
| `CONFIG_DEBUG` | disabled (`not set`) | `r44/xen/.config` | No |

### Ratings
- `defect: high` — Unconditional failure to sanitize `EFRAME_eflags` before `eretu` combined with `traps.c:2458` clearing `X86_EFLAGS_IF` allows an unprivileged Ring-3 PV64 instruction to execute in guest context with hardware interrupts disabled.
- `trigger under Qubes defaults: low` — Requires opt-in `fred=1` on Intel FRED hardware (not enabled by default on Intel, while AMD FRED defaults on but raises `#UD` on `SYSENTER` in Long Mode).

---

## LEAD X44-0013-03 | xen/arch/x86/x86_64/entry-fred.S:14 | FRED entry and exit stubs (entry_FRED_R3, eretu_exit_to_guest, entry_FRED_R0) omit all SPEC_CTRL, VERW, and XPTI CR3 mitigations

### Path from attacker to line
1. **PV64 entry (`entry_FRED_R3`, `entry-fred.S:13-33`)**: Any PV64 guest (such as a compromised Qubes PV64 `stubdom-linux` device model) triggers a hypercall (`SYSCALL`), trap, exception, or interrupt on a FRED-enabled host (`opt_fred == 1`, configured in `MSR_FRED_CONFIG` at `xen/arch/x86/traps-setup.c:299`). Hardware transfers directly to `entry_FRED_R3` (`entry-fred.S:13`), which executes `PUSH_AND_CLEAR_GPRS` (line 14) and immediately calls `entry_from_pv()` (line 17) without running `SPEC_CTRL_ENTRY_FROM_PV` or restoring `xen_cr3`.
2. **PV64 exit (`eretu_exit_to_guest`, `entry-fred.S:35-54`)**: On return to the PV64 guest via `test_all_events` or `nmi_exit_to_guest` -> `restore_all_guest` (`xen/arch/x86/x86_64/entry.S:181`), the very first instruction (`entry.S:184`, `ALTERNATIVE "", "jmp eretu_exit_to_guest", X86_FEATURE_XEN_FRED`) jumps directly to `eretu_exit_to_guest`, bypassing the XPTI `pv_cr3` switch (`entry.S:190-221`), `SPEC_CTRL_EXIT_TO_PV` (`entry.S:227`), and `SPEC_CTRL_COND_VERW` (`entry.S:256, 271`).
3. **Ring-0 interrupt/NMI/`#MC` entry (`entry_FRED_R0`, `entry-fred.S:65-73`)**: Any NMI, `#MC`, or Ring-0 exception arriving while Xen is in an unmitigated window (specifically: early in `vmx_asm_vmexit_handler` at `xen/arch/x86/hvm/vmx/entry.S:24-56` before `DO_OVERWRITE_RSB` / `restore_spec_ctrl` / `clear_bhb_*` complete after an HVM/PVH guest VMExit; late in VMEntry after `SPEC_CTRL_COND_VERW` before `vmresume`/`vmlaunch`; or interrupting PV entry/exit) enters `entry_FRED_R0` (`entry_FRED_R3 + 0x100`), which runs `PUSH_AND_CLEAR_GPRS`, `call entry_from_xen`, `POP_GPRS`, `erets` without `SPEC_CTRL_ENTRY_FROM_INTR[_IST]` or `SPEC_CTRL_EXIT_TO_XEN` (or IST-exit `VERW`).

### What the attacker controls and what goes wrong
An untrusted PV64 guest (or an HVM/PVH guest on Intel VMX exiting to Xen) controls branch predictor state (BTB/BHB/RSB), its virtualized `MSR_SPEC_CTRL` value (for VMX guests, left live in hardware until `vmx/entry.S:54`), and the timing/rate of hypercalls, traps, and VMExits.

Quoted code (`xen/arch/x86/x86_64/entry-fred.S:13-18`, `35-54`, `65-73`):
```asm
FUNC(entry_FRED_R3, 4096)
        PUSH_AND_CLEAR_GPRS

        mov     %rsp, %rdi
        call    entry_from_pv
```
```asm
FUNC(eretu_exit_to_guest)
        testb   $TRAP_syscall >> 8, UREGS_entry_vector + 1(%rsp)

        POP_GPRS /* Preserves flags */

        cmovnz  EFRAME_rip(%rsp), %rcx
        cmovnz  EFRAME_eflags(%rsp), %r11

LABEL(eretu, 0)
        eretu
END(eretu_exit_to_guest)
```
```asm
FUNC_LOCAL(entry_FRED_R0, 0)
        PUSH_AND_CLEAR_GPRS

        mov     %rsp, %rdi
        call    entry_from_xen

        POP_GPRS
        erets
END(entry_FRED_R0)
```

Compare with IDT mode (`xen/arch/x86/x86_64/entry.S:184-276, 311-321, 754, 779, 815, 1114, 1142`), which executes `SPEC_CTRL_ENTRY_FROM_PV`, `SPEC_CTRL_EXIT_TO_PV`, `SPEC_CTRL_COND_VERW`, `SPEC_CTRL_ENTRY_FROM_INTR[_IST]`, `SPEC_CTRL_EXIT_TO_XEN`, and XPTI `pv_cr3`/`xen_cr3` switches. Neither `spec_ctrl.c` nor `traps-setup.c` checks `opt_fred` when computing mitigations or printing boot status.

Consequences:
- **All configured PV entry/exit speculation mitigations and XPTI are silently skipped under FRED (`shown`)**:
  - `entry_FRED_R3` omits `DO_COND_IBPB` (`X86_FEATURE_IBPB_ENTRY_PV`), `DO_OVERWRITE_RSB` (`X86_FEATURE_SC_RSB_PV`), `DO_SPEC_CTRL_ENTRY` (`X86_FEATURE_SC_MSR_PV`), `clear_bhb_loops`/`clear_bhb_tsx` (`SCF_entry_bhb`), `lfence` (`!X86_SPEC_NO_LFENCE_ENTRY_PV`), and XPTI `xen_cr3` restore.
  - `eretu_exit_to_guest` (via `entry.S:184`) omits `SPEC_CTRL_EXIT_TO_PV` (`DO_SPEC_CTRL_EXIT_TO_GUEST` and `DO_SPEC_CTRL_DIV`), `SPEC_CTRL_COND_VERW` (MDS/RFDS/MMIO-stale-data/AMD-TSA buffer scrubbing), and XPTI `pv_cr3` switch.
- **Double-loss of IBPB when `opt_ibpb_entry_pv` is active (`shown`)**: `ibpb_calculations()` (`xen/arch/x86/spec_ctrl.c:1137-1138`) sets `opt_ibpb_ctxt_switch = !(opt_ibpb_entry_hvm && opt_ibpb_entry_pv)`. When both `opt_ibpb_entry_pv` and `opt_ibpb_entry_hvm` are enabled (e.g., via `spec-ctrl=ibpb-entry` or on an AMD CPU without `BTC_NO`/`SRSO_US_NO`), Xen turns **off** context-switch IBPB (`context_switch()` at `xen/arch/x86/domain.c:2277`), leaving PV64 guests with neither entry IBPB nor context-switch IBPB against the next domain (including dom0).
- **Unmitigated Ring-0 NMI/`#MC` window on Intel VMX (`shown`)**: On Intel FRED (`fred=1`), `spec_ctrl.c:1976-1982, 2128-2139` rely on `SPEC_CTRL_ENTRY_FROM_INTR_IST` (and `SPEC_CTRL_EXIT_TO_XEN` + IST-exit `VERW`) to protect Xen if an NMI/`#MC` interrupts `vmx_asm_vmexit_handler` before `DO_OVERWRITE_RSB`/`restore_spec_ctrl`/`clear_bhb_*` or interrupts VMEntry after `VERW`. `entry_FRED_R0` omits all of these.
- **Microarchitectural data or branch-target leakage across PV/Xen or domain boundaries (`inferred`)**: Depends on hardware susceptibility (actual CPU microarchitectural vulnerability bits on FRED silicon) and active mitigations; no microarchitectural leak is proven by source review alone.

### Preconditions under Qubes defaults
- Hardware and boot option:
  - **AMD FRED CPUs**: `opt_fred` defaults to `1` (`!pv_shim`, `xen/arch/x86/traps-setup.c:395`). However, `spec_ctrl.c` only enables `X86_FEATURE_IBPB_ENTRY_PV`, `X86_FEATURE_SC_RSB_PV`, `X86_FEATURE_SC_DIV`, `SCF_verw`, or `opt_xpti_domu` by default if the CPU lacks the corresponding `*_NO` bits (`BTC_NO`, `SRSO_US_NO`, `TSA_*_NO`, full-width RSB, SMEP) or an admin explicitly passes options such as `spec-ctrl=ibpb-entry` or `xpti=on`.
  - **Intel FRED CPUs**: `opt_fred` defaults to `0` (`traps-setup.c:395`), requiring explicit `fred=1`. Once `fred=1` is set, `X86_FEATURE_SC_MSR_PV` (`opt_msr_sc_pv = true`, `spec_ctrl.c:25`), `X86_FEATURE_SC_MSR_HVM`, and `SCF_ist_sc_msr` are enabled by default on all `IBRSB` Intel CPUs, and Qubes' built-in `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (`qubes-vmm-xen/config:105`) activates `opt_verw_mmio` when `cpu_has_fb_clear`.
- Domain type: PV64 `stubdom-linux` device models (default for HVM qubes in Qubes) reach `entry_FRED_R3` and `eretu_exit_to_guest`; HVM/PVH AppVMs reach the `vmx_asm_vmexit_handler` -> `entry_FRED_R0` NMI/`#MC` window on Intel `fred=1`.
- What could not be established by source review alone: the exact CPUID mitigation bits (`BTC_NO`, `SRSO_US_NO`, `TSA_*_NO`, `BHI_NO`, `RFDS_CLEAR`, `FB_CLEAR`, `VERW_CLEAR`) enumerated by unreleased physical AMD Zen 6+ and Intel Panther Lake+ FRED silicon.

### Decisive observation for a lab test
Disassemble `entry_FRED_R3`, `eretu_exit_to_guest`, and `entry_FRED_R0` in the built `xen-syms` (`objdump -d`) and verify absence of `wrmsr`, `verw`, `lfence`, and `mov ..., %cr3`. In a FRED-capable CPU or emulator with `spec-ctrl=ibpb-entry` (or default Intel `fred=1`), count `MSR_PRED_CMD` and `MSR_SPEC_CTRL` writes during PV64 hypercalls/exceptions and compare `fred=1` (0 writes, despite Xen's boot log claiming `Support for PV VMs: MSR_SPEC_CTRL VERW IBPB-entry`) against `fred=0` (IDT mode, non-zero writes).

### Duplicate search
- **Newest upstream (`ssh aws /srv/qubes-lab/repos/xen`, `QubesOS/xen` `dev-qubes` at `119f9b8f47`)**: `git blame xen/arch/x86/x86_64/entry-fred.S` shows the file is **byte-for-byte identical to `r44`** (unfixed upstream).
- **`xsa-history.tsv`**: no XSAs listed for `xen/arch/x86/x86_64/entry-fred.S`.
- **Tracker (`/srv/qubes-lab/tracker`)**: Confirmed **duplicate of earlier lane `EXP-U71` finding `EXP-U71-F02`**, published at `proofs/xen__x86-fred-pv-ibpb-entry/README.md`. That README records that the Xen security team answered on 2026-12-17 that this is intended behaviour of the FRED work rather than a security issue.

### Comparison with `r43`
`r43` (Xen 4.19.6) does **not** have `xen/arch/x86/x86_64/entry-fred.S` or FRED support; all PV and Ring-0 entries/exits in `r43` go through `xen/arch/x86/x86_64/entry.S` with full `SPEC_CTRL_*`, `VERW`, and XPTI support.

### Variants (`xenidx.py`)
Ran `xenidx.py similar r44:xen/arch/x86/x86_64/entry-fred.S:entry_FRED_R3 -k 12`, `xenidx.py similar r44:xen/arch/x86/x86_64/entry-fred.S:entry_FRED_R0 -k 12`, and `xenidx.py query --tree r44 "PV or Ring-0 entry and exit missing SPEC_CTRL IBPB RSB VERW or XPTI CR3 switch" -k 12`. Checked top hits:
- `xen/arch/x86/x86_64/entry.S:lstar_enter`, `cstar_enter`, `restore_all_guest`, `restore_all_xen`, `iret_exit_to_guest` (similar/query top hits): all IDT paths include `SPEC_CTRL_ENTRY_FROM_PV`, `SPEC_CTRL_ENTRY_FROM_INTR[_IST]`, `SPEC_CTRL_EXIT_TO_PV`, `SPEC_CTRL_EXIT_TO_XEN`, `SPEC_CTRL_COND_VERW`, and XPTI CR3 switches; only FRED bypasses them.
- `xen/arch/x86/spec_ctrl.c:ibpb_calculations` (query rank 11, 0.7229): line 1138 disables `opt_ibpb_ctxt_switch` when `opt_ibpb_entry_pv && opt_ibpb_entry_hvm` without checking `!opt_fred`.
- `xen/arch/x86/traps.c:entry_from_pv` (similar rank 11, 0.7117) and `entry_from_xen` (similar rank 6 to R0, 0.6446): C handlers perform no `SPEC_CTRL` or XPTI operations.

### Optional features / modes and Qubes defaults
| Feature / parameter | Qubes default | Source | Guest-changeable? |
|---|---|---|---|
| `opt_fred` (`fred=`) | `1` on AMD FRED CPUs (`!pv_shim`), `0` on Intel FRED CPUs | `xen/arch/x86/traps-setup.c:394-395`; no `fred=` in `qubes-vmm-xen/config` or `xen.spec.in` | No |
| `spec-ctrl=unpriv-mmio` | Enabled in built-in cmdline | `qubes-vmm-xen/config:105` (`r44/xen/.config`: `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`) | No |
| `smt=off` | Added to `GRUB_CMDLINE_XEN_DEFAULT` | `qubes-vmm-xen/xen.spec.in:779` | No |
| `opt_msr_sc_pv` | `true` (on Intel `IBRSB` CPUs) | `xen/arch/x86/spec_ctrl.c:25, 1966-1972` | No |
| `opt_ibpb_entry_pv` | CPU-dependent (`!BTC_NO` or `!SRSO_NO && IBPB_BRTYPE && !SRSO_US_NO`); `unknown` for unreleased Zen 6 silicon | `xen/arch/x86/spec_ctrl.c:1078-1113` | No |
| `opt_xpti_domu` | CPU-dependent (`0` on AMD / `RDCL_NO` Intel; opt-in `xpti=on`) | `xen/arch/x86/spec_ctrl.c:384-400` | No |
| `opt_verw_pv` | CPU-dependent (`useful_md_clear \|\| rfds_clear \|\| verw_clear`); `unknown` for future FRED silicon | `xen/arch/x86/spec_ctrl.c:2291-2293` | No |
| PV64 `stubdom-linux` | `True` (default for HVM qubes) | `qubes-core-admin/qubes/vm/qubesvm.py:2512`, `templates/libvirt/xen.xml:196-224` | No |

### Ratings
- `defect: high` — All three FRED entry/exit stubs omit Xen's `SPEC_CTRL_*`, `VERW`, and XPTI CR3 logic while Xen still logs them as active and disables `opt_ibpb_ctxt_switch` assuming PV entry IBPB executes (note: Xen security team stated on 2026-12-17 this is intended behaviour of the FRED work).
- `trigger under Qubes defaults: low` — On AMD FRED (default on), modern Zen 6+ CPUs are expected to enumerate `BTC_NO`/`SRSO_US_NO`/`TSA_*_NO` (exact silicon CPUID unknown) so default PV entry/exit mitigations are mostly inactive unless `spec-ctrl=ibpb-entry` or `xpti=on` is set; on Intel FRED, `fred=1` is opt-in.
