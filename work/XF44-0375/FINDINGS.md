## LEAD X44-0375-01 | xen/drivers/acpi/utilities/utmisc.c:90 | code-note (not security): unsigned sub_status == 0 underflow in acpi_ut_validate_exception() causes out-of-bounds array read

- **Classification:** `code-note` (not security). `acpi_ut_validate_exception()` is an `__init` boot-only helper in `utmisc.init.o` that is freed before any guest runs and cannot be reached by an HVM/PVH qube, stub domain, driver domain, or post-boot `dom0` operation.
- **Path and callers:**
  - `xen/arch/x86/setup.c:1993` (`__start_xen`)
  - -> `xen/arch/x86/acpi/boot.c:758,760` (`acpi_boot_init`, `__init`)
  - -> `xen/drivers/acpi/apei/erst.c:797` (`erst_init`, `__init`) and `xen/drivers/acpi/apei/hest.c:185` (`acpi_hest_init`, `__init`)
  - -> `xen/drivers/acpi/utilities/utglobal.c:75` (`acpi_format_exception`, `__init`)
  - -> `xen/drivers/acpi/utilities/utmisc.c:66-123` (`acpi_ut_validate_exception`, `__init`, lines `88-91`, `96-99`, `104-107`, `112-115`).
- **Defect in plain code terms:**
  `acpi_status` is `typedef u32 acpi_status;` (`xen/include/acpi/actypes.h:282`). In `acpi_ut_validate_exception(acpi_status status)` (`utmisc.c:76-116`):
  ```c
  sub_status = (status & ~AE_CODE_MASK);

  switch (status & AE_CODE_MASK) {
  case AE_CODE_ENVIRONMENTAL:
          if (sub_status <= AE_CODE_ENV_MAX) {
                  exception = acpi_gbl_exception_names_env[sub_status];
          }
          break;

  case AE_CODE_PROGRAMMER:
          if (sub_status <= AE_CODE_PGM_MAX) {
                  exception =
                      acpi_gbl_exception_names_pgm[sub_status - 1];
          }
          break;
  /* ... identical [sub_status - 1] indexing for AE_CODE_ACPI_TABLES (line 98),
   * AE_CODE_AML (line 106), and AE_CODE_CONTROL (line 114) ... */
  ```
  In `xen/include/acpi/acexcep.h:62-184, 192-299`, `acpi_gbl_exception_names_env[]` is 0-indexed (`0x0000` is `AE_OK`), whereas `AE_CODE_PROGRAMMER` (`0x1000`), `AE_CODE_ACPI_TABLES` (`0x2000`), `AE_CODE_AML` (`0x3000`), and `AE_CODE_CONTROL` (`0x4000`) define codes starting at sub-code `0x0001` and store them in 0-indexed arrays `acpi_gbl_exception_names_{pgm,tbl,aml,ctrl}[]` without a slot for `0`. Because `sub_status` is `u32` and the four non-environmental branches check only `sub_status <= AE_CODE_*_MAX` without checking `sub_status != 0` (or `sub_status > 0`), any `status` value with a valid non-zero class mask and zero sub-code (`0x1000`, `0x2000`, `0x3000`, or `0x4000`) passes the `if` check, evaluates `sub_status - 1` as `(u32)0 - 1 == 0xFFFFFFFFU`, zero-extends that 32-bit unsigned value to `0xFFFFFFFFULL` on x86-64, and reads `sizeof(char *) * 0xFFFFFFFFULL` (`0x7FFFFFFF8` bytes, ~32 GiB) past the `.init.data` exception-name table instead of returning `NULL` for `acpi_format_exception()` to report `"Unknown exception code"`.
- **Preconditions (with Qubes OS defaults):**
  - `CONFIG_ACPI=y` (enabled in Qubes `xen/.config` on both `r44` and `r43`).
  - Runs only during hypervisor boot (`__start_xen`) before `.init` memory is freed.
  - Requires a caller of `acpi_format_exception()` or `acpi_ut_validate_exception()` to pass `status` equal to `0x1000`, `0x2000`, `0x3000`, or `0x4000`. In the current x86 tree, the only callers (`erst_init` at `erst.c:792-797` and `acpi_hest_init` at `hest.c:180-185`) pass the return value of `acpi_get_table_phys()`, which returns only `AE_BAD_PARAMETER` (`0x1001`), `AE_NOT_FOUND` (`0x0005`), `AE_NO_MEMORY` (`0x0004`), or `AE_OK` (`0x0000`, filtered out by `ACPI_FAILURE(status)`). Therefore no unmodified boot path in `r44` or `r43` currently passes a zero sub-code with a non-zero `AE_CODE_MASK`.
- **Decisive verification observation:**
  Calling `acpi_ut_validate_exception(AE_CODE_PROGRAMMER)` (`0x1000`) in a C unit harness or boot self-test faults on an out-of-bounds read at `acpi_gbl_exception_names_pgm + 0xFFFFFFFFULL` before a fix, and returns `NULL` (allowing `acpi_format_exception(0x1000)` to return `"UNKNOWN_STATUS_CODE"`) when `sub_status > 0` is checked.
- **Comparison across trees and duplicate search:**
  - `r43` (`xen/drivers/acpi/utilities/utmisc.c:63-120`): identical function body (shifted by 3 header lines).
  - Newest upstream (`aws:/srv/qubes-lab/repos/xen` at `119f9b8f47a2`, `xen/drivers/acpi/utilities/utmisc.c:66-123`): identical code, unchanged since `c30c55b1bc1` ("Pull in ACPI table parsing code from Linux 2.6.26-rc4", 2008-06-10; upstream ACPICA later replaced these arrays with `acpi_gbl_exception_names_*` bounds checks for `sub_status > 0`, which Xen's trimmed ACPI table subset never pulled in).
  - `xsa-history.tsv`: no XSAs recorded for `xen/drivers/acpi/utilities/utglobal.c` or `xen/drivers/acpi/utilities/utmisc.c`.
  - Tracker search (`aws:/srv/qubes-lab/tracker`): no existing advisory, issue, PR, or lane finding covers `acpi_ut_validate_exception`, `utmisc.c`, or `utglobal.c`.
  - Variant check (`xenidx.py similar r44:xen/drivers/acpi/utilities/utmisc.c:acpi_ut_validate_exception`, `xenidx.py query`, and grep for `\[.*- 1\]` across `xen/drivers/acpi/`): `utmisc.c:90,98,106,114` are the only `[... - 1]` lookups in `xen/drivers/acpi/`. Top `xenidx` similar hit outside this chunk, `erst_errno()` (`xen/drivers/acpi/apei/erst.c:89-104`), uses a `switch` over discrete status codes with `default: return -EINVAL;` and has no array indexing bug.
- **Ratings:**
  - `defect: low` — Real unsigned underflow (`0u - 1u == 0xFFFFFFFFu`) causing a wild out-of-bounds pointer read on inputs `{0x1000, 0x2000, 0x3000, 0x4000}` that the validator was explicitly written to validate and reject (`"Unknown exception code"` in `acpi_format_exception`), but confined to a boot-only `__init` diagnostic helper.
  - `trigger under Qubes defaults: low` — Zero guest/stubdom/driver-domain reachability (`BOOT` `__init` code freed before guests start), and current boot callers (`erst_init`, `acpi_hest_init` -> `acpi_get_table_phys`) only emit defined non-zero `AE_*` constants, so unmodified Qubes OS boot paths do not trigger it.
  - `confidence: high` — Types (`typedef u32 acpi_status`), masks (`AE_CODE_MASK = 0xF000`), array definitions (`acexcep.h:192-299`), and all x86 callers are completely visible and verified in source.

---

### Non-Lead Code Hygiene Note (not a memory-safety defect)

- `xen/drivers/acpi/utilities/utmisc.c:162-163` (`acpi_ut_warning`): calls `va_end(args);` twice back-to-back at the end of the function (present since `c30c55b1bc1` in `r43`, `r44`, and upstream `119f9b8f47a2`; the only duplicate `va_end` in `xen/`). Calling `va_end` twice without an intervening `va_start` is undefined behavior in ISO C99 <public-ip>, but GCC on x86-64 lowers `__builtin_va_end` to a no-op, so there is no memory-safety defect and no runtime impact.
