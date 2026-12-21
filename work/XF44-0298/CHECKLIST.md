# Bug-class checklist: X44-0298 (r44)

Files covered:
- `xen/common/shutdown.c:1-68`
- `xen/common/stop_machine.c:1-212`
- `xen/common/symbols.c:1-341`
- `xen/common/sysctl.c:1-502`

## Scope and reachability verification against `scope.tsv`

- `xen/common/shutdown.c` (`scope.tsv`: class `D0`, "reached through domctl, sysctl or platform_op from dom0 or the toolstack, or by debug keys"): only dom0 reaches this file, so class `D0` holds, but the note is inaccurate. `hwdom_shutdown()` (which calls `reboot_or_halt()`) is invoked only from `domain_shutdown()` (`xen/common/domain.c:1397`) under `is_hardware_domain(d)` (reached via `SCHEDOP_shutdown`, `SCHEDOP_remote_shutdown`, `VCPUOP_down` on the last vCPU, `domain_crash`, or `domain_watchdog_timeout` on dom0), not via domctl, sysctl, platform_op, or debug keys.
- `xen/common/stop_machine.c` (`scope.tsv`: class `D0`, "reached through domctl, sysctl or platform_op from dom0 or the toolstack, or by debug keys"): accurate for x86 under Qubes defaults. `stop_machine_run()` is called only from `ucode_update_hcall_cont()` (`xen/arch/x86/cpu/microcode/core.c:591`, via `do_platform_op` `XSM_PRIV`) and `cpu_down()` (`xen/common/cpu.c:131`, via boot, `do_platform_op` `XSM_PRIV`, or `do_sysctl` `XSM_PRIV`). `cpu_stopmachine_init()` is boot-only (`__initcall`).
- `xen/common/symbols.c` (`scope.tsv`: class `D0`, "reached through domctl, sysctl or platform_op from dom0 or the toolstack, or by debug keys"): incomplete. A PV64 stub domain can reach `symbols_lookup()` -> `get_symbol_offset()` and `symbols_expand_symbol()` via `asm_domain_crash_synchronous()` (`xen/arch/x86/traps.c:2253`, jumped to from `xen/arch/x86/x86_64/entry.S:563,630,675`) -> `printk("%pS")` -> `vsprintf.c:pointer()` (`xen/common/vsprintf.c:406`). `is_active_kernel_text()` is also called in hypervisor-mode `BUG`/`WARN` handling (`do_invalid_op()` at `xen/arch/x86/traps.c:1352`). In those paths, `addr` is Xen's own RIP or stack word rather than guest-controlled data, and symbol tables are build-time read-only data. `xensyms_read()` and `symbols_get_symbol_type()` are dom0-only (`XENPF_get_symbol` in `do_platform_op` after `XSM_PRIV`), `symbols_lookup_by_name()` has no built callers (`CONFIG_LIVEPATCH` and `CONFIG_SELF_TESTS` are off), and `test_lookup()`/`test_symbols()` are not built (`CONFIG_SELF_TESTS` is off).
- `xen/common/sysctl.c` (`scope.tsv`: class `G`, "do_sysctl() copies struct xen_sysctl from any caller and checks its interface_version before xsm_sysctl(XSM_PRIV) refuses all but dom0 (sysctl is in the HVM, PVH and PV64 hypercall tables); the code after that check is dom0 only"): accurate. Verified against `xen/include/hypercall-defs.c:275`, `xen/common/sysctl.c:39-47`, `xen/include/xsm/dummy.h:98,177-182`, and `xen/include/xen/sched.h:1164-1169`.

## Per-class checks

### a. Sizes, counts, and indices from a guest
- Checked `xen/common/sysctl.c:39` (`copy_from_guest(op, u_sysctl, 1)` copies fixed `sizeof(struct xen_sysctl)` = 136 bytes; no guest-supplied count or index is used before `xsm_sysctl(XSM_PRIV, op)` at line 45).
- Checked dom0-only paths in `xen/common/sysctl.c`: `XEN_SYSCTL_getdomaininfolist` (lines 83-101), `XEN_SYSCTL_debug_keys` (line 129), `XEN_SYSCTL_getcpuinfo` (line 145 `min(max_cpus, nr_cpu_ids)`), `XEN_SYSCTL_numainfo` (lines 297-343 `num_nodes <= last_node(node_online_map) + 1 <= MAX_NUMNODES`), `XEN_SYSCTL_cputopoinfo` (lines 365-395), `XEN_SYSCTL_pcitopoinfo` (lines 430-460), and `XEN_SYSCTL_page_offline_op` (lines 189-236). In dom0-only `XEN_SYSCTL_page_offline_op`, `end - start + 1` is `uint32_t` arithmetic (lines 193-194, 203, 232) and wraps to 0 when `start == 0` and `end == UINT32_MAX`, causing `xmalloc_array(uint32_t, 0)` to return non-NULL `ZERO_BLOCK_PTR` (`0x10`) which is then dereferenced in the loop at lines 205-228; line 202 also calls `memset(status, PG_OFFLINE_INVALID, ...)` byte-wise on `uint32_t` elements.
- Checked `xen/common/symbols.c`: `symbols_lookup()` binary search bounds `low`/`high` within `[0, symbols_num_addrs)` (lines 127-159) on Xen text RIP only; `get_symbol_offset()` (lines 83-100) and `symbols_expand_symbol()` (lines 44-79) operate on build-time read-only tables. In dom0-only `xensyms_read()` (`xen/common/symbols.c:195-242`), `*symnum` is checked against `symbols_num_addrs`, but line 233 reads `symbols_names[next_offset]` before checking `*symnum + 1 < symbols_num_addrs` (line 237), and lines 209-226 leave `next_symbol` stale while advancing `next_offset` past `symbols_names[]` when skipping a trailing END symbol at `symbols_num_addrs - 1`.
- Checked `xen/common/shutdown.c` and `xen/common/stop_machine.c`: no guest-supplied sizes, counts, or indices.
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked `xen/common/sysctl.c:45-47`: `xsm_sysctl(XSM_PRIV, op)` (`xen/include/xsm/dummy.h:177-182`) calls `xsm_default_action(XSM_PRIV, current->domain, NULL)` -> `is_control_domain(src)` (`xen/include/xen/sched.h:1164-1169`), which wraps `d->is_privileged` in `evaluate_nospec(d->is_privileged)`. No guest-controlled value indexes any array before that barrier, and speculative execution is blocked from entering `switch ( op->cmd )`.
- Checked `xen/common/symbols.c`: `symbols_lookup()`, `get_symbol_offset()`, `symbols_expand_symbol()`, and `is_active_kernel_text()` take hypervisor RIPs / build-time symbol indices, not guest-controlled array indices.
- Checked `xen/common/shutdown.c` and `xen/common/stop_machine.c`: no guest-controlled array indices.
- Leads: none.

### c. Guest memory read twice (double fetch), `copy_from_guest`/`copy_to_guest`/`__copy_*`, `guest_handle_okay`
- Checked `xen/common/sysctl.c:39`: single `copy_from_guest(op, u_sysctl, 1)` into stack buffer `curop` before checking `op->interface_version` (line 42) and `xsm_sysctl(XSM_PRIV, op)` (line 45). `copy_from_guest` validates PV64 handles via `access_ok()` (`xen/arch/x86/include/asm/x86_64/uaccess.h:51`) and translates HVM/PVH linear addresses via `hvm_copy_from_guest_linear()`. On any error at lines 39-47, `do_sysctl()` returns directly without invoking `__copy_to_guest()` at line 488.
- Checked all other guest copies in `xen/common/sysctl.c` (lines 93, 131, 152, 230, 285, 319, 335, 350, 389, 402, 436, 452, 465, 488): all sit after `xsm_sysctl(XSM_PRIV, op)`. The `__copy_field_to_guest()` and `__copy_to_guest()` calls on `u_sysctl` (lines 350, 402, 465, 488) operate on `u_sysctl` already validated by `copy_from_guest()` at line 39; all other handles use checked `copy_from_guest_offset()` / `copy_to_guest_offset()` / `copy_to_guest()`.
- Checked `xen/common/shutdown.c`, `xen/common/stop_machine.c`, and `xen/common/symbols.c`: no guest memory copy helpers called in these files.
- Leads: none.

### d. Locking, lock order, RCU, teardown races, and use after free
- Checked `xen/common/sysctl.c`: `sysctl_lock` is acquired via `spin_trylock` only at line 54 (after `xsm_sysctl(XSM_PRIV, op)`) and released on all post-lock paths at `out:` (line 485). `domlist_read_lock` (lines 79, 103) and `pcidevs_lock()`/`pcidevs_unlock()` (lines 442, 450) are balanced on every branch; `static uint32_t distance[MAX_NUMNODES]` (line 307) is serialized by `sysctl_lock`.
- Checked `xen/common/stop_machine.c`: `stop_machine_run()` acquires `get_cpu_maps()` (line 86) then `spin_trylock(&stopmachine_lock)` (line 94), properly calls `put_cpu_maps()` on trylock failure (line 96), and releases in reverse order (`spin_unlock` line 137, `put_cpu_maps` line 139). State machine transitions (`PREPARE` -> `DISABLE_IRQ` -> `INVOKE` -> `EXIT`) synchronize with `atomic_t done` and `smp_wmb()`/`smp_mb()` before lock release.
- Checked `xen/common/symbols.c`: `symbols_lookup()` calls `find_text_region(addr)` (line 119), which locks and unlocks `rcu_virtual_region_lock` internally; under Qubes defaults (`CONFIG_LIVEPATCH` disabled), `virtual_region_list` contains only the static core region after boot, so `region` cannot be freed concurrently. `xensyms_read()` locks `symbols_mutex` at line 205 and unlocks it on both exit paths (lines 223 and 243).
- Checked `xen/common/shutdown.c`: `hwdom_shutdown()` is called under `d->shutdown_lock` from `domain_shutdown()` and never returns.
- Leads: none.

### e. Reference counts
- Checked all four files for `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, and grant map reference counts.
- `xen/common/sysctl.c:79-103` iterates `for_each_domain(d)` under `rcu_read_lock(&domlist_read_lock)` without taking extra domain references and unlocks at line 103 on both normal and `-EFAULT` paths.
- No reference-counted objects are acquired or leaked in `shutdown.c`, `stop_machine.c`, `symbols.c`, or `sysctl.c`.
- Leads: none.

### f. Error paths that leave state half-updated
- Checked `xen/common/sysctl.c`: early exits at lines 40, 43, 47 leave no global state modified. In dom0-only `XEN_SYSCTL_page_offline_op` (lines 211-235), partial loop failure breaks out, copies status back, and frees `status` (the comment at line 211 notes caller handles rollback).
- Checked `xen/common/stop_machine.c:86-98`: error paths return `-EBUSY` cleanly without leaving `stopmachine_lock` or CPU maps held.
- Checked `xen/common/symbols.c:207-226`: in dom0-only `xensyms_read()`, the early `goto no_symbol` exit at line 224 leaves static `next_symbol` unchanged while `next_offset` was overwritten at line 211 and incremented past `symbols_names[]` at line 220 (recorded in `FINDINGS.md` as a dom0-only defect).
- Checked `xen/common/shutdown.c`: all paths are `noreturn`.
- Leads: none.

### g. Hypercall continuations and preemption
- Checked `xen/common/sysctl.c:54-57`: `while ( !spin_trylock(&sysctl_lock) )` checks `hypercall_preempt_check()` and creates a continuation `__HYPERVISOR_sysctl` with `"h", u_sysctl`; reachable only after `xsm_sysctl(XSM_PRIV, op)` (dom0-only).
- Checked `xen/common/sysctl.c:458-467`: `XEN_SYSCTL_pcitopoinfo` breaks out after >64 entries if `hypercall_preempt_check()` is true and writes back `ti->num_devs = i` (dom0-only).
- Checked guest-reachable portion of `do_sysctl()` (lines 39-47): O(1) constant-time work (single 136-byte copy + two scalar checks).
- Checked `symbols_lookup()` (lines 107-169, reachable by PV64 stubdom only on synchronous domain crash): O(log N) binary search plus bounded alias/next-symbol scan over Xen's symbol table, executed once as the domain crashes.
- Leads: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked every occurrence across the four files:
  - `xen/common/stop_machine.c:82,83,149`: `BUG_ON(!local_irq_is_enabled())`, `BUG_ON(!is_idle_vcpu(current))`, `BUG_ON(cpu != smp_processor_id())` — dom0/boot-only paths (`unreachable` by untrusted guests).
  - `xen/common/symbols.c:138`: `ASSERT(low)` when hitting an END symbol in `symbols_lookup()` — compiled out in release builds (`CONFIG_DEBUG` off); `tools/symbols.c:330-335` only emits an END symbol after a real symbol (`low >= 1`), so `low` cannot be 0.
  - `xen/common/symbols.c:308,310,316,320`: `panic(...)` inside `test_lookup()` — compiled out (`CONFIG_SELF_TESTS` off).
  - `xen/common/shutdown.c` and `xen/common/sysctl.c`: no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` calls.
- Leads: none.

### i. Uninitialized data copied to a guest
- Checked `xen/common/sysctl.c:39-47`: non-dom0 callers return at lines 40, 43, or 47 before `out:` (line 487), so zero bytes are copied to any untrusted guest.
- Checked dom0-only copy-backs in `xen/common/sysctl.c`: `curop` is completely initialized by `copy_from_guest()` at line 39; `getdomaininfo()` zeroes `info` via `memset(info, 0, sizeof(*info))` (`xen/common/domctl.c:60`); `cpuinfo` (line 143), `pi` (line 252), `meminfo` (line 301), and `cputopo` (line 368) are all zero-initialized before copying to guest.
- Checked `xen/common/symbols.c:199-203` (`xensyms_read` `no_symbol` path, dom0-only): returns 0 after setting only `name[0] = '\0'`, leaving `*address` untouched; its caller `xen/arch/x86/platform_hypercall.c:898-904` does not initialize stack `unsigned long addr` before passing `&addr` and copying it into `op->u.symdata.address` (dom0-only, outside this chunk's file).
- Checked `xen/common/shutdown.c` and `xen/common/stop_machine.c`: no data copied to guests.
- Leads: none.

### j. 32-bit compat translation; PV, HVM, and PVH path differences; other vCPUs
- Checked `xen/include/hypercall-defs.c:275`: `sysctl` maps to `do_sysctl` for all modes (`pv32`, `pv64`, `hvm32`, `hvm64`, `arm`). Under Qubes defaults, `CONFIG_PV32` is disabled. For `hvm32`, `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:174-176`) and `hvm_do_multicall_call()` (lines 213-214) zero-extend 32-bit guest register arguments and set `curr->hcall_compat = true`; `copy_from_guest()` translates the 32-bit linear address via `hvm_copy_from_guest_linear()`, `op->interface_version` is checked at offset 4 (`uint32_t`, identical layout in 32-bit and 64-bit), and `xsm_sysctl(XSM_PRIV, op)` rejects the call before any union member with pointer/handle fields is inspected.
- Checked PV64 stubdom vs HVM/PVH for `xen/common/symbols.c`: PV64 stubdoms can reach `symbols_lookup()` via `asm_domain_crash_synchronous()`, whereas HVM/PVH domains do not enter PV `entry.S`. No cross-vCPU mutable state is touched in `symbols_lookup()` (only read-only tables and RCU-read `virtual_region_list`).
- Checked `xen/common/shutdown.c` and `xen/common/stop_machine.c`: not reachable by PV64 stubdoms, HVM, or PVH guests.
- Leads: none.

### k. XSM checks
- Checked `xen/common/sysctl.c:45`: `xsm_sysctl(XSM_PRIV, op)` is called for every `do_sysctl()` invocation before taking `sysctl_lock` or switching on `op->cmd`. Under Qubes defaults (`CONFIG_XSM` not set), `xen/include/xsm/dummy.h:97-100,177-182` enforces `is_control_domain(current->domain)` -> `evaluate_nospec(d->is_privileged)`. On x86, `CDF_privileged` is set only on dom0 (`xen/arch/x86/setup.c:1077`) and `idle_domain` (cleared at `xen/include/xsm/dummy.h:119`). Stub domains (`d->target != NULL`) and driver domains (`sys-net`/`sys-usb`) do not have `is_privileged` and are rejected with `-EPERM`.
- Checked `xen/common/sysctl.c:88`: `xsm_getdomaininfo(XSM_XS_PRIV, d)` sits behind `xsm_sysctl(XSM_PRIV, op)` at line 45, so under dummy XSM it cannot weaken the `XSM_PRIV` gate.
- Checked callers of `shutdown.c` (`XSM_DM_PRIV` + `is_hardware_domain`), `stop_machine.c` (`XSM_PRIV` in `do_platform_op` and `do_sysctl`), and `xensyms_read` (`XSM_PRIV` in `do_platform_op`): no stub domain or driver domain bypass exists.
- Leads: none.

### l. Chunk XSA history
- `xsa-history.tsv` lists no XSAs for `xen/common/shutdown.c`, `xen/common/stop_machine.c`, or `xen/common/symbols.c`.
- `xsa-history.tsv` lists two XSAs for `xen/common/sysctl.c`:
  - `XSA-132` (CVE-2015-3340, commit `4ff3449f0e9d`): uninitialized stack struct `xen_domctl_getdomaininfo info` in `XEN_SYSCTL_getdomaininfolist` leaking hypervisor stack bytes to toolstack. Checked in `r44`: `xen/common/sysctl.c:76` declares `info` uninitialized, but `getdomaininfo()` (`xen/common/domctl.c:60`) now performs `memset(info, 0, sizeof(*info))` unconditionally; all other stack output structs in `do_sysctl()` (`cpuinfo` line 143, `pi` line 252, `meminfo` line 301, `cputopo` line 368) are explicitly zero-initialized. (A similar pattern exists in dom0-only `xensyms_read` `no_symbol` + `platform_hypercall.c:898-904`, noted above.)
  - `XSA-499` (CVE-2026-62426, commits `9f4aa6d00a`, `4b249cba4b`, `299de2aeda`): moved `readconsole` and `page_offline` sub-op permission checks into `xsm_sysctl(XSM_PRIV, op)` so permission checking occurs uniformly at line 45 before acquiring `sysctl_lock` or inspecting sub-ops. Checked in `r44`: all three commits are applied (`do_sysctl` passes `op` to `xsm_sysctl(XSM_PRIV, op)` at line 45, and no later `xsm_readconsole`/`xsm_page_offline` hooks remain). Only `xsm_getdomaininfo(XSM_XS_PRIV, d)` remains at line 88 as a per-domain filter inside the `XSM_PRIV`-gated `XEN_SYSCTL_getdomaininfolist` loop.
- Leads: none.
