# Bug-Class Checklist: Chunk X44-0375

Scope checked: `xen/drivers/acpi/utilities/utglobal.c:1-207` and `xen/drivers/acpi/utilities/utmisc.c:1-181` in `r44` (compared against `r43` and upstream `119f9b8f47a2`).

- **a. Sizes, counts and indices (overflow, truncation, signedness, off-by-one, missing bounds):**
  - Checked `acpi_ut_get_region_name(u8 space_id)` (`utglobal.c:195-205`, `#ifdef ACPI_DEBUG_OUTPUT`, not built): checks `space_id >= ACPI_USER_REGION_BEGIN` (`0x80`) and `space_id >= ACPI_NUM_PREDEFINED_REGIONS` (`8`) before indexing `acpi_gbl_region_types[8]` (`utglobal.c:184-193`). Safe.
  - Checked `acpi_gbl_bit_register_info[ACPI_NUM_BITREG]` (`utglobal.c:96-166`): `ACPI_BITREG_MAX` is `0x15` and `ACPI_NUM_BITREG` is `ACPI_BITREG_MAX + 1` (`22` entries, `actypes.h:576-577`); initializer has all 22 entries (`0x00..0x15`), and sole reader `acpi_hw_get_bit_register_info(u32 register_id)` (`hwregs.c:71`) checks `register_id > ACPI_BITREG_MAX`. Note: `ACPI_NUM_BITREG` is unparenthesized `ACPI_BITREG_MAX + 1`, safe in `[ACPI_NUM_BITREG]` array declarator.
  - Checked `acpi_ut_validate_exception(acpi_status status)` (`utmisc.c:66-123`): `acpi_status` is `u32` (`actypes.h:282`), `sub_status = status & ~AE_CODE_MASK` (`0x0000..0x0FFF`). Upper bounds match every array in `acexcep.h:192-299` (`env`: 32 entries `0..0x1F`; `pgm`: 9 entries `1..9`; `tbl`: 6 entries `1..6`; `aml`: 34 entries `1..0x22`; `ctrl`: 13 entries `1..0x0D`). **Defect found (`LEAD X44-0375-01`, `code-note`):** for `AE_CODE_PROGRAMMER`, `AE_CODE_ACPI_TABLES`, `AE_CODE_AML`, and `AE_CODE_CONTROL`, `sub_status` is not checked for `!= 0` before indexing `[sub_status - 1]`. When `sub_status == 0` (`status` in `{0x1000, 0x2000, 0x3000, 0x4000}`), `sub_status - 1` wraps in `u32` to `0xFFFFFFFFU` and performs an out-of-bounds read at `array[0xFFFFFFFFULL]`.
- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`:**
  - No guest-controlled values reach any function or table in this chunk (`BOOT` only).
- **c. Double fetches / `copy_from_guest` / `copy_to_guest` / unchecked guest handles:**
  - None. Neither file accesses guest memory or hypercall handles.
- **d. Locking, RCU, teardown races, use-after-free, `.init` lifetime:**
  - Checked `.init` / `.initdata` section lifetimes: all 5 compiled functions are `__init` (`utmisc.init.o` enforces zero non-init sections at build time), `acpi_gbl_exception_names_*` are `__initdata`, and every direct and transitive caller (`erst_init`, `acpi_hest_init`, `acpi_tb_*`, `acpi_find_root_pointer`, `acpi_get_table*`, `pvh_setup_acpi_madt`) is `__init`. No dangling pointer to `.init.rodata` or `.initdata` escapes past boot (`erst_init` and `acpi_hest_init` only pass the returned string to `printk("%s")` and discard it).
- **e. Reference counts (`get_page`/`put_page`, domain refs, grants):**
  - None used in this chunk.
- **f. Error paths leaving state half-updated:**
  - `acpi_format_exception` (`utglobal.c:76-84`) cleanly substitutes `"UNKNOWN_STATUS_CODE"`, logs via `ACPI_ERROR`, calls `dump_execution_state()`, and returns a valid string literal pointer. No persistent state modified.
  - Checked variadic cleanup in `utmisc.c:140-181`: `acpi_ut_error` and `acpi_ut_info` pair one `va_start` with one `va_end`; `acpi_ut_warning` (`utmisc.c:159-163`) calls `va_end(args)` twice consecutively (`utmisc.c:162` and `163`). Calling `va_end` twice without an intervening `va_start` is undefined behavior in ISO C99 <public-ip>, though GCC on x86-64 lowers `__builtin_va_end` to a no-op so it causes no runtime memory corruption. Noted in `FINDINGS.md` as a non-lead observation.
- **g. Hypercall continuations and preemption:**
  - Not applicable; early single-threaded boot code with no loops in any of the 6 functions.
- **h. `ASSERT()`-only checks, `BUG()`/`panic()`/`dump_execution_state()` paths:**
  - `acpi_format_exception()` (`utglobal.c:84`) calls `dump_execution_state()` on unrecognized `acpi_status`, which dumps stack/registers without crashing and is unreachable after boot. No `ASSERT()`, `BUG()`, or `panic()`.
- **i. Uninitialised data copied to a guest:**
  - None; no data is copied to any domain.
- **j. 32-bit compat translation; PV/HVM/PVH path differences; other vCPU state:**
  - Not applicable; host-wide early boot ACPI table helpers.
- **k. XSM checks:**
  - Not applicable; no hypercall or cross-domain entry points reach this chunk.
- **l. XSA history of the chunk:**
  - `xsa-history.tsv` records no XSAs for `utglobal.c` or `utmisc.c` (only `xen/drivers/acpi/apei/hest.c` in `drivers/acpi/` has `XSA-59`, integer overflow / error handling in HEST parsing during boot). Checked `hest.c:180-187` caller site of `acpi_format_exception(status)`: `acpi_get_table_phys()` returns only `AE_BAD_PARAMETER`, `AE_NOT_FOUND`, `AE_NO_MEMORY`, or `AE_OK`, all handled safely.
