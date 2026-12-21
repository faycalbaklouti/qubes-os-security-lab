# Findings: X44-0298 (r44)

No leads

## Why the bug-class pass found no threat-model leads

Across all 18 functions in chunk `X44-0298` (`xen/common/shutdown.c`, `xen/common/stop_machine.c`, `xen/common/symbols.c`, `xen/common/sysctl.c`), no defect is triggerable by an untrusted HVM/PVH qube, PV64 stub domain, or PCI driver domain under Qubes OS defaults (`CONFIG_XSM` disabled, `CONFIG_PV32` disabled, `CONFIG_LIVEPATCH` disabled, `CONFIG_SELF_TESTS` disabled):

1. `xen/common/shutdown.c` (`reboot_or_halt`, `hwdom_shutdown`): reachable only via `domain_shutdown()` (`xen/common/domain.c:1397`) when `is_hardware_domain(d)` is true (dom0). Remote shutdown hypercalls (`SCHEDOP_remote_shutdown`, `XEN_DMOP_remote_shutdown`) enforce `XSM_DM_PRIV`, which never grants a guest, stub domain, or driver domain control over dom0.
2. `xen/common/stop_machine.c` (`stopmachine_set_state`, `stopmachine_wait_state`, `stop_machine_run`, `stopmachine_action`, `cpu_callback`, `cpu_stopmachine_init`): reachable on x86 only during boot (`__start_xen`, `__initcall`) or via dom0-only `do_platform_op` (`XENPF_microcode_update`/`2`, `XENPF_cpu_offline`, `XENPF_core_parking`, `XENPF_enter_acpi_sleep`) and `do_sysctl` (`XEN_SYSCTL_cpu_hotplug`), all gated by `XSM_PRIV`.
3. `xen/common/symbols.c`:
   - `symbols_lookup()`, `get_symbol_offset()`, `symbols_expand_symbol()`, and `is_active_kernel_text()` can be executed on a PV64 stub domain crash via `asm_domain_crash_synchronous()` (`xen/arch/x86/traps.c:2253`) -> `printk("%pS")` -> `vsprintf.c:pointer()` (`xen/common/vsprintf.c:406`), or on hypervisor-mode `BUG`/`WARN` frames (`do_invalid_op()` at `traps.c:1352`). In every path, the address argument is Xen's own RIP or stack word rather than guest-chosen bytes, `find_text_region()` rejects addresses outside static core `.text`, and the symbol tables are build-time read-only data.
   - `xensyms_read()` and `symbols_get_symbol_type()` are reachable only from dom0 via `XENPF_get_symbol` (`xen/arch/x86/platform_hypercall.c:902`, behind `xsm_platform_op(XSM_PRIV, op->cmd)` at line 254).
   - `symbols_lookup_by_name()` has no built callers (`CONFIG_LIVEPATCH` and `CONFIG_SELF_TESTS` are off), and `test_lookup()` / `test_symbols()` are compiled out (`CONFIG_SELF_TESTS` off).
4. `xen/common/sysctl.c` (`do_sysctl`): reachable by any domain via `__HYPERVISOR_sysctl` (`xen/include/hypercall-defs.c:275`), but non-dom0 callers only execute `copy_from_guest(op, u_sysctl, 1)` (line 39, fixed 136-byte stack copy), `op->interface_version != XEN_SYSCTL_INTERFACE_VERSION` (line 42), and `xsm_sysctl(XSM_PRIV, op)` (line 45). Under dummy XSM (`xen/include/xsm/dummy.h:98,177-182` and `xen/include/xen/sched.h:1164-1169`), `xsm_sysctl` evaluates `evaluate_nospec(d->is_privileged)`, which blocks both architectural and speculative execution past line 47 for every non-dom0 domain and returns without touching `sysctl_lock` or copying any data back to guest memory.

## Dom0-only defects noted (outside threat model)

Per the audit brief, dom0 and the toolstack are trusted, so bugs reachable only by dom0 are not security issues under the Qubes OS threat model and are recorded here only as clear code defects observed while reviewing the chunk.

### 1. `xen/common/symbols.c:209-226,233` (`xensyms_read`): stale `next_symbol`/`next_offset` cache desync leading to OOB read and `.bss` overflow, plus 1-byte OOB read

- Reachability: dom0 only (`do_platform_op` `XENPF_get_symbol` at `xen/arch/x86/platform_hypercall.c:902`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at line 254).
- Defect A (lines 209-226): `xensyms_read()` caches `(next_symbol, next_offset)` in static variables across calls. If a prior call leaves `next_symbol = K` (e.g., `1`) and a subsequent non-sequential call passes `*symnum = symbols_num_addrs - 1` where the last entry is a synthetic END symbol (`symbols_names[off] == 0`, emitted by `xen/tools/symbols.c:330-335` whenever the final symbol has non-zero `size`):
  1. Line 209 (`if ( next_symbol != *symnum )`) overwrites `next_offset = get_symbol_offset(symbols_num_addrs - 1)` without updating `next_symbol`.
  2. Lines 218-225 see `!symbols_names[next_offset]`, execute `++next_offset` (now equal to the byte length of `symbols_names[]`, pointing into the adjacent `symbols_markers[]` array), see `++*symnum == symbols_num_addrs`, unlock `symbols_mutex`, and jump to `no_symbol`, returning 0 while `next_symbol` still equals `K`.
  3. On the next call with `*symnum == K`, line 209 (`next_symbol != *symnum`) is false, so `xensyms_read()` skips `get_symbol_offset()` and reads `symbols_names[next_offset]` out of bounds in `symbols_markers[]`. Once `next_offset` advances past the zero bytes of alignment and `markers[0]`, `symbols_expand_symbol(next_offset, name)` interprets arbitrary marker offset bytes as compressed symbol lengths (up to 255 tokens) and writes past the end of `static char name[KSYM_NAME_LEN + 1]` in `xen/arch/x86/platform_hypercall.c:895`.
- Defect B (line 233): when `*symnum == symbols_num_addrs - 1` is a normal (non-END) symbol, line 229 sets `next_offset` to `sizeof(symbols_names)`, and line 233 (`if ( !symbols_names[next_offset] )`) reads 1 byte past `symbols_names[]` before `*symnum + 1 < symbols_num_addrs` is checked at line 237.
- Related caller note: at `no_symbol` (lines 199-203), `xensyms_read()` returns 0 without setting `*address` or `*type`, leaving stack `unsigned long addr` in `xen/arch/x86/platform_hypercall.c:898-904` uninitialized when copied to `op->u.symdata.address`.
- Tree/upstream status: introduced in Xen 4.22 by `d3b637fba3` ("symbols: arrange to know where functions end"); commit `d301d718a4` added the missing `spin_unlock` at line 223 but left `next_symbol` stale. Present in `r44` and newest upstream `dev-qubes` (4.23-unstable); NOT present in `r43` (Xen 4.19.6 lacks END symbols). Not filed in `/srv/qubes-lab/tracker`.

### 2. `xen/common/sysctl.c:189-228` (`do_sysctl`, `XEN_SYSCTL_page_offline_op`): `uint32_t` wrap to `ZERO_BLOCK_PTR` crash and byte-wise `memset` corruption

- Reachability: dom0 only (`do_sysctl` gated by `xsm_sysctl(XSM_PRIV, op)` at line 45).
- Defect A (lines 192-228): `op->u.page_offline.start` and `op->u.page_offline.end` are `uint32_t` (`xen/include/public/sysctl.h:567-568`). When dom0 passes `start == 0` and `end == 0xffffffffU`, `(op->u.page_offline.end - op->u.page_offline.start + 1)` wraps in 32-bit unsigned arithmetic to `0U`. `xmalloc_array(uint32_t, 0)` returns `ZERO_BLOCK_PTR` (`(void *)0x10`, non-NULL per `xen/common/xmalloc_tlsf.c:613-614`), bypassing `if ( !status )` at line 195. The loop at lines 205-228 then passes `ptr++` (`0x10`) into `offline_page()`/`online_page()`/`query_page_offline()`, where `*status = ...` (e.g., `xen/common/page_alloc.c:1880`) immediately faults in ring 0 and crashes the host.
- Defect B (line 202): `memset(status, PG_OFFLINE_INVALID, sizeof(uint32_t) * ...)` fills each byte with `PG_OFFLINE_INVALID` (`0x01`), initializing each untouched `uint32_t` entry to `0x01010101` (bogus owner `0x0101` in bits 16-31 and flags `0x0101`) instead of `0x00000001`.
- Tree/upstream status: present identically in `r43`, `r44`, and newest upstream `dev-qubes` (4.23-unstable). Not filed in `/srv/qubes-lab/tracker`.
