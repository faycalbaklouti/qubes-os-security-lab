# Bug-Class Checklist — X43-0060 (`xen/include/xen/pdx.h:1-251`)

Chunk scope: `r43`, `xen/include/xen/pdx.h:1-251` (8 inline functions: 4 under `#ifdef CONFIG_PDX_COMPRESSION` not compiled in Qubes r43 x86, and 4 trivial `!CONFIG_PDX_COMPRESSION` stubs compiled only into boot/dom0 callers, plus helper macros on lines 72-73, 95-99, 214-219).

- **a. Sizes, counts and indices from a guest:**
  Checked all 8 functions (`pdx.h:155-196`, `221-239`) and all macros (`PDX_GROUP_COUNT` at `72-73`, `page_to_pdx` at `95`, `pdx_to_page` at `96`, `mfn_to_pdx`/`pdx_to_mfn` at `98-99`, identity macros at `214-219`). None of the 8 functions receive guest-controlled arguments under Qubes r43 defaults (lines 155-196 are compiled out because `CONFIG_PDX_COMPRESSION` is unset in `xen/.config` and unavailable on x86 in `xen/common/Kconfig:26-28`; lines 221-239 are constant/no-op stubs reached only from `__init` boot code in `srat.c`/`efi/boot.c` or dom0-only `XENPF_mem_hotadd` in `x86_64/mm.c:1173`). Checked `PDX_GROUP_COUNT` (`(1 << PDX_GROUP_SHIFT) / ISOLATE_LSB(sizeof(*frame_table))` with `PDX_GROUP_SHIFT = L2_PAGETABLE_SHIFT = 21` at `xen/arch/x86/include/asm/mm.h:342`): no shift overflow (`1 << 21` fits in `int`) and denominator is a `size_t` power of two (`ISOLATE_LSB` of `sizeof(struct page_info)`). Checked all x86 call sites of identity macros `pfn_to_pdx`, `pdx_to_pfn`, `maddr_to_directmapoff`, and `directmapoff_to_maddr` (`asm/page.h`, `asm/x86_64/page.h`, `xen/common/pdx.c`, `arch/x86/setup.c`, `arch/x86/x86_64/mm.c`, `common/efi/boot.c`): all pass `unsigned long` or wrap via `_mfn(unsigned long)`, so no 32-bit truncation or signedness mismatch occurs. Checked `page_to_pdx` in `xen/include/xen/mm.h:293-414` (`page_list_entry` 32-bit `next`/`prev` under `!CONFIG_BIGMEM`): `setup_max_pdx()` (`arch/x86/setup.c:640-641`) clamps `max_pdx < PAGE_LIST_NULL`.
  Leads: none.

- **b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`:**
  Checked all lines of `xen/include/xen/pdx.h:1-251`. None of the 8 functions index any array. Checked macro `pdx_to_page(pdx)` (`pdx.h:96`, `gcc11_wrap(frame_table + (pdx))`): x86 callers (`xen/include/xen/mm.h:280,286,348-349,361-362`, `arch/x86/mm.c:245-252`, `arch/x86/x86_64/mm.c:847-848`, `arch/x86/tboot.c:278,282`) only pass internal `page->list.{next,prev}` fields or boot/hotplug/tboot group indices, never raw guest-controlled values. Checked declaration of `__mfn_valid` (`pdx.h:93`): its implementation in `xen/common/pdx.c:40` uses `evaluate_nospec(invalid)` before indexing `pdx_group_valid`.
  Leads: none.

- **c. Guest memory double fetch / unchecked guest handles:**
  Checked `xen/include/xen/pdx.h:1-251`. No guest-memory accesses (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or guest pointer dereferences) exist anywhere in this header.
  Leads: none.

- **d. Locking, RCU, teardown races, and use-after-free:**
  Checked `xen/include/xen/pdx.h:1-251`. None of the functions or macros acquire/release locks, dereference domain/vCPU pointers, or access mutable runtime state. Under `!CONFIG_PDX_COMPRESSION`, the compiled functions (`221-239`) are stateless constants/no-ops; `max_pdx` and `pdx_group_valid` (`70, 74`) are `__read_mostly` globals only declared here (updated only at boot or under `xenpf_lock` during dom0 `XENPF_mem_hotadd`).
  Leads: none.

- **e. Reference counts:**
  Checked `xen/include/xen/pdx.h:1-251`. No page, domain, RCU, or grant reference counts are acquired or released in this header.
  Leads: none.

- **f. Error paths leaving state half-updated:**
  Checked `xen/include/xen/pdx.h:1-251`. None of the 8 functions mutate any state or have multi-step error paths.
  Leads: none.

- **g. Hypercall continuations and preemption:**
  Checked `xen/include/xen/pdx.h:1-251`. No loops, hypercall continuations, or unbounded work exist in this header; every function is O(1) straight-line code or empty.
  Leads: none.

- **h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` paths:**
  Checked `xen/include/xen/pdx.h:1-251`. No `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic` invocations exist anywhere in this header. (Checked nearby callers in `asm/x86_64/page.h:39,45,56` and `xen/include/xen/numa.h:83,85` for context; none depend on any missing check inside `pdx.h`.)
  Leads: none.

- **i. Uninitialised data copied to a guest:**
  Checked `xen/include/xen/pdx.h:1-251`. No structs are populated or copied to guests.
  Leads: none.

- **j. 32-bit compat translation; PV / HVM / PVH differences; other vCPU state:**
  Checked `xen/include/xen/pdx.h:1-251` and the `compat_platform_op` path (`xen/arch/x86/x86_64/platform_hypercall.c:10-12` including `xen/arch/x86/platform_hypercall.c:229,724`) which reaches `memory_add` -> `mem_hotadd_check` -> `pdx_is_region_compressible`. Both native `do_platform_op` and `compat_platform_op` enforce `xsm_platform_op(XSM_PRIV, op->cmd)` before dispatching `XENPF_mem_hotadd`, and `CONFIG_PV32` is unset in `xen/.config`. No PV/HVM/PVH branching or cross-vCPU state exists in `pdx.h`.
  Leads: none.

- **k. XSM checks for stub domains and driver domains:**
  Checked the sole runtime-reachable caller path into any compiled function of `pdx.h`: `do_platform_op`/`compat_platform_op` `XENPF_mem_hotadd` (`xen/arch/x86/platform_hypercall.c:724`) -> `memory_add` -> `mem_hotadd_check` -> `pdx_is_region_compressible` (`pdx.h:221`). Verified `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:229` resolves under `!CONFIG_XSM` (`xen/include/xsm/dummy.h:611-615` -> `xsm_default_action` at `dummy.h:97-100`) to `is_control_domain(current->domain)`, returning `-EPERM` for HVM/PVH guests, PV stub domains, and driver domains. All other compiled callers (`srat_parse_region`, `srat_parse_regions`, `ram_range_valid`, `efi_init_memory`) are `__init` boot-only.
  Leads: none.

- **l. Chunk's own XSA history:**
  Checked `/srv/lanes/xenwave/xsa-history.tsv` for `xen/include/xen/pdx.h`, `xen/common/pdx.c`, and `xen/arch/x86/include/asm/pdx.h`: zero XSAs recorded (`-` for all three files).
  Leads: none.

## Note on `scope.tsv` classification
`scope.tsv` classifies `r43` `xen/include/xen/pdx.h` as class `G` with note `inline functions used by 5 compile-unit uses (BOOT 4, G 1), e.g. xen/arch/x86/x86_64/mm.c`. Checking the actual code shows that none of the 8 inline functions in `pdx.h` are guest-reachable under Qubes r43 defaults: the 4 `CONFIG_PDX_COMPRESSION` functions (`155-196`) are not compiled (`CONFIG_PDX_COMPRESSION` is disabled on x86), 3 of the compiled `!CONFIG_PDX_COMPRESSION` stubs (`227-239`) are only called from `__init` boot code in `xen/arch/x86/srat.c`, and the single compile-unit use in class-`G` file `xen/arch/x86/x86_64/mm.c` is `mem_hotadd_check` -> `pdx_is_region_compressible` (`221-225`), which is only reachable via dom0-only `XENPF_mem_hotadd` (`XSM_PRIV`). The header only contributes to guest-reachable code through its preprocessor macros (`page_to_pdx`, `pdx_to_page`, `mfn_to_pdx`, `pdx_to_mfn`, `pfn_to_pdx`, `pdx_to_pfn`, `maddr_to_directmapoff`, `directmapoff_to_maddr`, `PDX_GROUP_COUNT`), all of which were checked above.
