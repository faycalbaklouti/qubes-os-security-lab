# Findings for Chunk X44-0326 (`xen/arch/x86/cpu/mwait-idle.c:1491-2070`)

No security (guest-reachable) leads were found: none of the 13 functions in `X44-0326` is reachable from an HVM/PVH qube, a PV stub domain, or a PCI-passthrough driver domain under Qubes OS defaults.

Four dom0-only memory-safety / section-protection defects (`code-note`, not security) were found in Qubes patch `0625-x86-mwait-idle-Use-ACPI-for-CPUs-without-hardcoded-C.patch` (`b80d15b058`) on its post-boot `from_acpi=true` path. `LEAD X44-0326-01` (write to read-only `__ro_after_init` global `icpu`) is a newly identified defect missed by earlier lane `XF44-0259`; `LEAD X44-0326-02`, `X44-0326-03`, and `X44-0326-04` are the callee-side counterparts in `mwait-idle.c` of `LEAD X44-0259-02` (reported on caller `cpu_idle.c:1382`).

---

## LEAD X44-0326-01 | xen/arch/x86/cpu/mwait-idle.c:1847 | code-note: post-boot write to __ro_after_init global icpu in mwait_idle_probe(true) causes fatal write-protection #PF

- **Classification:** `code-note` (not security — dom0 only, `D0`, no untrusted guest/stubdom/driver-domain reachability).
- **Path:**
  1. Host boots an Intel Family 6 CPU absent from `intel_idle_ids[]` with `mwait-idle-acpi=1`; `cpuidle_presmp_init()` (`xen/arch/x86/acpi/cpu_idle.c:1706`) calls `mwait_idle_init(&cpu_nfb, false)` -> returns `-ENODEV`, leaving `pm_idle_save == NULL`.
  2. `init_done()` (`xen/arch/x86/setup.c:832-878`) unpauses dom0 (`:847`) and remaps `[__2M_rodata_start, __2M_rodata_end)` as read-only (`PAGE_HYPERVISOR_RO`, `:874-876`). Per `xen/arch/x86/xen.lds.S:109-119`, this range encloses `[__ro_after_init_start, __ro_after_init_end)`.
  3. Dom0's `xen-acpi-processor` driver issues `do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:254` `xsm_platform_op(XSM_PRIV)`, `:590` `XENPF_set_processor_pminfo` with `type = XEN_PM_CX`) for the ACPI ID mapping to `cpu_id == 0`.
  4. `set_cx_pminfo()` (`xen/arch/x86/acpi/cpu_idle.c:1379-1382`) calls `mwait_idle_init(&cpu_nfb, true)` (`mwait-idle.c:2015-2027`) -> `mwait_idle_probe(true)` (`mwait-idle.c:1828-1847`).
  5. At `mwait-idle.c:1847`, `mwait_idle_probe(true)` executes `icpu = idle_cpu_acpi;`.
- **Defect in plain code terms:**
  `icpu` is declared `__ro_after_init` at `xen/arch/x86/cpu/mwait-idle.c:111`:
  ```c
  static struct idle_cpu __ro_after_init icpu;
  ```
  and written at `xen/arch/x86/cpu/mwait-idle.c:1843-1847`:
  ```c
		rc = mwait_idle_state_table_from_acpi();
		if (rc < 0)
			return rc;

		icpu = idle_cpu_acpi;
  ```
  In the built `r44` hypervisor binary (`xen-syms`), `icpu` resides at `0xffff82d040368520`, inside `[__ro_after_init_start, __ro_after_init_end)` = `[0xffff82d040365000, 0xffff82d04036c000)` (`[__2M_rodata_start, __2M_rodata_end)` = `[0xffff82d040365000, 0xffff82d0403ab000)`). Disassembly of `mwait_idle_init.cold` confirms the 24-byte write directly to `icpu`:
  ```
  ffff82d04020c61f: lea    0x15befa(%rip),%rdi        # ffff82d040368520 <icpu>
  ffff82d04020c626: mov    $0x6,%ecx
  ffff82d04020c62b: mov    %r13,%rsi
  ffff82d04020c62e: rep movsl %ds:(%rsi),%es:(%rdi)
  ```
  Because `init_done()` has already remapped `.rodata`/`.data.ro_after_init` as `PAGE_HYPERVISOR_RO` (with `CR0.WP=1`), writing `icpu` at runtime triggers an unconditional fatal hypervisor `#PF` (write-protection fault). Even if `idle_cpu_acpi` is moved out of `__initdata` (`LEAD X44-0326-02`), this write to `__ro_after_init icpu` still crashes Xen unless `icpu` is changed from `__ro_after_init` to `__read_mostly`.
- **Preconditions (with Qubes defaults):**
  - `CONFIG_XSM` is unset in Qubes `r44/xen/.config` (dummy policy: `xsm_platform_op(XSM_PRIV)` restricts `XENPF_set_processor_pminfo` to dom0 only).
  - `opt_mwait_idle_acpi` (`mwait-idle-acpi` Xen boot parameter, `mwait-idle.c:85-86`) defaults to **`false`** under Qubes defaults (`CONFIG_CMDLINE` does not enable it).
  - `opt_mwait_idle` defaults to `true`, `xen_cpuidle` defaults to enabled (`-1`).
  - Host CPU must be Intel Family 6 with `X86_FEATURE_MONITOR`, absent from `intel_idle_ids[]`, with all CPU 0 ACPI `_CST` entries reporting `ACPI_CSTATE_EM_FFH`.
- **Decisive observation (if verified later):** Moving `idle_cpu_acpi` out of `__initdata` while leaving `icpu` as `__ro_after_init` and booting with `mwait-idle-acpi=1` on a target Intel CPU (or inspecting the fault address on `set_cx_pminfo` for CPU 0) hits a fatal `#PF` write fault at `&icpu` (`0xffff82d040368520`); changing `icpu` to `__read_mostly` eliminates that write-protection fault.
- **Duplicate search:**
  - **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `QubesOS/xen dev-qubes` HEAD `119f9b8f47`):** Unfixed; `xen/arch/x86/cpu/mwait-idle.c` is byte-identical to `r44` (`b80d15b058` is the latest commit touching the file, rebased on top of upstream Xen commit `5d834933ca` "x86/mwait-idle: latch struct idle_cpu contents" which converted `icpu` to `__ro_after_init`). Upstream mainline Xen does not carry Qubes patch `0625`.
  - **`xsa-history.tsv`:** No XSAs recorded for `xen/arch/x86/cpu/mwait-idle.c`.
  - **Tracker (`/srv/qubes-lab/tracker`):** **Not previously reported.** Earlier lane `XF44-0259` (`LEAD X44-0259-02` at `cpu_idle.c:1382`) noted `rep movsl` reading `__initdata idle_cpu_acpi` at `0xffff82d04020c62e` but did not notice that the destination `icpu` (`0xffff82d040368520`) is in `__ro_after_init` (`PAGE_HYPERVISOR_RO`).
  - **Other tree (`r43`, Xen 4.19.6-9 + patch `0627`):** Not affected; in `r43`, `icpu` is a mutable `.bss` pointer (`static const struct idle_cpu *icpu;` at `mwait-idle.c:114`, `0xffff82d0405b5e08`). Regression introduced when rebasing Qubes patch `0625` onto Xen 4.22 (`r44`).
- **Variant check (`xenidx.py similar` / `query`):** Checked `mwait_idle_probe` (`icpu = *idle_cpu` on `!from_acpi` runs only at boot via `cpuidle_presmp_init`), `ivt_idle_state_table_update` (`__init`, boot only), `skx_idle_state_table_update` / `spr_idle_state_table_update` (`__init`, boot only; `skx_cstates`/`spr_cstates` are `__ro_after_init` and only written during boot). No other runtime writer to `icpu` or `*_cstates[]` exists.
- **Ratings:**
  - `defect: high` — Unconditional post-boot write to read-only `__ro_after_init` memory (`PAGE_HYPERVISOR_RO`) verified in built `r44` `xen-syms`, guaranteeing a fatal Xen `#PF` whenever `mwait-idle-acpi=1` runs on a target CPU; missed by `XF44-0259-02`, so fixing only the `.init` defects would still leave the feature crashing immediately.
  - `trigger under Qubes defaults: low` — Dom0-only (`code-note`, zero untrusted attacker reachability) and gated behind the opt-in Xen boot parameter `mwait-idle-acpi=1` (defaults to `false`).

---

## LEAD X44-0326-02 | xen/arch/x86/cpu/mwait-idle.c:1817 | code-note: post-boot write and read of unmapped __initdata idle_cpu_acpi in mwait_idle_state_table_from_acpi and mwait_idle_probe

- **Classification:** `code-note` (not security — dom0 only, `D0`, no untrusted guest/stubdom/driver-domain reachability).
- **Path:**
  1. `init_done()` (`xen/arch/x86/setup.c:853-870`) clears `[__init_begin, __init_end)`, calls `destroy_xen_mappings()` to unmap the `.init` range, and returns its physical pages to the xenheap via `init_xenheap_pages()`.
  2. Dom0 invokes `do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:254, 590`, `XENPF_set_processor_pminfo` / `XEN_PM_CX`, gated by `xsm_platform_op(XSM_PRIV)`) for CPU 0.
  3. `set_cx_pminfo()` (`xen/arch/x86/acpi/cpu_idle.c:1382`) -> `mwait_idle_init(&cpu_nfb, true)` (`mwait-idle.c:2027`) -> `mwait_idle_probe(true)` (`mwait-idle.c:1843`) -> `mwait_idle_state_table_from_acpi()` (`mwait-idle.c:1776-1826`).
  4. Line `1817` writes `idle_cpu_acpi.state_table = state_table;`, and `mwait_idle_probe(true)` line `1847` reads `idle_cpu_acpi`.
- **Defect in plain code terms:**
  `idle_cpu_acpi` is placed in `.init.data` at `xen/arch/x86/cpu/mwait-idle.c:1305`:
  ```c
  static struct idle_cpu __initdata idle_cpu_acpi = {
  };
  ```
  Yet `mwait_idle_state_table_from_acpi()` (`mwait-idle.c:1817`) and `mwait_idle_probe(true)` (`mwait-idle.c:1847`) only ever access `idle_cpu_acpi` post-boot via `set_cx_pminfo()`:
  ```c
	idle_cpu_acpi.state_table = state_table;
  ```
  In built `r44` `xen-syms`, `idle_cpu_acpi` is at `0xffff82d040425dd0`, inside `[__init_begin, __init_end)` = `[0xffff82d0403ab000, 0xffff82d040459000)`. In `mwait_idle_init.cold`, instruction `0xffff82d04020c613` (`mov %rbx, 0x2197b6(%rip)`) writes directly to `0xffff82d040425dd0` and `0xffff82d04020c62e` (`rep movsl`) reads from it, unconditionally causing a fatal not-present `#PF` (use-after-free of freed `.init.data`).
- **Preconditions (with Qubes defaults):** Same as `LEAD X44-0326-01` (`CONFIG_XSM` unset -> dom0 only; `mwait-idle-acpi` defaults to `false`; Intel Family 6 CPU with `MONITOR`, absent from `intel_idle_ids[]`, ACPI `_CST` using `ACPI_CSTATE_EM_FFH`).
- **Decisive observation (if verified later):** On an `r44` hypervisor booted with `mwait-idle-acpi=1` on a target Intel CPU, dom0 uploading CPU 0 `_CST` triggers a fatal `#PF` at `0xffff82d040425dd0` (`idle_cpu_acpi`) inside `mwait_idle_init.cold+0x63`; removing `__initdata` from `idle_cpu_acpi` (or assigning `icpu.state_table = state_table` directly on a `__read_mostly icpu`) removes the `.init.data` access.
- **Duplicate search:**
  - **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`):** Unfixed (`b80d15b058`, byte-identical to `r44`; regression from rebasing Qubes patch `0625` onto Xen 4.22 after `598f1aa5e8`).
  - **`xsa-history.tsv`:** No XSAs for `xen/arch/x86/cpu/mwait-idle.c`.
  - **Tracker (`/srv/qubes-lab/tracker`):** **Callee-side duplicate/cross-reference of `XF44-0259` (`LEAD X44-0259-02` at `xen/arch/x86/acpi/cpu_idle.c:1382`)**, recorded here for `mwait-idle.c` chunk coverage.
  - **Other tree (`r43`):** Not affected (`idle_cpu_acpi` is `__read_mostly` at `r43` `mwait-idle.c:1326`, `0xffff82d04044a440` outside `[__init_begin, __init_end)`).
- **Variant check:** Checked all `idle_cpu_*` instances (`mwait-idle.c:1175-1305`): every other `idle_cpu_*` is `__initconstrel` and only read via `intel_idle_ids` when `from_acpi == false` during boot (`cpuidle_presmp_init`).
- **Ratings:**
  - `defect: high` — Unconditional post-boot write/read to unmapped and freed `.init.data`, verified in `r44` `xen-syms`, guaranteeing a fatal Xen `#PF`.
  - `trigger under Qubes defaults: low` — Dom0-only (`code-note`, zero untrusted attacker reachability) and gated behind `mwait-idle-acpi=1` (defaults to `false`).

---

## LEAD X44-0326-03 | xen/arch/x86/cpu/mwait-idle.c:1891 | code-note: post-boot call to __init cmdline_table_adjust accesses unmapped __initdata cmdline_table_str/cmdline_states and __init get_cmdline_field

- **Classification:** `code-note` (not security — dom0 only, `D0` caller into `BOOT` `__init` code, no untrusted guest/stubdom/driver-domain reachability).
- **Path:**
  1. `init_done()` (`xen/arch/x86/setup.c:853-870`) clears, unmaps, and frees `[__init_begin, __init_end)`.
  2. Dom0 invokes `XENPF_set_processor_pminfo` (`XEN_PM_CX`, gated by `xsm_platform_op(XSM_PRIV)` at `platform_hypercall.c:254`) for CPU 0 -> `set_cx_pminfo()` (`cpu_idle.c:1382`) -> `mwait_idle_init(&cpu_nfb, true)` (`mwait-idle.c:2027`) -> `mwait_idle_probe(true)` (`mwait-idle.c:1828-1891`).
  3. Line `1891` calls `cmdline_table_adjust()` unconditionally (without the `if (!from_acpi)` guard present on `mwait_idle_state_table_update()` at line `1888`).
- **Defect in plain code terms:**
  `cmdline_table_adjust()` (`:1646`), `get_cmdline_field()` (`:1587`), and `validate_cmdline_cstate()` (`:1612`) are marked `__init`, and `cmdline_table_str` (`:82`) and `cmdline_states` (`:141`) are marked `__initdata`:
  ```c
  static char cmdline_table_str[MAX_CMDLINE_TABLE_LEN] __initdata;
  ...
  static struct cpuidle_state cmdline_states[ACPI_PROCESSOR_MAX_POWER] __initdata;
  ...
  static void __init cmdline_table_adjust(void)
  {
      char *args = cmdline_table_str;
      ...
      if (args[0] == '\0')
          return;
  ```
  and at `mwait-idle.c:1888-1891`:
  ```c
	if (!from_acpi)
		mwait_idle_state_table_update();

	cmdline_table_adjust();
  ```
  In built `r44` `xen-syms`, GCC inlines `cmdline_table_adjust` into `mwait_idle_init.cold`, where instruction `0xffff82d04020c743` unconditionally reads `__initdata cmdline_table_str` (`0xffff82d040425f40` inside `[__init_begin, __init_end)`):
  ```
  ffff82d04020c743: cmpb   $0x0,0x2197f6(%rip)        # ffff82d040425f40 <cmdline_table_str>
  ```
  Even when `mwait-idle.table=` is not set on the command line, this unconditional read faults immediately on the unmapped `.init.data` page. If `mwait-idle.table=` is also set, the inlined body further accesses unmapped `__initdata cmdline_states` (`0xffff82d040425df0`) and calls outline `__init get_cmdline_field()` (`0xffff82d0403dc810` in unmapped `.init.text`, called at `0xffff82d04020c81e`). Under compilers/flags that do not inline `cmdline_table_adjust`, the call at `:1891` faults immediately on instruction fetch from `.init.text`.
- **Preconditions (with Qubes defaults):** Same as `LEAD X44-0326-01` (`CONFIG_XSM` unset -> dom0 only; `mwait-idle-acpi` defaults to `false`; `mwait-idle.table` defaults to empty, though `cmdline_table_str[0]` is read unconditionally regardless of whether `mwait-idle.table` is set).
- **Decisive observation (if verified later):** Even after fixing `idle_cpu_acpi` and `icpu`, calling `mwait_idle_probe(true)` post-boot faults at `0xffff82d04020c743` reading unmapped `cmdline_table_str` (`0xffff82d040425f40`); guarding line `1891` with `if (!from_acpi)` (or moving the cmdline helpers and buffers out of `__init`/`__initdata` if `mwait-idle.table` is intended to apply to ACPI tables) resolves the fault.
- **Duplicate search:**
  - **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`):** Unfixed (`b80d15b058`, regression introduced when rebasing Qubes patch `0625` onto Xen 4.22 after upstream `78c159bdf6`).
  - **`xsa-history.tsv`:** No XSAs for `xen/arch/x86/cpu/mwait-idle.c`.
  - **Tracker (`/srv/qubes-lab/tracker`):** **Callee-side duplicate/cross-reference of `XF44-0259` (`LEAD X44-0259-02` at `cpu_idle.c:1382`)**, recorded here for `mwait-idle.c` chunk coverage.
  - **Other tree (`r43`):** Not affected (`cmdline_table_adjust` did not exist in Xen 4.19; `r43` used non-`__initdata` `preferred_states[64]`).
- **Variant check:** `mwait_idle_state_table_update()` (`:1889`) is properly guarded by `if (!from_acpi)` (`:1888`), and `intel_idle_ids` (`__initconstrel`) is only read in the `else` (`!from_acpi`) branch (`:1849`).
- **Ratings:**
  - `defect: high` — Unconditional post-boot read of unmapped/freed `.init.data` (and call into unmapped `.init.text` when `mwait-idle.table=` is set), verified in `r44` `xen-syms`, guaranteeing a fatal Xen `#PF`.
  - `trigger under Qubes defaults: low` — Dom0-only (`code-note`, zero untrusted attacker reachability) and gated behind `mwait-idle-acpi=1` (defaults to `false`).

---

## LEAD X44-0326-04 | xen/arch/x86/cpu/mwait-idle.c:2029 | code-note: post-boot call to unmapped __init hpet_broadcast_init from mwait_idle_init(from_acpi=true) on non-ARAT CPUs

- **Classification:** `code-note` (not security — dom0 only, `D0`, no untrusted guest/stubdom/driver-domain reachability).
- **Path:**
  1. `init_done()` (`xen/arch/x86/setup.c:853-870`) clears, unmaps, and frees `[__init_begin, __init_end)` (including `.init.text`).
  2. Dom0 invokes `XENPF_set_processor_pminfo` (`XEN_PM_CX`, gated by `xsm_platform_op(XSM_PRIV)` at `platform_hypercall.c:254`) for CPU 0 -> `set_cx_pminfo()` (`cpu_idle.c:1382`) -> `mwait_idle_init(&cpu_nfb, true)` (`mwait-idle.c:2015-2029`).
  3. On a CPU without `X86_FEATURE_XEN_ARAT`, after `mwait_idle_probe(true)` returns `0`, line `2029` calls `hpet_broadcast_init()`.
- **Defect in plain code terms:**
  `hpet_broadcast_init()` (`xen/arch/x86/hpet.c:579`) is declared `void __init hpet_broadcast_init(void)` (compiled into `.init.text` in a separate translation unit `hpet.o`, always out-of-line). `mwait_idle_init()` (`mwait-idle.c:2027-2030`) calls it without checking `!from_acpi` (or `system_state < SYS_STATE_active`):
  ```c
	err = mwait_idle_probe(from_acpi);
	if (!err && !boot_cpu_has(X86_FEATURE_XEN_ARAT)) {
		hpet_broadcast_init();
  ```
  In built `r44` `xen-syms`, `hpet_broadcast_init` is at `0xffff82d0403fa700` inside `[__init_begin, __init_end)` = `[0xffff82d0403ab000, 0xffff82d040459000)`, called directly from `mwait_idle_init.cold` at `0xffff82d04020c85c` (`call ffff82d0403fa700 <hpet_broadcast_init>`). In built `r43` `xen-syms`, `hpet_broadcast_init` is at `0xffff82d0403ea4c0` inside `[0xffff82d04039c000, 0xffff82d040444000)`, called from `mwait_idle_init.cold` at `0xffff82d04020c380`. Executing this call post-boot jumps directly into an unmapped/freed `.init.text` page, causing a fatal instruction-fetch `#PF`.
- **Preconditions (with Qubes defaults):**
  - Dom0 only (`CONFIG_XSM` unset; `xsm_platform_op(XSM_PRIV)` at `platform_hypercall.c:254`).
  - `mwait-idle-acpi=1` enabled on Xen command line (defaults to `false`).
  - Intel Family 6 CPU with `MONITOR`, absent from `intel_idle_ids[]`, lacking `X86_FEATURE_XEN_ARAT`, with FFH `_CST` entries (and in `r44`, only reached after `LEAD X44-0326-01..03` are fixed; immediately reachable in `r43`).
- **Decisive observation (if verified later):** On `r43` (or `r44` with `LEAD X44-0326-01..03` fixed) booted with `mwait-idle-acpi=1` on a non-ARAT Intel CPU absent from `intel_idle_ids[]`, `set_cx_pminfo` for CPU 0 jumps to unmapped `hpet_broadcast_init` (`0xffff82d0403ea4c0` in `r43` / `0xffff82d0403fa700` in `r44`) and traps with fatal `#PF`. Compare `xen/arch/x86/time.c:2686` (`init ? hpet_broadcast_init() : hpet_broadcast_resume()`).
- **Duplicate search:**
  - **Newest upstream tree (`/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`):** Unfixed (`b80d15b058`, byte-identical to `r44`).
  - **`xsa-history.tsv`:** No XSAs for `xen/arch/x86/cpu/mwait-idle.c`.
  - **Tracker (`/srv/qubes-lab/tracker`):** **Callee-side duplicate/cross-reference of `XF44-0259` (`LEAD X44-0259-02`) and `EXP-U16/tools/gen_cc.py:73`**, recorded here for `mwait-idle.c` chunk coverage.
  - **Other tree (`r43`, Xen 4.19.6-9 + patch `0627`):** **Same defect present** at `xen/arch/x86/cpu/mwait-idle.c:1890` (verified in `r43` `xen-syms` at `0xffff82d04020c380`).
- **Variant check:** Checked all other callers of `hpet_broadcast_init()` across `r44`:
  - `xen/arch/x86/time.c:2686`: guarded by `init ? hpet_broadcast_init() : hpet_broadcast_resume()` — clean.
  - `xen/arch/x86/acpi/cpu_idle.c:1497` (`amd_cpuidle_init`): guarded by `if (!vendor_override)`, which executes on CPU 0 during boot (`cpuidle_presmp_init` -> `cpu_callback(CPU_ONLINE)`) and sets `vendor_override` to `1` or `-1` before `init_done()` — clean.
  - `mwait_idle_cpu_init()` (`mwait-idle.c:1987-1989`): calls `__init setup_clear_cpu_cap(X86_FEATURE_TSC_RELIABLE)` only when `!pm_idle_save`, which is always false once `mwait_idle_init()` sets `nfb->notifier_call = mwait_idle_cpu_init` and `pm_idle_save = pm_idle` (`default_idle`, non-NULL) at lines `2038-2039` — unreachable post-boot (actually dead code).
- **Ratings:**
  - `defect: high` — Direct post-boot jump into unmapped/freed `.init.text` verified in both `r44` and `r43` `xen-syms`, guaranteeing a fatal Xen `#PF` on non-ARAT Intel CPUs using `mwait-idle-acpi=1`.
  - `trigger under Qubes defaults: low` — Dom0-only (`code-note`, zero untrusted attacker reachability), gated behind `mwait-idle-acpi=1` (defaults to `false`), and further requires a non-ARAT Intel CPU absent from `intel_idle_ids[]` (modern Intel CPUs have ARAT).

---

## Non-Memory-Safety Notes (Not Leads)

During the full pass over all 13 functions, the following dom0-only non-memory-safety issues were observed and excluded as leads because none is attacker-reachable and none causes out-of-bounds memory access or memory corruption:

1. **Memory leak and stale `icpu.state_table` on `mwait_idle_probe(true)` / `mwait_idle_init(..., true)` error paths (`mwait-idle.c:1843-1878, 2027-2036`):** `mwait_idle_state_table_from_acpi()` allocates `state_table` and stores it in `idle_cpu_acpi`/`icpu` before `mwait_idle_probe()` checks `cpuid_level`, `CPUID5_ECX_*`, `mwait_substates`, `max_cstate()`, and `opt_mwait_idle`, and before `mwait_idle_init()` checks `hpet_broadcast_is_available()` and `lapic_timer_init()`. Any subsequent failure leaks `state_table` and leaves `icpu.state_table` non-NULL (causing `mwait_idle_resume()` to run `mwait_idle_cpu_tweak()` on S3 resume even though `mwait_idle` failed to initialize).
2. **Shift-count UB on ACPI FFH MWAIT hint `>= 0x70` (`mwait-idle.c:1966`):** In `mwait_idle_cpu_init()`, `state = MWAIT_HINT2CSTATE(hint) + 1` ranges `1..16` for an 8-bit `hint`. All hardcoded `*_cstates[]` tables keep `hint <= 0x64` (`state <= 7`, `state * 4 <= 28`), but `mwait_idle_state_table_from_acpi()` copies `acpi_cx->address` without rejecting `((address >> 4) & 0xf) >= 7`. Under default `max_cstate() == UINT_MAX`, `mwait_substates >> (state * 4)` shifts a 32-bit `unsigned int` by `>= 32` (C UB; x86 `shr` wraps count mod 32, misreading C0/C1 substate counts, no OOB memory access).
3. **Zero-latency ACPI C-state prematurely terminates `mwait_idle_cpu_init()` loop (`mwait-idle.c:1812-1814, 1954`):** `mwait_idle_state_table_from_acpi()` sets `idle_cx->target_residency = acpi_cx->latency` (times 3 for `type > ACPI_STATE_C1`), while `mwait_idle_cpu_init()` loops on `icpu.state_table[cstate].target_residency` rather than `name[0]`. If ACPI `_CST` reports `latency == 0` (e.g., for C1), `target_residency == 0` stops registration of that state and all deeper C-states.
4. **Dead `!pm_idle_save` check around `setup_clear_cpu_cap()` (`mwait-idle.c:1987-1989`):** `mwait_idle_init()` sets `nfb->notifier_call = mwait_idle_cpu_init` (`:2038`) and immediately assigns `pm_idle_save = pm_idle` (`default_idle`, non-NULL, `:2039`) before `mwait_idle_cpu_init()` can ever be invoked, so `!pm_idle_save` is always false and `X86_FEATURE_TSC_RELIABLE` is never cleared there.
5. **Concurrent idle-loop / notifier data race on `from_acpi=true` (`mwait-idle.c:2040` + `cpu_idle.c:1385-1391`):** `mwait_idle_init(&cpu_nfb, true)` switches `pm_idle = mwait_idle` before `set_cx_pminfo()` loops over `for_each_present_cpu(cpu)` calling `mwait_idle_cpu_init(CPU_UP_PREPARE / CPU_ONLINE)`. Other online CPUs can execute `mwait_idle()` while CPU 0 concurrently resets `dev->count = 1` and rewrites `dev->states[]` (fixed-size array `states[ACPI_PROCESSOR_MAX_POWER]`, so torn reads rather than OOB; also noted in `XF44-0259`).

---

## Bug-Class Checklist Summary (Items a–l)

Checked across all 13 functions and lines `1491-2070` of `xen/arch/x86/cpu/mwait-idle.c`:

- **a (sizes, counts, indices):** Verified `skx_cstates[2]` and `spr_cstates[2]` (both arrays have 4 entries); `cmdline_states[ACPI_PROCESSOR_MAX_POWER]` (12) bounded by `i < ARRAY_SIZE(cmdline_states)` (`:1658`) and all hardcoded tables have `<= 8` entries plus `{}` sentinel; `mwait_idle_state_table_from_acpi()` allocates `acpi_power->count` (`2..12`) zeroed entries via `xzalloc_array` and writes indices `0..count-2`, leaving `count-1` zeroed; `snprintf(idle_cx->name, 16, "C%u", cstate)` writes at most 4 bytes; `cmdline_table_adjust()` checks `*end` and width truncation (`state->exit_latency != n`, `state->target_residency != n`) after `simple_strtoul()`; `mwait_idle_cpu_init()` bounds `dev->states[dev->count]` with `dev->count >= ACPI_PROCESSOR_MAX_POWER` (`:1981`). No out-of-bounds indexing.
- **b (`array_index_nospec`):** No untrusted/guest-controlled index reaches any function in this chunk.
- **c (double fetch / guest memory copy):** None of the 13 functions reads or writes guest memory (`copy_from_guest_offset` occurs in `cpu_idle.c:set_cx_pminfo` behind `xsm_platform_op(XSM_PRIV)`).
- **d (locking, RCU, races, UAF):** Found **LEAD X44-0326-01** (write to `__ro_after_init icpu`), **LEAD X44-0326-02** (UAF on unmapped `__initdata idle_cpu_acpi`), **LEAD X44-0326-03** (UAF on unmapped `__init`/`__initdata` `cmdline_table_adjust`/`cmdline_table_str`/`cmdline_states`/`get_cmdline_field`), and **LEAD X44-0326-04** (UAF call to unmapped `__init hpet_broadcast_init`). Also noted the dom0-only `pm_idle = mwait_idle` vs `for_each_present_cpu` data race in non-memory-safety notes.
- **e (reference counts):** No domain, page, or grant refcounts manipulated in this chunk.
- **f (error paths leaving state half-updated):** Noted `mwait_idle_probe(true)` / `mwait_idle_init(..., true)` leaking `state_table` and leaving `icpu.state_table` set on error after `mwait_idle_state_table_from_acpi()` succeeds (non-memory-safety note #1).
- **g (continuations / preemption):** Not a preemptible hypercall path; loops are bounded by `ACPI_PROCESSOR_MAX_POWER` (12) and `MAX_CMDLINE_TABLE_LEN` (256).
- **h (`ASSERT` / `BUG` / `panic`):** None of the 13 functions contains `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
- **i (uninitialized copy-out to guest):** None of the 13 functions copies data back to any domain.
- **j (32-bit compat / PV vs HVM vs PVH):** `compat_platform_op` enforces the same `xsm_platform_op(XSM_PRIV)` gate before calling `compat_set_cx_pminfo` -> `set_cx_pminfo` or `acpi_enter_sleep`; `CONFIG_PV32` is disabled in Qubes `xen/.config`.
- **k (XSM):** All runtime entry points (`XENPF_set_processor_pminfo`, `XENPF_enter_acpi_sleep`, `XENPF_cpu_online`, `XENPF_core_parking`, `XEN_SYSCTL_cpu_hotplug`) are gated by `xsm_platform_op(XSM_PRIV)` (`platform_hypercall.c:254`) or `xsm_sysctl(XSM_PRIV)` (`sysctl.c:45`), permitting only dom0 under Qubes defaults (`CONFIG_XSM` unset).
- **l (XSA history):** `xsa-history.tsv` records no XSAs for `xen/arch/x86/cpu/mwait-idle.c`.
