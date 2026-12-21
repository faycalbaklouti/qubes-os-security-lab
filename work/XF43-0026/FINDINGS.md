# Findings — X43-0026

No leads.

## Why the bug-class pass found nothing

Chunk X43-0026 covers two x86 PV headers (`xen/arch/x86/include/asm/pv/domain.h:1-123` and `xen/arch/x86/include/asm/pv/shim.h:1-111`, 19 functions total) in tree `r43` (Xen 4.19.6 with the Qubes 4.3 patch queue at rel 9).

1. **17 of the 19 functions are not compiled into Qubes `r43` `xen-syms`**:
   - In `domain.h:91-106`, all 7 inline stubs (`pv_vcpu_destroy`, `pv_vcpu_initialise`, `pv_domain_destroy`, `pv_domain_initialise`, `pv_make_cr4`, `pv_get_reg`, `pv_set_reg`) lie inside `#else /* !CONFIG_PV */` and are skipped because `xen/.config` sets `CONFIG_PV=y`.
   - In `shim.h:43-78,83-97`, all 10 `pv_shim_*` inline stubs (`pv_shim_setup_dom`, `pv_shim_shutdown`, `pv_shim_inject_evtchn`, `pv_shim_cpu_up`, `pv_shim_cpu_down`, `pv_shim_online_memory`, `pv_shim_offline_memory`, `pv_shim_mem`, `pv_shim_fixup_e820`, `pv_shim_reserved_pages`) lie inside `#else /* !CONFIG_PV_SHIM */` because `CONFIG_XEN_GUEST` (and hence `CONFIG_PV_SHIM` and `CONFIG_PV_SHIM_EXCLUSIVE`) are unset in `xen/.config`. Every call site across `r43/xen/` is either inside an unbuilt file (`drivers/char/consoled.c`, `arch/x86/guest/xen/xen.c`) or guarded by `pv_shim`, which expands to `0` (`shim.h:19`), so GCC eliminates all 10 stubs at compile time and none of their `ASSERT_UNREACHABLE()` bodies are reachable.

2. **1 of the 2 compiled functions is boot-only and unreachable by guests**:
   - `get_initial_domain_id()` (`shim.h:79-82`) takes `void` and returns constant `0`. Its sole compiled caller in `r43` is `__init create_dom0` (`xen/arch/x86/setup.c:922`) during host boot (`xen/drivers/char/console.c:509` is inside `#ifdef CONFIG_PV_SHIM`).

3. **The single guest-reachable compiled function is a trivial pure bitmask helper**:
   - `get_pcid_bits(const struct vcpu *v, bool is_xpti)` (`domain.h:46-55`) performs only `X86_CR3_NOFLUSH | (is_xpti ? PCID_PV_XPTI : 0) | ((v->arch.flags & TF_kernel_mode) ? PCID_PV_PRIV : PCID_PV_USER)`, yielding one of four fixed 12-bit PCIDs (`0..3`) with bit 63 set. It performs no arithmetic, array indexing, guest-memory access, locking, refcounting, or state mutation. All three callers (`make_cr3` at `mm.c:526`, `write_ptbase` at `mm.c:542`, `toggle_guest_mode` at `pv/domain.c:540`) check PV PCID/PCIDE enablement, all physical-address consumers mask `X86_CR3_NOFLUSH` and `X86_CR3_PCID_MASK`, and `flushtlb.c` flushes all four PCIDs consistently.
   - Checking the non-function definitions in both headers (`opt_pv32`, `PCID_PV_*`, `PV_CR4_GUEST_MASK`, `PV_CR4_GUEST_VISIBLE_MASK`, `pv_shim`) including against the XSA-293 CR4 leak/FSGSBASE history (`b2dd00574a4f`) likewise found no defect: `PV_CR4_GUEST_MASK` and `PV_CR4_GUEST_VISIBLE_MASK` are disjoint (`BUILD_BUG_ON` at `pv/domain.c:158`), all guest-controllable CR4 bits are filtered by `d->arch.cpu_policy` in `pv_fixup_guest_cr4`, and `PV_CR4_GUEST_VISIBLE_MASK` exposes no sensitive host bits.

## Check of `scope.tsv` reachability notes

- `xen/arch/x86/include/asm/pv/domain.h` (`class G`): class `G` is accurate because PV64 stub domains reach `get_pcid_bits()` via `make_cr3`, `write_ptbase`, and `toggle_guest_mode` (context switch, `MMUEXT_NEW_BASEPTR`, PV kernel/user mode transitions). The 7 `!CONFIG_PV` stubs in the same file are not built.
- `xen/arch/x86/include/asm/pv/shim.h` (`class G` in `scope.tsv`): **inaccurate in `scope.tsv`**. With `CONFIG_XEN_GUEST` / `CONFIG_PV_SHIM` unset in Qubes `r43`, 10 of 11 functions are not built (`pv_shim == 0` dead-code elimination or unbuilt caller files) and the only built function (`get_initial_domain_id`) is called solely from `__init create_dom0` (`xen/arch/x86/setup.c:922`) at host boot. No PV64 stub domain, HVM/PVH qube, or driver domain reaches any function in `shim.h`; its actual reachability class in `r43` is `BOOT`, not `G`.

## Comparison with `r44`

- `domain.h`: `r44` (Xen 4.22.0) drops the 7 inactive `!CONFIG_PV` stubs (upstream commit `503b362a56`), leaving `get_pcid_bits` and the masks unchanged.
- `shim.h`: `r44` renames `get_initial_domain_id` to `pv_shim_get_initial_domain_id` with `ASSERT_UNREACHABLE()`, eliminating the last built inline function from `shim.h` under `!CONFIG_PV_SHIM` (which is why `shim.h` is outside `r44` scope).
