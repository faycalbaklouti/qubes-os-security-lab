| Result | Count |
|---|---|
| SUCCESS | 76 |
| SKIP | 27 |
| ERROR | 1 |
| FAILURE | 0 |
| NO_RESULT | 28 |
| replaced by the run with variations | 7 |

| Test | Environment | Result | Last guest line, or the `xl create` error |
|---|---|---|---|
| `cpuid-faulting` | pv64 | SKIP | Skip: CPUID Faulting unavailable |
| `cpuid-faulting` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `cpuid-faulting` | hvm64 | SKIP | Retesting CPUID without faulting enabled |
| `cpuid-faulting` | hvm32pae | SKIP | Retesting CPUID without faulting enabled |
| `cpuid-faulting` | hvm32pse | SKIP | Retesting CPUID without faulting enabled |
| `cpuid-faulting` | hvm32 | SKIP | Retesting CPUID without faulting enabled |
| `example` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `fpu-exception-emulation` | hvm64 | SKIP | FEP support not detected - some tests will be skipped |
| `livepatch-priv-check` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `memop-seg` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `selftest` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `swint-emulation` | hvm64 | SKIP |   Testing into |
| `swint-emulation` | hvm32pae | SKIP |   Testing into |
| `swint-emulation` | hvm32pse | SKIP |   Testing into |
| `swint-emulation` | hvm32 | SKIP |   Testing into |
| `umip` | hvm32 | SKIP | FEP support not detected - some tests will be skipped |
| `umip` | hvm64 | SKIP | FEP support not detected - some tests will be skipped |
| `xsa-122` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-123` | hvm32 | SKIP | compiled in, and booted with 'hvm_fep'?) |
| `xsa-167` | pv64 | SKIP | PV superpage support not detected |
| `xsa-170` | hvm64 | SKIP | compiled in, and booted with 'hvm_fep'?) |
| `xsa-182` | pv64 | SKIP | Skip: Linear pagetables disallowed |
| `xsa-183` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-185` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-186` | hvm32 | SKIP | compiled in, and booted with 'hvm_fep'?) |
| `xsa-186` | hvm64 | SKIP | compiled in, and booted with 'hvm_fep'?) |
| `xsa-188` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-191` | hvm32 | SKIP | compiled in, and booted with 'hvm_fep'?) |
| `xsa-194` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-196` | hvm64 | SKIP | compiled in, and booted with 'hvm_fep'?) |
| `xsa-200` | hvm32 | SKIP | compiled in, and booted with 'hvm_fep'?) |
| `xsa-203` | hvm32 | SKIP | compiled in, and booted with 'hvm_fep'?) |
| `xsa-204` | hvm64 | SKIP | compiled in, and booted with 'hvm_fep'?) |
| `xsa-213` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-255` | pv64 | ERROR | Error initialising grant table: -19 |
| `xsa-259` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-260` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-261` | hvm64 | SKIP | Skip: No working HPET |
| `xsa-286` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-296` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-298` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-317` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-339` | pv32pae | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-451` | hvm64 | SKIP | compiled in, and booted with 'hvm_fep'?) |
| `xsa-462` | hvm64 | SKIP | Success: Probably not vulnerable to XSA-462 |
| `xsa-470` | hvm64 | SKIP | compiled in, and booted with 'hvm_fep'?) |
| `xsa-472-1` | hvm32 | NO_RESULT |  |
| `xsa-472-2` | hvm32 | NO_RESULT |  |
| `xsa-472-3` | hvm32 | NO_RESULT |  |
| `invlpg` | hvm32~shadow | NO_RESULT | libxl: error: libxl_create.c:803:libxl__domain_make: domain creation fail: Operation not supported |
| `invlpg` | hvm32pae~shadow | NO_RESULT | libxl: error: libxl_create.c:803:libxl__domain_make: domain creation fail: Operation not supported |
| `invlpg` | hvm64~shadow | NO_RESULT | libxl: error: libxl_create.c:803:libxl__domain_make: domain creation fail: Operation not supported |
| `pv-iopl` | pv32pae~hypercall | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `pv-iopl` | pv32pae~vmassist | NO_RESULT | xc: error: panic: xg_dom_boot.c:86: xc_dom_compat_check: guest type xen-3.0-x86_32p not supported by xen kernel, sorry: Invalid kernel |
| `xsa-168` | hvm64~shadow | NO_RESULT | libxl: error: libxl_create.c:803:libxl__domain_make: domain creation fail: Operation not supported |
| `xsa-173` | hvm64~shadow | NO_RESULT | libxl: error: libxl_create.c:803:libxl__domain_make: domain creation fail: Operation not supported |
